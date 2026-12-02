import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vantera/app/toast.dart';
import 'package:vantera/l10n/app_localizations.dart';
import 'package:vantera/l10n/l10n_bridges.dart';
import 'package:vantera_domain/vantera_domain.dart';
import 'package:vantera_ui/vantera_ui.dart';

/// Stream D · UI/UX polish, a11y, i18n, theming, responsiveness.
///
/// Pure-logic gates plus light widget pumps (no DB, no platform channels).
void main() {
  group('tokens', () {
    test('C.danger is opaque and contrast-gated on dark surfaces', () {
      expect(C.danger.a, 1.0);
      expect(contrastRatio(C.danger, C.bg), greaterThanOrEqualTo(4.5));
      expect(contrastRatio(C.danger, C.panel), greaterThanOrEqualTo(4.5));
    });

    test('systemUiOverlayFor respects platform brightness', () {
      expect(
        systemUiOverlayFor(Brightness.dark),
        C.systemUiOverlayStyle,
      );
      final light = systemUiOverlayFor(Brightness.light);
      expect(
        light.statusBarIconBrightness,
        Brightness.dark,
        reason: 'light chrome must keep the status bar legible; '
            'no full light theme is built (out of scope)',
      );
      // Dark surfaces are kept and documented — same bg, light icons below.
      expect(light.systemNavigationBarColor, C.bg);
    });
  });

  group('readingTime', () {
    test('latin charges per word over the floor', () {
      expect(
        readingTime('hello world'),
        const Duration(milliseconds: 2000 + 2 * 200),
      );
    });

    test('empty message returns the floor', () {
      expect(readingTime('   '), const Duration(milliseconds: 2000));
    });

    test('CJK charges per rune, not per word', () {
      // No spaces: word arithmetic would charge a single word.
      const msg = '太陽能預報不可用';
      final expected = 2000 + msg.runes.length * 120;
      expect(readingTime(msg).inMilliseconds, expected);
    });

    test('cap rises for large textScaler', () {
      final longCjk = List.filled(100, '太陽').join();
      expect(
        readingTime(longCjk, textScaler: 1.0).inMilliseconds,
        8000,
        reason: 'capped at 8 s at default size',
      );
      final large = readingTime(longCjk, textScaler: 1.5).inMilliseconds;
      expect(large, greaterThan(8000));
      expect(large, lessThanOrEqualTo(12000));
    });

    test('toast bottom offset clears the tab bar', () {
      expect(kToastBottomOffset, 90.0);
    });
  });

  group('bridges', () {
    test('capitaliseFor passes CJK through, capitalises latin', () {
      expect(capitaliseFor('en', 'fresh water'), 'Fresh water');
      expect(capitaliseFor('ja', '淡水'), '淡水');
      expect(capitaliseFor('zh', '淡水'), '淡水');
      expect(capitaliseFor('ko', '담수'), '담수');
      expect(capitaliseFor('en', ''), '');
    });

    test('localizedJoin uses the middle dot', () {
      final l = lookupL(const Locale('en'));
      expect(localizedJoin(l, ['a', 'b']), 'a · b');
    });
  });

  group('widgets', () {
    testWidgets('eyebrow floors body-adjacent mono at 12 px', (tester) async {
      await tester.pumpWidget(
        const Directionality(
          textDirection: TextDirection.ltr,
          child: _EyebrowProbe(),
        ),
      );
      final text = tester.widget<Text>(find.byType(Text));
      expect(text.style?.fontSize, 12.0);
    });

    testWidgets('TankSlider builds labelled with 6 dp track / 14 dp thumb',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TankSlider(
              value: 50,
              min: 0,
              max: 100,
              step: 5,
              onChanged: (_) {},
              semanticLabel: 'Fresh water capacity',
              semanticValue: '50 litres',
            ),
          ),
        ),
      );
      expect(find.byType(Slider), findsOneWidget);
      final sliderEl = tester.element(find.byType(Slider));
      final theme = SliderTheme.of(sliderEl);
      expect(theme.trackHeight, 6.0);
      final thumb = theme.thumbShape;
      expect(thumb, isA<RoundSliderThumbShape>());
      expect(
        (thumb as RoundSliderThumbShape).enabledThumbRadius,
        14.0,
      );
    });

    testWidgets('CountUpHours announces the passed semantic label',
        (tester) async {
      final handle = tester.ensureSemantics();
      try {
        await tester.pumpWidget(
          const MaterialApp(
            home: Scaffold(
              body: CountUpHours(
                hours: 72,
                formats: defaultFormats,
                semanticLabel: 'You can stay out 3d 0h',
              ),
            ),
          ),
        );
        expect(
          find.bySemanticsLabel('You can stay out 3d 0h'),
          findsOneWidget,
        );
      } finally {
        handle.dispose();
      }
    });

    testWidgets('TabBarNav upper-cases labels', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            bottomNavigationBar: TabBarNav(
              onTap: (_) {},
              labels: const ['home', 'log', 'map', 'build'],
            ),
          ),
        ),
      );
      expect(find.text('HOME'), findsOneWidget);
      expect(find.text('MAP'), findsOneWidget);
    });

    testWidgets('SideNav upper-cases labels with explicit ARB labels',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SideNav(
              onTap: (_) {},
              labels: const ['home', 'log', 'map', 'build'],
            ),
          ),
        ),
      );
      expect(find.text('HOME'), findsOneWidget);
    });

    testWidgets('OfflinePill upper-cases the state word', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: OfflinePill(
              online: false,
              onlineLabel: 'online',
              offlineLabel: 'offline',
            ),
          ),
        ),
      );
      expect(find.textContaining('OFFLINE'), findsOneWidget);
    });

    testWidgets('CardFlow builds in LTR and RTL', (tester) async {
      for (final dir in [TextDirection.ltr, TextDirection.rtl]) {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Directionality(
                textDirection: dir,
                child: CardFlow(
                  children: [
                    for (var i = 0; i < 3; i++)
                      Panel(child: Text('card $i')),
                  ],
                ),
              ),
            ),
          ),
        );
        expect(find.text('card 0'), findsOneWidget);
        expect(find.text('card 2'), findsOneWidget);
      }
    });
  });
}

class _EyebrowProbe extends StatelessWidget {
  const _EyebrowProbe();

  @override
  Widget build(BuildContext context) => eyebrow('STEP 1 / 4');
}
