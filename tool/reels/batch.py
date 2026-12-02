"""The foundry's front door: build a batch, index it, or re-tag its CTA.

    python tool/reels/batch.py build --n 50 --hooks 4   # stories -> videos
    python tool/reels/batch.py index               # rebuild manifest.csv
    python tool/reels/batch.py cta                 # swap the CTA across the bank

**`build` is resumable.** Anything already in `content/bank/` is skipped, so a
run that is interrupted -- or a `--n` that grows -- picks up where it stopped
instead of re-rendering what exists.

**`index` is the point of the whole exercise.** `manifest.csv` is one row per
video carrying `story_id`, `frame`, `variant`, `hook`, `voice`, `shots`,
`cuts_per_10s`, `hashtags`, `music`, `cta_variant` and `cover_variant`.
Nothing here measures conversion; that file is what makes it *measurable* the
week posting starts, by making every video an identified cell in a design
rather than an anonymous mp4 in a folder.

The three deliberate axes are which story, which retelling frame and which
opening -- `report` ranks by each. Everything else is a variable the render
seed seeds for free, and `cover_variant` and `hashtags` are the two that cost
nothing to vary and were uniform across the whole first bank.

**`cta` is why the end card was never burned into the body.** Each video is cut
at `body_seconds` -- an exact keyframe boundary, because every segment was
encoded separately -- and a freshly rendered end card is concatenated on. No
body is re-encoded. Filling in the App Store URL, whenever it exists, is this
one command against the entire bank.
"""

from __future__ import annotations

import argparse
import csv
import json
import re
import shutil
import subprocess
import sys
import time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

import render
import scripts as scripts_mod
from common import BANK, CONTENT, ROOT, SCRIPTS, WORK, duration, run

MANIFEST = CONTENT / "manifest.csv"

# Three deliberate axes -- which story, which retelling frame, which opening
# -- plus the incidental ones the render seed already varies for free. There
# is no `score` column any more: every script is hand-written, so a rubric
# would be a machine's opinion of a person's copy, and `stats.csv` is the
# only measurement that was ever going to settle it.
FIELDS = [
    # `tier` is first among the new ones because it is the axis every feed
    # rule reads: the mixer's anchor cadence, the pinned profile video, the
    # volume floor's two halves and the reject-rate tables all split on it,
    # and a manifest that made you re-derive it from the frame would have four
    # places deciding what an anchor is. `style` and `scenario` are the Tier 2
    # variables -- what the video looked like and which van was on screen.
    "id", "tier", "body_id", "story_id", "frame", "variant", "hook", "resource",
    # v12, the novelty layer's ledger columns. `concept_id` is which
    # territory the video belongs to (the mixer's cooldown gates on it);
    # `emotion` is the feeling the concept declares -- the pair that makes
    # "no consecutive posts share the same problem and feeling" checkable
    # instead of intended.
    "concept_id", "emotion",
    "scenario", "style",
    "voiced", "voice", "seconds", "shots", "cuts_per_10s",
    # `cover_variant` is which cover to POST -- a recommendation, not a
    # render decision; both cover files are always written.
    "cta_variant", "cover_variant", "hashtags", "comment_prompt", "music",
    "footage",
]

# Hand-pasted platform stats, joined to the manifest by `report`. Counts,
# not percentages -- percentages get mis-pasted. One row per video per
# platform per paste; repeats for the same id just sum.
STATS = CONTENT / "stats.csv"
STATS_FIELDS = ["id", "platform", "date", "views", "viewed_3s",
                "completes", "installs"]

# --------------------------------------------------------------------------
# Hashtags
# --------------------------------------------------------------------------
#
# Rotated per video, not fixed. The first bank put the identical six tags on
# all 120 posts, which is the clearest automation signal a platform gets from
# a burst of uploads from one account -- and it also means every post competes
# in exactly the same six places instead of spreading across the niche.
#
# The shape is the one that actually reaches people: a couple of broad tags for
# volume, the resource and format tags that make the post findable by someone
# with this specific problem, and a rotating tail out of the long list. Broad
# tags alone lose to a million other posts; niche tags alone reach nobody.

BROAD = ["#vanlife", "#vanbuild", "#campervan", "#vanlifeuk", "#vandwelling",
         "#vanconversion", "#selfbuild", "#campervanlife"]

RESOURCE_TAGS = {
    "fresh": ["#freshwater", "#watertank", "#offgridwater"],
    # #blackwater attracts sewage-adjacent content, not vans.
    "grey": ["#greywater", "#dumpstation", "#greytank"],
    "power": ["#vansolar", "#offgridpower", "#lithiumbattery", "#solarpanels"],
    "propane": ["#propane", "#vanheating", "#dieselheater"],
}

NICHE = [
    "#offgrid", "#offgridliving", "#vanlifeproblems", "#vanlifehacks",
    "#boondocking", "#wildcamping", "#overlanding", "#rvlife", "#nomadlife",
    "#4x4van", "#sprintervan", "#vanlifecommunity", "#tinyliving",
    "#vanlifediaries", "#solarpower", "#12voltlife",
    # How-to intent is install intent.
    "#vanlifetips", "#vanhacks",
]


# --------------------------------------------------------------------------
# Comment prompts
# --------------------------------------------------------------------------
#
# A question the viewer can answer without leaving the feed. Replies are the
# strongest ranking signal a post can earn, they cost nothing to ask for, and
# an account with no followers has no other way to earn distribution.
#
# Every one of these is on-topic on purpose. Generic bait ("agree?") brings
# replies from people who will never install anything; asking somebody to
# guess their own van's number brings replies from exactly the person who then
# wants to know the real one, which is the same desire the end card is trying
# to convert. The prompt and the offer are the same move made twice.
COMMENT_PROMPTS = [
    "How many days can your van actually go? Guess below.",
    "What runs out first in your build — water, grey, power or gas?",
    "Go on then: how many days do you think you'd last?",
    "Anyone else find out the hard way?",
    "What's your longest stint off-grid?",
    "My grey tank gets me first. Which one gets you?",
    "How far off do you reckon your guess is?",
    "Drop your van and your number and let's compare.",
]

# Resource-specific versions, which land harder when the video was about that
# resource. Picked over the general list whenever the pain has a resource.
RESOURCE_PROMPTS = {
    "fresh": ["How long does your fresh tank actually last you?",
              "How many litres a day do you reckon you use?"],
    "grey": ["Be honest — how often does grey water end your trip?",
             "Grey tank or fresh tank: which one sends you home?"],
    "power": ["How many amp hours are you running, and does it last?",
              "Did more solar actually buy you another day?"],
    "propane": ["How long does a bottle last you in winter?",
                "Anyone worked out their real winter burn rate?"],
}


STOP_WORDS = frozenset(
    "a an and are as at be but by do does for from how i if in is it its not of on "
    "or the that this to what which you your".split()
)


def _prompt_on_topic(prompt: str, script: dict) -> bool:
    """A prompt must share a content word with what the video actually says.

    The audit found a grey-tank prompt under a video that never mentions
    grey: the prompt and the video are supposed to be the same move made
    twice, and a prompt about content the viewer never saw is generic bait
    with extra steps. Scripts without beats (retag path) pass everything --
    their stored prompt already cleared this at render time.
    """
    beats = script.get("beats")
    if not beats:
        return True
    said = " ".join(b.get("text", "") for b in beats).lower()
    words = {w for w in re.findall(r"[a-z']+", prompt.lower())
             if w not in STOP_WORDS and len(w) > 2}
    return any(w in said for w in words)


def comment_prompt(script: dict, rng) -> str:
    """One on-topic question for the caption. Deterministic through [rng].

    Resource and guess prompts are filtered against the script's own words
    (see [_prompt_on_topic]); when nothing topical survives, the generic
    pool -- which references nothing specific -- is the fallback.
    """
    topical = [p for p in RESOURCE_PROMPTS.get(script.get("resource", ""), [])
               if _prompt_on_topic(p, script)]
    return rng.choice(topical + COMMENT_PROMPTS)


def hashtags(script: dict, rng, count: int = 9) -> list[str]:
    """A per-video tag set: broad reach, the right niche, a rotating tail.

    Deterministic through [rng], which `render` seeds from the video id -- so
    the same video always carries the same tags and the manifest can attribute
    reach to a tag set rather than to a coincidence.
    """
    picked = rng.sample(BROAD, 2)
    picked += RESOURCE_TAGS.get(script.get("resource", ""), [])[:2]
    picked += rng.sample(NICHE, max(0, count - len(picked)))
    # Order matters less than membership, but broad-first is how the eye reads
    # them and how the platforms truncate a long list.
    return list(dict.fromkeys(picked))[:count]


# --------------------------------------------------------------------------
# Quarantine
# --------------------------------------------------------------------------
#
# Every render carries the gate version that passed it (`meta.gate_version`,
# written by `render.render`). When the shared core moves -- a family added, a
# picker narrowed, a contract split in two -- the videos already in the bank
# were passed by rules that no longer exist, and there is no way to know from
# the file which ones would still pass.
#
# So they are not re-judged and they are not deleted: they are MOVED. Deleting
# throws away renders that cost hours and may be perfectly good; leaving them
# means `manifest.csv` mixes two banks and every measurement after it compares
# videos made under different rules. Quarantine is the only answer that is
# honest about not knowing.
#
# By STAMP, not by re-running the gate over the meta: a render made before a
# field existed cannot be checked against a rule that reads that field, and a
# quarantine that silently passes what it cannot check is worse than none.

LEGACY = CONTENT / "bank_legacy"


def quarantine(version: int | None = None) -> list[tuple[str, int]]:
    """Moves every render below the current gate version to `bank_legacy/`.

    Returns the (id, stamp) pairs moved. A bank directory with no `meta.json`
    at all is pre-stamp by definition and goes too -- that is the shape the
    very first bank had, and it is the one most likely to be stale.
    """
    import register_gate                                       # noqa: PLC0415

    want = register_gate.VERSION if version is None else version
    moved: list[tuple[str, int]] = []
    for out_dir in sorted(p for p in BANK.glob("*") if p.is_dir()):
        meta_path = out_dir / "meta.json"
        if meta_path.exists():
            try:
                stamp = int(json.loads(meta_path.read_text(encoding="utf-8"))
                            .get("gate_version", 0))
            except (OSError, ValueError):
                stamp = 0
        else:
            stamp = 0
        if stamp >= want:
            continue
        LEGACY.mkdir(parents=True, exist_ok=True)
        dest = LEGACY / out_dir.name
        if dest.exists():
            shutil.rmtree(dest, ignore_errors=True)
        shutil.move(str(out_dir), str(dest))
        moved.append((out_dir.name, stamp))
    return moved


def stale_specs(version: int | None = None) -> list[str]:
    """Deletes specs in `content/scripts/` written under an older gate.

    Specs are DELETED where renders are moved, and the asymmetry is the cost:
    a spec is four kilobytes of pure derivation from `corpus.py` and comes
    back from one command, a render is an hour of ffmpeg. Left in place they
    fail the selftest's schema pass forever, because nothing regenerates a
    spec until the next build and the next build will not start while the
    selftest is red.
    """
    import register_gate                                       # noqa: PLC0415

    want = register_gate.VERSION if version is None else version
    dropped = []
    for path in sorted(SCRIPTS.glob("*.json")):
        try:
            stamp = int(json.loads(path.read_text(encoding="utf-8"))
                        .get("gate_version", 0))
        except (OSError, ValueError):
            stamp = 0
        if stamp < want:
            path.unlink()
            dropped.append(path.stem)
    return dropped


def index() -> int:
    rows = []
    for meta_path in sorted(BANK.glob("*/meta.json")):
        m = json.loads(meta_path.read_text(encoding="utf-8"))
        row = {
            k: (";".join(m[k]) if isinstance(m.get(k), list) else m.get(k, ""))
            for k in FIELDS
        }
        # `emotion` rides inside the spec's belief object; surface it so
        # the schedule can gate on problem+feeling without parsing JSON.
        belief = m.get("belief")
        if isinstance(belief, dict):
            row["emotion"] = belief.get("emotion", "")
        rows.append(row)
    MANIFEST.parent.mkdir(parents=True, exist_ok=True)
    with MANIFEST.open("w", encoding="utf-8", newline="") as f:
        w = csv.DictWriter(f, fieldnames=FIELDS)
        w.writeheader()
        w.writerows(rows)
    return len(rows)


def retag_cta(workers: int = 4) -> tuple[int, int]:
    """Replaces the CTA tail on every banked video without re-encoding bodies."""
    import hashlib
    import random

    cta = render.cta_config()
    app = render.app_clips()
    done, failed = [], []

    def one(meta_path: Path) -> None:
        try:
            m = json.loads(meta_path.read_text(encoding="utf-8"))
            out_dir = meta_path.parent
            video = out_dir / "video.mp4"
            if "body_seconds" not in m or not video.exists():
                failed.append(out_dir.name)
                return

            work = out_dir / "_cta"
            work.mkdir(exist_ok=True)
            try:
                body = work / "body.mp4"
                run("ffmpeg", "-y", "-loglevel", "error", "-t", m["body_seconds"],
                    "-i", video, "-c", "copy", body)

                # The same seeded rng, gain and bed as the original render,
                # picked up where the body left off. Without them the swapped
                # tail is audibly and visibly a different recording bolted on.
                seed = int(hashlib.sha256(m["id"].encode()).hexdigest()[:12], 16)
                rng = random.Random(seed)
                bed = CONTENT / "music" / m["music"] if m.get("music") else None
                # The same screen pin as the original render: the loop frame
                # is the hook's first shot, recorded first in `footage`.
                foot = m.get("footage") or []
                screen = render._screen(Path(foot[0])) if foot else ""
                seg, _ = render.cta_segment(
                    cta, m.get("voice") or "", m.get("voice_gain_db", 0.0),
                    bed if bed and bed.exists() else None, m["body_seconds"],
                    work, app, rng, loop_src=body,
                    voiced=bool(m.get("voiced", True) and m.get("voice")),
                    screen=screen,
                )

                listing = work / "concat.txt"
                listing.write_text(
                    f"file '{body.resolve().as_posix()}'\nfile '{seg.resolve().as_posix()}'\n",
                    encoding="utf-8",
                )
                merged = work / "merged.mp4"
                run("ffmpeg", "-y", "-loglevel", "error", "-f", "concat", "-safe", "0",
                    "-i", listing, "-c", "copy", merged)
                shutil.move(str(merged), str(video))

                m["cta_variant"] = "store" if cta["store"] else "neutral"
                m["seconds"] = round(duration(video), 2)
                meta_path.write_text(json.dumps(m, indent=2, ensure_ascii=False), encoding="utf-8")
                (out_dir / "caption.txt").write_text(
                    render.caption_text(
                        m, cta,
                        (m.get("hashtags") or "").split(),
                        m.get("comment_prompt", ""),
                    ),
                    encoding="utf-8",
                )
                done.append(out_dir.name)
            finally:
                shutil.rmtree(work, ignore_errors=True)
        except Exception:
            failed.append(meta_path.parent.name)

    with ThreadPoolExecutor(max_workers=workers) as pool:
        list(pool.map(one, sorted(BANK.glob("*/meta.json"))))
    return len(done), len(failed)


def report() -> None:
    """Joins hand-pasted platform stats to the manifest and ranks the levers.

    `content/stats.csv` columns: id, platform, date, views, viewed_3s,
    completes, installs -- counts, one row per video per platform per paste;
    repeated ids sum. Output: ranked tables by archetype, pain and hook, and
    two-row splits for every free variable in the design. Steering the next
    batch stays manual: at solo posting volume the sample sizes do not
    support an automatic feedback loop, but a table read weekly does.
    """
    if not STATS.exists():
        STATS.parent.mkdir(parents=True, exist_ok=True)
        with STATS.open("w", encoding="utf-8", newline="") as f:
            csv.DictWriter(f, fieldnames=STATS_FIELDS).writeheader()
        print(f"created {STATS} - paste platform stats into it, then re-run")
        return
    if not MANIFEST.exists():
        print("no manifest.csv - run: python tool/reels/batch.py index")
        return

    stats: dict[str, dict[str, int]] = {}
    with STATS.open(encoding="utf-8") as f:
        for row in csv.DictReader(f):
            if not (row.get("id") or "").strip():
                continue
            agg = stats.setdefault(row["id"].strip(), dict.fromkeys(
                ("views", "viewed_3s", "completes", "installs"), 0))
            for k in agg:
                try:
                    agg[k] += int(float(row.get(k) or 0))
                except ValueError:
                    pass
    if not stats:
        print(f"{STATS} has no data rows yet")
        return

    with MANIFEST.open(encoding="utf-8") as f:
        manifest = {r["id"]: r for r in csv.DictReader(f)}
    rows = [{**manifest[i], **s} for i, s in stats.items() if i in manifest]
    orphan = len(stats) - len(rows)
    if orphan:
        print(f"NOTE: {orphan} stats id(s) not in the manifest - typo, or an unbanked video")

    def table(title: str, key: str) -> None:
        groups: dict[str, dict[str, int]] = {}
        for r in rows:
            g = groups.setdefault(r.get(key) or "(none)", dict.fromkeys(
                ("n", "views", "viewed_3s", "completes", "installs"), 0))
            g["n"] += 1
            for k in ("views", "viewed_3s", "completes", "installs"):
                g[k] += r[k]

        def rates(g):
            v = max(1, g["views"])
            return (10000 * g["installs"] / v, 100 * g["completes"] / v,
                    100 * g["viewed_3s"] / v)

        print(f"\n{title}")
        print(f"  {'':38s} {'n':>3s} {'views':>8s} {'hold3s%':>8s} "
              f"{'compl%':>7s} {'inst/10k':>9s}")
        for name, g in sorted(groups.items(), key=lambda kv: (-rates(kv[1])[0],
                                                              -rates(kv[1])[1])):
            inst, compl, hold = rates(g)
            print(f"  {name[:38]:38s} {g['n']:3d} {g['views']:8d} "
                  f"{hold:8.1f} {compl:7.1f} {inst:9.1f}")

    table("by story", "story_id")
    table("by frame", "frame")
    table("by hook", "hook")
    table("by body", "body_id")
    for split in ("voiced", "cta_variant", "cover_variant", "variant"):
        table(f"split: {split}", split)
    print(f"\n{len(rows)} videos with stats, "
          f"{sum(r['views'] for r in rows)} views total")


def film_hint() -> None:
    print(
        "no app footage in content/frames/. The app filmstrips are what make\n"
        "  this bank unlike stock-footage content, so film them first:\n\n"
        "  flutter test test/aso_shots_test.dart --tags aso --run-skipped \\\n"
        "    --update-goldens --plain-name reels \\\n"
        "    --dart-define=VANTERA_API_URL=https://api.invalid\n"
    )


def _flutter_testers() -> list[str]:
    """PIDs of live flutter_tester processes, via tasklist (no new deps)."""
    out = subprocess.run(
        ["tasklist", "/FI", "IMAGENAME eq flutter_tester.exe", "/FO", "CSV",
         "/NH"], capture_output=True, text=True).stdout
    return [row.split('","')[0].strip('"')
            for row in out.splitlines() if row.startswith('"')]


def _flutter(group: str, attempts: int = 5) -> None:
    """One capture-harness group, logged, retried through silent deaths.

    Three capture runs on 2026-08-26 died mid-strip with no Dart exception,
    no OS crash record and no pattern a test could name -- while every strip
    passed in isolation. Whatever kills `flutter_tester` is environmental
    (the box runs at 80% of its commit limit all day), so this does not try
    to diagnose it here; it keeps the evidence and resumes instead.

    Output goes to `capture_<group>.log` rather than the console: the
    console scrollback has lost the exception text of every failure today.
    Watch it live with `Get-Content -Wait` if you want to. Each attempt
    skips what previous attempts already captured, so a retry costs only
    the strips that were in flight when the process vanished.

    A non-zero exit after the last attempt still stops the build rather
    than letting it render 900 MissingCapture failures afterwards.
    """
    exe = shutil.which("flutter")
    if not exe:
        raise SystemExit(
            "flutter is not on PATH -- --film cannot capture. Install it, or "
            "run the harness command from the failure message yourself.")
    log = Path(__file__).parent / f"capture_{group}.log"
    for attempt in range(1, attempts + 1):
        # Concurrent `flutter test` runs are mutually destructive here: the
        # native-assets rebuild deletes sqlite3mc.dll out from under any
        # tester still running it, and a rebuild against a loaded DLL fails
        # the new run at startup. Wait for a quiet machine rather than burn
        # attempts -- or film against a rug that is about to be pulled.
        waited = 0
        while _flutter_testers() and waited < 600:
            if waited == 0:
                print(f"  waiting for another flutter_tester to finish "
                      f"before filming {group}...")
            time.sleep(15)
            waited += 15
        print(f"  flutter {group}: attempt {attempt}"
              f"{' (resuming)' if attempt > 1 else ''} -- log: {log}")
        with log.open("a", encoding="utf-8") as fh:
            fh.write(f"\n=== attempt {attempt} "
                     f"{time.strftime('%Y-%m-%d %H:%M:%S')} ===\n")
            fh.flush()
            proc = subprocess.run(
                [exe, "test", "test/aso_shots_test.dart", "--tags", "aso",
                 "--run-skipped", "--update-goldens", "--plain-name", group,
                 # One mount at a time. Each isolate holds a whole app, and
                 # the default concurrency (= core count) of full-app mounts
                 # exhausted RAM and pushed measured-fifty-second mounts past
                 # their three minute timeouts. Sequential is slower and
                 # finishes.
                 "--concurrency=1",
                 "--dart-define=VANTERA_API_URL=https://api.invalid"],
                cwd=str(ROOT), stdout=fh, stderr=subprocess.STDOUT)
        if proc.returncode == 0:
            return
        print(f"  flutter {group} exited {proc.returncode} "
              f"(attempt {attempt}/{attempts}) -- everything already "
              f"captured is kept; see {log.name} for the exception.")
        time.sleep(30)
    raise SystemExit(
        f"flutter {group} still failing after {attempts} attempts -- "
        f"read {log}, fix what it names, re-run this build.")


def capture() -> None:
    """Answered, then filmed: every configuration the copy may quote.

    Tier 2's supply chain has two Flutter halves and they used to be two
    commands somebody had to remember between `scripts` and a bank full of
    `MissingCapture` failures. The `outcomes` group asks the app about every
    configuration (`scenario_demos` quotes only answered ones -- a paragraph
    around a number nobody measured is the one thing it will never write),
    and the `scenarios` group films every strip those answers belong beside
    (`render` refuses an unfilmed van rather than cut to a wrong number).
    This runs them in that order, before the scripts step, so a body for a
    newly-answered configuration is in the same batch as its footage. Both
    skip work already on disk, so every interrupt costs a re-run, not a
    restart.
    """
    import scenario_demos                                      # noqa: PLC0415
    import scenarios as scenarios_mod                          # noqa: PLC0415

    want = scenarios_mod.all_scenarios()
    written = scenarios_mod.write(want)
    print(f"  {written.name}: {len(want)} configuration(s)")

    known = scenario_demos.outcomes()
    unanswered = sum(1 for sc in want if sc["hash"] not in known)
    if unanswered:
        print(f"  outcomes: {unanswered} configuration(s) unanswered -- "
              f"asking the app (roughly a minute each)")
        _flutter("outcomes")

    unfilmed = sum(1 for sc in want for s in sc["screens"]
                   if not scenarios_mod.filmed(sc, s))
    if unfilmed:
        print(f"  footage: {unfilmed} filmstrip(s) missing -- filming. "
              f"This is the slow half; interrupting loses nothing.")
        _flutter("scenarios")
    else:
        print("  footage: complete")


def build(n: int, workers: int, carousel: bool,
          hooks: int = scripts_mod.DEFAULT_HOOKS,
          unsigned: bool = False, judge: bool = True,
          film: bool = False) -> None:
    started = time.time()

    # Quarantine FIRST, because everything after it measures the bank: the
    # selftest's schema pass reads the specs, `index` reads the renders, and a
    # bank holding two gate versions at once makes both of them report on a
    # mixture nobody can interpret.
    print("[0/4] quarantine")
    gone = stale_specs()
    moved = quarantine()
    if moved or gone:
        print(f"  {len(moved)} render(s) -> content/bank_legacy/, "
              f"{len(gone)} stale spec(s) dropped")
        for cid, stamp in moved[:5]:
            print(f"    v{stamp} {cid}")
    else:
        print("  bank is entirely at the current gate version")

    # The release ritual's second step, and it blocks. Everything downstream
    # costs minutes per video, so a check that runs after the render is a
    # check that gets skipped by whoever is in a hurry -- which is everybody,
    # eventually.
    print("\n[1/4] selftest")
    import selftest as selftest_mod
    failed = selftest_mod.main()
    if failed:
        raise SystemExit(f"{failed} selftest pass(es) failed -- nothing "
                         f"renders until they are green.")

    if film:
        print("\n[--] capture")
        capture()

    print(f"\n[2/4] scripts (up to {n}, at most {hooks} opening(s) per body)")
    kept, rejects = scripts_mod.generate(n, hooks=hooks, unsigned=unsigned,
                                         judge=judge)
    SCRIPTS.mkdir(parents=True, exist_ok=True)
    for old in SCRIPTS.glob("*.json"):
        old.unlink()
    for s in kept:
        (SCRIPTS / f"{s['id']}.json").write_text(
            json.dumps(s, indent=2, ensure_ascii=False), encoding="utf-8")
    print(f"  {len(kept)} kept, {sum(rejects.values())} rejected")
    # The reasons, not just the count. A build that says 29 rejected and
    # nothing else is a build nobody can act on, and the 40% rule
    # (`insights.py`) is exactly the observation that WHICH gate fires is the
    # useful half.
    for reason, count in sorted(rejects.items(), key=lambda kv: -kv[1])[:6]:
        print(f"    {count:4d}  {reason[:96]}")
    print(f"  {len({s['story_id'] for s in kept})} stories, "
          f"{len({s['frame'] for s in kept})} frames, "
          f"{len({s['hook'] for s in kept})} distinct openings")
    print(f"  {len([s for s in kept if s['variant']])} of them are alternate "
          f"openings (the hook A/B), dealt one slot in three")
    print(f"  tier 1: {len([s for s in kept if s.get('tier', 1) == 1])}, "
          f"tier 2: {len([s for s in kept if s.get('tier', 1) != 1])}")
    if not kept:
        raise SystemExit(
            "no scripts. Every anecdotal telling is still unsigned -- read\n"
            "content/owner/vantera/pending_signoff.json, check each story\n"
            "against what actually happened, and set `signed: true` in\n"
            "content/owner/vantera/stories.json (or re-run with --unsigned).\n"
            "The `you` and `demo` frames claim nobody's anecdote and ship\n"
            "without a signature, so an empty build here means the corpus has\n"
            "none of those either.")

    print("\n[3/4] render")
    names = render.voices()
    if not names:
        raise SystemExit("no voices - run: python tool/reels/assets.py --voices")
    app, broll, beds = render.app_clips(), render.broll_clips(), render.music_beds()
    if not app:
        film_hint()
    print(f"  footage: {len(app)} app, {len(broll)} b-roll; "
          f"voices: {len(names)}; music beds: {len(beds)}")
    if not beds:
        print(f"  NO MUSIC BEDS - one video in {render.SILENT_EVERY} is "
              "unnarrated and will be completely silent.\n"
              "  run: python tool/reels/assets.py --music")
    if not app and not broll:
        raise SystemExit("no footage at all - cannot render")

    cta = render.cta_config()
    if not cta["store"]:
        print("  CTA: neutral brand end card (no App Store URL in content/cta.json)")

    todo = [s for s in kept if not (BANK / s["id"] / "video.mp4").exists()]
    print(f"  {len(kept) - len(todo)} already banked, {len(todo)} to render")

    # One task per *body*, its hook siblings rendered in sequence behind it so
    # they can share the body's segments -- see `render.render`'s seg_cache.
    groups: dict[str, list[dict]] = {}
    for s in todo:
        groups.setdefault(s.get("body_id") or s["id"], []).append(s)
    for g in groups.values():
        g.sort(key=lambda s: s["variant"])  # parent ("") first

    done, failed = [], []

    def one(group: list[dict]) -> None:
        body_id = group[0].get("body_id") or group[0]["id"]
        seg_cache = WORK / "segs" / body_id if len(group) > 1 else None
        if seg_cache:
            seg_cache.mkdir(parents=True, exist_ok=True)
        try:
            for s in group:
                try:
                    meta = render.render(s, cta, app, broll, names, beds,
                                         seg_cache=seg_cache)
                    if carousel:
                        render.carousel(s, cta)
                    done.append(meta)
                    if len(done) % 10 == 0 or len(done) == len(todo):
                        print(f"    {len(done)}/{len(todo)}", flush=True)
                except Exception as exc:
                    failed.append((s["id"], str(exc).splitlines()[0][:110]))
        finally:
            if seg_cache:
                shutil.rmtree(seg_cache, ignore_errors=True)

    with ThreadPoolExecutor(max_workers=workers) as pool:
        list(pool.map(one, groups.values()))

    print("\n[4/4] index")
    total = index()
    elapsed = time.time() - started
    size = sum(f.stat().st_size for f in BANK.rglob("*") if f.is_file())

    print(f"\nbank: {total} videos, {size / 1e9:.2f} GB -> content/bank/")
    print(f"  this run: {len(done)} rendered, {len(failed)} failed, {elapsed / 60:.1f} min")
    if done:
        print(f"  {elapsed / len(done):.1f}s per video at {workers} workers")
    # MISSING FOOTAGE IS ONE FACT, not forty. A batch of scenario demos whose
    # configurations have not been filmed fails once per video with the same
    # sentence each time, and eight of those scroll the actually-broken
    # render off the screen. Grouped, counted, with the command that fixes
    # all of them -- and deliberately not phrased as an error: the copy is
    # fine, the van it describes is a machine-hour somebody owes.
    unfilmed = sorted({why.split("no footage for ")[1].split(".")[0]
                       for _, why in failed if "no footage for " in why})
    other = [(cid, why) for cid, why in failed if "no footage for " not in why]
    if unfilmed:
        print(f"  {len(failed) - len(other)} video(s) waiting on footage for "
              f"{len(unfilmed)} configuration(s) -- the copy passed every "
              f"gate, the van has not been filmed:")
        for stem in unfilmed[:4]:
            print(f"    {stem}")
        if len(unfilmed) > 4:
            print(f"    ...and {len(unfilmed) - 4} more")
        print("    python tool/reels/scenarios.py --write")
        print("    flutter test test/aso_shots_test.dart --tags aso "
              "--run-skipped --update-goldens --plain-name scenarios "
              "--dart-define=VANTERA_API_URL=https://api.invalid")
    for cid, why in other[:8]:
        print(f"  FAILED {cid}: {why}")
    print(f"  manifest: content/manifest.csv")


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__,
                                 formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = ap.add_subparsers(dest="cmd", required=True)

    b = sub.add_parser("build", help="corpus -> scripts -> videos -> manifest")
    b.add_argument("--n", type=int, default=50)
    b.add_argument("--workers", type=int, default=4)
    b.add_argument("--no-carousel", action="store_true")
    b.add_argument("--hooks", type=int, default=scripts_mod.DEFAULT_HOOKS,
                   help="CEILING on openings per body. Each body deals "
                        "%d-%d of them (scripts.hooks_for), capped by what "
                        "its author wrote; 1 renders the paragraph exactly "
                        "as written" % (scripts_mod.HOOKS_MIN,
                                        scripts_mod.HOOKS_MAX))
    b.add_argument("--unsigned", action="store_true",
                   help="render anecdotes nobody has confirmed happened")
    b.add_argument("--no-judge", action="store_true",
                   help="skip the four questions. A bank built without them "
                        "is not the same bank")
    b.add_argument("--film", action="store_true",
                   help="capture first, render second: ask the app about "
                        "every unanswered configuration (outcomes), film "
                        "every missing strip (scenarios), then build. Hours "
                        "on a first run; resumable at every step")

    sub.add_parser("index", help="rebuild content/manifest.csv from the bank")

    sub.add_parser("quarantine",
                   help="move renders below the current gate version to "
                        "content/bank_legacy/ and drop their stale specs")

    c = sub.add_parser("cta", help="re-tag every video from content/cta.json")
    c.add_argument("--workers", type=int, default=4)

    sub.add_parser("report", help="rank archetypes/pains/hooks by pasted stats")

    # Phase 4's three feed commands. They live behind the same front door as
    # `build` because the alternative is three more scripts somebody has to
    # remember exists -- and the rules they enforce are exactly the ones that
    # went missing every previous round for being remembered rather than run.
    sc = sub.add_parser("schedule", help="the bank, in posting order, with "
                                         "the mixer's gates enforced")
    sc.add_argument("--days", type=int, default=28)
    sc.add_argument("--per-day", type=int, default=4)

    ins = sub.add_parser("insights", help="daily: kill, clone, gate rates")
    ins.add_argument("--gates", action="store_true")

    vol = sub.add_parser("volume", help="G4: sustainable posts/month")
    vol.add_argument("--check", action="store_true",
                     help="exit non-zero below the floor, with the math")

    args = ap.parse_args()
    if args.cmd == "build":
        build(args.n, args.workers, not args.no_carousel,
              hooks=args.hooks, unsigned=args.unsigned,
              judge=not args.no_judge, film=args.film)
    elif args.cmd == "index":
        print(f"{index()} rows -> content/manifest.csv")
    elif args.cmd == "quarantine":
        import register_gate                                   # noqa: PLC0415
        gone = stale_specs()
        moved = quarantine()
        for cid, stamp in moved:
            print(f"  v{stamp} {cid}")
        print(f"{len(moved)} render(s) -> content/bank_legacy/, "
              f"{len(gone)} stale spec(s) dropped "
              f"(current gate v{register_gate.VERSION})")
        index()
    elif args.cmd == "cta":
        cta = render.cta_config()
        print(f"CTA -> {cta['name']} / {cta['line']} / store={cta['store'] or '(none)'}")
        ok, bad = retag_cta(args.workers)
        print(f"re-tagged {ok}, failed {bad}")
        index()
    elif args.cmd == "report":
        report()
    elif args.cmd == "schedule":
        import mixer                                           # noqa: PLC0415
        rows, notes = mixer.schedule(days=args.days, per_day=args.per_day)
        if not rows:
            for n in notes:
                print(n)
            raise SystemExit(1)
        mixer.write(rows, per_day=args.per_day)
        filled = [r for r in rows if r.get("id")]
        bad = mixer.violations(filled)
        print(f"{len(rows)} slots over {args.days} days -> content/schedule.csv")
        print(f"  {len(filled)} filled, {len(rows) - len(filled)} empty, "
              f"{sum(1 for r in filled if mixer._tier(r) == 1)} anchors, "
              f"{sum(1 for r in filled if mixer._tier(r) != 1)} volume")
        for n in notes[:6]:
            print("  " + n)
        if len(notes) > 6:
            print(f"  ...and {len(notes) - 6} more")
        for b in bad:
            print("  GATE " + b)
        raise SystemExit(1 if bad else 0)
    elif args.cmd == "insights":
        import insights                                        # noqa: PLC0415
        if args.gates:
            counts, total = insights.reject_rates()
            over = insights.write_lessons(counts, total)
            for gate, n in sorted(counts.items(), key=lambda kv: -kv[1]):
                print(f"  {gate:20s} {100 * n / max(1, total):5.1f}%  "
                      f"{'-> LESSONS.md' if gate in over else ''}")
            print(f"{total} candidates checked, {len(over)} gate(s) over "
                  f"{int(insights.BRIEF_THRESHOLD * 100)}%")
        else:
            if insights.bootstrap():
                print(f"created {insights.STATS} -- paste platform stats into "
                      f"it, then re-run")
            text = insights.report()
            insights.OUT.write_text(text, encoding="utf-8")
            print(text)
            print(f"-> {insights.OUT} and {insights.LESSONS}")
    elif args.cmd == "volume":
        import mixer                                           # noqa: PLC0415
        raise SystemExit(mixer.volume(check=args.check))


def demo() -> None:
    """Self-check: the manifest must carry the experiment's identifying columns."""
    import random

    for col in ("story_id", "frame", "hook", "voice", "voiced", "variant",
                "cta_variant", "cover_variant", "hashtags", "comment_prompt",
                "shots", "cuts_per_10s", "body_id",
                # v12: without these the novelty layer is unmeasurable --
                # no cooldown key, no problem+feeling sequence gate.
                "concept_id", "emotion"):
        assert col in FIELDS, f"{col} missing - the bank stops being measurable"
    assert FIELDS[0] == "id"

    # Tags must rotate per video and stay relevant to the resource, because a
    # burst of uploads carrying one identical tag set is the automation signal
    # the platforms are actually looking for.
    a = hashtags({"resource": "grey"}, random.Random(1))
    b = hashtags({"resource": "grey"}, random.Random(2))
    assert a != b, "tag sets must differ between videos"
    assert len(a) == len(set(a)) == 9, f"nine distinct tags, got {a}"
    assert all(t.startswith("#") and t == t.lower() for t in a), a
    assert "#greywater" in a, "the resource's own tags must always be there"
    assert hashtags({"resource": "grey"}, random.Random(1)) == a, "and be deterministic"
    # An unknown resource must not crash or return a short set.
    assert len(hashtags({}, random.Random(3))) == 9

    # A comment prompt must be a question the viewer can answer from the feed,
    # must vary between videos, and must prefer the resource the video is
    # about -- generic bait brings replies from people who never install.
    grey = {comment_prompt({"resource": "grey"}, random.Random(i)) for i in range(40)}
    assert len(grey) > 1, "prompts must rotate"
    assert any(p in RESOURCE_PROMPTS["grey"] for p in grey), "resource prompts must surface"
    assert all(p.endswith(("?", ".")) for p in grey), grey
    assert comment_prompt({"resource": "grey"}, random.Random(1)) == comment_prompt(
        {"resource": "grey"}, random.Random(1)), "and be deterministic"
    assert comment_prompt({}, random.Random(2)) in COMMENT_PROMPTS
    # A prompt may not reference content the video never says -- the audit
    # found a grey-tank prompt under a video that never mentions grey.
    off_topic = {"resource": "grey",
                 "beats": [{"text": "The battery died on day two."}]}
    assert all(comment_prompt(off_topic, random.Random(i)) in COMMENT_PROMPTS
               for i in range(24)), "off-topic prompts must fall back to generic"
    on_topic = {"resource": "grey",
                "beats": [{"text": "The grey tank fills first."}]}
    assert any(comment_prompt(on_topic, random.Random(i))
               in RESOURCE_PROMPTS["grey"] for i in range(24)), (
        "topical prompts must still surface when the video earns them"
    )
    assert "body_id" in FIELDS

    # QUARANTINE, on a temporary bank rather than the real one: a render below
    # the current stamp moves out, a render at or above it stays, and a
    # directory with no stamp at all is treated as the oldest thing there is.
    import tempfile                                            # noqa: PLC0415
    real_bank, real_legacy = globals()["BANK"], globals()["LEGACY"]
    with tempfile.TemporaryDirectory() as tmp:
        try:
            globals()["BANK"] = Path(tmp) / "bank"
            globals()["LEGACY"] = Path(tmp) / "legacy"
            for name, stamp in (("old", 2), ("current", 3), ("unstamped", None)):
                d = globals()["BANK"] / name
                d.mkdir(parents=True)
                if stamp is not None:
                    (d / "meta.json").write_text(
                        json.dumps({"id": name, "gate_version": stamp}),
                        encoding="utf-8")
            moved = dict(quarantine(version=3))
            assert set(moved) == {"old", "unstamped"}, moved
            assert (globals()["BANK"] / "current").is_dir(), (
                "a render at the current gate was quarantined")
            assert (globals()["LEGACY"] / "old" / "meta.json").exists(), (
                "quarantine must MOVE -- an hour of ffmpeg is not deleted "
                "because a rule moved under it")
            assert quarantine(version=3) == [], "quarantine must be idempotent"
        finally:
            globals()["BANK"], globals()["LEGACY"] = real_bank, real_legacy

    # ffprobe/ffmpeg have to exist or every render fails one at a time, slowly.
    for tool in ("ffmpeg", "ffprobe"):
        assert shutil.which(tool), f"{tool} not on PATH"
    print("batch demo ok")


if __name__ == "__main__":
    demo()
    main()
