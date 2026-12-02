# 24. The gate is hard, and the data stays free

Date: 2026-08-15

## Status

Accepted. **Supersedes the soft-lock half of ADR 0020** and reverses the P23
deliverable that reads "do not let it degrade into a hard paywall". Everything
else in 0020 — RevenueCat, one entitlement, local evaluation, the two graces,
prices from the store, the store's answer on trial eligibility — stands
unchanged and is if anything more load-bearing than before.

## Context

ADR 0020 called the soft lock "the single most important product decision in
P23" and predicted it would "erode into a hard paywall by a series of
individually reasonable commits". It has not eroded. It has been reversed
deliberately, in one commit, by the product owner, for revenue.

That distinction is the reason this file exists. A decision that is argued
against in three places and then quietly inverted is a decision that gets
re-inverted by the next person who reads those three places and assumes a bug.
So: the soft lock was not a mistake, and this is not a fix. It was a bet that
generosity would convert better, and it is being replaced with the opposite
bet.

What the soft lock actually shipped: the hero number dimmed to 40 %, four
surfaces sat behind `ProGate`, and everything else stayed open — including the
home dashboard, the resource detail screen, and, on the home-screen widget and
Siri, the number itself. A lapsed user kept a permanently free, permanently
current answer to the one question the app exists to answer.

## Decision

**`EntitlementState.none` is locked.** The card-free free run is gone with it,
which deleted `freeUntil`, `beginFreeRun`'s two speculative call sites and the
seven-day constant from the lock path. The trial is the **store's introductory
offer** — it puts the install in `trial`, not `none` — so there is exactly one
clock and the store owns it. `trialStartedAt` now records what its name says,
because only a purchase writes it.

**Everything is gated except the aha and the screens in front of the offer.**
Free: onboarding, `/reveal`, `/tune`, `/explain`, `/paywall`, `/confirmed`.
Gated: home, log, map, build, forecast, resource detail, service detail,
regions, the home-screen widget, Siri, and every operational notification.

**The surfaces withhold rather than freeze.** `SurfaceSnapshot` used to ship
the live hero to the widget and to Siri while locked. It now sends no hero, no
hours and no gauges — a gate that only the Dart side honours is not a gate.

**Operational notifications stop; lifecycle notifications do not.** Filtered in
`applyPolicy`, which is the one gate every candidate already passes through.
Suppressing a billing notice because billing lapsed is circular, and it is the
disclosure the stores require.

**Two things stay outside the gate, and neither is negotiable.**

*Diagnostics*, because it is how a locked-out user produces a support bundle,
and gating your own support channel converts churn into one-star reviews.

*Export and erasure*, because they are a right rather than a feature. They
lived only inside the build tab, which is now gated; `/account` is a second,
ungated entrance to the same widget, linked from every gate card's footer. A
paywall in front of a data export is a GDPR right-of-access problem however the
rest of the app is priced, and it is what turns a cancellation into a
complaint.

**The graces are untouched and must stay that way.** `billingGrace` is 30 days,
`cacheGrace` is 90. Ambiguity still resolves in the user's favour. What used to
be a dimmed number is now a withheld feature, so the cost of a wrong denial has
gone *up*: the same stale cache that used to dim a number in a Pyrenean valley
would now take the map away from a paying customer who cannot reach a card
reader. Any future change that trims these to tighten the wall is the failure
this paragraph exists to prevent.

**The copy had to change with the lock.** Three strings promised soft-lock
behaviour — "the number freezes and the planning tools pause", "nothing stops
updating; nothing is deleted". Shipping the hard gate under that copy would
have put a false statement in the purchase flow: a charter breach, and an App
Store 2.3.1 exposure. They now say what is true — nothing is deleted, nothing
is uploaded, your position never leaves the phone, you can export it all
whenever you like, and it is where you left it if you come back. What changed
is access, and the copy says so.

## Consequences

Install-to-paid will fall. Every user who would have declined and stayed is now
a user who declines and leaves, and that cohort does not appear in revenue
either way — but it did appear in retention, and the retention chart will look
worse before the revenue chart looks better. `Event.gateTapped{feature}` keeps a
distinct tag per gate precisely so the question "which gate actually sells this"
stays answerable; collapsing those tags would throw away the only instrument
that can grade this decision.

`test/entitlement_test.dart` still asserts that a refund revokes access and
leaves all twelve log rows, the profile and the recomputed level untouched.
That test was written to defend the soft lock and it defends this equally well:
locking withholds features and has never been allowed to touch a row.

The pre-purchase experience is now the whole of the product's free surface, so
the reveal carries more weight than it did. It gained the payoff line — the
number said as a weekday — and the plan sentence beneath the forecast strip.
`autonomyHorizon` decides when naming a day is honest at all; see
`packages/vantera_domain/test/horizon_test.dart`, where every case is a
confident lie rather than a crash.

`docs/qa/subscription-matrix.md` needs the hard-lock rows: each store state
against each gated surface, plus the two ungated ones, on both platforms. The
sandbox matrix remains a release gate, and so does legal review of the
disclosure, terms placement and cancellation instructions — now with the added
question of whether withholding a user's own logged data survives review in
every market this ships to.
