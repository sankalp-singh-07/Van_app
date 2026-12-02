"""Shared ground for the content foundry: paths, brand, fonts, subprocess.

Everything here is derived from the app rather than restated next to it. The
palette is parsed out of `tokens.dart` and the fonts are the ones the app
actually bundles, so a reel cannot be off-brand without the app being off-brand
first — the same argument `corpus.py` makes for the copy.
"""

from __future__ import annotations

import re
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
HERE = Path(__file__).resolve().parent

CONTENT = ROOT / "content"
CORPUS = CONTENT / "corpus"
FRAMES = CONTENT / "frames"
CLIPS = CONTENT / "clips"
BROLL = CONTENT / "broll"
VOICES = CONTENT / "voices"
MUSIC = CONTENT / "music"
CARDS = CONTENT / "cards"
SCRIPTS = CONTENT / "scripts"
BANK = CONTENT / "bank"
WORK = CONTENT / "work"

_TOKENS = ROOT / "packages" / "vantera_ui" / "lib" / "src" / "tokens.dart"
_FONT_DIR = ROOT / "packages" / "vantera_ui" / "assets" / "fonts"

# Inter tops out at SemiBold in this repo — there is no Black weight to load,
# so headline weight comes from size and a stroke rather than from the file.
# JetBrains Mono is what the app sets numbers in (`monoTabular`), so numeric
# hooks use it to match the footage they sit next to.
FONT_SANS = _FONT_DIR / "Inter-SemiBold.ttf"
FONT_SANS_REG = _FONT_DIR / "Inter-Regular.ttf"
FONT_MONO = _FONT_DIR / "JetBrainsMono-SemiBold.ttf"

# The autonomy-gauge mark, taken from the Android splash drawable rather than
# rasterised afresh from `design/logo/*.svg` -- this repo has no SVG renderer
# on any code path and the splash asset is the same artwork at a size cards
# never exceed. It is a single flat lime shape, so `cards` tints it through
# its own alpha to sit on either ground.
MARK = ROOT / "android" / "app" / "src" / "main" / "res" / "drawable-xxxhdpi" / "splash_mark.png"

# The real store icon, for the mid-video brand card. The icon is the
# recognition object -- it is what the viewer has to match in the App Store
# search results -- so the card shows the store's own raster, not the mark.
ICON = (ROOT / "ios" / "Runner" / "Assets.xcassets" / "AppIcon.appiconset"
        / "Icon-App-1024x1024@1x.png")

# Vertical video. Every stage in the foundry works at this size.
W, H = 1080, 1920
FPS = 30

# THE canonical wordmark. One casing everywhere -- spoken, on the brand card,
# on the CTA chip, in the caption, in the pinned comment. A brand that cannot
# spell itself one way reads as two brands. Lives here rather than in
# `scripts` because the stories, the gates and the renderer all need it and
# none of them should import each other for a string.
WORDMARK = "Vantera"

# --------------------------------------------------------------------------
# The shared duration model
# --------------------------------------------------------------------------
#
# One arithmetic, two consumers. The gate in `scripts.py` prices a video from
# word counts before a voice exists; `render.py` measures the real wavs and
# cuts to them. When the two drifted (the gate priced words/3.2 + pads, the
# renderer subtracted crossfades the gate never heard of), the gate was
# pricing a different video from the one being cut. Everything below is used
# by BOTH, and `render.demo` asserts the two models agree within 8% on a real
# synthesised probe -- so changing a pad in one place fires a test.

# How fast the voice talks, as a multiplier on Kokoro's own rate.
#
# This was 0.90 and the pendulum had swung too far. 0.90 is audibly
# deliberate -- it is the setting that makes a synthetic voice sound most
# synthetic, because a slowed voice stretches phonemes without adding the
# breaths and micro-pauses a slow human speaker actually uses. Slow also
# reads as low energy, and low energy is a scroll-away.
#
# Comprehension comes from the pauses BETWEEN sentences (see BEAT_PAD), not
# from dragging the words inside them. So: 1.0, the rate the voice was
# trained to speak at.
KOKORO_SPEED = 1.0

# The marginal rate: what each ADDITIONAL word costs, once a sentence is
# already being spoken. Least-squares fit over 14 real sentences from two
# tellings, synthesised one at a time at speed 1.0 (max residual 0.88s).
#
# **This is the slowest voice's rate, deliberately.** The six voices in
# KOKORO_VOICES are not interchangeable timings -- measured on the same ten
# word calibration line they span 2.89 to 3.78 words a second, a 31%
# spread, and `render` picks one per video from a seed the gate never sees:
#
#   bm_george 2.89   am_michael 3.28   af_bella 3.55
#   bf_emma   3.58   af_heart   3.69   af_sarah 3.78
#
# The same telling is 26.9s in af_heart and 30.7s in bm_george. No single
# number can price that, so the gate prices the WORST CASE: MIN/MAX_SECONDS
# is a band a video must not leave, and a ceiling checked against the
# average voice is a ceiling that half the bank walks through. Faster voices
# simply come in up to ~4s under, which is inside the band and harmless.
#
# This is also why the drift went unnoticed for so long: `render.demo`
# probes one voice, and whether its check passed depended on which one.
WORDS_PER_SEC = 3.54 * KOKORO_SPEED

# ...and the part a per-word rate cannot express. A beat is one utterance,
# and an utterance costs a constant on top of its words: Kokoro opens and
# closes a sentence more slowly than it runs through the middle of one. So
# the cost of a beat is A RATE TIMES ITS WORDS PLUS A CONSTANT, and it was
# being priced as a rate alone.
#
# That error hides in an average, which is why it survived a rewrite that
# was explicitly about measuring this. The old 3.81 was taken over a whole
# corpus at once, so every sentence's overhead was spread across every word
# in it -- correct for the average sentence length in the sample, and
# increasingly wrong the shorter the sentences get. Short beats are exactly
# what the loosened register produces: a telling of six-to-nine-word
# sentences priced 23.9s and rendered 30.7s. 28% over, and both gates that
# read the number were reading it wrong -- MAX_SECONDS policing a runtime
# six seconds short of the real one, and the effective-words/sec ceiling
# reporting 3.2 for a video that actually speaks at 2.5.
#
# The wavs are 96% voiced (0.04s of lead silence, 0.10 of tail), so this is
# speech and not padding that could be trimmed away instead.
UTTERANCE_SECONDS = 0.55


def speech_seconds(words: int) -> float:
    """What the voice will really take to say [words] as one sentence."""
    return words / WORDS_PER_SEC + UTTERANCE_SECONDS

# Breathing room after each line. 0.35 left ~0.07s of real silence once the
# 0.28s body crossfade had eaten it, which is why the first bank read as
# breathless.
#
# Then it went to 1.15, and that overshot in the other direction: a pad is
# paid once per beat, so 1.15 on a seven-sentence script is eight seconds of
# air inside a thirty-second video. A third of the runtime was silence, and
# silence reads as low energy at exactly the moment the viewer is deciding
# whether to keep watching.
#
# 0.6 leaves ~0.32s of real silence after the 0.28s crossfade -- still a
# gap, still enough for the next sentence to land as a consequence rather
# than as the next item in a list, and roughly what a person talking at
# normal pace leaves between sentences. The one beat that still gets a real
# hold is the payoff (PAYOFF_PAD), which is the only one that has to be
# remembered rather than followed.
BEAT_PAD = 0.6

# Extra hold on the payoff beat -- the sentence right after the turn, where
# the answer arrives on the app's own screen. It gets a moment to sit rather
# than being cut away from mid-breath.
#
# This hold used to belong to the brand card, and the card is gone: the
# wordmark alone on a coloured field was the one frame in a short video where
# nothing was happening, and it sat exactly where the story turns. The name is
# spoken over the app being held now (`cutter.visual_of`, and `spec.BEAT_VISUALS`
# is what makes the card unreachable rather than merely unfashionable). The
# HOLD is what was worth keeping, so it moved to the beat that actually has to
# be remembered: the number on screen.
PAYOFF_PAD = 0.5
PAYOFF_KINDS = ("payoff",)

# The body crossfade. Each beat boundary eats this much of the two beats it
# joins, so every floor below is quoted NET of transitions and the applied
# floor is `floor + 2 * BODY_TRANS`.
BODY_TRANS = 0.28

# Minimum CLEAN seconds the payoff beat holds, after transitions have eaten
# both ends. The audited number card was 0.42s clean, which is a subliminal
# rather than a payoff. The Tier 2 contract asks for the same two seconds in
# so many words -- "the number/page shown *changing*, >=2s legible" -- so this
# floor is now the arithmetic behind that sentence rather than a leftover of
# the card it used to hold up.
MIN_BEAT_BY_KIND = {"payoff": 2.0}


def beat_kind(beat: dict) -> str:
    """What a beat is FOR, for the duration model. The one place it is decided.

    `visual` says which pool the pictures come from; this says whether the beat
    is the one the whole script exists to reach. Both the gate (`scripts`) and
    the renderer read it, and they have to read the same answer or the gate is
    pricing a different video from the one being cut.
    """
    return "payoff" if beat.get("payoff_shot") else beat.get("visual", "app")


def beat_length(spoken_seconds: float, kind: str) -> float:
    """One beat's segment length from its measured (or priced) speech."""
    length = spoken_seconds + BEAT_PAD
    floor = MIN_BEAT_BY_KIND.get(kind)
    if floor is not None:
        length = max(length, floor + 2 * BODY_TRANS)
    if kind in PAYOFF_KINDS:
        length += PAYOFF_PAD
    return length


# The band the format lives in. Shared, because both the gate and the
# renderer have to agree on it: the gate prices every script as if it were
# narrated, but one video in three is captions-only and captions take longer
# to READ than speech takes to say. Unshared, that gap shipped a 35.6s video
# through a gate that had priced it at 25.8s.
#
# The ceiling went 34 -> 35 when the turn became its own sentence. "So I
# built Vantera to keep that sum for me" was one beat; "So I built Vantera."
# plus the outcome said with its nouns is two, and a beat costs BEAT_PAD
# whatever its length -- so the shape the anti-abstraction law requires is
# structurally ~1.2s longer than the shape it replaced. The band is the one
# the format brief states, 20-35s, rather than one tuned to the old copy.
MIN_SECONDS, MAX_SECONDS = 20.0, 35.0


def body_length(beat_lengths: list[float]) -> float:
    """Body runtime after `join_body` overlaps each boundary by BODY_TRANS."""
    if not beat_lengths:
        return 0.0
    return sum(beat_lengths) - BODY_TRANS * (len(beat_lengths) - 1)

# Kokoro TTS: one model file, one voice-embedding pack, and the voices the
# bank narrates in. Deliberately mixed across accent and gender for the same
# reason the Piper bank was -- one voice over a thousand uploads reads as a
# farm. Kokoro replaced Piper because Piper's flat prosody is recognisably
# synthetic within a second, which is the single loudest "made by a machine"
# signal a video can carry.
KOKORO_MODEL = VOICES / "kokoro-v1.0.onnx"
KOKORO_VOICES_BIN = VOICES / "voices-v1.0.bin"
# The voice WORDS_PER_SEC is calibrated against. Named rather than assumed:
# `render.demo` has to probe THIS one to check the price, and the version that
# probed `voices()[0]` was checking a different claim depending on which
# voices happened to be installed.
SLOWEST_VOICE = "bm_george"

KOKORO_VOICES = ["af_heart", "af_bella", "af_sarah", "am_michael",
                 "bf_emma", "bm_george"]


def _colors() -> dict[str, tuple[int, int, int]]:
    """The palette, read out of `tokens.dart` rather than copied from it.

    `static const accent = Color(0xFFE4FF54);` -> `{"accent": (228, 255, 84)}`.
    Aliases like `power = accent` are resolved in a second pass.
    """
    src = _TOKENS.read_text(encoding="utf-8")
    out: dict[str, tuple[int, int, int]] = {}
    for name, hexval in re.findall(
        r"static const (\w+)\s*=\s*Color\(0x([0-9A-Fa-f]{8})\)", src
    ):
        v = int(hexval, 16)
        out[name] = ((v >> 16) & 0xFF, (v >> 8) & 0xFF, v & 0xFF)
    for name, target in re.findall(r"static const (\w+)\s*=\s*(\w+);", src):
        if target in out and name not in out:
            out[name] = out[target]
    if "accent" not in out or "bg" not in out:
        raise SystemExit(f"palette not found in {_TOKENS} — did the tokens move?")
    return out


C = _colors()

# The two that carry every frame. BRIEF.md's reasoning holds for video too:
# the app UI is near-black, so lime behind it is the highest-contrast pairing
# available and the only one that survives a thumbnail.
ACCENT = C["accent"]
BG = C["bg"]
TEXT = C["text"]
MUTED = C["muted"]
RESOURCE_HUES = {
    "fresh": C["water"],
    "grey": C["grey"],
    "power": C["power"],
    "propane": C["lpg"],
}


def env(name: str, default: str = "") -> str:
    """Reads `tool/reels/.env`. Gitignored — it holds the Pexels/Pixabay keys."""
    path = HERE / ".env"
    if path.exists():
        for line in path.read_text(encoding="utf-8").splitlines():
            line = line.strip()
            if line and not line.startswith("#") and "=" in line:
                k, _, v = line.partition("=")
                if k.strip() == name:
                    return v.strip()
    return default


def run(*args: object, quiet: bool = True) -> None:
    """Runs a command, raising with its stderr attached when it fails.

    ffmpeg reports what is wrong on stderr and then exits 1, so a bare
    CalledProcessError is the one piece of information that is never useful.
    """
    cmd = [str(a) for a in args]
    proc = subprocess.run(cmd, capture_output=True, text=True, encoding="utf-8", errors="replace")
    if proc.returncode != 0:
        tail = "\n".join((proc.stderr or "").strip().splitlines()[-15:])
        raise RuntimeError(f"{cmd[0]} failed ({proc.returncode}):\n{tail}")
    if not quiet and proc.stdout:
        print(proc.stdout.strip())


def duration(path: Path) -> float:
    """Length of a media file in seconds, via ffprobe."""
    out = subprocess.run(
        [
            "ffprobe", "-v", "error",
            "-show_entries", "format=duration",
            "-of", "default=nw=1:nk=1",
            str(path),
        ],
        capture_output=True, text=True,
    )
    if out.returncode != 0 or not out.stdout.strip():
        raise RuntimeError(f"ffprobe could not read {path}")
    return float(out.stdout.strip())


def demo() -> None:
    assert ACCENT == (228, 255, 84), f"accent drifted from tokens.dart: {ACCENT}"
    assert BG == (11, 13, 14), f"bg drifted: {BG}"
    # `power` is declared as an alias of `accent`; the second pass must resolve it.
    assert RESOURCE_HUES["power"] == ACCENT, "alias pass failed"
    assert RESOURCE_HUES["grey"] == (138, 127, 168), "grey hue drifted"
    assert FONT_SANS.exists(), f"missing font {FONT_SANS}"
    assert FONT_MONO.exists(), f"missing font {FONT_MONO}"
    print("common ok —", len(C), "tokens parsed")


if __name__ == "__main__":
    demo()
