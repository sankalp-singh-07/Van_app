"""Turns authored stories into renderable specs. Enumerates; never assembles.

**This file used to be a search problem.** Fourteen archetypes x thirty-five
pains x the claims matched to each x hook patterns came to roughly a hundred
and fifty thousand candidates, filtered by twenty gates, ranked by a ten-term
rubric, then spread across a batch by three caps, a floor walk and a Jaccard
dedup. All of that machinery existed for one reason: no individual script had
been *written*, so coherence had to be manufactured after the fact. It could
not be. A sentence pulled from the pain pool and a sentence pulled from the
claim pool were written for different videos, and no gate can put a "so"
between them.

`corpus.STORIES` is written by hand now, one paragraph per telling. So what
is left here is: hand the paragraph to the shared cutter, hand the result to
the shared gate, price the finished video, spread the batch, emit.

**The rules are not in this file any more, and none of them were Vantera's.**
`../../../register/` holds the taxonomy, the cut, the schema, the paragraph
provenance walk and the six families; `register_gate.py` is the ten lines of
config that make them Vantera's. What stays here is the arithmetic nobody
else needs: how long this video runs at this voice's speed, whether any one
beat is longer than a single picture can hold, and how the batch is dealt so
a follower does not see the same seven sentences twice in two days.

Run:  python tool/reels/scripts.py --n 20
"""

from __future__ import annotations

import argparse
import json
from collections import Counter

# `register_gate` first: it is the one file that knows where the shared
# module is checked out, and importing it is what puts it on the path.
import register_gate
from register_gate import CFG, REGISTRY
import generate as judge_mod
import spec as spec_mod
import script as script_mod

from corpus import STORIES, stories
from common import (BEAT_PAD, CONTENT, MAX_SECONDS, MIN_SECONDS, SCRIPTS,
                    WORDMARK, beat_kind, beat_length, body_length,
                    speech_seconds)

# The comprehension ceiling: every spoken word, CTA included, over the whole
# runtime -- pauses and cards and all.
#
# This is a CEILING and the bank is nowhere near it: measured against the
# corrected duration model (see `common.UTTERANCE_SECONDS`) the tellings speak
# at 2.4-2.7. Before that correction they appeared to sit at 3.2 and this gate
# looked like the binding constraint on how long a telling could be -- it was
# not, the model was simply pricing 6s of every video away. The real limit on
# length is `MAX_SECONDS`, which is the honest one.
MAX_EFFECTIVE_WPS = 3.2

# One picture, one breath. Past this a beat is a monologue over a still.
MAX_BEAT_SECONDS = 8.5


def _said(b: dict) -> str:
    """What the viewer actually hears for this beat."""
    return b.get("spoken") or b["text"]


# The CTA tail is concatenated at render and is part of what a viewer watches,
# so its words count toward length and pace. It is also the ONLY place price,
# trial or store language is allowed to live -- which makes the body
# pre-speaking it a worse fault than it was.
def _cta_spoken() -> str:
    path = CONTENT / "cta.json"
    try:
        cfg = json.loads(path.read_text(encoding="utf-8"))
    except (OSError, ValueError):
        cfg = {}
    said = cfg.get("spoken") or f"{WORDMARK}. On the App Store."
    store = (cfg.get("store") or "").strip()
    if store and store.lower() not in said.lower():
        said = f"{said} {store}."
    return said


CTA_SPOKEN = _cta_spoken()
CTA_SECONDS = speech_seconds(len(CTA_SPOKEN.split())) + BEAT_PAD


def beat_seconds(b: dict) -> float:
    """One beat's priced length -- the same arithmetic `render` cuts with.

    `speech_seconds` rather than words/rate: a beat is one utterance and an
    utterance costs a constant on top of its words. `render` measures the real
    wav and needs no such correction, which is the whole reason this drifted
    unnoticed -- the renderer was right and the gate was cheap.
    """
    return beat_length(speech_seconds(len(_said(b).split())), beat_kind(b))


def seconds(script: dict) -> float:
    """The whole video, priced. `render.demo` asserts this against real wavs."""
    return body_length([beat_seconds(b) for b in script["beats"]]) + CTA_SECONDS


# --------------------------------------------------------------------------
# Building and gating
# --------------------------------------------------------------------------

def build(story: dict, hook: str = "", hi: int = 0) -> dict:
    """One spec, cut from the authored paragraph by the shared cutter.

    The sibling contract that `render`'s segment cache depends on is exact:
    siblings share `body_id`, differ only in beat 0, and carry `variant`
    "h1".. -- five openings cost one body render plus five hook segments, not
    five videos. `spec.build` owns it now, and `spec.provenance` proves it:
    every beat but the swapped opening has to reconstruct the paragraph,
    character for character.

    `scenario` rides along when the body is a Tier 2 scenario demo. It is the
    configuration the copy's figures came out of, and `render` uses it to swap
    the whole app pool for that van's own filmstrips -- a demo saying one
    number over a screen showing another is the failure the whole scenario
    hash exists to make impossible.
    """
    spec = dict(spec_mod.build(story, CFG, hook, hi), cta_variant="neutral")
    # The concept's stable id (v12): what the deal spreads over, what
    # batch writes into the manifest, and what the mixer's cooldown gates.
    spec["concept_id"] = script_mod.concept_id(story.get("belief"))
    if story.get("scenario"):
        spec["scenario"] = story["scenario"]
    return spec


def check(script: dict) -> list[str]:
    """Every shared family, plus the things only this repo can price.

    The families are in `register/`: schema, provenance, register, cold,
    person, story, honesty, structure, laws, truth. What is added here is
    the finished VIDEO -- its runtime against a real voice's speed, its
    longest beat, its effective words per second including the CTA tail --
    and writing law 5: whether every beat resolves to a planned picture.
    None of those are visible while writing prose.
    """
    bad = [str(f) for f in script_mod.check_script(script, CFG, REGISTRY)]

    dur = seconds(script)
    if not MIN_SECONDS <= dur <= MAX_SECONDS:
        bad.append(f"video: {dur:.0f}s outside {MIN_SECONDS:.0f}-{MAX_SECONDS:.0f}s")
    longest = max(beat_seconds(b) for b in script["beats"])
    if longest > MAX_BEAT_SECONDS:
        bad.append(f"video: a beat runs {longest:.0f}s, over {MAX_BEAT_SECONDS:.0f}s")
    spoken_words = (sum(len(_said(b).split()) for b in script["beats"])
                    + len(CTA_SPOKEN.split()))
    if spoken_words / dur > MAX_EFFECTIVE_WPS:
        bad.append(f"video: {spoken_words / dur:.1f} effective words/sec, over "
                   f"{MAX_EFFECTIVE_WPS}")

    # LAW 5 -- the script is a shot list. Repo-local tables (screens, stock
    # classes, the payoff pin), so repo-local gate; see render.shot_plan.
    import render as render_mod                              # noqa: PLC0415
    bad += ["law.shot_list: {0}".format(f)
            for f in render_mod.shot_list_faults(script)]
    return bad


# --------------------------------------------------------------------------
# The deal
# --------------------------------------------------------------------------

# How many videos must sit between a body and one of its alternate openings.
# Six is about two days at the posting rate this bank is built for, which is
# the point: the A/B is a HOOK test, so the two have to reach roughly the same
# audience on roughly the same account week, and they must not land in the
# same session -- a follower who sees both inside an hour has seen the same
# video twice, whatever the first sentence says.
#
# Both spacing numbers are mixer DIALS (v3): defaults here, app overrides in
# `register/apps/vantera.json` under "mixer", so the deal and the schedule
# cannot drift apart -- they read one config.
MIN_SIBLING_GAP = int((getattr(CFG, "mixer_dials", {}) or {})
                      .get("sibling_gap", 6))

# The CEILING on openings per body, and the default is the top of the band --
# `hooks_for` is what actually decides, and a default below HOOKS_MAX would
# quietly clamp the band to a constant again. `--hooks 1` is still the way to
# render the paragraph exactly as written.
#
# It was 1 for a long time, which is to say: the machine whose entire
# architecture is one body render plus N cheap hook segments, whose manifest
# carries `variant` as a column, and whose `report` ranks by opening, shipped
# one opening per body unless somebody remembered a flag. Then it was 4, which
# is the same mistake at a bigger size -- see below.

# The band: three to five, dealt per body.
#
# A fixed 4 makes the hook A/B a constant, and a constant is not an
# experiment: every body in the bank spends exactly the same on openings
# whether its opening is the thing carrying it or the thing killing it. A
# band spreads the spend, and `report`'s `by body` table is then reading a
# design with variance in it rather than one number repeated.
#
# Deterministic in the body id, so a re-run deals the same hand -- a batch
# that reshuffles its own experiment between runs cannot be measured across
# them. Capped by what the corpus actually authored for that body: five is
# reachable where somebody wrote a fourth alternate and three is the floor
# everywhere, because two openings is a coin flip and one is the neutral
# gear this default was raised out of.
HOOKS_MIN, HOOKS_MAX = 3, 5
DEFAULT_HOOKS = HOOKS_MAX


def hooks_for(body_id: str, authored: int) -> int:
    """How many openings this body deals, in [HOOKS_MIN, HOOKS_MAX]."""
    import hashlib                                             # noqa: PLC0415

    span = HOOKS_MAX - HOOKS_MIN + 1
    want = HOOKS_MIN + int(hashlib.sha256(body_id.encode()).hexdigest()[:8],
                           16) % span
    return max(1, min(want, authored))


def _interleave(items: list[dict], key) -> list[dict]:
    """Round-robin across [key] buckets, rotating which bucket leads.

    A `--n 12` batch has to be twelve different stories, not four openings of
    story one -- and rotating the start means a bucket that is always visited
    last is not always the one that misses out.
    """
    buckets: dict = {}
    for item in items:
        buckets.setdefault(key(item), []).append(item)
    out: list[dict] = []
    queues = list(buckets.values())
    pass_no = 0
    while queues:
        offset = pass_no % len(queues)
        for q in queues[offset:] + queues[:offset]:
            if q:
                out.append(q.pop(0))
        queues = [q for q in queues if q]
        pass_no += 1
    return out


# How many posts may go by without a Tier 1 anchor. `mixer` enforces this on
# the schedule, which is where `content_engine.md` puts it; the same number
# lives here because a batch is rendered before it is scheduled, and a bank of
# forty scenario demos and no anchors cannot be scheduled into compliance
# afterwards. Tier 2 supply is combinatorial and Tier 1 supply is a person's
# life, so left alone the deal is all volume and no trust. Dial-driven -- see
# MIN_SIBLING_GAP above.
ANCHOR_EVERY = int((getattr(CFG, "mixer_dials", {}) or {})
                   .get("anchor_every", 5))


def _anchor_mix(bodies: list[dict], every: int = ANCHOR_EVERY) -> list[dict]:
    """Deals Tier 1 into a Tier 2 stream, one anchor every [every] slots."""
    t1 = [s for s in bodies if s.get("tier", 1) == 1]
    t2 = [s for s in bodies if s.get("tier", 1) != 1]
    out: list[dict] = []
    while t1 or t2:
        if t1 and (not t2 or len(out) % every == 0):
            out.append(t1.pop(0))
        else:
            out.append(t2.pop(0))
    return out


def _spread(kept: list[dict], n: int) -> list[dict]:
    """The posting order: CONCEPTS spread, alternate openings dealt through.

    v12 changes the base-body key from story_id to concept id. Spreading by
    story dealt 75 scenario configurations of one skeleton as 75 different
    stories -- which they are by id and absolutely are not by idea. A batch
    drawn round-robin over concepts touches as many territories as it has
    slots for, which is the whole objective: maximal creative distance per
    slot, not per name.
    """
    bodies = _anchor_mix(_interleave([s for s in kept if not s["variant"]],
                                     key=lambda s: s["concept_id"]))
    alts = _interleave(sorted([s for s in kept if s["variant"]],
                              key=lambda s: s["variant"]),
                       key=lambda s: s["story_id"])
    if not alts:
        return bodies[:n]

    total = min(n, len(bodies) + len(alts))
    # One alternate every `every` slots. Never more than one in three -- the
    # bank's job is still to say twenty-five different things, and a batch
    # that is half hook variants is a smaller bank wearing a bigger number.
    every = max(3, round((len(bodies) + len(alts)) / len(alts)))
    out: list[dict] = []
    recent: list[str] = []

    def take(stream: list[dict]) -> dict | None:
        pick = next((x for x in stream
                     if x["body_id"] not in recent[-MIN_SIBLING_GAP:]), None)
        if pick is not None:
            stream.remove(pick)
        return pick

    while len(out) < total and (bodies or alts):
        first, second = ((alts, bodies) if len(out) % every == every - 1
                         else (bodies, alts))
        pick = take(first) or take(second)
        if pick is None:                      # only siblings left to deal
            pick = (first or second).pop(0)
        out.append(pick)
        recent.append(pick["body_id"])
    return out


# --------------------------------------------------------------------------
# Generation
# --------------------------------------------------------------------------

def candidates(unsigned: bool = False, tier2: bool = True) -> list[dict]:
    """Every body the engine can write today, both tiers, in one list.

    Tier 1 comes out of `corpus.STORIES` -- hand-written anecdotes and
    hypotheticals, scarce by nature. Tier 2 adds `scenario_demos.bodies()`:
    authored territories asked about every configuration the app has
    answered, which is where a hundred posts a month actually come from.
    Both are `story` records of the same shape and both go through exactly
    the same gates from here on; nothing downstream knows or cares which
    list a body came out of, which is the point.
    """
    out = [s for s in stories() if s["signed"] or unsigned]
    if tier2:
        import scenario_demos                                  # noqa: PLC0415
        out += scenario_demos.bodies()
    return out


def _freshness_rejects(records: list[dict], reject) -> None:
    """law.fresh_concept, bank-wide (v12): no concept said twice.

    The whole corpus is the comparison set -- not this batch, not recent
    posts; a viewer who saw an idea three weeks ago still remembers it. One
    finding per body of a duplicated territory, so every video carrying the
    repeated concept is rejected together at the cheapest possible moment.
    Siblings are excluded by construction: the comparison is over distinct
    belief objects only.
    """
    by_key: dict[str, tuple[str, dict]] = {}
    for r in records:
        b = r.get("belief") or {}
        key = json.dumps(b, sort_keys=True)
        cid = script_mod.concept_id(b)
        by_key.setdefault(key, (cid, b))
    banked = {cid: b for cid, b in by_key.values()}
    for key, (cid, b) in by_key.items():
        others = {k: v for k, v in banked.items() if k != cid}
        for f in script_mod.fresh_concept_fault(b, others,
                                                where="bank"):
            reject("law.fresh_concept: %s is one idea already told "
                   "elsewhere" % cid)


def _novelty_pass(beliefs: dict, picked: list[dict], reject) -> list[dict]:
    """The same-idea judge, one verdict per distinct concept (v12).

    Each concept is shown beside its NEAREST banked neighbours -- global
    corpus memory, not a recency window -- and must be separable from them
    by job or insight, not by wording. A failed concept takes its whole
    cluster with it, matching how the concept ceiling rejects. Verdicts are
    content-addressed, so re-runs are free.
    """
    if not beliefs or not picked:
        return picked
    all_b = {k: v[0] for k, v in beliefs.items()}
    by_cid = {script_mod.concept_id(b): b for b in all_b.values()}
    cases: dict[str, tuple[dict, dict]] = {}
    for key, (b, ids) in beliefs.items():
        cid = script_mod.concept_id(b)
        near_ids = judge_mod.nearest_concepts(
            b, {i: v for i, v in by_cid.items() if i != cid}, cid,
            limit=5)
        cases[key] = (b, {i: by_cid[i] for i in near_ids})
    verdicts = judge_mod.novelty_judge(cases, CFG)
    dead = set()
    for key, (b, ids) in beliefs.items():
        why = judge_mod.novelty_failed(verdicts.get(key))
        if why:
            dead.add(key)
            reject("%s (%d video(s))" % (why, len(ids)))
    return [s for s in picked
            if json.dumps(s.get("belief") or {}, sort_keys=True)
            not in dead]


def generate(n: int, hooks: int = DEFAULT_HOOKS, unsigned: bool = False,
             judge: bool = True, tier2: bool = True
             ) -> tuple[list[dict], dict[str, int]]:
    """Every (body x opening) that passes, best-spread first, capped at [n].

    No caps, no dedup and no ranking: every candidate is hand-written -- a
    paragraph in `corpus.py` or a skeleton in `scenario_demos.py` asked about
    one configuration -- so there is nothing to rank and nothing to
    deduplicate. The id is the primary key and uniqueness is structural.

    [hooks] is the CEILING on openings per body rather than the count. Each
    body deals `hooks_for` in [HOOKS_MIN, HOOKS_MAX], capped by what its
    author actually wrote, so the hook A/B has variance in it instead of being
    the same constant spend on every video in the bank.

    **The judge is on by default, and it runs AFTER the spread**, in four
    stages, cheapest first: the concept ceiling (one verdict per distinct
    belief -- a mediocre idea stops costing anything here), the same-idea
    judge (v12: each concept beside its five nearest banked neighbours must
    be separable by job or insight), the plain-language translator, and the
    prose judge. Judging every candidate was affordable when the bank was
    fifty tellings and is not when Tier 2 supplies five hundred bodies: a
    `--n 40` build would have paid for four hundred and sixty verdicts it
    then threw away. So the batch is dealt first and judged second, and a
    batch can come back short of [n] when a stage rejects something. Short
    is the correct outcome: the alternative is quietly posting what the
    judge failed.
    """
    kept, rejects = [], {}

    def reject(reason: str) -> None:
        rejects[reason] = rejects.get(reason, 0) + 1

    records: dict[str, dict] = {}
    # Every body that will be built, both tiers -- and the freshness sweep
    # runs over the same set, since a concept told anywhere is told.
    raw_records: list[dict] = []
    for story in stories():
        body_id = "%s__%s" % (story["story_id"], story["frame"])
        if not story["signed"] and not unsigned:
            reject("anecdote nobody has signed off (Phase 0.4)")
            continue
        records[body_id] = story
        raw_records.append(story)
    if tier2:
        import scenario_demos                                  # noqa: PLC0415
        for story in scenario_demos.bodies():
            body_id = "%s__%s" % (story["story_id"], story["frame"])
            records[body_id] = story
            raw_records.append(story)

    # NOVELTY, deterministic half (v12): the bank may not tell one concept
    # twice, whatever the wording does. Runs before anything is dealt so a
    # duplicated territory costs nothing downstream.
    _freshness_rejects(raw_records, reject)

    for story in raw_records:
        body_id = "%s__%s" % (story["story_id"], story["frame"])
        want = min(hooks, hooks_for(body_id, 1 + len(story["hooks"])))
        openings = [""] + list(story["hooks"])[: max(0, want - 1)]
        for hi, hook in enumerate(openings):
            s = build(story, hook, hi)
            problems = check(s)
            if problems:
                reject(problems[0])
                continue
            kept.append(s)

    picked = _spread(kept, n)
    if judge and picked:
        # THE CONCEPT CEILING, v7. The idea is judged BEFORE any prose is,
        # so a batch stops spending verdicts on paragraphs whose concept was
        # never worth writing. One verdict per distinct belief object; every
        # script carrying a failed concept is rejected together.
        beliefs: dict[str, tuple[dict, list[str]]] = {}
        ordered: list[str] = []
        for s in picked:
            b = s.get("belief") or {}
            key = json.dumps(b, sort_keys=True)
            if key not in beliefs:
                beliefs[key] = (b, [])
                ordered.append(key)
            beliefs[key][1].append(s["id"])
        concepts = judge_mod.concept_judge(
            {k: beliefs[k][0] for k in ordered}, CFG)
        survivors = []
        for s in picked:
            key = json.dumps(s.get("belief") or {}, sort_keys=True)
            why = judge_mod.concept_failed(concepts.get(key))
            if why:
                reject(why)
                continue
            survivors.append(s)
        picked = _novelty_pass(beliefs, survivors, reject)
        picked = _translate_pass(picked, records, reject)

    if judge and picked:
        verdicts = judge_mod.judge(picked, CFG)
        survivors = []
        for s in picked:
            why = judge_mod.failed(
                verdicts.get(s["id"]), tier=s.get("tier", 1),
                text=" ".join(b["text"] for b in s["beats"]),
                brand=CFG.brand())
            if why:
                reject(why)
                continue
            survivors.append(s)
        picked = survivors

    return picked, rejects


def _translate_pass(picked: list[dict], records: dict[str, dict],
                    reject) -> list[dict]:
    """The plain-language pass, v10: idea language out, expression in.

    Runs once per BODY between the concept ceiling and the prose judge, so
    the copy a viewer hears is the most ordinary version of itself before
    anybody scores it. Every rewrite is held to the deterministic contract
    (`translation_faults`: numbers, person, names, world word, length) and
    then to the meaning-preservation judge; anything that drifts falls back
    to the human paragraph rather than shipping -- the translator may only
    improve, never replace. A body that translates cleanly re-cuts and
    re-checks ALL of its hook siblings through the full structural gate
    before any of them move on.
    """
    bodies: dict[str, str] = {}
    for s in picked:
        bid = s.get("body_id") or s["id"]
        bodies.setdefault(bid, records[bid]["text"])
    rewrites = judge_mod.translate(bodies, CFG)

    out, done = [], {}
    for s in picked:
        bid = s.get("body_id") or s["id"]
        if bid in done:
            if not done[bid]:
                out.append(s)
                continue
            rebuilt = _rebuilt(s, records[bid], done[bid])
            # Every sibling re-cut from the rewrite goes back through the
            # gate, not just the first -- a variant that swaps its opening
            # can trip a rule the parent did not.
            problems = check(rebuilt)
            if problems:
                print("  translator: %s sibling rejected by %s"
                      % (bid, problems[0][:60]))
                out.append(s)
                continue
            out.append(rebuilt)
            continue
        old_text = bodies[bid]
        new_text = (rewrites.get(bid) or "").strip()
        faults = [] if new_text else ["no usable rewrite came back"]
        if new_text:
            faults = judge_mod.translation_faults(old_text, new_text, CFG)
            if not faults:
                fault = judge_mod.meaning_fault(old_text, new_text, CFG)
                if fault:
                    faults.append("meaning: %s" % fault)
        if faults:
            print("  translator: %s kept the human text (%s)"
                  % (bid, faults[0][:70]))
            done[bid] = ""
            out.append(s)
            continue
        print("  translator: %s rewritten in plain language" % bid)
        rebuilt = _rebuilt(s, records[bid], new_text)
        problems = check(rebuilt)
        if problems:
            # The rewrite reads better but fails a structural gate -- the
            # human paragraph passed this exact gate, so it ships instead.
            print("  translator: %s rewrite rejected by %s"
                  % (bid, problems[0][:60]))
            done[bid] = ""
            out.append(s)
            continue
        done[bid] = new_text
        out.append(rebuilt)
    return out


def _rebuilt(spec: dict, record: dict, new_text: str) -> dict:
    """One sibling spec re-cut from its body's rewritten paragraph."""
    rec = dict(record)
    rec["text"] = new_text
    variant = str(spec.get("variant") or "")
    hi = int(variant[1:]) if variant.startswith("h") else 0
    s = build(rec, str(spec.get("hook") or ""), hi)
    s["translated"] = True
    return s


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--n", type=int, default=50)
    ap.add_argument("--hooks", type=int, default=DEFAULT_HOOKS,
                    help="openings per telling (1 = the paragraph as written)")
    ap.add_argument("--unsigned", action="store_true",
                    help="include anecdotes nobody has confirmed happened")
    ap.add_argument("--no-judge", action="store_true",
                    help="skip the four questions. A bank built without them "
                         "is not the same bank")
    args = ap.parse_args()

    kept, rejects = generate(args.n, hooks=args.hooks, unsigned=args.unsigned,
                             judge=not args.no_judge)
    SCRIPTS.mkdir(parents=True, exist_ok=True)
    for old in SCRIPTS.glob("*.json"):
        old.unlink()
    for s in kept:
        (SCRIPTS / f"{s['id']}.json").write_text(
            json.dumps(s, indent=2, ensure_ascii=False), encoding="utf-8")

    print(f"kept {len(kept)} scripts -> content/scripts/")
    if kept:
        print(f"  stories used: {len({s['story_id'] for s in kept})}/{len(STORIES)}")
        print(f"  frames used:  {len({s['frame'] for s in kept})}")
        print(f"  concepts in batch: {len({s['concept_id'] for s in kept})}")
        secs = sorted(seconds(s) for s in kept)
        print(f"  length {secs[0]:.0f}-{secs[-1]:.0f}s, "
              f"median {secs[len(secs) // 2]:.0f}s")
    if len(kept) < args.n:
        # The objective is N publishable videos at maximal creative
        # distance, not N videos. A short bank says so out loud rather than
        # padding itself with a territory the corpus already tells.
        freshness = sum(v for k, v in rejects.items()
                        if k.startswith("law.fresh_concept")
                        or k.startswith("novelty:"))
        print(f"  SHORT OF THE TARGET ({len(kept)}/{args.n}).")
        if freshness:
            print("  No qualified novel concept found for every slot -- "
                  "write another territory (a skeleton with its own belief "
                  "in scenario_demos.py), do not reword an existing one.")
    print("rejected:")
    for reason, count in sorted(rejects.items(), key=lambda kv: -kv[1]):
        print(f"  {count:5d}  {reason[:110]}")


def demo() -> None:
    """The contracts this file still owns: the cut, the spec, and the deal.

    The GATE's mutation tests are not here any more and that is the point of
    the rebuild: they are fixtures in `register/fixtures.json`, they run for
    all three apps, and `python register.py` is the one command that proves
    the taxonomy. What is left below is what only Vantera can check.
    """
    story = next(t for t in stories()
                 if t["story_id"] == "battery_full_water_empty"
                 and t["frame"] == "you")
    s = build(story)

    # The paragraph, as beats. One per sentence, the first is the hook, the
    # name lands near the end on its own card, everything else is footage.
    # v10 reauthoring: six sentences -- situation, contradiction, cause,
    # turn, mechanism, outcome. The v8 eight-beat shape carried three
    # restatements of "the water ran out"; the plain-language pass cut them.
    assert len(s["beats"]) == 6, [b["text"] for b in s["beats"]]
    assert s["beats"][0]["role"] == "hook" and s["beats"][1]["role"] == "line"
    # THE CARD IS GONE. The name is said over the app being held -- the same
    # two seconds spent on the shot that could make somebody download it,
    # instead of on a wordmark alone on a coloured field. `spec.BEAT_VISUALS`
    # is what makes it unreachable; this is the local proof that Vantera's own
    # cut no longer contains one.
    assert not any(b["visual"] == "brand_card" for b in s["beats"])
    assert {b["visual"] for b in s["beats"]} <= {"broll", "app"}
    turn = next(i for i, b in enumerate(s["beats"]) if WORDMARK in b["text"])
    assert s["beats"][turn]["visual"] == "app", "the name lands over the app"
    # v11: the turn may be the frame's capability line or this resource's
    # user-outcome line -- battery is fresh water, so either table entry.
    assert s["beats"][turn]["text"].rstrip(".") in {
        CFG.turn_for("you").rstrip("."), CFG.outcome_for("fresh").rstrip("."),
    }, s["beats"][turn]["text"]
    # ...and the hold the card used to get moved to the beat that has to be
    # remembered: the number arriving, one sentence later.
    assert s["beats"][turn + 1].get("payoff_shot")
    assert beat_seconds(s["beats"][turn + 1]) > beat_seconds(
        dict(s["beats"][turn + 1], payoff_shot=False)), (
        "the payoff beat gets no hold -- >=2s legible is the Tier 2 contract")
    assert s["id"] == "battery_full_water_empty__you" and s["variant"] == ""
    assert s["hook"] == s["beats"][0]["text"]

    # PHASE 1, THE WHOLE POINT: a spec carries the paragraph it was cut from,
    # its hash, and no field the old assembler needed. Both halves matter --
    # the schema stops the fields coming back, and provenance stops the beats
    # drifting from the prose while the fields stay clean.
    assert not spec_mod.validate(s), spec_mod.validate(s)
    assert not spec_mod.provenance(s), spec_mod.provenance(s)
    assert s["_paragraph"] == story["text"]
    for banned in ("_pain_voice", "_claim_text", "offer_id", "has_offer"):
        assert banned not in s, f"{banned} is back in the spec"
        assert spec_mod.validate(dict(s, **{banned: "x"})), (
            f"the schema let {banned} through")
    forged = dict(s, beats=[dict(b) for b in s["beats"]])
    forged["beats"][2]["text"] = "Ferries book up solid in August."
    assert spec_mod.provenance(forged), "an assembled beat passed provenance"

    # The fixture itself must pass, or every assertion below is meaningless.
    assert check(s) == [], check(s)

    # SIBLINGS. `render`'s segment cache and `batch`'s grouping both depend on
    # this contract exactly: same body_id, only beat 0 differs.
    sib = build(story, story["hooks"][0], 1)
    assert sib["id"] == f"{s['id']}~h1" and sib["variant"] == "h1"
    assert sib["body_id"] == s["body_id"] == s["id"]
    assert sib["beats"][1:] == s["beats"][1:], "only the opening may change"
    assert sib["beats"][0]["text"] == story["hooks"][0] == sib["hook"]
    assert check(sib) == [], check(sib)
    # ...and an opening nobody authored cannot be smuggled in through it.
    smuggled = dict(sib, beats=[dict(b) for b in sib["beats"]])
    smuggled["beats"][0] = {**smuggled["beats"][0],
                            "text": "POV: your van knows the day."}
    assert spec_mod.provenance(smuggled), "an unauthored opening passed"

    # THE REAL SWEEP: every signed telling and every one of its openings must
    # actually reach the bank. A rejected candidate is not one of thousands
    # any more -- it is a story somebody wrote by hand that would silently
    # never render.
    # Tier 1 only for this sweep: `scenario_demos` runs its own, over every
    # configuration, and folding them in here would make a corpus failure and
    # a skeleton failure look identical in the output.
    kept, rejects = generate(10000, hooks=HOOKS_MAX, judge=False, tier2=False)
    signed = [t for t in stories() if t["signed"]]
    starved = {t["story_id"] for t in signed} - {k["story_id"] for k in kept}
    assert not starved, f"signed stories that never render: {sorted(starved)}"
    assert set(rejects) <= {"anecdote nobody has signed off (Phase 0.4)"}, (
        f"signed tellings were rejected: {rejects}")

    # THE HOOK BAND. Every body deals three to five openings, capped by what
    # its author wrote, and the same body deals the same hand every run --
    # a batch that reshuffles its own experiment between runs cannot be
    # measured across them.
    dealt = Counter(k["body_id"] for k in kept)
    assert min(dealt.values()) >= min(HOOKS_MIN, 4), dealt.most_common()[-3:]
    assert max(dealt.values()) <= HOOKS_MAX, dealt.most_common(3)
    assert len(set(dealt.values())) > 1, (
        "every body dealt the same number of openings -- the band is a "
        "constant again, and a constant is not an experiment")
    again, _ = generate(10000, hooks=HOOKS_MAX, judge=False, tier2=False)
    assert [k["id"] for k in again] == [k["id"] for k in kept], (
        "two runs dealt different hands")
    assert hooks_for("x", authored=2) == 2, "capped by what was authored"

    # A small batch has to span stories rather than spend itself on one. One
    # slot in three is a hook test, so a twelve-video batch is eight stories
    # plus four openings of stories it already has. Eight is the floor.
    small, _ = generate(12, judge=False, tier2=False)
    assert len({x["story_id"] for x in small}) >= 8, (
        f"a 12-video batch spanned {len({x['story_id'] for x in small})} stories")
    assert max(Counter(x["story_id"] for x in small).values()) <= 2, (
        "a twelve-video batch leans on one story")

    # THE DEAL. A batch is mostly different stories AND contains the hook test
    # -- the old rule spent every body before any alternate, so the first
    # fifty videos contained no experiment at all.
    fifty, _ = generate(50, judge=False, tier2=False)
    alts = [x for x in fifty if x["variant"]]
    bodies = len({t["story_id"] + t["frame"] for t in signed})
    assert len({x["body_id"] for x in fifty}) >= min(25, bodies), (
        f"a 50-video batch was only {len({x['body_id'] for x in fifty})} bodies")
    # One slot in three is an opening test -- unless the batch is bigger than
    # the corpus, and with the anecdotes held for sign-off it is: 30 bodies
    # cannot fill 50 slots, so every slot past the thirtieth is an alternate
    # by arithmetic rather than by policy. Both bounds are stated because
    # "none at all" is the failure this deal was written to stop.
    ceiling = max(len(fifty) // 3, len(fifty) - bodies)
    assert 8 <= len(alts) <= ceiling, (
        f"{len(alts)} of 50 are alternate openings, ceiling {ceiling} at "
        f"{bodies} bodies")
    assert len({x["frame"] for x in fifty}) >= 2, "a batch has to span frames"
    for i, x in enumerate(fifty):
        prior = [y["body_id"] for y in fifty[max(0, i - MIN_SIBLING_GAP):i]]
        assert x["body_id"] not in prior, (
            f"{x['id']} is {MIN_SIBLING_GAP} or fewer posts after its sibling")

    # NOVELTY IN THE DEAL (v12): every spec carries its concept id, and a
    # batch spreads over CONCEPTS, not story names. A mixed batch must span
    # more territories than stories-per-concept would allow by accident --
    # with one concept per Tier-1 story and seven skeleton territories,
    # a 50-slot draw has to reach well past a single territory's supply.
    all_specs, _ = generate(10 ** 6, judge=False)
    concepts = {}
    for s in all_specs:
        concepts.setdefault(s["concept_id"], set()).add(s["story_id"])
    assert len(concepts) >= 25, (
        f"the bank collapsed to {len(concepts)} concepts")
    big = max(len(v) for v in concepts.values())
    assert big <= len(all_specs) * 0.35, (
        f"one concept owns {big} of {len(all_specs)} specs")
    mixed_batch, _ = generate(24, judge=False)
    spanned = len({x["concept_id"] for x in mixed_batch})
    assert spanned >= min(8, len(concepts)), (
        f"a 24-video batch touched only {spanned} territories")

    # FRESHNESS BITES: a near-twin of an existing concept under a new story
    # id is one idea twice, and the bank-wide sweep says so before anything
    # is dealt -- while the real corpus stays clean.
    base = next(t for t in stories()
                if t["story_id"] == "battery_full_water_empty")
    twin_belief = dict(base["belief"],
                       thinks="Power is what ends every van trip early.")
    dup_story = dict(base, story_id="dup_probe", belief=twin_belief)
    rejects: dict[str, int] = {}

    def rej(reason: str) -> None:
        rejects[reason] = rejects.get(reason, 0) + 1

    _freshness_rejects([base, dup_story], rej)
    assert any(r.startswith("law.fresh_concept") for r in rejects), rejects

    clean_rejects: dict[str, int] = {}

    def rej2(reason: str) -> None:
        clean_rejects[reason] = clean_rejects.get(reason, 0) + 1

    _freshness_rejects(list(stories()), rej2)
    assert not any(k.startswith("law.fresh_concept")
                   for k in clean_rejects), (
        "the real corpus trips its own freshness gate")

    # THE ANCHOR CADENCE, at deal time. Tier 2's supply is combinatorial and
    # Tier 1's is a person's life, so a deal that just took the best-spread
    # candidates would be forty scenario demos and no anchors -- and a bank
    # with no anchors in it cannot be scheduled into compliance afterwards.
    mixed = _anchor_mix([{"tier": 2, "id": "b%d" % i} for i in range(20)]
                        + [{"tier": 1, "id": "a%d" % i} for i in range(4)])
    assert mixed[0]["tier"] == 1, "the first slot of a batch is an anchor"
    # ...while the anchors last. Past the last one the run is as long as the
    # Tier 2 tail, and no arrangement can fix that -- four anchors cannot
    # cover twenty four slots at one in five. That gap is real and it is
    # `mixer.schedule`'s job to say so out loud rather than this function's to
    # hide by holding volume back.
    last = max(i for i, x in enumerate(mixed) if x["tier"] == 1)
    run = 0
    for x in mixed[:last + 1]:
        run = 0 if x["tier"] == 1 else run + 1
        assert run < ANCHOR_EVERY, "%d posts without an anchor" % run
    assert sum(1 for x in mixed if x["tier"] == 1) == 4, "an anchor was dropped"
    assert len(mixed) == 24, "the mix must not lose or duplicate a body"

    # PHASE 0.4: an anecdote nobody has confirmed does not ship, and the
    # reason it does not ship is not that it failed anything.
    default, why = generate(20, judge=False, tier2=False)
    assert len(default) == 20, f"a default build is empty: {why}"
    assert not {x["frame"] for x in default} & set(CFG.anecdotal()), (
        f"unsigned anecdotes shipped: {[x['id'] for x in default][:3]}")
    assert any("signed off" in r for r in why), why

    # LAW 5 -- THE SCRIPT IS A SHOT LIST. Signed tellings plan cleanly: the
    # hook holds one shot, the payoff pins the days-number screen, and a
    # line that names nothing photographable holds the shot before it. And
    # the gate bites on a spec whose payoff plans away from the product.
    import render as render_mod                              # noqa: PLC0415
    for t in [x for x in stories() if x["signed"]][:6]:
        s = build(t)
        assert render_mod.shot_list_faults(s) == [], (
            f"{t['story_id']}/{t['frame']}: {render_mod.shot_list_faults(s)}")
    good = build(next(x for x in stories() if x["signed"]))
    plans = render_mod.shot_plan(good)
    assert plans[0]["motion"] == "hold", "the hook must plan one held shot"
    payoff = next(p for p, b in zip(plans, good["beats"])
                  if b.get("payoff_shot"))
    assert payoff.get("payoff") and payoff["visual"] == "app", (
        "the payoff beat must plan the days number on the app")
    broken = dict(good, beats=[dict(b) for b in good["beats"]])
    for b in broken["beats"]:
        if b.get("payoff_shot"):
            b["visual"] = "broll"
    assert render_mod.shot_list_faults(broken), (
        "a payoff planned off the product passed as a shot list")
    print(f"scripts demo ok - {len(kept)} specs from {len(signed)} signed "
          f"tellings, {len(STORIES)} stories")


if __name__ == "__main__":
    demo()
    main()
