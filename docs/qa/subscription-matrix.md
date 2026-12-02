# Subscription sandbox matrix

The half of P23's acceptance criteria that no CI runner can execute. The other
half — the app's reaction to each store state — runs on every commit in
`test/entitlement_test.dart` against `FakeBilling`; what is below has to be
driven by hand against a real sandbox on both platforms before release.

**Not yet run.** There are no products in App Store Connect or Play Console and
no RevenueCat keys, so `billingProvider` still returns the fake store. This
file is the checklist for the day there are.

## Setup

* App Store Connect: annual and monthly auto-renewing subscriptions in one
  group, with a 7-day free trial introductory offer on both.
* Play Console: the same two base plans, with a 7-day free trial offer.
* RevenueCat: one entitlement, `pro`, attached to both products; webhook
  pointed at `https://vantera-api-staging.<account>.workers.dev/v1/billing/webhook` with the
  shared secret set by `wrangler secret put REVENUECAT_WEBHOOK_SECRET --env staging`.
* A sandbox Apple ID that has **not** used the trial, and a second that has.
* A Play licence-tester account, and a family group with a second account.

## Matrix

Run every row on iOS and on Android. "Data intact" means: log count, van
profile and every resource level unchanged — check the BUILD tab and the log
history, not just the home screen.

| # | Scenario | Expected | iOS | Android |
| --- | --- | --- | --- | --- |
| 1 | Purchase annual, trial-eligible | `trial`, confirmation screen, trial clock started from the store's date | ☐ | ☐ |
| 2 | Purchase monthly, trial-eligible | `trial`, same | ☐ | ☐ |
| 3 | Purchase while trial-ineligible | `active` straight away, `D4` copy shown beforehand, no trial promised | ☐ | ☐ |
| 4 | Cancel mid-period | Access continues to the end date; "renews automatically" copy stops | ☐ | ☐ |
| 5 | Let it expire | Soft lock: number frozen and dimmed, **data intact** | ☐ | ☐ |
| 6 | Refund (App Store: request; Play: revoke) | Entitlement revoked within one refresh, **data intact** | ☐ | ☐ |
| 7 | Upgrade monthly → annual | Continuous access, no gap, proration handled by the store | ☐ | ☐ |
| 8 | Downgrade annual → monthly | Continuous access; change takes effect at renewal | ☐ | ☐ |
| 9 | Billing retry (fail the card) | `grace`, full access, no scary copy | ☐ | ☐ |
| 10 | Restore on a second device | Access restored without signing in | ☐ | ☐ |
| 11 | Restore after delete + reinstall | Access restored; "Nothing to restore" if genuinely nothing | ☐ | ☐ |
| 12 | Family sharing | Shared subscription grants access identically | ☐ | ☐ |
| 13 | Purchase, then link an account | Entitlement follows the user; no second purchase prompt | ☐ | ☐ |
| 14 | Airplane mode with a valid cached entitlement | Full access | ☐ | ☐ |
| 15 | Airplane mode past the expiry, `willRenew` true | Full access for the whole 30-day billing grace, then the gate. The grace is what stops a paying customer losing the map in a valley, and the hard gate makes it matter more, not less — see ADR 0024 | ☐ | ☐ |
| 16 | Cancel the store sheet mid-purchase | Nothing charged, no error shown, no state change | ☐ | ☐ |
| 17 | Manage subscription link | Opens the store's own subscription page | ☐ | ☐ |

## Trial lifecycle (`E1`–`E5`)

Drive with a shortened trial in RevenueCat sandbox where possible, otherwise by
moving the device clock.

| Step | Expected | ☐ |
| --- | --- | --- |
| `E1` | Confirmation screen names the exact end date, from the store | ☐ |
| `E2` | One push, two days before the charge, naming the date | ☐ |
| `E2a` | That push never arrives *after* the charge — shift it into quiet hours and confirm it is dropped, not delivered late | ☐ |
| `E3` | **No** sheet opens itself near the end; `/trial` still opens on request | ☐ |
| `E4` | The paywall's timeline matches what actually happens, to the day | ☐ |
| `E5` | Hard lock: every gated surface withheld, nothing deleted | ☐ |

`E2` is back, and deliberately. It was removed on the reasoning that any message
about an ending subscription is a churn prompt — right about the churn messages
the design board listed, wrong about this one. A subscription that bills with no
warning produces a chargeback and a one-star review, and the paywall's trial
timeline now promises this notification in as many words. A promised reminder
that never arrives is the dark pattern the rest of the screen exists to avoid.
See `trialEndingNotice`.

## Hard lock (ADR 0024)

Run each with the entitlement expired, and again mid-trial to confirm the gate
is not on when it should be off.

| # | Surface | Expected when locked | iOS | Android |
| --- | --- | --- | --- | --- |
| 18 | Home dashboard | Gate over a blurred dashboard; no number readable | ☐ | ☐ |
| 19 | Log tab, and the log sheet from all five entrances | Gate; sheet never opens | ☐ | ☐ |
| 20 | Map tab | Gate | ☐ | ☐ |
| 21 | Build tab | Gate | ☐ | ☐ |
| 22 | `/forecast` | Gate | ☐ | ☐ |
| 23 | `/resource/:key` | Gate | ☐ | ☐ |
| 24 | `/stop/:id`, reached by deep link rather than through the map | Gate | ☐ | ☐ |
| 25 | `/regions` | Gate | ☐ | ☐ |
| 26 | Home-screen widget | No hero, no hours, no gauges — em dash and the explanation | ☐ | ☐ |
| 27 | Siri / spoken answer | Does not say the number, or anything it could be derived from | ☐ | ☐ |
| 28 | Operational notifications | None scheduled or delivered | ☐ | ☐ |
| 29 | Screen reader over any gate | Cannot read the blurred screen behind it | ☐ | ☐ |
| 30 | **`/diagnostics`** | **Reachable.** Support bundle exports | ☐ | ☐ |
| 31 | **`/account` from a gate footer** | **Reachable.** Export produces the full JSON; delete works | ☐ | ☐ |

Rows 30 and 31 are the ones that must not quietly regress. Gating diagnostics
turns churn into one-star reviews; gating export is a GDPR right-of-access
problem regardless of how the rest of the app is priced.

## Legal review

Not a test — a review, by someone qualified, before submission.

* Auto-renew disclosure present, adjacent to the purchase control, naming the
  price, period and that it renews until cancelled.
* Terms and privacy reachable from the paywall.
* Price shown is the store's localised price in every tested storefront.
* Cancellation instructions accurate for each platform.
* EU: right of withdrawal wording, and price displayed inclusive of VAT.
* Trial terms: length, what happens at the end, and how to avoid the charge.
