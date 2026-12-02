import 'dart:convert';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vantera/l10n/app_localizations.dart';

/// Stream D · locale coverage gate.
///
/// `untranslated.json` lists 13 keys x 9 locales whose EN fallback ships
/// while translations are outstanding. This test fails if a `paywall*`,
/// `reveal*` or `buildDiscard*` key is missing from the EN template (no
/// fallback exists at all) or is missing from a locale WITHOUT being tracked
/// in `untranslated.json` (a silent gap). Tracked gaps pass — they are marked
/// `needs-l10n`, not hidden — so this documents the interim rather than
/// walling panels off.
void main() {
  const gatedPrefixes = ['paywall', 'reveal', 'buildDiscard'];

  Map<String, dynamic> enArb() => jsonDecode(
    File('lib/l10n/app_en.arb').readAsStringSync(),
  )
      as Map<String, dynamic>;

  test('gated keys exist in the EN template (fallback exists)', () {
    final arb = enArb();
    final keys = arb.keys
        .where((k) => !k.startsWith('@'))
        .where(
          (k) => gatedPrefixes.any(
            (p) => k == p || k.startsWith(p),
          ),
        )
        .toList();
    expect(keys, isNotEmpty, reason: 'no gated keys found in app_en.arb');
    // Spot-check the wall/beat keys the interim relies on.
    for (final k in [
      'revealWall',
      'revealWallClose',
      'paywallWallTitle',
      'paywallWall',
      'buildDiscardTitle',
      'buildDiscardBody',
    ]) {
      expect(
        arb.containsKey(k),
        isTrue,
        reason: '$k missing from app_en.arb — no EN fallback exists',
      );
    }
  });

  test('gated keys render through L (EN fallback, never empty)', () {
    final l = lookupL(const Locale('en'));
    expect(l.revealWall('Water', 'Sunday'), isNotEmpty);
    expect(l.revealWallClose('water', 'Sunday'), isNotEmpty);
    expect(l.paywallWallTitle('Water'), isNotEmpty);
    expect(l.paywallWall('Sunday'), isNotEmpty);
    expect(l.buildDiscardTitle, isNotEmpty);
    expect(l.buildDiscardBody, isNotEmpty);
    // New Stream D keys also fall back.
    expect(l.shareBattery('600 Ah'), isNotEmpty);
    expect(l.batteryChemName('LiFePO₄'), isNotEmpty);
    expect(l.explainListSeparator, isNotEmpty);
    expect(l.mapSemantic, isNotEmpty);
  });

  test('missing gated translations are tracked as needs-l10n', () {
    final tracked =
        (jsonDecode(File('lib/l10n/untranslated.json').readAsStringSync())
                as Map<String, dynamic>)
            .map((k, v) => MapEntry(k, (v as List).cast<String>()));
    final arb = enArb();
    const locales = [
      'de',
      'es',
      'fr',
      'it',
      'ja',
      'ko',
      'pt',
      'pt_BR',
      'zh',
    ];
    final failures = <String>[];
    for (final loc in locales) {
      final other =
          jsonDecode(File('lib/l10n/app_$loc.arb').readAsStringSync())
              as Map<String, dynamic>;
      for (final key in arb.keys.where(
        (k) =>
            !k.startsWith('@') &&
            gatedPrefixes.any((p) => k == p || k.startsWith(p)),
      )) {
        final present = other.containsKey(key);
        final isTracked = (tracked[loc] ?? const <String>[]).contains(key);
        if (!present && !isTracked) {
          failures.add('$loc:$key missing and untracked');
        }
      }
    }
    expect(failures, isEmpty, reason: failures.join('\n'));
  });
}
