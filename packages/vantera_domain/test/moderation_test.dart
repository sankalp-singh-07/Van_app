/// P17's adversarial suite. Every test here is an attack, not a feature.
///
/// The four the phase names — spam flood, coordinated false reports, malicious
/// image upload, PII in a note — plus the one that follows from them: a stop
/// whose contributors genuinely disagree must render as disagreement and not as
/// a confident wrong answer.
library;

import 'dart:typed_data';

import 'package:test/test.dart';
import 'package:vantera_domain/vantera_domain.dart';

final _now = DateTime.utc(2026, 8, 9, 12);

Vote _vote(
  String author,
  String verdict, {
  int daysAgo = 0,
  double weight = 1,
}) => Vote(
  authorId: author,
  verdict: verdict,
  at: _now.subtract(Duration(days: daysAgo)),
  weight: weight,
);

void main() {
  group('consensus', () {
    test('nobody has said anything', () {
      final c = resolveReports(const [], now: _now);
      expect(c.verdict, isNull);
      expect(c.voters, 0);
      expect(c.disagreement, isFalse);
    });

    test('agreement is not disagreement', () {
      final c = resolveReports([
        _vote('a', 'working'),
        _vote('b', 'working', daysAgo: 2),
        _vote('c', 'working', daysAgo: 5),
      ], now: _now);

      expect(c.verdict, 'working');
      expect(c.disagreement, isFalse);
      expect(c.voters, 3);
      expect(c.share, closeTo(1, 1e-9));
    });

    test('one enthusiast tapping Confirm six times is one van', () {
      final c = resolveReports([
        for (var i = 0; i < 6; i++) _vote('a', 'working', daysAgo: i),
      ], now: _now);
      expect(c.voters, 1);
    });

    test('a genuine split is reported as a split, not resolved silently', () {
      final c = resolveReports([
        _vote('a', 'working'),
        _vote('b', 'working'),
        _vote('c', 'blocked'),
        _vote('d', 'blocked'),
        _vote('e', 'closed'),
      ], now: _now);

      expect(c.disagreement, isTrue);
      expect(c.share, lessThan(kConsensusThreshold));
    });

    test('old votes weigh less than new ones', () {
      // Two people standing there today against three from six months ago.
      //
      // Two, not one: no single author can carry a verdict on their own — see
      // the per-author cap below — so a one-against-three fixture would be
      // testing the cap and reporting it as a decay failure.
      final c = resolveReports([
        _vote('a', 'blocked'),
        _vote('b', 'blocked'),
        _vote('c', 'working', daysAgo: 180),
        _vote('d', 'working', daysAgo: 190),
        _vote('e', 'working', daysAgo: 200),
      ], now: _now);

      expect(c.verdict, 'blocked');
    });

    test('a lone fresh voice cannot outvote a stale crowd, and says so', () {
      final c = resolveReports([
        _vote('a', 'blocked'),
        _vote('b', 'working', daysAgo: 180),
        _vote('c', 'working', daysAgo: 200),
      ], now: _now);

      // One person is never a majority here. The status holds, and the UI is
      // told there is a dissenting voice worth showing.
      expect(c.verdict, 'working');
      expect(c.disagreement, isTrue);
    });

    test('asOf is the most recent statement, whatever it said', () {
      final c = resolveReports([
        _vote('a', 'working', daysAgo: 30),
        _vote('b', 'blocked', daysAgo: 1),
      ], now: _now);
      expect(c.asOf, _now.subtract(const Duration(days: 1)));
    });
  });

  group('a single bad actor cannot flip a stop', () {
    test('not by volume', () {
      // Two honest confirmations, against two hundred reports from one account.
      final votes = [
        _vote('honest-1', 'working'),
        _vote('honest-2', 'working'),
        for (var i = 0; i < 200; i++) _vote('attacker', 'closed', daysAgo: 0),
      ];
      final c = resolveReports(votes, now: _now);

      expect(c.verdict, 'working');
      // Two hundred reports buy exactly the cap and not one gram more. The
      // attacker's whole campaign is worth less than the two people who
      // actually stood there.
      expect(c.share, closeTo(2 / 3, 1e-9));
    });

    test('not by reputation', () {
      // A maximally-trusted account against three ordinary ones.
      final trusted = reputationWeight(accepted: 500, rejected: 0);
      final votes = [
        _vote('attacker', 'closed', weight: trusted),
        _vote('honest-1', 'working'),
        _vote('honest-2', 'working'),
        _vote('honest-3', 'working'),
      ];
      final c = resolveReports(votes, now: _now);

      expect(c.verdict, 'working');
    });

    test('the cap is on the aggregate, so sock puppets still need puppets', () {
      // The same attacker under three names does flip it — which is exactly
      // why identity and rate limiting are server-side problems and this
      // function does not pretend to solve them. Asserted so the limit is
      // written down rather than assumed.
      final votes = [
        _vote('sock-1', 'closed'),
        _vote('sock-2', 'closed'),
        _vote('sock-3', 'closed'),
        _vote('honest-1', 'working'),
      ];
      expect(resolveReports(votes, now: _now).verdict, 'closed');
    });
  });

  group('reputation', () {
    test('a new contributor counts for exactly one', () {
      expect(reputationWeight(accepted: 0, rejected: 0), 1);
    });

    test('is bounded at both ends', () {
      expect(
        reputationWeight(accepted: 10000, rejected: 0),
        lessThanOrEqualTo(1.75),
      );
      expect(
        reputationWeight(accepted: 0, rejected: 10000),
        greaterThanOrEqualTo(0.25),
      );
    });

    test('one bad call does not read as always wrong', () {
      expect(reputationWeight(accepted: 0, rejected: 1), greaterThan(0.5));
    });
  });

  group('spam flood', () {
    const limit = RateLimit(perHour: 30, perDay: 120);

    test('an afternoon of honest confirming is allowed', () {
      final recent = [
        for (var i = 0; i < 12; i++) _now.subtract(Duration(minutes: i * 4)),
      ];
      expect(limit.allows(recent, now: _now), isTrue);
    });

    test('a flood is not', () {
      final recent = [
        for (var i = 0; i < 30; i++) _now.subtract(Duration(seconds: i)),
      ];
      expect(limit.allows(recent, now: _now), isFalse);
    });

    test('a slow flood spread over a day is not either', () {
      final recent = [
        for (var i = 0; i < 120; i++) _now.subtract(Duration(minutes: i * 11)),
      ];
      expect(limit.allows(recent, now: _now), isFalse);
    });

    test('yesterday does not count against today', () {
      final recent = [
        for (var i = 0; i < 200; i++)
          _now.subtract(Duration(days: 2, minutes: i)),
      ];
      expect(limit.allows(recent, now: _now), isTrue);
    });
  });

  group('PII in a note', () {
    test('an email goes', () {
      expect(scrubNote('ask sam@example.com'), 'ask [removed]');
    });

    test('a phone number goes', () {
      expect(scrubNote('call +33 6 12 34 56 78'), 'call [removed]');
      expect(scrubNote('07700 900123 for the code'), '[removed] for the code');
    });

    test('a coordinate goes — this one is the location promise', () {
      expect(scrubNote('really at 44.85123, -0.57733'), 'really at [removed]');
    });

    test('the things a useful note is actually made of survive', () {
      const note =
          'Gardena fitting, €4 for 100L, 2.1 m barrier, '
          'closed until 2026-09-01, open 08:00-20:00';
      expect(scrubNote(note), note);
    });

    test('a date with a time survives — ten digits, but not a phone', () {
      const note = 'arrived 2026-08-09 12:30, tap on until 2026-08-10T07:00:00';
      expect(scrubNote(note), note);
    });
  });

  group('malicious image upload', () {
    test('a clean JPEG survives a round trip byte for byte', () {
      final clean = minimalJpeg();
      expect(hasMetadata(clean), isFalse);
      expect(stripJpegMetadata(clean), clean);
    });

    test('EXIF is detected and removed', () {
      final dirty = _withSegment(0xE1, [
        // "Exif\0\0" plus a plausible GPS IFD's worth of bytes.
        0x45, 0x78, 0x69, 0x66, 0x00, 0x00, 0x2A, 0x2A, 0x2A,
      ]);
      expect(hasMetadata(dirty), isTrue);

      final stripped = stripJpegMetadata(dirty);
      expect(hasMetadata(stripped), isFalse);
      expect(stripped, minimalJpeg());
    });

    test(
      'XMP and IPTC go too — stripping only EXIF is the classic half-fix',
      () {
        for (final marker in [0xE1, 0xE2, 0xED, 0xEE, 0xEF, 0xFE]) {
          final dirty = _withSegment(marker, [1, 2, 3, 4]);
          expect(hasMetadata(dirty), isTrue, reason: 'marker $marker');
          expect(
            hasMetadata(stripJpegMetadata(dirty)),
            isFalse,
            reason: 'marker $marker',
          );
        }
      },
    );

    test('a JFIF header is kept — it is the picture, not about it', () {
      final withJfif = _withSegment(0xE0, [0x4A, 0x46, 0x49, 0x46, 0x00]);
      expect(hasMetadata(withJfif), isFalse);
      expect(stripJpegMetadata(withJfif), withJfif);
    });

    test('a file that is not a JPEG is refused, not passed through', () {
      final png = Uint8List.fromList([0x89, 0x50, 0x4E, 0x47, 0, 0, 0, 0]);
      expect(() => stripJpegMetadata(png), throwsA(isA<NotAStrippableJpeg>()));
      // And it reads as dirty, so a caller that only checks `hasMetadata`
      // before queueing still refuses it.
      expect(hasMetadata(png), isTrue);
    });

    test('a truncated or lying segment length is refused, not walked off', () {
      // Length field claims a segment far longer than the file.
      final lying = Uint8List.fromList([
        0xFF,
        0xD8,
        0xFF,
        0xE1,
        0xFF,
        0xFF,
        0x00,
      ]);
      expect(
        () => stripJpegMetadata(lying),
        throwsA(isA<NotAStrippableJpeg>()),
      );

      // Length field of zero would make the walker run backwards forever.
      final zero = Uint8List.fromList([
        0xFF,
        0xD8,
        0xFF,
        0xE1,
        0x00,
        0x00,
        0x00,
      ]);
      expect(() => stripJpegMetadata(zero), throwsA(isA<NotAStrippableJpeg>()));

      // No start-of-scan at all: nothing here is an image.
      final headless = Uint8List.fromList([
        0xFF,
        0xD8,
        0xFF,
        0xDB,
        0x00,
        0x03,
        0x00,
      ]);
      expect(
        () => stripJpegMetadata(headless),
        throwsA(isA<NotAStrippableJpeg>()),
      );
    });

    test('image data after the scan header is never touched', () {
      final scan = [for (var i = 0; i < 64; i++) i];
      final dirty = _withSegment(0xE1, [9, 9, 9], scan: scan);
      final stripped = stripJpegMetadata(dirty);
      expect(stripped, minimalJpeg(scan: scan));
    });
  });
}

/// [minimalJpeg] with one extra segment spliced in before the scan.
Uint8List _withSegment(
  int marker,
  List<int> payload, {
  List<int> scan = const [0x00, 0x01],
}) {
  final base = minimalJpeg(scan: scan);
  final length = payload.length + 2;
  return Uint8List.fromList([
    ...base.sublist(0, 2), // SOI
    0xFF, marker, length >> 8, length & 0xFF, ...payload,
    ...base.sublist(2),
  ]);
}
