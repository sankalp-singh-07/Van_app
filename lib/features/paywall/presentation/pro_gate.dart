import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:vantera_ui/vantera_ui.dart';

import '../../../analytics/analytics.dart';
import '../../../analytics/events.dart';
import '../../../app/account_providers.dart';
import '../../../app/data_providers.dart';
import '../../../app/providers.dart';
import '../../../app/router.dart';
import '../../../l10n/app_localizations.dart';

/// **The one place a feature is withheld.**
///
/// Reads `lockedProvider` and nothing else, so every gate in the app has the
/// same single answer — two that could disagree would eventually lock a paying
/// user out of the map and not the log, and nobody would find it.
///
/// The gated screen is still *rendered* underneath, blurred and unreachable.
/// A lock over an empty room asks the user to imagine what they are missing;
/// a lock over their own map does not have to. That is also what makes gating
/// the home dashboard defensible under ADR 0024: what is behind the blur is
/// still their number, not a mock-up.
///
/// It withholds *features*, never data: `Entitlement.unlocked`'s promise —
/// nothing deleted, nothing uploaded, every log still on the phone — is
/// unaffected by anything here, the export route stays outside every gate, and
/// the copy on the paywall says so.
class ProGate extends ConsumerWidget {
  const ProGate({
    required this.feature,
    required this.title,
    required this.body,
    required this.child,
    super.key,
  });

  /// Which gate this is, for the analytics parameter. The whole point of
  /// tagging each surface rather than sending one string is finding out which
  /// of them people actually pay to get back — the only instrument that can
  /// grade ADR 0024's bet. Keep them distinct.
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
            child: RepaintBoundary(
              child: ImageFiltered(
                imageFilter: ImageFilter.blur(sigmaX: 4, sigmaY: 4),
                child: Opacity(opacity: 0.4, child: child),
              ),
            ),
          ),
        ),
        Container(
          color: C.bg.withValues(alpha: 0.72),
          alignment: Alignment.center,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: _GateCard(feature: feature, title: title, body: body),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _GateCard extends ConsumerWidget {
  const _GateCard({
    required this.feature,
    required this.title,
    required this.body,
  });

  final String feature;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
          // **When the number stopped.** This is what `_SoftLockBanner` and the
          // home hero's locked branch used to say — both of which only ever
          // rendered *underneath* this gate, blurred and at 40 % opacity, so
          // nobody has ever read either of them. The date itself is the part
          // worth keeping: `gateHomeBody` says the number is not updating, and
          // this says since when.
          //
          // Home only, because that is the gate standing over the number. The
          // same line on the map gate would be a fact about a different screen.
          if (feature == 'home')
            Builder(
              builder: (context) {
                final frozenAt = ref.watch(lastEvidenceAtProvider);
                return Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    // The real date, never `DateTime.now()`: a frozen number
                    // whose timestamp advances every day says the opposite of
                    // what the sentence above it says, more precisely.
                    frozenAt == null
                        ? l.notUpdating
                        : l.lastUpdated(
                            ref.watch(formatsProvider).date(frozenAt),
                          ),
                    style: mono(),
                  ),
                );
              },
            ),
          const SizedBox(height: 16),
          AccentButton(
            l.gateUnlock,
            onTap: () => openOffer(context, from: feature),
          ),
          const SizedBox(height: 4),
          Text(l.gateKeepsYourData, style: mono(size: 11, height: 1.4)),
          // The way out that is not a purchase. Export and erasure are a right,
          // not a feature (ADR 0024), and this is the only entrance to them
          // that a locked user can reach — the other one is on the build tab,
          // which is behind this gate. Quiet rather than hidden: burying it
          // would be both a dark pattern and, since 2022, an App Store
          // rejection.
          QuietButton(l.gateMyData, onTap: () => context.go(Routes.account)),
          // **The same argument, and it was missing.** `/diagnostics` is
          // deliberately ungated — the router says so, in as many words, on the
          // grounds that this is how a locked-out user produces a support
          // bundle. But its only entrance was `BuildTab`, which is behind this
          // gate: the route was ungated and unreachable at the same time, so
          // the one user the exemption was written for could not use it.
          //
          // `push`, not `go`, for the same reason the build tab pushes it: `go`
          // replaces the stack and leaves diagnostics with no way back.
          QuietButton(
            l.gateDiagnostics,
            onTap: () => context.push(Routes.diagnostics),
          ),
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
  // Re-entry: the offer was already shown this install (dismissed or capped),
  // so this is a return, not the post-reveal interstitial. Counted separately
  // so the funnel can tell first showings from second and third attempts.
  try {
    final container = ProviderScope.containerOf(context);
    if (hasSeenPaywall(container) ||
        container.read(paywallDismissCountProvider) > 0) {
      Analytics.instance.track(Event.paywallReentry, params: {'feature': from});
    }
  } catch (_) {
    // No provider scope above (tests): the gate tap above is still counted.
  }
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
