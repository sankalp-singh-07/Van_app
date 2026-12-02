/// The service finder's storage (P15–P17).
///
/// Two rules shape every column here, and both are load-bearing:
///
///  * **A column exists when SQL touches it.** Filters, sorts and freshness
///    badges get real columns; everything the detail screen merely *prints* —
///    cost, opening hours, hose fitting, water pressure — stays in
///    [ServicePoints.attributes]. Ten thousand rows in a downloaded region have
///    to be filtered in under 100 ms, and none of them have to be printed.
///  * **Unknown is not the same as absent.** A null [ServicePoints.heightBarrierCm]
///    means nobody has measured it, not "no barrier". Conflating the two is how
///    a 3.1 m gantry becomes a wasted forty-minute detour.
library;

import 'package:drift/drift.dart';

import 'tables.dart' show newId;

/// What a stop can do for you. A point usually offers several — see
/// [ServicePoints.services].
enum ServiceKind { water, greyDump, blackDump, propane, electric }

/// What a contribution says.
///
/// [working] is the one-tap Confirm — the highest-value, lowest-friction
/// contribution there is, and the reason it shares an enum with the negative
/// verdicts is that they are the same act: a statement about this stop, right
/// now, from someone standing at it.
enum ReportVerdict {
  working,
  blocked,
  closed,
  priceChanged,
  barrierWrong,
  moved,
  broken,
}

/// A stop that can relieve one of the four resources.
///
/// Rows come from two places and say which in [source]: the ETL bundle built by
/// `tool/ingest_services.dart` from OpenStreetMap, and — later, once there is a
/// server to moderate them — community submissions. [licence] rides on the row
/// rather than on the bundle because attribution has to survive a row being
/// shown on its own, three weeks after the bundle it came in is gone.
@DataClassName('ServicePointRow')
@TableIndex(name: 'service_point_bbox', columns: {#lat, #lon})
class ServicePoints extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();

  /// The dominant service, used for the marker colour and the legacy ranking
  /// path. [services] is the truth about what the stop offers.
  TextColumn get kind => textEnum<ServiceKind>()();

  RealColumn get lat => real()();
  RealColumn get lon => real()();

  /// Every service offered, as `,water,greyDump,` — comma-*delimited on both
  /// ends* so `LIKE '%,water,%'` cannot match `waterPoint` or a substring of a
  /// neighbouring name. Not a join table: the set has five members, never
  /// changes shape, and a join would turn the bbox query into a group-by.
  TextColumn get services => text().withDefault(const Constant(''))();

  /// Free at the point of use. A filter, so a column; the actual price is a
  /// string in [attributes] because "€4, €2 with ACSI card" is not a number.
  BoolColumn get isFree => boolean().withDefault(const Constant(false))();

  /// Height limit in centimetres, or null for *unknown*. See the file header.
  IntColumn get heightBarrierCm => integer().nullable()();

  /// When someone last stood here and said it worked, and how many said so in
  /// the trailing week. The pair is what renders "last confirmed: 3 vans this
  /// week"; the count is maintained by whoever owns the truth (the server, once
  /// it exists) and incremented optimistically by a local Confirm.
  DateTimeColumn get lastConfirmedAt => dateTime().nullable()();
  IntColumn get confirmations => integer().withDefault(const Constant(0))();

  /// Set when reports agree this stop is unusable — "reported blocked 3 days
  /// ago". Not a delete: a blocked stop is still worth showing, greyed, because
  /// the alternative is the user driving to it again next month.
  DateTimeColumn get blockedAt => dateTime().nullable()();

  /// 'osm' | 'community'. Drives what the attribution line says.
  TextColumn get source => text().withDefault(const Constant('osm'))();

  /// SPDX-ish licence id for [source]'s data, e.g. 'ODbL-1.0'.
  TextColumn get licence => text().withDefault(const Constant('ODbL-1.0'))();

  /// Everything the detail screen prints and nothing queries: `cost`,
  /// `hours`, `fitting`, `pressure`, `phone`, `operator`.
  TextColumn get attributes => text().withDefault(const Constant('{}'))();

  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// One contribution about one stop.
///
/// **Photos are local until a server screens them.** [photoPath] points at a
/// file in the app's own directory, already downscaled and stripped of
/// metadata. [screenedAt] is null for every row this app writes and can only
/// ever be set by a server that has run the image through automated screening —
/// which is why the detail screen shows a photo to its own author and to
/// nobody else. See ADR 0015.
@DataClassName('ServiceReportRow')
@TableIndex(name: 'service_report_by_point', columns: {#servicePointId})
class ServiceReports extends Table {
  TextColumn get id => text().clientDefault(newId)();
  TextColumn get servicePointId => text().references(ServicePoints, #id)();
  TextColumn get verdict => textEnum<ReportVerdict>()();
  TextColumn get note => text().nullable()();

  /// `<pointId>:<verdict>:<yyyy-mm-dd>`, unique.
  ///
  /// This is what makes Confirm safe offline. Tapping it four times in a tunnel
  /// writes one row, and replaying an outbox that was never acknowledged writes
  /// none — the constraint does the dedupe, so no code path has to remember to.
  /// A day bucket rather than a lifetime one because confirming the same tap
  /// again next month is new information.
  TextColumn get dedupeKey => text().unique()();

  /// Local path to the attached photo, or null. Never a URL: nothing here has
  /// ever been uploaded.
  TextColumn get photoPath => text().nullable()();

  /// Set only by a server that has screened [photoPath]'s image. Always null
  /// locally.
  DateTimeColumn get screenedAt => dateTime().nullable()();

  DateTimeColumn get occurredAt => dateTime()();
  DateTimeColumn get syncedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// A region the user has downloaded for offline use.
///
/// The row is the *accounting*, not the data: tiles live in MapLibre's own
/// offline database, points live in [ServicePoints], forecast cells live in
/// `forecast_cache`. What this table exists for is to be able to answer "what
/// is on my phone and what is it costing me" without walking three stores, and
/// to give the eviction policy an [lastUsedAt] to sort on.
@DataClassName('MapRegionRow')
class MapRegions extends Table {
  TextColumn get id => text().clientDefault(newId)();

  /// What the user called it, or the place name we guessed.
  TextColumn get name => text()();

  RealColumn get minLat => real()();
  RealColumn get minLon => real()();
  RealColumn get maxLat => real()();
  RealColumn get maxLon => real()();

  IntColumn get minZoom => integer().withDefault(const Constant(5))();
  IntColumn get maxZoom => integer().withDefault(const Constant(14))();

  /// MapLibre's own id for the downloaded tile pack, or null if the tile half
  /// has not completed. The two halves are tracked separately on purpose: a
  /// region whose points arrived but whose tiles did not is still useful, and
  /// still has to be deletable.
  IntColumn get tileRegionId => integer().nullable()();

  /// What we told the user it would cost, and what it actually cost. Both, so
  /// the estimator can be checked against reality rather than trusted.
  IntColumn get estimatedBytes => integer()();
  IntColumn get actualBytes => integer().withDefault(const Constant(0))();

  IntColumn get pointCount => integer().withDefault(const Constant(0))();

  DateTimeColumn get downloadedAt => dateTime().nullable()();

  /// Last time the map was shown inside this region. The eviction sort key.
  DateTimeColumn get lastUsedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}
// x
