import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vantera/app/providers.dart';
import 'package:vantera/features/reveal/presentation/explain_screen.dart';
import 'package:vantera/l10n/app_localizations.dart';
import 'package:vantera_domain/vantera_domain.dart';

/// P6: the unit toggle is real, the formatters are locale-aware, and both
/// survive a right-to-left layout.
void main() {
  Future<void> pumpExplain(
    WidgetTester tester, {
    required UnitSystem system,
    TextDirection direction = TextDirection.ltr,
  }) async {
    tester.view.physicalSize = const Size(393 * 3, 852 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [vanStateProvider.overrideWith(() => _FixedVan(system))],
        child: Directionality(
          textDirection: direction,
          child: const MaterialApp(
            localizationsDelegates: L.localizationsDelegates,
            supportedLocales: L.supportedLocales,
            home: ExplainScreen(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  group('gauge labels in each unit system', () {
    // The tank capacities the design ships with: 100 L fresh, 45 L cassette.
    const expected = {
      UnitSystem.metric: [
        '100 L capacity',
        '45 L cassette · emptied at any WC',
      ],
      UnitSystem.usCustomary: [
        '26 gal capacity',
        '12 gal cassette · emptied at any WC',
      ],
      UnitSystem.imperial: [
        '22 gal capacity',
        '10 gal cassette · emptied at any WC',
      ],
    };

    for (final entry in expected.entries) {
      testWidgets(entry.key.name, (tester) async {
        await pumpExplain(tester, system: entry.key);
        for (final line in entry.value) {
          expect(
            find.textContaining(line),
            findsOneWidget,
            reason: '${entry.key.name}: $line',
          );
        }
      });
    }
  });

  testWidgets('the arithmetic screen lays out right-to-left', (tester) async {
    // Arabic, Hebrew and Persian van dwellers exist. A row that only works
    // left-to-right overflows here rather than in a store review.
    await pumpExplain(
      tester,
      system: UnitSystem.metric,
      direction: TextDirection.rtl,
    );

    expect(find.text('The arithmetic'), findsOneWidget);
    expect(find.textContaining('100 L capacity'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('no month name, thousands regex or date pattern is hand-rolled', () {
    // The acceptance criterion, enforced. `intl` owns all three; anything
    // matching here has reintroduced the thing P6 deleted.
    final offenders = <String>[];
    final banned = <String, RegExp>{
      'a hardcoded month name': RegExp(
        r"'(January|February|March|April|June|July|September|October|"
        r"November|December)'",
      ),
      'a hand-rolled thousands separator': RegExp(r'\(\\d\)\(\?='),
      'a hardcoded weekday list': RegExp(r"'Mon'\s*,\s*'Tue'"),
    };

    for (final dir in ['lib', 'packages']) {
      for (final f in Directory(dir).listSync(recursive: true)) {
        if (f is! File || !f.path.endsWith('.dart')) continue;
        if (f.path.contains('.g.dart') || f.path.contains('generated')) {
          continue;
        }
        final source = f.readAsStringSync();
        banned.forEach((what, pattern) {
          if (pattern.hasMatch(source)) offenders.add('${f.path}: $what');
        });
      }
    }

    expect(offenders, isEmpty);
  });
}

/// Pins the unit system without walking the whole onboarding flow.
class _FixedVan extends VanNotifier {
  _FixedVan(this.system);

  final UnitSystem system;

  @override
  VanState build() => VanState(system: system);
}
