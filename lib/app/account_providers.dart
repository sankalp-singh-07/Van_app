import 'dart:async';

import 'package:flutter/foundation.dart' show kDebugMode, kReleaseMode;
import 'package:flutter/widgets.dart' show AppLifecycleListener;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vantera_domain/vantera_domain.dart'
    show Entitlement, EntitlementState;

import '../analytics/analytics.dart';
import '../analytics/events.dart' show Event, bucketDays;
import '../auth/auth_api.dart';
import '../auth/fake_auth_api.dart';
import '../auth/http_auth_api.dart';
import '../billing/billing_api.dart';
import '../billing/fake_billing.dart';
import '../billing/revenuecat_billing.dart';
import '../data/app_db.dart';
import '../flavor.dart';
import '../repo/entitlement_repo.dart';
import '../repo/identity_repo.dart';
import '../repo/notify_prefs_repo.dart';
import '../sync/api_client.dart';
import '../sync/pull_worker.dart';
import 'clock.dart';
import 'data_providers.dart';

part 'account_gates.dart';

/// P21 identity and P23 entitlement, kept in their own file because they are
/// the only providers in the app whose value can change what a *paid* feature
/// does — and that is worth being able to find.

final apiClientProvider = Provider<ApiClient>(
  (ref) => ApiClient(ref.watch(appDbProvider)),
);

/// Sign-in. Overridden in tests with [FakeAuthApi] over a shared `FakeServer`,
/// which is the only way an account-link test can assert what happened to the
/// server's rows.
final authApiProvider = Provider<AuthApi>(
  (ref) => HttpAuthApi(ref.watch(apiClientProvider)),
);

/// Null when there is no database — widget tests pump `VanteraApp()` without
/// one, and an app that works anonymously has to work with no store at all
/// before it can claim to work without an account.
final identityRepoProvider = Provider<IdentityRepo?>((ref) {
  final db = ref.watch(maybeAppDbProvider);
  return db == null ? null : IdentityRepo(db, auth: ref.watch(authApiProvider));
});

/// Who this install is. Null in the first milliseconds of the very first
/// launch, before `bootstrap` calls `ensure`, and in any build with no
/// database — every screen treats null as "anonymous", which it is.
final identityProvider = StreamProvider<IdentityRow?>(
  (ref) => ref.watch(identityRepoProvider)?.watch() ?? Stream.value(null),
);

/// True once the user has an account. Almost nothing should care: the whole
/// design is that the app is identical either way.
final signedInProvider = Provider<bool>(
  (ref) => ref.watch(identityProvider).asData?.value?.accountId != null,
);

/// P29 · how many days this install has existed, bucketed, or null when we do
/// not know.
///
/// One definition so that `converted` and `modelBecameMeasured` cannot disagree
/// about how old the same install is. Null for an install that upgraded from
/// schema v7, which has no recorded install date — the events then omit the
/// parameter rather than sending a number that describes the migration.
final daysSinceInstallProvider = Provider<String?>((ref) {
  final installed = ref.watch(identityProvider).asData?.value?.installedAt;
  if (installed == null) return null;
  return bucketDays(ref.watch(nowProvider).difference(installed).inDays);
});

/// The RevenueCat public SDK keys, supplied at build time.
///
/// Public by design — the secret half lives in the Worker, which is what
/// validates receipts and answers webhooks — but still injected rather than
/// checked in, so a fork or a leaked repo carries no live store identity and
/// a developer build cannot accidentally transact against production.
///
///     flutter build appbundle --flavor prod \
///       --dart-define=REVENUECAT_ANDROID_KEY=goog_xxx \
///       --dart-define=REVENUECAT_IOS_KEY=appl_xxx
const revenueCatIosKey = String.fromEnvironment('REVENUECAT_IOS_KEY');
const revenueCatAndroidKey = String.fromEnvironment('REVENUECAT_ANDROID_KEY');

/// Whether this build can actually take money.
bool get hasStoreKeys =>
    revenueCatIosKey.isNotEmpty && revenueCatAndroidKey.isNotEmpty;

/// The store.
///
/// **A prod build without keys is a build error, not a silent downgrade.**
/// `FakeBilling.purchase()` returns a fully-populated entitlement without
/// contacting anything, and `PurchaseController` writes whatever it is handed
/// straight to the entitlement table — so a prod binary wired to the fake does
/// not merely fail to charge, it grants the subscription for free to everyone
/// who taps the button. That failure is silent, ships cleanly, and is only
/// discovered by reading the revenue report. The assert is the whole point.
final billingProvider = Provider<BillingApi>((ref) {
  if (!hasStoreKeys) {
    if (kReleaseMode) {
      throw StateError(
        'A release build must supply REVENUECAT_IOS_KEY and '
        'REVENUECAT_ANDROID_KEY. See lib/app/account_providers.dart.',
      );
    }
    return FakeBilling();
  }
  return RevenueCatBilling(
    apiKeys: (ios: revenueCatIosKey, android: revenueCatAndroidKey),
  );
});

/// Fails a prod build that cannot take money.
///
/// A real throw gated on [kReleaseMode], not an `assert`. An assert was exactly
/// backwards: it is compiled out of the release build that can actually charge
/// someone — the only build where a fake store is a revenue bug — and it fired
/// on every `flutter run` that forgets `--flavor`, which runs as `Flavor.prod`
/// by default. That killed the app on the recovery screen for the one case that
/// was never a problem, and shipped silently for the case that was.
///
/// Called from `bootstrap` rather than checked inside [billingProvider],
/// because a provider is built by every widget test. The check belongs at the
/// one place the flavor is genuinely a statement of intent.
void checkStoreConfigured() {
  if (kReleaseMode && appFlavor == Flavor.prod && !hasStoreKeys) {
    throw StateError(
      'A prod release must supply REVENUECAT_IOS_KEY and '
      'REVENUECAT_ANDROID_KEY. Without them the app falls back to FakeBilling, '
      'which does not merely fail to charge — it grants the subscription '
      'locally to anyone who taps the button. See '
      'lib/app/account_providers.dart.',
    );
  }
}

/// Fails a prod build that has no backend to sync to.
///
/// Same shape as [checkStoreConfigured], for the same reason — this was an
/// `assert` inside `syncApiProvider` and it was backwards twice over. It is
/// stripped from the release build that can actually lose a user's logs into
/// a `FakeSyncApi` that dies with the process, and it *threw* on every debug
/// `flutter run` that omits `-t lib/main_dev.dart`, because [appFlavor]
/// defaults to prod — killing the app on the recovery screen for the one case
/// where a fake sync target is entirely correct.
void checkBackendConfigured() {
  if (kReleaseMode &&
      appFlavor == Flavor.prod &&
      ApiClient.defaultBaseUrl(appFlavor).isEmpty) {
    throw StateError(
      'A prod release must supply '
      '--dart-define=VANTERA_API_URL=<the deployed vantera-api Worker URL>. '
      'Without it every write is "synced" into an in-process fake that dies '
      'with the process — the header reads ALL SYNCED over data that never '
      'left the phone, and a reinstall loses everything the user logged.',
    );
  }
}

/// The identity `bootstrap` read before the first frame. Overridden there;
/// null everywhere else, including every widget test.
///
/// Exists so the store can be configured with the right app user id on the
/// first frame rather than one rebuild later — RevenueCat attributes a
/// purchase to whoever it was configured with, and getting that wrong once is
/// a purchase attached to the wrong identity forever.
final startupIdentityProvider = Provider<IdentityRow?>((ref) => null);

/// The entitlement `bootstrap` read from the cache before the first frame.
/// Overridden there; null everywhere else, including every widget test.
///
/// Exists for the same reason [startupIdentityProvider] does: [lockedProvider]
/// must answer from the *previous* session's cached row during the first
/// frames, while the drift watch in [entitlementProvider] is still loading —
/// answering "unlocked" in that window flashed every gate open on cold start
/// and slammed it shut a frame later.
final startupEntitlementProvider = Provider<Entitlement?>((ref) => null);

/// Points the store at this install: the account id once linked, the anonymous
/// id before that. Same identity the sync layer uses, so a purchase made
/// anonymously follows the user into their account with no second restore.
final billingConfiguredProvider = FutureProvider<void>((ref) async {
  final identity =
      ref.watch(identityProvider).asData?.value ??
      ref.watch(startupIdentityProvider);
  if (identity == null) return;

  await ref
      .watch(billingProvider)
      .configure(appUserId: identity.accountId ?? identity.anonymousId);
});

final entitlementRepoProvider = Provider<EntitlementRepo?>((ref) {
  final db = ref.watch(maybeAppDbProvider);
  return db == null ? null : EntitlementRepo(db);
});

/// The cached entitlement. Never asks the store — see [EntitlementRepo].
///
/// With no database there is nowhere for a cached entitlement to live, and the
/// app resolves that to **unlocked**. A widget test must not be able to lock
/// itself out by omission, and that mattered more once ADR 0024 made `none`
/// mean locked: `Entitlement.unknown` used to be a harmless default and would
/// now gate every screen in every test that pumps `VanteraApp()` without a
/// store.
///
/// Safe because a real build always has a database — `bootstrap` opens it
/// before the first frame — so this branch is unreachable outside tests and a
/// database-less `flutter run`. The decision that guards revenue is
/// [checkStoreConfigured], which is about the *store*, not about this.
final entitlementProvider = StreamProvider<Entitlement>(
  (ref) =>
      ref.watch(entitlementRepoProvider)?.watch() ??
      Stream.value(
        Entitlement(
          // Fail-closed in release (no DB = locked), fail-open in debug/test
          // so widget tests that pump without a DB don't gate every screen.
          state: kReleaseMode ? EntitlementState.none : EntitlementState.active,
          checkedAt: DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
        ),
      ),
);

/// The other half of sync: what the second phone in the van wrote.
final pullWorkerProvider = Provider<PullWorker>(
  (ref) => PullWorker(ref.watch(appDbProvider), ref.watch(syncApiProvider)),
);

/// The base URL this build talks to. Exposed so the debug screen can show it —
/// "which environment am I on" is the first question of every bug report.
final apiBaseUrlProvider = Provider<String>(
  (ref) => ApiClient.defaultBaseUrl(appFlavor),
);

/// Keeps the cached entitlement from going stale.
///
/// Before this existed the *only* caller of `EntitlementRepo.refresh` was
/// pull-to-refresh on the home tab — which is precisely the gesture a lapsed
/// user has no reason to make. A cancellation, a refund or a failed card
/// therefore never took effect: the cache said `active` and the app believed
/// it, indefinitely.
///
/// Refreshing is safe to do often and safe to fail. `refresh` keeps the cached
/// row untouched when the store cannot be reached, so the offline promise is
/// unaffected — a store SDK that cannot reach its server still never locks a
/// paying user out.
class EntitlementSync {
  EntitlementSync(this._ref);

  final Ref _ref;

  AppLifecycleListener? _lifecycle;
  Future<void>? _inFlight;

  /// The RevenueCat instance, once the push listener is wired — kept so
  /// [dispose] can detach its callback without touching `_ref`, which is dead
  /// by then.
  RevenueCatBilling? _pushed;

  /// Don't ask the store more than this often. Resume fires on every glance at
  /// the phone; the entitlement changes a handful of times in a subscription's
  /// life.
  static const minInterval = Duration(minutes: 30);
  DateTime? _lastAttempt;

  void start() {
    _lifecycle ??= AppLifecycleListener(onResume: () => unawaited(refresh()));
    _listenForPushes();
    unawaited(refresh());
  }

  /// Store pushes — an Ask-to-Buy approval above all — are written to the same
  /// row a refresh writes, so every consumer hears them through the streams it
  /// already watches. Deliberately outside the [minInterval] throttle: a push
  /// *is* the store answering, not us asking again.
  void _listenForPushes() {
    final billing = _ref.read(billingProvider);
    if (billing is! RevenueCatBilling) return;
    _pushed = billing;
    billing.onEntitlementUpdate = (entitlement) {
      final repo = _ref.read(entitlementRepoProvider);
      if (repo != null) {
        unawaited(() async {
          final before = await repo.read();
          await repo.save(entitlement);
          _maybeFireConverted(before: before, after: entitlement);
        }());
      }
      if (entitlement.unlocked(_ref.read(nowProvider))) {
        _ref.read(paywallDismissedProvider.notifier).set(false);
      }
    };
  }

  void dispose() {
    _lifecycle?.dispose();
    _lifecycle = null;
    _pushed?.onEntitlementUpdate = null;
    _pushed = null;
  }

  /// [force] is what pull-to-refresh passes — an explicit user request skips
  /// both the interval and the staleness check.
  Future<void> refresh({bool force = false}) {
    return _inFlight ??= _refresh(force: force).whenComplete(() {
      _inFlight = null;
    });
  }

  Future<void> _refresh({required bool force}) async {
    final repo = _ref.read(entitlementRepoProvider);
    if (repo == null) return;

    final now = _ref.read(nowProvider);
    if (!force) {
      final last = _lastAttempt;
      if (last != null && now.difference(last) < minInterval) return;
    }

    try {
      final before = await repo.read();
      final entitlement = await repo.refresh(_ref.read(billingProvider));
      if (entitlement.unlocked(now)) {
        _ref.read(paywallDismissedProvider.notifier).set(false);
      }
      _maybeFireConverted(before: before, after: entitlement);
      // Only a completed attempt spends the slot. Setting it before the call
      // meant one unreachable store burned thirty minutes of throttle, and a
      // lapsed user staring at a stale entitlement kept refreshing into
      // nothing.
      _lastAttempt = now;
    } on Object {
      // Silent by design. The cached row stands, staleness keeps accruing
      // honestly, `Entitlement.unlocked` keeps deciding from it — and the
      // throttle stays open so the next resume tries again.
    }
  }

  /// Funnel step 7 for conversions the purchase flow never sees.
  ///
  /// [buy] and [restore] report their own outcome, but a trial that becomes
  /// paid on refresh, a reinstall that re-activates from the server, or an
  /// Ask-to-Buy approval landing through the push never passes through them.
  /// Fire [Event.converted] on the none/trial/expired → active transition.
  ///
  /// Keyed per account: [Analytics.trackOnce] without a key is once per
  /// install, so a second account converting on the same install would never
  /// count — and the refresh and the push delivering the same transition
  /// would each count it without the dedup the key gives.
  void _maybeFireConverted({
    required Entitlement before,
    required Entitlement after,
  }) {
    if (after.state != EntitlementState.active) return;
    switch (before.state) {
      case EntitlementState.none:
      case EntitlementState.trial:
      case EntitlementState.expired:
        break;
      case EntitlementState.active:
      case EntitlementState.grace:
        return;
    }
    final identity =
        _ref.read(identityProvider).asData?.value ??
        _ref.read(startupIdentityProvider);
    final accountKey = identity?.accountId ?? identity?.anonymousId;
    final age = _ref.read(daysSinceInstallProvider);
    Analytics.instance.trackOnce(
      Event.converted,
      key: accountKey,
      params: {'plan': after.productId ?? 'restored', 'daysSinceInstall': ?age},
    );
    // STRATEGY 7 · win-back conversion on the refresh/push path (resubscribed
    // from Settings, Ask-to-Buy approved): expired → active outside buy and
    // restore, which report via `_trackReactivated` instead. No `variant` —
    // this layer cannot see the paywall experiment (import cycle), same as
    // `converted` above. Cancelled → renewed is not covered here (the early
    // return for before-active stands); the buy/restore path covers it.
    if (before.state == EntitlementState.expired) {
      Analytics.instance.track(
        Event.reactivated,
        params: {'plan': after.productId ?? 'restored'},
      );
    }
  }
}

final entitlementSyncProvider = Provider<EntitlementSync>((ref) {
  final sync = EntitlementSync(ref);
  ref.onDispose(sync.dispose);
  return sync;
});

/// Record that a trial has started, for the `E2`–`E4` lifecycle notifications.
///
/// **Only a purchase calls this.** It used to also fire from the paywall's
/// `initState`, because the card-free free run needed a clock and showing the
/// offer was the only event available to start it. ADR 0024 removed that run,
/// so the two speculative call sites went with it and the column now records
/// what it is named after.
///
/// Still idempotent (`NotifyPrefsRepo.startTrial` returns early once set), so a
/// restore or a second purchase cannot move the date the notifications count
/// from.
///
/// Takes the store rather than a `Ref` so it can be called from a widget
/// (`WidgetRef`) and from a notifier (`Ref`) alike — the two are unrelated
/// types in Riverpod 3, and this needs to run from both.
Future<void> markTrialStarted(NotifyPrefsRepo? store, {DateTime? at}) async {
  await store?.startTrial(at ?? DateTime.now().toUtc());
}

/// Selected paywall plan: annual | monthly.
class PlanNotifier extends Notifier<String> {
  @override
  String build() => 'annual';

  void select(String value) => state = value;
}

final planProvider = NotifierProvider<PlanNotifier, String>(PlanNotifier.new);
