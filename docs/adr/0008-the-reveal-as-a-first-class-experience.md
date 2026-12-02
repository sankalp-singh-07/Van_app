# 8. The reveal as a first-class experience

Date: 2026-08-09

## Status

Accepted.

## Context

The 4,150 ms reveal is the emotional centre of the product: it is the moment
the user finds out what their van can actually do, and it is the thing they
describe to other people. It was one `AnimationController` with hand-tuned
offsets, and it was *good* — the requirement for P8 was to keep it exactly that
good while making it survive the things that happen to a real screen on a real
phone.

Five of those things had no handling at all: reduce-motion painted one frame of
the empty state before jumping; backgrounding the app mid-sequence left a
half-drawn composition on return; the hero number was read from a live provider,
so a model change mid-count would retarget the animation; there was no non-visual
accent at the moment the number lands; and nothing anywhere proved the timing
had not drifted.

## Decision

### The timing is a specification, and it is pinned

`RevealTiming` was already extracted. `test/reveal_timing_test.dart` now asserts
every constant by value, plus three structural invariants — every beat finishes
inside the sequence, the number lands before the verdict explains it, and no
frame of the count ever shows a number larger than the real one.

A change that alters the choreography now fails a test with the old value in the
message. That is the point: the timing may be changed, but only deliberately.

### The model is snapshotted, not watched

`_RevealScreenState` reads `autonomyProvider` **once**, into a `late final`. It
does not watch it.

An animation that counts towards a moving target arrives at a different number
from the one it was counting to. The cases are real: a forecast refresh landing
mid-sequence, or the user walking back from the summary, editing a tank, and
continuing. Re-entering the screen builds a new `State` and takes a new
snapshot, which is exactly the behaviour the summary edit path wants — so the
snapshot handles both cases with no branch.

### Reduce-motion is read before the first frame

From `WidgetsBinding.instance.accessibilityFeatures`, in `initState`, not from a
post-frame callback. It is the same platform value `MediaQuery.disableAnimations`
exposes — Android's `TRANSITION_ANIMATION_SCALE == 0`, iOS's
`UIAccessibilityIsReduceMotionEnabled` — but reading it a frame earlier is the
difference between "the number is simply there" and a flash of the empty state
followed by a jump, which is the exact layout shift the setting exists to
prevent.

The golden test asserts something stronger: the reduce-motion final frame is
compared against **the same baseline image** as the animated one. Reduce motion
removes the animation, not the design.

### Backgrounding skips to the end rather than resuming or replaying

`AppLifecycleListener` stops the controller on hide/pause and completes it on
return. Resuming a half-drawn choreography reads as a broken screen; replaying
it makes someone who switched apps for four seconds wait another four. Neither
is the experience. The number is the point, so the number is what they come back
to.

### The accent is a system sound and a system haptic

`HapticFeedback.mediumImpact()` and `SystemSound.play(SystemSoundType.click)`,
fired once, on the beat where the count lands — not at the end of the sequence.

Both respect the OS on both platforms with no permission and no setting of our
own: haptics are a no-op when system haptics are off, and a system sound routes
through the ringer channel, so it is silent in silent mode. A bundled audio
asset through an audio session would play at full volume in a quiet campsite at
2am, and no settings screen of ours would undo the first time it did.

### The number is computed on the UI thread, because it is cheap

P8 said measure first and isolate only if measurement demands it. It was
measured: `computeAutonomy` is pure arithmetic over four resources and runs
roughly two orders of magnitude inside a 60 fps frame budget. It is also
memoised in a Riverpod provider, so it runs once per model change rather than
once per frame.

`test/reveal_timing_test.dart` asserts it stays under 5% of a frame budget. An
isolate would add a message hop and a serialisation boundary to save nothing.
The assertion is there to catch somebody putting a database read or a fold over
the whole log inside the model — at which point the right answer is the isolate,
not a relaxed budget, and the failure message says so.

### Jank is measured on hardware, in CI

A widget test cannot measure jank: `flutter test` renders into a fake clock with
no raster thread, so every frame is free and a jank assertion would pass on a
screen that visibly stutters. `integration_test/reveal_jank_test.dart` runs
under `flutter drive --profile` against an API 26 x86_64 emulator — deliberately
the slowest thing CI will run — and the budget is asserted host-side in
`test_driver/integration_test.dart`, because that is where the timeline arrives.

The budget is 16.667 ms at the **90th percentile** of both build and raster, not
at the maximum. The first frame after a route push carries shader warm-up and
one-off allocation that no tuning removes; asserting on the max would produce a
flaky test that gets disabled within a month, which is worse than no test.

## Consequences

The reveal's rings are now dashed while a resource's rate is still estimated and
solid once it is measured (State Rule 2, see ADR 0009). This is a visible change
to the composition on a first run, when every resource is estimated — it is the
intended behaviour, and the golden baseline was regenerated to match.

`integration_test` and a `test_driver/` entry point are now part of the project.
The jank job needs KVM on the runner; without it the emulator falls back to
software rendering and misses the budget for reasons unrelated to our code.

The emulator runner's `disable-animations` is explicitly set to `false`. Its
default is `true`, which would set the animation scale to zero, trigger the
reduce-motion path, and measure a screen with no animation on it at all.
