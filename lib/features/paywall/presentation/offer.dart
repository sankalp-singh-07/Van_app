import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vantera_ui/vantera_ui.dart';

import '../../../app/account_providers.dart';
import '../../../billing/billing_api.dart';
import '../../../l10n/app_localizations.dart';
import '../purchase_controller.dart';

part 'offer_parts.dart';

/// The two plan cards, the auto-renew disclosure and the buy button.
///
/// Its own widget because it is the only part of this screen that rebuilds
/// often — the selected plan, the store's prices arriving, and the in-flight
/// purchase all change here and nowhere else, so the hero number above does
/// not rebuild when somebody taps MONTHLY.
class Offer extends ConsumerStatefulWidget {
  const Offer({required this.eligible, super.key});

  final bool eligible;

  @override
  ConsumerState<Offer> createState() => _OfferState();
}

class _OfferState extends ConsumerState<Offer> {
  /// STRATEGY 3 · >2-plan disclosure. The store normally returns annual +
  /// monthly; when it returns more, everything past annual hides behind the
  /// toggle until the user asks. False keeps the compact 2-plan toggle.
  bool _showAllPlans = false;

  /// `setState` is protected and an extension is not a subclass of `State`,
  /// so the toggle's mutation lives here — same shape as `_setOfferGone` on
  /// the paywall screen.
  void _setShowAllPlans(bool show) {
    if (show != _showAllPlans) setState(() => _showAllPlans = show);
  }

  @override
  void initState() {
    super.initState();
    // STRATEGY 3 · annual-default. The provider already defaults to annual;
    // re-assert it on mount so a stale monthly selection never becomes the
    // preselected offer when the paywall reopens. Deferred post-frame:
    // Riverpod forbids modifying a provider synchronously from a lifecycle
    // method. Once per mount, not in build, so an in-session monthly tap is
    // kept.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (ref.read(planProvider) != 'annual') {
        ref.read(planProvider.notifier).select('annual');
      }
    });
    retryPlansIfEmpty();
  }

  @override
  Widget build(BuildContext context) {
    final eligible = widget.eligible;
    final plan = ref.watch(planProvider);
    final plansAsync = ref.watch(plansProvider);
    final plans = plansAsync.asData?.value ?? const <Plan>[];
    final purchasing = ref.watch(purchaseControllerProvider).isLoading;
    final l = L.of(context);

    final annual = planForChoice(plans, 'annual');
    final monthly = planForChoice(plans, 'monthly');
    final selected = planForChoice(plans, plan);

    // **Whether the store has actually answered for the selected plan.**
    // Everything that names a price, and the button that commits to one, is
    // gated on this. No hardcoded figure renders anywhere any more — a price
    // the user will not be charged is a specific false promise, not layout
    // scaffolding, and both stores require the real localised one.
    final priced = selected != null;
    // The period word is localised at render from the plan's canonical token —
    // the raw token ('year', 'month', or an ISO string for anything else) is
    // not display text, and interpolating it put English words and raw "P1Y"s
    // into the disclosure and the buy button in every locale.
    final price = selected == null
        ? ''
        : '${selected.price}/${_periodWord(l, selected.period)}';

    // The store's intro offer **for the selected plan**, honoured only when
    // the store says this user is eligible. Per-plan, because an intro on
    // annual used to put "no charge today" under a monthly purchase that
    // charges today.
    //
    // STRATEGY 5 · annual-only trial (7-day on Annual, none on Monthly).
    // Only the annual plan (`period == 'year'`) may surface `introOffer` —
    // a monthly `introOffer` from a misconfigured store is suppressed here
    // in the UI layer, never in the mapping layer. Trial length itself is
    // never hardcoded: the displayed string is the store's own.
    final intro = (eligible && selected?.period == 'year')
        ? selected?.introOffer
        : null;

    return Column(
      // Stretched so every plan card goes full width. Centered (the default)
      // sized each card to its own content, and the monthly card — no badge,
      // no sub-line — rendered narrower than the annual one above it.
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        annualCard(
          annual: annual,
          monthly: monthly,
          plan: plan,
          plansLoading: plansAsync.isLoading,
          l: l,
        ),
        const SizedBox(height: 8),
        // STRATEGY 3 · compact toggle. Two plans is the normal store answer:
        // annual first and selected, monthly secondary. More than two hides
        // everything past annual behind the disclosure until asked.
        if (plans.length <= 2)
          monthlyCard(
            monthly: monthly,
            plan: plan,
            plansLoading: plansAsync.isLoading,
            l: l,
          ),
        if (plans.length > 2 && !_showAllPlans) allPlansToggle(l: l),
        if (plans.length > 2 && _showAllPlans) ...[
          monthlyCard(
            monthly: monthly,
            plan: plan,
            plansLoading: plansAsync.isLoading,
            l: l,
          ),
          ...extraPlanCards(
            plans: plans,
            plan: plan,
            plansLoading: plansAsync.isLoading,
            l: l,
          ),
        ],
        const SizedBox(height: 14),
        ...disclosureWidgets(
          priced: priced,
          intro: intro,
          price: price,
          plansLoading: plansAsync.isLoading,
          l: l,
        ),
        // STRATEGY 6 · benefit headline + 3 bullets + microcopy directly
        // above the buy button — the last word before the price commits.
        // The microcopy takes `intro` so monthly never shows trial language.
        ...aboveCta(l: l, intro: intro),
        const SizedBox(height: 10),
        buyButton(
          purchasing: purchasing,
          priced: priced,
          plansLoading: plansAsync.isLoading,
          intro: intro,
          price: price,
          selected: selected,
          l: l,
          context: context,
        ),
      ],
    );
  }
}

/// How much cheaper a year is than twelve months, as a whole percent.
///
/// Null unless the claim is safe to make, which is most of the time:
///
///  * both plans present — with one price there is nothing to compare;
///  * **same currency** — a store account mid-region-change really does return
///    plans in two currencies, and differencing them produces a number that is
///    not wrong so much as meaningless;
///  * both amounts positive — a zero monthly price divides to infinity, and a
///    free plan is not a saving;
///  * at least 5 % — under that it is rounding, and "save 2 %" on a purchase
///    screen reads as a stretch even when it is exactly true.
///
/// Computed from [Plan.amount], never from the localised price strings: ADR
/// 0020 is right that parsing those is a currency bug waiting to happen, and
/// the fix is to compare the store's numbers rather than to skip the claim.
///
/// Deliberately *floor*, not round. 49.6 % renders as "49 %", because rounding
/// a saving up is the one direction that overstates the offer.
int? _savingPercent(Plan? annual, Plan? monthly) {
  if (annual == null || monthly == null) return null;
  if (annual.currencyCode != monthly.currencyCode) return null;
  if (annual.amount <= 0 || monthly.amount <= 0) return null;

  final yearOfMonths = monthly.amount * 12;
  if (annual.amount >= yearOfMonths) return null;

  final pct = ((yearOfMonths - annual.amount) / yearOfMonths * 100).floor();
  return pct < 5 ? null : pct;
}

/// The canonical period token a [Plan.period] carries turned into a word for
/// the `{price}/{unit}` composites. The billing layer has no locale and never
/// had display text to give — see the note on `period` in `plans()`.
String _periodWord(L l, String period) => switch (period) {
  'year' => l.periodYear,
  'month' => l.periodMonth,
  'week' => l.periodWeek,
  'lifetime' => l.periodLifetime,
  // Anything else is a token the store invented after this switch. Rendering
  // it raw put English words and "P1Y"s into every locale; a generic honest
  // line is the fallback, never the token.
  _ => l.priceUnavailable,
};

String _buttonLabel(
  L l, {
  required bool purchasing,
  required bool priced,
  required bool loading,
  required String? intro,
  required String price,
  required Plan? selected,
}) {
  if (purchasing) return l.buying;
  if (!priced) return loading ? l.checkingPrice : l.priceUnavailable;
  // The store's own words for the offer, never ours — length and eligibility
  // are both its answer, and a hardcoded "7 days free" is a promise the till
  // may refuse. No offer string means no trial claim on the button.
  //
  // STRATEGY 5 · annual-only: even if a monthly `intro` slips through, the
  // button never shows trial language unless the selected plan is annual.
  if (intro != null && selected?.period == 'year') return l.startFree(intro);
  return l.subscribeFor(price);
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({
    required this.title,
    required this.selected,
    required this.onTap,
    required this.headline,
    this.badge,
    this.sub,
  });

  final String title;
  final bool selected;
  final VoidCallback onTap;
  final String headline;
  final String? badge;
  final String? sub;

  @override
  Widget build(BuildContext context) => Panel(
    selected: selected,
    onTap: onTap,
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    // Full-bleed from the inside: Panel wraps child in Pressable>Center,
    // which loosens the outer stretch back to intrinsic width.
    child: SizedBox(
      width: double.infinity,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // A `Wrap`, not a `Row` with a `Spacer`. "ANNUAL" next to "BEST VALUE"
          // fits at every ordinary text size and at none of the accessibility
          // ones, and the badge is the half that gets clipped. Load-bearing
          // again now that the offer sits at the foot of the page: at 3× text
          // this card is several screens down, and a `Row` that clips there
          // clips where nobody is looking.
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                title,
                style: mono(size: 13, weight: FontWeight.w600, color: C.text),
              ),
              if (badge != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: C.accent,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    badge!,
                    style: mono(
                      size: 10,
                      weight: FontWeight.w600,
                      color: C.bg,
                      spacing: 1,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(headline, style: sans()),
          if (sub != null) ...[
            const SizedBox(height: 3),
            Text(sub!, style: mono(color: C.muted)),
          ],
        ],
      ),
    ),
  );
}
