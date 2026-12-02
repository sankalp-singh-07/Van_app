# 7. Onboarding is persisted as it happens, not on completion

- **Status:** Accepted
- **Date:** 2026-08-09
- **Supersedes:** part of [ADR 0004](0004-offline-first-persistence.md)

## Context

ADR 0004 established that the UI reads from the database, never from the
network. Onboarding was the one deliberate exception: `VanState` lived in a
Riverpod notifier and was written once, on completion, on the reasoning that
eleven slider drags should not become eleven writes and eleven outbox rows for
a session the user might abandon.

That reasoning was sound about the *outbox* and wrong about the *failure case*.
A user killed by the OS at step 3 — which on a mid-range Android backgrounded
for a minute is routine, not an edge case — came back to a blank first screen.
P7 makes "kill the app at step 3, relaunch, resume at step 3 with answers
intact" an acceptance criterion, and no amount of in-memory state satisfies it.

Two other P7 requirements need somewhere to put an answer that did not exist:
back navigation *within* onboarding needs to know which step you are on, and the
location primer needs somewhere to record a latitude.

## Decision

The onboarding draft is written to the existing `van_profiles` row on every
change, and the row grows three nullable columns (schema v2):
`onboarding_step`, `latitude`, `longitude`.

- **`onboarding_step` holds a route path, not a step number.** The router
  already owns the ordering; a number would silently point at the wrong screen
  the first time a step is inserted. An unrecognised value falls back to the
  cold open rather than stranding a downgraded user on a route that no longer
  exists.
- **Draft writes enqueue nothing.** `ProfileRepo.saveDraft` upserts the row and
  stops. Only `ProfileRepo.save`, at completion, writes an outbox row — so the
  original concern about syncing a half-answered profile survives intact.
- **Writes are coalesced on a 400 ms debounce, and flushed on `AppLifecycleState.paused`.**
  A slider drag emits ~60 changes a second; a background event is the last
  moment before the OS may kill the process. Together those bound the loss
  window to nothing a user can perceive.
- **Latitude and longitude are never put in the sync payload.** The location
  primer promises "your position never leaves the phone", and a payload is
  exactly how that promise gets broken by accident. A future feature that needs
  position server-side needs its own consent, not this one.
- **`appDbProvider` gains a nullable sibling, `maybeAppDbProvider`.** Onboarding
  legitimately runs without a database (every widget test does). Riverpod 3
  wraps a thrown provider error in a `ProviderException` it does not export, so
  "read it and catch the failure" is not a seam a caller can build on. The
  throwing provider stays for the many callers that genuinely cannot work
  without a database.

## Consequences

**Good.** Process death at any step resumes exactly, proved by a test that
discards the entire widget tree and rebuilds from disk alone. Back navigation
and the editable summary become straightforward, because "where am I" is a
persisted fact rather than navigator state. The reveal can be re-entered from
the summary without special-casing.

**Bad.** The profile row now has two meanings — "a finished profile" and "a
draft" — distinguished by one nullable column. Anything that reads the profile
must decide which it wants; `readDraft` returns both halves so the choice is
explicit at the call site rather than implied.

**Bad.** A user who abandons onboarding leaves a partial row on disk forever.
It is a single row, it is overwritten by the next attempt, and it is what makes
the resume work — but a "start over" affordance in settings will eventually
need to clear it deliberately.

## Rejected

**`shared_preferences` for the draft.** Avoids a migration entirely, and was
tempting for that reason. Rejected because it creates a second source of truth
for `VanState`: two stores that can disagree, with no transaction spanning
them, for data that ends up in the same row anyway.

**A JSON blob column.** Same objection ADR 0004 already recorded for the
profile table: the migration verifier can only check what it can see, and every
future change becomes a hand-rolled JSON migration.

**Writing only on step transitions.** Cheaper, and covers the acceptance
criterion as literally written. Rejected because it loses everything the user
did *on* the step they were killed on, which is the answer they most recently
cared about.
