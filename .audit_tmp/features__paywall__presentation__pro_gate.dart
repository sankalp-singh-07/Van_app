import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:vantera_ui/vantera_ui.dart';

import '../../../analytics/analytics.dart';
import '../../../analytics/events.dart';
import '../../../app/account_providers.dart';
import '../../../app/router.dart';
import '../../../l10n/app_localizations.dart';

/// **The one place a feature is withheld.**
///
/// Reads `lockedProvider` and nothing else, so "what is paid for" has the same
/// single answer as "is the number frozen" — two gates that could disagree
/// would eventually lock a paying user out of the map and not the log, and
/// nobody would find it.
///
/// The gated screen is still *rendered* underneath, blurred and unreachable.
/// A lock over an empty room asks the user to imagine what they are missing;
/// a lock over their own map does not have to.
///
/// It withholds *features*, never data: `Entitlement.unlocked`'s promise —
/// nothing deleted, nothing uploaded, every log still on the phone — is
/// unaffected by anything here, and the copy on the paywall says so.
class ProGate extends ConsumerWidget {
  const ProGate({
    required this.feature,
    required this.title,
    required this.body,
    required this.child,
    super.key,
  });

  /// Which gate this is, for the analytics parameter. The whole point of
  /// gating four surfaces rather than one is finding out which of them people
  /// actually pay to get back.
  final String feature;

  final String title;
  final String body;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(lockedProvider)) return child;

    return Stack(
      fit: StackFit.expand,
      children: [
        // Excluded from semantics as well as from hit testing: a screen reader
        // that can still read out the map behind the gate is not a gate, and a
        // blurred label is not a label.
        ExcludeSemantics(
          child: IgnorePointer(
            child: ImageFiltered(
              imageFilter: ImageFilter.blur(sigmaX: 7, sigmaY: 7),
              child: Opacity(opacity: 0.4, child: child),
            ),
          ),
        ),
        Container(
          color: C.bg.withValues(alpha: 0.72),
          alignment: Alignment.center,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: _GateCard(feature: feature, title: title, body: body),
          ),
        ),
      ],
    );
  }
}

class _GateCard extends StatelessWidget {
  const _GateCard({
    required this.feature,
    required this.title,
    required this.body,
  });

  final String feature;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l.gateEyebrow, style: mono(size: 11, spacing: 3)),
          const SizedBox(height: 8),
          Semantics(
            header: true,
            child: Text(
              title,
              style: sans(size: 20, weight: FontWeight.w600, height: 1.2),
            ),
          ),
          const SizedBox(height: 8),
          Text(body, style: sans(size: 14, color: C.muted, height: 1.5)),
          const SizedBox(height: 16),
          AccentButton(
            l.gateUnlock,
            onTap: () => openOffer(context, from: feature),
          ),
          const SizedBox(height: 4),
          Text(l.gateKeepsYourData, style: mono(size: 11, height: 1.4)),
        ],
      ),
    );
  }
}

/// The single way into the offer from inside the product.
///
/// One function so every entry point is counted the same way — the funnel
/// question "which gate sold it" is unanswerable if half the routes onto the
/// paywall are a bare `context.go`.
void openOffer(BuildContext context, {required String from}) {
  Analytics.instance.track(Event.gateTapped, params: {'feature': from});
  context.go(Routes.paywall);
}

/// Guard for the actions that are not a screen and so cannot be wrapped —
/// today, opening the log sheet.
///
/// Returns false and sends the user to the offer when locked. Placed inside
/// `openLogSheet` rather than at its callers: the sheet has five entrances
/// (home button, log tab, dwell prompt, `vantera://log`, a Siri phrase) and a
/// guard on four of them is a bypass on the fifth.
bool requirePro(BuildContext context, WidgetRef ref, {required String from}) {
  if (!ref.read(lockedProvider)) return true;
  openOffer(context, from: from);
  return false;
}
// x
