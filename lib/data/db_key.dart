import 'dart:math';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// The stored key exists but cannot be a raw key (wrong length).
///
/// Thrown rather than overwritten so the recovery path in `openAppDb` runs
/// and preserves the vault it belongs to: replacing the value here destroyed
/// the only link to an existing database before anyone had looked at it.
class StoredKeyCorrupt implements Exception {
  const StoredKeyCorrupt(this.length);

  final int length;

  @override
  String toString() => 'StoredKeyCorrupt: $length hex chars stored';
}

/// Key management for the encrypted database.
///
/// The whole database is encrypted, not just the profile table. The sensitive
/// datum is not the battery chemistry — it is `log_entries.lat/lon`, which is a
/// record of where someone parked and slept, nightly, with timestamps.
/// Encrypting the tank sizes and leaving the GPS trail in plaintext would be
/// theatre.
class DbKeyStore {
  const DbKeyStore([this._storage = _defaultStorage]);

  static const _defaultStorage = FlutterSecureStorage(
    // v11 is AES-GCM with RSA-OAEP key wrapping by default; the old
    // `encryptedSharedPreferences` flag no longer exists.
    aOptions: AndroidOptions(),
    // Not `unlocked` — background sync must work with the screen locked.
    // Not an iCloud-syncing variant — the key must never travel to a device
    // that does not have this database file.
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.first_unlock_this_device,
    ),
  );

  static const keyName = 'vantera_db_key';

  /// One-shot marker, set when an unreadable vault had to be set aside. A
  /// timestamp, not a secret — see [markRecoveredAfterLoss].
  static const _recoveryFlag = 'vantera_db_recovery';

  final FlutterSecureStorage _storage;

  /// 32 random bytes as 64 hex characters, created once per install.
  ///
  /// Returned as hex so it can be handed to SQLite as a *raw* key. That
  /// matters: `PRAGMA key = 'passphrase'` runs 256,000 PBKDF2 iterations,
  /// which costs 100–300 ms on a 2019-class phone, on the main thread, at
  /// every cold start. There is nothing to derive here — the value is already
  /// uniformly random — so the raw form is both faster and no weaker.
  ///
  /// Throws [StoredKeyCorrupt] for a stored value of the wrong length rather
  /// than minting over it: a corrupted key is handled by `openAppDb`'s
  /// recovery, which preserves the database file instead of destroying the
  /// only value that could ever have opened it.
  static final _hex64 = RegExp(r'^[0-9a-fA-F]{64}$');

  Future<String> readOrCreate() async {
    final existing = await _storage.read(key: keyName);
    if (existing != null) {
      if (_hex64.hasMatch(existing)) return existing.toLowerCase();
      throw StoredKeyCorrupt(existing.length);
    }

    final rng = Random.secure();
    final hex = List.generate(
      32,
      (_) => rng.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
    await _storage.write(key: keyName, value: hex);
    return hex;
  }

  /// Called when the database exists but cannot be opened with the current
  /// key — reachable in the wild after a device restore or a biometric change
  /// clears the keystore. Without handling it the app crashes on launch
  /// forever, which is the most common way this feature ships broken.
  Future<void> reset() async {
    await _storage.delete(key: keyName);
    await _storage.delete(key: _recoveryFlag);
  }

  /// Records that the previous database could not be opened and was moved
  /// aside, so the UI can surface a "previous vault couldn't be opened"
  /// notice once, next start, instead of the loss being silent.
  Future<void> markRecoveredAfterLoss() => _storage.write(
    key: _recoveryFlag,
    value: DateTime.now().toUtc().toIso8601String(),
  );

  /// Reads and clears the recovery marker; null when there is nothing to
  /// surface. One-shot by construction — it answers "did we silently start a
  /// new vault last time", which is true exactly once.
  Future<String?> takeRecoveryNotice() async {
    final when = await _storage.read(key: _recoveryFlag);
    if (when != null) await _storage.delete(key: _recoveryFlag);
    return when;
  }
}
