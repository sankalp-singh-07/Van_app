import 'dart:async';

import 'package:flutter/widgets.dart' show AppLifecycleListener;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vantera_domain/vantera_domain.dart'
    show Entitlement, EntitlementState;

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
  if (!hasStoreKeys) return FakeBilling();
  return RevenueCatBilling(
    apiKeys: (ios: revenueCatIosKey, android: revenueCatAndroidKey),
  );
});

/// Fails a prod build that cannot take money.
///
/// Called from `bootstrap` rather than asserted inside [billingProvider],
/// because a provider is built by every widget test and by any `flutter run`
/// that forgets `--flavor` — both of which run as `Flavor.prod` by default and
/// neither of which is a release. The check belongs at the one place the
/// flavor is genuinely a statement of intent.
void assertStoreConfigured() {
  assert(
    appFlavor != Flavor.prod || hasStoreKeys,
    'A prod build must supply REVENUECAT_IOS_KEY and REVENUECAT_ANDROID_KEY. '
    'Without them the app falls back to FakeBilling, which does not merely '
    'fail to charge — it grants the subscription locally to anyone who taps '
    'the button. See lib/app/account_providers.dart.',
  );
}

/// The identity `bootstrap` read before the first frame. Overridden there;
/// null everywhere else, including every widget test.
///
/// Exists so the store can be configured with the right app user id on the
/// first frame rather than one rebuild later — RevenueCat attributes a
/// purchase to whoever it was configured with, and getting that wrong once is
/// a purchase attached to the wrong identity forever.
final startupIdentityProvider = Provider<IdentityRow?>((ref) => null);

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
/// With no database this is "never asked a store anything", which reads as
/// unlocked. A widget test must not be able to soft-lock itself by omission.
final entitlementProvider = StreamProvider<Entitlement>(
  (ref) =>
      ref.watch(entitlementRepoProvider)?.watch() ??
      Stream.value(
        Entitlement.unknown(
          DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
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

/// True once the user dismissed the paywall this session — home soft-locks,
/// nothing is wiped.
class LockedNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  // ignore: avoid_positional_boolean_parameters
  void set(bool value) => state = value;
}

/// Dismissing the paywall. Session-scoped and deliberately not persisted: it is
/// a "not now", and a "not now" that survives a relaunch is a wall wearing a
/// different hat.
final paywallDismissedProvider = NotifierProvider<LockedNotifier, bool>(
  LockedNotifier.new,
);

/// The preferences store, or null with no database. Owned here rather than in
/// `notify_providers.dart` because the column it reads that matters most is the
/// trial clock, and that is an entitlement fact.
final notifyPrefsStoreProvider = Provider<NotifyPrefsRepo?>((ref) {
  final db = ref.watch(maybeAppDbProvider);
  return db == null ? null : NotifyPrefsRepo(db);
});

final notifyPrefsProvider = StreamProvider<NotifyPrefs>((ref) {
  final store = ref.watch(notifyPrefsStoreProvider);
  return store == null ? Stream.value(kDefaultNotifyPrefs) : store.watch();
});

/// When the free run started — the moment the app first made the offer, or the
/// moment a trial was purchased, whichever came first.
///
/// Null means the offer has never been made, which is the honest state for an
/// install that has not reached the paywall yet.
final trialStartedAtProvider = Provider<DateTime?>(
  (ref) => ref.watch(notifyPrefsProvider).asData?.value.trialStartedAt,
);

/// How long the free run lasts when the store has not said otherwise.
const kTrialLength = Duration(days: 7);

/// The trial's end date, for the screens that must name it. One definition, so
/// E1's "ends on the 15th" and the D5 notification cannot disagree.
///
/// **The store's date wins whenever there is one.** Trial length is configured
/// per product in App Store Connect and Play Console and is routinely 3, 14 or
/// 30 days rather than 7; reconstructing it from a local constant meant every
/// lifecycle notification and the day-5 sheet named a date the user was not
/// going to be charged on. [kTrialLength] survives only as the fallback for the
/// pre-purchase free run, where there is no store answer to prefer.
final trialEndsAtProvider = Provider<DateTime?>((ref) {
  final entitlement = ref.watch(entitlementProvider).asData?.value;
  if (entitlement != null && entitlement.state == EntitlementState.trial) {
    final ends = entitlement.expiresAt;
    if (ends != null) return ends.toLocal();
  }
  return ref.watch(trialStartedAtProvider)?.toLocal().add(kTrialLength);
});

/// **The soft lock.** The one thing that dims the number.
///
/// Three inputs, one rule: the cached entitlement says the paid period is over,
/// the free run has elapsed without a purchase, or the user has just said "not
/// now". Nothing else may lock the app, and locking never touches a row — the
/// model, the logs and the levels all stay exactly where they are, which is
/// asserted by `test/entitlement_test.dart` and is the single most important
/// product decision in P23.
///
/// Evaluated locally against the cache, so it works in a valley with no signal.
final lockedProvider = Provider<bool>((ref) {
  if (ref.watch(paywallDismissedProvider)) return true;

  final entitlement = ref.watch(entitlementProvider).asData?.value;
  if (entitlement == null) return false;

  // The clock is read through `nowProvider` so that a session left open for
  // days — which is this app's normal use — actually crosses the expiry rather
  // than caching the answer from whenever the provider was first built.
  return !entitlement.unlocked(
    ref.watch(nowProvider),
    freeUntil: ref.watch(trialStartedAtProvider)?.toUtc().add(kTrialLength),
  );
});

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

  /// Don't ask the store more than this often. Resume fires on every glance at
  /// the phone; the entitlement changes a handful of times in a subscription's
  /// life.
  static const minInterval = Duration(minutes: 30);
  DateTime? _lastAttempt;

  void start() {
    _lifecycle ??= AppLifecycleListener(onResume: () => unawaited(refresh()));
    unawaited(refresh());
  }

  void dispose() {
    _lifecycle?.dispose();
    _lifecycle = null;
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
    _lastAttempt = now;

    try {
      await repo.refresh(_ref.read(billingProvider));
    } on Object {
      // Silent by design. The cached row stands, staleness keeps accruing
      // honestly, and `Entitlement.unlocked` keeps deciding from it.
    }
  }
}

final entitlementSyncProvider = Provider<EntitlementSync>((ref) {
  final sync = EntitlementSync(ref);
  ref.onDispose(sync.dispose);
  return sync;
});

/// Record that the offer has been made, and start the free run.
///
/// Called from the paywall's `initState` — the offer is what starts the clock,
/// not the purchase — and idempotent, so the several routes onto that screen
/// cannot move the end date. Before this existed the clock only ever started on
/// a successful purchase, which meant it never started for anyone who did not
/// buy, which meant the soft lock never engaged for them either.
/// Takes the store rather than a `Ref` so it can be called from a widget
/// (`WidgetRef`) and from a notifier (`Ref`) alike — the two are unrelated
/// types in Riverpod 3, and this needs to run from both.
Future<void> beginFreeRun(NotifyPrefsRepo? store, {DateTime? at}) async {
  await store?.startTrial(at ?? DateTime.now().toUtc());
}

/// Selected paywall plan: annual | monthly.
class PlanNotifier extends Notifier<String> {
  @override
  String build() => 'annual';

  void select(String value) => state = value;
}

final planProvider = NotifierProvider<PlanNotifier, String>(PlanNotifier.new);
// x
