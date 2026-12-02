import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vantera_domain/vantera_domain.dart';

import '../auth/http_auth_api.dart';
import '../data/app_db.dart';
import '../data/tables.dart';
import '../data/weather_api.dart';
import '../flavor.dart';
import '../repo/contribution_repo.dart';
import '../repo/forecast_repo.dart';
import '../repo/identity_repo.dart';
import '../repo/log_repo.dart';
import '../repo/map_region_repo.dart';
import '../repo/motion_repo.dart';
import '../repo/profile_repo.dart';
import '../repo/service_api.dart';
import '../repo/service_bundle_repo.dart';
import '../repo/service_repo.dart';
import '../sync/api_client.dart';
import '../sync/fake_sync_api.dart';
import '../sync/outbox_worker.dart';
import '../sync/sync_api.dart';
import 'account_providers.dart';

/// The database, or null when there is none.
///
/// This is the provider `bootstrap` overrides, and the one code should read
/// when running without a database is a legitimate state — onboarding is, and
/// every widget test is. Riverpod wraps a thrown provider error in a
/// `ProviderException` that it does not export, so "try to read it and catch
/// the failure" is not a seam a caller can actually build on. A nullable read
/// is.
final maybeAppDbProvider = Provider<AppDb?>((ref) => null);

/// The database, for the vast majority of callers that cannot work without
/// one. Still throws rather than silently opening a real file: a repository
/// reading an absent database is a bug, not a mode.
final appDbProvider = Provider<AppDb>(
  (ref) =>
      ref.watch(maybeAppDbProvider) ??
      (throw StateError('appDbProvider must be overridden in bootstrap')),
);

/// The sync target.
///
/// The real backend for any build that has one, and the in-process fake only
/// for `dev` builds pointed at nothing. Leaving prod on `FakeSyncApi` meant
/// every row was "pushed" into a `FakeServer` that dies with the process and
/// then marked `syncedAt` — so the header read "ALL SYNCED" over data that had
/// never left the phone, and a reinstall lost everything the user had logged.
/// A prod build must never reach the fake: that is the "ALL SYNCED" lie
/// described above. That check is [checkBackendConfigured], next to
/// [checkStoreConfigured] and gated the same way — an `assert` here was the
/// same mistake documented there, compiled out of the release build that can
/// actually lose data and fatal on every debug `flutter run`, which defaults
/// to `Flavor.prod`.
final syncApiProvider = Provider<SyncApi>((ref) {
  final base = ApiClient.defaultBaseUrl(appFlavor);
  if (base.isEmpty) return FakeSyncApi();
  final db = ref.watch(appDbProvider);
  final client = ref.watch(apiClientProvider);
  // An expired session must never convert queued writes into terminally
  // failed rows. The wrapper re-handshakes once on a 401 — the (deviceId,
  // anonymousId) pair this device mints offline is credential enough for
  // `POST /auth/session` with method `device` — replays, and degrades to a
  // retryable failure if even that is refused.
  return SelfRenewingSyncApi(HttpSyncApi(client), db, () async {
    final me = await IdentityRepo(db).read();
    // Permanent, not transient: with no identity row there is no session to
    // re-handshake, and retrying with backoff would spin forever. Surfaces as
    // signed-out instead of an infinite retry loop.
    if (me == null) {
      throw const SyncPermanentFailure('no identity row to re-authenticate');
    }
    return HttpAuthApi(
      client,
    ).restoreSession(deviceId: me.deviceId, anonymousId: me.anonymousId);
  });
});

final logRepoProvider = Provider<LogRepo>(
  (ref) => LogRepo(ref.watch(appDbProvider)),
);

final profileRepoProvider = Provider<ProfileRepo>(
  (ref) => ProfileRepo(ref.watch(appDbProvider)),
);

final serviceRepoProvider = Provider<ServiceRepo>(
  (ref) => ServiceRepo(
    ref.watch(appDbProvider),
    serviceApi: ref.watch(serviceApiProvider),
  ),
);

/// Online service lookup over the shared backend client.
///
/// Built here rather than in `account_providers.dart` next to
/// `apiClientProvider` so `serviceRepoProvider` can read it without a
/// provider-file cycle. A second `ApiClient` instance is deliberate: the
/// client is stateless (token read from the db per request), and sharing one
/// across the import cycle is not worth the layering tangle.
final serviceApiProvider = Provider<ServiceApi>(
  (ref) => ServiceApi(ApiClient(ref.watch(appDbProvider))),
);

final serviceBundleRepoProvider = Provider<ServiceBundleRepo>(
  (ref) => ServiceBundleRepo(ref.watch(appDbProvider)),
);

final mapRegionRepoProvider = Provider<MapRegionRepo>(
  (ref) => MapRegionRepo(ref.watch(appDbProvider)),
);

/// Regions the user has downloaded, most recently used first. The storage
/// screen's only query.
final mapRegionsProvider = StreamProvider<List<MapRegionRow>>(
  (ref) => ref.watch(mapRegionRepoProvider).watchAll(),
);

final contributionRepoProvider = Provider<ContributionRepo>(
  (ref) => ContributionRepo(ref.watch(appDbProvider)),
);

final forecastRepoProvider = Provider<ForecastRepo>(
  (ref) => ForecastRepo(ref.watch(appDbProvider)),
);

/// The weather provider. Overridden in every test — nothing in the suite may
/// reach the network, and `test/forecast_test.dart` counts calls to prove the
/// cache-hit path makes none.
final weatherApiProvider = Provider<OpenMeteo>((ref) => const OpenMeteo());

final motionRepoProvider = Provider<MotionRepo>(
  (ref) => MotionRepo(ref.watch(appDbProvider)),
);

/// What the phone worked out about each day. Empty without a database, without
/// location permission, or with the switch off — all three read identically to
/// the estimator, which is the point.
final dayContextsProvider = StreamProvider<Map<DateTime, DayContext>>(
  (ref) => ref.watch(motionRepoProvider).watchDays(),
);

final outboxWorkerProvider = Provider<OutboxWorker>((ref) {
  final db = ref.watch(appDbProvider);
  final worker = OutboxWorker(db, ref.watch(syncApiProvider));
  // Repos hold no reference to the worker, so "something was enqueued" is
  // read off the table itself: growth since the last emission means an insert
  // (drains shrink the table; only growth schedules one). This is what makes
  // a log written mid-session reach the other phone within seconds instead of
  // at the next resume.
  var last = -1;
  final sub = db.select(db.outbox).watch().listen((rows) {
    if (last >= 0 && rows.length > last) worker.scheduleDrain();
    last = rows.length;
  });
  ref.onDispose(() {
    sub.cancel();
    worker.dispose();
  });
  return worker;
});

/// Current level per resource, straight from the derived table.
///
/// This is the read path the 400 ms cold-start budget depends on: six rows,
/// not a fold over ~1,500 log entries.
final resourceLevelsProvider =
    StreamProvider<Map<ResourceKind, ResourceLevelRow>>(
      (ref) => ref.watch(logRepoProvider).watchLevels(),
    );

/// Full log history for one resource. Feeds the P5 estimator.
final logHistoryProvider =
    StreamProvider.family<List<LogEntryRow>, ResourceKind>(
      (ref, resource) => ref.watch(logRepoProvider).watchHistory(resource),
    );

/// Every surviving entry, newest first. The log history screen's only query.
final logEntriesProvider = StreamProvider<List<LogEntryRow>>(
  (ref) => ref.watch(logRepoProvider).watchAll(),
);

/// Entries written but not yet pushed. Feeds the passive header pill.
///
/// Counted off the rows the screen already has rather than with a second query
/// against the outbox: pending *is* `syncedAt == null`, and one source keeps
/// the pill and the per-row dots from ever disagreeing.
final pendingSyncCountProvider = Provider<int>(
  (ref) => (ref.watch(logEntriesProvider).asData?.value ?? const [])
      .where((r) => r.syncedAt == null)
      .length,
);

/// When the model last had real evidence to work from — the newest surviving
/// log entry, or null when nothing has been logged.
///
/// This is what the soft-locked hero shows as "last updated". It has to be a
/// stored timestamp rather than the clock, because the whole claim being made
/// is that the number *stopped* moving.
final lastEvidenceAtProvider = Provider<DateTime?>(
  (ref) => (ref.watch(logEntriesProvider).asData?.value ?? const [])
      .firstOrNull
      ?.occurredAt
      .toLocal(),
);

/// How many entries have been logged. Replaces the in-memory counter once the
/// database is wired into the UI.
final loggedEntryCountProvider = FutureProvider<int>(
  (ref) => ref.watch(logRepoProvider).countEntries(),
);

/// Service points near the van, unranked. Ranking is the domain's job and
/// depends on which resource is binding, so it happens at the point of use.
final nearbyServicesProvider =
    StreamProvider.family<List<ServicePoint>, ({double lat, double lon})>(
      (ref, at) =>
          ref.watch(serviceRepoProvider).watchNear(lat: at.lat, lon: at.lon),
    );
