import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/data_providers.dart';
import '../../../app/failure.dart';

/// How far the newest row in the database is dated into the future, or null
/// when the clock is sane.
///
/// A `FutureProvider` read once per screen rather than a stream: the answer
/// only changes when the OS clock changes, and watching for that would mean
/// polling. See `detectClockSkew` for why only the backwards direction is
/// detectable.
final clockSkewProvider = Provider<Duration?>((ref) {
  final async = ref.watch(_newestWriteProvider);
  return detectClockSkew(now: DateTime.now(), newestWrite: async.asData?.value);
});

final _newestWriteProvider = FutureProvider<DateTime?>((ref) async {
  final db = ref.watch(maybeAppDbProvider);
  if (db == null) return null;

  final row = await db
      .customSelect('SELECT max(created_at) AS newest FROM log_entries')
      .getSingleOrNull();
  // drift stores a DateTime column as unix *seconds* unless told otherwise,
  // and this database does not tell it otherwise.
  final seconds = row?.data['newest'] as int?;
  return seconds == null
      ? null
      : DateTime.fromMillisecondsSinceEpoch(seconds * 1000, isUtc: true);
});
// x
