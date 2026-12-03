// The paywall gate and the trial clock, split out of `account_providers.dart`
// purely for size.
//
// A `part`, not a separate library: these providers are imported from
// `app/account_providers.dart` across the app, and moving them to another
// file must not move the import.
part of 'account_providers.dart';

/// True once the user dismissed the paywall this session — the gates close,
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
///
/// Capped: max 2 dismissals per session (see [paywallDismissCountProvider]).
/// The close button stops dismissing after that — the hard paywall stays,
/// the loop does not.
final paywallDismissedProvider = NotifierProvider<LockedNotifier, bool>(
  LockedNotifier.new,
);

/// How many times the paywall was dismissed this session. Incremented by the
/// close button alongside [paywallDismissedProvider]; read to cap the
/// dismiss loop. Session-scoped like the dismissal itself.
class DismissCountNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void increment() => state++;
  void reset() => state = 0;
}

final paywallDismissCountProvider = NotifierProvider<DismissCountNotifier, int>(
  DismissCountNotifier.new,
);

/// Max dismissals per session before the close button stops dismissing.
/// Further taps stay on the paywall (hard gate preserved).
const kMaxPaywallDismissals = 2;

/// When the paywall was last dismissed this session. Written by the close
/// button alongside [paywallDismissCountProvider]; session-scoped and
/// deliberately not persisted like the dismissal itself — a relaunch restores
/// the real paywall.
class PaywallLastDismissedAtNotifier extends Notifier<DateTime?> {
  @override
  DateTime? build() => null;

  void set(DateTime at) => state = at;
  void clear() => state = null;
}

final paywallLastDismissedAtProvider =
    NotifierProvider<PaywallLastDismissedAtNotifier, DateTime?>(
      PaywallLastDismissedAtNotifier.new,
    );

/// Minimum age of a dismissal before an auto re-prompt may fire.
const kPaywallRepromptCooldown = Duration(hours: 24);

/// Whether an auto re-prompt may fire: a previous dismissal exists and is at
/// least [kPaywallRepromptCooldown] old. Pure, so tests assert the rule
/// without a container.
///
/// Usage contract (comment only — no caller auto-navigates yet): a future
/// caller may auto-prompt at most 1/day, only on an intent-gated entry
/// (foreground resume into a gated intent, never a bare timer), via
/// `shouldAutoReprompt(ref.read(nowProvider),
/// ref.read(paywallLastDismissedAtProvider),
/// ref.read(paywallDismissCountProvider))`. Manual gate taps are never
/// throttled by this, and the MyData / Diagnostics exits stay visible
/// regardless. Do NOT implement a foreground auto-go here.
bool shouldAutoReprompt(DateTime now, DateTime? lastDismiss, int count) {
  if (count <= 0 || lastDismiss == null) return false;
  return now.difference(lastDismiss) >= kPaywallRepromptCooldown;
}

/// **Debug-only paywall skip.** Set by the SKIP button on the paywall; read by
/// [lockedProvider] and nowhere else.
///
/// Not present in a release binary. Its one read is behind a `kDebugMode &&`,
/// and `kDebugMode` is a compile-time const — the AOT compiler folds the branch
/// away, which makes this provider unreachable, which is how it and the button
/// that sets it get tree-shaken out. Verified against the AOT snapshot, all
/// three flavors and all three ABIs — the control string is a paywall label
/// that must be present, so a zero on both lines means the grep is broken
/// rather than the build clean:
///
///     flutter build apk --release --flavor prod
///     for f in $(find build -name libapp.so -path '*Release*'); do
///       grep -ac 'HOW THE FREE TRIAL WORKS' "$f"   # 1 — control
///       grep -ac 'SKIP PAYWALL'             "$f"   # 0 — the button
///       grep -ac 'debugSkipPaywall'         "$f"   # 0 — this provider
///     done
///
/// Session-scoped for the same reason [paywallDismissedProvider] is: a relaunch
/// puts the real paywall back, so nobody develops for a week against an app
/// they have silently unlocked forever.
final debugSkipPaywallProvider = NotifierProvider<LockedNotifier, bool>(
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

/// What the app has already said to this install: the day-over-day baseline and
/// the widget prompt's dismissal.
///
/// Same store, separate stream, because they answer to different rules — see
/// `FirstRunMarking`. Defaults with no database, which is a widget test: with
/// no marks nothing is suppressed and nothing is compared, and both cards
/// render nothing rather than guessing.
final firstRunMarksProvider = StreamProvider<FirstRunMarks>((ref) {
  final store = ref.watch(notifyPrefsStoreProvider);
  return store == null
      ? Stream.value(kDefaultFirstRunMarks)
      : store.watchMarks();
});

/// When the trial started — now strictly the moment a trial was *purchased*.
///
/// It used to also be set the first time the paywall was shown, because the
/// card-free free run had to start somewhere. ADR 0024 removed that run, so
/// the only writer left is [PurchaseController], and the column means what its
/// name says again. Null therefore means "no trial has ever started", which is
/// what the lifecycle notifications want.
final trialStartedAtProvider = Provider<DateTime?>(
  (ref) => ref.watch(notifyPrefsProvider).asData?.value.trialStartedAt,
);

/// The trial's end date, for the screens that must name it. One definition, so
/// E1's "ends on the 15th" and the D5 notification cannot disagree.
///
/// **The store's date wins whenever there is one.** Trial length is configured
/// per product in App Store Connect and Play Console and is routinely 3, 14 or
/// 30 days rather than 7; reconstructing it from a local constant meant every
/// lifecycle notification and the day-5 sheet named a date the user was not
/// going to be charged on.
///
/// **Null outside a running trial.** It used to fabricate `trial started +
/// kTrialLength` for every other state — an expired trial rendered as ending
/// next week. A date about money that the store never said is not a fallback,
/// it is a lie; consumers already render nothing when this is null
/// (`TrialSheet`), so they now get the chance to.
final trialEndsAtProvider = Provider<DateTime?>((ref) {
  final entitlement = ref.watch(entitlementProvider).asData?.value;
  if (entitlement == null || entitlement.state != EntitlementState.trial) {
    return null;
  }
  return entitlement.expiresAt?.toLocal();
});

/// **The lock.** The one thing that decides whether a paid feature is shown.
///
/// Two inputs, one rule: the cached entitlement says nothing is paid for, or
/// the user has just said "not now". Nothing else may lock the app.
///
/// Locking never touches a row. Under ADR 0024 it withholds *features* rather
/// than dimming a number, but the guarantee underneath is unchanged and still
/// asserted by `test/entitlement_test.dart`: the model, the logs and the levels
/// stay exactly where they are, and the data-export route stays outside the
/// gate so a locked user can always take them elsewhere.
///
/// Evaluated locally against the cache, so it works in a valley with no signal.
final lockedProvider = Provider<bool>((ref) {
  // Gated here rather than by writing a fake entitlement row, because the row
  // is what `EntitlementSync` overwrites from the store on the next resume —
  // a skip that re-locks itself a few minutes later is worse than none.
  // DEBUG skip stays: debug-only, tree-shaken in release (see above).
  if (kDebugMode && ref.watch(debugSkipPaywallProvider)) return false;

  if (ref.watch(paywallDismissedProvider)) return true;

  // Explicit loading, not kReleaseMode: with no database at all (widget
  // test, database-less run) fail open; with a real store but no row yet
  // (first frames while the drift watch lands) fail closed — the startup
  // row normally covers that window, and falling through to "unlocked"
  // flashed every gate open on cold start.
  final async = ref.watch(entitlementProvider);
  final entitlement =
      async.asData?.value ?? ref.watch(startupEntitlementProvider);
  if (entitlement == null) {
    return ref.watch(entitlementRepoProvider) != null;
  }

  // The clock is read through `nowProvider` so that a session left open for
  // days — which is this app's normal use — actually crosses the expiry rather
  // than caching the answer from whenever the provider was first built.
  return !entitlement.unlocked(ref.watch(nowProvider));
});
