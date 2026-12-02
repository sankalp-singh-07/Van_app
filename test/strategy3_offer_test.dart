/// STRATEGY 3 · annual-default + per-month framing.
///
/// Pins the offer beat: annual preselected on mount, SAVE badge computed from
/// the store's numbers, monthly with no trial language anywhere, and
/// trial-conditional subtext above the single CTA.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vantera/app/account_providers.dart';
import 'package:vantera/billing/fake_billing.dart';
import 'package:vantera/features/paywall/presentation/offer.dart';
import 'package:vantera/l10n/app_localizations.dart';

void main() {
  Future<ProviderContainer> pumpOffer(
    WidgetTester tester, {
    required FakeBilling store,
    required bool eligible,
    String preselect = 'annual',
  }) async {
    final container = ProviderContainer(
      overrides: [billingProvider.overrideWithValue(store)],
    );
    addTearDown(container.dispose);
    container.read(planProvider.notifier).select(preselect);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          localizationsDelegates: L.localizationsDelegates,
          supportedLocales: L.supportedLocales,
          home: Scaffold(
            body: SingleChildScrollView(child: Offer(eligible: eligible)),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return container;
  }

  /// The store under test, with a monthly introOffer re-added: the working
  /// tree's fake carries none (strategy 5), but the UI must suppress one
  /// from a misconfigured store anyway.
  FakeBilling misconfiguredStore() {
    final store = FakeBilling();
    store.catalogue = [
      for (final p in store.catalogue)
        p.period == 'month'
            ? (
                id: p.id,
                title: p.title,
                price: p.price,
                period: p.period,
                perMonth: p.perMonth,
                amount: p.amount,
                currencyCode: p.currencyCode,
                introOffer: '7 days free',
              )
            : p,
    ];
    return store;
  }

  testWidgets('annual is preselected on mount, even from a stale monthly', (
    tester,
  ) async {
    final container = await pumpOffer(
      tester,
      store: misconfiguredStore(),
      eligible: true,
      preselect: 'monthly',
    );
    expect(container.read(planProvider), 'annual');
  });

  testWidgets('annual card frames per-month with a SAVE badge from numbers', (
    tester,
  ) async {
    await pumpOffer(tester, store: misconfiguredStore(), eligible: true);
    // 9.99 × 12 = 119.88; (119.88 − 59.99) / 119.88 = 49.96 % → floor 49.
    expect(find.text('SAVE 49%'), findsOneWidget);
    expect(find.text('7 days free, then \$59.99 / year'), findsOneWidget);
    expect(
      find.text('\$5.00/mo, billed yearly — 49% less than monthly'),
      findsOneWidget,
    );
    expect(find.text('Start 7 days free'), findsOneWidget);
  });

  testWidgets('monthly carries no trial language anywhere', (tester) async {
    final l = lookupL(const Locale('en'));
    final container = await pumpOffer(
      tester,
      store: misconfiguredStore(),
      eligible: true,
    );
    // The store returns an introOffer for monthly; the UI suppresses it.
    expect(find.text('\$9.99 / month'), findsOneWidget);
    expect(find.textContaining('then \$9.99'), findsNothing);

    await tester.tap(find.text('MONTHLY'));
    await tester.pumpAndSettle();
    expect(container.read(planProvider), 'monthly');
    // The selected offer's surfaces drop the trial: disclosure, microcopy,
    // CTA. (The annual card keeps advertising its own trial — intended.)
    expect(find.text(l.autoRenew('\$9.99/month')), findsOneWidget);
    expect(find.textContaining('then \$9.99'), findsNothing);
    expect(find.text(l.noChargeToday), findsNothing);
    // The single CTA now sells monthly at its own price, no trial claim.
    expect(find.text('Subscribe — \$9.99/month'), findsOneWidget);
  });
}
