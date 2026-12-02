// P12 · **no position field may reach any network call**, including analytics
// and crash reports.
//
// `test/passive_observation_test.dart` asserts this for the two payloads that
// exist today by decoding them and looking. That test is the real guarantee.
// This exists for the payload nobody has written yet: it fails at the moment
// someone types `'lat': lat` into a new `jsonEncode`, which is the only moment
// they are thinking about whether it belongs there.
//
// Deliberately crude. A grep cannot understand the code, and a clever version
// of this that tried would either miss things or need suppressions — so it
// looks for coordinates being *serialised*, in the two places serialisation
// happens, and says exactly what it found.
import 'dart:io';

/// Files that legitimately build outbound JSON. Anything else naming these
/// fields is storing or reading them, which is allowed and is the whole point
/// of having them on disk.
const _egressRoots = ['lib/repo', 'lib/sync', 'lib/data'];

/// A coordinate being written into a payload: `'lat': …`, `"longitude": …`.
final _serialisedCoordinate = RegExp(
  r'''['"]?(lat|lon|latitude|longitude|coords?|coordinates|position|geo\w*)['"]?\s*:''',
  caseSensitive: false,
);

/// Where a payload is built. Only lines inside one of these count — a `lat:`
/// named argument to a drift companion is a database write, not egress.
final _payloadBuilder = RegExp(r'jsonEncode|payload\s*:');

void main() {
  final violations = <String>[];

  for (final root in _egressRoots) {
    final dir = Directory(root);
    if (!dir.existsSync()) continue;

    for (final entity in dir.listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.dart')) continue;

      final path = entity.path.replaceAll(r'\', '/');
      final lines = entity.readAsLinesSync();

      // A payload literal is a small block. Track whether we are inside one by
      // brace depth from the line that opened it — good enough to tell a
      // `jsonEncode({...})` body from the rest of a method, and it fails
      // loudly rather than silently when it is unsure.
      var depth = 0;
      var inPayload = false;

      for (var i = 0; i < lines.length; i++) {
        final line = lines[i];

        if (!inPayload && _payloadBuilder.hasMatch(line)) {
          inPayload = true;
          depth = 0;
        }

        if (inPayload) {
          if (_serialisedCoordinate.hasMatch(line)) {
            violations.add('$path:${i + 1}: ${line.trim()}');
          }
          depth += '{(['.split('').fold(0, (n, c) => n + _count(line, c));
          depth -= '})]'.split('').fold(0, (n, c) => n + _count(line, c));
          if (depth <= 0 && i > 0) inPayload = false;
        }
      }
    }
  }

  if (violations.isEmpty) {
    stdout.writeln('No position fields in outbound payloads.');
    return;
  }

  stderr.writeln(
    'Position data is being serialised into an outbound payload.\n'
    'The location primer promises "your position never leaves the phone", and '
    'P12 makes that a hard requirement. If a feature genuinely needs '
    'coordinates server-side, it needs its own consent and its own ADR — not '
    'this one.\n',
  );
  violations.forEach(stderr.writeln);
  exit(1);
}

int _count(String s, String c) => s.split(c).length - 1;
