import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:vantera_domain/vantera_domain.dart';
import 'package:vantera_ui/vantera_ui.dart';

import '../../../app/account_providers.dart';
import '../../../app/brand.dart';
import '../../../app/data_providers.dart';
import '../../../app/forecast_providers.dart';
import '../../../app/providers.dart';
import '../../../app/router.dart';
import '../../../app/toast.dart';
import '../../../l10n/app_localizations.dart';
import '../../forecast/weather_sync.dart';
import '../../log/presentation/log_sheet.dart';
import '../../map/presentation/nearest_panel.dart';
import '../../observe/dwell_prompt_card.dart';
import 'model_shift_card.dart';

/// F1 · the autonomy dashboard.
///
/// Every number here is either a database row or a documented formula over
/// one — `test/home_traceability_test.dart` asserts that, because "sourced" is
/// a promise that decays silently the first time somebody hardcodes a plausible
/// string to unblock a demo.
class HomeTab extends ConsumerWidget {
  const HomeTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = ref.watch(autonomyProvider);
    final f = ref.watch(formatsProvider);
    final logs = ref.watch(logCountProvider);
    final locked = ref.watch(lockedProvider);
    final outlook = ref.watch(forecastOutlookProvider);
    final l = L.of(context);

    return Column(
      children: [
        const _HomeHeader(),
        Expanded(
          child: RefreshIndicator(
            color: C.accent,
            backgroundColor: C.panel,
            onRefresh: () => _refresh(context, ref),
            child: ListView(
              // Always scrollable, so pull-to-refresh works on a short list.
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
              children: [
                _AutonomyHero(
                  autonomy: a,
                  locked: locked,
                  formats: f,
                  frozenAt: ref.watch(lastEvidenceAtProvider),
                ),
                const SizedBox(height: 16),
                // D4. Renders nothing until the estimator is off the prior and
                // the change is worth a day of autonomy.
                const ModelShiftCard(),
                // Renders nothing unless the phone noticed the van arrive or
                // leave, and the four caps in `dwellPromptProvider` all pass.
                const DwellPromptCard(),
                Row(
                  children: [
                    for (final r in a.res) ...[
                      Expanded(
                        child: MiniGauge(
                          r,
                          formats: f,
                          // `push`, not `go`: `/resource/:key` sits over the
                          // shell. `go` replaced the stack, so the screen's
                          // own `pop` threw and the shell's tab state died.
                          onTap: () => context.push(Routes.resourceFor(r.key)),
                        ),
                      ),
                      if (r != a.res.last) const SizedBox(width: 8),
                    ],
                  ],
                ),
                const SizedBox(height: 12),
                if (outlook.isNotEmpty)
                  // Tapping the strip is the way into F4. The strip is a
                  // summary of the same `simulateDays` run the plan screen
                  // draws, so the two can never disagree about the flip day.
                  Pressable(
                    label: l.sevenDayPlan,
                    hint: l.sevenDayPlanHint,
                    onTap: () => context.push(Routes.forecast),
                    focusRadius: 18,
                    child: ForecastStrip(
                      days: outlook,
                      because: ref.watch(planReasonProvider),
                      formats: f,
                    ),
                  )
                else
                  // State Rule 3. The model has *not* failed — it fell back to
                  // its flat specific yield, which is a real number from a
                  // documented parameter — so the card says what is being used
                  // rather than what could not be reached.
                  InlineErrorCard(
                    what: l.solarUnavailable,
                    known: l.solarUnavailableKnown,
                  ),
                const SizedBox(height: 12),
                NearestServicePanel(resourceKey: a.binding.key),
                const SizedBox(height: 14),
                AccentButton(
                  l.logAFillOrDump,
                  onTap: () => openLogSheet(context, ref),
                ),
                const SizedBox(height: 10),
                Center(
                  child: Text(
                    logs == 0 ? l.logCtaEmpty : l.logCount(logs),
                    style: mono(size: 11),
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
          ),
        ),
        if (locked) _SoftLockBanner(logs: logs),
      ],
    );
  }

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

class _HomeHeader extends ConsumerWidget {
  const _HomeHeader();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pending = ref.watch(pendingSyncCountProvider);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(appName, style: mono(size: 11, spacing: 3)),
          Flexible(
            child: OfflinePill(
              detail: pending == 0
                  ? L.of(context).allSynced
                  : L.of(context).toSync(pending),
            ),
          ),
        ],
      ),
    );
  }
}

class _AutonomyHero extends StatelessWidget {
  const _AutonomyHero({
    required this.autonomy,
    required this.locked,
    required this.formats,
    required this.frozenAt,
  });

  final Autonomy autonomy;
  final bool locked;
  final Formats formats;

  /// When the number this screen is showing was last actually recomputed from
  /// real evidence — the newest surviving log entry, or null when there is
  /// none.
  final DateTime? frozenAt;

  @override
  Widget build(BuildContext context) {
    final (c1, c2) = autonomy.verdict;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(L.of(context).autonomyEyebrow, style: mono(size: 11, spacing: 3)),
        // An opaque token rather than 40 % opacity. Opacity composited the
        // lime down to about 2.8:1 on the background — below AA on the one
        // screen a lapsed subscriber has to read — and did it in a way
        // `contrastRatio` cannot measure, so the build gate never saw it.
        CountUpHours(
          hours: autonomy.totalHours,
          formats: formats,
          color: locked ? C.accentDim : C.accent,
        ),
        if (locked)
          Text(
            // The real date, not `DateTime.now()`. It used to render *now*,
            // so a frozen number carried a timestamp that advanced every day —
            // "last updated 9 August" on the 9th, and again on the 10th. The
            // banner underneath says the number stopped updating; this line
            // said the opposite, more precisely.
            frozenAt == null
                ? L.of(context).notUpdating
                : L.of(context).lastUpdated(formats.date(frozenAt!)),
            style: mono(),
          ),
        const SizedBox(height: 10),
        Row(
          children: [
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                color: resourceColor(autonomy.binding.key),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text.rich(
                TextSpan(
                  style: sans(color: C.muted),
                  children: [
                    TextSpan(text: '$c1 '),
                    TextSpan(
                      text: c2,
                      style: sans(color: C.dim),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// E5 · expired — nothing wiped, no wall, number frozen.
class _SoftLockBanner extends StatelessWidget {
  const _SoftLockBanner({required this.logs});

  final int logs;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.fromLTRB(12, 0, 12, 8),
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    decoration: BoxDecoration(
      color: C.panel,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: C.borderLit),
    ),
    child: Row(
      children: [
        Expanded(
          child: Text(
            L.of(context).softLockBody(logs),
            style: sans(size: 13, color: C.muted, height: 1.4),
          ),
        ),
        const SizedBox(width: 4),
        TextLink(
          L.of(context).restart,
          onTap: () => context.go(Routes.paywall),
          style: sans(size: 14, weight: FontWeight.w600, color: C.accent),
        ),
      ],
    ),
  );
}
// x
