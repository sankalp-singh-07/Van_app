import 'package:flutter_test/flutter_test.dart';
import 'package:vantera/features/map/map_style.dart';
import 'package:vantera/features/map/region_download.dart';

void main() {
  group('packStyleUrlFor', () {
    test('empty define keeps the inline document (today behavior)', () {
      expect(packStyleUrlFor(''), darkStyleJson());
    });

    test('configured URL passes through verbatim', () {
      // Verbatim matters: the packager matches offline packs to render
      // sources by URL string, so any normalization here would orphan packs.
      const url = 'https://example.com/styles/dark.json';
      expect(packStyleUrlFor(url), same(url));
    });
  });
}
