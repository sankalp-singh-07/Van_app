// P26 · the budgets that are measured by a build artifact rather than by a
// running test: cold start, and the size of the thing the user downloads.
//
//     dart run tool/check_budgets.dart startup [build/start_up_info.json]
//     dart run tool/check_budgets.dart size <path-to-apk-or-ipa> [...]
//
// Cold start is measured by the SDK, not by us: `flutter run --trace-startup
// --profile` writes `build/start_up_info.json` on the way up. A test cannot
// observe its own process starting, so any number a test reported would be the
// time from "the engine is already warm" to "a widget appeared" — which is not
// what a user experiences and not what the budget is about.
import 'dart:convert';
import 'dart:io';

import 'budgets.dart';

void main(List<String> args) {
  final command = args.isEmpty ? '' : args.first;
  final rest = args.skip(1).toList();

  switch (command) {
    case 'startup':
      _startup(rest.isEmpty ? 'build/start_up_info.json' : rest.first);
    case 'size':
      _size(rest);
    default:
      stderr.writeln(
        'usage: check_budgets.dart startup [start_up_info.json]\n'
        '       check_budgets.dart size <artifact> [...]',
      );
      exit(64);
  }
}

void _startup(String path) {
  final file = File(path);
  if (!file.existsSync()) {
    // Loud, not skipped. A missing trace means the `--trace-startup` run did
    // not happen, and a budget that quietly passes when it was never measured
    // is worse than no budget.
    stderr.writeln(
      '$path does not exist. Cold start is measured by\n'
      '  flutter run --profile --trace-startup --flavor dev -d <device>\n'
      'which writes it. Without that run there is nothing to check.',
    );
    exit(1);
  }

  final json = jsonDecode(file.readAsStringSync()) as Map<String, Object?>;

  // `timeToFirstFrameRasterizedMicros` is the first frame the user could
  // actually see. `timeToFirstFrameMicros` is the first frame *built*, which
  // on a slow GPU can be most of a second earlier and is not what anybody is
  // waiting for.
  final micros =
      (json['timeToFirstFrameRasterizedMicros'] ??
              json['timeToFirstFrameMicros'])
          as int?;
  if (micros == null) {
    stderr.writeln('$path has no first-frame timing: ${json.keys}');
    exit(1);
  }

  final ms = micros / 1000;
  stdout.writeln(
    'Cold start to first rasterized frame: ${ms.toStringAsFixed(0)} ms '
    '(budget $coldStartMs ms).',
  );
  if (ms > coldStartMs) {
    stderr.writeln(
      'Cold start is over budget by ${(ms - coldStartMs).toStringAsFixed(0)} '
      'ms. What lands before the first frame is in `bootstrap` — the database '
      'open, the profile read and the identity read. Anything else added '
      'there is paid by every launch, forever.',
    );
    exit(1);
  }
}

void _size(List<String> paths) {
  if (paths.isEmpty) {
    stderr.writeln('check_budgets.dart size needs at least one artifact');
    exit(64);
  }

  var failed = false;
  for (final path in paths) {
    final file = File(path);
    if (!file.existsSync()) {
      stderr.writeln('$path does not exist');
      failed = true;
      continue;
    }

    final mb = file.lengthSync() / (1024 * 1024);
    final isAab = path.endsWith('.aab');
    final ceiling = path.endsWith('.ipa') ? ipaCeilingMb : apkCeilingMb;
    // AAB is smaller than APK (no per-ABI duplication) — allow same ceiling
    // but note it explicitly so tightening APK doesn't hide AAB bloat
    if (isAab) stdout.writeln('  (AAB uses APK ceiling $ceiling MB)');

    stdout.writeln('$path: ${mb.toStringAsFixed(1)} MB (ceiling $ceiling MB).');
    if (mb > ceiling) {
      stderr.writeln(
        '$path is over its ceiling. The usual causes, in order: an asset '
        'nobody deletes, a font weight nobody uses, and a dependency pulled '
        'in for one function.',
      );
      failed = true;
    }
  }

  if (failed) exit(1);
}
