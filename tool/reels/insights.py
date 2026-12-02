"""What the bank is telling you, once a day: what to kill, what to clone,
which gate is eating the corpus.

    python tool/reels/insights.py                 # the daily read
    python tool/reels/insights.py --gates         # reject rates only

Three questions, and they are deliberately the only three. `batch.py report`
already ranks the deliberate axes for whoever wants to browse; this file
exists to produce ACTIONS, because a table nobody acts on is a table nobody
reads twice.

## Kill at 48 hours, clone at 7 days

The two clocks are different because the two signals arrive at different
times. Whether a video is going to be watched is settled inside two days --
the platforms decide early and a post that has not moved by then is not going
to. Whether it converts takes a week, because installs trail views by however
long it takes somebody to be somewhere they can be bothered.

So: at 48 hours a post is judged on **hold**, and a post below its account's
median hold is killed -- taken out of rotation, and its body marked so the
next batch does not spend renders on more openings of it. At 7 days a post is
judged on **installs per ten thousand views**, and one above its account's
median is cloned -- the same body dealt its remaining openings, the same
scenario family dealt its other configurations, the same style seed spent
again.

**Per-account medians, not absolute thresholds.** A 32% hold is excellent on
one account and unremarkable on another, and a fixed number encodes whichever
account happened to be posting when somebody picked it. The median is what
makes "this one did better than the others" mean the same thing on a
three-week-old account and a three-year-old one -- and it is what stops a
platform-wide slump reading as fifty individually bad videos.

Medians need a cohort to be a median of: below [MIN_COHORT] posts on an
account, the verdict is `hold` and says so. Ranking four videos against each
other is astrology.

## Reject rates, and the 40% rule

Every gate that fires is a sentence somebody wrote and cannot ship. One gate
firing on two fifths of the corpus is not a corpus problem; it is a rule the
writing brief never taught, and the fix belongs in the brief rather than in
fifty individual rewrites. `content_engine.md`: "a gate above 40% moves its
lesson into the brief."

So gates over [BRIEF_THRESHOLD] are written into `tool/reels/LESSONS.md`, in
prose, **with no example**. That is not an omission. The whole reason briefs
are linted (`selftest.briefs`) is that exemplars teach harder than rules do --
so a lesson illustrated with the rejected line would teach the defect it
exists to stop, in the one place the generator is guaranteed to read.
"""

from __future__ import annotations

import argparse
import csv
import datetime as dt
from pathlib import Path

from common import BANK, CONTENT

STATS = CONTENT / "stats.csv"
MANIFEST = CONTENT / "manifest.csv"
OUT = CONTENT / "insights.md"
LESSONS = Path(__file__).resolve().parent / "LESSONS.md"

#: Hours before a post is judged on whether it was watched.
KILL_AFTER_H = 48
#: Days before it is judged on whether it converted.
CLONE_AFTER_D = 7

#: Below this many posts on an account, a median is astrology.
MIN_COHORT = 8

#: A gate firing on more than this share of candidates is a brief problem.
BRIEF_THRESHOLD = 0.40

#: What each gate would have to teach. Keyed by gate name, so a gate added to
#: the shared module without a line here shows up in the report as an explicit
#: gap rather than as silence -- which is the same argument `register`'s roll
#: call makes about fixtures.
LESSON = {
    "cold.opener": "Sentence one is judged with no context in about a "
                   "second. Sixteen words, somebody in it, the word van, and "
                   "one quantity or one thing at stake.",
    "cold.abstraction": "Name the thing. A sentence that survives having its "
                        "nouns deleted was never concrete enough to ship.",
    "cold.tour": "Say what the person walks out with, not what the app has.",
    "cold.speakable": "Write what a mouth says. A unit welded to a digit is "
                      "read out one character at a time.",
    "reg.formal": "Contractions. Nobody says it is.",
    "reg.adjacent": "Two sentences beside each other have to be about the "
                    "same thing. A topic change mid-paragraph is two videos.",
    "reg.anaphora": "A pronoun needs something to point at, in the sentence "
                    "before it and not four back.",
    "reg.bare_figure": "A figure needs its unit and the thing it measures. "
                       "Forty on its own is not a quantity.",
    "reg.connectives": "Vary them. A paragraph that pivots on the same word "
                       "four times has one joint doing every turn.",
    "reg.dangle": "Every sentence links to something -- backwards or "
                  "forwards. One that links neither way belongs to another "
                  "video.",
    "reg.exemplar": "A brief teaches what it demonstrates. An example that "
                    "breaks a rule teaches the break, harder than the rule "
                    "beside it.",
    "reg.headless": "A sentence needs a subject. Fragments read as captions, "
                    "and a caption in a throat is the tell.",
    "reg.idiom": "Say it the way somebody says it out loud, not the way it "
                 "would be written down.",
    "reg.passive": "Active. It was measured on somebody hides who did it, "
                   "and who did it is the whole story.",
    "reg.rhythm": "Vary the sentence lengths. Six of the same length in a "
                  "row is a list read aloud.",
    "reg.surface": "Product-internal words are for the code. Nobody types "
                   "entitlement into a search box.",
    "reg.world": "Sentence one says the world word. It is how the right "
                 "viewer self-selects and the search term the video rides.",
    "str.stock": "Say what you mean in the words a person would use. A "
                 "manufactured formula, or a quantity whose source is left "
                 "out, makes a viewer translate instead of listen.",
    "reg.narrator": "Somebody has to be in sentence one -- an I, a you, or a "
                    "named person. A scroller is evaluating a person.",
    "reg.causation": "A sentence claiming a cause has to share a noun or a "
                     "person with something before it. Typing so is not "
                     "causation.",
    "reg.switch": "One telling, one speaker. A first-person paragraph does "
                  "not hand a sentence to the other person.",
    "reg.finite_verb": "Every sentence needs a verb, including the ones that "
                       "are lists of numbers.",
    "reg.trailer": "One reveal device per script. Two colons is a trailer.",
    "reg.biography": "A first-person claim needs an entry in the owner "
                     "registry. Cite it or cut it.",
    "story.restatement": "A sentence whose every word has already been said "
                         "is a sentence the viewer has already heard. Say "
                         "something new or cut it.",
    "story.query": "The words somebody searched for have to be in the video "
                   "that answers them, and the ones that are not the world "
                   "word have to land in the payoff.",
    "str.close": "Name, availability and what to press get one sentence "
                 "between them. Three of six on admin is an announcement "
                 "with a story stapled to the front.",
    "story.resolution": "The ending may not re-perform the premise. Finish "
                        "somewhere the opening was not already standing.",
    "t1.spine": "An anchor tells an incident: a time it happened and "
                "something that happened, before the turn.",
    "t1.deletion": "Every middle sentence has to be load-bearing. If the "
                   "paragraph still reads without it, it was written for "
                   "another video.",
    "t1.turn_form": "Name the app in a sentence somebody would say. This is "
                    "X is a label.",
    "t1.hypothetical": "A frame with no incident behind it may describe and "
                       "may not count. Numbers belong to things that "
                       "happened.",
    "t2.person": "Tier 2 has no I in it. The event happens in the recording, "
                 "so nobody is claiming it happened to them.",
    "t2.question": "Tier 2 opens on the question. That is the cold open.",
    "t2.retell": "Tier 2 has to answer three things out loud: the question, "
                 "what the screen showed, what came out.",
    "spec.provenance": "Beats are cut from the paragraph. Editing a beat and "
                       "back-forming the prose is the assembler returning.",
    "story.arithmetic": "Two numbers in one telling have to add up. A rate "
                        "and a tank size imply a number of days, and the "
                        "telling has to say that one.",
    "cold.gloss": "Van vocabulary is explained in the breath it is used in. "
                  "A gloss two sentences later arrives after the viewer "
                  "decided this was not for them.",
    "hon.claim_fit": "Say only what the app does. Every claim has to match a "
                     "capability the story declared.",
    "hon.commissioned": "Got X to count it reads as commissioning somebody "
                        "else's app. Built it, or there is an app for this.",
    "hon.free": "Never free. There is a trial, and calling the app free is "
                "the one claim a store listing contradicts on sight.",
    "hon.slot": "An unfilled slot reached the copy. That is the assembler, "
                "and there are no slots any more.",
    "hon.stat": "A number about the world needs its source beside it. A "
                "number off the screen does not, which is the point of Tier 2.",
    "hon.store": "Price, trial and store language belong on the end card and "
                 "nowhere else. Saying it twice turns a story into an advert.",
    "hon.superlative": "No superlatives about the product. Best spot of the "
                       "year is a van owner talking; best app is a claim.",
    "story.facts": "Retellings vary the frame and never the facts. If the "
                   "owner pinned forty litres, it is forty in every telling.",
    "story.timeline": "Events in the order the owner wrote them down. A "
                      "reordered incident is a different incident.",
    "str.loop": "The last frame is the first frame, so a rewatch costs "
                "nothing.",
    "str.name": "The name lands at the resolution, spoken over the app in a "
                "hand.",
    "str.payoff": "Exactly one screen the viewer would download. Two payoffs "
                  "is no payoff.",
    "str.reveal": "The picture may not answer what the words are still "
                  "asking. B-roll until the turn.",
    "str.reveal_tell": "The product completes the thought the viewer is "
                       "already having. It never arrives on a hinge a "
                       "hundred adverts have used; answer the question the "
                       "line before it raised.",
    "cold.hook_abstract": "Open on something happening to somebody. A first "
                          "sentence standing on the shape of a process "
                          "instead of an event gives a stranger nothing to "
                          "enter.",
    "str.turn": "The turn is this frame's turn, off the frame table. A frame "
                "that claims authorship it does not have is the loudest lie "
                "the format can tell.",
    "str.voice": "A synthesised voice may not speak a first-person authorship "
                 "claim. Record it, or use a frame that claims nobody's "
                 "anecdote.",
    "t1.surrogate": "A share-routed close needs a beat where the teller does "
                    "the sharing on screen. Nobody forwards a faceless "
                    "product video into their relationship.",
    "law.one_idea": "One idea per video. If a cluster of sentences shares no "
                    "noun, no quantity and no pronoun with the rest, it was "
                    "written for another video -- cut it or write the video "
                    "it belongs to.",
    "law.universal": "Open on the life, not the lexicon. A night, a drive, a "
                     "cost, a person doing something ordinary is what buys a "
                     "stranger entry; the niche narrows after sentence one.",
    "law.payoff": "The product is the payoff, never the subject. Nothing "
                  "names it before the turn; the problem earns the turn.",
    "law.stakes": "A payoff number has to arrive with its consequence: a "
                  "weekend kept, a trip that happens, money not spent "
                  "twice. Precision alone is a dashboard readout.",
    "law.belief": "One video = one changed belief. Finish the compression "
                  "before writing -- You think X. But actually Y. So you "
                  "need Z. -- and write the script that delivers it; no "
                  "strong compression, no script yet.",
    "law.question_first": "The product answers a question the viewer is "
                          "already asking. Plant the declared question in "
                          "the pre-turn story -- an answer to a question "
                          "nobody asked yet is an advert's setup.",
    "law.gap_open": "When the concept promises numbers -- five nights "
                    "assumed, three delivered -- sentence one carries them. "
                    "Open inside the gap, not beside it.",
    "law.fresh_concept": "One idea belongs to one territory in the bank. "
                         "Change at least two of situation, psychology, "
                         "insight and product role -- or find a question "
                         "nobody has asked yet; rewording an old answer is "
                         "the old video twice.",
    "truth.figures": "Every figure in a scenario body comes off the locked "
                     "configuration or its outcome file. A number neither "
                     "answers for is a voice contradicting the screen.",
    "law.shot_list": "The script is the shot list. Every beat plans one "
                     "picture before anything renders; the payoff pins the "
                     "days-number screen and the hook holds one shot.",
    "video": "The band is twenty to thirty-five seconds against the slowest "
             "voice. Shorten the sentences, not the pauses.",
}


# --------------------------------------------------------------------------
# Reject rates
# --------------------------------------------------------------------------

def reject_rates() -> tuple[dict[str, int], int]:
    """Every gate finding over every candidate the engine can write today.

    Recomputed rather than logged. A rejects log would record what the gates
    said on the day somebody last ran a build, and the number worth knowing is
    what they say about the corpus as it stands -- which is four seconds of
    work and cannot go stale.

    Counts EVERY finding on a spec, not the first. `scripts.generate` rejects
    on the first because one is enough to stop a render; a rate computed the
    same way would credit every failure to whichever gate happens to run
    earliest, and the whole point of the 40% rule is knowing which rule the
    brief never taught.
    """
    import scripts as scripts_mod                              # noqa: PLC0415

    counts: dict[str, int] = {}
    total = 0
    for story in scripts_mod.candidates(unsigned=True):
        body_id = "%s__%s" % (story["story_id"], story["frame"])
        want = scripts_mod.hooks_for(body_id, 1 + len(story["hooks"]))
        for hi, hook in enumerate([""] + list(story["hooks"])[:want - 1]):
            spec = scripts_mod.build(story, hook, hi)
            total += 1
            for gate in {f.split(" ")[0].rstrip(":") for f in
                         scripts_mod.check(spec)}:
                counts[gate] = counts.get(gate, 0) + 1
    return counts, total


def write_lessons(counts: dict[str, int], total: int) -> list[str]:
    """Gates over the threshold, as prose, into the brief. No examples."""
    over = sorted(((n / max(1, total), g) for g, n in counts.items()
                   if n / max(1, total) > BRIEF_THRESHOLD), reverse=True)
    lines = [
        "# Lessons",
        "",
        "GENERATED by `python tool/reels/insights.py`. Do not edit: the",
        "answers go in `corpus.py` and `scenario_demos.py`, and this file",
        "regenerates from what the gates are actually rejecting.",
        "",
        "A gate firing on more than %d%% of what the engine writes is not a"
        % int(BRIEF_THRESHOLD * 100),
        "corpus problem. It is a rule the brief never taught, and the fix",
        "belongs here rather than in fifty individual rewrites.",
        "",
        "**There are no examples in this file, on purpose.** Exemplars teach",
        "harder than rules do -- that is why `selftest` lints every one of",
        "them -- so a lesson illustrated with the line that failed would",
        "teach the defect, in the one place the writer is certain to read.",
        "",
    ]
    if not over:
        lines += ["Nothing is over the threshold. Every gate is rejecting a "
                  "minority of", "what is written, which is what a gate is "
                  "for.", ""]
    for rate, gate in over:
        lines += ["## %s -- %d%% of candidates" % (gate, round(rate * 100)),
                  "",
                  LESSON.get(gate, "No lesson written for this gate yet. It "
                                   "is rejecting more than a third of the "
                                   "corpus and nobody has said what to do "
                                   "instead; write that here."),
                  ""]
    LESSONS.write_text("\n".join(lines), encoding="utf-8")
    return [g for _, g in over]


# --------------------------------------------------------------------------
# Attribution discipline
# --------------------------------------------------------------------------

def pinned_discipline() -> tuple[int, int]:
    """(carried, banked): how many renders ship with their pinned comment.

    Brand-light attribution shows close to nothing in platform stats -- an
    organic post has no tappable link, so the install it earns is invisible
    beside the view. The measurable path is DISCIPLINE: every video carries
    a pinned comment that puts the name where a reply lands, and the share
    of the bank that actually has one is the number this file can hold
    somebody to. A comment nobody wrote cannot be posted twice.
    """
    ids: list[str] = []
    if MANIFEST.exists():
        with MANIFEST.open(encoding="utf-8") as fh:
            ids = [r["id"] for r in csv.DictReader(fh)
                   if (r.get("id") or "").strip()]
    carried = sum(1 for i in ids
                  if (BANK / i / "pinned_comment.txt").exists())
    return carried, len(ids)


def dial_lines() -> list[str]:
    """The active mixer dials, for the daily read."""
    import mixer                                              # noqa: PLC0415
    d = mixer.dials()
    return ["    anchor every %d posts | opener cooldown %d slots | "
            "sibling gap %d | %d posts/day"
            % (d["anchor_every"], d["opener_cooldown"], d["sibling_gap"],
               d["per_day"])]


# --------------------------------------------------------------------------
# Kill and clone
# --------------------------------------------------------------------------

STATS_FIELDS = ["id", "account", "platform", "date", "views", "viewed_3s",
                "completes", "installs"]


def _rows() -> list[dict]:
    """Stats joined to the manifest, aggregated per (video, account)."""
    if not STATS.exists() or not MANIFEST.exists():
        return []
    with MANIFEST.open(encoding="utf-8") as fh:
        manifest = {r["id"]: r for r in csv.DictReader(fh)}
    agg: dict[tuple, dict] = {}
    with STATS.open(encoding="utf-8") as fh:
        for row in csv.DictReader(fh):
            vid = (row.get("id") or "").strip()
            if not vid or vid not in manifest:
                continue
            # `account` defaults to the platform, so a stats file written
            # before accounts existed still reads as one cohort per platform
            # rather than as one giant cohort or as an error.
            acct = (row.get("account") or row.get("platform") or "?").strip()
            cell = agg.setdefault((vid, acct), {
                "id": vid, "account": acct, "first": None,
                **{k: 0 for k in ("views", "viewed_3s", "completes", "installs")},
                **{k: manifest[vid].get(k, "") for k in
                   ("tier", "body_id", "story_id", "frame", "variant", "hook",
                    "style", "scenario", "resource", "concept_id")},
            })
            for k in ("views", "viewed_3s", "completes", "installs"):
                try:
                    cell[k] += int(float(row.get(k) or 0))
                except ValueError:
                    pass
            try:
                seen = dt.date.fromisoformat((row.get("date") or "").strip())
                cell["first"] = min(cell["first"] or seen, seen)
            except ValueError:
                pass
    return list(agg.values())


def _median(values: list[float]) -> float:
    if not values:
        return 0.0
    s = sorted(values)
    mid = len(s) // 2
    return s[mid] if len(s) % 2 else (s[mid - 1] + s[mid]) / 2


def hold(r: dict) -> float:
    return 100.0 * r["viewed_3s"] / max(1, r["views"])


def installs_per_10k(r: dict) -> float:
    return 10000.0 * r["installs"] / max(1, r["views"])


def verdicts(rows: list[dict], today: dt.date | None = None) -> list[dict]:
    """kill / clone / hold, per post, against its own account's medians."""
    today = today or dt.date.today()
    by_account: dict[str, list[dict]] = {}
    for r in rows:
        by_account.setdefault(r["account"], []).append(r)

    out = []
    for account, cohort in by_account.items():
        med_hold = _median([hold(r) for r in cohort])
        med_inst = _median([installs_per_10k(r) for r in cohort])
        for r in cohort:
            age_d = (today - r["first"]).days if r["first"] else 0
            small = len(cohort) < MIN_COHORT
            verdict, why = "hold", ""
            if small:
                why = ("%d posts on %s -- a median needs %d"
                       % (len(cohort), account, MIN_COHORT))
            elif age_d * 24 >= KILL_AFTER_H and hold(r) < med_hold:
                verdict = "kill"
                why = ("held %.1f%% against this account's %.1f%% median, "
                       "%d days in" % (hold(r), med_hold, age_d))
            if (not small and age_d >= CLONE_AFTER_D
                    and installs_per_10k(r) > med_inst and med_inst > 0):
                # Clone wins over kill: a post nobody watched to the end but
                # that installed anyway is the most interesting thing in the
                # bank, and killing it for its hold would throw away the one
                # signal that pays for the whole exercise.
                verdict = "clone"
                why = ("%.0f installs per 10k against a %.0f median, %d days "
                       "in" % (installs_per_10k(r), med_inst, age_d))
            out.append({**r, "verdict": verdict, "why": why, "age_d": age_d,
                        "hold": hold(r), "inst": installs_per_10k(r)})
    return out


def clone_actions(v: dict) -> str:
    """What cloning this post actually means, in one line somebody can do."""
    if v.get("scenario"):
        return ("deal the other configurations of this skeleton -- "
                "scenario_demos.py, the axis that won here was %s"
                % v["scenario"])
    if v.get("variant"):
        return "this opening won: deal the rest of %s's openings" % v["body_id"]
    return ("write another telling of %s, and spend its remaining openings"
            % v["story_id"])


# --------------------------------------------------------------------------

def bootstrap() -> bool:
    """Creates an empty `stats.csv` if there is none. Returns True if it did.

    Both entry points call this, because the two of them behaving differently
    about a missing file is how somebody concludes the kill/clone half does
    not work -- it works, it has nothing to read.
    """
    if STATS.exists():
        return False
    STATS.parent.mkdir(parents=True, exist_ok=True)
    with STATS.open("w", encoding="utf-8", newline="") as fh:
        csv.DictWriter(fh, fieldnames=STATS_FIELDS).writeheader()
    return True


def report(today: dt.date | None = None) -> str:
    counts, total = reject_rates()
    over = write_lessons(counts, total)
    rows = _rows()
    v = verdicts(rows, today=today)

    lines = ["# Insights -- %s" % (today or dt.date.today()).isoformat(), ""]
    if not rows:
        lines += ["No platform stats yet. Paste them into "
                  "`content/stats.csv` -- one row per video per account per "
                  "paste, counts rather than percentages, repeats sum -- and "
                  "the kill/clone half of this report starts working. The "
                  "gate table below needs nothing.", ""]

    kills = [x for x in v if x["verdict"] == "kill"]
    clones = [x for x in v if x["verdict"] == "clone"]
    holds = [x for x in v if x["verdict"] == "hold"]

    lines += ["## Kill (%d)" % len(kills), ""]
    lines += ["Below the account median hold at %d hours. Out of rotation, "
              "and the body\nstops earning more openings." % KILL_AFTER_H, ""]
    for x in sorted(kills, key=lambda r: r["hold"])[:20]:
        lines.append("- `%s` tier %s -- %s" % (x["id"], x["tier"], x["why"]))
    if not kills:
        lines.append("- nothing")
    lines.append("")

    lines += ["## Clone (%d)" % len(clones), ""]
    lines += ["Above the account median on installs at %d days. Spend the "
              "axis again." % CLONE_AFTER_D, ""]
    for x in sorted(clones, key=lambda r: -r["inst"])[:20]:
        lines.append("- `%s` -- %s\n  - %s"
                     % (x["id"], x["why"], clone_actions(x)))
    if not clones:
        lines.append("- nothing")
    lines.append("")

    if holds:
        lines += ["## Hold (%d)" % len(holds), "",
                  "Too young, or too small a cohort to rank against.", ""]

    lines += ["## Gates", "",
              "%d candidate scripts checked. A gate over %d%% is a brief "
              "problem, not a\ncorpus problem -- see `tool/reels/LESSONS.md`."
              % (total, int(BRIEF_THRESHOLD * 100)), ""]
    for gate, n in sorted(counts.items(), key=lambda kv: -kv[1]):
        rate = n / max(1, total)
        bar = "#" * int(round(rate * 40))
        lines.append("    %-20s %5.1f%% %-40s %s"
                     % (gate, rate * 100, bar,
                        "-> LESSONS.md" if gate in over else ""))
    if not counts:
        lines.append("    every candidate passes every gate")
    lines.append("")

    lines += ["## Dials", ""] + dial_lines() + [""]

    have, banked = pinned_discipline()
    lines += ["## Attribution", "",
              "Platform installs read near zero for brand-light organic "
              "posts; the\nmeasurable path is pinned-comment discipline.",
              "",
              "    %d of %d banked videos carry a pinned comment"
              % (have, banked), ""]
    return "\n".join(lines)


def demo() -> None:
    """The verdicts, on a cohort with a known answer."""
    today = dt.date(2026, 3, 1)

    def row(i, views, three_s, installs, days, account="tiktok"):
        return {"id": "v%d" % i, "account": account, "views": views,
                "viewed_3s": three_s, "completes": 0, "installs": installs,
                "first": today - dt.timedelta(days=days), "tier": "2",
                "body_id": "b%d" % i, "story_id": "s%d" % i, "frame": "demo",
                "variant": "", "hook": "h", "style": "", "scenario": "",
                "resource": "fresh"}

    # A cohort of ten: nine ordinary, one that nobody watched and one that
    # converted. Ages chosen so both clocks are exercised.
    cohort = [row(i, 1000, 300 + i * 10, 2, 10) for i in range(9)]
    cohort.append(row(99, 1000, 50, 2, 10))          # nobody watched it
    cohort.append(row(98, 1000, 400, 40, 10))        # it converted
    out = {x["id"]: x for x in verdicts(cohort, today=today)}
    assert out["v99"]["verdict"] == "kill", out["v99"]
    assert out["v98"]["verdict"] == "clone", out["v98"]
    assert "median" in out["v99"]["why"]

    # A post that converts is CLONED even when its hold is bad. The most
    # interesting video in a bank is the one nobody finishes and everybody
    # installs from, and killing it on hold throws away the only signal that
    # pays for any of this.
    weird = list(cohort) + [row(97, 1000, 40, 60, 10)]
    assert {x["id"]: x for x in verdicts(weird, today=today)
            }["v97"]["verdict"] == "clone"

    # THE TWO CLOCKS. Nothing is judged before its signal has arrived.
    young = [row(i, 1000, 300 + i * 10, 2, 1) for i in range(9)]
    young.append(row(99, 1000, 50, 2, 1))
    assert all(x["verdict"] == "hold" for x in verdicts(young, today=today)), (
        "a one-day-old post was judged on hold")
    mid = [row(i, 1000, 300 + i * 10, 2, 3) for i in range(9)]
    mid.append(row(98, 1000, 400, 40, 3))
    got = {x["id"]: x for x in verdicts(mid, today=today)}
    assert got["v98"]["verdict"] != "clone", (
        "a three-day-old post was judged on installs")

    # PER-ACCOUNT MEDIANS. The same video is fine on one account and a kill on
    # another, and a fixed threshold would encode whichever account somebody
    # was looking at.
    two = ([row(i, 1000, 100 + i, 2, 10, account="a") for i in range(9)]
           + [row(50 + i, 1000, 900 - i, 2, 10, account="b") for i in range(9)])
    two.append(row(80, 1000, 300, 2, 10, account="a"))   # good on a
    two.append(row(81, 1000, 300, 2, 10, account="b"))   # bad on b
    got = {x["id"]: x for x in verdicts(two, today=today)}
    assert got["v80"]["verdict"] == "hold" and got["v81"]["verdict"] == "kill", (
        "the same numbers got the same verdict on two different accounts")

    # A cohort too small to rank is held, and says why. Four videos ranked
    # against each other is astrology.
    tiny = [row(i, 1000, 100, 0, 10) for i in range(3)]
    assert all(x["verdict"] == "hold" and "median needs" in x["why"]
               for x in verdicts(tiny, today=today))

    # EVERY LIVE GATE HAS A LESSON. Same doctrine as `register`'s roll call
    # and `script.demo`'s: a gate the shared module starts emitting, with
    # nothing here saying what to do instead, is a rule that can climb over
    # 40% of the corpus and produce a heading with an apology under it. The
    # gate list is a contract; so is this table.
    import os, re                                              # noqa: PLC0415
    import register_gate                                     # noqa: PLC0415
    home = os.path.dirname(os.path.abspath(register_gate.register.__file__))
    for module, prefixes in (("script.py", "cold|story|hon|str|per|t1|t2"
                              "|law|truth"),
                             ("register.py", "reg")):
        src = open(os.path.join(home, module), encoding="utf-8").read()
        pat = 'Finding\\(\\s*\\n?\\s*"((?:%s)\\.[a-z_]+)"' % prefixes
        emitted = set(re.findall(pat, src))
        missing = sorted(g for g in emitted if g not in LESSON)
        assert not missing, (
            "%s emits %s and no lesson says what to write instead"
            % (module, ", ".join(missing)))
    # The repo-local gates this package adds on top of the shared core.
    for local in ("law.shot_list",):
        assert local in LESSON, local

    # THE 40% RULE, on counts rather than on the live corpus.
    over = write_lessons({"cold.opener": 50, "reg.formal": 10}, 100)
    assert over == ["cold.opener"], over
    text = LESSONS.read_text(encoding="utf-8")
    assert "cold.opener" in text and "reg.formal" not in text
    assert "sixteen words" in text.lower()
    # No examples, ever: a lesson that quotes the rejected line teaches it.
    assert '"' not in text and "'" not in text.replace("engine's", ""), (
        "LESSONS.md is quoting something -- an exemplar in a brief teaches "
        "harder than the rule beside it")
    assert "GENERATED" in text
    print("insights demo ok - kill at %dh, clone at %dd, brief at %d%%"
          % (KILL_AFTER_H, CLONE_AFTER_D, int(BRIEF_THRESHOLD * 100)))


def main() -> int:
    ap = argparse.ArgumentParser(
        description=__doc__,
        formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--gates", action="store_true",
                    help="reject rates and LESSONS.md only")
    args = ap.parse_args()

    if args.gates:
        counts, total = reject_rates()
        over = write_lessons(counts, total)
        for gate, n in sorted(counts.items(), key=lambda kv: -kv[1]):
            print("  %-20s %5.1f%%  %s" % (gate, 100 * n / max(1, total),
                                           "-> LESSONS.md" if gate in over else ""))
        print("%d candidates checked, %d gate(s) over %d%% -> %s"
              % (total, len(over), int(BRIEF_THRESHOLD * 100), LESSONS))
        return 0

    if bootstrap():
        print("created %s -- paste platform stats into it: one row per video "
              "per account per paste, and repeats sum. Then re-run." % STATS)

    text = report()
    OUT.write_text(text, encoding="utf-8")
    print(text)
    print("-> %s and %s" % (OUT, LESSONS))
    return 0


if __name__ == "__main__":
    demo()
    raise SystemExit(main())
