// Generates workers/static/dark.template.json from the single source of
// truth (`darkStyleJson`) — never hand-edit the template. Run:
//   flutter test test/style_template_test.dart
// then copy build/style/dark.template.json over workers/static/dark.template.json
// when the style changes. The `__TILE_URL__` placeholder is substituted with
// the environment tile URL by the Worker at serve time.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:vantera/features/map/map_style.dart';

void main() {
  test('style template matches darkStyleJson byte-for-byte', () {
    const placeholder = '__TILE_URL__';
    final doc = darkStyleJson(url: placeholder);
    final decoded = jsonDecode(doc) as Map<String, Object?>;

    expect(decoded['version'], 8);
    final sources = decoded['sources'] as Map<String, Object?>;
    final omt = sources['omt'] as Map<String, Object?>;
    expect(omt['tiles'], [placeholder]);
    expect((decoded['layers'] as List).length, 6);
    expect(decoded.containsKey('glyphs'), isFalse);
    expect(decoded.containsKey('sprite'), isFalse);

    final out = File('build/style/dark.template.json')
      ..parent.createSync(recursive: true)
      ..writeAsStringSync('$doc\n');
    expect(out.existsSync(), isTrue);

    // The Worker's served copy must be identical: regenerate + re-copy it
    // whenever this test's byte-exactness assertion forces an update here.
    final committed = File('workers/static/dark.template.json');
    expect(
      committed.existsSync(),
      isTrue,
      reason: 'copy build/style/dark.template.json over it after regenerating',
    );
    expect(committed.readAsStringSync().trim(), doc);
  });
}
