"""Vantera's wrapper on the shared engine. Config in, findings out, no rules.

Three engines learned "sound like a person" three times and each learned a
different half of it. `../../../register/` is now the whole of it -- the D1-D7
taxonomy, the cut, the schema, the paragraph provenance walk, the Cold, Story,
Honesty and Structure families, the owner registries and the judge -- and this
file is what is left of Vantera once the shared part is shared: a config
lookup and two call sites.

**There are no rules in this file, and that is the point.** The last version
of it declared the world word, the turn table, the van verbs and the banned
surface strings inline, which is four rules living in a wrapper, which is four
rules the other two repos get to rediscover. They are all in
`register/apps/vantera.json` now, and `appcfg.load` is the one path to them.

    python register_gate.py              # every telling, every opening
    python register_gate.py --unsigned   # ...including the unsigned anecdotes
"""

from __future__ import annotations

import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(os.path.dirname(HERE))

#: The module lives beside the three repos rather than inside any one of them,
#: because a copy per repo is three copies that drift - which is the defect it
#: was written to stop. `REGISTER_HOME` is for CI, where the checkout layout is
#: somebody else's decision.
_HOME = os.environ.get("REGISTER_HOME") or os.path.join(
    os.path.dirname(REPO), "register")
if _HOME not in sys.path:
    sys.path.insert(0, _HOME)

import appcfg                                                # noqa: E402
import cutter                                                # noqa: E402
import owner                                                 # noqa: E402
import register                                              # noqa: E402
import script                                                # noqa: E402
import spec as spec_mod                                      # noqa: E402

VERSION = register.VERSION

#: Everything Vantera disagrees with the other two about, in one JSON file
#: the shared core also reads. The wrapper does not get a second opinion.
CFG = appcfg.load("vantera")
REGISTRY = owner.load(CFG)


def config() -> "register.Config":
    """Kept as a function because two callers still ask for one."""
    return CFG


def story_record(story_id: str, frame: str, text: str, hooks=(),
                 asserts=(), resource: str = "", belief: dict | None = None) -> dict:
    """One telling, with the owner's ground truth folded in.

    The cast, the timeline and the pinned numbers are NOT in `corpus.py`.
    They are in `content/owner/vantera/stories.json`, they are the owner's,
    and a telling gets them here so that every stage downstream -- the gate,
    the generator, the judge -- is looking at the same facts.

    [belief] is the one thing that IS authored beside the paragraph: the
    compression `law.belief` gates ("You think X, actually Y, so you need
    Z"). It rides to the spec so the gate and the judge read the same
    declaration the author wrote.
    """
    return {
        "story_id": story_id,
        "frame": frame,
        "resource": resource,
        "text": text,
        "hooks": list(hooks),
        "asserts": list(asserts),
        "belief": dict(belief or {}),
        "cast": REGISTRY.cast(story_id, frame),
        "timeline": REGISTRY.timeline(story_id),
        "facts": REGISTRY.pinned(story_id),
        "signed": REGISTRY.signed(story_id) or frame not in CFG.anecdotal(),
    }


def check_telling(text: str, where: str = "", cast=()) -> list["register.Finding"]:
    """One paragraph, through the register taxonomy alone.

    `world=True` because a telling IS a whole script: the condition word
    belongs in sentence one of the piece, the deletion test needs middle
    sentences to delete, and adjacency needs two lines written to sit beside
    each other.
    """
    return register.check_spoken(text, CFG, where, world=True,
                                 cast=tuple(cast))


def check_hook(hook: str, body: list, where: str = "", base: set = frozenset(),
               cast=()) -> list["register.Finding"]:
    """An alternate opening, in the paragraph it is being swapped into.

    Checked in place rather than alone, because half the taxonomy is about
    what a sentence does to its neighbours and a hook has none until it is
    seated.

    `base` is what the body already fails on its own, and subtracting it is
    the difference between a report somebody reads and 327 lines of the same
    four sentences. The one thing worth knowing about a hook is what IT broke.
    """
    return [f for f in check_telling(" ".join([hook] + list(body)), where, cast)
            if (f.gate, f.detail) not in base]


def check_story(record: dict) -> list["register.Finding"]:
    """One telling, through EVERYTHING: schema, provenance, all six families.

    The paragraph as written and every authored alternate opening, because an
    opening is the one thing in this engine that is still recombined and it is
    therefore the one thing that can be incoherent without anybody writing it
    that way.
    """
    out = []
    body = spec_mod.build(record, CFG)
    out += script.check_script(body, CFG, REGISTRY)
    base = {(f.gate, f.detail) for f in out}
    for i, hook in enumerate(record.get("hooks") or [], start=1):
        sibling = spec_mod.build(record, CFG, hook, i)
        out += [f for f in script.check_script(sibling, CFG, REGISTRY)
                if (f.gate, f.detail) not in base]
    return out


def findings(stories, unsigned: bool = False) -> list["register.Finding"]:
    """Every telling that ships, and every opening of it.

    Unsigned anecdotes are excluded by default and that is Phase 0.4 rather
    than leniency: they are not held back because they fail, they are held
    back because nobody has confirmed they happened. Pass `unsigned=True` to
    see what the queue would fail on once it is signed.
    """
    out = []
    for st in stories:
        if not (st.get("signed", True) or unsigned):
            continue
        out += check_story(st)
    return out


def write_queue(stories) -> str:
    """Phase 0.4: the sign-off queue, as a file somebody can work through.

    "Confirmed or cut" is the instruction and this is the cut: every anecdote
    nobody has confirmed leaves the bank and lands here, with the paragraph it
    would have said and the bullets it rests on, so that signing one is
    reading a page rather than opening a Python file. Regenerated rather than
    edited -- the answers go in `stories.json`, which is the registry.
    """
    import json                                              # noqa: PLC0415

    held = [s for s in stories if not s.get("signed", True)]
    by_story: dict = {}
    for s in held:
        entry = by_story.setdefault(s["story_id"], {
            "bullets": REGISTRY.bullets(s["story_id"]),
            "timeline": REGISTRY.timeline(s["story_id"]),
            "facts": REGISTRY.pinned(s["story_id"]),
            "cast": REGISTRY.cast(s["story_id"], s["frame"]),
            "tellings": {},
        })
        entry["tellings"][s["frame"]] = s["text"]
    payload = {
        "_": [
            "Phase 0.4. Every anecdote below claims something happened to a",
            "person, and nobody has confirmed it did. They are cut from the",
            "bank until somebody does -- not because they fail a gate, but",
            "because a foundry that ships invented first-person stories is",
            "worth less than no foundry.",
            "",
            "To sign one: read the paragraph, check the bullets against what",
            "actually happened, fix whatever is wrong in corpus.py and in",
            "content/owner/vantera/stories.json, then set that story's",
            "`signed` to true in stories.json. Nothing else changes; it ships",
            "from the next build.",
            "",
            "This file is GENERATED (`python register_gate.py --queue`).",
            "Answers go in stories.json, which is the registry.",
        ],
        "unsigned": len(held),
        "stories": by_story,
    }
    path = os.path.join(os.path.dirname(CFG.story_notes_path),
                        "pending_signoff.json")
    with open(path, "w", encoding="utf-8", newline="\n") as fh:
        json.dump(payload, fh, indent=2, ensure_ascii=False)
        fh.write("\n")
    return path


def write_scenes(path: str = "") -> str:
    """The other half of the sign-off queue: notes that are not a scene yet.

    `pending_signoff.json` asks whether a story HAPPENED. This asks whether
    anybody wrote down what it looked like -- when, where, who, what they did,
    what it cost -- and the two are different debts with different costs. An
    unsigned story is one word away from shipping. A story whose notes are a
    summary cannot be generated at all: a generator handed bullets returns
    bullets, and the invention ban means it may not fill the gaps in.

    It blocks the GENERATOR and nothing else. Every telling in `corpus.py` was
    written by a person, so the bank is unaffected -- which is exactly why
    this debt is easy to carry forever without noticing, and why it is written
    to a file somebody can work through rather than printed once.
    """
    import json                                              # noqa: PLC0415

    unready = dict(REGISTRY.unready())
    payload = {
        "_": [
            "GENERATED (`python register_gate.py --scenes`). The answers go",
            "in stories.json, beside the story, under `scene`.",
            "",
            "Five fields, and they are the questions somebody asks when they",
            "cannot picture what you are telling them:",
            "",
            "  when          the day, the season, the trip. A moment, not a",
            "                duration -- `for years` belongs in `context`.",
            "  where         the spot, the road, the campsite.",
            "  who           a role, not an anonym. `my partner`, not",
            "                `somebody`.",
            "  what_i_did    what you actually did, in order.",
            "  what_it_cost  the nights, the money, the detour.",
            "  what_was_said optional, and the only optional one: not every",
            "                incident has a quote in it, and inventing one is",
            "                what this whole schema exists to make impossible.",
            "",
            "Nothing here blocks the bank. `corpus.py` is hand-written, so",
            "every telling that ships was written by a person already. What",
            "is blocked is writing NEW tellings with the generator, which is",
            "the only lever on bank size there is.",
        ],
        "unready": len(unready),
        "of": len(REGISTRY.stories()),
        "stories": {sid: {"why": why,
                          "bullets": REGISTRY.bullets(sid),
                          "scene": REGISTRY.scene(sid)}
                    for sid, why in sorted(unready.items())},
    }
    out = path or os.path.join(os.path.dirname(CFG.story_notes_path),
                               "pending_scenes.json")
    with open(out, "w", encoding="utf-8", newline="\n") as fh:
        json.dump(payload, fh, indent=2, ensure_ascii=False)
        fh.write("\n")
    return out


def main(argv: list[str]) -> int:
    import corpus                                            # noqa: PLC0415

    if "--scenes" in argv:
        path = write_scenes()
        unready = REGISTRY.unready()
        print("%d of %d stories have notes that are not a scene yet -> %s"
              % (len(unready), len(REGISTRY.stories()), path))
        for sid, why in unready[:5]:
            print("  %-28s %s" % (sid, why[:96]))
        return 0

    if "--queue" in argv:
        path = write_queue(corpus.stories())
        print("sign-off queue -> %s" % path)
        return 0

    want_unsigned = "--unsigned" in argv
    found = findings(corpus.stories(), unsigned=want_unsigned)
    for f in found:
        print("  %-18s %s" % (f.gate, str(f.detail)[:150]))
    held = [s for s in corpus.stories() if not s.get("signed", True)]
    print("\n%d findings over %d telling(s)"
          % (len(found), len([s for s in corpus.stories()
                              if s.get("signed", True) or want_unsigned])))
    if held and not want_unsigned:
        print("  %d unsigned anecdote(s) not checked -- see "
              "content/owner/vantera/pending_signoff.json, or --unsigned"
              % len(held))
    return 1 if found else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
