"""Filmable app states, as a product of axes rather than a list of files.

`content/frames/` used to hold thirteen directories, one per screen, filmed
once from one hardcoded seed: a duo, a 100 L tank, 400 W of solar, and a
summer week of sun. Every video in the bank therefore cut to the *same* van's
dashboard. That is fine for a story about somebody's van and fatal for the
format that has to carry volume — a scenario demo says "two people, one week,
February, watch the water number" and is only honest if the number on screen
is *that* configuration's number. Thirteen screens cannot answer a hundred
questions.

So the filmable state is parameterised. A scenario is a point in the axis
product below; `content/scenarios.json` is the list the Flutter side films and
the script side writes against; and the directory a scenario's footage lands
in carries the **hash of the configuration that produced it**:

    content/frames/home@duo-winter-mid-stock-propane-4f2a91c8/

The hash is the whole point of the naming. An id alone would let somebody edit
the winter sun profile and keep serving footage shot under the old one — the
script would say one number and the screen would show another, which is the
exact failure this pipeline exists to make impossible. Change any knob and the
directory name changes, the footage is *missing* rather than *stale*, and
`render.scenario_clips` raises instead of quietly reaching for whatever else
is in the pool.

    python tool/reels/scenarios.py                       # what would be filmed
    python tool/reels/scenarios.py --write               # all 162
    python tool/reels/scenarios.py --write --only crew=solo,duo --only sun=winter

`--only` exists because filming is the expensive half. One scenario at 120
frames is ~22 MB of PNGs and several minutes through the golden harness; the
full product is a weekend. Slice it to what the next batch actually needs —
the Flutter side skips any directory already filmed, so slices accumulate.
"""

from __future__ import annotations

import argparse
import hashlib
import itertools
import json
from pathlib import Path

from common import CONTENT, FRAMES

#: Where the Flutter side reads its work from. Generated, not hand-edited.
FILE = CONTENT / "scenarios.json"

#: The knobs that change what the app computes, and therefore what a demo can
#: honestly say. Every one of them is a real `VanState` field or a real
#: forecast row — nothing here is a label the app never sees.
#:
#: Deliberately *not* an axis: the date. `seedWeather` writes seven days from
#: today whatever the profile, because a forecast dated three months out reads
#: as stale data on screen. `sun` is therefore a *conditions* axis, not a
#: calendar one, and a script drawing on it may say "one and a half sun hours
#: a day" and may not say "in February" — the screen can back the first claim
#: and cannot back the second.
AXES: dict[str, dict[str, dict]] = {
    # `use` scales the seeded log history. A solo van whose logbook shows a
    # duo's fills is a screen contradicting itself: the gauges would read
    # "measured" off somebody else's measurements.
    "crew": {
        "solo": {"crew": "solo", "use": 0.55},
        "duo": {"crew": "duo", "use": 1.0},
        "family": {"crew": "kids", "use": 1.6},
    },
    # Peak sun hours and ambient, seven days. Winter is where the product is
    # actually interesting — solar buys nothing and the heater eats the gas —
    # and it is the season the old single seed could not show at all.
    "sun": {
        "winter": {
            "sun": [1.1, 0.9, 1.4, 0.7, 1.2, 1.6, 1.0],
            "temp": [4.0, 2.0, 6.0, 1.0, 3.0, 7.0, 5.0],
        },
        "shoulder": {
            "sun": [3.4, 2.8, 4.1, 2.2, 3.9, 4.4, 3.1],
            "temp": [12.0, 10.0, 14.0, 9.0, 13.0, 15.0, 11.0],
        },
        "summer": {
            "sun": [5.8, 6.1, 4.4, 2.9, 5.2, 6.4, 6.0],
            "temp": [19.0, 21.0, 17.0, 14.0, 18.0, 22.0, 23.0],
        },
    },
    "tank": {
        "small": {"fresh": 60, "grey": 30},
        "mid": {"fresh": 100, "grey": 45},
        "big": {"fresh": 160, "grey": 70},
    },
    "power": {
        "modest": {"battery": 100, "solar": 200},
        "stock": {"battery": 200, "solar": 400},
        "big": {"battery": 300, "solar": 700},
    },
    "heat": {
        "propane": {"propaneHeat": True},
        "diesel": {"propaneHeat": False},
    },
}

#: Which filmstrips each scenario gets. `home` is the days number, which is
#: what every scenario demo is about; `tune_drag` is the number *following* a
#: change, which is the only thing on this list a screenshot cannot make.
#:
#: One screen by default because the cost is linear in this list and a demo
#: that cuts between two views of the same configuration is already a cut more
#: than most of them need.
SCREENS = ("home",)

#: 30 fps. 240 is eight seconds raw, ~5 s once `render.app_clips` speeds it
#: 1.6x — the same length the shared screens are filmed at.
#:
#: It was 120, on the reasoning that the shared strips are pooled across the
#: whole bank and need random in-points to stay unrepeated, while a scenario's
#: footage belongs to the handful of videos about that scenario. That is true
#: about REPETITION and it is the wrong axis. The binding constraint is that a
#: scenario demo has nowhere else to cut TO: the general app pool is held out
#: of it by design (`app_clips` drops anything with an `@`), so one clip has
#: to carry a thirty-second video.
#:
#: Measured rather than reasoned: the first scenario demo rendered off a 120
#: frame capture came out at 6.5 cuts per 10 s against a 5.5 ceiling, because
#: `plan_shots` will not outrun a clip and a 2.5 s clip cannot hold a 6 s
#: beat. Nineteen shots of one dashboard is not editing, it is a flicker.
#:
#: The cost is real and is the right cost: ~44 MB of PNGs per scenario rather
#: than 22. Filming is the expensive half and always was.
FRAMES_PER_SHOT = 240

#: What the hash covers: everything that changes a number on screen. Not
#: `screens` and not `frames`, which change what is filmed and not what it
#: shows — adding a screen should leave the existing footage valid.
_HASHED = ("crew", "use", "sun", "temp", "fresh", "grey",
           "battery", "solar", "propaneHeat")


class MissingCapture(RuntimeError):
    """A script asked for a scenario nobody filmed. Never recoverable here.

    Raised rather than substituted, because every substitute is a lie: the
    footage that is *nearly* right shows a different number from the one the
    voice is saying, and nothing downstream can detect that.
    """


def _hash(sc: dict) -> str:
    payload = json.dumps({k: sc[k] for k in _HASHED}, sort_keys=True)
    return hashlib.sha256(payload.encode()).hexdigest()[:8]


def scenario(**picks: str) -> dict:
    """One point in the product, by axis value name.

        scenario(crew="duo", sun="winter", tank="mid", power="stock",
                 heat="propane")
    """
    sc: dict = {}
    for axis, name in picks.items():
        sc.update(AXES[axis][name])
    sc["id"] = "-".join(picks[a] for a in AXES if a in picks)
    sc["axes"] = dict(picks)
    sc["hash"] = _hash(sc)
    sc["screens"] = list(SCREENS)
    sc["frames"] = FRAMES_PER_SHOT
    return sc


def all_scenarios(only: dict[str, list[str]] | None = None) -> list[dict]:
    """The axis product, optionally sliced to named values per axis."""
    only = only or {}
    names = [[v for v in AXES[a] if not only.get(a) or v in only[a]]
             for a in AXES]
    for axis, kept in zip(AXES, names):
        if not kept:
            raise ValueError(f"--only {axis}= matched nothing in {list(AXES[axis])}")
    return [scenario(**dict(zip(AXES, combo)))
            for combo in itertools.product(*names)]


def dir_name(sc: dict, screen: str) -> str:
    """The one place the on-disk name is spelled. Flutter mirrors this."""
    return f"{screen}@{sc['id']}-{sc['hash']}"


def frames_dir(sc: dict, screen: str) -> Path:
    return FRAMES / dir_name(sc, screen)


def filmed(sc: dict, screen: str) -> bool:
    d = frames_dir(sc, screen)
    return d.is_dir() and len(list(d.glob("*.png"))) >= sc["frames"]


def write(scenarios: list[dict]) -> Path:
    FILE.parent.mkdir(parents=True, exist_ok=True)
    FILE.write_text(json.dumps(scenarios, indent=1) + "\n", encoding="utf-8")
    return FILE


def load() -> list[dict]:
    if not FILE.exists():
        raise MissingCapture(
            f"{FILE} does not exist -- run `python tool/reels/scenarios.py --write`")
    return json.loads(FILE.read_text(encoding="utf-8"))


def demo() -> None:
    full = all_scenarios()
    assert len(full) == 162, len(full)
    assert len({s["id"] for s in full}) == len(full), "ids collide"
    assert len({s["hash"] for s in full}) == len(full), "hashes collide"

    a = scenario(crew="duo", sun="winter", tank="mid", power="stock",
                 heat="propane")
    assert a["id"] == "duo-winter-mid-stock-propane", a["id"]
    assert dir_name(a, "home") == f"home@{a['id']}-{a['hash']}"

    # The reason the hash is in the name at all: change what the app is shown
    # and the footage must stop resolving, not quietly keep resolving.
    b = dict(a, sun=[9.9] * 7)
    assert _hash(b) != a["hash"], "a changed sun profile kept its hash"
    # ...and changing what is *filmed* must not, or adding one screen would
    # orphan every strip already on disk.
    assert _hash(dict(a, screens=["home", "tune_drag"])) == a["hash"]

    sliced = all_scenarios({"crew": ["solo"], "heat": ["diesel"]})
    assert len(sliced) == 27, len(sliced)
    assert all(s["axes"]["crew"] == "solo" for s in sliced)

    try:
        all_scenarios({"crew": ["quintet"]})
    except ValueError:
        pass
    else:
        raise AssertionError("an unknown axis value passed silently")


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--write", action="store_true",
                    help=f"write {FILE.name}; without it, just report")
    ap.add_argument("--only", action="append", default=[], metavar="AXIS=A,B",
                    help="slice one axis; repeatable")
    ap.add_argument("--frames", type=int, default=FRAMES_PER_SHOT)
    ap.add_argument("--screens", default=",".join(SCREENS))
    args = ap.parse_args()

    demo()
    only: dict[str, list[str]] = {}
    for spec in args.only:
        axis, _, values = spec.partition("=")
        if axis not in AXES:
            ap.error(f"unknown axis {axis!r}; have {list(AXES)}")
        only.setdefault(axis, []).extend(v for v in values.split(",") if v)

    scs = all_scenarios(only)
    screens = [s for s in args.screens.split(",") if s]
    for sc in scs:
        sc["screens"], sc["frames"] = screens, args.frames

    shots = len(scs) * len(screens)
    todo = sum(1 for sc in scs for s in screens if not filmed(sc, s))
    print(f"{len(scs)} scenarios x {len(screens)} screen(s) = {shots} filmstrips")
    print(f"  {shots - todo} already on disk, {todo} to film "
          f"(~{todo * args.frames * 0.19:.0f} MB of PNGs)")
    if args.write:
        print(f"  wrote {write(scs)}")
    else:
        print("  --write to commit the list; the Flutter side films what is in it")


if __name__ == "__main__":
    main()
