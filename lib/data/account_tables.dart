import 'package:drift/drift.dart';
import 'package:vantera_domain/vantera_domain.dart' show EntitlementState;

/// How the user proved who they are. No password row, ever — see ADR 0018.
enum AuthMethod { passkey, apple, google, email }

/// Who this install is. A singleton row, written before the first frame of the
/// first launch and never deleted — only re-pointed.
///
/// The cold open promises "no account needed", so the identity that owns every
/// local row is [anonymousId], created offline, and it keeps owning them after
/// linking. Linking sets [accountId] and leaves every id in place; that is the
/// whole reason the merge cannot duplicate anything, and it is asserted
/// row-by-row in `test/account_link_test.dart`.
@DataClassName('IdentityRow')
class Identities extends Table {
  IntColumn get id => integer().withDefault(const Constant(1))();

  /// UUIDv7, minted on first launch. Never changes, including after linking:
  /// it is what the server's rows are already keyed under.
  TextColumn get anonymousId => text()();

  /// UUIDv7 per install. Two phones in one van are two devices under one
  /// account, and the pull cursor is per-device — a shared cursor would let
  /// one phone acknowledge changes the other has not seen.
  TextColumn get deviceId => text()();

  /// Null until the user opts into an account. Everything works forever with
  /// it null.
  TextColumn get accountId => text().nullable()();

  TextColumn get method => textEnum<AuthMethod>().nullable()();

  /// The bearer token for this device's session.
  ///
  /// In the database rather than the keychain because the database *is* the
  /// keychain-protected store here — the whole file is encrypted under a key
  /// `DbKeyStore` holds with `first_unlock_this_device`. A second secret store
  /// would add a second thing to forget to wipe on sign-out and protect
  /// nothing extra.
  TextColumn get sessionToken => text().nullable()();

  /// Opaque server cursor for [SyncApi.pull]. Null means "from the beginning".
  TextColumn get pullCursor => text().nullable()();

  DateTimeColumn get linkedAt => dateTime().nullable()();

  /// When this install first minted an identity. The denominator for every
  /// "how long did it take" question in the funnel.
  ///
  /// [updatedAt] cannot answer it — linking and signing out both write it — and
  /// nullable because an install upgrading from v7 genuinely has no answer.
  /// Guessing one from the profile's clock would put a number in the funnel
  /// that describes the migration rather than the user.
  DateTimeColumn get installedAt => dateTime().nullable()();

  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<String> get customConstraints => [
    'CHECK (id = 1)',
    // A token without an account, or a link time without an account, is a
    // half-written sign-in. Make it unrepresentable rather than defensive.
    'CHECK (account_id IS NOT NULL OR (session_token IS NULL AND linked_at IS NULL))',
  ];
}

/// The cached entitlement. A singleton row, and the *only* thing entitlement
/// checks read.
///
/// Cached rather than asked, because the app has to work in a Pyrenean valley
/// with no signal, and a store SDK that cannot reach its server must never be
/// the reason a paying user loses their tank levels.
@DataClassName('EntitlementRow')
class Entitlements extends Table {
  IntColumn get id => integer().withDefault(const Constant(1))();

  TextColumn get state => textEnum<EntitlementState>()();

  /// Store product identifier, or null when there has never been a purchase.
  TextColumn get productId => text().nullable()();

  /// When the current period ends. For [EntitlementState.trial] this is the
  /// store's trial end, not a locally computed one.
  DateTimeColumn get expiresAt => dateTime().nullable()();

  BoolColumn get willRenew => boolean().withDefault(const Constant(false))();

  /// Introductory-offer eligibility, as reported by the store. Drives the `D4`
  /// trial-ineligible paywall variant. Defaults to false — a user we have
  /// never asked the store about is treated as eligible, which is the
  /// generous reading and the one the store will correct.
  BoolColumn get trialConsumed =>
      boolean().withDefault(const Constant(false))();

  /// When this row last came from the store. Grace is measured from here, so a
  /// clock that has never been set cannot grant unlimited access.
  DateTimeColumn get checkedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<String> get customConstraints => ['CHECK (id = 1)'];
}
