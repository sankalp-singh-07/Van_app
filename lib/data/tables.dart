import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';
import 'package:vantera_domain/vantera_domain.dart' show DayMode;

const _uuid = Uuid();

/// UUIDv7: time-ordered, so rows sort chronologically by primary key and the
/// outbox needs no separate sequence column.
String newId() => _uuid.v7();

enum LogType {
  fillFresh,
  dumpGrey,
  dumpBlack,
  fillPropane,
  shorePower,
  manualLevel,
}

enum ResourceKind { fresh, grey, black, propane, power }

/// Where a reading came from. `sensor` and `inferred` have no code paths yet —
/// the column is part of an entry's identity and is free to carry now.
enum LogSource { manual, sensor, inferred }

enum GreyKind { cassette, black, none }

enum Chemistry { lifepo4, agm, lead }

enum CrewKind { solo, duo, kids }

/// The onboarding answers. A singleton row, with real columns rather than a
/// JSON blob: the migration verifier can only check what it can see, and a
/// blob would make every profile change a hand-rolled JSON migration.
@DataClassName('VanProfileRow')
class VanProfiles extends Table {
  IntColumn get id => integer().withDefault(const Constant(1))();

  IntColumn get rigIdx => integer().withDefault(const Constant(-1))();
  TextColumn get units => text().withDefault(const Constant('L'))();
  IntColumn get freshLitres => integer()();
  IntColumn get greyLitres => integer()();
  TextColumn get greyType => textEnum<GreyKind>()();
  IntColumn get batteryAh => integer()();
  TextColumn get chemistry => textEnum<Chemistry>()();
  IntColumn get solarW => integer()();
  IntColumn get bottleKg => integer()();
  IntColumn get bottleCount => integer()();
  TextColumn get crew => textEnum<CrewKind>()();
  BoolColumn get hasDog => boolean().withDefault(const Constant(false))();

  /// Where the van is, if the user granted location during onboarding. Null is
  /// the normal, fully-supported state — see `VanState.latitude`.
  ///
  /// This is the one genuinely private column in the table, and the reason
  /// `DbKeyStore` encrypts the whole file rather than a single table.
  RealColumn get latitude => real().nullable()();
  RealColumn get longitude => real().nullable()();

  /// The onboarding route the user is part-way through, or null once they have
  /// finished. This is what survives process death: the answers live in the
  /// columns above, the position in the flow lives here, and relaunching reads
  /// both before the first frame.
  ///
  /// A route path rather than a step number because the router already owns
  /// the ordering, and a number would silently point at the wrong screen the
  /// first time a step is inserted.
  TextColumn get onboardingStep => text().nullable()();

  /// P12's one switch. Off means: sample no positions, classify no days, prompt
  /// nobody. On is the default because the feature costs the user nothing they
  /// have not already granted — it runs only on `whenInUse` permission the app
  /// already has, and with location denied it is off regardless.
  ///
  /// One flag for both halves on purpose. A user turning this off is saying
  /// "stop watching where I am", and a version that kept inferring but stopped
  /// asking would be answering a different question.
  BoolColumn get passiveObservation =>
      boolean().withDefault(const Constant(true))();

  /// P18's two switches. Both default on, but neither can deliver anything
  /// until the OS permission is granted — and that is only asked for after the
  /// first logged fill, never on launch. Defaulting them on therefore grants
  /// nothing: it decides what happens *after* the user says yes, not whether
  /// they are asked.
  ///
  /// Both off is the global "no notifications", and it is honoured by
  /// construction rather than by a third flag — see `NotifySettings.silent`.
  BoolColumn get notifyOperational =>
      boolean().withDefault(const Constant(true))();
  BoolColumn get notifyLifecycle =>
      boolean().withDefault(const Constant(true))();

  /// Whether the permission prompt has been shown. One ask, ever: iOS gives an
  /// app exactly one, and re-asking on Android is how an app gets "don't ask
  /// again" tapped.
  BoolColumn get notifyPermissionAsked =>
      boolean().withDefault(const Constant(false))();

  /// When the trial clock started, or null if it never did.
  ///
  /// ponytail: written by the paywall's own button, not by a receipt. P23 makes
  /// this the store's start date; until then it is the only honest source of
  /// "your trial ends on the 15th", and it is better than the `DateTime.now()`
  /// the confirmation screen used to render, which moved every time the screen
  /// was rebuilt.
  DateTimeColumn get trialStartedAt => dateTime().nullable()();

  /// P29 · whether the user has agreed to analytics, as
  /// `Consent.name` — 'unknown', 'granted' or 'denied'.
  ///
  /// **Nullable, and null means unknown.** Consent has three states, not two,
  /// and collapsing "has not answered" into "no" would be convenient right up
  /// to the moment it matters: an opt-in that cannot tell silence from refusal
  /// cannot re-ask when the wording changes, and cannot prove it never
  /// collected before the answer.
  ///
  /// Local to the device and never synced, like the notification switches
  /// beside it — what one phone agreed to is not a fact about the van.
  TextColumn get analyticsConsent => text().nullable()();

  /// Whether the heater burns propane. False means diesel.
  ///
  /// `Conditions.heaterBurnsPropane` has always existed and the app has always
  /// hardcoded it true, so a diesel-heater van was shown a propane constraint
  /// built entirely from heating it does not do — and propane binds first in
  /// cold weather, so that was frequently the headline number. Defaults true
  /// because that is what every existing install has been computing.
  BoolColumn get heaterBurnsPropane =>
      boolean().withDefault(const Constant(true))();

  /// The hero figure this install last saw, and when.
  ///
  /// The baseline for the day-over-day line. Nullable because "we have not
  /// shown you a number yet" is a real state and the only honest first
  /// reading — a zero baseline would make the first render claim a change of
  /// the entire autonomy.
  IntColumn get lastHeroHours => integer().nullable()();
  DateTimeColumn get lastHeroAt => dateTime().nullable()();

  /// Say-once markers. Null means "not yet"; the timestamp is kept rather than
  /// a bool because "when" is the only version of this that is useful later,
  /// and it costs the same.
  DateTimeColumn get widgetPromptDismissedAt => dateTime().nullable()();

  /// P29 · guards `Event.trialLapsed` against firing on every entitlement
  /// refresh. The event answers "how many trials end without a decision", which
  /// is a per-install count — an install that refreshes twice an hour while
  /// expired would otherwise report a hundred lapses a week.
  DateTimeColumn get trialLapsedReportedAt => dateTime().nullable()();

  /// Last-writer-wins clock for sync.
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get syncedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<String> get customConstraints => ['CHECK (id = 1)'];
}

/// Append-only. Entries are never edited, only tombstoned, so they can never
/// conflict during sync.
@DataClassName('LogEntryRow')
@TableIndex(name: 'log_by_resource_time', columns: {#resource, #occurredAt})
class LogEntries extends Table {
  TextColumn get id => text().clientDefault(newId)();
  TextColumn get type => textEnum<LogType>()();
  TextColumn get resource => textEnum<ResourceKind>()();

  /// "Delta or absolute" as one non-null magnitude plus one bit, rather than
  /// two nullable numbers that can both be set or both be null.
  ///
  /// `isAbsolute == false` → signed delta (fill positive, dump negative).
  /// `isAbsolute == true`  → measured level, always >= 0.
  RealColumn get amount => real()();
  BoolColumn get isAbsolute => boolean().withDefault(const Constant(false))();

  DateTimeColumn get occurredAt => dateTime()();

  /// Nullable pair — a reading with latitude but no longitude is impossible in
  /// practice and not worth a constraint.
  RealColumn get lat => real().nullable()();
  RealColumn get lon => real().nullable()();

  TextColumn get source => textEnum<LogSource>()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get syncedAt => dateTime().nullable()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<String> get customConstraints => [
    'CHECK (is_absolute = 0 OR amount >= 0)',
    'CHECK (is_absolute = 1 OR amount != 0)',
  ];
}

/// Derived state: the current level per resource.
///
/// Maintained inside the same transaction as the log insert that changes it.
/// This is what lets the home screen read six rows at cold start instead of
/// folding the entire log history.
@DataClassName('ResourceLevelRow')
class ResourceLevels extends Table {
  TextColumn get resource => textEnum<ResourceKind>()();
  RealColumn get level => real()();
  DateTimeColumn get asOf => dateTime()();
  TextColumn get lastEntryId => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {resource};
}

/// Pending mutations. The primary key *is* the idempotency key.
@DataClassName('OutboxRow')
@TableIndex.sql(
  'CREATE INDEX outbox_ready ON outbox (next_retry_at) '
  'WHERE failure_reason IS NULL',
)
class Outbox extends Table {
  TextColumn get id => text().clientDefault(newId)();

  /// 'van_profile' | 'log_entry'
  TextColumn get entity => text()();
  TextColumn get entityId => text()();

  /// JSON snapshot to send.
  TextColumn get payload => text()();

  DateTimeColumn get createdAt => dateTime()();
  IntColumn get attempts => integer().withDefault(const Constant(0))();
  DateTimeColumn get nextRetryAt => dateTime()();

  /// Non-null means terminal: stop retrying, surface a passive indicator.
  TextColumn get failureReason => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// One classified day: was the van driving, and for how long.
///
/// **The classified day is the storage unit, not the position fix.** Raw fixes
/// live in memory for the length of a session and are never written anywhere;
/// what lands on disk is "3 March was a 210 km travel day", which is a fact
/// about the van rather than a fact about where its owner sleeps. That is the
/// P12 privacy requirement expressed as a schema instead of as a policy
/// somebody has to keep remembering — there is no coordinate column here to
/// forget to round.
///
/// Missing days are a supported and common state: a phone that was not opened
/// saw nothing, and the estimator falls back to the flat prior for that day.
@DataClassName('DayContextRow')
class DayContexts extends Table {
  /// UTC midnight. One row per day, so re-classifying today is an upsert.
  DateTimeColumn get day => dateTime()();

  TextColumn get mode => textEnum<DayMode>()();

  /// Hours the alternator plausibly ran — the term P4 has a coefficient for and
  /// nothing feeding it.
  RealColumn get driveHours => real()();
  RealColumn get kilometres => real()();

  /// Fixes this day was seen with. Drives [confidence] and accumulates as the
  /// app is opened again.
  IntColumn get fixes => integer().withDefault(const Constant(0))();

  /// 0..1, from how many fixes the day was seen with. Weighted into the
  /// estimator rather than gating it.
  RealColumn get confidence => real()();

  /// "4 fixes · 412 km". What C7 shows when asked why the model thought the
  /// van was charging.
  TextColumn get provenance => text()();

  /// Where the last fix of this day was, **rounded to ~1 km** by
  /// `coarsen` before it is ever written, and its time.
  ///
  /// This is the one coordinate P12 stores, and it exists for exactly one
  /// reason: distance is a difference between two fixes, and a process death
  /// between them would otherwise lose every travel day of a user who opens the
  /// app once in the morning and once at night. A 1 km cell names a valley, not
  /// a parking spot, and the spec permits it in as many words.
  ///
  /// Full precision is never stored anywhere, and no position — coarse or
  /// otherwise — is in any outbox payload; `test/privacy_test.dart` and the CI
  /// grep both assert that.
  RealColumn get anchorLat => real().nullable()();
  RealColumn get anchorLon => real().nullable()();
  DateTimeColumn get anchorAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {day};
}

/// Every notification this install has ever scheduled.
///
/// Two jobs, both of which fail if the ledger lives in memory:
///
///  * **Say it once.** [id] is `VanNotification.key` — a fact, not an event —
///    so re-planning after every log write cannot announce the same tank twice.
///  * **Honour the cap.** `kOperationalWeeklyCap` counts rows in the trailing
///    seven days. A cap that resets when the process dies is not a cap, and on
///    a phone the process dies several times a day.
///
/// Rows are written when a notification is handed to the OS, which is the last
/// moment the app is involved — whether it was actually *seen* is not knowable
/// and is not what either rule is about.
@DataClassName('NotificationRow')
class Notifications extends Table {
  /// `VanNotification.key`.
  TextColumn get id => text()();

  /// `NotifyCategory.name` — the cap counts operational rows only.
  TextColumn get category => text()();

  /// Local wall-clock delivery time, as scheduled after the quiet-hours shift.
  DateTimeColumn get firesAt => dateTime()();

  DateTimeColumn get scheduledAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

// The service finder's tables live in `service_tables.dart` — they arrived with
// P15–P17 and carry enough columns of their own to be worth their own file.

/// Solar/weather by cell and day. TTL is a getter over `fetchedAt +
/// ttlSeconds` plus one sweep at startup — no expiry column, no timer.
@DataClassName('ForecastCacheRow')
class ForecastCache extends Table {
  /// geohash, 5 characters (~5 km).
  TextColumn get cell => text()();
  DateTimeColumn get day => dateTime()();
  TextColumn get payload => text()();
  DateTimeColumn get fetchedAt => dateTime()();
  IntColumn get ttlSeconds => integer().withDefault(const Constant(21600))();

  @override
  Set<Column<Object>> get primaryKey => {cell, day};
}

// P21's identity and P23's cached entitlement live in `account_tables.dart` —
// they arrived together, they are read together, and neither has anything to
// do with a tank.
