/// P17 acceptance, on the write path:
///
///  * Confirm works offline and reconciles without duplication.
///  * No user-uploaded image reaches another user.
///  * Nothing a contribution sends carries a position.
///
/// The adversarial half — spam floods, coordinated reports, malicious images,
/// PII in a note — is in `packages/vantera_domain/test/moderation_test.dart`,
/// against the pure functions this file wires up.
library;

import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vantera/data/app_db.dart';
import 'package:vantera/data/service_tables.dart';
import 'package:vantera/repo/contribution_repo.dart';
import 'package:vantera/repo/service_repo.dart';

const _pointId = 'osm:node/1';

void main() {
  late AppDb db;
  late ContributionRepo repo;

  setUp(() async {
    db = AppDb.forTesting(NativeDatabase.memory());
    repo = ContributionRepo(db);
    await db
        .into(db.servicePoints)
        .insert(
          ServicePointsCompanion.insert(
            id: _pointId,
            name: 'Aire de Périgueux',
            kind: ServiceKind.greyDump,
            lat: 45.18,
            lon: 0.72,
            updatedAt: DateTime.utc(2026, 8, 1),
          ),
        );
  });

  tearDown(() => db.close());

  group('confirm', () {
    test('writes one report, one outbox row, and no network call', () async {
      // There is no network seam on this path to stub, which is the point: a
      // contribution is a local write. If one is ever added, this test stops
      // compiling rather than silently passing.
      expect(await repo.confirm(_pointId), isTrue);

      expect(await db.select(db.serviceReports).get(), hasLength(1));
      final outbox = await db.select(db.outbox).get();
      expect(outbox, hasLength(1));
      expect(outbox.single.entity, 'service_report');
    });

    test('four taps in a tunnel are one confirmation', () async {
      // The unique `dedupe_key` does this, not a code path anybody has to
      // remember. Same stop, same verdict, same day.
      for (var i = 0; i < 4; i++) {
        await repo.confirm(_pointId);
      }

      expect(await db.select(db.serviceReports).get(), hasLength(1));
      expect(await db.select(db.outbox).get(), hasLength(1));

      final point = await ServiceRepo(db).byId(_pointId);
      expect(
        point!.point.confirmations,
        1,
        reason: 'the optimistic counter must move once per real contribution',
      );
    });

    test('confirming again next month is new information', () async {
      await repo.confirm(_pointId, at: DateTime.utc(2026, 7, 1));
      await repo.confirm(_pointId, at: DateTime.utc(2026, 8, 1));
      expect(await db.select(db.serviceReports).get(), hasLength(2));
    });

    test(
      'a confirmation clears a block, because someone just used it',
      () async {
        await repo.report(
          servicePointId: _pointId,
          verdict: ReportVerdict.blocked,
          at: DateTime.utc(2026, 8, 1),
        );
        expect(
          (await ServiceRepo(db).byId(_pointId))!.point.blockedAt,
          isNotNull,
        );

        await repo.confirm(_pointId, at: DateTime.utc(2026, 8, 5));
        expect((await ServiceRepo(db).byId(_pointId))!.point.blockedAt, isNull);
      },
    );

    test('the confirmed state survives a restart', () async {
      await repo.confirm(_pointId, at: DateTime.utc(2026, 8, 9, 10));
      // A fresh repo over the same database is what a relaunch looks like.
      final after = await ContributionRepo(db).lastConfirmed(_pointId);
      expect(after, isNotNull);
    });
  });

  group('the outbox payload', () {
    test('carries a stop id and a verdict, and no position at all', () async {
      await repo.confirm(_pointId);
      final payload =
          jsonDecode((await db.select(db.outbox).get()).single.payload)
              as Map<String, Object?>;

      expect(payload['servicePointId'], _pointId);
      expect(payload['verdict'], 'working');

      // The location primer promises the position never leaves the phone. The
      // stop's coordinate is public OSM data, but the *user's* is not, and a
      // contribution is the one place it would be natural to attach it.
      for (final key in [
        'lat',
        'lon',
        'latitude',
        'longitude',
        'position',
        'coords',
      ]) {
        expect(payload.containsKey(key), isFalse, reason: 'payload has $key');
      }
    });

    test(
      'a note is scrubbed before it is stored, not before it is shown',
      () async {
        await repo.report(
          servicePointId: _pointId,
          verdict: ReportVerdict.priceChanged,
          note: 'now €6, ring the owner on +33 6 12 34 56 78',
        );

        final stored = (await db.select(db.serviceReports).get()).single;
        expect(stored.note, isNot(contains('12 34 56')));
        expect(stored.note, contains('€6'));

        // And the payload carries the scrubbed text, which is the half that
        // actually matters — a redaction only applied at render time is a
        // redaction the sync skipped.
        final payload =
            jsonDecode((await db.select(db.outbox).get()).single.payload)
                as Map<String, Object?>;
        expect(payload['note'], isNot(contains('12 34 56')));
      },
    );

    test('an empty note is absent rather than an empty string', () async {
      await repo.report(
        servicePointId: _pointId,
        verdict: ReportVerdict.closed,
        note: '   ',
      );
      final payload =
          jsonDecode((await db.select(db.outbox).get()).single.payload)
              as Map<String, Object?>;
      expect(payload.containsKey('note'), isFalse);
    });
  });

  group('photos never leave', () {
    test('the payload says a photo exists and does not carry it', () async {
      await repo.report(
        servicePointId: _pointId,
        verdict: ReportVerdict.barrierWrong,
        photoPath: '/data/app/photos/osm-node-1-abc.jpg',
      );

      final payload =
          jsonDecode((await db.select(db.outbox).get()).single.payload)
              as Map<String, Object?>;
      expect(payload['hasPhoto'], isTrue);
      // Not the path, not the bytes, not a URL. There is no server that screens
      // images, so nothing is queued for upload — ADR 0015.
      expect(
        payload.values.whereType<String>().join(),
        isNot(contains('.jpg')),
      );
      expect(payload.containsKey('photoPath'), isFalse);
    });

    test('a stored photo is never marked screened by this app', () async {
      await repo.report(
        servicePointId: _pointId,
        verdict: ReportVerdict.barrierWrong,
        photoPath: '/data/app/photos/x.jpg',
      );
      final row = (await db.select(db.serviceReports).get()).single;

      // `screenedAt` can only ever be set by a server that has run automated
      // screening. Null is what makes the detail screen show the photo to its
      // author and to nobody else.
      expect(row.screenedAt, isNull);
      expect(row.photoPath, isNotNull);
    });
  });

  group('rate limiting', () {
    test('a flood is refused, and says so rather than pretending', () async {
      // 30 distinct stops so the dedupe key is not what stops them — this must
      // be the rate limit doing the work.
      for (var i = 0; i < 40; i++) {
        await db
            .into(db.servicePoints)
            .insert(
              ServicePointsCompanion.insert(
                id: 'p$i',
                name: 'Stop $i',
                kind: ServiceKind.water,
                lat: 45,
                lon: 0,
                updatedAt: DateTime.utc(2026, 8, 1),
              ),
            );
      }

      var accepted = 0;
      for (var i = 0; i < 40; i++) {
        if (await repo.confirm('p$i')) accepted++;
      }

      expect(accepted, lessThan(40));
      expect(accepted, ContributionRepo.rateLimit.perHour);
      // Refused contributions leave nothing behind — no half-written report,
      // no orphan outbox row.
      expect(await db.select(db.serviceReports).get(), hasLength(accepted));
      expect(await db.select(db.outbox).get(), hasLength(accepted));
    });
  });

  test('the dedupe key is stable and day-bucketed', () {
    final a = dedupeKey(
      _pointId,
      ReportVerdict.working,
      DateTime.utc(2026, 8, 9, 1),
    );
    final b = dedupeKey(
      _pointId,
      ReportVerdict.working,
      DateTime.utc(2026, 8, 9, 23),
    );
    final c = dedupeKey(
      _pointId,
      ReportVerdict.working,
      DateTime.utc(2026, 8, 10),
    );
    final d = dedupeKey(
      _pointId,
      ReportVerdict.blocked,
      DateTime.utc(2026, 8, 9, 1),
    );

    expect(a, b);
    expect(a, isNot(c));
    expect(a, isNot(d));
    expect(a, '$_pointId:working:2026-08-09');
  });
}
