# 2. Riverpod for state management, without code generation

- **Status:** Accepted
- **Date:** 2026-08-08

## Context

All ten screens lived as private methods on a single 1,091-line
`_OnboardingFlowState`. Every piece of application state — the van profile, the
current screen, the log counter, the paywall lock, the selected plan — was a
mutable field on that one object, mutated through `setState`.

That has three concrete costs, not just aesthetic ones:

1. **Nothing is independently testable.** To test the paywall you must first
   walk the entire onboarding arc, because the state it reads only exists
   inside that widget.
2. **The model recomputed on every frame.** `Autonomy get m => computeAutonomy(v)`
   was read during `build`, and the reveal runs a 4.15-second animation at 60fps.
   The entire autonomy model — four resources, a reduce, string formatting —
   was recomputed roughly 250 times per reveal, for a value that changes only
   when the user edits their profile.
3. **Ten engineers cannot work in one file.** Every feature branch collides.

P3 adds an offline-first database whose reads are streams, and the product has
four documented State Rules — loading, error, offline, learning — that map onto
`AsyncValue`.

## Decision

Use **Riverpod 3** (`flutter_riverpod`) for application state and dependency
injection. Screens become `ConsumerWidget`; `setState` is removed from every
screen.

Derived state is a derived provider: `autonomyProvider` watches
`vanStateProvider` and recomputes only when the profile actually changes,
which fixes the per-frame recomputation above.

**We do not use code generation.** `riverpod_generator` does not yet support
`riverpod_annotation` 4.x, and pinning back to 4.0.3 conflicts with the
`flutter_test` version pulled in by the Flutter 3.44 SDK. This was verified,
not assumed — `flutter pub add` fails to resolve. Providers are therefore
declared by hand, which for this app is six declarations of about six lines
each. Revisit when the generator catches up; the migration is mechanical.

`custom_lint` / `riverpod_lint` are also excluded for the same resolution
conflict.

**Widget-local animation stays in `StatefulWidget`.** The reveal owns an
`AnimationController` with a vsync ticker. That is not application state and
does not belong in a provider. Riverpod owns the model; the controller owns
the clock.

**Onboarding answers stay in memory** during the wizard and are persisted once
on completion — not written on every slider drag. See ADR 0004 when P3 lands.

## Consequences

- Providers are hand-written, so a typo in a provider type is a compile error
  rather than a generator error. Slightly more boilerplate, no build step.
- `VanState` had to become immutable with `copyWith` and value equality — it
  was 12 mutable public fields with no constructor. This also made it a
  legitimate map/set key and comparable in tests.
- Tests can construct any screen at any state without walking the arc.
- One risk accepted: without `riverpod_lint`, mistakes like reading a provider
  inside `build` without watching it are not caught automatically. Code review
  covers it until the lint package is usable.

## Rejected

- **`setState` as-is.** Does not survive the file being split, which is the
  point of the exercise.
- **`provider`.** Works, but has no compile-time safety for provider types and
  no equivalent of `AsyncValue`, which P3 onwards needs.
- **BLoC.** More ceremony per feature than this app's state warrants; the state
  here is a handful of scalars and one derived value.
