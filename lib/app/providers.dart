import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:vantera_domain/vantera_domain.dart';

import '../repo/motion_repo.dart';
import '../repo/profile_repo.dart';
import 'clock.dart';
import 'data_providers.dart';
import 'forecast_providers.dart';

// The estimator chain — observations, learned rates, the daily series. Kept
// in its own file; imported because `autonomyProvider` reads the learned rates,
// and re-exported so `providers.dart` is still the one import a screen needs.
import 'model_providers.dart';

export 'model_providers.dart';

/// What was on disk when the app launched, or null on a first run.
///
/// Overridden in `bootstrap` with a single read performed before the first
/// frame. It is a plain value rather than a `FutureProvider` on purpose: the
/// resume target decides the router's `initialLocation`, and a router cannot
/// wait for a future without showing the cold open first — which is precisely
/// the flash the resume is supposed to prevent.
final resumedProfileProvider = Provider<ProfileDraft?>((ref) => null);

/// The profile store, or null when there is no database.
///
/// Widget tests pump `VanteraApp()` with no `db`, and [appDbProvider] throws by
/// design rather than quietly opening a real file. Onboarding has to work in
/// both worlds — identically, except that nothing is remembered.
final profileStoreProvider = Provider<ProfileRepo?>((ref) {
  final db = ref.watch(maybeAppDbProvider);
  return db == null ? null : ProfileRepo(db);
});

/// The onboarding answers, and the machinery that makes them survive a kill.
///
/// Every change is written to the profile row, coalesced by [_writeDebounce] so
/// that dragging a slider is one write rather than sixty. The write is not
/// synced — see [ProfileRepo.saveDraft].
class VanNotifier extends Notifier<VanState> {
  /// Long enough to absorb a slider drag, short enough that a user who taps an
  /// option and immediately swipes the app away has already been saved. A
  /// drag emits ~60 changes a second; a tap emits one.
  static const _writeDebounce = Duration(milliseconds: 400);

  Timer? _timer;

  /// Generation guard for the enterStep/clearRoute race: a `flush()` that
  /// started before the step changed must not overwrite the newer marker.
  /// Without this, `enterStep` → `unawaited(flush())` → `clearRoute()` left
  /// the stale draft write landing after the clear, resurrecting a paywall
  /// resume marker after purchase/dismiss.
  int _writeGen = 0;

  /// The route the user is currently on. Written alongside the answers so that
  /// relaunching returns to the same screen, not to the start.
  String? _step;

  @override
  VanState build() {
    // keepAlive so debounce write survives transient watchers dropping
    final link = ref.keepAlive();
    ref.onDispose(() {
      _timer?.cancel();
      link.close();
    });
    return ref.read(resumedProfileProvider)?.van ?? const VanState();
  }

  void update(VanState Function(VanState) f) {
    final next = f(state);
    if (next == state) return;
    state = next;
    _timer?.cancel();
    _timer = Timer(_writeDebounce, flush);
  }

  /// Record that the user has arrived on [step]. Written immediately: a step
  /// change is the one event whose loss is visible, because it is what the
  /// relaunch lands on.
  void enterStep(String step) {
    if (_step == step) return;
    _step = step;
    _writeGen++;
    _timer?.cancel();
    unawaited(flush());
  }

  /// Funnel-position marker: reveal/tune/explain/paywall/location.
  ///
  /// Same column, same immediacy as [enterStep] — the relaunch reads it back
  /// through [Routes.resumeTarget]. Onboarding screens keep calling
  /// [enterStep]; funnel screens call this (via [FunnelResume]).
  void enterRoute(String route) {
    if (_step == route) return;
    _step = route;
    _writeGen++;
    _timer?.cancel();
    unawaited(flush());
  }

  /// The funnel is over (purchase, dismiss → home): clear the marker without
  /// enqueueing a sync — the profile was already synced by [complete].
  /// Flushes pending state first so a slider drag 300 ms before purchase is
  /// not lost, then clears with a newer generation so a stale in-flight
  /// draft cannot resurrect the marker.
  Future<void> clearRoute() async {
    _timer?.cancel();
    _writeGen++;
    _step = null;
    await ref.read(profileStoreProvider)?.clearStep(state);
  }

  /// The step the user is currently on, or null before the first screen
  /// registers. Read by the router's onboarding guard, which bounces a
  /// first-run arrival on a later step back to where the draft says to resume.
  String? get step => _step;

  /// Write now. Called on a debounce, on a step change, and — the case that
  /// actually matters — when the app is backgrounded, which is the last moment
  /// before the OS is entitled to kill the process.
  Future<void> flush() async {
    _timer?.cancel();
    final gen = _writeGen;
    final step = _step;
    final snapshot = state;
    if (step == null) return;
    await ref.read(profileStoreProvider)?.saveDraft(snapshot, step);
    // Step moved while writing: the newer writer owns the marker now.
    // Re-flush only if a draft step is still pending (clearRoute sets null).
    if (gen != _writeGen && _step != null) {
      await flush();
    }
  }

  /// P12's switch, and the only profile change that happens after onboarding.
  ///
  /// It writes through [ProfileRepo.save] rather than [flush], because [flush]
  /// is the *draft* path and no-ops once onboarding is finished — which is
  /// precisely when this is used. A privacy switch that silently forgot itself
  /// on relaunch would be worse than not having one.
  ///
  /// Turning it off deletes the classified days as well as stopping new ones.
  /// "Stop watching where I am" does not mean "keep what you already worked
  /// out"; the estimator falls straight back to the flat prior, which is a
  /// state it is built for and tested in.
  Future<void> setPassiveObservation({required bool on}) async {
    state = state.copyWith(passiveObservation: on);
    await ref.read(profileStoreProvider)?.save(state);
    if (!on && ref.read(maybeAppDbProvider) != null) {
      await ref.read(motionRepoProvider).clear();
    }
  }

  /// A granted position, from the primer or from a retry after it.
  ///
  /// Same split as [setPassiveObservation]: mid-funnel the draft path keeps
  /// the resume marker ([flush] no-ops without one, which is exactly the
  /// finished state), so after onboarding this writes through [ProfileRepo.save]
  /// instead. A grant that only lived in memory read as "No location yet"
  /// again on the next launch.
  Future<void> persistPosition({
    required double latitude,
    required double longitude,
  }) async {
    final next = state.copyWith(latitude: latitude, longitude: longitude);
    if (next == state) return;
    state = next;
    _timer?.cancel();
    if (_step != null) {
      await flush();
    } else {
      await ref.read(profileStoreProvider)?.save(state);
    }
  }

  /// Onboarding is over: clear the resume marker and enqueue the profile for
  /// sync. Idempotent, because the summary screen's button is reachable twice.
  Future<void> complete() async {
    _timer?.cancel();
    _step = null;
    await ref.read(profileStoreProvider)?.save(state);
  }
}

final vanStateProvider = NotifierProvider<VanNotifier, VanState>(
  VanNotifier.new,
);

/// 1-line funnel writer for reveal/tune/explain/paywall/location.
///
/// Screens owned by other builders call this from `initState` post-frame;
/// redirect-independent (works even when the arrival bypassed the guard).
/// Usage: `trackFunnelRoute(Routes.reveal);` — see contract notes.
extension FunnelResume on ConsumerState {
  void trackFunnelRoute(String route) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      try {
        ref.read(vanStateProvider.notifier).enterRoute(route);
      } catch (_) {
        // No scope / torn down: fail open, same rule as the router guard.
      }
    });
  }
}

/// Once-per-install guard for the paywall interstitial.
///
/// True once the funnel has reached the offer — live step or stored draft —
/// so dismissing to home never loops back. Literals, not Routes (circular).
bool hasSeenPaywall(ProviderContainer container) {
  try {
    if (container.read(vanStateProvider.notifier).step == '/paywall') {
      return true;
    }
    return container.read(resumedProfileProvider)?.step == '/paywall';
  } catch (_) {
    return false;
  }
}

/// The locale the *app* resolved to, which is not the same as the device's.
///
/// Overridden from the widget tree with `Localizations.localeOf`. It matters
/// because the two can disagree: a French phone running an English-only build
/// resolves the UI to `en` while `Intl.systemLocale` is still `fr`, and
/// formatting dates and numbers from the system locale produced French dates
/// inside English sentences — "logged on 9 août", "1 234,5 L".
///
/// Defaults to the system locale, which is right before the first frame and in
/// a test with no `MaterialApp` above it.
///
/// Written by [LocaleSync], which sits directly under `MaterialApp` — a
/// notifier at the root rather than a nested `ProviderScope` override, because
/// scoping this would fork every provider derived from it (`formatsProvider`,
/// both autonomy providers, the estimator) into a second instance while the
/// state providers stayed in the parent.
class LocaleNotifier extends Notifier<String> {
  @override
  String build() => Intl.getCurrentLocale();

  void set(String locale) {
    if (state != locale) state = locale;
  }
}

final localeProvider = NotifierProvider<LocaleNotifier, String>(
  LocaleNotifier.new,
);

/// Keeps [localeProvider] equal to the locale the app resolved to.
///
/// Placed in `MaterialApp.builder`, which is the first place
/// `Localizations.localeOf` is answerable, and it follows the user changing
/// their device language without a relaunch.
class LocaleSync extends ConsumerStatefulWidget {
  const LocaleSync({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<LocaleSync> createState() => _LocaleSyncState();
}

class _LocaleSyncState extends ConsumerState<LocaleSync> {
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final resolved = Localizations.localeOf(context).toString();
    // Deferred: `didChangeDependencies` runs during build, and writing to a
    // provider mid-build is the classic way to get a "modified during build"
    // assertion out of Riverpod.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(localeProvider.notifier).set(resolved);
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Locale plus unit system: the two facts that decide every string in the app.
final formatsProvider = Provider<Formats>(
  (ref) => Formats(
    locale: ref.watch(localeProvider),
    system: ref.watch(vanStateProvider).system,
  ),
);

/// What the build weighs against what the chassis allows. Derived, like
/// [autonomyProvider] — the systems screen watches it on every slider tick and
/// must not recompute the whole thing per frame.
final payloadProvider = Provider<PayloadCheck>(
  (ref) => payloadCheck(
    ref.watch(vanStateProvider),
    formats: ref.watch(formatsProvider),
  ),
);

final autonomyProvider = Provider<Autonomy>(
  (ref) => computeAutonomy(
    ref.watch(vanStateProvider),
    conditions: ref.watch(conditionsProvider),
    learned: ref.watch(learnedRatesProvider),
    formats: ref.watch(formatsProvider),
  ),
);

/// The same model with nothing learned: the "est." line the F2 chart overlays
/// and the baseline the "−18 % vs. est." delta is measured against.
final priorAutonomyProvider = Provider<Autonomy>(
  (ref) => computeAutonomy(
    ref.watch(vanStateProvider),
    conditions: ref.watch(conditionsProvider),
    formats: ref.watch(formatsProvider),
  ),
);

/// Number of fills/dumps logged. Real rows now, not a counter — so it is
/// correct after a relaunch, and an undone entry decrements it for free.
final logCountProvider = Provider<int>(
  (ref) => ref.watch(logEntriesProvider).asData?.value.length ?? 0,
);

/// Dismissed for this session. Deliberately not persisted: "not now" means not
/// now, and a permanent answer is what the switch on the card is for.
class PromptDismissedNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void dismiss() => state = true;
}

final promptDismissedProvider = NotifierProvider<PromptDismissedNotifier, bool>(
  PromptDismissedNotifier.new,
);

/// Ask for a reading, or don't.
///
/// Arriving somewhere and leaving after a stay are the two moments when a level
/// reading is both accurate and cheap to give — the van is still, and the user
/// is already thinking about water. Log frequency is the single biggest lever on
/// how fast the model converges (see P5's backtest: observation *count*, not
/// observation precision), so this is the highest-value interruption the app
/// has. It is also the only one, and it is capped four ways:
///
///  * the switch — off means never;
///  * quiet hours — nothing between 21:00 and 08:00 local;
///  * frequency — nothing if anything was logged in the last 20 hours, which
///    also means acting on the prompt silences it;
///  * dismissal — "not now" holds for the session.
///
/// Null means say nothing. There is no fallback prompt, no nag, and no second
/// ask: a transition that was dismissed does not come back.
final dwellPromptProvider = Provider<DwellEvent?>((ref) {
  if (!ref.watch(vanStateProvider).passiveObservation) return null;
  if (ref.watch(promptDismissedProvider)) return null;

  // Ticking, so quiet hours are evaluated against the hour it *is* rather than
  // the hour the dashboard was opened.
  final now = ref.watch(nowProvider).toLocal();
  if (inQuietHours(now)) return null;

  final entries = ref.watch(logEntriesProvider).asData?.value ?? const [];
  if (entries.isNotEmpty &&
      now.toUtc().difference(entries.first.occurredAt) < _promptCooldown) {
    return null;
  }

  final days =
      (ref.watch(dayContextsProvider).asData?.value ??
              const <DateTime, DayContext>{})
          .values
          .toList()
        ..sort((a, b) => a.day.compareTo(b.day));

  final today = ref.watch(todayProvider);
  final recent = dwellTransitions(
    days,
  ).where((t) => today.difference(t.day).inDays.abs() <= 1);
  return recent.isEmpty ? null : recent.last.event;
});

/// Long enough that logging the fill silences the prompt for the rest of the
/// day, short enough that tomorrow's departure can still ask.
const _promptCooldown = Duration(hours: 20);

// The soft lock, the paywall dismissal and the selected plan live in
// `account_providers.dart`, next to the entitlement they are decided from.
