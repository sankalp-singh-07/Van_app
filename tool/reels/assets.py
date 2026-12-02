"""One-time harvest of everything the renderer needs but cannot compute.

Two jobs, both idempotent and both cached to disk, because the whole point is
that `render.py` never touches the network. Rate-limited APIs and unlimited
output are incompatible; the way to have both is to pay the API once.

* **Voices** — the Kokoro-82M ONNX model. Local, free, no key, no quota, so
  the voice bank is the part of the pipeline that genuinely scales to thousands
  — and near-human where Piper was recognisably synthetic in a second.
* **B-roll** — CC0 clips from Pexels and Pixabay, normalised on arrival to
  exactly the format the renderer wants (1080x1920, 30 fps, silent). Doing that
  once per clip instead of once per video is the difference between a foundry
  and a space heater.

Every downloaded clip is recorded in `content/broll/manifest.json` with its
source, author and page URL. Both libraries allow commercial use without
attribution, but "we did not have to credit anyone" is a claim you want records
for rather than a memory of.

Run:  python tool/reels/assets.py            # voices + b-roll + music
      python tool/reels/assets.py --voices   # just the voices
      python tool/reels/assets.py --music    # just the beds
"""

from __future__ import annotations

import argparse
import json
import shutil
import urllib.parse
import urllib.request
from pathlib import Path

from common import (BROLL, FPS, H, KOKORO_MODEL, KOKORO_VOICES,
                    KOKORO_VOICES_BIN, MUSIC, VOICES, W, duration, env, run)

# The Kokoro model files. One model serves every voice; the voices themselves
# are embeddings inside the .bin, named in `common.KOKORO_VOICES`.
KOKORO_URLS = {
    KOKORO_MODEL: ("https://github.com/thewh1teagle/kokoro-onnx/releases/"
                   "download/model-files-v1.0/kokoro-v1.0.onnx"),
    KOKORO_VOICES_BIN: ("https://github.com/thewh1teagle/kokoro-onnx/releases/"
                        "download/model-files-v1.0/voices-v1.0.bin"),
}

# What the filler footage has to depict. Kept concrete: "van life" returns
# lifestyle influencers, "camper van interior morning" returns the inside of a
# van in the morning, and only one of those cuts against a dashboard.
#
# The last five exist because `render.BROLL_CLASSES` had nothing to match a
# line about power, gas or the grey tank against, so every such beat fell
# through to the whole pool -- a sentence about a gas bottle playing over a
# mountain road. The brief is that b-roll matches the noun being spoken, and
# a class can only match footage somebody fetched.
QUERIES = [
    "camper van interior", "van life morning", "campervan road trip",
    "off grid camping", "mountain road driving", "van door open nature",
    "camping water jerry can", "solar panel roof", "sunrise mountains camping",
    "remote road no signal", "winter van camping", "cooking inside van",
    "parked van sunset", "washing dishes camping", "forest track driving",
    "sink drain water", "gas bottle camping", "camping stove flame",
    "battery power meter", "campervan heater cold",
]

# Long enough that a shot can start anywhere inside it and still not run off
# the end. Four seconds was too short once the renderer started cutting every
# 2.6 s: every shot had to start within the first 1.4 s of its clip, so a
# 150-clip library kept showing the same 150 opening seconds. Eight doubles
# the reachable footage for about the same bytes per usable second.
CLIP_SECONDS = 8.0

# Where in the source clip to start. Stock footage almost always opens on a
# fade-in or a static establishing hold -- the least interesting seconds in
# the file, and exactly what taking the first four seconds was collecting.
CLIP_SKIP = 0.25

# --------------------------------------------------------------------------
# Music
# --------------------------------------------------------------------------
#
# Openverse, because it needs no key. Both b-roll APIs here want one, and a
# music library that only works once somebody has signed up for a third
# account is a music library that stays empty -- the first bank shipped with no
# bed at all, which is the clearest tell of an unedited upload: a narrated
# video that falls to absolute silence between every line.
#
# CC0 only. Openverse indexes several licences and most of the good ones
# require attribution, which is a promise a bank of a thousand posts cannot
# keep by hand. `content/music/manifest.json` records provenance anyway.
#
# Short-form energy, not ambient drone. The first query list was scored for a
# documentary; a bed under a 12-second reel has to move or the video reads as
# unedited the moment the voice pauses.
MUSIC_QUERIES = [
    "upbeat percussion loop", "driving rhythm instrumental", "lofi beat",
    "energetic electronic loop", "upbeat acoustic instrumental",
    "minimal ambient loop",
]

# Long enough to sit under a whole video without looping. Beds are trimmed to
# this and the renderer seeks into them per segment.
BED_SECONDS = 60.0


# --------------------------------------------------------------------------
# Voices
# --------------------------------------------------------------------------

def fetch_voices(force: bool = False) -> list[str]:
    """Downloads the Kokoro model + voice pack. Idempotent; ~340 MB once."""
    VOICES.mkdir(parents=True, exist_ok=True)
    for path, url in KOKORO_URLS.items():
        if path.exists() and not force:
            continue
        print(f"  {path.name} ...", flush=True)
        tmp = path.with_suffix(path.suffix + ".part")
        try:
            _download(url, tmp)
            tmp.replace(path)
        except Exception as exc:
            tmp.unlink(missing_ok=True)
            print(f"  FAILED {path.name}: {exc}")
    return KOKORO_VOICES if KOKORO_MODEL.exists() and KOKORO_VOICES_BIN.exists() else []


# --------------------------------------------------------------------------
# B-roll
# --------------------------------------------------------------------------

# Both services 403 urllib's default User-Agent -- the Pexels API outright, and
# Pixabay's CDN on the file download. Nothing about the keys is wrong; the
# request just has to look like it came from something other than a script.
UA = "Mozilla/5.0 (Windows NT 10.0; Win64; x64) VanteraFoundry/1.0"


def _get(url: str, headers: dict | None = None) -> dict:
    req = urllib.request.Request(url, headers={"User-Agent": UA, **(headers or {})})
    with urllib.request.urlopen(req, timeout=45) as r:
        return json.loads(r.read().decode("utf-8"))


def _download(url: str, dst: Path) -> None:
    """Streams a file to disk. Not `urlretrieve` -- it cannot send headers."""
    req = urllib.request.Request(url, headers={"User-Agent": UA})
    with urllib.request.urlopen(req, timeout=120) as r, dst.open("wb") as f:
        shutil.copyfileobj(r, f)


def _pexels(query: str, key: str, per_page: int) -> list[dict]:
    """Portrait clips from Pexels. Returns normalised candidate records."""
    url = (
        "https://api.pexels.com/videos/search?"
        + urllib.parse.urlencode(
            {"query": query, "per_page": per_page, "orientation": "portrait", "size": "medium"}
        )
    )
    out = []
    for v in _get(url, {"Authorization": key}).get("videos", []):
        # Smallest file that still covers 1080 wide. Downloading 4K to crop it
        # to a phone screen is bandwidth spent on pixels we throw away.
        files = sorted(
            (f for f in v.get("video_files", []) if (f.get("width") or 0) >= 1000),
            key=lambda f: f.get("width", 0),
        )
        if not files:
            continue
        out.append({
            "id": f"pexels_{v['id']}",
            "url": files[0]["link"],
            "page": v.get("url", ""),
            "author": (v.get("user") or {}).get("name", ""),
            "source": "pexels",
            "license": "Pexels License (free commercial use, no attribution required)",
            "query": query,
        })
    return out


def _pixabay(query: str, key: str, per_page: int) -> list[dict]:
    url = "https://pixabay.com/api/videos/?" + urllib.parse.urlencode(
        {"key": key, "q": query, "per_page": max(3, per_page), "safesearch": "true"}
    )
    out = []
    for v in _get(url).get("hits", []):
        streams = v.get("videos", {})
        pick = streams.get("medium") or streams.get("large") or streams.get("small")
        if not pick or not pick.get("url"):
            continue
        out.append({
            "id": f"pixabay_{v['id']}",
            "url": pick["url"],
            "page": v.get("pageURL", ""),
            "author": v.get("user", ""),
            "source": "pixabay",
            "license": "Pixabay Content License (free commercial use, no attribution required)",
            "query": query,
        })
    return out


def _normalise(src: Path, dst: Path) -> None:
    """Crop-to-fill 1080x1920 at 30 fps, silent, [CLIP_SECONDS] from inside it.

    Crop rather than pad: letterboxed filler behind a full-bleed headline looks
    like a mistake, and these clips are backdrops that never need to show their
    whole frame. `increase` scales the short edge to cover, then the centre
    crop takes the phone-shaped middle out of it.

    Seeking a quarter of the way in rather than starting at zero, because the
    opening seconds of a stock clip are its worst: a fade up, or the shot held
    still before whatever was being filmed actually happens.
    """
    total = 0.0
    try:
        total = duration(src)
    except Exception:
        pass
    start = min(total * CLIP_SKIP, max(0.0, total - CLIP_SECONDS)) if total else 0.0
    run(
        "ffmpeg", "-y", "-loglevel", "error",
        "-ss", round(start, 2), "-t", CLIP_SECONDS, "-i", src,
        "-an", "-r", FPS,
        "-vf", f"scale={W}:{H}:force_original_aspect_ratio=increase,crop={W}:{H},setsar=1",
        "-c:v", "libx264", "-preset", "veryfast", "-crf", "24", "-pix_fmt", "yuv420p",
        dst,
    )


def _openverse(query: str, per_page: int) -> list[dict]:
    """CC0 audio from Openverse. No key, which is the whole reason it is here."""
    url = "https://api.openverse.org/v1/audio/?" + urllib.parse.urlencode(
        {"q": query, "license": "cc0", "page_size": per_page}
    )
    out = []
    for a in _get(url).get("results", []):
        link = a.get("url")
        if not link:
            continue
        out.append({
            "id": f"ov_{a['id'][:12]}",
            "url": link,
            "page": a.get("foreign_landing_url", ""),
            "author": a.get("creator", ""),
            "source": a.get("source", "openverse"),
            "license": "CC0 1.0 (public domain dedication)",
            "title": a.get("title", ""),
            "query": query,
        })
    return out


def fetch_music(per_query: int = 4) -> dict:
    """Downloads and trims a handful of CC0 beds. Idempotent, like the b-roll."""
    MUSIC.mkdir(parents=True, exist_ok=True)
    manifest_path = MUSIC / "manifest.json"
    manifest = json.loads(manifest_path.read_text(encoding="utf-8")) if manifest_path.exists() else {}

    tmp = MUSIC / "_tmp"
    tmp.mkdir(exist_ok=True)
    added = 0
    try:
        for query in MUSIC_QUERIES:
            try:
                candidates = _openverse(query, per_query)
            except Exception as exc:
                print(f"  openverse '{query}' failed: {exc}")
                continue
            for cand in candidates:
                if cand["id"] in manifest:
                    continue
                final = MUSIC / f"{cand['id']}.m4a"
                raw = tmp / f"{cand['id']}.src"
                try:
                    _download(cand["url"], raw)
                    # Mono is enough for a bed sitting 22 dB under a voice, and
                    # it halves the bytes. Faded at both ends so a video that
                    # starts or ends mid-phrase does not click.
                    run("ffmpeg", "-y", "-loglevel", "error",
                        "-t", BED_SECONDS, "-i", raw, "-vn", "-ac", "1", "-ar", "48000",
                        "-af", f"afade=t=in:d=1.5,afade=t=out:st={BED_SECONDS - 2}:d=2",
                        "-c:a", "aac", "-b:a", "96k", final)
                except Exception as exc:
                    print(f"  SKIP {cand['id']}: {str(exc).splitlines()[0][:80]}")
                    final.unlink(missing_ok=True)
                    continue
                finally:
                    raw.unlink(missing_ok=True)
                manifest[cand["id"]] = {k: v for k, v in cand.items() if k != "url"}
                added += 1
            print(f"  {query}: {len(manifest)} cached", flush=True)
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
        manifest_path.write_text(json.dumps(manifest, indent=2), encoding="utf-8")

    print(f"  +{added} new beds")
    return manifest


def register_music(src: Path, source: str, license_: str, bpm: int = 0) -> None:
    """Hand-curated bed: trim/normalise it in and write its licence record.

    Openverse's CC0 pool is thin on genuinely good beds, so the escape hatch
    is: drop a file you have the rights to next to this script and register
    it. The manifest entry is what `render.music_beds` trusts; a file without
    one never reaches a post.
    """
    MUSIC.mkdir(parents=True, exist_ok=True)
    manifest_path = MUSIC / "manifest.json"
    manifest = json.loads(manifest_path.read_text(encoding="utf-8")) if manifest_path.exists() else {}
    bed_id = f"man_{src.stem[:24]}"
    final = MUSIC / f"{bed_id}.m4a"
    run("ffmpeg", "-y", "-loglevel", "error",
        "-t", BED_SECONDS, "-i", src, "-vn", "-ac", "1", "-ar", "48000",
        "-af", f"afade=t=in:d=1.5,afade=t=out:st={BED_SECONDS - 2}:d=2",
        "-c:a", "aac", "-b:a", "96k", final)
    entry = {"source": source, "license": license_, "title": src.stem}
    if bpm:
        entry["bpm"] = bpm
    manifest[bed_id] = entry
    manifest_path.write_text(json.dumps(manifest, indent=2), encoding="utf-8")
    print(f"  registered {final.name}")


def fetch_broll(per_query: int = 6) -> dict:
    BROLL.mkdir(parents=True, exist_ok=True)
    manifest_path = BROLL / "manifest.json"
    manifest = json.loads(manifest_path.read_text(encoding="utf-8")) if manifest_path.exists() else {}

    pexels_key, pixabay_key = env("PEXELS_API_KEY"), env("PIXABAY_API_KEY")
    if not pexels_key and not pixabay_key:
        print("  no API keys in tool/reels/.env - skipping b-roll")
        return manifest

    tmp = BROLL / "_tmp"
    tmp.mkdir(exist_ok=True)
    added = 0
    try:
        for query in QUERIES:
            candidates = []
            for name, fn, key in (
                ("pexels", _pexels, pexels_key),
                ("pixabay", _pixabay, pixabay_key),
            ):
                if not key:
                    continue
                try:
                    candidates += fn(query, key, per_query)
                except Exception as exc:
                    print(f"  {name} '{query}' failed: {exc}")

            for cand in candidates:
                if cand["id"] in manifest:
                    continue
                final = BROLL / f"{cand['id']}.mp4"
                raw = tmp / f"{cand['id']}.src"
                try:
                    _download(cand["url"], raw)
                    _normalise(raw, final)
                except Exception as exc:
                    print(f"  SKIP {cand['id']}: {exc}")
                    final.unlink(missing_ok=True)
                    continue
                finally:
                    raw.unlink(missing_ok=True)

                manifest[cand["id"]] = {k: v for k, v in cand.items() if k != "url"}
                added += 1
            print(f"  {query}: {len(manifest)} cached", flush=True)
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
        manifest_path.write_text(json.dumps(manifest, indent=2), encoding="utf-8")

    print(f"  +{added} new clips")
    return manifest


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--voices", action="store_true", help="voices only")
    ap.add_argument("--broll", action="store_true", help="b-roll only")
    ap.add_argument("--music", action="store_true", help="music beds only")
    ap.add_argument("--per-query", type=int, default=6)
    ap.add_argument("--music-register", type=Path, metavar="FILE",
                    help="register a hand-curated bed instead of fetching")
    ap.add_argument("--source", default="", help="with --music-register: page URL")
    ap.add_argument("--license", default="CC0", help="with --music-register")
    ap.add_argument("--bpm", type=int, default=0, help="with --music-register")
    args = ap.parse_args()

    if args.music_register:
        register_music(args.music_register, args.source, args.license, args.bpm)
        return
    both = not (args.voices or args.broll or args.music)

    if args.voices or both:
        print("voices:")
        got = fetch_voices()
        print(f"  {len(got)}/{len(KOKORO_VOICES)} voices ready in content/voices/")
    if args.broll or both:
        print("b-roll:")
        m = fetch_broll(args.per_query)
        print(f"  {len(m)} clips in content/broll/")
    if args.music or both:
        print("music:")
        m = fetch_music()
        print(f"  {len(m)} beds in content/music/")


def demo() -> None:
    """Self-check for the parsing that would otherwise fail mid-harvest."""
    # Pexels: must take the smallest file that still covers 1080, and must skip
    # entries whose renditions are all too small to fill the frame.
    import unittest.mock as mock

    payload = {"videos": [
        {"id": 7, "url": "https://p/7", "user": {"name": "A"}, "video_files": [
            {"link": "small", "width": 640},
            {"link": "just_right", "width": 1080},
            {"link": "huge", "width": 3840},
        ]},
        {"id": 8, "url": "https://p/8", "user": {"name": "B"}, "video_files": [
            {"link": "tiny", "width": 480},
        ]},
    ]}
    with mock.patch(f"{__name__}._get", return_value=payload):
        got = _pexels("van", "k", 5)
    assert [g["id"] for g in got] == ["pexels_7"], "too-small clip must be dropped"
    assert got[0]["url"] == "just_right", "must pick smallest file covering 1080"
    assert got[0]["license"].startswith("Pexels"), "licence must be recorded"

    # Pixabay: prefers medium, tolerates a missing size, drops empty hits.
    payload = {"hits": [
        {"id": 1, "pageURL": "https://x/1", "user": "C", "videos": {"large": {"url": "L"}}},
        {"id": 2, "pageURL": "https://x/2", "user": "D", "videos": {}},
    ]}
    with mock.patch(f"{__name__}._get", return_value=payload):
        got = _pixabay("van", "k", 5)
    assert [g["id"] for g in got] == ["pixabay_1"], "hit with no stream must be dropped"
    assert got[0]["url"] == "L", "must fall back to large when medium is absent"
    print("assets demo ok")


if __name__ == "__main__":
    demo()
    main()
