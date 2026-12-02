import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vantera/l10n/app_localizations.dart';

/// Stream D · locale fallback (pt_BR kept, never removed).
///
/// Verifies `lookupL` canonicalization: `pt_BR` resolves to the Brazilian
/// Portuguese class, while nearby-but-different locales (`zh_Hant`,
/// `es_MX`) fall back by language code. The `pt_BR` entry in
/// `supportedLocales` must NOT be removed as a "fix" — the fix is fallback,
/// and this test fails if the locale disappears.
void main() {
  test('pt_BR locale is still supported (do not remove)', () {
    expect(
      L.supportedLocales,
      contains(const Locale('pt', 'BR')),
      reason: 'pt_BR must stay in supportedLocales; fix fallback, not removal',
    );
  });

  test('pt_BR resolves to the BR catalogue, plain pt to pt', () {
    // Subclasses (LPtBr/LPt/…) are not exported from app_localizations.dart,
    // so assert on the canonical locale name instead of the type.
    expect(lookupL(const Locale('pt', 'BR')).localeName, 'pt_BR');
    expect(lookupL(const Locale('pt')).localeName, 'pt');
  });

  test('zh_Hant falls back to zh (simplified interim)', () {
    final l = lookupL(
      const Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant'),
    );
    expect(l.localeName, 'zh');
    expect(l.revealHeroSemantic('3d 0h'), isNotEmpty);
  });

  test('es_MX falls back to es', () {
    final l = lookupL(const Locale('es', 'MX'));
    expect(l.localeName, 'es');
    expect(l.retry, isNotEmpty);
  });

  test('pt_BR hero + pill strings render', () {
    final l = lookupL(const Locale('pt', 'BR'));
    expect(l.revealHeroSemantic('3d 0h'), isNotEmpty);
    expect(l.pillOffline, isNotEmpty);
    expect(l.pillOnline, isNotEmpty);
  });

  test('list separator is locale-aware (CJK ideographic comma)', () {
    expect(lookupL(const Locale('en')).explainListSeparator, ', ');
    expect(lookupL(const Locale('ja')).explainListSeparator, '、');
    expect(lookupL(const Locale('zh')).explainListSeparator, '、');
  });
}
