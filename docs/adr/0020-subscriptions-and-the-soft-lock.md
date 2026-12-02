# 20. Subscriptions: RevenueCat, one entitlement, and a soft lock that means it

Date: 2026-08-09

## Status

Accepted, **except for the soft lock, which ADR 0024 supersedes.** The gate is
now hard: `EntitlementState.none` is locked, the card-free free run is gone,
and every feature outside the reveal and the screens in front of the offer is
withheld rather than dimmed. That was a deliberate reversal by the product
owner, not an erosion of the kind this file predicts below — read 0024 before
concluding the code has drifted from this document.

Everything else here stands and is more load-bearing than before: RevenueCat,
one entitlement, one decision function, local evaluation against a cache, the
30-day billing grace and the 90-day cache grace, prices from the store, and
the store's answer on trial eligibility. In particular the two graces must not
be trimmed — 0024 says why at length.

Implements P23 and the client half of P24. Depends on ADR 0018 (accounts) and
ADR 0016 (notifications, for the `E1`–`E5` lifecycle).

## Context

Billing is the part of an app users never forgive being wrong, and the ways it
goes wrong are well known: entitlement computed in six places that disagree, a
cancellation treated as an expiry, a restore that silently does nothing, a
price hard-coded in dollars, and a paywall that locks a paying customer out
because their phone could not reach a server.

The design board is unusually specific about the last one. `E5` is a **soft
lock**: the number freezes and dims to 40 %, the model and every log stay on
the device, no wall, no wipe, one clear restart path. That is the single most
important product decision in P23 and the one most likely to erode into a hard
paywall by a series of individually reasonable commits.

Two questions therefore had to be settled in code and not in a document.

**Where entitlement is decided.** If any screen can ask the store, then
entitlement is whatever the network says at that moment, and the answer in a
Pyrenean valley is "no".

**What locking is allowed to touch.** If the lock can hide a row, then "your
data is still here" is a claim rather than a property.

## Decision

**RevenueCat**, not hand-rolled StoreKit 2 + Play Billing.

Cross-platform entitlement state, restore, and server-side receipt validation
are exactly where hand-rolled billing leaks revenue and strands paying users,
and none of the three is a place this project wants to be the one finding the
edge cases. The cost is a dependency in the purchase path and a per-revenue
fee; the alternative is two platform integrations plus a receipt validator,
each of which is a subsystem.

**One entitlement, five states, one decision function.** `Entitlement.unlocked`
in `vantera_domain` is the only thing in the app that decides access, and it is
a pure function of a cached row and a clock. It lives in the domain package
precisely so that it cannot reach a network even by accident.

**Entitlement is evaluated locally against a cache, always.** The store is
asked opportunistically — on a pull-to-refresh, after a purchase — and a store
that cannot be reached leaves the cache exactly as it was. Two documented
graces make that safe:

* **billing retry: 30 days** past `expiresAt` when the store said it would
  renew, or reported a billing issue directly;
* **cache staleness: 90 days**, after which the cache is "we do not know"
  rather than "no" — a month off-grid is a normal trip in this market, and
  anything shorter locks out exactly the user who is furthest from a card
  reader.

Ambiguity resolves in the user's favour. Wrongly granting access for a few days
is a rounding error; wrongly denying it is a person in a field who paid.

**The soft lock is two inputs and one rule.** `lockedProvider` is true when the
cached entitlement says the paid period is over, or the user just tapped "not
now". Nothing else may lock the app, and locking writes nothing — it dims a
number. `test/entitlement_test.dart` asserts that a refund revokes access and
leaves all twelve log rows, the profile, and the recomputed level untouched.

**The dismissal is session-scoped and not persisted.** A "not now" that
survives a relaunch is a wall wearing a different hat.

**Prices come from the store, never from a constant.** Both stores' policy
requires the price the user will actually be charged, which is a different
number in every country, and the design's `$59.99` survives only as a
placeholder shape while the offering loads. The "cheaper annually" line is
shown only when the store provides a per-month figure — a saving computed from
two localised price *strings* is a currency bug waiting to happen. The
auto-renew disclosure sits directly above the purchase button.

**Trial eligibility is the store's answer, not ours.** It is decided per Apple
ID / Google account across every app the developer ships, so a local guess
offers a free week the store then refuses at the till. `trialConsumed` is
sticky locally in the one direction that is safe.

**The `D1`–`D3` variants differ only in one sentence.** Same offer, same price,
same soft lock. Assignment is deterministic from the anonymous id, so a user
who dismisses `D2` and returns to `D1` cannot learn they are being tested.

## Consequences

The entitlement decision is one function with fifteen tests, and the store
matrix — purchase, cancel, expire, refund, upgrade, downgrade, billing retry,
restore on a new device, restore after reinstall, family sharing — runs against
`FakeBilling` on every commit. That fake exists because no CI runner can drive
an App Store sandbox, and the app's *reaction* to each state is the half that
regresses silently.

The sandbox matrix on real devices remains a release gate on both platforms,
and so does legal review of the auto-renew disclosure, terms placement, price
display and cancellation instructions against App Store policy, Play policy
and EU consumer law. Neither is something a test can assert; both are in
`docs/qa/`.

`billingProvider` defaults to the **fake** store, not RevenueCat. There are no
products in App Store Connect or Play Console yet and no API keys, and a
placeholder key in a production build fails at the worst possible moment.
Swapping in `RevenueCatBilling` is a one-line override in `bootstrap` once the
keys exist; everything downstream of the port is already the real thing.

The server keeps its own copy of entitlement (`subscriptions`), fed by
idempotent, order-guarded webhooks. It exists so a refund reaches the app
without the app asking, and so revenue can be counted — it is never the
authority over access. Webhooks are at-least-once, which also means
occasionally never, so `reconcile` exists to correct a row against RevenueCat's
own view; scheduling it periodically is the obvious next step and is not wired
to a cron yet.
