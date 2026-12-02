# 11. Defer BLE sensor integration (P12b)

Date: 2026-08-09
Review by: 2027-02-09, or the first release after launch that has 1,000 paying
users — whichever comes first.
Owner: the maintainer of `packages/vantera_domain` at the review date.

## Status

Deferred, with trigger conditions. Not "someday".

## Context

An earlier version of P12 integrated Victron Instant Readout and Mopeka BLE
sensors. That bought high precision for the minority of users who own that
hardware, at the cost of a procurement dependency, a multi-week
background-BLE battery fight, and an acceptance criterion that cannot be met
without devices in a hand.

It also solved the wrong problem. P5's estimator converges on observation
*count*. A shunt makes each observation better; it does not make there be more
of them.

## Decision

Ship the observation pipeline (ADR 0010). Do not ship BLE.

Ship P12b when **both** conditions hold — not one, and not "it feels like time":

1. **Demand is evidenced.** Post-launch data shows a meaningful share of paying
   users own Victron or Mopeka equipment *and* have asked for it. Not inferred
   from forum enthusiasm; measured from the app's own users.
2. **Coverage is available without buying it.** There are beta users with that
   hardware willing to run a hidden raw-dump developer mode and send captures.
   Recorded advertisements from twenty users' real devices are worth more than
   one shunt bought off the internet, because the long tail of this protocol is
   firmware variants, not the happy path.

## The seam that exists today

- `ObservationSource` (`packages/vantera_domain/lib/src/observation.dart`) —
  a documented, versioned function type. A BLE adapter supplies one and touches
  nothing else. The estimator's input type does not change, so neither does the
  estimator.
- `Observation.origin` already has a `sensor` case, and `LogSource.sensor`
  already exists in the schema. Confidence weighting is already in the filter,
  so a sensor reading gets its weight from data rather than from a new branch.

## What was NOT built, and why

**The Victron Instant Readout parser.** P12 asked for a pure-Dart AES-CTR
decrypt plus per-device byte mapping in `vantera_domain`, tested against
recorded advertisement hex / key / expected-value fixtures.

The parser is a day's work. The *fixtures* are the deliverable, and they cannot
be written — only harvested. A parser tested against expected values that were
derived from the same reading of the protocol that produced the parser proves
nothing: it would pass, ship, and be wrong, which is worse than not existing.
The preamble's rule applies to test fixtures exactly as it applies to the UI —
never invent a number.

So the day of work is deferred to the day the captures arrive, which is
condition 2 above. When it is written:

- Record the licence of anything borrowed from an open-source implementation,
  in the source file, before borrowing it.
- Fixtures are recorded hex, real keys, and values read off the device's own
  display at capture time.
- `dart test` on `vantera_domain` alone must pass, with no BLE dependency
  anywhere in that package's graph.

## Consequences

- Users with a SmartShunt get no benefit from it today. They are told nothing
  about it, because promising it is how a deferral becomes a broken promise.
- If neither trigger condition is met by the review date, the honest outcome is
  to close this ADR as "not doing", not to roll the date forward. Someone has to
  make that call out loud; that is what the owner line is for.
