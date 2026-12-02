/// The five states the app cares about. Anything the store reports that is not
/// one of these maps to the nearest *conservative* neighbour — conservative
/// meaning "in the user's favour", because the cost of wrongly granting access
/// for a few days is a rounding error and the cost of wrongly denying it is a
/// person in a field who paid and cannot see their water level.
///
/// That asymmetry matters *more* under ADR 0024's hard gate, not less: what
/// used to be a dimmed number is now a withheld feature, so every grace below
/// is load-bearing and none of them may be trimmed to tighten the wall.
enum EntitlementState {
  /// Never had anything. Pre-trial, pre-purchase.
  none,

  /// Inside the free trial.
  trial,

  /// Paid and current.
  active,

  /// The store is retrying a payment, or the receipt could not be refreshed.
  /// Full access — see [Entitlement.unlocked].
  grace,

  /// Trial or subscription is over. Soft lock, data intact.
  expired,
}

/// The cached answer to "is this install entitled", and the only input to that
/// decision.
///
/// Cached rather than asked, because entitlement is evaluated in a Pyrenean
/// valley with no signal as often as it is evaluated on wifi. A store SDK that
/// cannot reach its server must never be the reason a paying user loses their
/// tank levels.
class Entitlement {
  const Entitlement({
    required this.state,
    required this.checkedAt,
    this.productId,
    this.expiresAt,
    this.willRenew = false,
    this.trialConsumed = false,
  });

  /// What an install that has never spoken to a store looks like.
  const Entitlement.unknown(this.checkedAt)
    : state = EntitlementState.none,
      productId = null,
      expiresAt = null,
      willRenew = false,
      trialConsumed = false;

  final EntitlementState state;
  final String? productId;
  final DateTime? expiresAt;
  final bool willRenew;

  /// Introductory-offer eligibility as the store reports it. Drives the `D4`
  /// trial-ineligible paywall variant.
  final bool trialConsumed;

  /// When this came from the store. Cache staleness is measured from here, so
  /// a device whose clock has never been set cannot mint unlimited access.
  final DateTime checkedAt;

  /// How long past `expiresAt` a subscription still works while the store
  /// retries the card.
  ///
  /// Apple's billing-retry window runs up to 60 days and Google's up to 30;
  /// 30 covers the common case and is a deliberate under-shoot, because the
  /// store tells us directly when it enters retry ([EntitlementState.grace])
  /// and this constant only has to cover the window in which it has not
  /// managed to tell us yet.
  static const billingGrace = Duration(days: 30);

  /// How long a cached entitlement is trusted with no refresh at all.
  ///
  /// A month off-grid is a normal trip in this app's market, so anything
  /// shorter would soft-lock exactly the user who is furthest from being able
  /// to fix it. Beyond that the cache is treated as unknown rather than as a
  /// denial — see [unlocked].
  static const cacheGrace = Duration(days: 90);

  /// **The single entitlement decision in the app.** Everything else reads
  /// this.
  ///
  /// Locked means the paid features are withheld — see ADR 0024, which
  /// supersedes 0020's soft lock. It still cannot cause a wipe: nothing here
  /// deletes a row, hides a log from an export, or uploads anything. What it
  /// withholds is access, and the paywall copy says exactly that.
  bool unlocked(DateTime now) {
    switch (state) {
      // Never bought anything, and there is no card-free free run any more:
      // the trial is the store's introductory offer, which puts this install
      // in `trial` rather than `none`. The reveal and the screens in front of
      // the paywall are reachable without an entitlement because they are not
      // gated, not because `none` is unlocked.
      case EntitlementState.none:
        return false;

      case EntitlementState.active:
      case EntitlementState.trial:
        final ends = expiresAt;
        if (ends == null) return true;
        if (now.isBefore(ends)) return true;
        // Past the date on a cache we have not been able to refresh. If the
        // store said it would renew, believe it for the retry window: the
        // alternative is locking a paying customer out over a stale cache.
        return willRenew && now.isBefore(ends.add(billingGrace));

      // The store told us it is retrying. That is a billing problem between
      // the user and their bank, not a reason to take the app away.
      case EntitlementState.grace:
        final ends = expiresAt ?? checkedAt;
        return now.isBefore(ends.add(billingGrace));

      case EntitlementState.expired:
        return false;
    }
  }

  /// True when the cached answer is too old to be evidence of anything.
  ///
  /// Not a lockout on its own: a stale cache means "we do not know", and the
  /// app's response to not knowing is to ask the store at the next opportunity
  /// and keep showing the number until it answers. Surfaced so the trial card
  /// can say so honestly rather than the app pretending to be sure.
  bool isStale(DateTime now) => now.isAfter(checkedAt.add(cacheGrace));

  /// Days left in the current period, floored at zero. What `E3`'s status card
  /// counts down.
  int daysLeft(DateTime now) {
    final ends = expiresAt;
    if (ends == null) return 0;
    final left = ends.difference(now).inSeconds;
    return left <= 0 ? 0 : (left / Duration.secondsPerDay).ceil();
  }

  Entitlement copyWith({
    EntitlementState? state,
    String? productId,
    DateTime? expiresAt,
    bool? willRenew,
    bool? trialConsumed,
    DateTime? checkedAt,
  }) => Entitlement(
    state: state ?? this.state,
    productId: productId ?? this.productId,
    expiresAt: expiresAt ?? this.expiresAt,
    willRenew: willRenew ?? this.willRenew,
    trialConsumed: trialConsumed ?? this.trialConsumed,
    checkedAt: checkedAt ?? this.checkedAt,
  );
}
