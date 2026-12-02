"""Turns a script into a finished video, a cover, a caption and a sidecar.

**Beats are rendered as separate segments, joined with transitions, then the
CTA is concatenated.** The obvious alternative -- one `filter_complex` with
every overlay timed by `enable=` -- means one wrong offset silently
desynchronises the rest of the video, and it puts the whole render on one
ffmpeg process. A segment per beat makes each beat's length exactly the
length of its own audio, which is a fact rather than an arithmetic result.
[join_body] then xfades the body segments into one clip (cheap: the segments
are encoded as fast intermediates), so beat boundaries are real transitions
rather than hard cuts -- only the body->CTA joint stays a stream-copy point,
because that is what keeps the CTA re-taggable bank-wide.

**A beat is several shots, but only one encode.** A beat runs four to eight
seconds and holding one picture for that long is what made the first bank feel
slow -- short-form cuts every two to three seconds. So a beat's background is
now a *sequence*, assembled inside the same `filter_complex` and cut at
[SHOT_SECONDS]. Inside the graph rather than as separate segments for a
specific reason: the audio stays one continuous AAC encode, so there is no
encoder-priming gap at a shot boundary, and the segment still begins and ends
on a beat, which is what keeps the CTA swap a stream copy.

Cutting also fixed the loop. App filmstrips are shorter than a beat, so the
first cut played them with `-stream_loop -1` and the hero footage visibly
restarted three to five times inside one beat. A shot never outruns its own
clip: it takes a random in-point instead, and the same clip used twice does
not look used twice.

**Captions arrive with the voice.** There is no speech recognition and no
forced alignment anywhere in this pipeline: the script is already written in
caption-sized beats, the body is synthesised as ONE continuous take
(`synth_take`, writing law 4 -- per-sentence wavs glued at boundaries is the
"seven clips" sound), `ffprobe` reports what it came out as, and both the
beat slices and the caption chunks are distributed across it by syllable
weight. Knowing the words in advance is worth more than any aligner.

**The audio is mastered, not just muxed.** Eight Piper voices ran from -13.8 to
-18.5 LUFS, all of them under the -14 the platforms normalise to, so the bank
was quiet *and* inconsistent. Each voice is measured once against a fixed
sentence and carries a fixed gain from then on -- per-voice rather than
per-beat, because a per-beat normaliser pumps.

**The CTA is the last segment, never part of a beat.** `content/cta.json` holds
it. There is no App Store URL yet, so it renders a brand end card that makes no
store claim; when the listing exists, filling in `store` and re-running only
the CTA pass updates the whole bank without touching a single body render.

Run:  python tool/reels/render.py --n 5
"""

from __future__ import annotations

import argparse
import hashlib
import json
import math
import random
import re
import shutil
import subprocess
import threading
import time
import wave
from concurrent.futures import ThreadPoolExecutor
from functools import lru_cache
from pathlib import Path

import cards
import scenarios
from common import (ACCENT, BANK, BEAT_PAD, BODY_TRANS, BROLL, CLIPS, CONTENT,
                    FPS, FRAMES, H, KOKORO_MODEL, KOKORO_SPEED, KOKORO_VOICES,
                    KOKORO_VOICES_BIN, MAX_SECONDS, MUSIC, RESOURCE_HUES,
                    SCRIPTS, SLOWEST_VOICE, W,
                    beat_kind, beat_length, body_length, duration, run)

# The first frames of an app filmstrip are the app still loading -- the home
# reel opens on "Nothing logged yet" over seeded data that has not arrived.
# True of a cold start, and the worst two-fifths of a second to put in an
# advert. This is the floor; `_settled` finds the real start.
TRIM_FRAMES = 8

# How long one picture may hold on a words-mode beat. The audited bank cut
# every 1.56 s with karaoke swaps on top, which stacked past comprehension;
# 3.2 lands cuts/10s in the 4-5 band. Cards keep their own clock.
SHOT_SECONDS = 3.2

# Below this a shot is a flash rather than a cut, so the remainder is folded
# into the shot before it where the clip has the length to spare.
MIN_SHOT = 0.7

# BEAT_PAD, the payoff holds and the per-visual floors live in `common` --
# the ONE duration model, priced by `scripts.check` and cut here. The demo
# asserts the two agree within 8% on a real synthesised probe.

# Transitions between shots *inside* a beat. Beat boundaries used to be hard
# cuts (`concat -c copy`); they are now real transitions too -- see
# [join_body], which xfades the body segments into one clip and leaves only
# the body->CTA joint as a stream-copy point. BODY_TRANS lives in `common`
# because the pricing has to subtract it too.
TRANS = 0.25
TRANS_WHIP = 0.18
TRANS_CARD = 0.15

# What a caption chunk must be given to be read: at most 17 characters a
# second, and never under 0.4 s. Chunks that cannot make that get merged
# into a neighbour -- see [merge_chunks].
MAX_CPS = 17.0
MIN_CHUNK_SECONDS = 0.4

# Real app speed feels slow on camera -- every screen-recording guide lands on
# 1.5-2x. Applied once in [app_clips], so a "5 second" filmstrip becomes ~3.1
# seconds of footage that reads as confident rather than idle.
APP_SPEED = 1.6

# Where the hero number lives in each cropped app clip, as (fx, fy, zoom):
# normalised focus centre and how far the eased push-in travels. All ten
# filmed screens are named -- an unnamed screen got a centred x1.10 push that
# read as static. `*_framed` clips deliberately miss this map (the whole
# screen is visible, so a centred push is right) and take the default.
SCREEN_FOCUS = {
    "home": (0.50, 0.24, 1.22),
    "tune_drag": (0.50, 0.30, 1.18),
    "tune_drag_b": (0.50, 0.30, 1.18),
    "systems_drag": (0.50, 0.30, 1.18),
    "tune": (0.50, 0.30, 1.15),
    "systems": (0.50, 0.30, 1.16),
    "log": (0.50, 0.35, 1.14),
    "regions": (0.50, 0.40, 1.14),
    "forecast": (0.50, 0.30, 1.16),
    "explain": (0.50, 0.30, 1.12),
    "reveal": (0.50, 0.40, 1.12),
    "resource_grey": (0.50, 0.30, 1.16),
    "resource_power": (0.50, 0.30, 1.16),
}

# How far a card still settles. Barely perceptible on purpose -- frozen type
# reads as a slide, type drifting 3% reads as filmed.
CARD_ZOOM = 1.04

# What the platforms normalise to. Anything quieter is turned up on playback,
# which brings its noise floor with it; anything louder is turned down.
TARGET_LUFS = -14.0

# The bed, under the voice but not hiding from it. -22 was polite to the
# point of decorative: a bed nobody can hear is doing none of the work a bed
# is there to do, which is to carry the energy of the video through the
# pauses. -18 with the existing duck still leaves the words on top and
# actually sounds like a soundtrack rather than like room tone.
MUSIC_DB = -18.0

# When the bed is the only audio there is nothing to duck under, so it comes
# up to where a music-led video actually sits.
MUSIC_SOLO_DB = -5.0

# --------------------------------------------------------------------------
# Voiced and silent
# --------------------------------------------------------------------------
#
# One video in [SILENT_EVERY] carries no narration at all: captions, footage
# and a music bed, and nothing else.
#
# This is the one variable in the bank that is a genuine bet rather than a
# refinement. A synthetic voice is the single loudest signal that a video was
# made by a machine -- prosody is flat, there are no breaths, and a viewer
# recognises it in about a second and a half. Everything the voice carries is
# already on screen as a caption, verbatim, because the captions are generated
# from the same words. So the voice may be costing credibility and adding
# nothing.
#
# It may also be wrong: narration holds attention for viewers who are not
# reading, and a silent video asks more of the thumb. Which is why this ships
# as a cohort rather than a replacement, and why `voiced` is a manifest column.
# The first week of posting settles it; nothing here pretends to know.
# ponytail: 0 disables the cohort. Re-enable only once the length is
# predictable -- see below.
#
# **Currently off, and the reason is a measurement I could not close.** A
# silent cut of `battery_full_water_empty__founder` renders a 30.5s body
# from five segments whose requested lengths sum to 26.2s and whose joined
# length, rendered in isolation from the same code, is 25.1s. The segments
# are individually exact (probed: requested vs actual agree to 0.01s) and
# `join_body`'s arithmetic is exact in isolation, so the extra ~5s appears
# only inside the full render path -- something about the audio streams the
# silent branch builds, most likely, since the voiced cohort tracks its
# priced length to within ~2s.
#
# Until that is understood, every video is narrated. The alternative was a
# fudge factor in the fit test, which would have hidden the bug rather than
# fixed it, and shipped videos that break the 20-34s band either way.
SILENT_EVERY = 0

# A silent chunk's display time comes from the same cps rule the karaoke
# obeys -- its characters at MAX_CPS plus a beat of settling time -- so an
# unnarrated video reads at the pace a caption can actually be read, not at
# a fixed guess (a fixed 1.2 s/chunk violated the cps rule on every 4-word
# chunk and the merge pass collapsed the captions into a wall).
SILENT_CHUNK_PAD = 0.25
SILENT_MIN_BEAT = 1.3

# One fixed sentence, used only to measure a voice. Every voice says the same
# thing, so the measurement compares voices rather than scripts.
CALIBRATION = "The grey tank fills before the fresh water runs out."

# Which app screens to reach for first when a beat calls for the product.
# `home` carries the hero number and the gauge row -- the shot the whole bank
# exists to show -- and `log` and `tune` show it being used.
#
# `reveal` sits at the bottom despite being the most dramatic screen in the
# app, and it is worth saying why: measured across its filmstrip it holds a
# pixel spread of 2.5 to 11.5 where the dashboard reaches 47. It is a screen
# built to be nearly empty while a number arrives, which is exactly right in
# the product and unusable as a backdrop -- a caption over it looks like a
# failed render. `test/aso_shots_test.dart` says the same thing in its own
# comment; the first cut ranked it top anyway and it showed.
#
# `explain` and `forecast` are the opposite problem: dense walls of the app's
# own type, so a caption strip over them is text on text.
#
# **`home` is first and the drag strips are second, and that order was
# inverted.** The `*_drag` strips are filmed with a gesture driven frame by
# frame (`filmDrag` in the test) and they are the only footage that shows the
# number *responding*, which is genuinely the one thing a screenshot cannot
# do -- but it answers a question the viewer has not asked yet. Every story
# in the corpus is about how many days you have, the payoff sentence says a
# number of days, and the screen that shows a number of days is `home`.
# Ranking gesture footage above it meant the money shot -- the answer
# arriving -- lost coin flips to a finger dragging a slider. The drag strips
# are what proves the number is live; the dashboard is what the number IS.
# `_picker` additionally pins `home` to the payoff beat outright.
SCREEN_RANK = {"home": 0, "tune_drag": 1, "tune_drag_b": 1, "systems_drag": 1,
               "log": 2, "tune": 2, "systems": 2, "regions": 3,
               "resource_grey": 3, "resource_power": 3, "forecast": 4,
               "explain": 4, "reveal": 4}

# The screen that carries the days number. The payoff beat -- the sentence
# right after the name drop -- takes it whatever its keywords hint at,
# because that beat is the answer arriving and the answer is a number of
# days.
#
# Exactly one screen, not a family. The first cut listed `tune_drag` and
# `tune` as alternates and the very first render spent its payoff beat on
# the what-if sliders: a screen headed "What would give you longer?" under a
# line that says "So it names the day the water ends". A weighted pick
# between the right screen and a nearly-right one loses often enough to
# matter, and `_picker` already falls back to the ranked pool if this
# screen was never filmed.
PAYOFF_SCREENS = ("home",)


def _screen(p: Path) -> str:
    """A clip's screen name, with the variant suffixes stripped.

    `home`, `home_framed`, `home@duo-winter-mid-stock-propane-4f2a91c8` and
    that scenario's framed twin are all the `home` screen as far as
    [SCREEN_RANK] and `screen_hint` are concerned -- what a beat asks for is a
    view of the app, and which van is in it is [scenario_clips]' business.
    """
    return p.stem.removesuffix("_framed").split("@")[0]

# The fallback when `content/cta.json` is missing. The two are merged
# (`{**CTA_DEFAULT, **json}`), so a default that drifts out of step with the
# doctrine is invisible until somebody deletes the config -- and then the
# whole bank re-tags to last year's close. That happened: this still said
# "Free trial, cancel whenever" three revisions after the body stopped
# mentioning price at all.
#
# `store` is the one field that is deliberately NOT in step, because empty is
# the honest zero state rather than a stale value: an end card claiming a
# store presence that does not exist yet is the one lie this pipeline could
# tell at scale. `content/cta.json` turns it on when the listing is live.
CTA_DEFAULT = {
    "name": "Vantera",
    # What it is, in the words a stranger would use. No price, no trial, no
    # terms: the body has spent thirty seconds earning the right to say one
    # plain thing, and a store term here undoes it.
    "line": "the van app that counts the days",
    # What belongs here, once there IS a listing, is a *search instruction*,
    # not a URL and not a location: an organic post has no tappable link, so
    # the only route from wanting the app to having it runs through the
    # viewer remembering a name and typing it into the store search box. "on
    # the App Store" says where it lives; "Search Vantera" says what to do,
    # and only the second one is a call to action.
    "store": "",
    # Said as well as shown. `cta_spoken` appends `store` the moment it is
    # set, so one config edit plus one `batch.py cta` pass routes the whole
    # bank to the store without re-encoding a single body.
    "spoken": "It's called Vantera.",
    # A floor, not a slate: the CTA plays over app footage and closes on the
    # loop frame; the measured spoken line plus BEAT_PAD is what actually
    # sets its length.
    "seconds": 2.5,
}


def cta_read(cta: dict) -> str:
    """Everything the end card puts on screen, as one string."""
    return " ".join(x for x in (cta["name"], cta["line"], cta.get("store", "")) if x)


def cta_spoken(cta: dict) -> str:
    """What the voice says over the end card.

    The search instruction is spoken as well as shown, and that is the point.
    A viewer watching with sound gets the app's name twice; a viewer watching
    muted reads it off the chip. Either way the name is what has to survive
    the next thirty seconds of scrolling, because typing it into a store
    search is the only conversion path an organic post has.
    """
    said = cta["spoken"]
    store = (cta.get("store") or "").strip()
    if store and store.lower() not in said.lower():
        said = f"{said} {store}."
    return said

_voice_cache: dict[str, object] = {}
_voice_lock = threading.Lock()


def cta_config() -> dict:
    path = CONTENT / "cta.json"
    if not path.exists():
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(json.dumps(CTA_DEFAULT, indent=2), encoding="utf-8")
        return dict(CTA_DEFAULT)
    return {**CTA_DEFAULT, **json.loads(path.read_text(encoding="utf-8"))}


def voices() -> list[str]:
    """The Kokoro voice bank, if the model has been fetched."""
    if KOKORO_MODEL.exists() and KOKORO_VOICES_BIN.exists():
        return list(KOKORO_VOICES)
    return []


def _engine():
    """One Kokoro instance for the process. Loading costs a few seconds."""
    with _voice_lock:
        if "kokoro" not in _voice_cache:
            from kokoro_onnx import Kokoro
            _voice_cache["kokoro"] = Kokoro(str(KOKORO_MODEL),
                                            str(KOKORO_VOICES_BIN))
        return _voice_cache["kokoro"]


def synth(text: str, voice_name: str, out: Path) -> float:
    """Kokoro-82M, local and deterministic. Replaced Piper because flat
    prosody is the loudest machine-made signal a video can carry.

    Serialised: the phonemiser under kokoro-onnx is not thread-safe, and a
    beat's synthesis is fast enough that the render pool loses little.
    """
    import numpy as np

    engine = _engine()
    lang = "en-gb" if voice_name.startswith("b") else "en-us"
    with _voice_lock:
        # KOKORO_SPEED slows delivery to hold the bank under the 2.7
        # effective-words/sec comprehension ceiling -- the same constant the
        # gate prices with (common.WORDS_PER_SEC is derived from it).
        samples, rate = engine.create(text, voice=voice_name,
                                      speed=KOKORO_SPEED, lang=lang)
    pcm = (np.clip(samples, -1.0, 1.0) * 32767).astype("<i2")
    with wave.open(str(out), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(rate)
        w.writeframes(pcm.tobytes())
    return duration(out)


# --------------------------------------------------------------------------
# ONE TAKE (writing law 4, sound)
# --------------------------------------------------------------------------
#
# Per-sentence synthesis was how the first bank made narration: seven wavs,
# one per beat, glued at segment boundaries. Each wav is a fresh prosodic
# start -- pitch reset, breath reset -- and seven resets in thirty seconds is
# exactly the "seven clips glued together" sound. The fix is to generate the
# whole story as ONE continuous take and cut the beats out of it afterwards:
# the prosody runs through sentence boundaries the way a person's does.
#
# The HOOK stays its own take, deliberately. It is display type landing
# complete on frame zero, the autoplay frame and the loop target -- an
# opening breath there is what every filmed video has, and keeping it
# separate is what preserves the hook-variant economy (siblings share the
# body take; only the hook wav differs).
#
# Beat boundaries inside the take are allocated by syllable weight, the same
# arithmetic the karaoke captions already trust on TTS output. The known
# ceiling: a boundary can land a syllable early or late against where the
# voice actually breathes, which reads as the pause sitting slightly off --
# far cheaper than the glued-clip sound, and invisible next to it.

def synth_take(texts: list[str], voice_name: str, out: Path
               ) -> tuple[float, list[tuple[float, float]]]:
    """One continuous generation of every line, and where each sits in it.

    Returns (total seconds, [(start, end)] per line). The spans are a plan,
    not a measurement -- allocation by syllable weight, accurate on TTS
    output to well under a caption chunk (`caption_windows` makes the same
    claim for the same reason).
    """
    joined = " ".join(t.strip() for t in texts if t and t.strip())
    if not joined:
        raise RuntimeError("synth_take got no lines to speak")
    total = synth(joined, voice_name, out)
    weights = [max(1, sum(_syllables(w) for w in t.split())) for t in texts]
    weight_total = sum(weights)
    spans: list[tuple[float, float]] = []
    t = 0.0
    for k, w in enumerate(weights):
        end = total if k == len(weights) - 1 else t + total * w / weight_total
        spans.append((round(t, 3), round(end, 3)))
        t = end
    return total, spans


def take_slice(take: Path, t0: float, t1: float, out: Path) -> Path:
    """One beat's audio, cut out of the body take."""
    run("ffmpeg", "-y", "-loglevel", "error", "-i", take,
        "-ss", f"{t0:.3f}", "-to", f"{t1:.3f}",
        "-c:a", "pcm_s16le", out)
    return out


# --------------------------------------------------------------------------
# Audio mastering
# --------------------------------------------------------------------------

def loudness(path: Path) -> float:
    """Integrated loudness in LUFS, via ffmpeg's EBU R128 meter."""
    proc = subprocess.run(
        ["ffmpeg", "-hide_banner", "-nostats", "-i", str(path),
         "-af", "ebur128=framelog=quiet", "-f", "null", "-"],
        capture_output=True, text=True, encoding="utf-8", errors="replace",
    )
    found = re.findall(r"I:\s*(-?[\d.]+)\s*LUFS", proc.stderr or "")
    if not found:
        raise RuntimeError(f"could not measure loudness of {path}")
    return float(found[-1])


@lru_cache(maxsize=32)
def voice_gain(name: str) -> float:
    """dB to add to [name] so it lands on [TARGET_LUFS]. Measured once.

    Per voice rather than per beat, and deliberately so. Running `loudnorm`
    on each segment would normalise every beat to the same loudness, which
    flattens the delivery -- a quiet line and an emphatic one come out level,
    and the seam between two differently-corrected beats pumps. Measuring the
    voice once and applying one gain everywhere fixes the bank-wide problem
    (eight voices spread over 4.7 LU, all of them too quiet) while leaving the
    dynamics inside a video exactly as the synthesiser produced them.
    """
    # Thread-unique probe: two videos sharing a voice calibrate concurrently
    # from the render pool, and a shared filename let one truncate the wav
    # while the other's loudness pass was still reading it.
    probe = CONTENT / "work" / f"cal_{name}_{threading.get_ident()}.wav"
    probe.parent.mkdir(parents=True, exist_ok=True)
    try:
        synth(CALIBRATION, name, probe)
        return round(TARGET_LUFS - loudness(probe), 2)
    finally:
        probe.unlink(missing_ok=True)


def music_beds() -> list[Path]:
    """Beds that have a licence record. A file on disk is not enough.

    Everything else in the foundry is free to use because a manifest says so
    and names the source. A bed with no manifest entry is a track of unknown
    provenance about to go under a thousand commercial posts -- which is
    exactly the thing `content/*/manifest.json` exists to prevent, so an
    unrecorded file is skipped rather than trusted. An interrupted fetch
    leaves precisely this state, so it is not hypothetical.
    """
    if not MUSIC.exists():
        return []
    record = MUSIC / "manifest.json"
    known = set(json.loads(record.read_text(encoding="utf-8"))) if record.exists() else set()
    beds, orphans = [], []
    for p in sorted(MUSIC.glob("*.m4a")):
        (beds if p.stem in known else orphans).append(p)
    if orphans:
        print(f"  ignoring {len(orphans)} bed(s) with no licence record in "
              f"{record.name}: {', '.join(o.name for o in orphans[:3])}"
              f"{' ...' if len(orphans) > 3 else ''}\n"
              "  re-run: python tool/reels/assets.py --music")
    return beds


# --------------------------------------------------------------------------
# Footage
# --------------------------------------------------------------------------

def _detail(path: Path) -> float:
    """How much is actually on this frame, as pixel spread.

    Brightness was the first attempt and it cannot work here: the app is a
    dark theme, so a full dashboard and an empty screen are both dark. Spread
    separates them outright -- measured over the shipped filmstrips, a settled
    dashboard reads 47 and the same screen mid-transition reads 2.5.
    """
    import statistics

    from PIL import Image

    with Image.open(path) as im:
        return statistics.pstdev(list(im.convert("L").resize((32, 64)).getdata()))


def _settled(pngs: list[Path]) -> int:
    """Index of the first frame that is actually showing the app.

    A filmstrip opens on the app still building itself -- the home reel starts
    on "Nothing logged yet" over seeded data that has not arrived, and a route
    transition fades through a near-black scrim. Both contribute shots that are
    mostly empty frame, which reads as a rendering fault rather than as a
    product. `TRIM_FRAMES` was a fixed guess at where that ends; measuring is
    both cheaper to be right about and self-correcting when the app's
    animations change.

    Against the strip's own busiest frame rather than an absolute threshold,
    so it does not need to know which screen it is looking at.
    """
    peak = max((_detail(p) for p in pngs[::5]), default=0.0)
    if peak <= 0:
        return TRIM_FRAMES
    for i, p in enumerate(pngs[: max(1, len(pngs) - 12)]):
        if _detail(p) >= peak * 0.6:
            return max(i, TRIM_FRAMES)
    return TRIM_FRAMES


def app_clips() -> list[Path]:
    """Encodes `content/frames/<name>/` into clips, skipping the load-in.

    Built on demand and cached: the filmstrips come from a Flutter run that is
    slow and deliberate, so this must never be part of a per-video render.

    Every strip is encoded at [APP_SPEED] (input framerate up, resampled back
    to [FPS]) and in two presentations: full-bleed (fill the width, crop the
    height upward -- the hero number huge, the tab bar sacrificed) and
    `<name>_framed` (the whole screen, tab bar included, behind rounded phone
    corners on the brand ground -- reads as somebody's phone). `_preferred`
    picks the framed variant for everything except the drag strips, where the
    number has to fill the frame.
    """
    CLIPS.mkdir(parents=True, exist_ok=True)
    rate = round(FPS * APP_SPEED, 3)
    for frames in sorted(p for p in FRAMES.glob("*") if p.is_dir()):
        pngs = sorted(frames.glob("*.png"))
        if len(pngs) <= TRIM_FRAMES:
            continue
        out = CLIPS / f"{frames.name}.mp4"
        framed = CLIPS / f"{frames.name}_framed.mp4"
        if out.exists() and framed.exists():
            continue
        start = _settled(pngs)
        if not out.exists():
            run(
                "ffmpeg", "-y", "-loglevel", "error",
                "-framerate", rate, "-start_number", start,
                "-i", str(frames / "%04d.png"),
                "-vf", f"scale={W}:-2:flags=lanczos,"
                       f"crop=w={W}:h={H}:x=0:y=(ih-oh)*0.35,"
                       f"fps={FPS},setsar=1",
                "-c:v", "libx264", "-preset", "veryfast", "-crf", "20",
                "-pix_fmt", "yuv420p", str(out),
            )
        if not framed.exists():
            from PIL import Image
            with Image.open(pngs[0]) as im:
                aspect = im.width / im.height
            # Raised and slightly shrunk so the caption band clears the
            # screen body -- the audit found captions crossing the app's own
            # type through the scrim. Geometry shared with cards (PHONE_*),
            # where the demo asserts band and phone never overlap.
            sh = int(H * cards.PHONE_H) // 2 * 2
            sw = int(sh * aspect) // 2 * 2
            x, y = (W - sw) // 2, int(H * cards.PHONE_TOP)
            ground, mask = cards.device_chrome(sw, sh, top=y)
            gp, mp = CLIPS / "_frame_bg.png", CLIPS / "_frame_mask.png"
            ground.save(gp)
            mask.save(mp)
            # An explicit -t on every input and the output. The looped PNGs
            # are infinite streams, and neither overlay's shortest/eof_action
            # nor alphamerge's framesync reliably ends against them -- the
            # encode ran until killed. The clip's length is known arithmetic,
            # so state it instead of relying on EOF semantics.
            secs = round((len(pngs) - start) / rate, 3)
            run(
                "ffmpeg", "-y", "-loglevel", "error",
                "-framerate", rate, "-start_number", start,
                "-i", str(frames / "%04d.png"),
                "-loop", "1", "-t", secs, "-i", gp,
                "-loop", "1", "-t", secs, "-i", mp,
                "-filter_complex",
                f"[0:v]scale={sw}:{sh}:flags=lanczos[fg];"
                f"[2:v]format=gray[m];[fg][m]alphamerge[fga];"
                f"[1:v][fga]overlay=x={x}:y={y}:eof_action=endall,"
                f"fps={FPS},setsar=1,format=yuv420p[v]",
                "-map", "[v]", "-t", secs,
                "-c:v", "libx264", "-preset", "veryfast", "-crf", "20",
                "-pix_fmt", "yuv420p", str(framed),
            )
    # A clip shorter than one minimum shot plus its transition tail can only
    # ever stream-loop -- the `reveal` strip came out 0.5 s after the settle
    # trim and looped silently under every beat that drew it. Dropped here,
    # loudly, rather than looped downstream.
    clips = sorted(CLIPS.glob("*.mp4"))
    short = [p for p in clips if clip_seconds(str(p)) < MIN_SHOT + TRANS]
    if short:
        print(f"  dropping {len(short)} app clip(s) too short to cut: "
              + ", ".join(p.name for p in short))
    # Scenario strips are encoded above with everything else and then held out
    # of the general pool. They are footage of one specific van answering one
    # specific question, and a story about a summer water tank that draws a
    # January dashboard out of the pool is showing a number nobody said. They
    # are reached for by name, through [scenario_clips], or not at all.
    return [p for p in clips if p not in set(short) and "@" not in p.stem]


def scenario_clips(sc: dict) -> list[Path]:
    """This scenario's strips, or a [MissingCapture] naming what to film.

    Raised rather than substituted. Every substitute is a lie -- the footage
    that is *nearly* right shows a different number from the one the voice is
    saying, and there is nothing downstream that can notice.
    """
    app_clips()                       # encode anything newly filmed, cached
    out = []
    for screen in sc["screens"]:
        stem = scenarios.dir_name(sc, screen)
        hit = [CLIPS / f"{stem}.mp4", CLIPS / f"{stem}_framed.mp4"]
        if not all(p.exists() for p in hit):
            raise scenarios.MissingCapture(
                f"no footage for {stem}. Either it was never filmed, or an "
                f"axis of {sc['id']} changed since it was -- the hash in the "
                f"name is what tells those apart, and both are fixed the same "
                f"way:\n"
                f"  python tool/reels/scenarios.py --write --only "
                + " --only ".join(f"{a}={v}" for a, v in sc["axes"].items())
                + "\n  flutter test test/aso_shots_test.dart --tags aso "
                  "--run-skipped --update-goldens --plain-name scenarios "
                  "--dart-define=VANTERA_API_URL=https://api.invalid")
        # `app_clips` drops a too-short strip from the general pool; here there
        # is no pool to fall back to, so it has to be loud. A clip under one
        # shot plus its transition can only stream-loop, and a dashboard that
        # visibly restarts mid-sentence is the tell that the footage is
        # decoration -- which for this tier it is not.
        short = [p for p in hit if clip_seconds(str(p)) < MIN_SHOT + TRANS]
        if short:
            raise scenarios.MissingCapture(
                f"{short[0].name} is {clip_seconds(str(short[0])):.2f}s, under "
                f"the {MIN_SHOT + TRANS:.2f}s one shot needs. Re-film it with "
                f"more frames: scenarios.py --frames {scenarios.FRAMES_PER_SHOT}")
        out += hit
    return out


def broll_clips() -> list[Path]:
    return sorted(p for p in BROLL.glob("*.mp4"))


@lru_cache(maxsize=1024)
def clip_seconds(path: str) -> float:
    """Length of a footage file. Cached -- this is called per shot per video."""
    try:
        return duration(Path(path))
    except Exception:
        return 0.0


# --------------------------------------------------------------------------
# Shots
# --------------------------------------------------------------------------

def hold_shots(paths: list[Path], seconds: float) -> list[tuple[Path, float, float]]:
    """Divides [seconds] evenly across a card's reveal frames.

    Cards are timed by their own sequence, not by [SHOT_SECONDS]. Running a
    card through `plan_shots` gave a two-second hook beat exactly one shot,
    which meant the card's *first* reveal frame -- one word -- held for the
    whole beat and the hook was never seen. A still has no length of its own,
    so nothing in `plan_shots` could have known to cut it.
    """
    n = max(1, len(paths))
    each = seconds / n
    return [(p, 0.0, round(each, 3)) for p in paths[:n]]


# --------------------------------------------------------------------------
# Style seeds
# --------------------------------------------------------------------------
#
# Mandatory across Tier 2, and the reason is arithmetic rather than taste.
# Tier 1 is thirty bodies of somebody's life and no two of them look alike
# because no two of them ARE alike. Tier 2 is one skeleton asked about a
# hundred and sixty two vans: same seven sentences, same screen, same
# dashboard. Left alone that is a faceless channel -- the exact texture the
# whole engine exists not to have -- and the fix cannot be more writing,
# because the writing is the part that has to stay identical for the format to
# be a format.
#
# So the LOOK varies instead, seeded per body so it is stable across a
# re-render and across a body's hook siblings (they are the same video with a
# different first sentence; a sibling that is graded differently is a
# confound in the one experiment this bank runs).
#
# Four knobs, each one thing a human editor would actually change between
# episodes:
#
#   grade    the colour. One `eq`/`colorbalance` pass over the joined body.
#   rhythm   how often it cuts, as a multiplier on SHOT_SECONDS.
#   framing  how far the push-in travels, as a multiplier on the zoom target.
#   entry    which screen the video opens on, out of the preferred pool.

STYLE_GRADES = {
    "neutral": "",
    "warm": "eq=contrast=1.06:saturation=1.10,colorbalance=rm=0.04:bh=-0.03",
    "cool": "eq=contrast=1.08:saturation=0.94,colorbalance=bm=0.05:rh=-0.03",
    "punch": "eq=contrast=1.14:saturation=1.04:gamma=0.97",
}
STYLE_RHYTHM = {"slow": 1.35, "even": 1.0, "quick": 0.78}
STYLE_FRAMING = {"tight": 1.10, "plain": 1.0, "wide": 0.92}
STYLE_ENTRIES = 3


def style_for(body_id: str) -> dict:
    """This body's look. Deterministic, and shared by its hook siblings.

    Seeded off a *different* string from the render seed ("style:" + id) so
    that changing one does not silently reshuffle the other -- the render seed
    picks the voice, the bed and the footage, and a video whose grade moved
    because its music moved is two variables changing as one.
    """
    seed = int(hashlib.sha256(("style:" + body_id).encode()).hexdigest()[:12], 16)
    grades, rhythms, frames = (list(STYLE_GRADES), list(STYLE_RHYTHM),
                               list(STYLE_FRAMING))
    return {
        "grade": grades[seed % len(grades)],
        "rhythm": rhythms[(seed // 7) % len(rhythms)],
        "framing": frames[(seed // 53) % len(frames)],
        "entry": (seed // 211) % STYLE_ENTRIES,
    }


def plan_shots(seconds: float, pick, rng: random.Random, lengths=None,
               rhythm: float = 1.0) -> list[tuple[Path, float, float]]:
    """Cuts [seconds] into shots, each a (clip, in-point, length).

    Two rules, both learned from watching the first bank.

    A shot never outruns its own clip. The app filmstrips are shorter than a
    beat, so playing one under a whole beat meant `-stream_loop` and a visible
    restart every 1.7 seconds -- on the one piece of footage a competitor
    cannot shoot. Now the clip's length is a ceiling on the shot's, and a beat
    that needs more simply cuts again.

    And the in-point is random. Stock clips all open on the same slow
    establishing hold, so cutting from the head every time made a 150-clip
    library look like a 20-clip one; starting somewhere inside it means the
    same clip twice in a bank does not read as the same shot twice.
    """
    measure = lengths or clip_seconds
    shots: list[list] = []
    left = seconds
    while left > 0.05:
        clip = pick()
        avail = measure(str(clip)) if clip.suffix.lower() != ".png" else math.inf
        if avail <= 0:
            avail = math.inf
        elif avail != math.inf:
            # Reserve the crossfade tail: a non-final shot decodes TRANS
            # extra for the transition into its neighbour, and that footage
            # has to exist past the shot's own end.
            avail = max(MIN_SHOT, avail - TRANS)

        # Divide what is left evenly rather than taking a full shot and
        # leaving the remainder. Taking SHOT_SECONDS greedily and folding the
        # last sliver into its neighbour was the first attempt and it broke
        # the cadence ceiling it was meant to enforce: an 8 s beat came out
        # 2.6 + 2.6 + 2.8. An even division is never over the ceiling and
        # never leaves a sliver in the first place.
        want = left / max(1, math.ceil(left / (SHOT_SECONDS * rhythm)))
        length = min(want, avail)
        start = rng.uniform(0, max(0.0, avail - length)) if avail != math.inf else 0.0

        shots.append([clip, round(start, 3), round(length, 3)])
        left -= length

    # A clip shorter than its share can still leave a tail too brief to read
    # as a cut. Borrowing from the shot before it is always legal -- shortening
    # a shot cannot run it off the end of its own clip.
    if len(shots) > 1 and shots[-1][2] < MIN_SHOT:
        owed = MIN_SHOT - shots[-1][2]
        shots[-2][2] = round(shots[-2][2] - owed, 3)
        shots[-1][2] = MIN_SHOT
    return [tuple(s) for s in shots]


def first_frame(video: Path, out: Path) -> Path | None:
    """Frame zero of [video], as a PNG. The loop frame.

    Appended to the end of the CTA tail so a post's last picture is its first
    picture and it loops without a seam. Short-form counts a rewatch as watch
    time, and watch time is what decides whether a post reaches anyone beyond
    the followers a new account does not have -- so a rewatch the viewer falls
    into by accident is the cheapest distribution there is.

    Extracted rather than re-drawn because only the finished segment knows what
    it opened on: a `hook_card` archetype opens on lime type, a `number` one on
    a dark mono figure, and one over `app` on the product itself. Re-drawing a
    hook card for all three produced a "loop" between two frames that had
    nothing in common.
    """
    try:
        run("ffmpeg", "-y", "-loglevel", "error", "-i", video,
            "-frames:v", "1", "-f", "image2", out)
    except Exception:
        return None  # a loop is a bonus, never a reason to lose the video
    return out if out.exists() else None


def silent_seconds(text: str) -> float:
    """How long an unnarrated beat has to hold for its words to be read.

    Chunked exactly as `cards.chunk_texts` chunks it, so the beat lasts as
    long as its own captions take rather than as long as a fixed guess. A
    silent video that runs at the same pace as a narrated one either flashes
    its captions past unread or holds an empty frame after them.
    """
    need = sum(max(MIN_CHUNK_SECONDS, len(c) / MAX_CPS + SILENT_CHUNK_PAD)
               for c in cards.chunk_texts(text))
    return max(SILENT_MIN_BEAT, need)


def merge_chunks(groups: list[list[str]], spoken: float, total: float
                 ) -> list[list[str]]:
    """Folds flash-frame caption chunks into their neighbours.

    The audited video had a 0.25 s single-word caption. A chunk whose window
    comes out under [MIN_CHUNK_SECONDS] is merged into a neighbour and the
    windows re-derived until every chunk holds long enough to register.

    Deliberately NOT the cps enforcement point: a window is proportional to
    its chunk's syllables, so merging barely moves chars/sec -- for voiced
    beats cps is governed upstream by the slowed voice and the 2.7 effective
    words/sec gate (3.04 words/sec is ~15 chars/sec), and for silent beats
    by [silent_seconds], which prices reading time from the cps rule
    directly. Letting cps trigger merges here cascaded whole beats into one
    three-line wall of text.
    """
    while len(groups) > 1:
        wins = caption_windows([" ".join(g) for g in groups], spoken, total)
        bad = next(
            (i for i, (a, b) in enumerate(wins) if (b - a) < MIN_CHUNK_SECONDS),
            None,
        )
        if bad is None:
            break
        k = bad - 1 if bad > 0 else 0
        groups[k:k + 2] = [groups[k] + groups[k + 1]]
    return groups


# --------------------------------------------------------------------------
# Footage semantics -- what a beat is about steers what plays behind it
# --------------------------------------------------------------------------
#
# The audit found footage chosen at random against the words: a hook about
# the number opened on the log screen, "no signal" copy played over a city
# street. Beat keywords map to app screens (and, best-effort, to b-roll fetch
# queries, for clips whose manifest recorded one). First match wins, so the
# more specific classes sit first.

SCREEN_HINTS: list[tuple[re.Pattern, tuple[str, ...]]] = [
    (re.compile(r"\b(grey|dump|waste|empty|emptying)\b", re.I),
     ("resource_grey",)),
    (re.compile(r"\b(drag|slider|bigger|build|upgrade)\b", re.I),
     ("tune_drag", "tune_drag_b", "systems_drag", "systems")),
    (re.compile(r"\b(week|seven days|forecast|weather|sky)\b", re.I),
     ("forecast", "home")),
    # NOT a bare "stop": "a stop on the trip" is a dump stop, and matching it
    # here put the offline-downloads list -- a screen of megabytes and region
    # names -- under a line about emptying a tank. The map screens need a
    # word that is actually about maps.
    (re.compile(r"\b(map|maps|detour|offline|signal|ranked|route)\b", re.I),
     ("regions",)),
    (re.compile(r"\b(log|logged|fill|fills)\b", re.I),
     ("log",)),
    (re.compile(r"\b(number|days?|stay|parked|trip|how long)\b", re.I),
     ("home", "tune_drag")),
]

# First match wins, so the order IS the priority: the specific resource a
# line names beats the generic place it happens in. A line about the grey
# tank plays over a draining sink, not over the campsite it drained at.
#
# Every class lists a fallback tag that the original fetch already collected,
# so a library cached before `assets.QUERIES` grew still matches something
# rather than dropping through to the whole pool -- which is what the classes
# exist to stop. `broll_hint` falls back to the pool only when a class has no
# cached clip at all.
BROLL_CLASSES: list[tuple[re.Pattern, tuple[str, ...]]] = [
    (re.compile(r"\b(signal|offline|phone|ferry|bars)\b", re.I),
     ("remote road", "no signal")),
    # Grey before fresh: "the grey tank, the one the sink and shower drain
    # into" says both, and the picture the sentence is about is the drain.
    (re.compile(r"\b(grey|waste|sink|drains?|drained|dump|empty\w*|wash\w*)\b", re.I),
     ("sink drain", "washing", "water")),
    (re.compile(r"\b(gas|bottles?|propane|heater|kettle|brews?|cook\w+|stove)\b", re.I),
     ("gas bottle", "stove flame", "cooking")),
    (re.compile(r"\b(batter\w+|power|amp hours?|monitor|percentage|fridge|flat)\b", re.I),
     ("battery power", "solar panel", "interior")),
    (re.compile(r"\b(water|showers?|tanks?|litres?|fills?|filled|gauges?)\b", re.I),
     ("water", "washing")),
    (re.compile(r"\b(winter|february|march|december|cold\w*|freezing|frost)\b", re.I),
     ("winter", "heater cold")),
    (re.compile(r"\b(solar|sun|panels?|array|roof|july|august|summer)\b", re.I),
     ("solar", "sunrise")),
    (re.compile(r"\b(road|driv\w+|home|leav\w+|ferry|motorway|detour|route)\b", re.I),
     ("road", "driving")),
    (re.compile(r"\b(camp\w*|parked|spot|nights?|weekends?|weeks?|sleep\w*|"
                r"years?|season|trips?)\b", re.I),
     ("camping", "parked", "interior", "sunset")),
    # Last, and the reason nothing falls through: sentence one always says
    # `van` and most other lines do too, so a line that names no resource at
    # all is still a line about the van, and van footage is the noun it says.
    # Only a line with none of the above reaches this.
    (re.compile(r"\b(vans?|van's|vanlife|campervans?|motorhomes?|build\w*)\b", re.I),
     ("van life", "interior", "parked", "door open")),
]


def screen_hint(text: str) -> tuple[str, ...]:
    """App screens this line should play over, or () for no preference."""
    for pat, screens in SCREEN_HINTS:
        if pat.search(text):
            return screens
    return ()


@lru_cache(maxsize=1)
def _broll_queries() -> dict[str, str]:
    """Clip id -> the fetch query it was found by, from the b-roll manifest."""
    record = BROLL / "manifest.json"
    if not record.exists():
        return {}
    try:
        entries = json.loads(record.read_text(encoding="utf-8"))
    except ValueError:
        return {}
    return {cid: (info.get("query") or "").lower()
            for cid, info in entries.items() if isinstance(info, dict)}


def broll_class(text: str) -> tuple[str, ...]:
    """The fetch-query tags this line's footage should come from, or ()."""
    for pat, tags in BROLL_CLASSES:
        if pat.search(text):
            return tags
    return ()


def broll_hint(text: str, pool: list[Path], carry: str = "") -> list[Path]:
    """B-roll whose fetch query matches the line, or the whole pool.

    [carry] is the line to fall back on when this one names nothing you can
    photograph -- `render` passes the video's own opening sentence, which by
    the corpus law always names the van and usually the resource too. That is
    what an editor does with "Neither of you can prove it": hold the shot the
    story is already on rather than cut to a new subject for one sentence.
    Cutting away there was the loudest "assembled from stock" tell left, and
    the alternative -- rewriting every connective sentence until it contains a
    photographable noun -- would wreck the prose to feed the picker.

    Best-effort past that: only clips whose manifest recorded a query can
    match, and a class with no cached clips falls back to everything.
    """
    queries = _broll_queries()
    if not queries:
        return pool
    for line in (text, carry):
        for tags in ([broll_class(line)] if line else []):
            if not tags:
                continue
            hit = [p for p in pool
                   if any(t in queries.get(p.stem, "") for t in tags)]
            if hit:
                return hit
    return pool


def _single_shot(seconds: float, pool: list[Path], rng: random.Random
                 ) -> list[tuple[Path, float, float]]:
    """One unbroken shot for the hook beat.

    The background must not change screens while the hook is still revealing
    -- a cut under arriving display type reads as two things demanding the
    same second. Prefers a clip long enough to hold the whole beat; if none
    exists, falls back to the normal planner rather than looping.
    """
    fits = [p for p in pool if clip_seconds(str(p)) >= seconds + TRANS]
    if fits:
        clip = rng.choice(fits)
        start = rng.uniform(0.0, max(0.0, clip_seconds(str(clip)) - seconds - TRANS))
        return [(clip, round(start, 3), round(seconds, 3))]
    return plan_shots(seconds, lambda: rng.choice(pool), rng)


@lru_cache(maxsize=1)
def bed_moods() -> dict[str, str]:
    """Bed id -> mood, derived from the fetch query in the music manifest.

    Best-effort: a bed registered by hand with no query stays untagged and
    eligible everywhere. The audit found an upbeat bed under a 2 a.m.-anxiety
    pain; this is the cheap end of fixing that.
    """
    record = MUSIC / "manifest.json"
    if not record.exists():
        return {}
    try:
        entries = json.loads(record.read_text(encoding="utf-8"))
    except ValueError:
        return {}
    out = {}
    for bid, info in entries.items():
        q = (info.get("query") or "").lower() if isinstance(info, dict) else ""
        if not q:
            continue
        calm = ("lofi", "ambient", "minimal", "acoustic", "calm")
        out[bid] = "calm" if any(w in q for w in calm) else "upbeat"
    return out


# Which mood a retelling frame prefers under it. A story told from its bad
# ending wants a calm bed; unlisted frames take any bed.
FRAME_MOOD = {"consequence": "calm", "you": "calm"}


def _syllables(word: str) -> int:
    # ponytail: vowel-group count, not a dictionary; swap in forced alignment
    # only if the karaoke visibly drifts.
    return max(1, len(re.findall(r"[aeiouy]+", word.lower())))


def caption_windows(chunks: list[str], spoken: float, total: float) -> list[tuple[float, float]]:
    """When each caption chunk is on screen, distributed by syllable count.

    Syllables rather than characters because "through" and "away" are seven
    and four letters and one and two beats of speech. On TTS output, which is
    metronomically even, this is accurate to well under a chunk. The last
    chunk is held through the beat's trailing pause: letting it disappear
    during the silence leaves the frame bare for a third of a second before
    the cut, which reads as a dropped frame.
    """
    weights = [max(1, sum(_syllables(w) for w in c.split())) for c in chunks]
    total_w = sum(weights)
    out, t = [], 0.0
    for i, w in enumerate(weights):
        end = t + spoken * w / total_w
        out.append((round(t, 3), round(total if i == len(weights) - 1 else end, 3)))
        t = end
    return out


def word_windows(words: list[str], window: tuple[float, float]) -> list[tuple[float, float]]:
    """A chunk's window, split across its words -- the karaoke clock."""
    t0, t1 = window
    weights = [_syllables(w) for w in words]
    total_w = sum(weights) or 1
    out, t = [], t0
    span = t1 - t0
    for i, w in enumerate(weights):
        end = t1 if i == len(weights) - 1 else t + span * w / total_w
        out.append((round(t, 3), round(end, 3)))
        t = end
    return out


# --------------------------------------------------------------------------
# Rendering
# --------------------------------------------------------------------------

SFX = CONTENT / "sfx"
_sfx_lock = threading.Lock()


def sfx_bank() -> dict[str, Path]:
    """Whooshes, a pop and a riser, synthesised once with ffmpeg's lavfi.

    Generated rather than downloaded: shaped noise with an envelope is what
    a UI whoosh *is*, there is no licence to record, and nothing to fetch.
    Seeded so the bank is byte-stable.
    """
    spec = {
        "whoosh1": ("anoisesrc=d=0.45:c=pink:a=0.8:s=7,highpass=f=300,"
                    "lowpass=f=3200,afade=t=in:d=0.18,afade=t=out:st=0.22:d=0.22"),
        "whoosh2": ("anoisesrc=d=0.35:c=brown:a=0.9:s=11,highpass=f=200,"
                    "lowpass=f=2400,afade=t=in:d=0.12,afade=t=out:st=0.16:d=0.18"),
        "pop": "sine=f=740:d=0.10,afade=t=out:st=0.02:d=0.08",
        "riser": ("anoisesrc=d=1.3:c=pink:a=0.7:s=13,lowpass=f=2600,"
                  "afade=t=in:d=1.05,afade=t=out:st=1.05:d=0.25"),
    }
    with _sfx_lock:
        SFX.mkdir(parents=True, exist_ok=True)
        out = {}
        for name, graph in spec.items():
            p = SFX / f"{name}.wav"
            if not p.exists():
                run("ffmpeg", "-y", "-loglevel", "error", "-f", "lavfi",
                    "-i", graph, "-ar", "48000", "-ac", "1", p)
            out[name] = p
        return out


def _shot_chain(i: int, path: Path, length: float, extra: float,
                rng: random.Random, zspan: tuple[float, float] | None = None,
                framing: float = 1.0) -> str:
    """The filter chain for one shot -- decode, cover-crop, and *move*.

    Every shot moves. B-roll gets an eased pan across a 10% oversample; app
    footage and stills get an eased push-in via zoompan on a 2x oversample
    (2x is what makes zoompan's integer stepping sub-pixel at the output --
    the difference between a push and a jitter). [extra] is the transition
    tail decoded past [length]; motion eases over [length] and holds through
    the tail. [zspan] pins the zoom's endpoints -- card reveal steps pass a
    continuing span so the settle does not restart on every step.

    [framing] scales how far the push travels. It is the style seed's framing
    knob: the same dashboard pushed to 1.14 in one video and to 1.25 in the
    next is two shots rather than one shot posted twice, and it costs nothing
    because the oversample is already there.
    """
    total = length + extra
    still = path.suffix.lower() == ".png"

    # The loop frame must stay pixel-identical to the video's frame zero --
    # running it through the still-push drifted it x1.04 away from the frame
    # it exists to match.
    if still and path.stem == "loop":
        return (
            f"[{i}:v]fps={FPS},scale={W}:{H}:"
            f"force_original_aspect_ratio=increase:flags=lanczos,"
            f"crop={W}:{H},setsar=1,"
            f"trim=duration={total:.3f},setpts=PTS-STARTPTS,format=yuv420p[s{i}]"
        )

    push = still or path.stem in SCREEN_FOCUS or path.parent == CLIPS
    # Half the b-roll shots push instead of drifting -- a visible Ken Burns
    # with a random focus, so stock footage stops reading as a held still.
    kb = not push and rng.random() < 0.5

    if push or kb:
        if kb:
            fx, fy = rng.uniform(0.35, 0.65), rng.uniform(0.35, 0.65)
            z1 = rng.uniform(1.10, 1.20)
        else:
            fx, fy, z1 = SCREEN_FOCUS.get(
                path.stem, (0.5, 0.5, CARD_ZOOM if still else 1.14))
        z1 = 1.0 + (z1 - 1.0) * framing
        z0 = 1.0
        if zspan:
            z0, z1 = zspan
        frames = max(1.0, FPS * length)
        if zspan:
            # A continuing span is linear -- easing each step of a card
            # sequence would restart the settle at every reveal.
            ease = f"min(in/{frames:.2f},1)"
        else:
            ease = f"(1-pow(1-min(in/{frames:.2f},1),3))"
        return (
            f"[{i}:v]fps={FPS},scale={2 * W}:{2 * H}:"
            f"force_original_aspect_ratio=increase:flags=lanczos,"
            f"crop={2 * W}:{2 * H},setsar=1,"
            f"zoompan=z='{z0:.4f}+({z1:.4f}-{z0:.4f})*{ease}'"
            f":x='iw*{fx:.3f}*(1-1/zoom)':y='ih*{fy:.3f}*(1-1/zoom)'"
            f":d=1:s={W}x{H}:fps={FPS},"
            f"trim=duration={total:.3f},setpts=PTS-STARTPTS,format=yuv420p[s{i}]"
        )

    # B-roll: an eased drift across a 25% oversample -- up to ~270 px of
    # travel, where the old 10% gave ~108 px and read as static. crop
    # evaluates x/y per frame, so the pan is free; the zoom stays constant
    # because crop's w/h do not.
    sw, sh = 1350, 2400
    x0, y0 = rng.random(), rng.random()
    x1 = min(1.0, max(0.0, x0 + rng.choice((-1, 1)) * rng.uniform(0.3, 0.9)))
    y1 = min(1.0, max(0.0, y0 + rng.uniform(-0.4, 0.4)))
    ease = f"(1-pow(1-min(t/{length:.3f},1),3))"
    return (
        f"[{i}:v]fps={FPS},scale={sw}:{sh}:"
        f"force_original_aspect_ratio=increase:flags=lanczos,"
        f"crop={sw}:{sh},setsar=1,"
        f"crop={W}:{H}:x='(iw-ow)*({x0:.3f}+({x1 - x0:.3f})*{ease})'"
        f":y='(ih-oh)*({y0:.3f}+({y1 - y0:.3f})*{ease})',"
        f"trim=duration={total:.3f},setpts=PTS-STARTPTS,format=yuv420p[s{i}]"
    )


def _segment(shots, audio: Path, seconds: float, overlays, out: Path,
             *, gain_db: float = 0.0, music: tuple[Path, float] | None = None,
             rng: random.Random | None = None, cards_beat: bool = False,
             riser: bool = False, final: bool = False,
             end_fade: bool = False, framing: float = 1.0) -> None:
    """One beat: its shots, its line, its captions, and a slice of the bed.

    [shots]    (path, in-point, length) -- stills or footage, xfaded.
    [overlays] (png, from, to, animate) -- composited in order, each timed;
               animated ones fade in over 0.10 s with a 16 px eased rise.
    [music]    (path, offset) -- where in the bed this beat sits, so the
               bed runs continuously across a video assembled from segments.
    [riser]    schedules the riser SFX to land on this segment's end -- set
               on the beat *before* a payoff card.

    Shots join on xfade inside the one encode: shot k is decoded with the
    next transition's duration as a tail, offsets are the cumulative planned
    lengths, and the output runs exactly `sum(lengths)`.

    [final] marks a segment that reaches the finished file as-is (the CTA
    tail) and gets the delivery encode; body segments are intermediates that
    [join_body] re-encodes, so they take a fast cheap pass instead.
    [end_fade] fades the whole mix out over the last 0.8 s -- the music used
    to stop dead at the last frame.
    """
    rng = rng or random.Random(0)
    args = ["ffmpeg", "-y", "-loglevel", "error"]
    chains = []
    n = len(shots)
    lengths = [s[2] for s in shots]

    # Transition per internal boundary: card reveals always arrive on a short
    # fade; footage mostly crossfades, occasionally whips.
    bounds = []
    for _ in range(n - 1):
        if cards_beat:
            bounds.append(("fade", TRANS_CARD))
        elif rng.random() < 0.7:
            bounds.append(("fade", TRANS))
        else:
            bounds.append((rng.choice(("slideleft", "slideup")), TRANS_WHIP))

    # Card sequences settle continuously: the zoom picks up where the last
    # reveal step left off instead of restarting.
    zspans = [None] * n
    if cards_beat and n:
        total_len = sum(lengths) or 1.0
        z, acc = 1.0, 0.0
        for i, length in enumerate(lengths):
            z_next = 1.0 + (CARD_ZOOM - 1.0) * (acc + length) / total_len
            zspans[i] = (z, z_next)
            z, acc = z_next, acc + length

    for i, (path, start, length) in enumerate(shots):
        extra = (bounds[i][1] + 0.07) if i < n - 1 else 0.0
        still = path.suffix.lower() == ".png"
        if still:
            args += ["-loop", "1", "-framerate", FPS, "-t", round(length + extra, 3),
                     "-i", path]
        else:
            # Seek before the input so ffmpeg decodes only what it uses.
            args += ["-ss", start, "-t", round(length + extra, 3),
                     "-stream_loop", "-1", "-i", path]
        chains.append(_shot_chain(i, path, length, extra, rng, zspans[i],
                                  framing=framing))

    if n > 1:
        cur, acc = "s0", lengths[0]
        for j in range(n - 1):
            kind, dur = bounds[j]
            offset = max(0.0, acc - 0.001)
            chains.append(
                f"[{cur}][s{j + 1}]xfade=transition={kind}:"
                f"duration={dur}:offset={offset:.3f}[x{j + 1}]"
            )
            cur = f"x{j + 1}"
            acc += lengths[j + 1]
        chains.append(f"[{cur}]null[bg]")
    else:
        chains.append("[s0]null[bg]")

    base = len(shots)
    src = "bg"
    for j, (png, t0, t1, anim) in enumerate(overlays):
        args += ["-loop", "1", "-framerate", FPS,
                 "-t", round(t1 - t0 + 0.1, 3), "-i", png]
        if anim:
            # Fade runs on the stream's own clock, so it comes before the
            # setpts shift; the 16 px rise is easeOutQuad in the overlay's
            # y expression. Word swaps inside a chunk pass anim=False --
            # instant is what karaoke looks like.
            chains.append(
                f"[{base + j}:v]format=rgba,fade=t=in:st=0:d=0.10:alpha=1,"
                f"setpts=PTS+{t0:.3f}/TB[c{j}]"
            )
            y = f"'16*pow(1-min((t-{t0:.3f})/0.12,1),2)'"
        else:
            chains.append(f"[{base + j}:v]format=rgba,setpts=PTS+{t0:.3f}/TB[c{j}]")
            y = "0"
        chains.append(
            f"[{src}][c{j}]overlay=x=0:y={y}:"
            f"enable='between(t,{t0:.3f},{t1:.3f})'[ov{j}]"
        )
        src = f"ov{j}"
    # xfade offsets rarely land on the frame grid, so the tail re-times to
    # constant 30 fps -- platforms and the concat both prefer CFR.
    chains.append(f"[{src}]fps={FPS},format=yuv420p[v]")

    # Audio. A beat may be narrated or silent and a bed may or may not have
    # been fetched; every shape must produce a stream with the same layout
    # and rate, or the concat that follows refuses them. On top of the base
    # mix: transition whooshes, card pops, an optional riser, and -- when
    # both voice and bed are present -- sidechain ducking, so the bed sits
    # hot between lines and dips under speech instead of hiding at -22 dB.
    nxt = base + len(overlays)
    voice_idx = music_idx = None
    if audio is not None:
        args += ["-i", audio]
        voice_idx = nxt
        nxt += 1
    if music:
        bed, offset = music
        args += ["-ss", offset, "-t", seconds, "-stream_loop", "-1", "-i", bed]
        music_idx = nxt
        nxt += 1

    # SFX events: a whoosh on most footage transitions, a pop on card reveal
    # steps, the riser ending on the segment's end. All from [rng], all well
    # under the voice.
    fx = sfx_bank()
    events: list[tuple[Path, float, float]] = []
    acc = lengths[0]
    for j in range(n - 1):
        if cards_beat:
            events.append((fx["pop"], acc, -24.0))
        elif rng.random() < 0.3:
            # 0.6 stacked a whoosh onto most cuts on top of karaoke swaps and
            # sped footage; at 0.3 a whoosh is punctuation again.
            events.append((fx[rng.choice(("whoosh1", "whoosh2"))], acc, -21.0))
        acc += lengths[j + 1]
    if riser:
        events.append((fx["riser"], max(0.0, seconds - 1.3), -20.0))

    fx_labels = []
    for k, (path, at, level) in enumerate(events):
        args += ["-i", path]
        ms = int(at * 1000)
        chains.append(
            f"[{nxt}:a]adelay={ms}|{ms},volume={level}dB,"
            f"aformat=sample_fmts=fltp:sample_rates=48000:channel_layouts=stereo"
            f"[fx{k}]"
        )
        fx_labels.append(f"[fx{k}]")
        nxt += 1

    if voice_idx is not None:
        # Pad the voice so the segment runs its full length rather than ending
        # with the speech; -shortest would cut the pause off every beat.
        chains.append(
            f"[{voice_idx}:a]apad,atrim=duration={seconds},volume={gain_db}dB[a0]"
        )
    if music_idx is not None:
        chains.append(
            f"[{music_idx}:a]atrim=duration={seconds},asetpts=PTS-STARTPTS,"
            f"aformat=sample_fmts=fltp:sample_rates=48000:channel_layouts=stereo"
            f"[bed0]"
        )

    if voice_idx is not None and music_idx is not None:
        # The duck. -14 dB base level is ~8 dB hotter than the old static
        # bed; the compressor pulls it down whenever the voice speaks.
        chains.append(f"[bed0]volume=-14dB[bed1]")
        chains.append("[a0]asplit[va][vk]")
        chains.append(
            "[bed1][vk]sidechaincompress="
            "threshold=0.03:ratio=8:attack=25:release=350[duck]"
        )
        mix_in = ["[va]", "[duck]"] + fx_labels
    elif voice_idx is not None:
        mix_in = ["[a0]"] + fx_labels
    elif music_idx is not None:
        chains.append(f"[bed0]volume={MUSIC_SOLO_DB}dB[a1]")
        mix_in = ["[a1]"] + fx_labels
    else:
        # A silent video with no bed cached. Still needs a real track: a
        # segment with no audio stream cannot be concatenated with one that
        # has, and the CTA tail always has.
        args += ["-f", "lavfi", "-t", seconds,
                 "-i", "anullsrc=r=48000:cl=stereo"]
        chains.append(f"[{nxt}:a]atrim=duration={seconds}[a1]")
        mix_in = ["[a1]"] + fx_labels

    if len(mix_in) > 1:
        # normalize=0 or amix scales every input down to avoid clipping,
        # which would undo the per-voice gain that was just measured.
        # duration=first: the first input is always the one padded/trimmed
        # to exactly [seconds].
        chains.append(
            f"{''.join(mix_in)}amix=inputs={len(mix_in)}:"
            f"duration=first:normalize=0[amix]"
        )
        pre = "amix"
    else:
        pre = mix_in[0].strip("[]")
    if end_fade:
        chains.append(f"[{pre}]afade=t=out:st={max(0.0, seconds - 0.8):.3f}:d=0.8[fout]")
        pre = "fout"
    chains.append(f"[{pre}]alimiter=limit=0.9:level=disabled[a]")

    preset, crf = ("medium", "18") if final else ("veryfast", "16")
    # The graph can outgrow Windows' 32K command line once a beat carries
    # per-word karaoke overlays, so it travels as a script file.
    graph = out.with_suffix(".fc")
    graph.write_text(";\n".join(chains), encoding="utf-8")
    try:
        run(
            *args,
            # `-/opt file` is ffmpeg 7+'s read-value-from-file syntax; the
            # old -filter_complex_script was removed.
            "-/filter_complex", graph,
            "-map", "[v]", "-map", "[a]", "-t", seconds,
            "-c:v", "libx264", "-preset", preset, "-crf", crf,
            "-profile:v", "high", "-level", "4.0", "-pix_fmt", "yuv420p",
            "-c:a", "aac", "-b:a", "192k", "-ar", "48000", "-ac", "2",
            "-video_track_timescale", "90000",
            out,
        )
    finally:
        graph.unlink(missing_ok=True)


def join_body(segments: list[Path], out: Path, rng: random.Random,
              grade: str = "") -> Path:
    """The body's beat segments become one clip, with a real transition at
    every boundary.

    The old assembly was `concat -c copy` over every segment, which made each
    beat boundary a hard unstyled cut and spliced a separate AAC encode at
    every one -- the two loudest "assembled by a script" tells in the bank.
    xfade joins the video and acrossfade the audio (c2=nofade: the outgoing
    pad dips under the incoming voice at full level, so no first phoneme is
    ever clipped).

    The CTA is NOT joined here. The body->CTA joint stays a `concat -c copy`
    keyframe cut so `batch.retag_cta` keeps re-tagging the bank without
    touching a body -- rule 2 survives the transition pass.

    [grade] is the style seed's colour pass, applied here because this is the
    one place the whole body goes through a single encode. Per-shot would be
    the same filter run twenty times and would risk two shots in one beat
    landing on different grades; a grade is a property of the video.
    """
    if len(segments) == 1:
        if grade:
            run("ffmpeg", "-y", "-loglevel", "error", "-i", segments[0],
                "-vf", grade, "-c:v", "libx264", "-preset", "medium",
                "-crf", "18", "-profile:v", "high", "-level", "4.0",
                "-pix_fmt", "yuv420p", "-c:a", "copy",
                "-video_track_timescale", "90000", out)
            return out
        shutil.copy(str(segments[0]), str(out))
        return out
    durs = [duration(s) for s in segments]
    args = ["ffmpeg", "-y", "-loglevel", "error"]
    for s in segments:
        args += ["-i", s]
    chains, offset = [], 0.0
    cur_v, cur_a = "0:v", "0:a"
    for j in range(1, len(segments)):
        kind = rng.choices(
            ["fade", "slideleft", "slideup", "circleopen", "wipeleft"],
            weights=[50, 20, 15, 8, 7])[0]
        offset += durs[j - 1] - BODY_TRANS
        chains.append(
            f"[{cur_v}][{j}:v]xfade=transition={kind}:"
            f"duration={BODY_TRANS}:offset={offset:.3f}[v{j}]")
        chains.append(
            f"[{cur_a}][{j}:a]acrossfade=d={BODY_TRANS}:c1=tri:c2=nofade[a{j}]")
        cur_v, cur_a = f"v{j}", f"a{j}"
    chains.append("[%s]fps=%s,%sformat=yuv420p[v]"
                  % (cur_v, FPS, grade + "," if grade else ""))
    graph = out.with_suffix(".fc")
    graph.write_text(";\n".join(chains), encoding="utf-8")
    try:
        run(*args, "-/filter_complex", graph,
            "-map", "[v]", "-map", f"[{cur_a}]",
            "-c:v", "libx264", "-preset", "medium", "-crf", "18",
            "-profile:v", "high", "-level", "4.0", "-pix_fmt", "yuv420p",
            "-c:a", "aac", "-b:a", "192k", "-ar", "48000", "-ac", "2",
            "-video_track_timescale", "90000", out)
    finally:
        graph.unlink(missing_ok=True)
    return out


# --------------------------------------------------------------------------
# SHOT LIST (writing law 5, pictures)
# --------------------------------------------------------------------------
#
# The script IS the shot list. Every line already decides its picture --
# `screen_hint`, `broll_class`, the payoff pin, the one-shot hook -- but it
# decided them privately at render time, inside the picker, so nobody could
# see the whole plan until a video existed. `shot_plan` derives that plan up
# front, one entry per beat, and three things consume it: the renderer (the
# picker reads the plan instead of re-deriving it), the gate (`law.shot_list`
# in `scripts.check` proves every line resolves to a picture), and meta.json
# (so a finished video can be read against the list it was planned as).

#: What a line is ABOUT, as the first photographable noun in it. A plan entry
#: names its subject so a reader of the list can see what the camera is on
#: without opening the pools.
SUBJECT_NOUNS = re.compile(
    r"\b(grey tank|fresh water|water tank|water|waste tank|battery|power|"
    r"solar|panels?|gas bottle|gas|propane|heater|fridge|kettle|shower|"
    r"sink|forecast|map|stops?|dump run|weekend|nights?|days?|trip|van)\b",
    re.I)


def subject_of(text: str) -> str:
    m = SUBJECT_NOUNS.search(text)
    return m.group(0).lower() if m else "the van"


def shot_plan(script: dict) -> list[dict]:
    """One planned shot per beat, derived from the words, nothing rendered."""
    plans: list[dict] = []
    last_named = ""
    for i, b in enumerate(script["beats"]):
        text = b.get("text", "")
        visual = b.get("visual", "app")
        entry: dict = {"beat": i, "visual": visual,
                       "subject": subject_of(text)}
        if b.get("role") == "hook":
            # The autoplay frame holds ONE unbroken shot while the display
            # type lands complete -- a cut under an arriving hook reads as
            # two things demanding the same second.
            entry["motion"] = "hold"
            entry["tags"] = list(broll_class(text))
        elif visual == "app":
            pinned = bool(b.get("payoff_shot"))
            entry["motion"] = "push"
            entry["payoff"] = pinned
            entry["screens"] = list(PAYOFF_SCREENS if pinned
                                    else screen_hint(text))
        else:
            tags = list(broll_class(text))
            entry["motion"] = "drift"
            entry["tags"] = tags
            # A line that names nothing photographable HOLDS the shot the
            # story is already on -- cutting to a new subject for one
            # sentence is the loudest assembled-from-stock tell there is.
            entry["source"] = ("class:" + tags[0]) if tags else \
                ("hold" if i else "pool")
            if not tags and i:
                entry["carry_text"] = last_named
                entry["carries_beat"] = i - 1
        if broll_class(text):
            last_named = text
        plans.append(entry)
    return plans


def shot_list_faults(script: dict) -> list[str]:
    """Why this script fails as a shot list, or [].

    Repo-local because the tables it reads -- screens, stock classes, the
    payoff pin -- are Vantera's vocabulary, not the shared core's. Same
    standing as the pacing arithmetic in this file.
    """
    beats = script["beats"]
    plans = shot_plan(script)
    out = []
    if len(plans) != len(beats):
        return ["shot list covers %d of %d beats" % (len(plans), len(beats))]
    for b, p in zip(beats, plans):
        if b.get("payoff_shot"):
            if p["visual"] != "app" or not p.get("payoff"):
                out.append("the payoff beat plans %r -- it must be the days "
                           "number on the app" % p["subject"])
        if p["motion"] == "hold" and b.get("role") != "hook":
            out.append("beat %d plans a hold outside the hook" % p["beat"])
        if b.get("role") == "hook" and p["motion"] != "hold":
            out.append("the hook plans motion -- it holds one unbroken shot")
    return out


def _picker(visual: str, script: dict, rng: random.Random, work: Path,
            app: list[Path], broll: list[Path], text: str = "", role: str = "",
            cta: dict | None = None, beat: dict | None = None,
            style: dict | None = None):
    """Returns (plan, mode) for a beat's `visual`.

    `plan(seconds)` gives the beat's shots. Cards are timed by their own
    reveal sequence and footage by the cadence ceiling, which is why this
    hands back a planner rather than a picker -- the two are cut on different
    clocks and pretending otherwise cost the hook card its hook.

    [mode] names the overlay the beat wants: `cards` (the frames are the
    words -- no overlay), `words` (the karaoke caption strip), or `hook`
    (the hook in display type over footage -- a hook is never set in the
    small strip, whatever it plays over).

    Footage follows the words: `screen_hint`/`broll_hint` narrow the pool to
    what the line is about, and the hook beat holds ONE shot -- the
    background must not change screens while the hook is still revealing.
    """
    rhythm = STYLE_RHYTHM.get((style or {}).get("rhythm", "even"), 1.0)

    def footage(pool: list[Path]):
        if role == "hook":
            # The entry object: which of the preferred shots the video opens
            # on, rotated per body. Every video in a format opening on the
            # same frame is what makes a feed read as one video posted two
            # hundred times, and it is the cheapest thing in the render to
            # vary -- the pool is already ranked, this just starts further
            # down it.
            entry = (style or {}).get("entry", 0)
            if pool and entry:
                pool = pool[entry % len(pool):] + pool[:entry % len(pool)]
            return (lambda seconds: _single_shot(seconds, pool, rng)), "hook"
        return (lambda seconds: plan_shots(seconds, lambda: rng.choice(pool),
                                           rng, rhythm=rhythm)), "words"

    # There is no `brand_card` branch, and its absence is the format decision
    # rather than an omission: the wordmark alone on a coloured field was the
    # one frame in a short video where nothing was happening, and it sat
    # exactly where the story turns. The name is SAID over the app being held
    # -- the same two seconds spent on the shot that could make somebody
    # download it. `spec.BEAT_VISUALS` makes the card unreachable upstream.

    # TIER 2 OPENS ON THE APP, never on scenic stock. The cut says b-roll for
    # beat 0 of every frame, which is right for an anchor -- an anecdote earns
    # the product reveal at the turn and showing it early answers the question
    # while the narration is still asking it. A scenario demo asks its
    # question ABOUT the screen, so there is nothing left to withhold, and
    # opening on a drone shot of a coastline is the shot that makes a demo
    # look like every other faceless account. Stock survives as mid-video
    # texture, which is the line `content_engine.md` draws.
    if role == "hook" and script.get("tier") == 2 and app:
        return footage(_preferred(app))
    planned = (beat or {}).get("plan") or {}
    if visual == "app" and app:
        pool = _preferred(app)
        # The plan decides, when the beat carries one; the fallbacks below
        # are for specs planned before law 5 existed.
        if "screens" in planned:
            hints = tuple(planned["screens"])
        else:
            hints = (PAYOFF_SCREENS if (beat or {}).get("payoff_shot")
                     else screen_hint(text))
        hinted = [p for p in pool if _screen(p) in hints]
        return footage(hinted or pool)
    if broll:
        # A holding line plays over the class of the shot it is HOLDING --
        # the last named line -- rather than re-deriving its own.
        class_text = planned.get("carry_text") or text
        return footage(broll_hint(class_text, broll, script.get("hook", "")))
    if app:  # no b-roll cached yet -- the app footage is a better fallback
        return footage(_preferred(app))
    blank = work / "plain.png"
    cards.hook_card("").save(blank)
    return (lambda seconds: [(blank, 0.0, seconds)]), ("hook" if role == "hook" else "words")


# The gesture strips stay full-bleed: their whole point is the number
# filling the frame while it responds. Everything else reads better framed.
FULL_BLEED = {"tune_drag", "tune_drag_b", "systems_drag"}


def _preferred(app: list[Path]) -> list[Path]:
    """App clips, best screens first, weighted rather than filtered.

    The first cut blocklisted the two text-dense screens and picked uniformly
    from the rest, which spent as much of the bank on the regions list as on
    the dashboard. The dashboard is the shot: it carries the hero number and
    the gauges, and it is the frame that has to be believed. So rank instead
    -- best screens three times as likely, worst still reachable, and nothing
    excluded outright in case a filmstrip is all somebody has.

    Where a screen exists in both presentations, the drag strips take the
    full-bleed clip and everything else the `_framed` one -- see [app_clips].
    """
    by_name: dict[str, dict[bool, Path]] = {}
    for p in app:
        by_name.setdefault(_screen(p), {})[p.stem.endswith("_framed")] = p
    ranked: list[Path] = []
    for name, variants in by_name.items():
        want_framed = name not in FULL_BLEED
        p = variants.get(want_framed, next(iter(variants.values())))
        ranked += [p] * max(1, 5 - SCREEN_RANK.get(name, 3))
    return ranked


def _save(frames, work: Path, stem: str) -> list[Path]:
    paths = []
    for i, im in enumerate(frames):
        p = work / f"{stem}{i}.png"
        im.save(p)
        paths.append(p)
    return paths


def _sequence(paths: list[Path]):
    """A picker that walks a list once and then holds on its last entry."""
    state = {"i": 0}

    def pick() -> Path:
        p = paths[min(state["i"], len(paths) - 1)]
        state["i"] += 1
        return p

    return pick


def body_prose(script: dict) -> str:
    """The story under the hook: everything the video says after sentence one.

    DERIVED, never stored. This used to live on the spec as `_claim_text`,
    which was the claim pool's handle in the assembler and survived the
    rewrite by being renamed -- so a field whose whole meaning was "the
    interpolated claim for this candidate" was still being carried through a
    pipeline that no longer had a claim pool. `spec.BANNED_KEYS` rejects any
    spec that has one now. The caption is a view of the paragraph, and a view
    is computed.

    Works from the beats when there are any and from the stored paragraph
    otherwise, because `batch.retag_cta` rewrites captions from `meta.json`
    alone, months after the specs have been regenerated.
    """
    beats = script.get("beats")
    if beats:
        return " ".join(b["text"] for b in beats[1:])
    paragraph = (script.get("paragraph") or "").strip()
    hook = (script.get("hook") or "").strip()
    if hook and paragraph.startswith(hook):
        return paragraph[len(hook):].strip()
    return paragraph


def caption_text(script: dict, cta: dict, tags: list[str], prompt: str = "") -> str:
    """The post caption. Tags are chosen per video -- see `batch.hashtags`.

    [prompt] is a question the viewer can answer without leaving the feed.
    Replies are the strongest ranking signal a post can earn and the cheapest
    to ask for, and the ones asked here are on-topic on purpose: somebody who
    has just guessed their own number in a comment is the same person who
    wants to know the real one.
    """
    # Prompt second, straight after the hook: the caption's first two lines
    # are all most viewers expand, and a question they can answer without
    # leaving the feed is worth more there than the claim.
    head = (
        f"{script['hook']}\n\n"
        + (f"{prompt}\n\n" if prompt else "")
        + f"{body_prose(script)}\n\n"
    )
    return (
        head
        + f"{cta['name']} - {cta['line']}\n"
        + (f"{cta['store']}\n" if cta["store"] else "")
        + "\n" + " ".join(tags) + "\n"
    )


def cta_segment(cta: dict, voice_name: str, gain: float, bed: Path | None,
                bed_at: float, work: Path, app: list[Path],
                rng: random.Random, *, loop_src: Path | None = None,
                voiced: bool = True, screen: str = "") -> tuple[Path, float]:
    """The CTA tail: the close played over the product, not a 5-second slate.

    App footage (the dashboard for preference) under a bottom-scrimmed
    overlay whose name, line and store chip arrive staggered; the last half
    second is the video's own first frame, so the post loops without a seam.
    Shared by `render` and `batch.retag_cta` -- the previous inline copy in
    each was already drifting.
    """
    wav = None
    if voiced and voice_name:
        wav = work / "cta.wav"
        seconds = max(cta["seconds"],
                      synth(cta_spoken(cta), voice_name, wav) + BEAT_PAD)
    else:
        seconds = max(cta["seconds"], silent_seconds(cta_read(cta)))

    loop_png = first_frame(loop_src, work / "loop.png") if loop_src else None
    hold = 0.45 if loop_png else 0.0

    if app:
        # Pinned to the hook beat's screen when the caller knows it -- the
        # loop frame is frame zero of the video, and footage that matches it
        # is what makes the loop invisible. Falls back to the dashboard.
        pool = ([p for p in app if screen and _screen(p) == screen]
                or [p for p in app if _screen(p) == "home"]
                or _preferred(app))
        shots = list(plan_shots(max(MIN_SHOT, seconds - hold),
                                lambda: rng.choice(pool), rng))
    else:
        slate = work / "cta_slate.png"
        cards.end_card(cta["name"], cta["line"], cta["store"]).save(slate)
        shots = [(slate, 0.0, round(max(MIN_SHOT, seconds - hold), 3))]
    if loop_png:
        shots.append((loop_png, 0.0, hold))

    reveals = _save(
        cards.end_overlay_reveals(cta["name"], cta["line"], cta["store"]),
        work, "ctao")
    body_end = round(max(0.0, seconds - hold), 3)
    overlays = []
    for r_i, p in enumerate(reveals):
        t0 = min(0.15 + 0.5 * r_i, max(0.0, body_end - 1.0))
        overlays.append((p, round(t0, 3), body_end, True))

    seg = work / "seg_cta.mp4"
    # The CTA reaches the finished file as-is (stream-copied at concat), so
    # it takes the delivery encode; the fade-out is the video's only audio
    # ending, and it also masks the loop cut.
    _segment(shots, wav, seconds, overlays, seg, gain_db=gain,
             music=(bed, bed_at) if bed else None, rng=rng,
             final=True, end_fade=True)
    return seg, seconds


@lru_cache(maxsize=1)
def _best_home_frame() -> str | None:
    """The busiest home-screen frame on disk -- the product cover's ground."""
    pngs = sorted((FRAMES / "home").glob("*.png"))
    if not pngs:
        return None
    return str(max(pngs[::10], key=_detail))


def render(script: dict, cta: dict, app: list[Path], broll: list[Path],
           voice_names: list[str], beds: list[Path] | None = None,
           seg_cache: Path | None = None) -> dict:
    """Renders one script into `content/bank/<id>/`.

    [seg_cache] is the hook-variant economy: a directory shared by one body's
    sibling scripts. Non-hook segments are copied from it when present and
    stored into it when not, so five hook variants cost one body render plus
    five hook segments and five tails -- not five videos. Safe because
    everything a shared segment depends on (voice, bed, footage choices) is
    seeded from `body_id`, which siblings share.
    """
    import batch  # for hashtags; imported here to keep the module cycle lazy

    started = time.time()
    out_dir = BANK / script["id"]
    out_dir.mkdir(parents=True, exist_ok=True)
    work = out_dir / "_work"
    work.mkdir(exist_ok=True)

    # Seeded from the *body* id, so a re-render is byte-stable and hook
    # siblings share every decision but the hook itself. Each beat gets its
    # own rng stream: with one shared stream, a different hook length would
    # shift every later beat's choices and no segment could ever be shared.
    seed_key = script.get("body_id") or script["id"]
    seed = int(hashlib.sha256(seed_key.encode()).hexdigest()[:12], 16)
    rng = random.Random(seed)
    style = style_for(seed_key)

    # A SCENARIO DEMO IS FILMED AGAINST ITS OWN VAN. The whole app pool is
    # replaced by this configuration's strips -- `scenario_clips` raises
    # `MissingCapture` naming the two commands that fix it and never falls
    # back, because the footage that is NEARLY right shows a different number
    # from the one the voice is saying and nothing downstream can detect that.
    if script.get("scenario"):
        app = scenario_clips(script["scenario"])
    voice_name = voice_names[seed % len(voice_names)]
    gain = voice_gain(voice_name)
    bed = None
    if beds:
        # Mood-matched where the manifest knows a bed's mood; untagged beds
        # stay eligible everywhere and an empty match falls back to all.
        want = FRAME_MOOD.get(script.get("frame", ""))
        moods = bed_moods()
        pool = ([b for b in beds if moods.get(b.stem, want) == want]
                if want else beds) or beds
        bed = pool[seed % len(pool)]
    bed_at = 0.0
    # The silent cohort. Every beat still carries its captions, so nothing is
    # lost except the synthetic voice -- see the note on SILENT_EVERY. An
    # archetype can force it (`silent: True` -- screen-record ASMR). But
    # never a silent *file*: with no bed cached, the video narrates
    # regardless, because silence is not a style, it is a broken upload.
    voiced = not SILENT_EVERY or ((seed // 7) % SILENT_EVERY != 0)
    if bed is None:
        voiced = True
    # A silent cut runs longer than a narrated one, because captions take
    # longer to READ than speech takes to say -- measured, 8 to 10 seconds
    # longer on the same script. The gate prices every script as narrated, so
    # left alone the silent cohort walks straight past the band it was
    # checked against: one shipped at 35.6s against a 34s ceiling and a 25.8s
    # price. Rather than shorten every story to fit its slowest possible cut,
    # a story that will not fit silently is simply narrated.
    if voiced is False:
        silent_total = body_length([
            beat_length(silent_seconds(b["text"]), beat_kind(b))
            for b in script["beats"]
        ]) + silent_seconds(cta_read(cta)) + BEAT_PAD
        if silent_total > MAX_SECONDS:
            voiced = True

    try:
        segments, used, shot_count = [], [], 0
        beats = script["beats"]

        # ONE TAKE (law 4): the story after the hook is synthesised as a
        # single continuous generation, and each beat's audio is sliced out
        # of it. The hook keeps its own take -- see `synth_take`.
        take_path = work / "body_take.wav"
        take_spans: list[tuple[float, float]] | None = None
        if voiced:
            _take_total, take_spans = synth_take(
                [b.get("spoken") or b["text"] for b in beats[1:]],
                voice_name, take_path)

        # The shot list (law 5), decided once for the whole script.
        plans = shot_plan(script)

        for i, beat in enumerate(beats):
            # Law 5: the plan is decided once, up front, and the picker
            # executes it -- it never re-derives a picture at cut time.
            planned = plans[i]
            beat = {**beat, "plan": planned}
            seg = work / f"seg{i}.mp4"
            cached = seg_cache / f"seg{i}.mp4" if seg_cache else None
            if cached and i > 0 and cached.exists():
                shutil.copy(str(cached), str(seg))
                info = json.loads(cached.with_suffix(".json")
                                  .read_text(encoding="utf-8"))
                used += info["used"]
                shot_count += info["shots"]
                segments.append(seg)
                bed_at += info["seconds"]
                continue
            brng = random.Random(seed * 8191 + i)

            # `text` is what a card or caption sets; `spoken` is what the voice
            # says. They differ wherever the copy carries a unit or a symbol --
            # the dashboard writes "6d 0h" and a synthesiser reads that as
            # "six DEE zero AITCH" unless it is handed "6 days and 0 hours".
            said = beat.get("spoken") or beat["text"]
            if not voiced:
                audio, spoken = None, silent_seconds(beat["text"])
            else:
                audio = work / f"{i}.wav"
                if i == 0:
                    spoken = synth(said, voice_name, audio)
                else:
                    t0, t1 = take_spans[i - 1]
                    spoken = t1 - t0
                    take_slice(take_path, t0, t1, audio)
            # The shared duration model: measured speech plus BEAT_PAD, held
            # up to the per-visual floor (net of transitions) and given the
            # payoff hold -- the exact arithmetic `scripts.check` priced.
            seconds = beat_length(spoken, beat_kind(beat))

            role = beat.get("role", "")
            plan, mode = _picker(beat["visual"], script, brng, work, app,
                                 broll, beat["text"], role, cta=cta, beat=beat,
                                 style=style)
            shots = plan(seconds)
            used += [s[0].name for s in shots]
            shot_count += len(shots)

            overlays = []
            if mode == "words":
                # Karaoke: chunk windows across the measured wav, word
                # windows within each chunk, one PNG per word with the hot
                # word in the accent. Chunks are clause-shaped
                # (`cards.chunk_texts`), then merged against the reading cap
                # -- no chunk under 0.4 s or over 17 chars/sec. The chunk's
                # first word fades in with a rise; word swaps are instant --
                # that is what karaoke looks like. The very first overlay of
                # the video never fades, so frame zero is never bare.
                groups = [c.split() for c in cards.chunk_texts(beat["text"])]
                groups = merge_chunks(groups, spoken, seconds)
                windows = caption_windows(
                    [" ".join(g) for g in groups], spoken, seconds)
                frames = cards.caption_word_frames(beat["text"], groups)
                for g_i, (group, win) in enumerate(zip(groups, windows)):
                    wins = word_windows(group, win)
                    for w_i, im in enumerate(frames[g_i]):
                        p = work / f"cap{i}_{g_i}_{w_i}.png"
                        im.save(p)
                        anim = w_i == 0 and not (i == 0 and g_i == 0)
                        overlays.append((p, wins[w_i][0], wins[w_i][1], anim))
            elif mode == "hook":
                # The hook in display type over footage, arriving a line at
                # a time across the front of the beat and holding to its end.
                reveals = _save(cards.hook_overlay_reveals(beat["text"]),
                                work, f"hookov{i}")
                span = max(0.4, spoken * 0.8)
                for r_i, p in enumerate(reveals):
                    t0 = span * r_i / max(1, len(reveals))
                    anim = not (i == 0 and r_i == 0)
                    overlays.append((p, round(t0, 3), round(seconds, 3), anim))

            # The riser leans into the payoff: it ends exactly where the next
            # beat's number lands on screen. It used to end on the brand card,
            # which is the same moment in the old cut and the wrong one in this
            # one -- a riser resolving on a logo builds a viewer up to be shown
            # a wordmark.
            riser = (i + 1 < len(beats)
                     and bool(beats[i + 1].get("payoff_shot")))
            _segment(shots, audio, seconds, overlays, seg,
                     gain_db=gain, music=(bed, bed_at) if bed else None,
                     rng=brng, cards_beat=(mode == "cards"), riser=riser,
                     framing=STYLE_FRAMING[style["framing"]])
            segments.append(seg)
            bed_at += seconds
            if cached and i > 0:
                shutil.copy(str(seg), str(cached))
                cached.with_suffix(".json").write_text(json.dumps({
                    "seconds": seconds, "shots": len(shots),
                    "used": [s[0].name for s in shots],
                }), encoding="utf-8")

        # The body becomes one clip with a transition at every beat boundary.
        joined = work / "body.mp4"
        join_body(segments, joined, random.Random(seed * 8191 + 499),
                  grade=STYLE_GRADES[style["grade"]])

        # Where the body ends and the CTA begins. The joined body and the CTA
        # each start on a keyframe, so this offset is an exact stream-copy cut
        # point -- which is what lets the CTA be swapped across the whole bank
        # later without re-encoding a single body.
        body_seconds = round(duration(joined), 3)

        # CTA tail -- over the product, capped tight, closing on the loop
        # frame so the post loops without a seam. The CTA's footage pool is
        # pinned to the screen the HOOK opened on: the loop lands back on
        # frame zero, and a loop between two different screens reads as a
        # cut, not a loop.
        hook_screen = _screen(Path(used[0])) if used else ""
        cta_seg, cta_seconds = cta_segment(
            cta, voice_name, gain, bed, body_seconds, work, app,
            random.Random(seed * 8191 + 997),
            loop_src=joined, voiced=voiced, screen=hook_screen)

        listing = work / "concat.txt"
        listing.write_text(
            f"file '{joined.resolve().as_posix()}'\n"
            f"file '{cta_seg.resolve().as_posix()}'\n", encoding="utf-8"
        )
        video = out_dir / "video.mp4"
        run("ffmpeg", "-y", "-loglevel", "error", "-f", "concat", "-safe", "0",
            "-i", listing, "-c", "copy", "-movflags", "+faststart", video)

        # Two covers: the finished hook card, and the product itself with the
        # hook over it. The thumbnail is the highest-leverage single image in
        # the funnel, and the first bank's two covers were both text slates --
        # the one thing every viewer saw first never showed the product.
        cards.hook_card(script["hook"]).convert("RGB").save(
            out_dir / "cover.jpg", quality=92)
        home = _best_home_frame()
        if home:
            cards.cover_product(script["hook"], home).save(
                out_dir / "cover_b.jpg", quality=92)
        else:
            cards.hook_card(script["hook"], invert=True).convert("RGB").save(
                out_dir / "cover_b.jpg", quality=92)
        tags = batch.hashtags(script, rng)
        prompt = batch.comment_prompt(script, rng)
        (out_dir / "caption.txt").write_text(
            caption_text(script, cta, tags, prompt), encoding="utf-8")
        # Brand-light attribution has a measurable surface after all: the
        # video itself carries no link, so the PINNED COMMENT is where the
        # name lives beside the question that earned the reply. Written per
        # render, counted by `insights`, because discipline nobody measures
        # is discipline that quietly stops.
        (out_dir / "pinned_comment.txt").write_text(
            f"{prompt}\n\n{cta['name']} - {cta['line']}", encoding="utf-8")

        seconds_total = round(duration(video), 2)
        meta = {
            **{k: v for k, v in script.items() if not k.startswith("_")},
            # The authored paragraph, so a rendered video can be walked back
            # to the prose it was cut from without the spec that made it --
            # and so Phase 7 can quarantine a render by the gate that passed it.
            "paragraph": script.get("_paragraph", ""),
            "gate_version": script.get("gate_version", 0),
            "voice": voice_name if voiced else "",
            "voiced": voiced,
            # Writing law 4, recorded: the narration after the hook is one
            # continuous synthesised take, sliced into beats -- not one wav
            # per sentence glued together.
            "sound_take": "one" if voiced else "",
            "voice_gain_db": gain if voiced else 0.0,
            "music": bed.name if bed else "",
            "footage": used,
            "shots": shot_count,
            "cuts_per_10s": round(10 * (shot_count + 1) / max(1.0, seconds_total), 1),
            "hashtags": " ".join(tags),
            "comment_prompt": prompt,
            "cta_variant": "store" if cta["store"] else "neutral",
            # Which cover was posted is the experiment's other free variable.
            # Set per video so the bank is split rather than uniform, and
            # recorded so week one can attribute to it.
            "cover_variant": "lime" if seed % 2 == 0 else "product",
            # The style seed, recorded rather than merely applied: `mixer`
            # asserts the scheduled Tier 2 run actually varies, and `report`
            # can rank by grade the week there are numbers to rank with.
            "style": "/".join((style["grade"], style["rhythm"],
                               style["framing"], str(style["entry"]))),
            "shot_plan": plans,
            "scenario": (script.get("scenario") or {}).get("id", ""),
            "judged_by": script.get("judged_by", "gate+judge"),
            "seconds": seconds_total,
            "body_seconds": body_seconds,
            "render_seconds": round(time.time() - started, 1),
        }
        (out_dir / "meta.json").write_text(
            json.dumps(meta, indent=2, ensure_ascii=False), encoding="utf-8"
        )
        return meta
    finally:
        # Frames and wavs are the bulk of the bytes and none of the value.
        shutil.rmtree(work, ignore_errors=True)


RESOURCE_LABELS = {"fresh": "Fresh water", "grey": "Grey water",
                   "power": "Power", "propane": "Propane"}


def _carousel_shot(text: str) -> str | None:
    """The app frame for the product slide: hinted screen, settled, busiest.

    The first TRIM_FRAMES frames of a filmstrip are the screen settling, and
    the busiest surviving frame is a screen with data on it -- the same rule
    the product cover uses to pick its ground.
    """
    for name in screen_hint(text) or ("home",):
        pngs = sorted((FRAMES / name).glob("*.png"))[TRIM_FRAMES:]
        if pngs:
            return str(max(pngs[::10], key=_detail))
    return None


def carousel(script: dict, cta: dict) -> Path:
    """The read-not-watched variant: five 4:5 panels built from the belief.

    The old cut pasted the story's prose onto four identical text panels:
    slide two repeated by slide three, the whole paragraph shipped as a
    wall, and the CTA landing on the quiet ground by parity. This cut builds
    each panel from the spec's already-distilled belief fields -- one idea
    per slide, lime bookends around a dark middle: hook, myth against
    truth, the belief's reveal over the question, the product over its own
    screenshot, the store.
    """
    out_dir = BANK / script["id"] / "carousel"
    out_dir.mkdir(parents=True, exist_ok=True)
    belief = script.get("belief") or {}
    beats = script.get("beats") or []

    def beat(i: int) -> str:
        return beats[i]["text"] if len(beats) > i else ""

    hook = script["hook"]
    myth = belief.get("thinks") or beat(1) or hook
    truth = belief.get("actually") or beat(2) or myth
    ask = belief.get("asks") or ""
    if not ask or ask.rstrip("?").lower() in hook.lower():
        ask = belief.get("costs") or beat(2) or ""
    reveal = belief.get("reveals") or belief.get("costs") or beat(2) or ""
    if reveal == ask:
        # No distilled thesis beyond the question: the question carries
        # the panel alone rather than being whispered twice.
        reveal = ""
    does = belief.get("does") or beat(3) or truth
    proof = belief.get("proof") or ""
    resource = script.get("resource") or ""
    hue = RESOURCE_HUES.get(resource, ACCENT)
    label = RESOURCE_LABELS.get(resource, "Vantera")

    panels = (
        cards.slide_hook(hook, 1, 5),
        cards.slide_myth(myth, truth, 2, 5),
        cards.slide_reveals(label, hue, ask, reveal, 3, 5),
        cards.slide_product(does, _carousel_shot(f"{does} {proof}"), hue,
                            4, 5, proof=proof),
        cards.slide_cta(cta["name"], cta["line"], cta["store"], 5, 5),
    )
    for i, img in enumerate(panels, start=1):
        img.save(out_dir / f"{i:02d}.png")
    return out_dir


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--n", type=int, default=5)
    ap.add_argument("--workers", type=int, default=4)
    ap.add_argument("--no-carousel", action="store_true")
    args = ap.parse_args()

    names = voices()
    if not names:
        raise SystemExit("no voices - run: python tool/reels/assets.py --voices")

    app, broll, beds = app_clips(), broll_clips(), music_beds()
    print(f"footage: {len(app)} app clips, {len(broll)} b-roll clips, {len(beds)} beds")
    if not app and not broll:
        raise SystemExit("no footage - film the app or run assets.py --broll")
    if not beds:
        # Worth being loud about now that a third of the bank is unnarrated:
        # a silent video with no bed is not a style, it is a broken upload.
        print(f"NO MUSIC BEDS. One video in {SILENT_EVERY} is rendered without "
              "narration and will have no audio at all.\n"
              "  run: python tool/reels/assets.py --music")

    cta = cta_config()
    if not cta["store"]:
        print("CTA: neutral brand end card (no App Store URL in content/cta.json)")

    scripts = [json.loads(p.read_text(encoding="utf-8"))
               for p in sorted(SCRIPTS.glob("*.json"))][: args.n]
    if not scripts:
        raise SystemExit("no scripts - run: python tool/reels/scripts.py --n 50")

    done, failed = [], []

    def one(s: dict):
        try:
            meta = render(s, cta, app, broll, names, beds)
            if not args.no_carousel:
                carousel(s, cta)
            done.append(meta)
            print(f"  {len(done):4d}/{len(scripts)}  {meta['seconds']:5.1f}s  "
                  f"{meta['shots']:2d} shots  {s['id'][:48]}", flush=True)
        except Exception as exc:
            failed.append((s["id"], str(exc).splitlines()[0]))

    started = time.time()
    with ThreadPoolExecutor(max_workers=args.workers) as pool:
        list(pool.map(one, scripts))

    elapsed = time.time() - started
    print(f"\nrendered {len(done)}/{len(scripts)} in {elapsed/60:.1f} min "
          f"({elapsed/max(1,len(done)):.1f}s each)")
    if done:
        secs = sorted(m["seconds"] for m in done)
        print(f"  length {secs[0]:.0f}-{secs[-1]:.0f}s, median {secs[len(secs)//2]:.0f}s")
        cuts = sorted(m["cuts_per_10s"] for m in done)
        print(f"  cuts per 10s: median {cuts[len(cuts)//2]:.1f}")
    for cid, why in failed[:10]:
        print(f"  FAILED {cid}: {why}")


def demo() -> None:
    """Self-check for the pure logic. Rendering itself is checked by --n 1."""
    cta = dict(CTA_DEFAULT)
    script = {
        "id": "t", "hook": "Not the battery. The grey tank.", "resource": "grey",
        "frame": "founder", "story_id": "p",
        "beats": [{"text": "Not the battery. The grey tank.", "visual": "broll"},
                  {"text": "Grey water fills first.", "visual": "app"}],
        "_paragraph": "Not the battery. The grey tank. Grey water fills first.",
    }

    cap = caption_text(script, cta, ["#vanlife", "#offgrid"])
    assert script["hook"] in cap and "#vanlife" in cap
    assert "None" not in cap and "http" not in cap, "no store line when there is no store"
    assert caption_text(script, {**cta, "store": "apps.apple.com/x"},
                        ["#a"]).count("apps.apple.com") == 1

    # The end card must be honest by default and only claim a store when told.
    assert CTA_DEFAULT["store"] == "", "default CTA must make no store claim"

    # A scenario strip is the `home` screen for ranking and hinting, and is
    # nobody's general-pool footage. Both halves matter: get the first wrong
    # and a hinted beat stops finding the dashboard; get the second wrong and
    # a story about a summer tank draws a January one out of the pool.
    sc = scenarios.scenario(crew="duo", sun="winter", tank="mid",
                            power="stock", heat="propane")
    stem = scenarios.dir_name(sc, "home")
    assert _screen(Path(f"{stem}.mp4")) == "home", stem
    assert _screen(Path(f"{stem}_framed.mp4")) == "home", stem
    assert "@" in stem, "scenario clips are held out of the pool by that @"

    # And an unfilmed scenario raises rather than resolving to something near.
    try:
        scenario_clips(dict(sc, hash="0" * 8))
    except scenarios.MissingCapture as e:
        assert "scenarios.py --write" in str(e), "the raise must say how to fix it"
    else:
        raise AssertionError("unfilmed scenario resolved to footage")

    # ...and the other half, which nothing exercised until a scenario demo
    # existed to exercise it: when the footage IS on disk, a Tier 2 script
    # must draw from THAT van and from nothing else. The failure this guards
    # is the quiet one -- a scenario demo that renders successfully over the
    # shared summer-duo dashboard, saying a winter solo van's number over it,
    # with no exception anywhere to notice.
    #
    # Stub clips rather than real ones: what is under test is the pool swap,
    # and encoding two filmstrips to check a list comprehension would put a
    # minute of ffmpeg in the selftest.
    fake = scenarios.scenario(crew="solo", sun="winter", tank="small",
                              power="modest", heat="propane")
    made = []
    try:
        CLIPS.mkdir(parents=True, exist_ok=True)
        for suffix in ("", "_framed"):
            q = CLIPS / f"{scenarios.dir_name(fake, 'home')}{suffix}.mp4"
            if not q.exists():
                shutil.copy(str(sorted(app_clips())[0]), str(q))
                made.append(q)
        pool = scenario_clips(fake)
        assert pool and all("@" in q.name for q in pool), pool
        assert all(scenarios.dir_name(fake, "home") in q.name for q in pool)
        # The general pool still refuses to hand a scenario strip to an
        # ordinary story -- a summer water anecdote must not draw a January
        # dashboard out of a shuffle.
        assert not [q for q in app_clips() if "@" in q.name]
        # A Tier 2 hook opens on the app; a Tier 1 hook still opens on b-roll,
        # because an anecdote earns the product reveal at its turn.
        work = CONTENT / "work"
        work.mkdir(parents=True, exist_ok=True)
        _, mode = _picker("broll", {"tier": 2}, random.Random(1), work, pool,
                          [], "the question", "hook", style=style_for("x"))
        assert mode == "hook"
        plan, _ = _picker("broll", {"tier": 2}, random.Random(1), work, pool,
                          [], "the question", "hook", style=style_for("x"))
        assert all("@" in Path(shot[0]).name for shot in plan(3.0)), (
            "a Tier 2 video opened on something other than its own van")
        plan, _ = _picker("broll", {"tier": 1}, random.Random(1), work, pool,
                          [Path("bro_x.mp4")], "the moment", "hook",
                          style=style_for("x"))
        assert not any("@" in Path(shot[0]).name for shot in plan(3.0)), (
            "a Tier 1 anchor revealed the product in its opening shot")
    finally:
        for q in made:
            q.unlink(missing_ok=True)

    # FOOTAGE FOLLOWS THE WORDS. Every line that plays over b-roll -- which is
    # every line before the turn -- has to name something a class can match,
    # or it plays over whatever the pool happens to hold and the video becomes
    # a stock montage with a story read over it. Checked against the real
    # corpus rather than a fixture, because it is the corpus that drifts: a
    # new story about a resource no class knows fails here, in the same
    # commit that added it.
    # The resource a line names beats the place it happens in, and the order
    # of BROLL_CLASSES is the only thing enforcing that. Each of these is a
    # real corpus line that names two classes, and each would take the wrong
    # picture under a reordering that looks harmless.
    for line, want in [
        ("It was the grey tank, the one the sink and shower drain into.", "sink drain"),
        ("The heater runs all night in a cold week and drains it in days.", "sink drain"),
        ("That kettle pulls more in ten minutes than the fridge does all afternoon.",
         "gas bottle"),
        ("I kept going flat two days into every van trip.", "battery power"),
        ("Best spot I ever parked the van, and on night two I left.", "camping"),
        ("The van upgrade you are saving for is probably the wrong one.", "van life"),
    ]:
        assert broll_class(line)[0] == want, (line, broll_class(line))

    # Every hook names a class of its own -- it is the shot the whole video
    # opens and loops on, and it is what a connective line falls back to.
    from corpus import beats_of, stories as _stories
    for t in _stories():
        for h in [beats_of(t["text"])[0]] + list(t["hooks"]):
            assert broll_class(h), f"{t['story_id']}: no footage class for {h!r}"

    # ------------------------------------------------------------------
    # Shot planning. This is what fixed the two worst visual faults in the
    # first bank -- a 1.7 s clip looping under an 8 s beat, and one picture
    # held for the whole beat -- so it is what has to be pinned down.
    # ------------------------------------------------------------------
    rng = random.Random(0)
    lengths = {"app.mp4": 1.73, "broll.mp4": 8.0}.get
    fake = lambda p: lengths(Path(p).name, 4.0)  # noqa: E731

    short, long = Path("app.mp4"), Path("broll.mp4")
    shots = plan_shots(8.0, lambda: short, rng, fake)
    assert abs(sum(s[2] for s in shots) - 8.0) < 0.05, "shots must cover the beat"
    assert all(s[2] <= 1.73 + 1e-6 for s in shots), (
        "a shot must never outrun its clip -- that is the loop, back again"
    )
    assert len(shots) >= 4, "an 8s beat on 1.7s clips has to cut several times"

    shots = plan_shots(8.0, lambda: long, rng, fake)
    assert all(s[2] <= SHOT_SECONDS + 1e-6 for s in shots), "cadence ceiling"
    assert len(shots) >= 3, f"an 8s beat must cut, got {len(shots)} shot(s)"
    assert any(s[1] > 0 for s in shots), "in-points must vary, not always the head"
    assert all(s[1] + s[2] <= 8.0 + 1e-6 for s in shots), "must stay inside the clip"

    # No slivers: a beat that divides badly folds the remainder in.
    for beat in (3.0, 4.1, 5.2, 6.4, 7.7):
        got = plan_shots(beat, lambda: long, rng, fake)
        assert all(s[2] >= MIN_SHOT for s in got), f"flash frame in {beat}s: {got}"

    # Cards are cut on their own clock. Timing them by SHOT_SECONDS gave a
    # two-second hook beat one shot, so the card's first reveal frame -- one
    # word -- held for the whole beat and the hook was never read.
    reveal = [Path(f"h{i}.png") for i in range(4)]
    held = hold_shots(reveal, 2.0)
    assert len(held) == 4, "every reveal frame must get screen time"
    assert abs(sum(s[2] for s in held) - 2.0) < 0.02, "and together fill the beat"
    assert [s[0] for s in held] == reveal, "in order, finishing on the whole hook"

    # Caption windows must cover the beat, run in order, and hold the last
    # chunk through the trailing pause rather than leaving a bare frame.
    wins = caption_windows(["one two", "three four", "five"], 3.0, 3.35)
    assert wins[0][0] == 0.0 and abs(wins[-1][1] - 3.35) < 1e-6
    assert all(a < b for a, b in wins), "every window must have width"
    assert all(wins[i][1] <= wins[i + 1][0] + 1e-6 for i in range(len(wins) - 1)), "in order"

    # The claim beat must reach for the dashboard, not the regions list.
    pool = _preferred([Path("home.mp4"), Path("explain.mp4"), Path("regions.mp4")])
    assert pool.count(Path("home.mp4")) > pool.count(Path("explain.mp4")), (
        "the hero screen must be likelier than a wall of body copy"
    )
    assert Path("explain.mp4") in pool, "but nothing is excluded outright"
    # `reveal` is deliberately near-empty in the product and unusable as a
    # backdrop; ranking it alongside `home` put blank frames under captions.
    ranked = _preferred([Path("home.mp4"), Path("reveal.mp4")])
    assert ranked.count(Path("home.mp4")) > ranked.count(Path("reveal.mp4")), (
        "reveal must not compete with the dashboard for the claim beat"
    )
    # The dashboard outranks the gesture strips, and that order was flipped:
    # a drag strip proves the number is live, but the number itself is what
    # every story in the corpus is about. The strips stay a close second --
    # they are still the only footage that shows the product responding.
    moving = _preferred([Path("tune_drag.mp4"), Path("home.mp4")])
    assert moving.count(Path("home.mp4")) > moving.count(Path("tune_drag.mp4")), (
        "the screen with the days number on it is the money shot"
    )
    assert moving.count(Path("tune_drag.mp4")) >= 4, (
        "...but an interaction strip must stay a strong second"
    )

    # The payoff beat is PINNED to a days-number screen: the sentence after
    # the name drop is the answer arriving, and it plays over the dashboard
    # even when its own keywords point at the grey screen.
    work = CONTENT / "work" / "_demo"
    work.mkdir(parents=True, exist_ok=True)
    app_pool = [Path("home.mp4"), Path("resource_grey.mp4"), Path("log.mp4")]
    payoff_plan, _ = _picker(
        "app", {"hook": ""}, random.Random(0), work, app_pool, [],
        text="It counts every wash and every washing up.",
        beat={"payoff_shot": True})
    assert {p.name for p, _, _ in payoff_plan(4.0)} == {"home.mp4"}, (
        "the payoff beat must play over the days number"
    )
    hinted_plan, _ = _picker(
        "app", {"hook": ""}, random.Random(0), work, app_pool, [],
        text="It counts every wash and every washing up.", beat={})
    assert {p.name for p, _, _ in hinted_plan(4.0)} == {"resource_grey.mp4"}, (
        "...and every other app beat still follows its keywords"
    )

    # A bed with no licence record must never reach a commercial post, even
    # though the file is sitting right there and works perfectly well.
    import tempfile
    with tempfile.TemporaryDirectory() as tmp:
        d = Path(tmp)
        (d / "ov_known.m4a").write_bytes(b"x")
        (d / "ov_orphan.m4a").write_bytes(b"x")
        (d / "manifest.json").write_text(json.dumps({"ov_known": {"license": "CC0"}}))
        real_music = globals()["MUSIC"]
        globals()["MUSIC"] = d
        try:
            got = [p.name for p in music_beds()]
        finally:
            globals()["MUSIC"] = real_music
    assert got == ["ov_known.m4a"], f"unrecorded bed must be skipped, got {got}"

    # ------------------------------------------------------------------
    # The call to action. On an organic feed there is no tappable link, so
    # the only route to an install is the viewer remembering a name and
    # typing it into a store search -- which means the search instruction
    # has to be said as well as shown, and has to appear the moment the
    # listing exists without re-rendering a single body.
    # ------------------------------------------------------------------
    assert cta_spoken(cta) == cta["spoken"], "no store, no store claim"
    routed = {**cta, "store": "Search Vantera"}
    assert cta_spoken(routed).endswith("Search Vantera."), cta_spoken(routed)
    assert "Search Vantera" in cta_read(routed)
    # ...and it must not be said twice when the config already includes it.
    doubled = {**cta, "store": "Vantera", "spoken": "Search Vantera on the App Store."}
    assert doubled["spoken"] == cta_spoken(doubled), "must not repeat the name"

    # A silent beat still has to hold long enough for its captions to be read,
    # and long enough that a one-word beat is not a flash frame.
    long_line = "Grey water fills before fresh water runs out on most vans today"
    assert silent_seconds(long_line) > silent_seconds("Grey water runs out.")
    assert silent_seconds("Wrong.") >= SILENT_MIN_BEAT, "no flash frames"
    # Reading time comes from the same cps rule the karaoke obeys, so every
    # silent chunk is on screen at least chars/MAX_CPS.
    need = sum(max(MIN_CHUNK_SECONDS, len(c) / MAX_CPS + SILENT_CHUNK_PAD)
               for c in cards.chunk_texts(long_line))
    assert abs(silent_seconds(long_line) - need) < 1e-6, (
        "a silent beat is exactly its own captions' reading time"
    )
    for c in cards.chunk_texts(long_line):
        assert len(c) / (len(c) / MAX_CPS + SILENT_CHUNK_PAD) <= MAX_CPS, c

    # A card sequence walks once and then holds, so a long beat over a short
    # reveal ends on the finished card rather than running out of pictures.
    seq = _sequence([Path("a.png"), Path("b.png")])
    assert [seq(), seq(), seq(), seq()] == [Path("a.png"), Path("b.png"),
                                            Path("b.png"), Path("b.png")]

    # ------------------------------------------------------------------
    # v3 pacing and composition.
    # ------------------------------------------------------------------
    # Unreadable caption chunks merge into their neighbours: an orphan gets
    # folded in, and a beat with room keeps its chunks.
    tight = merge_chunks([["one", "two", "three"], ["go"]], 0.9, 1.0)
    assert len(tight) == 1, f"an orphan flash must merge: {tight}"
    roomy = merge_chunks([["grey", "water", "first"], ["not", "the", "battery"]],
                         3.0, 3.6)
    assert len(roomy) == 2, "readable chunks must be left alone"

    # The hook beat holds ONE shot when any clip can cover it, and never
    # loops a short clip to fake it.
    fake2 = lambda p: {"long.mp4": 9.0, "short.mp4": 1.2}[Path(p).name]  # noqa: E731
    real_lengths = globals()["clip_seconds"]
    globals()["clip_seconds"] = fake2
    try:
        one_shot = _single_shot(3.0, [Path("long.mp4"), Path("short.mp4")],
                                random.Random(0))
        assert len(one_shot) == 1 and one_shot[0][0].name == "long.mp4", one_shot
        assert one_shot[0][1] + one_shot[0][2] <= 9.0, "must stay inside the clip"
    finally:
        globals()["clip_seconds"] = real_lengths

    # THE STYLE SEED. Stable per body (siblings are the same video with a
    # different first sentence, so a sibling graded differently is a confound
    # in the one experiment this bank runs), and actually varied across bodies
    # -- a "seed" that returns one look is a constant with a hash in front.
    a = style_for("battery_full_water_empty__you")
    assert a == style_for("battery_full_water_empty__you"), "style must be stable"
    looks = {tuple(style_for("body_%d" % i).values()) for i in range(60)}
    assert len(looks) > 12, f"the style seed only reaches {len(looks)} looks"
    for key, table in (("grade", STYLE_GRADES), ("rhythm", STYLE_RHYTHM),
                       ("framing", STYLE_FRAMING)):
        assert len({style_for("body_%d" % i)[key] for i in range(60)}) == len(table), (
            f"the {key} knob does not reach all of {list(table)}")
    assert a["grade"] in STYLE_GRADES and a["entry"] < STYLE_ENTRIES
    # ...and it has to actually reach the pixels. A knob nobody wired up is a
    # column in the manifest and nothing else.
    plain = _shot_chain(0, Path("x.mp4"), 2.0, 0.0, random.Random(1))
    pushed = _shot_chain(0, Path("x.mp4"), 2.0, 0.0, random.Random(1),
                         framing=1.4)
    assert ("zoompan" not in plain) or plain != pushed, "framing changes nothing"
    slow = plan_shots(9.0, lambda: Path("a.png"), random.Random(1), rhythm=1.35)
    quick = plan_shots(9.0, lambda: Path("a.png"), random.Random(1), rhythm=0.78)
    assert len(quick) > len(slow), (
        f"rhythm changes nothing: {len(slow)} vs {len(quick)} shots")

    # Footage follows the words: a grey line reaches for the grey screen, a
    # build line for the drag strips, and a line about nothing in particular
    # expresses no preference.
    assert "resource_grey" in screen_hint("The grey tank is what sends you home.")
    assert "tune_drag" in screen_hint("Drag the tank bigger and watch.")
    assert screen_hint("Everyone said so.") == ()

    # Cuts arithmetic: at SHOT_SECONDS and the shared beat pricing, a dense
    # all-footage script stays under 5.5 cuts per 10 s -- the audited bank
    # cut every 1.56 s, which is 6.4.
    beat_lens = [beat_length(w / 3.04, "app") for w in (7, 12, 13, 13)]
    beat_lens += [beat_length(11 / 3.04, "payoff")]
    shots_est = sum(math.ceil(l / SHOT_SECONDS) for l in beat_lens)
    total_est = sum(beat_lens) - BODY_TRANS * (len(beat_lens) - 1) + 4.2
    cuts = 10 * (shots_est + 1) / total_est
    assert cuts <= 5.5, f"{cuts:.1f} cuts/10s over the 5.5 ceiling"

    # The two duration models must not drift: price a probe script from word
    # counts, then measure the real synthesised wavs and run the renderer's
    # own arithmetic.
    #
    # **What the model claims is that it is a conservative UPPER BOUND, and
    # that is what this now checks.** `WORDS_PER_SEC` is deliberately the
    # slowest voice's rate (see `common`), because `render` picks a voice
    # from a seed the gate never sees and a ceiling checked against the
    # average voice is one half the bank walks through. The old version of
    # this probe demanded 8% agreement against `voices()[0]` -- whichever
    # voice happened to sort first -- so it was asserting the exact opposite
    # of the decision the constant encodes, and it passed or failed depending
    # on which voices were installed. Two claims, checked separately:
    #
    #   1. against the SLOWEST voice, the price is right within 8%
    #   2. against the fastest installed voice, the price is never SHORT
    #      (a video priced at 21s that renders at 16s is under MIN_SECONDS
    #      and nothing would have caught it) and never more than 35% long
    #
    # Claim 2's ceiling is loose on purpose and it is owed a recalibration:
    # af_heart measures 4.08 words/sec here against the 3.69 in `common`'s
    # table, so the whole table wants re-measuring against the installed
    # model. That is a real number to go and get, not a threshold to nudge.
    if voices():
        import scripts as scripts_mod
        probe = [
            {"text": "I drove home on day three with the battery still full.",
             "visual": "broll", "role": "hook"},
            {"text": "It wasn't the power that beat me, it was the water.",
             "visual": "app", "role": "line"},
            {"text": "So I built Vantera to keep that sum for me.",
             "visual": "app", "role": "line", "payoff_shot": True},
        ]
        priced = scripts_mod.seconds({"beats": probe})
        work = CONTENT / "work"
        work.mkdir(parents=True, exist_ok=True)

        def measure(voice: str) -> float:
            # Measured the way the renderer now builds: one take over the
            # whole probe script, beats sliced from it by their planned
            # spans. Pricing against any other assembly would drift by
            # construction.
            take = work / f"probe_take_{voice}.wav"
            cta_wav = work / "probe_cta.wav"
            try:
                _total, spans = synth_take(
                    [b.get("spoken") or b["text"] for b in probe], voice, take)
                total = sum(beat_length(t1 - t0, beat_kind(b))
                            for b, (t0, t1) in zip(probe, spans))
                total -= BODY_TRANS * (len(probe) - 1)
                total += synth(cta_spoken(cta_config()), voice,
                               cta_wav) + BEAT_PAD
                return total
            finally:
                take.unlink(missing_ok=True)
                cta_wav.unlink(missing_ok=True)

        installed = voices()
        slowest = SLOWEST_VOICE if SLOWEST_VOICE in installed else installed[0]
        rendered = measure(slowest)
        drift = abs(priced - rendered) / rendered
        assert drift < 0.08, (
            f"duration models drifted {drift:.0%} on {slowest}, the voice "
            f"WORDS_PER_SEC is calibrated to: priced {priced:.1f}s, rendered "
            f"{rendered:.1f}s"
        )
        fastest = max((v for v in installed if v != slowest), default=slowest)
        quick = measure(fastest)
        over = (priced - quick) / quick
        assert -0.08 <= over <= 0.35, (
            f"the price is not a bound: {priced:.1f}s priced against "
            f"{quick:.1f}s rendered on {fastest} ({over:+.0%}). Under, and a "
            f"short video walks through MIN_SECONDS; far over, and the voice "
            f"table in `common` needs re-measuring."
        )
        print(f"  duration model: priced {priced:.1f}s, {slowest} "
              f"{rendered:.1f}s ({drift:.1%}), {fastest} {quick:.1f}s "
              f"({over:+.0%})")

        # ONE TAKE. The take's spans must tile it exactly, in order, and a
        # slice cut from it must come out the length the plan promised --
        # that length is what every beat's segment, caption window and
        # karaoke clock is built on.
        take_wav = work / "probe_take.wav"
        try:
            texts = [b["text"] for b in probe]
            total, spans = synth_take(texts, slowest, take_wav)
            assert abs(duration(take_wav) - total) < 0.05
            assert spans[0][0] == 0.0, spans[0]
            assert abs(spans[-1][1] - total) < 0.01, spans[-1]
            assert all(a < b for a, b in spans), spans
            assert all(spans[k][1] <= spans[k + 1][0] + 1e-6
                       for k in range(len(spans) - 1)), "spans overlap"
            part = work / "probe_slice.wav"
            try:
                take_slice(take_wav, *spans[1], part)
                want = spans[1][1] - spans[1][0]
                assert abs(duration(part) - want) < 0.05, (
                    f"slice came out {duration(part):.2f}s, plan said {want:.2f}s"
                )
            finally:
                part.unlink(missing_ok=True)
        finally:
            take_wav.unlink(missing_ok=True)
        print("  one take: spans tile the wav, slices land on their plan")
    else:
        print("  NOTE: no Kokoro model - priced-vs-rendered probe skipped")
    print("render demo ok")


if __name__ == "__main__":
    demo()
    main()
