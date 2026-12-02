/// Regression cover for the UI/UX review fixes whose bug was an *absence* —
/// nothing threw, nothing looked wrong in the widget tree, the user was simply
/// left with no way forward and no explanation.
///
/// Each of these had no existing test because "the button stayed disabled" and
/// "the toast never appeared" are states you have to go looking for.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vantera/app/account_providers.dart';
import 'package:vantera/app/router.dart';
import 'package:vantera/billing/billing_api.dart';
import 'package:vantera/features/paywall/purchase_controller.dart';
import 'package:vantera/l10n/app_localizations.dart';
// `Plan` is both a billing product and a simulated resource plan; only the
// former is wanted here.
import 'package:vantera_domain/vantera_domain.dart' show Entitlement;

/// Succeeds at the store and then throws something outside the three sealed
/// billing failures — the shape of a local entitlement write hitting a full
/// disk, which is what actually stranded people.
class _ThrowsUnsealed implements BillingApi {
  @override
  Future<Entitlement> purchase(String planId) async =>
      throw StateError('not a BillingFailure');

  @override
  Future<Entitlement> restore() async =>
      throw StateError('not a BillingFailure');

  @override
  Future<Uri?> managementUrl() async => null;

  @override
  Future<void> configure({required String appUserId}) async {}

  @override
  Future<Entitlement> identify(String appUserId) async =>
      throw UnimplementedError();

  @override
  Future<Entitlement> refresh() async => throw UnimplementedError();

  @override
  Future<List<Plan>> plans() async => const [];
}

void main() {
  /// Pumps just enough app to get a localised [BuildContext] with a messenger.
  Future<BuildContext> context(WidgetTester tester, ProviderContainer c) async {
    late BuildContext captured;
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: c,
        child: MaterialApp(
          localizationsDelegates: L.localizationsDelegates,
          supportedLocales: L.supportedLocales,
          home: Builder(
            builder: (ctx) {
              captured = ctx;
              return const Scaffold(body: SizedBox.shrink());
            },
          ),
        ),
      ),
    );
    return captured;
  }

  testWidgets('a purchase that fails in an unexpected way still lets the user '
      'try again', (tester) async {
    final c = ProviderContainer(
      overrides: [billingProvider.overrideWithValue(_ThrowsUnsealed())],
    );
    addTearDown(c.dispose);
    final ctx = await context(tester, c);

    await c
        .read(purchaseControllerProvider.notifier)
        .buy('monthly', context: ctx);
    await tester.pump();

    // The bug: `state` was set to `AsyncLoading` and only reset inside the
    // three named `on` clauses, so anything else left it loading forever.
    // `Offer` reads `.isLoading` straight onto the buy button's `enabled`, so
    // the user was left with a permanently disabled button reading "Buying…"
    // after a purchase the store may well have charged them for.
    expect(c.read(purchaseControllerProvider).isLoading, isFalse);

    // And they are told, rather than left to guess.
    expect(find.byType(SnackBar), findsOneWidget);
  });

  testWidgets('restore recovers the same way', (tester) async {
    final c = ProviderContainer(
      overrides: [billingProvider.overrideWithValue(_ThrowsUnsealed())],
    );
    addTearDown(c.dispose);
    final ctx = await context(tester, c);

    await c.read(purchaseControllerProvider.notifier).restore(context: ctx);
    await tester.pump();

    expect(c.read(purchaseControllerProvider).isLoading, isFalse);
    expect(find.byType(SnackBar), findsOneWidget);
  });

  testWidgets(
    '"manage subscription" says something when the store has no page',
    (tester) async {
      final c = ProviderContainer(
        overrides: [billingProvider.overrideWithValue(_ThrowsUnsealed())],
      );
      addTearDown(c.dispose);
      final ctx = await context(tester, c);

      // `managementUrl()` returns null here. It used to return silently — no
      // toast, no error — on the one screen a user reaches when they are trying
      // to cancel.
      await c.read(purchaseControllerProvider.notifier).manage(context: ctx);
      await tester.pump();

      expect(find.byType(SnackBar), findsOneWidget);
    },
  );

  testWidgets('an unmatched deep link offers a way out', (tester) async {
    final router = createRouter(initialLocation: '/nothing-here');
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp.router(
          localizationsDelegates: L.localizationsDelegates,
          supportedLocales: L.supportedLocales,
          routerConfig: router,
        ),
      ),
    );
    await tester.pump();

    // GoRouter's default error page has no action at all, and on a cold-started
    // deep link there is nothing underneath to go back to.
    final l = await L.delegate.load(const Locale('en'));
    expect(find.text(l.routeNotFoundTitle), findsOneWidget);
    expect(find.text(l.routeNotFoundAction), findsOneWidget);
  });
}
