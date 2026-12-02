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

import '../notify/gateway.dart';
import '../repo/notification_repo.dart';
import 'account_providers.dart';
import 'data_providers.dart';
import 'forecast_providers.dart';
import 'providers.dart';
import 'router.dart';

final notificationRepoProvider = Provider<NotificationRepo>(
  (ref) => NotificationRepo(ref.watch(appDbProvider)),
);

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
  final now = DateTime.now();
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
    // No trial or billing notifications. Nothing the app can say about an
    // ending subscription is anything but a churn prompt.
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

  /// Idempotent, and a no-op with no database — every widget test, where there
  /// is no profile row to hold a preference and no ledger to cap against.
  Future<void> start() async {
    if (_started || _ref.read(maybeAppDbProvider) == null) return;
    _started = true;

    await _ref
        .read(notificationGatewayProvider)
        .init(onTapRoute: (route) => appRouter?.go(route));
    await _ref.read(notificationRepoProvider).sweep(DateTime.now());

    _sub = _ref.listen<List<VanNotification>>(
      notificationCandidatesProvider,
      (_, _) => _schedule(),
      fireImmediately: true,
    );
    // The switches are not an input to the candidate list — they are a gate on
    // it — so a change to them has to trigger a run of its own. This is what
    // makes "opt-out is respected within one app session" true.
    _ref.listen<NotifySettings>(notifySettingsProvider, (_, _) => _schedule());
  }

  void _schedule() {
    _debounce?.cancel();
    _debounce = Timer(_settle, () => unawaited(reconcile()));
  }

  /// Plan, gate, schedule, record. Safe to call at any time.
  Future<void> reconcile() async {
    if (_ref.read(maybeAppDbProvider) == null) return;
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

    final now = DateTime.now();
    final repo = _ref.read(notificationRepoProvider);
    final wanted = applyPolicy(
      _ref.read(notificationCandidatesProvider),
      settings: settings,
      alreadyScheduled: await repo.scheduledKeys(),
      recentOperational: await repo.recentOperational(now),
      now: now,
    );
    if (wanted.isEmpty) return;

    await gateway.sync(wanted);
    await repo.record(wanted, now: now);
  }

  /// The permission ask, at the first genuine value moment — see
  /// `LogRepo`'s callers. Once, ever; the answer is the OS's to keep.
  Future<void> askPermission() async {
    final store = _ref.read(notifyPrefsStoreProvider);
    if (store == null) return;
    if ((await store.read()).permissionAsked) return;

    await _ref.read(notificationGatewayProvider).init();
    await _ref.read(notificationGatewayProvider).requestPermission();
    // Marked whatever the answer was. "Asked" is about us, not about them, and
    // re-asking a user who said no is the behaviour this flag exists to stop.
    await store.markPermissionAsked();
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
// x
