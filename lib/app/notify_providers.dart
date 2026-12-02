/// P18 · what the app says when it is closed, and who decided it could.
///
/// The chain is: model → candidates → policy → OS. Every link is a provider so
/// that the first two can be read in a test without a platform channel, and so
/// that the *only* thing the widget layer knows about notifications is a
/// settings card and one permission ask.
library;

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vantera_domain/vantera_domain.dart';

import '../diagnostics/reporter.dart';
import '../notify/gateway.dart';
import '../repo/notification_repo.dart';
import 'account_providers.dart';
import 'clock.dart';
import 'data_providers.dart';
import 'forecast_providers.dart';
import 'providers.dart';
import 'router.dart';

final notificationRepoProvider = Provider<NotificationRepo>(
  (ref) => NotificationRepo(ref.watch(appDbProvider)),
);

/// The OS's actual answer to the permission ask, cached until invalidated —
// the settings card reads this rather than pretending `permissionAsked` is
/// the whole truth.
///
/// Null means unknown (platform could not say, or no plugin yet): an unknown
/// state must not nag, but it must not read as granted either — the card
/// shows a loading/unknown state for null and only the off-state for false.
final notificationPermissionProvider = FutureProvider<bool?>((ref) async {
  return await ref.read(notificationGatewayProvider).notificationsGranted();
});

// `notifyPrefsProvider` and `notifyPrefsStoreProvider` live in
// `account_providers.dart` — they carry the trial clock, which is an
// entitlement fact that notifications happen to consume, and keeping both here
// made the entitlement decision and the trial clock import each other.

final notifySettingsProvider = Provider<NotifySettings>(
  (ref) =>
      ref.watch(notifyPrefsProvider).asData?.value.settings ??
      const NotifySettings(),
);

// The trial clock lives in `account_providers.dart`, next to the entitlement it
// is part of. Notifications consume it; they do not own it.

/// **The D4 event.** Learning has moved the number enough to be worth saying.
///
/// Straight out of P5's `detectShift`, over the binding resource only — a shift
/// in something that was never the constraint has not changed anyone's day and
/// is not worth a card. Null is overwhelmingly the common answer.
final rateShiftProvider = Provider<RateShift?>((ref) {
  final key = ref.watch(autonomyProvider).binding.key;
  final estimate = ref.watch(learnedRatesProvider).byResource[key];
  if (estimate == null) return null;

  return detectShift(
    resource: key,
    estimate: estimate,
    priorRatePerDay: ref.watch(priorAutonomyProvider).byKey(key).ratePerDay,
    capacity: resourceCapacities(ref.watch(vanStateProvider))[key] ?? 0,
  );
});

/// Everything the app *would* say, before the policy gate.
///
/// Recomputed whenever the model changes, which is what makes these
/// notifications facts about the van rather than entries in a calendar: a
/// logged fill that moves the constraint moves the notification with it.
final notificationCandidatesProvider = Provider<List<VanNotification>>((ref) {
  final formats = ref.watch(formatsProvider);
  final now = ref.watch(nowProvider);
  final stopFor = ref.watch(stopLookupProvider);

  return [
    ...operationalAlerts(
      plan: ref.watch(weekPlanProvider),
      capacities: resourceCapacities(ref.watch(vanStateProvider)),
      stopFor: (key) {
        final r = stopFor(key);
        return r == null
            ? null
            : (
                name: r.point.name,
                km: r.detourKm,
                minutes: r.isRouted ? r.detourMinutes() : null,
              );
      },
      formats: formats,
      now: now,
    ),
    // Operational only. Nothing here says anything about the trial ending or a
    // subscription renewing — see the note at the foot of `notification_copy`.
  ];
});

/// Drives the OS scheduler from the model.
///
/// Started once, from `HomeShell`, for the same reason the motion sampler and
/// the weather sync are: this is the first moment the app is past onboarding
/// and genuinely in use.
class NotificationScheduler {
  NotificationScheduler(this._ref);

  final Ref _ref;

  ProviderSubscription<List<VanNotification>>? _sub;
  bool _started = false;

  /// Coalesces the burst of provider rebuilds a single log write causes — the
  /// level table, the estimator and the plan all change within a frame or two
  /// of each other, and rescheduling three times would be three ledger writes
  /// for one fact.
  Timer? _debounce;
  static const _settle = Duration(seconds: 2);
  Duration? _lastOffset;

  /// Idempotent, and a no-op with no database — every widget test, where there
  /// is no profile row to hold a preference and no ledger to cap against.
  Future<void> start() async {
    if (_started || _ref.read(maybeAppDbProvider) == null) return;
    _started = true;
    try {
      await _start();
    } catch (e, s) {
      // First-frame platform touches (init, the first sweep): a dead channel
      // on a cold start reads as "no notifications yet", never as a crash.
      Reporter.instance.report(e, stack: s);
    }
  }

  Future<void> _start() async {
    await _ref
        .read(notificationGatewayProvider)
        .init(
          onTapRoute: (route) {
            final clean = NotificationGateway.sanitizeRoute(route);
            appRouter?.go(clean);
          },
        );
    await _ref.read(notificationRepoProvider).sweep(_ref.read(nowProvider));

    _sub = _ref.listen<List<VanNotification>>(
      notificationCandidatesProvider,
      (_, _) => _schedule(),
      fireImmediately: true,
    );
    // The switches are not an input to the candidate list — they are a gate on
    // it — so a change to them has to trigger a run of its own. This is what
    // makes "opt-out is respected within one app session" true.
    _ref.listen<NotifySettings>(notifySettingsProvider, (_, _) => _schedule());
    // TZ change: a wall-clock promise must move with the zone. The offset
    // changing under the same instant means travel or DST, so re-resolve the
    // zone and reschedule rather than firing at the old wall time.
    _lastOffset = _ref.read(nowProvider).timeZoneOffset;
    _ref.listen<DateTime>(nowProvider, (_, next) async {
      if (next.timeZoneOffset != _lastOffset) {
        _lastOffset = next.timeZoneOffset;
        try {
          await _ref.read(notificationGatewayProvider).refreshTimezone();
        } catch (e, s) {
          Reporter.instance.report(e, stack: s);
        }
        await reconcile();
      }
    });
  }

  void _schedule() {
    _debounce?.cancel();
    _debounce = Timer(_settle, () => unawaited(reconcile()));
  }

  /// Plan, gate, schedule, record. Safe to call at any time.
  Future<void> reconcile() async {
    if (_ref.read(maybeAppDbProvider) == null) return;
    try {
      await _reconcile();
    } catch (e, s) {
      // A closed DB or a dead channel mid-schedule degrades to "nothing
      // scheduled", never an unhandled error out of a debounce timer.
      Reporter.instance.report(e, stack: s);
    }
  }

  Future<void> _reconcile() async {
    final settings = _ref.read(notifySettingsProvider);
    final gateway = _ref.read(notificationGatewayProvider);

    // The global off, honoured immediately and including anything already
    // pending. Turning the switches back on does not resurrect them: the ledger
    // is cleared too, so what gets scheduled next is planned from the model as
    // it is *then*, not as it was when the user opted out.
    if (settings.silent) {
      await gateway.cancelAll();
      await _ref.read(notificationRepoProvider).clear();
      return;
    }
    // Nothing is scheduled before the user has been asked. Not "before they
    // said yes" — the OS holds that answer and refuses silently — but the ask
    // is ours, and scheduling ahead of it is how an app ends up delivering a
    // notification the user was never offered the chance to decline.
    final asked =
        _ref.read(notifyPrefsProvider).asData?.value.permissionAsked ?? false;
    if (!asked) return;

    // The other half of the same honesty rule: "asked" is about us, and the
    // OS can have said no — or been turned off since. It drops everything
    // silently, so scheduling into a dead permission would pretend success.
    // Take down anything already pending and let the settings card explain.
    if (await gateway.notificationsGranted() == false) {
      await gateway.cancelAll();
      return;
    }

    final now = _ref.read(nowProvider);
    final repo = _ref.read(notificationRepoProvider);
    final wanted = applyPolicy(
      _ref.read(notificationCandidatesProvider),
      settings: settings,
      alreadyScheduled: await repo.scheduledKeys(now: now),
      recentOperational: await repo.recentOperational(now),
      // Read rather than watched: this runs on a model change, and the
      // entitlement is re-read every time it does. Watching it here would
      // rebuild the scheduler rather than the schedule.
      locked: _ref.read(lockedProvider),
      now: now,
    );
    // Always sync, even when empty: an empty sync prunes the ledger's ghosts
    // from the OS (a model change that removes a fact must take down its
    // pending notification in the same call). Ledger write is gated on sync
    // success, so a failed schedule never records what never fired.
    try {
      await gateway.sync(wanted);
    } catch (e, s) {
      Reporter.instance.report(e, stack: s);
      return;
    }
    try {
      await repo.record(wanted, now: now);
    } catch (e, s) {
      Reporter.instance.report(e, stack: s);
    }
  }

  /// The permission ask, at the first genuine value moment — see
  /// `LogRepo`'s callers. Once, ever; the answer is the OS's to keep.
  Future<void> askPermission() async {
    if (_ref.read(notifyPrefsStoreProvider) == null) return;
    try {
      await _askPermission();
    } catch (e, s) {
      // First-run-only channel and DB touches (init, the OS dialog, the
      // first ledger write): a failure leaves `permissionAsked` false so the
      // log-sheet fallback can retry, and never an unhandled error out of a
      // fire-and-forget tap.
      Reporter.instance.report(e, stack: s);
    }
  }

  Future<void> _askPermission() async {
    final store = _ref.read(notifyPrefsStoreProvider);
    if (store == null) return;
    if ((await store.read()).permissionAsked) return;

    await _ref.read(notificationGatewayProvider).init();
    // The bool answer is deliberately not branched on here: a denial is not
    // "resolved", it stays visible via `notificationPermissionProvider ==
    // false`, which the settings card renders as "Notifications off — Open
    // Settings". Re-prompting is the OS's decision, not ours.
    await _ref.read(notificationGatewayProvider).requestPermission();
    // Marked whatever the answer was. "Asked" is about us, not about them, and
    // re-asking a user who said no is the behaviour this flag exists to stop.
    // A denial is not "resolved": it stays visible via
    // `notificationPermissionProvider == false`, which is what the settings
    // card renders as "Notifications off — Open Settings".
    await store.markPermissionAsked();
    // The card reads the OS's answer, which just changed.
    _ref.invalidate(notificationPermissionProvider);
    await reconcile();
  }

  void dispose() {
    _debounce?.cancel();
    _sub?.close();
  }
}

final notificationGatewayProvider = Provider<NotificationGateway>(
  (ref) => NotificationGateway(),
);

final notificationSchedulerProvider = Provider<NotificationScheduler>((ref) {
  final s = NotificationScheduler(ref);
  ref.onDispose(s.dispose);
  return s;
});

/// Cold-start notification payload, for bootstrap's `initialLocation`.
///
/// The gateway already handles warm taps (`NotificationScheduler.start`) and
/// cold taps that land on home (its `getNotificationAppLaunchDetails` check).
/// When the app launches on onboarding, `HomeShell` never mounts so that
/// check never runs and the payload is lost. Builder A calls this before
/// `createRouter` and prefers its result over [Routes.resumeTarget].
///
/// Reuses `NotificationGateway.init` (no new plugin code): the first init
/// captures the cold payload, the scheduler's later init overwrites the tap
/// callback for warm taps. Fail-open: null on any platform error.
Future<String?> readColdNotificationRoute([
  NotificationGateway? gateway,
]) async {
  try {
    String? cold;
    await (gateway ?? NotificationGateway()).init(
      onTapRoute: (route) => cold ??= route,
    );
    if (cold == null || cold!.isEmpty) return null;
    // Allowlist + strip query: a cold tap with an unknown or parameterised
    // route falls through to resume rather than navigating nowhere.
    final clean = NotificationGateway.sanitizeRoute(cold);
    if (clean == '/home' && cold != '/home' && !cold!.startsWith('/home?')) {
      // sanitizeRoute falls back to home for unknown; treat unknown as no
      // cold route so resume logic applies, unless the payload really was
      // home. Query is already stripped by sanitize.
      final path = cold!.split('?').first;
      if (!Routes.isKnownPath(path) &&
          !(path.startsWith('/service/') ||
              path.startsWith('/stop/') ||
              path.startsWith('/resource/'))) {
        return null;
      }
    }
    return clean;
  } catch (_) {
    return null;
  }
}

/// `initialLocation` with a cold payload winning over resume.
///
/// Unknown/empty payloads fall through to [Routes.resumeTarget]; callers
/// should additionally guard incomplete onboarding (see integrator patch).
String resolveInitialLocationWithCold(
  String? coldRoute,
  String? step, {
  bool hasProfile = false,
}) {
  if (coldRoute != null && coldRoute.isNotEmpty) {
    final clean = NotificationGateway.sanitizeRoute(coldRoute);
    // sanitizeRoute maps unknown to /home; only honour known paths directly,
    // otherwise fall through to resume so an old widget link cannot strand
    // onboarding.
    final path = coldRoute.split('?').first;
    if (Routes.isKnownPath(path) ||
        path.startsWith('/service/') ||
        path.startsWith('/stop/') ||
        path.startsWith('/resource/')) {
      return clean;
    }
  }
  return Routes.resumeTarget(step, hasProfile: hasProfile);
}
