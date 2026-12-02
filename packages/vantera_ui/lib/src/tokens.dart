import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Design tokens lifted from `design/VANTERA Screen Board.dc.html`.
abstract class C {
  static const bg = Color(0xFF0B0D0E);
  static const revealBg = Color(0xFF070809);
  static const panel = Color(0xFF14171A);
  static const sunken = Color(0xFF0A0C0D);
  static const border = Color(0xFF232729);
  static const borderLit = Color(0xFF2E3437);
  static const borderFaint = Color(0xFF1B1F21);
  static const track = Color(0xFF181C1E);

  static const text = Color(0xFFF2F4F3);
  static const muted = Color(0xFF9BA3A5);

  /// P25 · lifted from the design's `#5F686B`, which measures 3.41:1 on [bg]
  /// and 3.15:1 on [panel] — below the 4.5:1 WCAG 2.2 AA floor for normal
  /// text, and this token is used almost exclusively for 10–12 px mono
  /// eyebrows and captions. `#7A8488` is the nearest value on the same hue
  /// that clears 4.5:1 against every surface it is drawn on (5.09 on [bg],
  /// 4.70 on [panel], 5.12 on [sunken]).
  ///
  /// `test/contrast_test.dart` is the gate. Darkening this back towards the
  /// design value fails the build with the measured number.
  static const dim = Color(0xFF7A8488);

  static const accent = Color(0xFFE4FF54);

  /// The hero number while the app is soft-locked.
  ///
  /// An **opaque** token, not [accent] under an `AnimatedOpacity`. The old
  /// version dimmed to 40 % opacity, which composites to roughly `#5D6725` on
  /// [bg] — under 3:1, so below AA even at the hero's 68 px — and which
  /// `contrastRatio` cannot measure at all, because it asserts both colours are
  /// opaque and a translucent foreground has no single ratio. The one screen
  /// the contrast gate could not see was the one a lapsed subscriber is asked
  /// to read and act on.
  ///
  /// This is the accent desaturated and darkened to read as "frozen" while
  /// still clearing 4.5:1 against [bg] — measured, and gated, like every other
  /// pair. `test/contrast_test.dart` fails the build if it drifts.
  static const accentDim = Color(0xFF9AA83A);
  static const water = Color(0xFF4CC9E8);
  static const grey = Color(0xFF8A7FA8);
  static const power = accent;
  static const lpg = Color(0xFFFF9E4A);
  static const ok = Color(0xFF4ADE80);

  /// Destructive actions. `#F87171` clears 4.5:1 against [bg] (dark) — gated
  /// in `test/stream_d_test.dart` like [dim] and [accentDim]. Do not darken
  /// towards the design red without re-measuring.
  ///
  /// Usage (no paywall redesign — example only):
  /// ```dart
  /// showDialog(
  ///   context: context,
  ///   builder: (context) => AlertDialog.adaptive(
  ///     title: Text(l.discardTitle),
  ///     actions: [
  ///       TextButton(onPressed: pop, child: Text(l.cancel)),
  ///       TextButton(
  ///         onPressed: confirm,
  ///         child: Text(l.discard, style: TextStyle(color: C.danger)),
  ///       ),
  ///     ],
  ///   ),
  /// );
  /// ```
  static const danger = Color(0xFFF87171);

  static const systemUiOverlayStyle = SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    statusBarBrightness: Brightness.dark,
    systemNavigationBarColor: bg,
    systemNavigationBarIconBrightness: Brightness.light,
  );
}

/// [C.systemUiOverlayStyle] is the dark-only default. This returns the right
/// chrome for the platform brightness without building a full light theme
/// (out of scope): dark keeps the existing style, light keeps dark surfaces
/// (documented) but flips icon brightness so the status bar stays legible.
SystemUiOverlayStyle systemUiOverlayFor(Brightness brightness) =>
    brightness == Brightness.light
        ? const SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness: Brightness.dark,
            statusBarBrightness: Brightness.light,
            systemNavigationBarColor: C.bg,
            systemNavigationBarIconBrightness: Brightness.light,
          )
        : C.systemUiOverlayStyle;

/// Colour for a `Resource.key`.
///
/// The domain model deliberately carries no colour — this is the mapping that
/// replaced it, and the reason `vantera_domain` needs no Flutter SDK.
/// An unrecognised key gets the neutral, not propane's orange. The old default
/// meant a typo or a newly-added resource rendered as a *specific, wrong*
/// resource — which reads as confidently mislabelled rather than as unknown,
/// and is the harder failure to notice in review.
Color resourceColor(String key) => switch (key) {
  'water' => C.water,
  'grey' => C.grey,
  'power' => C.power,
  'propane' => C.lpg,
  _ => C.muted,
};
