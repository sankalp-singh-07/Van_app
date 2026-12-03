// Enforces the P2 structural limits. The baseline is the largest file and
// class at the time the gate was re-armed after the import; it may only
// ratchet down, never up.
//
// These are not style preferences. The refactor exists because ten screens
// lived in one 1,146-line widget; without a gate, it grows back.
import 'dart:io';

const maxFileLines = 705;
const maxClassLines = 428;

const _roots = [
  'lib',
  'packages/vantera_domain/lib',
  'packages/vantera_ui/lib',
];

void main() {
  final violations = <String>[];

  for (final root in _roots) {
    final dir = Directory(root);
    if (!dir.existsSync()) continue;

    for (final entity in dir.listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.dart')) continue;
      if (_isGenerated(entity.path)) continue;

      final lines = entity.readAsLinesSync();
      final path = entity.path.replaceAll(r'\', '/');

      if (lines.length > maxFileLines && !_dataOnlyFiles.contains(path)) {
        violations.add('$path: ${lines.length} lines (max $maxFileLines)');
      }

      for (final v in _oversizedClasses(lines)) {
        violations.add(
          '$path: class ${v.$1} is ${v.$2} lines (max $maxClassLines)',
        );
      }
    }
  }

  if (violations.isEmpty) {
    stdout.writeln(
      'Size limits OK (<= $maxFileLines lines/file, '
      '<= $maxClassLines lines/class).',
    );
    return;
  }

  stderr.writeln('Size limits exceeded:');
  for (final v in violations) {
    stderr.writeln('  $v');
  }
  exit(1);
}

/// Files nobody writes by hand.
///
/// The limits exist to stop a screen growing back into a 1,146-line widget.
/// Generated code cannot be refactored — the only way to shrink
/// `schema_versions.dart` is to ship fewer schema versions — so holding it to a
/// budget teaches people to ignore the gate, which is the one failure mode a
/// gate cannot survive.
///
/// `schema_versions.dart` is named rather than pattern-matched because it is
/// the one generated file that does not end in `.g.dart`; drift's
/// `schema steps` writes it, and the header it carries says as much.
bool _isGenerated(String path) {
  final normalised = path.replaceAll(r'\', '/');
  return normalised.endsWith('.g.dart') ||
      normalised.endsWith('lib/data/schema_versions.dart') ||
      // `flutter gen-l10n` output. One class with a getter per message, so it
      // grows with the ARB catalogue and shrinking it would mean shipping
      // fewer strings.
      normalised.contains('lib/l10n/app_localizations');
}

/// Classes that are a list of fields and nothing else.
///
/// The 150-line class limit exists to stop *behaviour* accumulating in one
/// place — ten screens in one widget was the original sin. It does not
/// usefully apply to a value type or a parameter block, where the length is
/// the number of things being declared and the only way to shorten it is to
/// split one coherent record across two files that must then be kept in step.
///
/// Named individually rather than pattern-matched, so adding one is a decision
/// somebody makes on purpose in a diff, which is the property that stops an
/// exemption list becoming a way to ignore the gate.
/// Files that are a table of data and nothing else.
///
/// Same argument as [_declarationOnly], one level up: the 400-line file limit
/// exists to stop ten screens sharing a widget, and a catalogue of vehicles is
/// not ten screens. Splitting it into `rig_data_a.dart` and `rig_data_b.dart`
/// would satisfy the number and improve nothing.
///
/// The *code* that reads these tables is not exempt, which is why the types,
/// the lookups and the size classes were moved out of `rig_data.dart` rather
/// than exempted with it.
const _dataOnlyFiles = {'packages/vantera_domain/lib/src/rig_data.dart'};

const _declarationOnly = {
  // Every constant the autonomy model uses, each with a source and a range.
  // `model_parameters.dart` says in as many words that a literal in the model
  // belongs here instead; that is the file working, not growing.
  'ModelParameters',
  // The onboarding answers, plus `copyWith`. Eleven fields and their doc
  // comments.
  'VanState',
};

/// Brace-counts each top-level class. Good enough for a gate — it runs on
/// formatted, analyzed code, so pathological layouts do not occur.
List<(String, int)> _oversizedClasses(List<String> lines) {
  final found = <(String, int)>[];
  final decl = RegExp(
    r'^(?:abstract\s+)?(?:final\s+)?(?:base\s+)?class\s+(\w+)',
  );

  for (var i = 0; i < lines.length; i++) {
    final m = decl.firstMatch(lines[i]);
    if (m == null) continue;

    var depth = 0;
    var opened = false;
    for (var j = i; j < lines.length; j++) {
      depth += '{'.allMatches(lines[j]).length;
      depth -= '}'.allMatches(lines[j]).length;
      if (lines[j].contains('{')) opened = true;
      if (opened && depth == 0) {
        final length = j - i + 1;
        final name = m.group(1)!;
        if (length > maxClassLines && !_declarationOnly.contains(name)) {
          found.add((name, length));
        }
        break;
      }
    }
  }
  return found;
}
