# 25. The notification permission is asked at trial start

Date: 2026-08-17

## Status

Accepted. **Amends decision 6 of ADR 0016** ("Permission is asked after the
first logged fill, never on launch"). The rest of 0016 is untouched: two
categories, computed on device, capped, quiet hours honoured, and `lifecycle`
still dead. No notification is added, removed or reworded by this decision —
only the moment the OS is asked.

Note the numbering gap: there is no ADR 0023.

## Context

ADR 0016 §6 put the ask after the first logged fill, and the reasoning was
correct as far as it went. A permission dialog on launch is asked before the
app has done anything for you; a dialog after your first fill is asked at the
moment the estimate became *your* number. iOS grants an app exactly one
dialog, so spending it well matters more here than in most apps.

What it missed is that the ask and the log are circular.

A trial user who never logs is never asked. Never asked means no operational
notification can ever be delivered. No notification means nothing brings them
back to the app to log. "Started a trial, never logged" is the largest
non-converting cohort the funnel has — P34 makes activation *first log within
24 h* precisely because of it — and under 0016 it was also the one cohort the
app had permanently disqualified itself from reaching.

The retention mechanism required, as its precondition, the activation event it
existed to cause.

Two facts make the fix cheap rather than a trade:

**On iOS the ask is provisional.** `NotificationGateway.requestPermission`
uses provisional authorisation — quiet delivery straight to Notification
Centre, no dialog, no interruption. There is nothing to burn and nothing to
spend well. The "one dialog, use it wisely" reasoning simply does not apply on
the platform 0016 was written against.

**`/confirmed` is not launch.** It is reached after the reveal, the tune
screen, the arithmetic, a purchase decision and a store transaction. Whatever
"before onboarding has paid off" means, this is past it.

## Decision

**The ask moves to `ConfirmedScreen`, on tap of either button.** Both "Log my
levels" and "I'll do it later" call `askPermission()`. The second one is the
point: a user who defers the job is exactly the user who will not log.

**On tap, not from `build`.** A permission request fired during a build lands
mid-frame on a screen the user has not read, and it fires again on every
discarded frame and in every widget test that pumps the screen — which is the
bug `Event.trialStarted` was moved out of `build` to fix.

**The call after the first logged fill stays exactly where it is.**
`askPermission` is idempotent against `notify_permission_asked`, so two call
sites still produce one ask, and `test/trial_permission_test.dart` asserts
that directly. It is now the fallback for anyone who reaches a log without
having been asked.

**Android gets the real dialog**, at the moment the user has just told us they
want this app watching their tanks for a week. That is a worse moment than
after a first fill and a better one than never, and "never" was the actual
alternative for this cohort.

## Consequences

The ask now happens for every trial start rather than for every first log, so
the denominator grows and the grant *rate* will fall — a user who has not yet
logged has been shown less than one who has. That is the trade, and it is
worth it: a lower rate over a much larger population still reaches more
people, and it reaches specifically the people who were unreachable.

Nothing is scheduled any earlier. `NotificationScheduler.reconcile` still
refuses to plan anything before the ask, and `applyPolicy` still withholds
every operational notification from a locked install (ADR 0024). A user who
grants permission at trial start and then lets the trial lapse receives
nothing, which is the same behaviour as before.

The grant rate is not currently observable — there is no event for the OS's
answer, and `askPermission` deliberately does not record it, because "asked"
is about us and the answer is the OS's to keep. If the beta needs to grade
this decision, that event has to be added first, and it should carry the
outcome the way `Event.locationAsked` already does for the location primer.

`docs/qa/screen-reader-scripts.md` and the P18 manual pass both describe the
ask as following a logged fill. Both need the new moment added; neither is
wrong about the old one, which still exists.
