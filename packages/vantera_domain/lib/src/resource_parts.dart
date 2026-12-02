part of 'resource.dart';

/// English verdict rendering, split out of `resource.dart` purely for size:
/// `tool/check_sizes.dart` caps a class at 150 lines.
///
/// A part, not a separate library: the helpers are private to [Autonomy] and
/// the getter reads its verdict facts.
extension AutonomyVerdict on Autonomy {
  /// The two-line verdict, in English.
  ///
  /// The fallback for callers with no localisations: the home-screen widget,
  /// the share sheet and the Siri response, none of which have a widget tree.
  /// Every screen goes through `verdictText` instead.
  (String, String) get verdict {
    final facts = verdictFacts;
    return switch (facts.kind) {
      VerdictKind.closeCall => (
        // Sentence case, applied to the finished list rather than to the first
        // name. `_short` cannot capitalise its own output: which name lands
        // first depends on which resources are contending, so capitalising
        // 'water' there rendered "grey water and Fresh water" when water was
        // second and "grey water and power run out together." — a sentence
        // starting lowercase — whenever water was not contending at all.
        '${_capitalise(_sentenceList([for (final k in facts.contenderKeys) _short(k)]))} run out together.',
        'They are within the margin of this estimate — log a few fills and '
            'we can tell them apart.',
      ),
      VerdictKind.grey => (
        'Grey water runs out first.',
        'Not power. Most people get this wrong.',
      ),
      VerdictKind.water => (
        'Fresh water runs out first.',
        'Not power. Most people get this wrong.',
      ),
      VerdictKind.powerNoHeadroom => (
        'Power runs out first.',
        'Nothing else is holding you back.',
      ),
      VerdictKind.power => (
        'Power runs out first.',
        'Your grey tank has ${facts.headroomDays} days of '
            'headroom you’re not using.',
      ),
      VerdictKind.propane => (
        'Propane runs out first.',
        'Not water — your tanks outlast your bottles.',
      ),
    };
  }

  /// Lowercase throughout, because these are only ever assembled into a list
  /// and the finished list is what gets sentence case — see [verdict].
  static String _short(String key) => switch (key) {
    'water' => 'fresh water',
    'grey' => 'grey water',
    'power' => 'power',
    _ => 'propane',
  };

  static String _sentenceList(List<String> xs) => xs.length == 2
      ? '${xs[0]} and ${xs[1]}'
      : '${xs.take(xs.length - 1).join(', ')} and ${xs.last}';

  static String _capitalise(String s) =>
      s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
}
