import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:vantera_domain/vantera_domain.dart';
import 'package:vantera_ui/vantera_ui.dart';

import '../../../analytics/analytics.dart';
import '../../../analytics/events.dart';
import '../../../app/providers.dart';
import '../../../app/router.dart';
import '../../../l10n/app_localizations.dart';

/// 07 · C7 · the constraint explainer — show your work, this audience checks it.
///
/// Live, not static. Every figure below is read off the same [Autonomy] the
/// hero number came from — days, capacity, rate, confidence and the component
/// breakdown — and `test/explain_traceability_test.dart` asserts that each one
/// matches the model exactly. The paragraph at the bottom is the only prose,
/// and the two numbers in it come from the P5 backtest.
class ExplainScreen extends ConsumerStatefulWidget {
  const ExplainScreen({super.key});

  @override
  ConsumerState<ExplainScreen> createState() => _ExplainScreenState();
}

class _ExplainScreenState extends ConsumerState<ExplainScreen> {
  @override
  void initState() {
    super.initState();
    // A detour rather than a step on the path since the what-if took its
    // place, which finally makes "did checking our working change anything?"
    // a question with two populations to compare. `trackOnce`, because this
    // screen is reachable from both the reveal and the tune screen.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Analytics.instance.trackOnce(Event.explainShown);
    });
  }

  @override
  Widget build(BuildContext context) {
    final a = ref.watch(autonomyProvider);
    final f = ref.watch(formatsProvider);
    final l = L.of(context);

    // Unbounded resources (no grey tank, solar surplus) sort last — they never
    // run out, so they are never the constraint being explained.
    final rows = [...a.res]
      ..sort(
        (x, y) =>
            (x.days ?? double.infinity).compareTo(y.days ?? double.infinity),
      );

    return PopScope(
      // A detour must be returnable-from: reached with `go` from the tune
      // screen, so with nothing to pop the system back gesture exited the
      // app, and the only on-screen exit led forward to the paywall.
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) context.go(Routes.tune);
      },
      child: Scaffold(
        backgroundColor: C.bg,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Semantics(
                    button: true,
                    label: l.onboardingBack,
                    child: IconButton(
                      onPressed: () => context.go(Routes.tune),
                      icon: const Icon(
                        Icons.arrow_back,
                        size: 20,
                        color: C.muted,
                      ),
                      constraints: const BoxConstraints(
                        minWidth: 44,
                        minHeight: 44,
                      ),
                      tooltip: l.onboardingBack,
                    ),
                  ),
                ),
                Text(
                  l.explainTitle,
                  style: sans(size: 24, weight: FontWeight.w600, spacing: -0.5),
                ),
                const SizedBox(height: 4),
                Text(l.explainSubtitle, style: sans(color: C.muted)),
                const SizedBox(height: 16),
                Expanded(
                  child: ListView(
                    children: [
                      _WhyThisOne(autonomy: a),
                      const SizedBox(height: 12),
                      for (var i = 0; i < rows.length; i++) ...[
                        _ResourceCard(
                          r: rows[i],
                          binding: rows[i].key == a.binding.key,
                          formats: f,
                        ),
                        const SizedBox(height: 8),
                      ],
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 8,
                        ),
                        child: Text(
                          // Both numbers come from the P5 backtest — run
                          // `dart run test/backtest_report.dart` in
                          // vantera_domain. Do not round them in our favour.
                          l.explainEstimates,
                          style: sans(size: 13, color: C.dim, height: 1.5),
                        ),
                      ),
                    ],
                  ),
                ),
                AccentButton(
                  l.keepMyNumberLive,
                  onTap: () => context.go(Routes.paywall),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The plain-language walkthrough of *why* this one binds.
///
/// It is generated from the model rather than written, because a hand-written
/// explanation is correct for exactly one van. The close-call case gets its own
/// wording: when two constraints are inside the uncertainty band, saying one of
/// them "wins" is a claim the arithmetic cannot support.
class _WhyThisOne extends StatelessWidget {
  const _WhyThisOne({required this.autonomy});

  final Autonomy autonomy;

  String _walkthrough(L l) {
    final binding = autonomy.binding;
    if (autonomy.isCloseCall) {
      final names = autonomy.contenders.map((r) => r.label.toLowerCase());
      return l.explainCloseCall(_sentence(l, names.toList()));
    }
    final next =
        ([...autonomy.res]
              ..removeWhere((r) => r.key == binding.key || !r.bounded)
              ..sort((x, y) => x.days!.compareTo(y.days!)))
            .firstOrNull;

    final head = l.explainBinding(binding.label);
    if (next == null) return head;
    final headroom = l.explainHeadroom(
      next.label.toLowerCase(),
      next.daysLabel.replaceFirst('≈ ', ''),
      '${((next.days! - binding.days!) * 10).round() / 10}',
    );
    return '$head $headroom';
  }

  static String _sentence(L l, List<String> xs) => xs.length < 2
      ? xs.join()
      : l.explainListAnd(xs.take(xs.length - 1).join(', '), xs.last);

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l.explainWhyThisOne, style: mono(size: 11, spacing: 2)),
          const SizedBox(height: 8),
          Text(_walkthrough(l), style: sans(size: 14, height: 1.55)),
        ],
      ),
    );
  }
}

class _ResourceCard extends StatelessWidget {
  const _ResourceCard({
    required this.r,
    required this.binding,
    required this.formats,
  });

  final Resource r;
  final bool binding;
  final Formats formats;

  @override
  Widget build(BuildContext context) => Semantics(
    label: L
        .of(context)
        .explainResourceSemantic(
          r.label,
          r.daysLabel,
          confidenceLabel(r.confidence),
          r.cap,
          r.rate,
        ),
    excludeSemantics: true,
    child: Opacity(
      opacity: binding ? 1 : 0.75,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: binding ? C.panel : C.sunken,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: binding ? C.borderLit : C.borderFaint),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  r.tag,
                  style: mono(
                    size: 11,
                    color: resourceColor(r.key),
                    spacing: 1,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(r.label, style: sans(weight: FontWeight.w500)),
                ),
                const SizedBox(width: 8),
                Text(r.daysLabel, style: monoTabular(size: 15)),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              '${r.cap}\n${r.rate}',
              style: mono(size: 12, color: C.muted, height: 1.6),
            ),
            // The band. Only meaningful on a bounded resource, and it is what
            // makes "estimated" an honest word rather than a hedge.
            if (r.bounded) ...[
              const SizedBox(height: 6),
              Text(
                L
                    .of(context)
                    .explainBetween(
                      formats.days(r.daysLow),
                      formats.days(r.daysHigh),
                    ),
                style: mono(size: 12, color: C.dim, height: 1.6),
              ),
            ],
          ],
        ),
      ),
    ),
  );
}
// x
