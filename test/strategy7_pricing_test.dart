/// STRATEGY 7 · offers/pricing: charm pricing, decoy anchor, annual default.
///
/// Store-dashboard values ($59.99/yr annual, $9.99/mo decoy) rendered verbatim;
/// monthly carries no trial. Trial *suppression* itself is STRATEGY 5's gate —
/// asserted here only as rendered pricing output, so the two tasks share no
/// test logic.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vantera/app/account_providers.dart';
import 'package:vantera/billing/billing_api.dart';
import 'package:vantera/billing/fake_billing.dart';
import 'package:vantera/features/paywall/presentation/offer.dart';
import 'package:vantera/l10n/app_localizations.dart';

/// The STRATEGY 7 shelf. Monthly carries a trial string only when asked —
/// the misconfigured-store case STRATEGY 5's UI gate must suppress.
List<Plan> shelf({String? monthlyIntro}) => [
  (
    id: 'annual',
    title: 'Vantera, annual',
    price: r'$59.99',
    period: 'year',
    perMonth: r'$5.00',
    introOffer: '7 days free',
    amount: 59.99,
    currencyCode: 'USD',
  ),
  (
    id: 'monthly',
    title: 'Vantera, monthly',
    price: r'$9.99',
    period: 'month',
    perMonth: null,
    introOffer: monthlyIntro,
    amount: 9.99,
    currencyCode: 'USD',
  ),
];

Future<void> pumpOffer(
  WidgetTester tester,
  ProviderContainer c, {
  required bool eligible,
}) async {
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: c,
      child: MaterialApp(
        localizationsDelegates: L.localizationsDelegates,
        supportedLocales: L.supportedLocales,
        home: Scaffold(body: Offer(eligible: eligible)),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  test('annual is preselected', () {
    final c = ProviderContainer();
    addTearDown(c.dispose);
    expect(c.read(planProvider), 'annual');
  });

  test('charm prices render verbatim; monthly decoys annual', () {
    final store = FakeBilling();
    final annual = store.catalogue.firstWhere((p) => p.period == 'year');
    final monthly = store.catalogue.firstWhere((p) => p.period == 'month');
    // Verbatim from the store, never rounded or reformatted here.
    expect(annual.price, r'$59.99');
    expect(monthly.price, r'$9.99');
    for (final p in [annual, monthly]) {
      expect(p.price.endsWith('.99'), isTrue, reason: 'charm pricing');
    }
    // The decoy anchor, compared as store numbers only — never by parsing
    // the localised price strings (the currency bug ADR 0020 warns about).
    expect(
      annual.amount < monthly.amount * 12,
      isTrue,
      reason: 'twelve months cost more than the year',
    );
  });

  test('monthly carries no trial; annual does', () async {
    final store = FakeBilling();
    final plans = await store.plans();
    expect(plans.firstWhere((p) => p.period == 'month').introOffer, isNull);
    expect(plans.firstWhere((p) => p.period == 'year').introOffer, isNotNull);
  });

  testWidgets('monthly decoy shows verbatim charm price, no trial language', (
    tester,
  ) async {
    final c = ProviderContainer(
      overrides: [
        billingProvider.overrideWithValue(
          FakeBilling()..catalogue = shelf(monthlyIntro: '3 days free'),
        ),
      ],
    );
    addTearDown(c.dispose);
    await pumpOffer(tester, c, eligible: true);

    // The monthly card, tapped the way a user taps it — selecting outside
    // the widget lifecycle, never ahead of the first frame.
    await tester.tap(find.text('MONTHLY'));
    await tester.pumpAndSettle();

    expect(find.text(r'$9.99 / month'), findsOneWidget);
    // The misconfigured monthly intro must never surface as an intro-then.
    expect(find.textContaining('then \$9.99'), findsNothing);
  });

  testWidgets('annual shows intro-then with an amount-derived saving', (
    tester,
  ) async {
    final c = ProviderContainer(
      overrides: [
        billingProvider.overrideWithValue(
          FakeBilling()..catalogue = shelf(),
        ),
      ],
    );
    addTearDown(c.dispose);
    await pumpOffer(tester, c, eligible: true);

    expect(find.text('7 days free, then \$59.99 / year'), findsOneWidget);
    // 49%, floored from the store amounts (59.99 vs 12 × 9.99) — rounding up
    // to 50 would overstate the offer.
    expect(
      find.text('\$5.00/mo, billed yearly — 49% less than monthly'),
      findsOneWidget,
    );
  });
}
