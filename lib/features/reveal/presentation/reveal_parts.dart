/// The pieces the reveal draws: the rings, the number, the verdict, and the wall.
///
/// Split from `reveal_screen.dart` so that file is the *sequence* — the timing
/// constants, the controller and the choreography — and this one is what the
/// sequence puts on screen. They change for different reasons: a timing tweak
/// is a design decision about the moment, a layout tweak is not.
library;

import 'package:flutter/material.dart';
import 'package:vantera_domain/vantera_domain.dart';
import 'package:vantera_ui/vantera_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../../../l10n/l10n_bridges.dart';
import '../../onboarding/presentation/summary_screen.dart' show Guess, GuessGap;
import 'reveal_timing.dart';

/// Public only because it crosses a file boundary now — nothing outside this
/// folder builds one.
class RevealRings extends StatelessWidget {
  const RevealRings({required this.autonomy, required this.t, super.key});

  final Autonomy autonomy;
  final double t;

  @override
  Widget build(BuildContext context) {
    final res = autonomy.res;
    final dimmed = beat(
      t,
      RevealTiming.dimStart,
      RevealTiming.dimDur,
      curve: Curves.easeOut,
    );

    // C5's other half. The verdict says "grey water, not power" — this is the
    // ring saying it at the same time. The whole group used to sit under one
    // `Opacity`, which made it impossible for a single ring to come back up, so
    // the dim is per-element now and the binding one is the only thing that
    // recovers it. Alpha only: hue still encodes the resource and dashed still
    // encodes confidence, so nothing here is load-bearing for a colour-blind
    // user that was not already carried twice over.
    final lit = beat(
      t,
      RevealTiming.verdictStart,
      RevealTiming.verdictDur,
      curve: Curves.easeOut,
    );
    double alpha(int i) =>
        (1 -
                0.72 * dimmed +
                (res[i].key == autonomy.binding.key ? 0.72 * lit : 0))
            .clamp(0.0, 1.0);

    return LayoutBuilder(
      builder: (context, c) {
        final body = Transform.scale(
          scale: 1 - 0.08 * dimmed,
          child: Column(
            children: [
              ArcGauge(
                size: 200,
                rings: [
                  for (var i = 0; i < res.length; i++)
                    (
                      radius: (92 - i * 15) * 200 / 220,
                      color: resourceColor(
                        res[i].key,
                      ).withValues(alpha: alpha(i)),
                      fraction:
                          res[i].ringFraction *
                          beat(
                            t,
                            RevealTiming.ringsStart +
                                i * RevealTiming.ringsStagger,
                            RevealTiming.ringsDur,
                            curve: const Cubic(.3, 1.35, .4, 1),
                          ),
                      dashed: isDashed(res[i].confidence),
                    ),
                ],
              ),
              const SizedBox(height: 2),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < res.length; i++) ...[
                    if (i > 0) const SizedBox(width: 16),
                    Opacity(
                      // The tag's own fade-in beat, unchanged. The spotlight rides
                      // on the colour instead, so no tag is ever dimmer than it was
                      // before — only the binding one gets brighter.
                      opacity: beat(
                        t,
                        RevealTiming.tagsStart + i * RevealTiming.tagsStagger,
                        RevealTiming.tagsDur,
                      ),
                      child: Text(
                        res[i].tag,
                        style: mono(
                          size: 11,
                          color: resourceColor(
                            res[i].key,
                          ).withValues(alpha: alpha(i)),
                          spacing: 1,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        );
        if (c.maxWidth <= 560) return body;
        return Center(child: SizedBox(width: 560, child: body));
      },
    );
  }
}

/// C4 · the number counts up. The one thing the app exists to show.
class RevealHero extends StatelessWidget {
  const RevealHero({
    required this.autonomy,
    required this.t,
    required this.formats,
    required this.guess,
    super.key,
  });

  final Autonomy autonomy;
  final double t;
  final Formats formats;

  /// What they said on the summary, or null if they never said.
  final Guess? guess;

  @override
  Widget build(BuildContext context) {
    final counted = beat(
      t,
      RevealTiming.countStart,
      RevealTiming.countDur,
      curve: Curves.easeOutQuart,
    );
    final l = L.of(context);

    return Opacity(
      opacity: beat(t, RevealTiming.dimStart, RevealTiming.heroFadeDur),
      child: Semantics(
        // The final value, always. Announcing every frame of a count-up would
        // make VoiceOver read four seconds of numbers.
        label: l.revealHeroSemantic(formats.duration(autonomy.totalHours)),
        excludeSemantics: true,
        child: Column(
          children: [
            // The guess takes the eyebrow's place rather than sitting above
            // it: one line for one line, no added height. That matters because
            // the footer below is pinned and at accessibility XXL every line
            // here is competing with an 88 pt hero for a fixed box.
            //
            // Putting it *above* the number, before the count-up starts, is the
            // whole point — the user then watches the number climb and stop
            // short of their own. A correction printed afterwards is a fact; a
            // number visibly failing to reach your guess is the feeling.
            Text(
              guess == null
                  ? l.revealYourAutonomy
                  : l.revealYouSaid(guess!.display.toUpperCase()),
              style: mono(size: 11, spacing: 3),
            ),
            const SizedBox(height: 10),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                formats.duration((autonomy.totalHours * counted).round()),
                style: monoTabular(
                  size: 88,
                  weight: FontWeight.w500,
                  color: C.accent,
                  spacing: -3.5,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// C5 · which resource binds, and the line that makes it land.
class RevealVerdict extends StatelessWidget {
  const RevealVerdict({
    required this.autonomy,
    required this.t,
    required this.gap,
    super.key,
  });

  final Autonomy autonomy;
  final double t;

  /// How far the guess was out, or null when they were close enough that
  /// saying so would be noise. Rides the verdict's existing beat rather than
  /// getting one of its own.
  final GuessGap? gap;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final (c1, c2) = verdictText(l, autonomy);
    return Opacity(
      opacity: beat(
        t,
        RevealTiming.verdictStart,
        RevealTiming.verdictDur,
        curve: Curves.easeOut,
      ),
      child: Column(
        children: [
          if (gap case final g?) ...[
            Text(
              // Four flat keys rather than one ICU message with two nested
              // selects: "at least" and less/more are grammatical, not
              // substitutable, and a translator needs the whole sentence.
              switch ((g.atLeast, g.over)) {
                (true, true) => l.revealGapAtLeastLess(g.delta),
                (true, false) => l.revealGapAtLeastMore(g.delta),
                (false, true) => l.revealGapLess(g.delta),
                (false, false) => l.revealGapMore(g.delta),
              },
              style: sans(size: 15, color: C.dim),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 10),
          ],
          Text(
            c1,
            style: sans(size: 20, weight: FontWeight.w600),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          Text(
            c2,
            style: sans(color: C.muted),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

/// The wall behind the number, and what sits behind the wall.
///
/// Second half of the payoff: names the single binding constraint and the
/// runner-up payoff, on its own beat overlapping the verdict fade. The screen
/// renders [line] via `revealWallLine`, which is null when no honest wall
/// exists (close call, unbounded field, tied runner-up) — and then this is a
/// shrink, not an empty sentence.
class RevealWall extends StatelessWidget {
  const RevealWall({required this.line, required this.t, super.key});

  final String? line;
  final double t;

  @override
  Widget build(BuildContext context) {
    final text = line;
    if (text == null) return const SizedBox.shrink();
    return Opacity(
      opacity: beat(
        t,
        RevealTiming.wallStart,
        RevealTiming.wallDur,
        curve: Curves.easeOut,
      ),
      child: Padding(
        padding: const EdgeInsets.only(top: 14),
        child: Text(
          text,
          style: sans(size: 16, weight: FontWeight.w500, height: 1.4),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}
