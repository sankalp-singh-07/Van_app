/// Worldwide batch runner contract (tool/worldwide_batch.ps1).
///
/// Static pins on the script + pure-Dart mirrors of the selection/resume
/// logic. All fixtures are in-memory/temp-dir only: these tests NEVER
/// write data/worldwide-coverage.json.
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

String get _ps1 => File('tool/worldwide_batch.ps1').readAsStringSync();
String get _single => File('tool/worldwide_process.ps1').readAsStringSync();

bool isComplete(Map<String, dynamic> u) =>
    u['d1ImportStatus'] == 'staging-imported' &&
    u['validationStatus'] == 'passed';

/// Manifest order: macro-major, unit-minor. Returns first [n] queued slugs.
List<String> selectBatch(Map<String, dynamic> manifest, int n) {
  final macros =
      (manifest['macros'] as List)
          .map((m) => m as Map<String, dynamic>)
          .toList()
        ..sort((a, b) => (a['macro'] as int).compareTo(b['macro'] as int));
  final ordered = <Map<String, dynamic>>[];
  for (final m in macros) {
    for (final u in (m['units'] as List)) {
      ordered.add((u as Map).cast<String, dynamic>());
    }
  }
  return ordered
      .where((u) => !isComplete(u))
      .take(n)
      .map((u) => u['slug'] as String)
      .toList();
}

Map<String, dynamic> fixtureManifest() => {
  'macros': [
    {
      'macro': 1,
      'units': [
        {
          'slug': 'a',
          'd1ImportStatus': 'staging-imported',
          'validationStatus': 'passed',
        },
        {'slug': 'b'},
        {'slug': 'c'},
      ],
    },
    {
      'macro': 2,
      'units': [
        {'slug': 'd'},
        {
          'slug': 'e',
          'd1ImportStatus': 'staging-imported',
          'validationStatus': 'passed',
        },
        {'slug': 'f'},
      ],
    },
  ],
};

void main() {
  test('batch size configurable, default 20', () {
    expect(_ps1, contains(r'$BatchSize = 20'));
    expect(_ps1, contains(r'Select-Object -First $BatchSize'));
  });

  test('sequential, one unit at a time via single-unit contract', () {
    expect(_ps1, contains('tool/worldwide_process.ps1'));
    expect(_ps1, contains(r'foreach ($u in $selected)'));
    expect(_ps1, isNot(contains('Start-Job')));
    expect(_ps1, isNot(contains('ForEach-Object -Parallel')));
    expect(_ps1, contains('tool/pbf_extract/extract.js'));
  });

  test('selection: manifest order, skips complete', () {
    expect(selectBatch(fixtureManifest(), 10), ['b', 'c', 'd', 'f']);
    expect(selectBatch(fixtureManifest(), 2), ['b', 'c']);
  });

  test('resume after partial failure: successes skipped, failure retried', () {
    // b done, c failed (never marked complete), d queued.
    final m = fixtureManifest();
    final units1 = (m['macros'] as List)[0]['units'] as List;
    (units1[1] as Map)['d1ImportStatus'] = 'staging-imported';
    (units1[1] as Map)['validationStatus'] = 'passed';
    // c left without completion markers = still queued.
    expect(selectBatch(m, 10), ['c', 'd', 'f']);
  });

  test('fail-closed: failed units never gain completion markers', () {
    // Mirror of Update-ManifestAtomic gating: only exit-0 path updates.
    expect(_ps1, contains('NOT marked complete'));
    expect(_ps1, contains(r'$code -eq 0'));
    expect(_ps1, contains('SKIP'));
  });

  test('manifest updates atomic (temp + validate + rename)', () {
    expect(_ps1, contains('Update-ManifestAtomic'));
    expect(_ps1, contains('.tmp.'));
    expect(_ps1, contains(r'${PID}'));
    expect(_ps1, contains('Move-Item'));
    expect(_ps1, contains('ConvertFrom-Json'));
    // Atomic update must write valid JSON via temp file then rename.
    final dir = Directory.systemTemp.createTempSync('wwbatch-');
    try {
      final f = File('${dir.path}/m.json');
      f.writeAsStringSync(jsonEncode(fixtureManifest()));
      final raw = f.readAsStringSync();
      final j = jsonDecode(raw) as Map<String, dynamic>;
      final tmp = File('${dir.path}/m.json.tmp');
      tmp.writeAsStringSync(jsonEncode(j));
      expect(() => jsonDecode(tmp.readAsStringSync()), returnsNormally);
    } finally {
      dir.deleteSync(recursive: true);
    }
  });

  test('cleanup per unit after validation only; bundles stay independent', () {
    // Validated-only cleanup lives in the single-unit contract; the batch
    // re-verifies PBF/elements removal after each success (no combined PBFs).
    expect(_single, contains('cleanup local workspace (validated only)'));
    expect(_ps1, contains('Post-validation cleanup'));
    expect(_ps1, contains('-latest.osm.pbf'));
    expect(_ps1, contains('-elements.json'));
    expect(_ps1, contains('No combined PBFs'));
  });

  test('bbox authoritative: manifest else .poly, never manual/invented', () {
    expect(_ps1, contains('Resolve-Bbox'));
    expect(_ps1, contains(r'.poly'));
    expect(_ps1, contains('bboxSource'));
    expect(_ps1, contains('no invented bbox'));
    expect(_ps1, isNot(contains('Read-Host')));
  });

  test('staging-only guards; R2 --remote; Drive cold only', () {
    expect(_ps1, contains('staging-only'));
    // R2 --remote upload + staging bucket are executed in the single-unit
    // contract; the batch delegates per unit and never touches production.
    expect(_single, contains('--remote'));
    expect(_single, contains('vantera-bundles-staging'));
    expect(_ps1, contains('refusing production'));
    expect(_ps1, contains('SkipDriveArchive'));
  });

  test('batch summary prints required contract fields', () {
    for (final s in [
      'batch:',
      'selected (',
      'successful (',
      'failed (',
      'skipped (',
      'rows[',
      'api[',
      'r2/http/parser/odbl[',
      'elapsed:',
      'peak workspace usage:',
      'remaining queued:',
      'next queued slug:',
    ]) {
      expect(_ps1, contains(s));
    }
  });

  test('batch 1 of real manifest starts finland ends greece (read-only)', () {
    final raw = File('data/worldwide-coverage.json').readAsStringSync();
    final manifest = jsonDecode(raw) as Map<String, dynamic>;
    // Canonical Batch 1: 20 units starting at finland in manifest order,
    // pinned independent of completion state (completed units are skipped
    // on resume, so selectBatch alone can no longer show the original
    // batch once Batch 1 starts completing). Macro 0 leads with the four
    // pilots (faroe-islands..sweden), so Batch 1 is units 5..24.
    final macros =
        (manifest['macros'] as List)
            .map((m) => m as Map<String, dynamic>)
            .toList()
          ..sort((a, b) => (a['macro'] as int).compareTo(b['macro'] as int));
    final ordered = <String>[];
    for (final m in macros) {
      for (final u in (m['units'] as List)) {
        ordered.add((u as Map)['slug'] as String);
      }
    }
    expect(ordered.skip(4).take(20).toList(), [
      'finland',
      'denmark',
      'united-kingdom',
      'ireland-and-northern-ireland',
      'netherlands',
      'belgium',
      'luxembourg',
      'germany',
      'france',
      'switzerland',
      'austria',
      'monaco',
      'liechtenstein',
      'andorra',
      'guernsey-jersey',
      'isle-of-man',
      'italy',
      'spain',
      'portugal',
      'greece',
    ]);
    // Resume position: completed Batch-1 units are never reprocessed.
    // Completion is monotonic, so these absences never rot.
    final batch = selectBatch(manifest, 20);
    for (final s in ['finland', 'italy', 'spain']) {
      expect(batch, isNot(contains(s)));
    }
  });

  test('delegation: native stderr never a terminating error (Batch-1 fix)', () {
    // Batch 1 failed 15+ units at Step 5 with NativeCommandError although
    // every extractor had exited 0: `2>&1 | Tee-Object` under the
    // script-wide Stop preference promoted the extractor's stderr summary
    // to a terminating error before $LASTEXITCODE was read. The delegation
    // must scope Continue around the child call (restored in finally) and
    // take the verdict from the child exit code only.
    final i = _ps1.indexOf('@args 2>&1 | Tee-Object');
    expect(i, isNot(-1));
    final block = _ps1.substring(
      _ps1.lastIndexOf(r'$code = 0', i),
      _ps1.indexOf(r'$used = Disk-UsedGB', i),
    );
    expect(block, contains(r'$prevEAP = $ErrorActionPreference'));
    expect(block, contains(r'$ErrorActionPreference = "Continue"'));
    expect(block, contains(r'2>&1 | Tee-Object -FilePath $log'));
    expect(block, contains(r'$code = $LASTEXITCODE'));
    expect(block, contains(r'finally { $ErrorActionPreference = $prevEAP }'));
    // Stop must still be the script-wide default outside the delegation.
    expect(_ps1, contains(r'$ErrorActionPreference = "Stop"'));
  });
}
