# 18. Accounts: anonymous first, and an account is only ever an addition

Date: 2026-08-09

## Status

Accepted. Implements P21. Depends on ADR 0004 (offline-first persistence) and
constrains ADR 0019 (backend platform) and ADR 0020 (subscriptions).

## Context

The cold open says "no account needed". The app has to keep that promise for a
user who never signs up, while still offering sync to the two people in one
van and a way back to the one who drops their phone in a lake.

The classic way this ships broken is well documented and always the same: an
app stores rows against a local identity, then on sign-up copies them into an
account by re-uploading them under new ids. Every retry duplicates. Every
partial failure loses. The bug lands on the user who liked the app enough to
sign up, it lands silently, and it lands a month into their data.

Four questions had to be answered before any of it could be written.

**What owns a row.** If rows are owned by "this install", an account is a
migration. If rows are owned by an id that survives the account, an account is
a relabelling.

**Where the merge happens.** On the client it is a re-upload — bounded by the
outbox, retried, and duplicating on every retry that half-succeeds. On the
server it is an `UPDATE ... SET owner = ?`.

**What a password would buy.** Nothing, and it would cost a breach surface, a
reset flow, and the support hours that flow generates.

**What "delete" means** when there are backups, a billing ledger with its own
statutory retention, and a log pipeline that has seen every request.

## Decision

**Every install mints an anonymous identity on first launch, offline, and every
row it ever writes is owned by that identity forever.** `identities` is a
singleton row holding a UUIDv7 `anonymous_id` created before the first frame,
with no network involved. It never changes — not on sign-in, not on sign-out,
not on a second sign-in.

**Linking an account sets a column and asks the server to claim.** `accountId`,
`method`, `sessionToken` and a cleared `pullCursor` — four columns locally, and
one server-side change of owner on rows that are already there. No row is
re-keyed, re-uploaded, copied or deleted. Duplication is therefore not a bug
that has to be avoided; it is unrepresentable, because the entity ids are
client-minted UUIDv7s that do not change and are the server's primary key.

**Passkeys first; Apple and Google as alternates; email magic link as the
fallback. No passwords, ever.** There is no password column in either schema.

**Sign-out drops the session and touches no data.** A "sign out" that wipes
local rows is how a user loses two years of logs to a mis-tap.

**Deletion is server-first, then a full local wipe.** An unreachable server
deletes nothing at all: a half-deletion that wipes the phone and leaves the
account is the worst of both outcomes. Export (Art. 20) is offered next to
deletion (Art. 17), because an app that deletes what it will not hand over
satisfies neither.

### What "deleted" covers

| Store | On deletion | Retention after |
| --- | --- | --- |
| D1 `records`, `sessions`, `credentials`, `devices`, `subscriptions` | Rows deleted in one batch | None |
| D1 `accounts` | `deleted_at` set; the row is a tombstone so a re-signup cannot collide | Indefinite, holds no personal data |
| D1 `billing_events` | `account_id` nulled, event retained | 7 years — a financial record with its own statutory retention. What is deleted is the link to a person. |
| D1 point-in-time recovery | Not reachable by a delete | 30 days, then gone. This is the statutory window the app quotes. |
| Structured logs | Nothing to delete | 7 days, and they carry no address, token, coordinate or payload by construction |
| The device | Every table emptied | None |

The app tells the user "up to 30 days", which is the D1 recovery window and the
honest number.

## Consequences

The merge is one `UPDATE` and one `DELETE`, and `test/account_link_test.dart`
asserts 30 simulated days of anonymous use survive it row by row, with a
partly-drained outbox — the realistic state, not a tidy one.

The one entity two devices can genuinely conflict on is `van_profile/1`, since
everything else is keyed by a client-minted UUID. It resolves by row-level
last-writer-wins on the payload's own `updatedAt`, applied identically in
`FakeServer`, the Worker's `claim`, and `PullWorker._applyProfile` — one rule
in three places rather than three rules.

The anonymous id is a bearer credential for its own rows. That is deliberate
and it is the reason the app works without an account, but it means an
anonymous install cannot be recovered if the phone is lost: there is nothing
to prove ownership with. That is the trade the cold open is making, and the
account exists precisely to opt out of it.

Credential acquisition for passkeys, Apple and Google is **not implemented**.
Each needs a platform SDK with its own entitlement and review checklist, and
none can be exercised in CI. `AuthApi.signIn` takes an opaque `credential`
string and the server verifies it, so adding them changes no interface — but
until they land, the only method that works end to end is the email link, and
`HttpAuthApi` says so rather than pretending otherwise.
