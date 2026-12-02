"""One command that proves the foundry. Run it before every batch.

    python tool/reels/selftest.py

Six passes, and each one closes a root cause the plan named:

    1. the shared regression corpus     every defect this project ever caught
    2. every module's own demo          the arithmetic and the assets
    3. the corpus, through every gate   R1: coherence is authored, and checked
    4. the spec bank                    R1: no spec carries a pool field
    5. the brief linter                 R4: exemplars teach harder than rules
    6. the template sweep               R4: so do CTA lines and reply pools

**Pass 5 and pass 6 are the ones that make the rest permanent.** A rule can be
written once and unlearned by the next brief that demonstrates the opposite,
because a generator copies what it is shown and not what it is told. Linting
the exemplars is the only thing that stops the teaching material drifting
away from the rules while every gate stays green.

Exit code is the number of failed passes, so CI can just run it.
"""

from __future__ import annotations

import json
import sys
import traceback

import register_gate
from register_gate import CFG, REGISTRY

import register
import script as script_mod

from common import CONTENT, SCRIPTS


def _run(label: str, fn) -> int:
    try:
        fn()
    except Exception as exc:                                  # noqa: BLE001
        print(f"FAIL  {label}")
        for line in traceback.format_exception_only(type(exc), exc):
            print("        " + line.rstrip())
        return 1
    print(f"ok    {label}")
    return 0


def shared_corpus() -> None:
    """Every defect this project caught, still caught, for all three apps.

    Plus the roll call in both halves of the module: every gate emitted is
    documented and has a fixture that fires it. A gate without one is a
    comment, and a gate missing from the list at the top of its file is a
    rule no reject-rate report can plot.
    """
    bad = register.selftest(verbose=False)
    assert not bad, "the shared regression corpus has failures"
    assert not register._roll_call(verbose=False), "register gate roll call"
    assert not script_mod.demo(verbose=False), "script gate roll call"


def module_demos() -> None:
    import assets, batch, cards, common, corpus, insights, mixer, render  # noqa: PLC0415
    import scenario_demos, scenarios, scripts                  # noqa: PLC0415

    # `scenarios` before `corpus` deliberately: it is about footage and the
    # rest of this list is about copy, so a red corpus must not be the reason
    # nobody notices the capture harness has broken.
    #
    # `mixer` and `insights` are last and they are not about one video at all:
    # the scheduling gates, the volume floor, the kill/clone clocks and the
    # 40% rule are rules about a FEED, and the reason every previous round
    # lost them is that nothing ran them.
    for mod in (common, scenarios, cards, corpus, scenario_demos, scripts,
                batch, assets, mixer, insights):
        mod.demo()
    render.demo()


def the_corpus() -> None:
    """Every telling that ships, and every opening of it, through everything."""
    import corpus                                             # noqa: PLC0415

    found = register_gate.findings(corpus.stories())
    assert not found, f"{len(found)} finding(s), first: {found[0]}"


def the_bank() -> None:
    """R1, structurally: no spec in the bank may carry an assembler field.

    Deleting the code that wrote `_pain_voice` was not enough, because code
    comes back -- it came back twice, renamed. This reads what is actually on
    disk, which is the only version of the question that cannot be answered
    by a comment.
    """
    import spec as spec_mod                                   # noqa: PLC0415

    checked = 0
    for path in sorted(SCRIPTS.glob("*.json")):
        found = spec_mod.validate(json.loads(path.read_text(encoding="utf-8")),
                                  path.name)
        assert not found, f"{path.name}: {found[0]}"
        checked += 1
    # Rendered videos carry the same fields in `meta.json`, and a render made
    # before the schema existed is not a failure -- it is Phase 7's
    # quarantine. Reported rather than asserted, with the version that would
    # do the quarantining.
    legacy = [p for p in sorted(CONTENT.glob("bank/*/meta.json"))
              if json.loads(p.read_text(encoding="utf-8")).get("gate_version", 0)
              < register.VERSION]
    if legacy:
        print(f"      NOTE {len(legacy)} banked render(s) below gate v"
              f"{register.VERSION} -- Phase 7 moves those to bank_legacy/")
    print(f"      {checked} spec(s) carry no assembler field")


def briefs() -> None:
    """R4's structural half: every exemplar in every brief, through the gate."""
    import os                                                 # noqa: PLC0415

    total, linted = 0, 0
    for path in CFG.briefs:
        if not os.path.exists(path):
            continue
        found = script_mod.lint_brief(path, CFG)
        linted += len(register.exemplars(
            open(path, encoding="utf-8").read()))
        assert not found, f"{os.path.basename(path)}: {found[0]}"
        total += 1
    print(f"      {linted} exemplar(s) across {total} brief(s)")


def templates() -> None:
    """Phase 3.3: every config string a viewer ever reads or hears.

    A CTA line, a pinned comment, a reply, a frame brief and a turn sentence
    are all copy, and the audited bank's worst register lived in exactly these
    -- they are written once, months before anybody reads them in place, and
    then never looked at again.

    Two surfaces are held to different rules, and both are deliberate. The
    end card is the ONE place store language belongs, so `hon.store` is
    exempted there. The turn is not standalone -- it sits mid-paragraph and
    opens on "So" by design -- so it is linted as part of a piece rather than
    as a template that has to carry its own context.
    """
    import batch, corpus                                      # noqa: PLC0415

    bad = []

    def lint(label, text, surface="body", standalone=True):
        bad.extend(register.check_template(text, CFG, label,
                                           standalone=standalone))
        bad.extend(script_mod.check_line(text, CFG, label, surface))

    cta = json.loads((CONTENT / "cta.json").read_text(encoding="utf-8"))
    for key in ("line", "store", "spoken"):
        if cta.get(key):
            lint(f"cta.{key}", cta[key], surface="cta")
    for i, prompt in enumerate(batch.COMMENT_PROMPTS):
        lint(f"comment_prompt[{i}]", prompt)
    for resource, prompts in batch.RESOURCE_PROMPTS.items():
        for prompt in prompts:
            lint(f"comment_prompt.{resource}", prompt)
    for frame, brief in corpus.FRAMES.items():
        lint(f"frame.{frame}", brief)
    for frame in CFG.turn_table:
        lint(f"turn.{frame}", CFG.turn_for(frame), standalone=False)
    assert not bad, f"{len(bad)} finding(s), first: {bad[0]}"


def anchors() -> None:
    """The judge's anchors, held to the rules the judge is enforcing.

    A judge anchored on copy the gates would reject teaches the register the
    rules ban, and it teaches it harder than the rules do because it is the
    only example in the prompt. The high anchor has to pass everything; the
    low anchors have to be the regression fixtures rather than freshly
    invented bad copy, so that "what the judge calls bad" and "what CI calls
    bad" cannot drift apart.
    """
    import generate as judge_mod                              # noqa: PLC0415

    found = register.check_spoken(judge_mod.HIGH_ANCHOR, CFG, "judge.high",
                                  world=True, cast=("I", "my partner"))
    assert not found, f"the judge's high anchor fails: {found[0]}"
    low = judge_mod.low_anchors()
    assert low.strip(), "the judge has no low anchors"
    for line in low.splitlines():
        gate = line.split()[0]
        assert gate.startswith(("reg.", "cold.", "story.", "hon.", "str.",
                                "spec.", "per.")), line
    # And the generator prompt still refuses to hand a generator a beat table
    # -- asked about a story whose scene the owner HAS written. Vantera has
    # none yet, so what is asserted here is the other half of the same rule:
    # a story whose notes are a summary must refuse to generate rather than
    # produce a summary. The engine converts what is written down and invents
    # nothing, and this is that being true rather than being said.
    unready = dict(REGISTRY.unready())
    some = "battery_full_water_empty"
    if some in unready:
        try:
            judge_mod.prompt(some, "you", CFG, REGISTRY)
        except SystemExit as exc:
            assert "scene is unwritten" in str(exc), exc
        else:
            raise AssertionError(
                "a story with no scene in the owner registry generated "
                "anyway -- the notes gate is the one layer where the fix is "
                "cheap, and it just stopped being a gate")
    else:
        judge_mod.prompt(some, "you", CFG, REGISTRY)
    if unready:
        print("      NOTE %d of %d stories have no scene written, so the "
              "GENERATOR cannot" % (len(unready), len(REGISTRY.stories())))
        print("           write new tellings of them. The hand-written "
              "corpus is unaffected:")
        print("           python register_gate.py --scenes")


def the_floor() -> None:
    """G4: the engine may not be refined below the output it exists to produce.

    Reported here and ENFORCED in CI (`batch.py volume --check`), which is the
    split the rest of this file already uses: a selftest that went red because
    nobody has filmed a weekend is a selftest people learn to run with a flag.
    What it must not do is stay quiet -- the whole reason G4 exists is that
    fifteen rounds of tightening happened with nobody printing this number.
    """
    import mixer                                               # noqa: PLC0415

    cap = mixer.capacity()
    print("      %s" % mixer.volume_report(cap).splitlines()[0])
    if cap["monthly"] < mixer.FLOOR:
        print("      G4 BREACHED -- python tool/reels/batch.py volume")


def main() -> int:
    passes = [
        ("shared regression corpus", shared_corpus),
        ("module self-checks", module_demos),
        ("the corpus, every gate", the_corpus),
        ("the spec bank, no pool fields", the_bank),
        ("brief linter", briefs),
        ("template sweep", templates),
        ("judge anchors", anchors),
        ("the volume floor", the_floor),
    ]
    failed = sum(_run(label, fn) for label, fn in passes)
    held = [s for s in __import__("corpus").stories() if not s["signed"]]
    print(f"\n{len(passes) - failed}/{len(passes)} passes, register v"
          f"{register.VERSION}")
    if held:
        print(f"{len(held)} anecdote(s) waiting on a signature -- "
              f"content/owner/vantera/pending_signoff.json")
    return failed


if __name__ == "__main__":
    sys.exit(main())
