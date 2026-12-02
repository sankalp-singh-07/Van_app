import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

/// Runs once before every test file in this directory tree.
///
/// It exists for the goldens. `flutter test` renders text in a placeholder
/// font unless the real ones are registered, so without this a "golden" is a
/// picture of grey boxes and hollow squares — it changes when the layout
/// changes and says nothing about the typography or the iconography, which is
/// most of what a screenshot is for.
///
/// Everything in `FontManifest.json` is loaded, rather than a hand-written
/// list: that manifest is what the real app registers at startup, so this
/// cannot drift when a weight is added, and it picks up Flutter's own
/// `MaterialIcons` alongside the bundled Inter and JetBrains Mono.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  await _loadBundledFonts();

  // The same call `bootstrap` makes. Without it `intl` has only the system
  // locale's symbols, so a widget formatting a date with `defaultFormats`
  // ('en', not 'en_US') throws `LocaleDataException` — in a test, and only in a
  // test, which is the worst possible place for that difference to live.
  await initializeDateFormatting();

  return testMain();
}

Future<void> _loadBundledFonts() async {
  final manifest =
      jsonDecode(await rootBundle.loadString('FontManifest.json'))
          as List<dynamic>;

  for (final entry in manifest.cast<Map<String, dynamic>>()) {
    final loader = FontLoader(entry['family']! as String);
    for (final font
        in (entry['fonts']! as List<dynamic>).cast<Map<String, dynamic>>()) {
      loader.addFont(rootBundle.load(font['asset']! as String));
    }
    await loader.load();
  }

  // A manifest that resolved to nothing would leave every golden full of
  // boxes and every one of them passing against a baseline full of boxes.
  if (manifest.isEmpty) {
    throw StateError('FontManifest.json is empty — goldens would be worthless');
  }
  // Guard the specific thing the design depends on, by name.
  final families = manifest.map((e) => e['family']).toSet();
  for (final required in const [
    'packages/vantera_ui/Inter',
    'packages/vantera_ui/JetBrainsMono',
    'MaterialIcons',
  ]) {
    if (!families.contains(required)) {
      throw StateError('font family not bundled: $required');
    }
  }
}
