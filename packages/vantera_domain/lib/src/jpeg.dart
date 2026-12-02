/// Take everything out of a JPEG that is not the picture.
///
/// A photo of a water tap carries, by default, the GPS coordinate it was taken
/// at, the device that took it, and often the owner's name. The app promises
/// that a position never leaves the phone. Uploading a photo without stripping
/// it would break that promise in the most complete way available — with
/// metres of precision, a timestamp, and a serial number.
///
/// This does not re-encode. It walks the segment list, keeps the ones that are
/// the image, and drops the ones that are about the image. That means it cannot
/// corrupt pixel data (it never touches it), it is fast enough to run on the
/// UI isolate for a downscaled photo, and — the reason it exists rather than a
/// dependency — it is thirty lines that a test can prove exhaustively.
///
/// The caller downscales first. `image_picker`'s `maxWidth`/`imageQuality`
/// re-encode on the platform side and are *documented* to lose EXIF, but
/// "documented to" is not a guarantee this app is willing to rest a privacy
/// promise on, and the two platforms have disagreed about it before. This runs
/// afterwards, unconditionally, and [hasMetadata] is what the test asserts.
library;

import 'dart:typed_data';

/// Not a JPEG, or a JPEG this cannot parse. Thrown rather than returning the
/// input untouched: passing bytes through that we failed to understand is
/// precisely the failure mode this file exists to prevent.
class NotAStrippableJpeg implements Exception {
  const NotAStrippableJpeg(this.reason);
  final String reason;
  @override
  String toString() => 'NotAStrippableJpeg: $reason';
}

const _marker = 0xFF;
const _soi = 0xD8; // start of image
const _sos = 0xDA; // start of scan — after this it is entropy-coded data
const _eoi = 0xD9;
const _app0 = 0xE0; // JFIF; the only APP segment worth keeping
const _app15 = 0xEF;
const _comment = 0xFE;

/// Segments that carry information about the photo rather than the photo.
///
/// Everything above APP0 goes, which is APP1 (EXIF *and* XMP — same GPS, two
/// syntaxes), APP2 (ICC, harmless but not the picture), APP13 (IPTC, where
/// copyright and creator names live) and the rest.
bool _isMetadata(int m) =>
    (m > _app0 && m <= _app15) || m == _comment || m == 0xEE; // 0xEE = Adobe

/// Whether [bytes] still carries any metadata segment. What the tests assert,
/// and what the upload path asserts before it queues anything.
bool hasMetadata(Uint8List bytes) {
  try {
    for (final s in _segments(bytes)) {
      if (_isMetadata(s.marker)) return true;
    }
  } on NotAStrippableJpeg {
    // Unparseable is not "clean". Treat it as dirty and let the caller refuse.
    return true;
  }
  return false;
}

/// [bytes] with every metadata segment removed.
///
/// Throws [NotAStrippableJpeg] if the input is not a JPEG this understands. The
/// APP1 segment is where EXIF *and* XMP live, and both go — XMP carries the
/// same GPS fields in a different syntax, and stripping only EXIF is the
/// classic half-fix.
Uint8List stripJpegMetadata(Uint8List bytes) {
  final out = BytesBuilder(copy: false)..add([_marker, _soi]);

  for (final s in _segments(bytes)) {
    if (_isMetadata(s.marker)) continue;
    out.add(Uint8List.sublistView(bytes, s.start, s.end));
    // Everything after the scan header is compressed image data, up to and
    // including EOI. It is copied verbatim; nothing in it is metadata, and
    // parsing it would mean decoding the image.
    if (s.marker == _sos) {
      out.add(Uint8List.sublistView(bytes, s.end));
      break;
    }
  }
  return out.toBytes();
}

typedef _Segment = ({int marker, int start, int end});

/// Walks the JPEG's segment list. `start`..`end` spans the two marker bytes
/// and the payload, so a segment can be copied out whole.
Iterable<_Segment> _segments(Uint8List b) sync* {
  if (b.length < 4 || b[0] != _marker || b[1] != _soi) {
    throw const NotAStrippableJpeg('missing SOI — not a JPEG');
  }

  var i = 2;
  while (i + 1 < b.length) {
    // Fill bytes: a run of 0xFF before a marker is legal padding.
    if (b[i] != _marker) throw NotAStrippableJpeg('expected a marker at $i');
    var j = i;
    while (j < b.length && b[j] == _marker) {
      j++;
    }
    if (j >= b.length) throw const NotAStrippableJpeg('truncated at a marker');

    final marker = b[j];
    if (marker == _eoi) return;

    // Standalone markers (RSTn, SOI, TEM) have no length field. None of them
    // are metadata, and none appear before SOS in a file this app produced.
    if ((marker >= 0xD0 && marker <= 0xD7) ||
        marker == _soi ||
        marker == 0x01) {
      i = j + 1;
      continue;
    }

    if (j + 3 >= b.length) throw const NotAStrippableJpeg('truncated length');
    final length = (b[j + 1] << 8) | b[j + 2];
    // The length includes its own two bytes, so anything under two is a lie
    // and would make this loop run backwards.
    if (length < 2) throw NotAStrippableJpeg('bad segment length at $j');

    final end = j + 1 + length;
    if (end > b.length) throw const NotAStrippableJpeg('segment runs past EOF');

    yield (marker: marker, start: j - 1, end: end);

    // Everything past the scan header is entropy-coded image data. It contains
    // 0xFF bytes that are not markers, so walking into it would either throw or
    // — far worse — find a byte pair that looks like a metadata segment and
    // "strip" it out of the middle of the picture.
    if (marker == _sos) return;
    i = end;
  }
  throw const NotAStrippableJpeg('no start-of-scan');
}

/// A minimal, valid, metadata-free JPEG. Not a placeholder image — it is the
/// fixture the strip tests build on, kept next to the parser it exercises so
/// the two cannot drift apart.
Uint8List minimalJpeg({List<int> scan = const [0x00, 0x01]}) =>
    Uint8List.fromList([
      _marker, _soi,
      // A one-byte quantisation table: enough structure for the walker to have
      // something to keep.
      _marker, 0xDB, 0x00, 0x03, 0x00,
      _marker, _sos, 0x00, 0x03, 0x00,
      ...scan,
      _marker, _eoi,
    ]);
