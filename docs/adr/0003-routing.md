# 3. go_router, with the onboarding arc guarded rather than un-navigable

- **Status:** Accepted
- **Date:** 2026-08-08

## Context

The prototype had **no navigator at all**. Screens were swapped inside an
`AnimatedSwitcher` keyed by a `Screen` enum, and the only `Navigator` call in
the entire repository closed the quick-log bottom sheet.

That achieved one real product requirement by construction: **the onboarding
arc has no back button.** You cannot go back from the reveal to the rig picker,
because there is no stack to pop.

It also made three things impossible:

- Deep links. `vantera://log` and `vantera://service/<id>` have nowhere to land.
- State restoration. Android kills the process; the user returns to a cold open
  having lost their answers.
- Testing a screen in isolation, or linking to one from a notification — which
  P5 ("the number lives outside the app") requires.

## Decision

Use **go_router** with a flat route table, one route per screen.

**The no-back-button behaviour becomes explicit rather than accidental.** Arc
transitions use `context.go`, which replaces the location rather than pushing,
so there is no back entry to pop. `Routes.arc` names the set of routes that
form the linear arc, so a guard can reason about it rather than relying on the
absence of a navigator.

**Transitions are preserved exactly.** The old `AnimatedSwitcher` used a 240 ms
fade with a 12‰ upward slide on `Curves.easeOut`. The router's
`CustomTransitionPage` reproduces that, because `test/flow_test.dart` depends on
`pumpAndSettle` terminating and the arc looking unchanged.

**Deep links get per-flavor URL schemes** — `vantera://`, `vanteradev://`,
`vanterastaging://` — injected as a manifest placeholder on Android and a build
setting on iOS. Without this, three installs on one device fight over the same
scheme and the OS picks arbitrarily.

**The quick-log sheet is not a route.** It is a modal over home. `vantera://log`
routes to home with `openLogOnEntry: true` rather than making the sheet a
destination, so there is never a state where the sheet exists without a screen
behind it.

`restorationScopeId` is set on both the app and the router so route state
survives process death.

## Consequences

- Every screen is reachable directly, which `test/router_test.dart` asserts for
  the whole arc plus both deep links.
- The router is constructed once in a `State` field. A `GoRouter` rebuilt on
  every frame loses its history — an easy and silent mistake.
- `vantera://service/<id>` is routable but the service detail screen (G3) does
  not exist yet, so it lands on home and says so. A deep link that resolves to
  nothing is worse than one that reports honestly.
- Adding a screen now means adding a route, which is a slightly larger step
  than adding an enum case. That is the intended trade: routes are addressable.

## Rejected

- **Keeping the `AnimatedSwitcher`.** No deep links, no restoration, and the
  no-back property is invisible to anyone reading the code.
- **Nested/`ShellRoute` navigation for the tab bar.** Only HOME and LOG do
  anything today; the other three tabs report that they are not built. A shell
  would be scaffolding for tabs that do not exist yet.
- **`Navigator` 1.0 with named routes.** No typed parameters, and deep-link
  handling would be hand-rolled.
