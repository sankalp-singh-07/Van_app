part of 'home_tab.dart';

/// Pull-to-refresh, out of [HomeTab] so the class stays under the P2 gate.
///
/// Static, as before — the call site is `_HomeTabRefresh._refresh`, same
/// library so the private names still resolve.
extension _HomeTabRefresh on HomeTab {
  /// Refresh what can be refreshed, and say what could not.
  ///
  /// Two things now: drain the outbox, and ask the weather provider. Both are
  /// silent on failure — the screen is already correct from cache, and the
  /// ladder has already labelled itself — so the only thing worth a toast is
  /// the case where the pull genuinely could not improve the forecast, which
  /// is the case where the app has no position to ask about.
  static Future<void> _refresh(BuildContext context, WidgetRef ref) async {
    // No database means a widget test; there is nothing to drain and nothing
    // to say about it.
    if (ref.read(maybeAppDbProvider) != null) {
      await _quietly(ref.read(outboxWorkerProvider).reconnect);
      // The other phone in the van, and the store. Both silent on failure for
      // the same reason as the outbox: the screen is already correct from
      // cache, and an entitlement that cannot be refreshed keeps the cached
      // one rather than locking anybody out.
      await _quietly(ref.read(pullWorkerProvider).pull);
      await _quietly(
        () => ref
            .read(entitlementRepoProvider)!
            .refresh(ref.read(billingProvider)),
      );
      await _quietly(() => ref.read(weatherSyncProvider).refresh(force: true));
    }
    // Re-read *after* the awaits: the pull may have just fetched the first
    // forecast, and toasting "still unavailable" over a fresh one was the bug
    // the build-time snapshot caused.
    if (!context.mounted || ref.read(hasForecastProvider)) return;
    showToast(context, L.of(context).syncedNoForecast);
  }

  /// A pull-to-refresh must never end in a red screen. Everything it drives is
  /// a cache improvement, and the failure of an improvement is not news.
  static Future<void> _quietly(Future<void> Function() body) async {
    try {
      await body();
    } on Object {
      // Deliberately silent — see above.
    }
  }
}
