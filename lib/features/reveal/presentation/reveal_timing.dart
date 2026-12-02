/// When each part of the reveal happens.
///
/// Its own file because both halves of the reveal need it — the controller that
/// drives the sequence and the widgets it drives — and because these numbers
/// are the design's, pinned by `test/reveal_timing_test.dart`. This is the
/// emotional centre of the product and it is not allowed to drift by 50 ms
/// because somebody was tuning a different screen.
library;

import 'dart:async';

import 'package:flutter/animation.dart';
import 'package:flutter/services.dart';

/// The reveal choreography, in milliseconds from the start of the sequence.
///
/// These were scattered as literals through the old build method. They are the
/// design's timing (C1–C6 on the Screen Board), not incidental numbers, and
/// `test/reveal_timing_test.dart` pins every one of them — this is the emotional
/// centre of the product and it is not allowed to drift by 50 ms because
/// somebody was tuning a different screen.
abstract final class RevealTiming {
  /// `total` is an int because it sizes a [Duration]; the rest are doubles
  /// because they feed the interpolation maths directly.
  static const total = 4600;

  static const ringsStart = 120.0;
  static const ringsStagger = 180.0;
  static const ringsDur = 900.0;

  static const tagsStart = 400.0;
  static const tagsStagger = 180.0;
  static const tagsDur = 500.0;

  static const dimStart = 1750.0;
  static const dimDur = 700.0;
  static const heroFadeDur = 350.0;

  static const countStart = 2050.0;
  static const countDur = 1100.0;

  static const verdictStart = 3150.0;
  static const verdictDur = 900.0;

  /// The wall beat: which single constraint binds, and what sits behind it.
  /// Overlaps the verdict fade by half its length, so the payoff reads as one
  /// continuous sentence rather than two announcements — and the sequence
  /// grows by 450 ms, not 900.
  static const wallStart = 3600.0;
  static const wallDur = 900.0;

  /// When the number stops moving. The haptic and the audio accent land here,
  /// on the beat, not at the end of the sequence.
  static const countLands = countStart + countDur;
}

/// The number landing, in the two channels that are not sight.
///
/// Both respect the OS on both platforms without a permission or a setting of
/// our own: [HapticFeedback] is a no-op when system haptics are off or the
/// device is in a mode that suppresses them, and [SystemSound] routes through
/// the ringer channel, so it is silent in silent mode. That is the entire
/// reason this is a system sound rather than a bundled audio asset played
/// through an audio session — a media-channel clip would play at full volume
/// in a quiet campsite at 2am, and no amount of our own settings UI would
/// undo the first time it did.
void playAccent() {
  unawaited(HapticFeedback.mediumImpact());
  unawaited(SystemSound.play(SystemSoundType.click));
}

/// Progress of one beat at elapsed time [t], clamped to 0..1.
double beat(
  double t,
  double start,
  double dur, {
  Curve curve = Curves.linear,
}) => curve.transform(((t - start) / dur).clamp(0.0, 1.0));

/// 06 · the reveal.
///
/// Stays a StatefulWidget on purpose: this is widget-local animation driven by
/// a vsync ticker, not application state. Riverpod owns the model; the
/// controller owns the clock.
