import 'package:vantera_domain/vantera_domain.dart' show Entitlement;

/// One purchasable plan, priced by the store.
///
/// [price] is the *store's* localised string, never a number this app formats.
/// A hard-coded "$59.99" is wrong in every country that is not the US, and it
/// is wrong in the US the day a promotion runs — App Store and Play policy
/// both require the price the user will actually be charged.
typedef Plan = ({
  String id,
  String title,
  String price,

  /// "year" | "month", already localised by the store where possible.
  String period,

  /// The store's own per-month equivalent, for the "cheaper annually" line.
  /// Null when the store does not offer one — in which case that line is not
  /// shown rather than computed here, because a saving computed from two
  /// localised price *strings* is a currency bug waiting to happen.
  String? perMonth,

  /// [price] as a number, straight from the store SDK.
  ///
  /// Exists so the annual card can state a saving without anybody parsing a
  /// localised price string — which is the currency bug ADR 0020 warns about,
  /// and it is a real one: "1.234,56 €" and "$1,234.56" disagree about what a
  /// comma is. Never rendered; comparison only. See `_savingPercent`.
  double amount,

  /// ISO 4217, from the store. The guard on that comparison: two plans priced
  /// in different currencies cannot be differenced, and on a store account
  /// mid-region-change they genuinely can be.
  String currencyCode,

  /// The intro-offer line, or null when this user is not eligible — the `D4`
  /// variant's input.
  ///
  /// STRATEGY 5 · annual-only: only the annual plan surfaces this; a monthly
  /// `introOffer` from the store is suppressed in the UI layer, never here.
  String? introOffer,
});

/// What the paywall and the entitlement cache need from a store.
///
/// A port with two implementations: RevenueCat in the app, and a scriptable
/// fake that the sandbox matrix runs against. The fake is not a convenience —
/// "refund revokes the entitlement and the soft lock preserves 100 % of user
/// data" is a test that has to run in CI, and no CI runner can drive a real
/// App Store sandbox.
abstract interface class BillingApi {
  /// Called once at startup with the RevenueCat app user id.
  ///
  /// That id is the account id once linked and the anonymous id before that —
  /// the same identity the sync layer uses, so a purchase made anonymously
  /// follows the user into their account without a second restore.
  Future<void> configure({required String appUserId});

  /// The user just linked or unlinked an account; re-point the store identity.
  Future<Entitlement> identify(String appUserId);

  /// Ask the store where things stand. The only writer of a fresh
  /// [Entitlement.checkedAt].
  Future<Entitlement> refresh();

  /// Priced, localised, in display order.
  Future<List<Plan>> plans();

  /// Throws [BillingCancelled] when the user backs out, which is not an error
  /// and must not surface as one.
  Future<Entitlement> purchase(String planId);

  Future<Entitlement> restore();

  /// The store's own manage-subscription page. Required by both stores' policy
  /// to be reachable from inside the app, and the only honest answer to "how
  /// do I cancel".
  Future<Uri?> managementUrl();
}

/// The user dismissed the store sheet. Expected, silent, not a failure.
class BillingCancelled implements Exception {
  const BillingCancelled();
}

/// The store could not be reached. The cached entitlement stands — see
/// `Entitlement.unlocked`.
class BillingUnavailable implements Exception {
  const BillingUnavailable(this.reason);
  final String reason;
  @override
  String toString() => 'BillingUnavailable($reason)';
}

/// The store refused the purchase. Worth telling the user about.
class BillingFailure implements Exception {
  const BillingFailure(this.reason);
  final String reason;
  @override
  String toString() => 'BillingFailure($reason)';
}
