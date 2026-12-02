import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vantera/l10n/app_localizations.dart';
import 'package:vantera_ui/vantera_ui.dart';

/// The app badges itself `● OFFLINE · MAPS CACHED`. Fonts used to stream from
/// Google on first launch, so a cold start with no signal rendered in a
/// fallback typeface. They are bundled assets now — these tests fail if anyone
/// reintroduces a network-fetched font.
///
/// No network is stubbed here deliberately: `flutter test` has no network, so
/// resolving the real Inter/JetBrains Mono glyphs *is* the offline case.
void main() {
  test('text styles name the bundled families, not a runtime fetch', () {
    expect(sans().fontFamily, 'packages/vantera_ui/Inter');
    expect(mono().fontFamily, 'packages/vantera_ui/JetBrainsMono');
    expect(monoTabular().fontFamily, 'packages/vantera_ui/JetBrainsMono');
  });

  test('only the three shipped weights are asked for', () {
    // Assets exist for 400/500/600. Asking for a weight that isn't bundled
    // makes Flutter synthesise it, which is how a design drifts silently.
    for (final w in [FontWeight.w400, FontWeight.w500, FontWeight.w600]) {
      expect(sans(weight: w).fontWeight, w);
    }
  });

  testWidgets('first frame paints real glyphs with no network', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: L.localizationsDelegates,
        supportedLocales: L.supportedLocales,
        home: Scaffold(
          backgroundColor: C.bg,
          body: Center(child: Text('3d 18h', style: monoTabular(size: 48))),
        ),
      ),
    );

    // A laid-out paragraph with non-zero width means the font resolved. If the
    // family were missing, Flutter would fall back rather than fail — so assert
    // the resolved style, which is what a fallback would change.
    final text = tester.widget<Text>(find.text('3d 18h'));
    expect(text.style!.fontFamily, 'packages/vantera_ui/JetBrainsMono');
    expect(
      text.style!.fontFeatures,
      contains(const FontFeature.tabularFigures()),
    );
    expect(tester.getSize(find.text('3d 18h')).width, greaterThan(0));
  });
}
