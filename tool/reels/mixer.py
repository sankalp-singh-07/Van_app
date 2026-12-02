"""The feed is a surface: the mixer, and the volume floor that guards it.

Two jobs, one subject. `schedule` decides what order the bank is posted in;
`volume` decides whether there is enough bank to post at all. They are in one
file because they are the same argument from two ends -- a feed made of one
tier reads as a faceless channel, and a feed that runs dry stops being a feed.

    python tool/reels/mixer.py schedule --days 28
    python tool/reels/mixer.py volume --check

## The scheduling gates

`content_engine.md` is explicit that these are "enforced in `--schedule` not
remembered", and the distinction is the whole point. Every one of them is a
rule about a SEQUENCE, and no per-video gate can see a sequence: the anchor
cadence is invisible while you are looking at one anchor, and two videos
sharing an opening are both fine on their own. They are the rules that went
missing every previous round, because the only place they lived was a
paragraph in a plan.

1. **An anchor at least every five posts.** Tier 1 earns the trust and Tier 2
   spends it; five volume posts in a row with nothing behind them is where an
   account stops being a person and starts being a feed.
2. **The pinned profile video is an anchor.** It is the one video a visitor
   watches on purpose rather than by accident, and a demo cannot answer "who
   is this".
3. **A Tier 2 post opens on the app.** Never scenic stock -- see the note in
   `render._picker`; the gate here catches a render that predates the rule.
4. **Style seeds vary.** Two consecutive Tier 2 posts may not share a look,
   because two hundred videos off one skeleton is a format only if it does not
   also look like one file duplicated.
5. **No first sentence twice inside a fortnight.** The opening is the only
   sentence most viewers ever see, and the scenario skeletons repeat theirs by
   arithmetic (see `scenario_demos`). This is where that arithmetic stops
   being visible to anybody.
6. **A body and its alternate openings are spaced.** `scripts.MIN_SIBLING_GAP`
   at deal time; kept here because a schedule can be built from a bank dealt
   across several batches.

Two more since v12, when the objective became creative distance rather than
raw uniqueness:

7. **A concept cools down.** The manifest carries each video's `concept_id`
   -- which territory of idea it belongs to -- and one territory may not
   reappear inside [concept_cooldown] slots, whatever the wording does to
   disguise itself. This is `law.fresh_concept`'s sequence half: the gate at
   deal time keeps a concept out of the bank twice; this keeps it out of the
   same fortnight.
8. **No consecutive posts share problem AND feeling.** Two different
   concepts can still land as "another grey-tank worry video" back to back;
   the pair (resource, emotion) may not repeat in adjacent slots.

A gate that cannot be satisfied does not silently relax. The slot is left
empty and the reason is written into the schedule, because "there were not
enough anchors" is the single most useful thing this file can say.

## G4, the volume floor

New in this plan, and it exists because a goal inversion survived fifteen
rounds of review: every round tightened the gates, every round the honest
output got smaller, and nobody was computing the number that would have said
so. `volume` computes it and `--check` fails the build below [FLOOR] with the
arithmetic in the error, so the system can never again refine itself into a
library.

**Capacity is counted as scripts, not as renders.** What the floor protects is
the engine's ability to produce, and filming is a machine-hour rather than a
design decision -- gating it on the render queue turns CI red for every
unfilmed weekend, which is not a change anybody made. The report prints filmed
coverage beside it, loudly, because that gap is real and somebody has to close
it before any of this posts.
"""

from __future__ import annotations

import argparse
import csv
import datetime as dt

from common import CONTENT

SCHEDULE = CONTENT / "schedule.csv"
MANIFEST = CONTENT / "manifest.csv"

# --------------------------------------------------------------------------
# The dials
# --------------------------------------------------------------------------
#
# Every scheduling number below is a DIAL, not a law: the defaults here are
# what this plan argues for, and an app may disagree in its own JSON
# (`register/apps/<app>.json`, key "mixer") because cadence is a property of
# the account, not of arithmetic. What is NOT optional is that the dials be
# CONFIG rather than remembered numbers -- the previous rounds lost these
# rules precisely because they lived only in prose.

DEFAULT_DIALS = {
    # One anchor at least this often. Also `scripts.ANCHOR_EVERY`, which is
    # the same rule applied at deal time.
    "anchor_every": 5,
    # How long an opening stays off the feed once used. Two weeks at three
    # a day is forty two posts.
    "opener_cooldown": 42,
    # A body and its alternate openings, spaced. Same number and reason as
    # `scripts.MIN_SIBLING_GAP`.
    "sibling_gap": 6,
    # Posts a day the schedule is built for -- floor of the 3-4/day band.
    "per_day": 3,
    # v12: how long one CONCEPT (territory of idea) stays off the feed once
    # used. Eight slots at three a day is roughly two and a half days; the
    # honest arithmetic this dial forces is in `capacity()` -- concepts are
    # the scarce unit now, and the report says when there are too few of
    # them to post this fast without repeats.
    "concept_cooldown": 8,
}


def dials() -> dict:
    """The mixer's active settings: shared defaults, app overrides applied."""
    out = dict(DEFAULT_DIALS)
    try:
        import register_gate                              # noqa: PLC0415
        out.update(getattr(register_gate.CFG, "mixer_dials", {}) or {})
    except Exception:                                     # noqa: BLE001
        pass
    return {k: int(v) for k, v in out.items()}


#: Module-level names kept for the demo and for callers that read them
#: directly; resolved through [dials] at every use site.
ANCHOR_EVERY = DEFAULT_DIALS["anchor_every"]
OPENER_COOLDOWN = DEFAULT_DIALS["opener_cooldown"]
SIBLING_GAP = DEFAULT_DIALS["sibling_gap"]
PER_DAY = DEFAULT_DIALS["per_day"]

#: The hours a slot lands in. Nothing here posts; a schedule with no clock in
#: it is a list, and the point of the file is that somebody can work down it.
SLOT_HOURS = (8, 13, 19, 21)


# --------------------------------------------------------------------------
# G4: the volume floor
# --------------------------------------------------------------------------

#: Months of non-repeating supply the floor is computed over. A year, because
#: "sustainable" has to mean something longer than the next batch: a bank that
#: covers four weeks and then repeats itself is a library with a calendar in
#: front of it, which is the failure G4 exists to catch.
RUNWAY_MONTHS = 12

#: The anchor cadence, as a monthly ceiling. Tier 1 is one to two a week per
#: app whatever the corpus holds, so a hundred signed anecdotes do not raise
#: this -- they lengthen the runway instead. Without the cap a corpus of
#: anecdotes could satisfy the floor on its own, which is precisely the
#: library this plan is a correction of.
ANCHORS_PER_MONTH = 8

#: Below this, the build fails. `content_engine.md`: "a change that drops it
#: below 60/app/month fails the build with the math in the error."
FLOOR = 60

#: v12: the same floor, measured AFTER the concept cooldown -- raw supply
#: that is one idea repeated does not count. Set equal to FLOOR on purpose:
#: the objective shifted to creative distance, and a bank that cannot POST
#: diversely at 60/app/month is a library whatever its video count says.
DIVERSE_FLOOR = FLOOR


def capacity(unsigned: bool = False) -> dict:
    """What the engine can write today, per tier, as gated scripts.

    Runs the whole pipeline short of the judge and the renderer: every body in
    both tiers, every opening the deal gives it, through every gate. It is the
    honest number because it is the same number a build would produce.

    v12 adds the creative-equivalent half. Videos are not the unit of supply
    any more; CONCEPTS are, because the schedule now cools a territory down.
    `diverse_monthly` is what survives that cooldown: each concept can only
    carry one post per [concept_cooldown] slots, so 982 videos off four
    concepts are worth far fewer posts a month than their count suggests --
    and saying so here is how the engine stops congratulating itself for
    depth it cannot actually post.
    """
    import scripts as scripts_mod                              # noqa: PLC0415
    import scenario_demos                                      # noqa: PLC0415

    specs, _ = scripts_mod.generate(10 ** 9, judge=False, unsigned=unsigned)
    t1 = [s for s in specs if s.get("tier", 1) == 1]
    t2 = [s for s in specs if s.get("tier", 1) != 1]
    cov = scenario_demos.coverage()

    slots_monthly = dials()["per_day"] * 30
    per_concept_cap = max(1.0, slots_monthly / dials()["concept_cooldown"])
    monthly_by_concept: dict[str, float] = {}
    for s in specs:
        cid = s.get("concept_id") or s["body_id"]
        monthly_by_concept[cid] = \
            monthly_by_concept.get(cid, 0.0) + 1.0 / RUNWAY_MONTHS
    t1_concepts = {s.get("concept_id") or s["body_id"] for s in t1}
    # Anchors are cadence-capped as ever; Tier 2 is now also cooldown-capped.
    monthly_t1 = min(len(t1) / RUNWAY_MONTHS, float(ANCHORS_PER_MONTH))
    diverse_t2 = sum(min(v, per_concept_cap)
                     for c, v in monthly_by_concept.items()
                     if c not in t1_concepts)
    diverse_monthly = monthly_t1 + diverse_t2
    largest = max(monthly_by_concept.values()) * RUNWAY_MONTHS \
        if monthly_by_concept else 0
    return {
        "tier1_videos": len(t1),
        "tier2_videos": len(t2),
        "tier1_bodies": len({s["body_id"] for s in t1}),
        "tier2_bodies": len({s["body_id"] for s in t2}),
        "monthly_tier1": monthly_t1,
        "monthly_tier2": len(t2) / RUNWAY_MONTHS,
        "monthly": monthly_t1 + len(t2) / RUNWAY_MONTHS,
        # v12 novelty metrics: the honest inventory.
        "concepts": len(monthly_by_concept),
        "t2_concepts": sum(1 for c in monthly_by_concept
                           if c not in t1_concepts),
        "largest_cluster": int(largest),
        "diverse_monthly": diverse_monthly,
        "per_concept_cap": per_concept_cap,
        "scenarios": cov["scenarios"],
        "answered": cov["answered"],
        "filmed": cov["filmed"],
    }


def volume_report(cap: dict) -> str:
    """The arithmetic, spelled out. One place, because the failure message and
    the report have to be the same numbers or nobody trusts either."""
    d = dials()
    lines = [
        "sustainable output: %.0f posts/app/month  (floor %d)"
        % (cap["monthly"], FLOOR),
        "creative-equivalent output: %.0f posts/app/month after the "
        "concept cooldown" % cap["diverse_monthly"],
        "",
        "  dials: anchor every %d, opener cooldown %d slots, sibling gap %d,"
        " %d posts/day, concept cooldown %d"
        % (d["anchor_every"], d["opener_cooldown"], d["sibling_gap"],
           d["per_day"], d["concept_cooldown"]),
        "",
        "  tier 1  %4d videos from %d bodies"
        % (cap["tier1_videos"], cap["tier1_bodies"]),
        "          %.1f/month  -- %d over a %d-month runway, capped at the"
        % (cap["monthly_tier1"], cap["tier1_videos"], RUNWAY_MONTHS),
        "          %d/month anchor cadence. More anecdotes lengthen the"
        % ANCHORS_PER_MONTH,
        "          runway; they do not raise the rate.",
        "  tier 2  %4d videos from %d bodies"
        % (cap["tier2_videos"], cap["tier2_bodies"]),
        "          %.1f/month raw; %.1f/month once no concept may repeat"
        % (cap["monthly_tier2"], cap["diverse_monthly"]
           - cap["monthly_tier1"]),
        "          within %d slots (one post per concept per %d)"
        % (d["concept_cooldown"], cap["per_concept_cap"]),
        "",
        "  concepts: %d territories in the bank (%d in Tier 2); largest"
        % (cap["concepts"], cap["t2_concepts"]),
        "  cluster holds %d video(s). The count that matters is concepts,"
        % cap["largest_cluster"],
        "  not videos: %d Tier-2 territories sustain at most %.0f diverse"
        % (cap["t2_concepts"], cap["diverse_monthly"]
           - cap["monthly_tier1"]),
        "  posts/month at this cadence. Grow territories, or slow the feed.",
        "",
        "  scenarios: %d configured, %d answered by the app, %d filmed"
        % (cap["scenarios"], cap["answered"], cap["filmed"]),
    ]
    if cap["answered"] < cap["scenarios"]:
        lines += [
            "  %d configuration(s) have no outcome, so no Tier 2 body can be"
            % (cap["scenarios"] - cap["answered"]),
            "  written about them:",
            "    flutter test test/aso_shots_test.dart --tags aso "
            "--run-skipped \\",
            "      --plain-name outcomes "
            "--dart-define=VANTERA_API_URL=https://api.invalid",
        ]
    if cap["tier2_bodies"] and not cap["filmed"]:
        lines += [
            "  NOTHING IS FILMED. Every scenario demo above raises",
            "  MissingCapture at render -- the copy exists, the footage does",
            "  not, and the engine will not substitute:",
            "    python tool/reels/scenarios.py --write",
            "    flutter test test/aso_shots_test.dart --tags aso "
            "--run-skipped \\",
            "      --update-goldens --plain-name scenarios "
            "--dart-define=VANTERA_API_URL=https://api.invalid",
        ]
    return "\n".join(lines)


def volume(check: bool = False, unsigned: bool = False) -> int:
    cap = capacity(unsigned=unsigned)
    report = volume_report(cap)
    if check and (cap["monthly"] < FLOOR
                  or cap["diverse_monthly"] < DIVERSE_FLOOR):
        print("G4: THE VOLUME FLOOR IS BREACHED.\n")
        if cap["monthly"] < FLOOR:
            print("  raw supply %.0f < floor %d" % (cap["monthly"], FLOOR))
        if cap["diverse_monthly"] < DIVERSE_FLOOR:
            print("  creative-equivalent supply %.0f < floor %d: too few "
                  "territories to post this fast without repeating ideas\n"
                  % (cap["diverse_monthly"], DIVERSE_FLOOR))
        print(report)
        print("\nThe engine is being optimised into a library. Either write "
              "more Tier 2\nbodies -- a skeleton in scenario_demos.py, or "
              "another configuration\nanswered, or a new territory in config "
              "-- or revert whatever narrowed\nthe gates.")
        return 1
    print(report)
    return 0


# --------------------------------------------------------------------------
# The schedule
# --------------------------------------------------------------------------

FIELDS = ["slot", "date", "time", "id", "tier", "role", "body_id",
          "concept_id", "emotion", "resource", "style", "scenario", "hook"]


def bank_rows() -> list[dict]:
    if not MANIFEST.exists():
        return []
    with MANIFEST.open(encoding="utf-8") as fh:
        return [r for r in csv.DictReader(fh) if (r.get("id") or "").strip()]


def _tier(row: dict) -> int:
    try:
        return int(row.get("tier") or 1)
    except ValueError:
        return 1


def _opens_on_app(row: dict) -> bool:
    """Did this render's first shot come out of the app pool?

    `meta.footage` records the shots in order, so its first entry is the frame
    a viewer sees at 0:00. B-roll files are named for the fetch query they came
    from and carry the `bro_` prefix; everything else is a filmstrip of the
    app. A Tier 2 video whose first shot is stock predates `render._picker`'s
    rule and must not be scheduled -- it is the exact texture the tier was told
    not to have.
    """
    first = (row.get("footage") or "").split(";")[0]
    return bool(first) and not first.startswith("bro_")


def violations(rows: list[dict]) -> list[str]:
    """Every scheduling gate, over an ordered list of posts.

    Separate from [schedule] on purpose. The builder can only avoid what it
    knows about; this is what a schedule has to satisfy however it was made,
    including by hand, and CI runs this one.
    """
    d = dials()
    out, run = [], 0
    seen_hook: dict[str, int] = {}
    seen_body: dict[str, int] = {}
    seen_concept: dict[str, int] = {}
    last_style = ""
    prev_fe = ("", "")
    for i, r in enumerate(rows):
        tier = _tier(r)
        run = 0 if tier == 1 else run + 1
        if run > d["anchor_every"]:
            out.append("slot %d: %d posts without a Tier 1 anchor -- the tier "
                       "that earns the trust has stopped appearing" % (i, run))
        if tier != 1:
            if not _opens_on_app(r):
                out.append("slot %d (%s): a Tier 2 post opening on stock "
                           "footage" % (i, r["id"]))
            style = r.get("style") or ""
            if style and style == last_style:
                out.append("slot %d (%s): the same style seed as the Tier 2 "
                           "post before it (%s)" % (i, r["id"], style))
            last_style = style
        hook = (r.get("hook") or "").strip()
        if hook and i - seen_hook.get(hook, -10 ** 6) < d["opener_cooldown"]:
            out.append("slot %d (%s): this first sentence was posted %d slots "
                       "ago" % (i, r["id"], i - seen_hook[hook]))
        seen_hook[hook] = i
        body = r.get("body_id") or r["id"]
        if i - seen_body.get(body, -10 ** 6) < d["sibling_gap"]:
            out.append("slot %d (%s): %d posts after its own sibling"
                       % (i, r["id"], i - seen_body[body]))
        seen_body[body] = i
        # v12 gate seven: one territory per cooldown window. A row without a
        # concept id is a pre-novelty render -- it names itself rather than
        # silently passing, because an ungated bank is how the old diversity
        # rules were lost.
        concept = (r.get("concept_id") or "").strip()
        if not concept:
            out.append("slot %d (%s): no concept_id in the manifest -- "
                       "re-run `batch.py index` so the novelty gates can see "
                       "this post" % (i, r["id"]))
        elif i - seen_concept.get(concept, -10 ** 6) \
                < d["concept_cooldown"]:
            out.append("slot %d (%s): concept %s posted %d slots ago -- "
                        "same idea, new costume"
                        % (i, r["id"], concept[:8],
                           i - seen_concept[concept]))
        seen_concept[concept] = i
        # v12 gate eight: no two consecutive posts share problem AND feeling.
        fe = ((r.get("resource") or "").strip(),
              (r.get("emotion") or "").strip())
        if fe != ("", "") and fe == prev_fe:
            out.append("slot %d (%s): same problem and feeling as slot %d "
                        "(%s/%s) back to back"
                        % (i, r["id"], i - 1, fe[0] or "life", fe[1]))
        prev_fe = fe
    return out


def _fits(row: dict, out: list[dict]) -> bool:
    """Would this post break a gate in the next slot? The builder's predicate."""
    d = dials()
    tier = _tier(row)
    if tier != 1:
        if not _opens_on_app(row):
            return False
        prev = next((r for r in reversed(out) if r.get("id") and _tier(r) != 1),
                    None)
        if prev is not None and (prev.get("style") or "") == (row.get("style") or ""):
            return False
        run = 0
        for r in reversed(out):
            if _tier(r) == 1 and r.get("id"):
                break
            run += 1
        if run >= d["anchor_every"]:
            return False
        # v12 gate eight, builder side: no consecutive same problem+feeling.
        fe = ((row.get("resource") or "").strip(),
              (row.get("emotion") or "").strip())
        if fe != ("", ""):
            prev_any = next((r for r in reversed(out)
                             if (r.get("resource") or "").strip()
                             or (r.get("emotion") or "").strip()), None)
            if prev_any is not None and (
                    (prev_any.get("resource") or "").strip(),
                    (prev_any.get("emotion") or "").strip()) == fe:
                return False
    hook = (row.get("hook") or "").strip()
    if hook and any((r.get("hook") or "").strip() == hook
                    for r in out[-d["opener_cooldown"]:]):
        return False
    body = row.get("body_id") or row["id"]
    if any((r.get("body_id") or r.get("id")) == body
           for r in out[-d["sibling_gap"]:]):
        return False
    # v12 gate seven, builder side: the concept cooldown.
    concept = (row.get("concept_id") or "").strip()
    if concept and any((r.get("concept_id") or "").strip() == concept
                       for r in out[-d["concept_cooldown"]:]):
        return False
    return True


def schedule(days: int = 28, per_day: int | None = None
             ) -> tuple[list[dict], list[str]]:
    """The bank, in posting order, with the empty slots named.

    Greedy, and deliberately so. A slot takes the first candidate that breaks
    nothing, which spreads the bank without needing a search: every gate is a
    "not too soon" rule, so the oldest thing that fits is always at least as
    good as anything else that fits.

    An unfillable slot is left EMPTY with its reason rather than filled by
    relaxing something. A schedule that quietly drops the anchor cadence to
    reach a post count is this plan's whole failure mode in miniature.
    """
    d = dials()
    per_day = per_day or d["per_day"]
    pool = bank_rows()
    if not pool:
        return [], ["content/manifest.csv is empty -- render a batch first"]

    # Parents before their own alternate openings, then by id for
    # determinism. Tier is NOT in this sort: which tier a slot wants is
    # decided per slot below, not once for the whole pool.
    pool.sort(key=lambda r: (bool(r.get("variant")), r["id"]))
    out: list[dict] = []
    notes: list[str] = []
    used: set[str] = set()

    for slot in range(days * per_day):
        # ANCHORS ARE SPENT AS LATE AS POSSIBLE, and that is the difference
        # between a schedule that runs four weeks and one that stops dead on
        # day six. Taking the anchor whenever an anchor fits burns the scarce
        # tier first: twelve anchors go out in the first twelve slots, and
        # from the seventeenth there is nothing left to break a run of five.
        # So Tier 2 is preferred and `_fits` is what forces an anchor -- it
        # refuses a Tier 2 post once the run reaches ANCHOR_EVERY, which turns
        # "at least one in five" into "exactly one in six" and makes the
        # anchor supply last six times as long.
        #
        # Slot zero is the exception: the first thing in a schedule is what
        # gets pinned, and a pinned demo cannot answer "who is this".
        order = sorted(pool, key=lambda r: (_tier(r) != 1) if slot == 0
                       else (_tier(r) == 1))
        pick = next((r for r in order
                     if r["id"] not in used and _fits(r, out)), None)
        if pick is None:
            # WHY it does not fit is the whole value of the row. "Nothing
            # fits" sends somebody to read this function; "the bank is empty"
            # or "there are no anchors left" sends them to render a batch or
            # sign an anecdote, which is the thing that actually needs doing.
            left = [r for r in pool if r["id"] not in used]
            if not left:
                why = "the bank is spent -- render more: batch.py build"
            elif not any(_tier(r) == 1 for r in left):
                why = ("wanted an anchor and every one is spent; Tier 2 "
                       "cannot fill this slot without breaking the cadence")
            else:
                why = ("everything left repeats a recent opening or body")
            notes.append("slot %d: %s" % (slot, why))
            out.append({"id": "", "tier": "", "hook": "", "body_id": "",
                        "style": "", "scenario": "", "footage": ""})
            continue
        used.add(pick["id"])
        out.append(pick)

    if not any(r.get("id") and _tier(r) == 1 for r in out):
        notes.append("NO ANCHOR IN THE WHOLE SCHEDULE -- there is nothing to "
                     "pin to the profile, and a scenario demo may not be "
                     "pinned. Sign an anecdote: "
                     "content/owner/vantera/pending_signoff.json")
    return out, notes


def write(rows: list[dict], start: dt.date | None = None,
          per_day: int | None = None) -> int:
    start = start or dt.date.today()
    per_day = per_day or dials()["per_day"]
    SCHEDULE.parent.mkdir(parents=True, exist_ok=True)
    pinned = next((i for i, r in enumerate(rows)
                   if r.get("id") and _tier(r) == 1), None)
    with SCHEDULE.open("w", encoding="utf-8", newline="") as fh:
        w = csv.DictWriter(fh, fieldnames=FIELDS)
        w.writeheader()
        for i, r in enumerate(rows):
            day, n = divmod(i, per_day)
            w.writerow({
                    "slot": i,
                    "date": (start + dt.timedelta(days=day)).isoformat(),
                    "time": "%02d:00" % SLOT_HOURS[min(n, len(SLOT_HOURS) - 1)],
                    "id": r.get("id", ""),
                    "tier": r.get("tier", ""),
                    "role": ("pinned" if i == pinned else
                             "anchor" if r.get("id") and _tier(r) == 1 else
                             "volume" if r.get("id") else "EMPTY"),
                    "body_id": r.get("body_id", ""),
                    "concept_id": r.get("concept_id", ""),
                    "emotion": r.get("emotion", ""),
                    "resource": r.get("resource", ""),
                    "style": r.get("style", ""),
                    "scenario": r.get("scenario", ""),
                    "hook": r.get("hook", ""),
                })
    return len(rows)


# --------------------------------------------------------------------------

def demo() -> None:
    """The gates, each one fired and each one cleared, on synthetic rows."""
    styles = ["warm/even/plain/0", "cool/quick/tight/1", "punch/slow/wide/2"]

    def row(i, tier=2, style=None, hook=None, body=None,
            foot="home_framed.mp4", concept=None, emotion=None,
            resource=None):
        return {"id": "v%d" % i, "tier": str(tier),
                "style": "" if tier == 1 else (style or styles[i % 3]),
                "hook": hook or "hook %d" % i,
                "body_id": body or "b%d" % i, "footage": foot, "variant": "",
                # v12: every banked row carries its territory and feeling;
                # the synthetic rows give each slot its own territory so the
                # base schedule is clean by construction. An explicitly
                # empty concept id stays empty -- that is the pre-novelty
                # case the gate exists to name.
                "concept_id": "c%d" % i if concept is None else concept,
                "emotion": emotion or ("relief", "control",
                                       "surprise")[i % 3],
                "resource": resource or ("grey", "fresh", "power")[i % 3]}

    good = [row(i, tier=1 if i % ANCHOR_EVERY == 0 else 2) for i in range(30)]
    assert not violations(good), violations(good)

    # 1. the anchor cadence
    dry = [row(i, tier=2) for i in range(12)]
    assert any("without a Tier 1 anchor" in v for v in violations(dry)), (
        "twelve volume posts in a row passed")

    # 2. a Tier 2 post may not open on stock
    stock = list(good)
    stock[1] = row(1, tier=2, foot="bro_coastline_01.mp4")
    assert any("opening on stock" in v for v in violations(stock)), (
        "a scenario demo opening on a drone shot passed")

    # 3. two consecutive Tier 2 posts may not share a look
    same = list(good)
    same[2] = row(2, tier=2, style=good[1]["style"])
    assert any("same style seed" in v for v in violations(same)), (
        "the style seed stopped varying and nothing said so")

    # 4. no first sentence twice inside the cooldown
    echo = list(good)
    echo[3] = row(3, tier=2, hook=good[1]["hook"])
    assert any("first sentence was posted" in v for v in violations(echo)), (
        "the same opening twice in three posts passed")

    # 5. a body and its own alternate openings, spaced
    twin = list(good)
    twin[3] = row(3, tier=2, body=good[1]["body_id"])
    assert any("after its own sibling" in v for v in violations(twin)), (
        "a hook A/B landed three posts apart")

    # 6. one territory per concept-cooldown window (v12)
    rerun = list(good)
    rerun[9] = row(9, tier=2, concept=good[2]["concept_id"])
    assert any("same idea, new costume" in v for v in violations(rerun)), (
        "one creative territory repeated inside eight slots")
    blank = list(good)
    blank[4] = row(4, tier=2, concept="")
    assert any("no concept_id" in v for v in violations(blank)), (
        "a pre-novelty row passed without naming its territory")

    # 7. no consecutive posts share problem AND feeling (v12)
    fe = list(good)
    fe[5] = row(5, tier=2, resource=fe[4]["resource"],
                emotion=fe[4]["emotion"])
    assert any("same problem and feeling" in v for v in violations(fe)), (
        "two grey-tank dread videos landed back to back")
    assert not [v for v in violations(fe) if "same problem" in v
                and int(v.split(":")[0].split()[1]) != 5], fe

    # THE BUILDER produces something the CHECKER accepts, which is the only
    # relationship between the two worth asserting: two hand-written rule sets
    # drifting apart is how the anchor cadence went missing the last three
    # rounds.
    pool = ([{"id": "a%d" % i, "tier": "1", "hook": "anchor hook %d" % i,
              "body_id": "ab%d" % i, "style": "", "variant": "",
              "concept_id": "ac%d" % i, "emotion": "", "resource": "",
              "footage": "home_framed.mp4"} for i in range(12)]
            + [{"id": "d%d" % i, "tier": "2", "hook": "demo hook %d" % i,
                "body_id": "db%d" % i, "style": styles[i % 3], "variant": "",
                "concept_id": "dc%d" % (i % 10), "resource":
                ("grey", "fresh", "power")[i % 3],
                "emotion": ("relief", "control", "surprise")[i % 3],
                "footage": "home_framed.mp4"} for i in range(60)])
    real_rows = globals()["bank_rows"]
    try:
        globals()["bank_rows"] = lambda: [dict(r) for r in pool]
        built, notes = schedule(days=8, per_day=3)
        filled = [r for r in built if r.get("id")]
        assert len(filled) >= 20, "%d of 24 slots filled: %s" % (len(filled),
                                                                 notes)
        assert not violations(filled), violations(filled)
        assert any(_tier(r) == 1 for r in filled), "no anchor to pin"

        # ...and an empty slot is NAMED, never quietly filled by relaxing a
        # gate. The failure this exists to stop is a schedule that hits its
        # post count by dropping the cadence.
        globals()["bank_rows"] = lambda: [dict(r) for r in pool[12:]]
        starved, notes = schedule(days=4, per_day=3)
        assert any(not r.get("id") for r in starved), (
            "an anchorless bank scheduled twelve posts anyway")
        assert any("every one is spent" in n for n in notes) or \
            any("repeats a recent" in n for n in notes), notes
        assert any("NO ANCHOR IN THE WHOLE SCHEDULE" in n for n in notes), notes
    finally:
        globals()["bank_rows"] = real_rows

    # THE FLOOR arithmetic, on stated numbers rather than on the live corpus:
    # `--check` is what reads the live one, and a demo asserting today's
    # capacity would fail every time somebody wrote a story.
    fake = {"tier1_videos": 120, "tier2_videos": 1800, "tier1_bodies": 30,
            "tier2_bodies": 460, "scenarios": 162, "answered": 162,
            "filmed": 20,
            # v12 novelty metrics, stated: many territories, small clusters.
            "concepts": 40, "t2_concepts": 37, "largest_cluster": 14,
            "diverse_monthly": 90.0, "per_concept_cap": 11.0}
    fake["monthly_tier1"] = min(fake["tier1_videos"] / RUNWAY_MONTHS,
                                ANCHORS_PER_MONTH)
    fake["monthly_tier2"] = fake["tier2_videos"] / RUNWAY_MONTHS
    fake["monthly"] = fake["monthly_tier1"] + fake["monthly_tier2"]
    assert fake["monthly"] > FLOOR, fake["monthly"]
    assert "sustainable output" in volume_report(fake)
    assert "creative-equivalent output" in volume_report(fake)
    # A library of anecdotes must NOT satisfy the floor on its own: Tier 1 is
    # capped by the cadence, so the only way past 60 is Tier 2 supply. That is
    # the whole of G4 in one assertion.
    assert min(10 ** 6 / RUNWAY_MONTHS, ANCHORS_PER_MONTH) == ANCHORS_PER_MONTH
    assert ANCHORS_PER_MONTH < FLOOR, (
        "the anchor cadence alone clears the floor -- G4 stopped measuring "
        "the tier it exists to protect")
    dry_floor = dict(fake, tier2_videos=0, tier2_bodies=0, monthly_tier2=0.0,
                     monthly=fake["monthly_tier1"], filmed=0)
    assert dry_floor["monthly"] < FLOOR
    assert "NOTHING IS FILMED" not in volume_report(dry_floor), (
        "a bank with no Tier 2 bodies has nothing to film and must not be "
        "told to go filming")
    # v12's second half: raw supply above the floor means nothing if the
    # concepts cannot carry it. Four territories at three a day cannot post
    # diversely at 60/month whatever the video count says.
    thin = dict(fake, t2_concepts=4, diverse_monthly=45.0)
    assert thin["monthly"] >= FLOOR > thin["diverse_monthly"]
    assert "creative-equivalent output" in volume_report(thin)
    print("mixer demo ok - 7 scheduling gates, floor %d/month over a "
          "%d-month runway" % (FLOOR, RUNWAY_MONTHS))


def main() -> int:
    ap = argparse.ArgumentParser(
        description=__doc__,
        formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = ap.add_subparsers(dest="cmd", required=True)

    s = sub.add_parser("schedule", help="the bank, in posting order")
    s.add_argument("--days", type=int, default=28)
    s.add_argument("--per-day", type=int, default=None,
                   help="override the per_day dial for this schedule")

    v = sub.add_parser("volume", help="G4: sustainable posts per month")
    v.add_argument("--check", action="store_true",
                   help="exit non-zero below the floor, with the math")
    v.add_argument("--unsigned", action="store_true")

    d = sub.add_parser("dials", help="the active mixer settings, and where "
                                     "they came from")

    args = ap.parse_args()
    if args.cmd == "volume":
        return volume(check=args.check, unsigned=args.unsigned)
    if args.cmd == "dials":
        for k, val in dials().items():
            src = ("app config" if DEFAULT_DIALS.get(k) != val
                   else "default")
            print("  %-18s %3d  (%s)" % (k, val, src))
        return 0

    rows, notes = schedule(days=args.days, per_day=args.per_day)
    if not rows:
        for n in notes:
            print(n)
        return 1
    write(rows, per_day=args.per_day)
    filled = [r for r in rows if r.get("id")]
    bad = violations(filled)
    print("%d slots over %d days -> content/schedule.csv"
          % (len(rows), args.days))
    print("  %d filled, %d empty, %d anchors, %d volume"
          % (len(filled), len(rows) - len(filled),
             sum(1 for r in filled if _tier(r) == 1),
             sum(1 for r in filled if _tier(r) != 1)))
    for n in notes[:6]:
        print("  " + n)
    if len(notes) > 6:
        print("  ...and %d more" % (len(notes) - 6))
    for b in bad:
        print("  GATE " + b)
    return 1 if bad else 0


if __name__ == "__main__":
    demo()
    raise SystemExit(main())
