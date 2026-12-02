import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vantera_ui/vantera_ui.dart';

import '../../../app/account_providers.dart';
import '../../../billing/billing_api.dart';
import '../../../l10n/app_localizations.dart';
import '../purchase_controller.dart';

/// The two plan cards, the auto-renew disclosure and the buy button.
///
/// Its own widget because it is the only part of this screen that rebuilds
/// often — the selected plan, the store's prices arriving, and the in-flight
/// purchase all change here and nowhere else, so the hero number above does
/// not rebuild when somebody taps MONTHLY.
class Offer extends ConsumerWidget {
  const Offer({required this.eligible, super.key});

  final bool eligible;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plan = ref.watch(planProvider);
    final plansAsync = ref.watch(plansProvider);
    final plans = plansAsync.asData?.value ?? const <Plan>[];
    final purchasing = ref.watch(purchaseControllerProvider).isLoading;
    final l = L.of(context);

    // Resolve the UI's abstract choice to the store's own plan **by period,
    // never by id**. RevenueCat returns package identifiers (`$rc_annual`),
    // not the literal 'annual'/'monthly' this screen keys on — matching on id
    // always missed against a real store, so the hardcoded fallback price
    // rendered as if real and `buy('annual')` was an unknown plan to the SDK:
    // every real purchase failed with a toast. Invisible in dev, because
    // `FakeBilling.catalogue` happens to use the literal ids.
    Plan? planFor(String choice) => plans
        .where((p) => p.period == (choice == 'annual' ? 'year' : 'month'))
        .firstOrNull;

    final annual = planFor('annual');
    final monthly = planFor('monthly');
    final selected = planFor(plan);

    // **Whether the store has actually answered for the selected plan.**
    // Everything that names a price, and the button that commits to one, is
    // gated on this. No hardcoded figure renders anywhere any more — a price
    // the user will not be charged is a specific false promise, not layout
    // scaffolding, and both stores require the real localised one.
    final priced = selected != null;
    final price = selected == null
        ? ''
        : '${selected.price}/${selected.period}';

    // The store's intro offer **for the selected plan**, honoured only when
    // the store says this user is eligible. Per-plan, because an intro on
    // annual used to put "no charge today" under a monthly purchase that
    // charges today.
    final intro = eligible ? selected?.introOffer : null;

    String headline(Plan? p, String Function(String) per) {
      if (p == null) {
        // The store has not priced this plan; say so in the card rather than
        // inventing a number.
        return plansAsync.isLoading ? l.checkingPrices : l.priceUnreachable;
      }
      return eligible && p.introOffer != null
          ? l.planIntroThen(p.introOffer!, per(p.price))
          : per(p.price);
    }

    return Column(
      children: [
        _PlanCard(
          title: l.planAnnual,
          selected: plan == 'annual',
          onTap: () => ref.read(planProvider.notifier).select('annual'),
          badge: l.bestValue,
          headline: headline(annual, l.planPerYear),
          sub: switch (annual?.perMonth) {
            final perMonth? => l.planPerMonthBilledYearly(perMonth),
            // No per-month figure from the store means no saving
            // claim. An unverifiable "save 50%" is the kind of line
            // that fails an App Store review and deserves to.
            null => null,
          },
        ),
        const SizedBox(height: 8),
        _PlanCard(
          title: l.planMonthly,
          selected: plan == 'monthly',
          onTap: () => ref.read(planProvider.notifier).select('monthly'),
          headline: headline(monthly, l.planPerMonth),
        ),
        const SizedBox(height: 14),
        // The auto-renew disclosure sits *above* the button, not
        // below the testimonial: both stores require it next to the
        // purchase control, and EU consumer law requires it before
        // the commitment rather than after it.
        //
        // Suppressed entirely until the store has priced the offer. A
        // disclosure naming a price the user will not be charged is worse than
        // no disclosure, because it is a specific false promise rather than an
        // absence.
        if (priced)
          Text(
            intro != null ? l.autoRenewIntro(intro, price) : l.autoRenew(price),
            textAlign: TextAlign.center,
            style: sans(size: 11, color: C.dim, height: 1.5),
          )
        else
          Text(
            plansAsync.isLoading ? l.checkingPrices : l.priceUnreachable,
            textAlign: TextAlign.center,
            style: sans(size: 11, color: C.dim, height: 1.5),
          ),
        const SizedBox(height: 10),
        AccentButton(
          _buttonLabel(
            l,
            purchasing: purchasing,
            priced: priced,
            loading: plansAsync.isLoading,
            intro: intro,
            price: price,
          ),
          // Disabled until the store has quoted a price. Committing a user to
          // a number the app made up is the failure this guards.
          enabled: !purchasing && priced,
          semanticHint: priced ? null : l.priceUnavailableHint,
          onTap: () {
            // The store's plan id, not the UI's shorthand — this is what the
            // SDK can actually sell.
            final p = selected;
            if (p == null) return;
            unawaited(
              ref
                  .read(purchaseControllerProvider.notifier)
                  .buy(p.id, context: context),
            );
          },
        ),
        const SizedBox(height: 10),
        if (intro != null)
          // No "we'll remind you two days before" — the app no longer sends
          // that, and promising a reminder it will not send is worse than
          // saying nothing. Cancelling is one line and the store's own renewal
          // mail is the honest reminder. Shown only when the *selected* plan
          // carries the intro: "no charge today" over a plan that charges
          // today was the other false promise here.
          Text(
            l.noChargeToday,
            textAlign: TextAlign.center,
            style: sans(size: 13, color: C.muted, height: 1.5),
          ),
      ],
    );
  }
}

String _buttonLabel(
  L l, {
  required bool purchasing,
  required bool priced,
  required bool loading,
  required String? intro,
  required String price,
}) {
  if (purchasing) return l.buying;
  if (!priced) return loading ? l.checkingPrice : l.priceUnavailable;
  // The store's own words for the offer, never ours — length and eligibility
  // are both its answer, and a hardcoded "7 days free" is a promise the till
  // may refuse. No offer string means no trial claim on the button.
  if (intro != null) return l.startFree(intro);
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
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // A `Wrap`, not a `Row` with a `Spacer`. "ANNUAL" next to "BEST VALUE"
        // fits at every ordinary text size and at none of the accessibility
        // ones, and the badge is the half that gets clipped. It was invisible
        // until the offer moved above the benefit list: a `ListView` only lays
        // out what is near the viewport, so at 3× text this card used to be
        // several screens down and never built at all.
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
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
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
  );
}
// x
