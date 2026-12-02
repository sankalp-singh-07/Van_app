import 'dart:math';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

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

  final FlutterSecureStorage _storage;

  /// 32 random bytes as 64 hex characters, created once per install.
  ///
  /// Returned as hex so it can be handed to SQLite as a *raw* key. That
  /// matters: `PRAGMA key = 'passphrase'` runs 256,000 PBKDF2 iterations,
  /// which costs 100–300 ms on a 2019-class phone, on the main thread, at
  /// every cold start. There is nothing to derive here — the value is already
  /// uniformly random — so the raw form is both faster and no weaker.
  Future<String> readOrCreate() async {
    final existing = await _storage.read(key: keyName);
    if (existing != null && existing.length == 64) return existing;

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
  Future<void> reset() => _storage.delete(key: keyName);
}
// x
