import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/account_providers.dart';
import '../../app/flags.dart';
import '../../l10n/app_localizations.dart';

/// The three paywall framings from the design board.
///
/// Same offer, same price, same gate — only the sentence above the plan cards
/// changes. That constraint is what makes the test honest: if two variants
/// differed in what the user actually gets, the experiment would be measuring
/// the product and not the copy.
enum PaywallVariant {
  /// `D1` · what this specific van is doing right now.
  personal,

  /// `D2` · what stops working. Framed as fact, never as a countdown clock.
  /// Under ADR 0024 the loss is real — the features genuinely do stop — so the
  /// line may state it plainly, and still may not manufacture a deadline that
  /// does not exist.
  loss,

  /// `D3` · originally "what other vans like this one do", which was social
  /// proof with no user count behind it on an app that has never shipped —
  /// misleading content under both stores' guidelines and an FTC endorsement
  /// problem in the US. Now a claim about the model, which the conditioning
  /// backtests can stand behind. Put a crowd claim back when there is a real
  /// number for it.
  social,
}

/// Which variant this install sees.
///
/// Deterministic from the install id, so the same phone always sees the same
/// paywall — a user who dismisses `D2` and comes back to `D1` learns that the
/// app is A/B testing them, which is worse than any lift either variant could
/// win.
///
/// **One bucketing function, in `Flags`.** There were two: this file summed the
/// code units of `anonymousId` into three arms, and `Flags.variant` ran FNV-1a
/// over the same id into two. Both files argued, correctly and at length, that
/// `String.hashCode` is unstable and must not be used, and then each wrote its
/// own replacement for the same experiment. The analytics `variant` parameter
/// reported one of them while the kill switch governed the other, so the
/// experiment could not have been read even in principle.
///
/// A sum of code units is also a poor hash: it is order-insensitive, so two
/// UUIDs that are anagrams land in the same arm, and its low bits are far from
/// uniform over a hex alphabet. FNV-1a is neither.
final paywallVariantProvider = Provider<PaywallVariant>((ref) {
  // Watched rather than read from `Flags.instance.installId` alone so the
  // provider rebuilds if the identity arrives after the first frame — which is
  // the state a first launch is in for its first few milliseconds.
  final id = ref.watch(identityProvider).asData?.value?.anonymousId;
  if (id != null) Flags.instance.installId = id;

  return PaywallVariant.values[Flags.instance.variant(
    arms: PaywallVariant.values.length,
  )];
});

/// The one thing that differs: the sentence under the headline, which is
/// itself this van's real autonomy in every variant.
///
/// Takes the localisations rather than returning a literal, because a variant
/// that only exists in English is an experiment that cannot run anywhere the
/// app is translated to.
String variantSubhead(L l, PaywallVariant variant) => switch (variant) {
  PaywallVariant.personal => l.variantPersonal,
  PaywallVariant.loss => l.variantLoss,
  PaywallVariant.social => l.variantSocial,
};
