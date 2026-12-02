// P28 · "No test is `skip`ped without a linked issue."
//
// A skipped test is a decision to ship without that coverage. That is
// sometimes correct — the goldens are host-specific and skipped by default,
// which is a documented choice with a reason next to it in `dart_test.yaml`.
// What is never correct is a skip with no reason, because six months later
// nobody can tell the difference between "this is deliberate" and "this broke
// and somebody was in a hurry".
//
// So: every `skip:` must carry either an issue reference (`#123`, or a URL) or
// a reason string long enough to be an actual sentence.
import 'dart:io';

const _roots = ['test', 'integration_test', 'packages/vantera_domain/test'];

/// `skip: true`, `skip: 'why'`, `@Skip('why')`, `markTestSkipped('why')`.
final _skip = RegExp(r'''(\bskip\s*:\s*|@Skip\(|markTestSkipped\()(.*)$''');

/// An issue number or a link to one.
final _issue = RegExp(r'(#\d+|https?://\S+)');

/// Long enough to be a sentence rather than a shrug. "flaky" is not a reason;
/// "flaky on API 26 only, the emulator's clock jumps" is.
const _minReasonLength = 25;

void main() {
  final violations = <String>[];

  for (final root in _roots) {
    final dir = Directory(root);
    if (!dir.existsSync()) continue;

    for (final entity in dir.listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.dart')) continue;

      final path = entity.path.replaceAll(r'\', '/');
      final lines = entity.readAsLinesSync();

      for (var i = 0; i < lines.length; i++) {
        final line = lines[i];
        if (line.trimLeft().startsWith('//')) continue;

        final match = _skip.firstMatch(line);
        if (match == null) continue;

        final rest = match.group(2) ?? '';
        if (_issue.hasMatch(rest)) continue;
        if (_reason(rest).length >= _minReasonLength) continue;

        violations.add('$path:${i + 1}: ${line.trim()}');
      }
    }
  }

  if (violations.isEmpty) {
    stdout.writeln('No unexplained skips.');
    return;
  }

  stderr.writeln(
    'Every skipped test needs a linked issue or a reason that is an actual '
    'sentence. A bare `skip: true` is indistinguishable from a test somebody '
    'switched off in a hurry.\n',
  );
  violations.forEach(stderr.writeln);
  exit(1);
}

/// The quoted part of `skip: 'why'`, or the empty string when it is a bare
/// boolean.
String _reason(String rest) {
  final quoted = RegExp('''["'](.*?)["']''').firstMatch(rest);
  return quoted?.group(1) ?? '';
}
