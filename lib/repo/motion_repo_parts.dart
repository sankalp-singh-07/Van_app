part of 'motion_repo.dart';

/// Privacy wipe, split out of `motion_repo.dart` purely for size:
/// `tool/check_sizes.dart` caps a class at 150 lines.
///
/// A part, not a separate library: it reaches the repo's private database
/// handle, which must stay private to the repository.
extension MotionRepoMaintenance on MotionRepo {
  /// Forget everything. What the privacy switch calls, and what "delete my
  /// data" will call in P31 — the rows are worthless without each other, so
  /// this is a table drop rather than a redaction.
  Future<void> clear() => _db.delete(_db.dayContexts).go();
}
