# 15. Community contributions, and the gate that holds until moderation exists

Date: 2026-08-09

## Status

Accepted.

## Context

P17 ships user-generated content. The phase brief is unambiguous about the
order: *"Do not ship user-visible UGC without this — it is a legal and safety
requirement, not a phase-two nicety."* And the roadmap's own note says **P17
gates P16's usefulness**.

The problem is that the things which make UGC safe — automated image screening,
identity, an admin queue, an appeals path — are all server-side, and there is no
server. The real backend does not land until P22; `FakeSyncApi` stands in.

So the question this ADR answers is not "how do we moderate", it is: **what may
we build now such that nothing unsafe can ship, and nothing has to be rewritten
when the server arrives?**

## Decision

### The gate: nothing a user submits is shown to another user

This is the whole safety story, and it is enforced by the schema rather than by
a policy someone has to remember.

`service_reports.screened_at` is null for every row this app writes and **can
only ever be set by a server that has run automated screening**. The detail
screen shows a photo to its own author and to nobody else. There is no code path
in this codebase that displays another user's photo or note, because there is no
code path that receives one.

Concretely, the client-side half of P17 that is safe to ship now:

- one-tap **Confirm** and the four structured reports;
- a local photo, downscaled and stripped, visible only to its author;
- rate limiting, note scrubbing, and the conflict-resolution arithmetic;
- the outbox rows that will be delivered once there is something to deliver to.

What is deliberately **not** built: any rendering of another user's
contribution, any upload path for a photo, any reputation score fetched from
anywhere. When the server exists, those arrive with it — and the arithmetic they
need is already here and already tested.

### Photos: downscale, strip, verify, keep

Four steps in `features/service/photo.dart`, and none is optional.

A photo of a water tap carries, by default, the GPS coordinate it was taken at,
a timestamp, and often a device serial. Uploading one unstripped would breach
"your position never leaves the phone" in the most complete way available —
metres of precision, from a file the user did not think of as a location.

1. **Downscale** via `image_picker`'s `maxWidth`/`imageQuality`, which
   re-encodes on the platform side.
2. **Strip** with `stripJpegMetadata` — a 40-line segment walker in the domain
   package, not a dependency. It never touches pixel data, so it cannot corrupt
   the image, and a test can prove it exhaustively. It removes APP1 through
   APP15 and comments, so **XMP and IPTC go with EXIF** — stripping only EXIF is
   the classic half-fix, because XMP carries the same GPS fields in different
   syntax.
3. **Verify** with `hasMetadata`. Step 1 is documented to lose EXIF and step 2
   removes what is left; this exists because a privacy guarantee asserted only
   by two things that "should" work is a guarantee nobody is checking. An image
   that cannot be parsed is treated as dirty and refused — passing through bytes
   we failed to understand is precisely the failure this prevents.
4. **Keep**, locally. Nothing is uploaded.

Consent copy is shown **before** the picker opens. Consent after the fact is not
consent.

### Contributions are local writes, and the constraint does the dedupe

A Confirm is one report row plus one outbox row, in one transaction, with no
network call anywhere on the path. It works in a tunnel.

Idempotency comes from a unique `dedupe_key` of
`<pointId>:<verdict>:<yyyy-mm-dd>`. Tapping Confirm four times writes one row;
replaying an unacknowledged outbox writes none. A day bucket rather than a
lifetime one, because confirming the same tap again next month is new
information and confirming it twice in one afternoon is not.

One subtlety worth recording, because it cost a real bug: the insert uses
`insertReturningOrNull`, not `insert`. drift's `insert` reports the rowid, and
after an `OR IGNORE` that ignored, SQLite's `last_insert_rowid()` still points
at the previous write — so a duplicate tap looked successful and queued a second
outbox row while correctly writing only one report. The row itself is the only
unambiguous answer to "did this write happen".

The outbox payload carries a stop id, a verdict, a scrubbed note and a
`hasPhoto` flag. It carries **no position and no photo**, and
`tool/check_no_position_egress.dart` fails the build if that changes.

### Notes are scrubbed on write, not on display

`scrubNote` removes emails, phone numbers and decimal coordinate pairs before
the note is stored. On write, because a redaction that only runs at render time
is a redaction the sync payload skipped.

It is pattern-matching, so it catches the careless case and not the determined
one, and it is marked as such in the source. The backstop is server-side review
before a note is ever shown to anyone. Do not upgrade the regexes *instead of*
the review.

### Disagreement is shown, not resolved

`resolveReports` returns a leading verdict, its share, and a `disagreement`
flag. When contributors disagree the UI says so — "3 say working, 2 say
blocked" — rather than picking a side. That is more useful to someone deciding
whether to drive there than a confident wrong answer, and it is the honest
rendering of what is actually known.

Three constants carry the weight, and each has a reason:

- **`kMaxAuthorShare` (⅓)** — no single author may exceed a third of the total
  weight. This is the line that stops one bad actor flipping a stop's status,
  and it is a cap on the *aggregate*, not on the vote: two hundred reports from
  one account buy exactly a third. It is solved directly rather than iterated —
  capping lowers the total, which lowers the cap, and iterating grinds every
  contributor down to the cap and silently deletes the reputation and recency
  weighting the function exists to apply.
- **`kConsensusThreshold` (⅔, strictly)** — strictly, because a lone capped
  dissenter lands at exactly two thirds by construction, and a dissenting voice
  the UI never mentions is a report the user paid to make and nobody saw.
- **`kVoteHalfLife` (45 days)** — a confirmation is a statement about a moment.

The cap explicitly does **not** stop sock puppets: three accounts saying the
same thing do flip a stop. That is asserted in the tests rather than hoped over,
because it is precisely the part that needs server-side identity and cannot be
solved on the device that produced the content.

## Consequences

- P17 ships with contributions that are collected, deduplicated, rate-limited
  and scrubbed — and invisible to everyone but their author. The user-visible
  half of "community-verified" waits for P22.
- The moderation arithmetic is written and adversarially tested now, so the
  server has something to implement against rather than something to invent.
- `test/contribution_test.dart` and
  `packages/vantera_domain/test/moderation_test.dart` are the adversarial suite
  the phase asks for: spam flood, coordinated false reports, malicious image
  upload, PII in a note.
- **Before any UGC is shown to another user**, this ADR must be superseded, and
  the superseding one has to name the screening service, the admin queue, the
  appeals path and the identity model. A `screened_at` that starts being set
  without those is the failure this document exists to prevent.
