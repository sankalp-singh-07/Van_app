/// The four State Rules, as widgets.
///
/// They are here rather than in a screen because the rules are a product
/// promise, not a layout: *offline is quiet*, *learning is visible*, *an error
/// says what is still known*, and *cached data renders instantly*. Written once
/// each, they cannot drift apart across the screens that apply them.
///
/// The fourth rule has no widget on purpose. "Instant from cache" is a property
/// of reading the database synchronously before the first frame — a spinner
/// widget would be the exact thing it forbids.
library;

import 'package:flutter/material.dart';
import 'package:vantera_domain/vantera_domain.dart';

import 'tokens.dart';
import 'type.dart';
import 'widgets.dart';

/// Rule 1 · offline is a state, not a failure.
///
/// A pill, never a banner and never a dialog: the app works offline by design,
/// so saying so must cost the user no attention. [detail] carries the reassuring
/// half ("MAPS CACHED") when there is one.
class OfflinePill extends StatelessWidget {
  const OfflinePill({
    this.online = false,
    this.detail,
    // English defaults keep this package standalone (tests, gallery);
    // the app passes l.pillOnline/l.pillOffline so the words sit in the ARB.
    this.onlineLabel = 'ONLINE',
    this.offlineLabel = 'OFFLINE',
    super.key,
  });

  final bool online;

  /// Appended after a separator. Keep it short — this pill shrinks to fit.
  final String? detail;

  /// The two words the pill can say, supplied by the app so they sit in the
  /// ARB with the rest of the dashboard's copy. The bullet is punctuation and
  /// stays here; the English defaults keep this package standalone.
  final String onlineLabel;
  final String offlineLabel;

  @override
  Widget build(BuildContext context) {
    // Upper-cased here so ARB holds natural case.
    // Note Turkish i: no tr locale supported, Unicode mapping safe.
    final word = (online ? onlineLabel : offlineLabel).toUpperCase();
    final text = ['● $word', ?detail].join(' · ');

    // No `FittedBox`. It was `BoxFit.scaleDown`, which shrinks the glyphs back
    // to their design size the moment the user's text-scale setting makes them
    // bigger — so someone who enlarged their text got the same 10 px pill, or
    // a smaller one, which is the opposite of what they asked the OS for.
    // Overflow is handled by letting the text wrap and ellipsise instead: the
    // pill is already inside a `Flexible` at every call site, and the semantic
    // label carries the full string regardless.
    return Semantics(
      label: online ? onlineLabel : '$offlineLabel. ${detail ?? ''}'.trim(),
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: C.border),
        ),
        child: Text(
          text,
          style: mono(size: 10, spacing: 1),
          // Two lines, not one: at a 200 % text scaler a single line
          // truncates the state word itself. The semantic label still
          // carries the full string regardless.
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.right,
        ),
      ),
    );
  }
}

/// Rule 3 · an error states what *is* known.
///
/// [known] is not optional and not nullable. A card that only says what broke
/// is the failure mode this widget exists to make impossible to ship: the user
/// does not care that the solar endpoint timed out, they care that the number
/// above is still usable and why.
class InlineErrorCard extends StatelessWidget {
  const InlineErrorCard({
    required this.what,
    required this.known,
    this.onRetry,
    this.retryLabel = 'Retry',
    super.key,
  });

  /// What is unavailable. "Solar forecast unavailable."
  final String what;

  /// What the app is using instead. "Using Tuesday's yield."
  final String known;

  final VoidCallback? onRetry;

  /// The retry button's word, supplied by the app. English default for the
  /// same reason [OfflinePill]'s is.
  final String retryLabel;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: C.sunken,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: C.border),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text.rich(
                TextSpan(
                  style: sans(size: 13, color: C.muted, height: 1.45),
                  children: [
                    TextSpan(text: '$what ', style: sans(size: 13)),
                    TextSpan(text: known),
                  ],
                ),
              ),
            ),
            if (onRetry != null) ...[
              const SizedBox(width: 4),
              // A real control: labelled as a button, focusable, and 48 dp. It
              // was a padding-free `GestureDetector` around bare `Text`, so a
              // screen reader read "Retry" as part of the message rather than as
              // something to do, and the hit area was the 13 px line box. This
              // card is shared by home, the forecast and the resource screens.
              TextLink(
                retryLabel,
                onTap: onRetry!,
                style: sans(size: 13, weight: FontWeight.w600, color: C.accent),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Rule 2 · the app says how much it knows.
///
/// One sentence per confidence level, in the user's words rather than the
/// estimator's. Used as the gauge caption and the detail-screen subtitle so the
/// dashed ring is never the only signal — a dash is invisible to a screen
/// reader and to anyone in bright sun.
String confidenceLabel(Confidence c) => switch (c) {
  Confidence.estimated => 'estimated from your setup',
  Confidence.learning => 'learning from your logs',
  Confidence.measured => 'measured from your logs',
};

/// Whether this confidence draws a dashed gauge. Solid means measured, and
/// nothing else may draw solid.
bool isDashed(Confidence c) => c != Confidence.measured;
