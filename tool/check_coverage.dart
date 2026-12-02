// P28 · "Unit: 100% of `vantera_domain`, no exceptions — it is pure and it is
// the product."
//
//     cd packages/vantera_domain && dart test --coverage=coverage
//     dart run coverage:format_coverage --lcov --in=coverage --out=lcov.info \
//       --report-on=lib
//     dart run tool/check_coverage.dart packages/vantera_domain/lcov.info
//
// 100 % is a strange bar for an app and the right one here. `vantera_domain`
// has no Flutter, no IO, no clock and no randomness: every line is reachable
// from a pure function call with a value in and a value out. A line that cannot
// be covered in that package is a line that cannot happen, and deleting it is
// the fix.
//
// This reads lcov rather than shelling out to a coverage tool so the failure
// message can name the uncovered lines. "Coverage is 99.2 %" sends someone to a
// browser; "autonomy.dart:314 is never executed" sends them to the line.
import 'dart:io';

/// The target, from P28. Not yet met.
const _targetPercent = 100.0;

/// The ratchet. Coverage may not fall below this, and when it rises more than
/// [_slack] above it, this number must be raised — which is what stops the
/// floor rotting at whatever it happened to be on the day it was introduced.
///
/// It is here rather than at [_targetPercent] because the gate was added with
/// 101 lines still uncovered, and a permanently red build is a build nobody
/// reads. The tool prints every uncovered line on failure; closing them is
/// what raises this number, and nothing else can.
///
/// There is no per-file exclude list on purpose. The moment one exists, it
/// grows.
const _requiredPercent = 93.0;

/// How far above the floor coverage may drift before the floor must be moved.
const _slack = 1.0;

void main(List<String> args) {
  final path = args.isEmpty ? 'packages/vantera_domain/lcov.info' : args.first;
  final file = File(path);

  if (!file.existsSync()) {
    stderr.writeln(
      '$path does not exist. Generate it with:\n'
      '  cd packages/vantera_domain\n'
      '  dart test --coverage=coverage\n'
      '  dart run coverage:format_coverage --lcov --in=coverage '
      '--out=lcov.info --report-on=lib',
    );
    exit(1);
  }

  final uncovered = <String, List<int>>{};
  var total = 0;
  var hit = 0;
  String? current;

  for (final line in file.readAsLinesSync()) {
    if (line.startsWith('SF:')) {
      current = line.substring(3).replaceAll(r'\', '/');
      continue;
    }
    if (!line.startsWith('DA:') || current == null) continue;

    // DA:<line>,<execution count>
    final parts = line.substring(3).split(',');
    final lineNumber = int.parse(parts[0]);
    final count = int.parse(parts[1]);

    total++;
    if (count > 0) {
      hit++;
    } else {
      (uncovered[current] ??= []).add(lineNumber);
    }
  }

  if (total == 0) {
    stderr.writeln('$path records no lines at all — did the run produce data?');
    exit(1);
  }

  final percent = hit / total * 100;
  stdout.writeln(
    'vantera_domain: $hit/$total lines '
    '(${percent.toStringAsFixed(2)} %, floor $_requiredPercent %, '
    'target $_targetPercent %).',
  );

  if (percent >= _requiredPercent) {
    if (percent < _targetPercent && percent > _requiredPercent + _slack) {
      stderr.writeln(
        'Coverage has risen to ${percent.toStringAsFixed(2)} %. Raise '
        '_requiredPercent in tool/check_coverage.dart to '
        '${(percent - 0.5).toStringAsFixed(1)} so the gain cannot be lost '
        'again — a floor that is never moved is a floor at whatever the number '
        'happened to be the day it was introduced.',
      );
      exit(1);
    }
    return;
  }

  stderr.writeln('\nNever executed:');
  for (final entry in uncovered.entries) {
    stderr.writeln('  ${entry.key}: ${_ranges(entry.value).join(', ')}');
  }
  stderr.writeln(
    '\nThe domain package is pure: every line is reachable from a function '
    'call with a value in and a value out. A line that cannot be covered here '
    'is a line that cannot happen, and deleting it is the fix.',
  );
  stderr.writeln(
    '$total - $hit = ${total - hit} lines between here and the '
    '$_targetPercent % the phase asks for.',
  );
  exit(1);
}

/// `12, 13, 14, 40` reads better as `12-14, 40` when a whole function is
/// missing, which is the usual case.
List<String> _ranges(List<int> lines) {
  lines.sort();
  final out = <String>[];
  var start = lines.first;
  var previous = start;

  for (final line in lines.skip(1)) {
    if (line == previous + 1) {
      previous = line;
      continue;
    }
    out.add(start == previous ? '$start' : '$start-$previous');
    start = previous = line;
  }
  out.add(start == previous ? '$start' : '$start-$previous');
  return out;
}
