import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vantera/app/data_providers.dart';
import 'package:vantera/app/providers.dart';
import 'package:vantera/app/router.dart';
import 'package:vantera/data/app_db.dart';
import 'package:vantera/data/tables.dart';
import 'package:vantera/l10n/app_localizations.dart';
import 'package:vantera/repo/log_repo.dart';
import 'package:vantera_domain/vantera_domain.dart';
import 'package:vantera_ui/vantera_ui.dart';
import 'subscribed.dart';

/// P11 · "Every figure on C7 matches the domain model exactly, asserted by
/// test." And the F2 chart's screen-reader contract, which is the half of
/// "readable at a glance" that a golden cannot check.
void main() {
  late AppDb db;
  late ProviderContainer container;

  setUp(() {
    db = AppDb.forTesting(NativeDatabase.memory());
    container = ProviderContainer(
      overrides: [
        maybeAppDbProvider.overrideWithValue(db),
        subscribed,
        // Finished onboarding: the router's cold-guard falls back to cold
        // for funnel arrivals with no in-flow signal — driving the
        // explainer without a profile asserts the guard, not the screen
        // (see router_test.dart).
        resumedProfileProvider.overrideWithValue((
          van: const VanState(rigIdx: 0),
          step: null,
        )),
      ],
    );
  });

  tearDown(() {
    container.dispose();
    return db.close();
  });

  Future<void> pumpAt(WidgetTester tester, String location) async {
    tester.view.physicalSize = const Size(393 * 3, 852 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          localizationsDelegates: L.localizationsDelegates,
          supportedLocales: L.supportedLocales,
          routerConfig: createRouter(initialLocation: location),
          theme: ThemeData(brightness: Brightness.dark),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> teardownTree(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  }

  group('C7 · the constraint explainer', () {
    testWidgets('every resource carries its own capacity, rate and days', (
      tester,
    ) async {
      await pumpAt(tester, Routes.explain);

      final autonomy = container.read(autonomyProvider);
      for (final r in autonomy.res) {
        expect(find.text(r.tag), findsOneWidget, reason: 'missing ${r.key}');
        expect(find.text(r.label), findsWidgets);
        expect(
          find.text(r.daysLabel),
          findsWidgets,
          reason: '${r.key} days figure does not match the model',
        );
        expect(
          find.textContaining(r.cap),
          findsWidgets,
          reason: '${r.key} capacity string does not match the model',
        );
      }

      await teardownTree(tester);
    });

    testWidgets('the uncertainty band is the model\'s band', (tester) async {
      await pumpAt(tester, Routes.explain);

      final autonomy = container.read(autonomyProvider);
      final f = container.read(formatsProvider);
      for (final r in autonomy.res.where((r) => r.bounded)) {
        expect(
          find.text('between ${f.days(r.daysLow)} and ${f.days(r.daysHigh)}'),
          findsWidgets,
          reason: '${r.key} band does not match the model',
        );
      }

      await teardownTree(tester);
    });

    testWidgets('the walkthrough names the binding constraint', (tester) async {
      await pumpAt(tester, Routes.explain);

      final autonomy = container.read(autonomyProvider);
      expect(find.text('WHY THIS ONE'), findsOneWidget);
      expect(
        find.textContaining(autonomy.binding.label),
        findsWidgets,
        reason: 'the walkthrough does not name the constraint that binds',
      );

      await teardownTree(tester);
    });

    testWidgets('the binding resource sorts first', (tester) async {
      await pumpAt(tester, Routes.explain);

      final autonomy = container.read(autonomyProvider);
      final cards = tester
          .widgetList<Text>(find.byType(Text))
          .map((t) => t.data)
          .whereType<String>()
          .toList();

      final bindingTag = cards.indexOf(autonomy.binding.tag);
      for (final r in autonomy.res.where(
        (r) => r.key != autonomy.binding.key,
      )) {
        final other = cards.indexOf(r.tag);
        if (other < 0) continue;
        expect(
          bindingTag,
          lessThan(other),
          reason: '${r.key} is listed above the binding constraint',
        );
      }

      await teardownTree(tester);
    });

    testWidgets('no accuracy percentage is shown before it can be computed', (
      tester,
    ) async {
      await pumpAt(tester, Routes.explain);

      // `Resource.accuracy` is null until there are enough one-step-ahead
      // predictions. Null must render as *nothing* — a number the app cannot
      // reproduce from stored data is a lie.
      for (final r in container.read(autonomyProvider).res) {
        expect(r.accuracy, isNull);
      }
      expect(find.textContaining('% accurate'), findsNothing);

      await teardownTree(tester);
    });
  });

  group('F2 · the resource detail screen', () {
    testWidgets('the big figure is the model\'s days figure', (tester) async {
      await pumpAt(tester, Routes.resourceFor('grey'));

      final r = container.read(autonomyProvider).byKey('grey');
      final f = container.read(formatsProvider);
      expect(find.text(f.days(r.days)), findsWidgets);
      expect(find.text(r.label), findsWidgets);

      await teardownTree(tester);
    });

    testWidgets('the breakdown terms are the model\'s own components', (
      tester,
    ) async {
      await pumpAt(tester, Routes.resourceFor('water'));

      final r = container.read(autonomyProvider).byKey('water');
      final f = container.read(formatsProvider);
      for (final e in r.breakdown.entries) {
        // The value renders through `Formats.measure` in the resource's own
        // unit — the same conversion rule as every other number on screen.
        // The label is localised, so the raw key is no longer asserted; the
        // traceability claim lives in the values.
        expect(
          find.text(f.measure(Measure.litres(e.value, step: 0.1))),
          findsWidgets,
          reason: '${e.key} value does not match the model',
        );
      }

      await teardownTree(tester);
    });

    testWidgets('an unknown resource key falls back rather than throwing', (
      tester,
    ) async {
      await pumpAt(tester, Routes.resourceFor('unicorn'));

      expect(
        find.text(container.read(autonomyProvider).binding.label),
        findsWidgets,
      );
      expect(tester.takeException(), isNull);

      await teardownTree(tester);
    });

    testWidgets('with no logs the chart says so instead of drawing zeroes', (
      tester,
    ) async {
      await pumpAt(tester, Routes.resourceFor('grey'));

      expect(
        find.textContaining('Nothing logged in this window'),
        findsOneWidget,
      );
      // No measured days, so no delta may be claimed.
      expect(find.textContaining('vs. est.'), findsNothing);

      await teardownTree(tester);
    });

    testWidgets('with logs the delta is the measured-vs-estimate figure', (
      tester,
    ) async {
      final logs = LogRepo(db);
      final base = DateTime.now().toUtc().subtract(const Duration(days: 9));
      for (var i = 0; i < 4; i++) {
        await logs.add(
          type: LogType.dumpGrey,
          resource: ResourceKind.grey,
          amount: -24,
          occurredAt: base.add(Duration(days: i * 3)),
        );
      }

      await pumpAt(tester, Routes.resourceFor('grey'));

      final series = container.read(dailySeriesProvider('grey'));
      final estimate = container
          .read(priorAutonomyProvider)
          .byKey('grey')
          .ratePerDay;
      final delta = deltaVsEstimate(series, estimate);
      expect(delta, isNotNull);

      expect(
        find.text(
          '${delta! >= 0 ? '+' : '−'}${(delta.abs() * 100).round()}% vs. est.',
        ),
        findsOneWidget,
      );

      await teardownTree(tester);
    });
  });

  group('the chart is data, not a picture', () {
    testWidgets('a screen reader gets a day-by-day table, not "image"', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();

      final logs = LogRepo(db);
      final base = DateTime.now().toUtc().subtract(const Duration(days: 7));
      for (var i = 0; i < 3; i++) {
        await logs.add(
          type: LogType.dumpGrey,
          resource: ResourceKind.grey,
          amount: -21,
          occurredAt: base.add(Duration(days: i * 3)),
        );
      }

      await pumpAt(tester, Routes.resourceFor('grey'));

      final series = container.read(dailySeriesProvider('grey'));
      final f = container.read(formatsProvider);
      final measured = series.where((d) => d.measured).toList();
      expect(measured, isNotEmpty);

      // The summary, then one node per measured day.
      expect(
        find.bySemanticsLabel(RegExp('Daily use chart, 14 days')),
        findsOneWidget,
      );
      for (final d in measured) {
        // Spoken through the same Measure conversion the screen renders with,
        // so an imperial user hears gallons over gallon bars.
        expect(
          find.bySemanticsLabel(
            '${f.weekday(d.day)} ${f.date(d.day)}: '
            '${f.measure(canonicalMeasure('grey', d.amount), withSymbol: false)}'
            ' litres',
          ),
          findsOneWidget,
          reason: 'no spoken value for ${d.day}',
        );
      }

      // The unit is spoken, not a symbol — "L" is read as the letter L.
      expect(find.bySemanticsLabel(RegExp(r': .* litres$')), findsWidgets);

      handle.dispose();
      await teardownTree(tester);
    });

    testWidgets('an empty chart says it is empty rather than staying silent', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpAt(tester, Routes.resourceFor('grey'));

      expect(
        find.bySemanticsLabel(RegExp('Nothing logged in the last 14 days')),
        findsOneWidget,
      );

      handle.dispose();
      await teardownTree(tester);
    });

    testWidgets('confidence is spoken, not only dashed', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpAt(tester, Routes.resourceFor('grey'));

      final r = container.read(autonomyProvider).byKey('grey');
      expect(
        find.bySemanticsLabel(RegExp(confidenceLabel(r.confidence))),
        findsWidgets,
        reason: 'a dashed ring is invisible to a screen reader and in sunlight',
      );

      handle.dispose();
      await teardownTree(tester);
    });
  });
}
