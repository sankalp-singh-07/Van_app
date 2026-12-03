part of 'offer.dart';

extension _OfferStateParts on _OfferState {
  void retryPlansIfEmpty() {
    // The plan list is keep-alive and soft-fails to empty, so a store that
    // did not answer on the first ask would pin "price unavailable" for the
    // whole session. Mounting this widget *is* the paywall opening, so that
    // is the moment to try again — but only when there is nothing worth
    // keeping: invalidating a priced list would flash "checking prices" over
    // real figures every time the screen is reopened.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final plans = ref.read(plansProvider);
      if (!plans.isLoading && plans.asData?.value.isNotEmpty != true) {
        ref.invalidate(plansProvider);
      }
    });
  }

  // Resolve the UI's abstract choice to the store's own plan **by period,
  // never by id**. RevenueCat returns package identifiers (`$rc_annual`),
  // not the literal 'annual'/'monthly' this screen keys on — matching on id
  // always missed against a real store, so the hardcoded fallback price
  // rendered as if real and `buy('annual')` was an unknown plan to the SDK:
  // every real purchase failed with a toast. Invisible in dev, because
  // `FakeBilling.catalogue` happens to use the literal ids.
  Plan? planForChoice(List<Plan> plans, String choice) {
    // Extra periods (weekly, lifetime, ...) select by their own token; the
    // two canonical choices keep their mapping. Backward compatible: annual
    // still resolves to 'year', monthly to 'month'.
    final want = switch (choice) {
      'annual' => 'year',
      'monthly' => 'month',
      _ => choice,
    };
    return plans.where((p) => p.period == want).firstOrNull;
  }

  String headlineFor(
    Plan? p,
    String Function(String) per,
    L l, {
    required bool plansLoading,
  }) {
    if (p == null) {
      // The store has not priced this plan; say so in the card rather than
      // inventing a number.
      return plansLoading ? l.checkingPrices : l.priceUnreachable;
    }
    // STRATEGY 5 · annual-only: monthly never renders intro copy, even if
    // the store returns an `introOffer` for it (suppressed in UI layer).
    return widget.eligible && p.period == 'year' && p.introOffer != null
        ? l.planIntroThen(p.introOffer!, per(p.price))
        : per(p.price);
  }

  Widget annualCard({
    required Plan? annual,
    required Plan? monthly,
    required String plan,
    required bool plansLoading,
    required L l,
  }) {
    // STRATEGY 3 · per-month framing. Computed once for the badge and the
    // sub-line alike, from the store's numeric amounts — never by parsing a
    // localised price string (ADR 0020). Null whenever the claim is unsafe
    // (different currencies, <5 %, ...): see `_savingPercent`.
    //
    // No per-week breakdown: `perMonth` is a localised *string* ("$5.00"),
    // and dividing it would be the parsing bug above. The badge stays
    // SAVE + a bare number, so no new ARB key in ten locales; the localised
    // BEST VALUE remains the fallback.
    final pct = _savingPercent(annual, monthly);
    // Full-bleed: `Panel` sits inside `Pressable` which `Center`s its child,
    // so the card shrinks to content width (monthly has no badge/sub-line and
    // rendered half-width). Forcing max width here keeps both cards equal.
    return SizedBox(
      width: double.infinity,
      child: _PlanCard(
        title: l.planAnnual,
        selected: plan == 'annual',
        onTap: () => ref.read(planProvider.notifier).select('annual'),
        badge: pct != null ? 'SAVE $pct%' : l.bestValue,
        headline: headlineFor(
          annual,
          l.planPerYear,
          l,
          plansLoading: plansLoading,
        ),
        sub: switch (annual?.perMonth) {
          // The saving, when and only when both halves came from the store
          // as *numbers* — see `_savingPercent`. Everything else falls back
          // to stating the per-month figure without a comparison.
          //
          // No per-month figure from the store means no saving claim at all.
          // An unverifiable "save 50 %" is the kind of line that fails an
          // App Store review and deserves to.
          final perMonth? =>
            pct != null
                ? l.planPerMonthSaving(perMonth, pct)
                : l.planPerMonthBilledYearly(perMonth),
          null => null,
        },
      ),
    );
  }

  Widget monthlyCard({
    required Plan? monthly,
    required String plan,
    required bool plansLoading,
    required L l,
  }) {
    return SizedBox(
      width: double.infinity,
      child: _PlanCard(
        title: l.planMonthly,
        selected: plan == 'monthly',
        onTap: () => ref.read(planProvider.notifier).select('monthly'),
        headline: headlineFor(
          monthly,
          l.planPerMonth,
          l,
          plansLoading: plansLoading,
        ),
      ),
    );
  }

  /// STRATEGY 3 · the "all plans" disclosure for a >2-plan store answer.
  /// Reuses [L.gateUnlock] ("See plans →") rather than adding an ARB key in
  /// ten locales for a state the store rarely produces.
  Widget allPlansToggle({required L l}) {
    return QuietButton(l.gateUnlock, onTap: () => _setShowAllPlans(true));
  }

  /// Cards for store periods beyond annual/monthly, shown only behind the
  /// toggle above. No trial language on them (annual-only trial): the period
  /// word localises at render via `_periodWord`, never from the raw token.
  /// Selectable by period token — see the extended [planForChoice] — so the
  /// single buy button below can still sell them via their store id.
  List<Widget> extraPlanCards({
    required List<Plan> plans,
    required String plan,
    required bool plansLoading,
    required L l,
  }) {
    final extras = plans
        .where((p) => p.period != 'year' && p.period != 'month')
        .toList();
    if (extras.isEmpty) return const [];
    return [
      for (final p in extras) ...[
        const SizedBox(height: 8),
        SizedBox(
          width: double.infinity,
          child: _PlanCard(
            title: p.title,
            selected: plan == p.period,
            onTap: () => ref.read(planProvider.notifier).select(p.period),
            headline: '${p.price}/${_periodWord(l, p.period)}',
          ),
        ),
      ],
    ];
  }

  List<Widget> disclosureWidgets({
    required bool priced,
    required String? intro,
    required String price,
    required bool plansLoading,
    required L l,
  }) {
    // The auto-renew disclosure sits *above* the button, not
    // below the testimonial: both stores require it next to the
    // purchase control, and EU consumer law requires it before
    // the commitment rather than after it.
    //
    // Suppressed entirely until the store has priced the offer. A
    // disclosure naming a price the user will not be charged is worse than
    // no disclosure, because it is a specific false promise rather than an
    // absence.
    if (priced) {
      return [
        Text(
          intro != null ? l.autoRenewIntro(intro, price) : l.autoRenew(price),
          textAlign: TextAlign.center,
          style: sans(size: 11, color: C.dim, height: 1.5),
        ),
      ];
    }
    return [
      Text(
        plansLoading ? l.checkingPrices : l.priceUnreachable,
        textAlign: TextAlign.center,
        style: sans(size: 11, color: C.dim, height: 1.5),
      ),
      // The manual way out of the pinned empty state — the same
      // invalidation [initState] runs, for the user who knows they have
      // signal now.
      if (!plansLoading)
        QuietButton(l.retry, onTap: () => ref.invalidate(plansProvider)),
    ];
  }

  Widget buyButton({
    required bool purchasing,
    required bool priced,
    required bool plansLoading,
    required String? intro,
    required String price,
    required Plan? selected,
    required L l,
    required BuildContext context,
  }) {
    return AccentButton(
      _buttonLabel(
        l,
        purchasing: purchasing,
        priced: priced,
        loading: plansLoading,
        intro: intro,
        price: price,
        selected: selected,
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
    );
  }

  /// STRATEGY 6 · the last word before the buy button: benefit headline,
  /// three short bullets, microcopy. Spread between the auto-renew disclosure
  /// and the button, so a reader who scrolled past the argument still meets
  /// what-it-gives before what-it-costs.
  ///
  /// No stars, no quote. A "★4.8" with no shipped app behind it is the
  /// invented endorsement the tail below used to carry — misleading content
  /// under both stores' guidelines and an FTC problem. The honest proof on
  /// this screen is `_Proof` above (the user's own number, quoted back); put
  /// a real quote here when there is one, with permission to use it.
  ///
  /// Microcopy reuses `noChargeToday` rather than a new key: the same "no
  /// commitment" promise, already translated. No "we'll remind you" line —
  /// the app sends no trial notification, and a promised reminder that never
  /// arrives is the pattern this screen refuses.
  ///
  /// STRATEGY 3 + 5 · `intro` gates the microcopy: it renders only when the
  /// *selected* plan carries the trial (annual + eligible). Under monthly it
  /// would promise "no charge today" over a purchase that charges today.
  List<Widget> aboveCta({required L l, required String? intro}) {
    return [
      const SizedBox(height: 4),
      Text(
        l.paywallAboveCtaHeadline,
        textAlign: TextAlign.center,
        style: sans(size: 17, weight: FontWeight.w600, height: 1.3),
      ),
      const SizedBox(height: 10),
      for (final b in [
        l.paywallAboveCtaBullet1,
        l.paywallAboveCtaBullet2,
        l.paywallAboveCtaBullet3,
      ])
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Text(
            '✓ $b',
            textAlign: TextAlign.center,
            style: sans(size: 14, color: C.muted, height: 1.45),
          ),
        ),
      const SizedBox(height: 4),
      // STRATEGY 5 · annual-only: "no charge today" renders only when the
      // selected plan carries the trial (annual + eligible). Under monthly
      // it would promise no charge over a purchase that charges today.
      if (intro != null)
        Text(
          l.noChargeToday,
          textAlign: TextAlign.center,
          style: sans(size: 13, color: C.muted, height: 1.5),
        ),
    ];
  }
}
