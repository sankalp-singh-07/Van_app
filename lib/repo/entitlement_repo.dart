import 'package:drift/drift.dart';
import 'package:vantera_domain/vantera_domain.dart'
    show Entitlement, EntitlementState;

import '../billing/billing_api.dart';
import '../data/app_db.dart';

/// The cached entitlement, and the only place it is written.
///
/// Entitlement is evaluated locally against this row on every read — never by
/// asking the store — because the app is read in valleys with no signal as
/// often as it is read on wifi, and a store SDK that cannot reach its server
/// must never be the reason a paying user loses their tank levels. [refresh]
/// is the only thing that talks to a store, and it is allowed to fail.
class EntitlementRepo {
  EntitlementRepo(this._db);

  final AppDb _db;

  Stream<Entitlement> watch() => (_db.select(
    _db.entitlements,
  )..where((t) => t.id.equals(1))).watchSingleOrNull().map(_toDomain);

  Future<Entitlement> read() async => _toDomain(
    await (_db.select(
      _db.entitlements,
    )..where((t) => t.id.equals(1))).getSingleOrNull(),
  );

  /// Ask the store, and cache whatever it says.
  ///
  /// A store that cannot be reached leaves the cache exactly as it was and
  /// returns it. That is the whole offline story: the cached row keeps its old
  /// [Entitlement.checkedAt], so staleness still accrues honestly and
  /// `Entitlement.unlocked` keeps deciding from it.
  Future<Entitlement> refresh(BillingApi billing) async {
    try {
      return await save(await billing.refresh());
    } on BillingUnavailable {
      return read();
    }
  }

  Future<Entitlement> save(Entitlement e) async {
    // Transactional read-modify-write: two concurrent saves racing the
    // trialConsumed read both saw false and both wrote false, handing out a
    // second free week. Serialising in a transaction closes the race.
    return _db.transaction(() async {
      final prev = await read();
      final mergedTrial = e.trialConsumed || prev.trialConsumed;
      await _db
          .into(_db.entitlements)
          .insertOnConflictUpdate(
            EntitlementsCompanion.insert(
              id: const Value(1),
              state: e.state,
              productId: Value(e.productId),
              expiresAt: Value(e.expiresAt),
              willRenew: Value(e.willRenew),
              // Sticky, and deliberately so: the store is the authority on
              // eligibility, but "has consumed a trial" only ever goes one way,
              // and letting a momentarily thin response un-consume it would
              // offer a second free week the store would then refuse.
              trialConsumed: Value(mergedTrial),
              checkedAt: e.checkedAt,
            ),
          );
      return read();
    });
  }

  /// Opportunistic server reconcile after reinstall.
  ///
  /// Reads `GET /v1/billing/entitlement` (the Worker's copy, kept current by
  /// webhooks + nightly reconcile) and caches it. Best-effort: reinstall with
  /// no network keeps the local `none` row and the store path still runs —
  /// server state is never required offline.
  Future<Entitlement> reconcileFromServer(dynamic client) async {
    try {
      final json =
          await (client as dynamic).send(
                'GET',
                '/billing/entitlement',
                authenticated: true,
              )
              as Map<String, Object?>;
      final state = switch ((json['state'] as String?) ?? 'none') {
        'trial' => EntitlementState.trial,
        'active' => EntitlementState.active,
        'grace' => EntitlementState.grace,
        'expired' => EntitlementState.expired,
        _ => EntitlementState.none,
      };
      DateTime? expires;
      final expRaw = json['expiresAt'];
      if (expRaw is String && expRaw.isNotEmpty) {
        expires = DateTime.tryParse(expRaw);
      }
      DateTime checked;
      final checkedRaw = json['checkedAt'];
      if (checkedRaw is String && checkedRaw.isNotEmpty) {
        checked = DateTime.tryParse(checkedRaw) ?? DateTime.now().toUtc();
      } else {
        checked = DateTime.now().toUtc();
      }
      return await save(
        Entitlement(
          state: state,
          productId: json['productId'] as String?,
          expiresAt: expires,
          willRenew: (json['willRenew'] as bool?) ?? false,
          trialConsumed: state != EntitlementState.none,
          checkedAt: checked,
        ),
      );
    } on Object {
      return read();
    }
  }

  Entitlement _toDomain(EntitlementRow? r) => r == null
      // Never asked a store anything. Pre-trial, unlocked, and the paywall is
      // what asks — not the lock.
      ? Entitlement.unknown(DateTime.fromMillisecondsSinceEpoch(0, isUtc: true))
      : Entitlement(
          state: r.state,
          productId: r.productId,
          expiresAt: r.expiresAt,
          willRenew: r.willRenew,
          trialConsumed: r.trialConsumed,
          checkedAt: r.checkedAt,
        );

  /// True when the user has never been offered anything — the `E1` path.
  Future<bool> get isPreTrial async =>
      (await read()).state == EntitlementState.none;
}
