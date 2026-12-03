/// Step-5 regression (Batch-1 fix): the extractor's exit code is the verdict.
///
/// Batch 1 showed two gaps at Step 5 of tool/worldwide_process.ps1:
/// (a) the batch wrapper promoted the extractor's stderr summary to a
///     terminating error (pinned in test/worldwide_batch_test.dart), and
/// (b) the single-unit script itself never read the extractor's exit code --
///     it only checked that an elements file exists, so a stale file from a
///     previous run could mask a real failure.
///
/// Static pins on the script: the node call stays unredirected (stderr is
/// audit trail), the LASTEXITCODE gate sits between the call and the
/// existence check, and a stale elements file alone must not pass.
/// NEVER writes data/worldwide-coverage.json.
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

String get _single => File('tool/worldwide_process.ps1').readAsStringSync();
String get _extractJs => File('tool/pbf_extract/extract.js').readAsStringSync();

void main() {
  test('step 5 gates on the real extractor exit code', () {
    final call = _single.indexOf(
      r'node tool/pbf_extract/extract.js --in $pbf --out $elements',
    );
    expect(call, isNot(-1));
    final gate = _single.indexOf(r'if ($LASTEXITCODE -ne 0)', call);
    expect(
      gate,
      isNot(-1),
      reason: 'LASTEXITCODE gate must immediately follow the extract call',
    );
    expect(
      _single.indexOf('extract produced no', gate),
      isNot(-1),
      reason: 'existence check stays as second line of defence, after the gate',
    );
    expect(
      gate - call,
      lessThan(200),
      reason: 'nothing may run between extractor and its exit-code check',
    );
  });

  test('step 5 never silences the extractor stderr summary', () {
    // The summary + memory lines are the per-unit audit trail (Norway keeps
    // them in extract.stderr.log). The fix is caller-side Continue, never
    // swallowing stderr here.
    expect(
      _single,
      contains(r'node tool/pbf_extract/extract.js --in $pbf --out $elements'),
    );
    expect(_single, isNot(contains('extract.js" 2>')));
    expect(_single, isNot(contains('extract.js 2>')));
    expect(_extractJs, contains('process.stderr.write'));
    expect(_extractJs, contains('emitted='));
  });
}
