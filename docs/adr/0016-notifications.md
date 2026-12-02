# 16. Notifications: two categories, computed on device, capped

Date: 2026-08-09

## Status

Accepted. Supersedes nothing. Constrains P19 (widgets), P22 (backend) and P23
(subscriptions).

## Context

P18 asks for the designed notification arc — the D0–D7 trial sequence, the H2
operational set — without it becoming growth spam. Three decisions had to be
made before any of it could be written.

**Where the sentences come from.** The design board's messages read like
marketing copy ("Three cloudy days ahead"), but every one of them is a claim
about a specific van on a specific day. Either they are computed from the model
or they are theatre with a template.

**When they are computed.** A push from a server is trivially easy and
completely wrong for this product: the app is used in valleys, and a
notification that needs signal to arrive is a notification that does not arrive
when it matters most.

**Who decides.** "Notifications on/off" is one switch for two unrelated
questions. Someone who wants to be told their grey tank is filling does not
thereby want to be told about their subscription.

## Decision

**1. Every notification is derived, and says so in the type.**
`VanNotification.derivedFrom` carries the model output the sentence was
assembled from — "plan day 0 · binding=water · days=1.24". It is never shown to
a user. It exists so `notifications_test.dart` can assert that every planned
notification has one, which turns "never invent a number" from a review
convention into a failing test. The planner (`operationalAlerts`) lives in
`vantera_domain` and has no path that produces a sentence from anything but a
number `simulateDays` computed.

A consequence we accepted rather than worked around: the design's "2 unplanned
drives avoided" is **not shipped**. The app knows what it predicted; it does not
know what the user would have done without it. There is no honest derivation, so
the stat is absent from both the E3 sheet and the weekly receipt, and the weekly
receipt is therefore not shipped at all.

**2. Local scheduling only. No push in P18.** Everything is computed on device
and handed to the OS ahead of time via `flutter_local_notifications`, so it
fires with the radio off. `VanNotification.serverDependent` exists and is
`false` everywhere; when P22 can push, the difference is a field rather than a
discovery. A test asserts it is false for every notification the planner emits.

**3. One category. `lifecycle` is dead.** The trial and billing notifications —
"two days left", "your trial ends today" — and the sheet that opened itself on
day 5 are **removed**. Reminding someone their access is about to end is a churn
prompt whatever the copy says, and the store already sends its own renewal mail.
`NotifyCategory.lifecycle`, the column and the channel survive so old rows still
parse; nothing produces one, the settings card offers no switch for it, and
`NotifySettings.silent` therefore reduces to "operational is off", which is still
what cancels everything pending and clears the ledger in `reconcile()`.

**4. Quiet hours, 21:00–08:00, applied at the gate rather than at each call
site.** `applyPolicy` shifts anything landing in the window to the next 08:00,
then drops it if it has passed its `expiresAt` — a "1 day 6 hours left" claim
shifted nine hours forward is a lie by nine hours, so it is dropped rather than
delivered late. The same constants govern P12's in-app dwell prompt; they moved
into `notifications.dart` so the two cannot drift.

**5. Five operational notifications per rolling seven days, counted from a
persisted ledger.** The `notifications` table records what was handed to the OS.
It is what makes the cap survive a process death and what makes each fact
announced exactly once. Nothing else competes for the budget — operational
alerts are the only notifications there are.

**6. Permission is asked after the first logged fill, never on launch.** That is
the first moment the app has delivered what it promised — the estimate has
become your number — so the ask is a request rather than an interruption. On
iOS it is **provisional** authorisation: notifications arrive quietly in the
notification centre with "keep" / "turn off" attached, so the user decides after
seeing what we actually send. Nothing is scheduled at all before the ask has
happened.

**7. The D4 "model adapts" moment is an in-app card, not a push.** The design
board says so and the design board is right: this is good news about a number
the user is already looking at. It is driven by P5's `detectShift` over the
binding resource — null until the estimator is off the prior *and* the change is
worth a day of autonomy — so it cannot fire on a schedule.

## Consequences

* Three new dependencies: `flutter_local_notifications` (there is no platform
  API for scheduled local notifications reachable from Dart without it),
  `timezone` and `flutter_timezone`. The last two are not decoration: a
  scheduled notification is a wall-clock promise, and "09:00 on the 13th" has
  to stay 09:00 after the van drives across a timezone. A fixed UTC offset gets
  that wrong twice a year and every time the van crosses a border.
* Schema v5: four columns on `van_profiles` and the `notifications` table.
* `trial_started_at` is written by the paywall button, not by a store receipt.
  Until P23 that is a `ponytail:` shortcut — but it is strictly better than what
  it replaces, which was `DateTime.now()` re-evaluated on every rebuild of the
  confirmation screen. P23 replaces the writer, not the column.
* Android schedules are **inexact** (`inexactAllowWhileIdle`) and the manifest
  deliberately omits `SCHEDULE_EXACT_ALARM`. A tank filling tomorrow does not
  justify waking a sleeping device to the minute, and requesting the exact-alarm
  permission would be the app overstating its urgency to the OS as well as to
  the user.
* Notification tap routing goes through a file-level `appRouter` in
  `router.dart`. A platform-channel callback has no `BuildContext`; one writer,
  one reader, and it becomes a provider the day a second reader appears.

## Alternatives rejected

**A calendar-driven D0–D7 sequence.** Simplest to build, and it is what most
trials do: fire message N on day N. Rejected because it makes every message a
lie by construction — "the model adapts" on day 4 whether or not it did. The
D1/D2–3/D4 rows of the design's trial plan are therefore *not* implemented as
timed messages; they are the operational rules, which fire when the thing
actually happens or not at all. Only D5 and D7 are calendar events, because
"your trial ends on the 15th" genuinely is one.

**A weekly value receipt.** Deferred, not skipped: it needs a defensible measure
of value delivered, and P24's revenue analytics is where that argument belongs.
Shipping it now would have meant inventing the number.

**One notification switch.** Rejected in favour of two — see decision 3.

**Diffing against `pendingNotificationRequests()` instead of cancel-and-
reschedule.** The pending set is single-digit and `platformId` is derived from
the key, so rescheduling is idempotent. Marked `ponytail:` in `gateway.dart`
with the condition for revisiting it.
