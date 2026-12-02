/// Attaching a photo to a report, safely.
///
/// Four things happen to a photo between the camera and the disk, and none of
/// them is optional:
///
///  1. **Downscale**, on device, before anything else touches it. A 12 MP photo
///     of a tap is 4 MB of nothing anyone needs.
///  2. **Strip metadata**, unconditionally. The GPS coordinate baked into a
///     photo is the most complete possible breach of "your position never
///     leaves the phone" — metres of precision, a timestamp and a device serial
///     — and it is on by default on every phone.
///  3. **Verify** the strip worked. Not trust it: [assertClean] re-reads the
///     bytes and refuses anything still carrying a metadata segment.
///  4. **Queue**, locally. Nothing is uploaded. There is no server to screen
///     images, and until there is, no photo any user takes is shown to any
///     other user — see ADR 0015.
///
/// The consent copy — the `photoConsent` string in `app_en.arb` — is shown
/// *before* the picker opens, not after, because consent after the fact is not
/// consent. It must stay in sync with the usage descriptions in
/// `ios/Runner/Info.plist`: a system dialog that contradicts the primer is
/// what makes people tap Don't Allow.
library;

import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:vantera_domain/vantera_domain.dart';

import '../../data/app_db.dart';

/// The longest edge a stored photo may have.
///
/// 1600 px reads a sign, shows a fitting and identifies a barrier, which is
/// every job a photo has here. It also re-encodes on the platform side, which
/// is a second, independent reason the EXIF is gone by the time step 2 runs.
const kMaxPhotoEdge = 1600.0;

/// JPEG quality after downscaling.
const kPhotoQuality = 82;

/// A photo that cannot be made safe. Refused rather than stored — an image we
/// failed to parse is an image we cannot promise anything about.
class PhotoRejected implements Exception {
  const PhotoRejected(this.reason);
  final String reason;
  @override
  String toString() => 'PhotoRejected: $reason';
}

/// Pick, downscale, strip and store a photo. Returns its local path.
///
/// Returns null if the user backed out of the picker, which is not an error and
/// must not be reported as one.
Future<String?> attachPhoto({
  required String servicePointId,
  ImagePicker? picker,
  ImageSource source = ImageSource.camera,
  Future<Directory> Function()? directory,
}) async {
  final file = await (picker ?? ImagePicker()).pickImage(
    source: source,
    maxWidth: kMaxPhotoEdge,
    maxHeight: kMaxPhotoEdge,
    imageQuality: kPhotoQuality,
  );
  if (file == null) return null;

  final cleaned = sanitisePhoto(await file.readAsBytes());

  final dir = await photoDirectory(directory);
  final out = File(
    '${dir.path}${Platform.pathSeparator}$servicePointId-${newPhotoId()}.jpg',
  );
  await out.parent.create(recursive: true);
  await out.writeAsBytes(cleaned, flush: true);
  return out.path;
}

/// Strip and verify. The whole safety property, in one testable function.
///
/// Throws [PhotoRejected] rather than returning the input when it cannot
/// guarantee the result — passing through bytes we failed to understand is
/// precisely the failure this exists to prevent.
Uint8List sanitisePhoto(Uint8List bytes) {
  final Uint8List stripped;
  try {
    stripped = stripJpegMetadata(bytes);
  } on NotAStrippableJpeg catch (e) {
    throw PhotoRejected(e.reason);
  }
  assertClean(stripped);
  return stripped;
}

/// Re-read the bytes and refuse anything still carrying metadata.
///
/// Belt and braces on purpose. `image_picker`'s resize is *documented* to lose
/// EXIF and `stripJpegMetadata` removes what is left, so this should never
/// fire — which is exactly why it is here. A privacy guarantee that is only
/// ever asserted by two things that "should" work is a guarantee nobody is
/// checking.
void assertClean(Uint8List bytes) {
  if (hasMetadata(bytes)) {
    throw const PhotoRejected('metadata survived stripping');
  }
}

/// Photo file ids. Not the report id — a report can outlive the photo it was
/// filed with, and the reverse.
///
/// Random rather than a microsecond timestamp. A timestamp collides if the
/// clock steps backwards (which this app already detects and expects), and it
/// writes the capture time into a filename that ends up in a directory listing
/// — a small leak of exactly the kind of metadata the rest of this file exists
/// to strip.
String newPhotoId() {
  const alphabet = 'abcdefghijklmnopqrstuvwxyz0123456789';
  final rng = Random.secure();
  return List.generate(
    12,
    (_) => alphabet[rng.nextInt(alphabet.length)],
  ).join();
}

// ponytail: memoize exists() futures per path, evicted on discard
final photoExistsCache = <String, Future<bool>>{};

/// Forget a cached existence probe. Called by [discardPhoto]; a stale `true`
/// would otherwise resurrect a removed photo until restart.
void evictPhotoExists(String? path) => photoExistsCache.remove(path);

/// Delete a queued photo. Called when a report is discarded, and when the user
/// removes an attachment before filing.
Future<void> discardPhoto(String? path) async {
  evictPhotoExists(path);
  if (path == null) return;
  try {
    final file = File(path);
    if (file.existsSync()) await file.delete();
  } on FileSystemException {
    // Swallowed: a failed delete here just leaves an orphan, and orphans are
    // exactly what [sweepOrphanedPhotos] reclaims on the next launch (it is
    // called unawaited from `bootstrap`, and deletes any file in the photo
    // directory no surviving report references). Surfacing the failure would
    // block "remove attachment" over housekeeping the app already does.
  }
}

/// Reclaim photo files no surviving report points at.
///
/// Called unawaited from `bootstrap`, alongside the forecast sweep and for the
/// same reason: housekeeping, not correctness, and not worth a frame.
Future<int> sweepOrphanedPhotos(
  AppDb db, {
  Future<Directory> Function()? directory,
}) async {
  try {
    final rows = await db
        .customSelect(
          'SELECT photo_path FROM service_reports WHERE photo_path IS NOT NULL',
        )
        .get();
    return await sweepOrphanedPhotoFiles({
      for (final r in rows) r.read<String>('photo_path'),
    }, directory: directory);
  } on Object {
    // Reclaiming disk is never worth failing a launch over.
    return 0;
  }
}

/// Where attached photos live. One definition, because three things now have
/// to agree about it: the writer, the orphan sweep and the deletion path.
Future<Directory> photoDirectory([
  Future<Directory> Function()? directory,
]) async {
  final dir = await (directory ?? getApplicationDocumentsDirectory)();
  return Directory('${dir.path}${Platform.pathSeparator}photos');
}

/// Every attached photo, gone.
///
/// Part of "delete everything" — see `IdentityLifecycle.wipeLocal`. Photos are
/// files, not rows, so a wipe that only cleared tables left a user's images on
/// disk after an Art. 17 request said they would not be. They are also the most
/// identifying thing the app holds: an image of a place, taken by a person, at
/// a time.
/// Returns false when the directory could not be reached at all — the caller
/// carries on regardless, because a wipe that aborts half-way is worse than a
/// wipe that leaves files behind and says so.
Future<bool> deleteAllPhotos([Future<Directory> Function()? directory]) async {
  try {
    final dir = await photoDirectory(directory);
    if (dir.existsSync()) await dir.delete(recursive: true);
    return true;
  } on Object {
    return false;
  }
}

/// Delete photo files no surviving report points at.
///
/// A report can be discarded after its photo has been written, and a pull from
/// another device can replace the row that referenced one. Neither path deletes
/// the file, so without a sweep the directory only ever grows — with images the
/// user believes they removed.
///
/// [referenced] is every path still in use. Anything else in the directory is
/// an orphan by definition: the filenames are minted here and referenced
/// nowhere else.
Future<int> sweepOrphanedPhotoFiles(
  Set<String> referenced, {
  Future<Directory> Function()? directory,
}) async {
  final dir = await photoDirectory(directory);
  if (!dir.existsSync()) return 0;

  var removed = 0;
  await for (final entity in dir.list()) {
    if (entity is! File) continue;
    if (referenced.contains(entity.path)) continue;
    try {
      await entity.delete();
      removed++;
    } on FileSystemException {
      // A file we cannot delete is a file we try again next launch.
    }
  }
  return removed;
}
