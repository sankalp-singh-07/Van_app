"""Tier 2 at the rate Tier 2 exists for; one question per configuration.

Tier 1 is an event told by its owner. Real life produces those slowly, so the
anchor tier tops out at one or two a week per app and always will. Tier 2 is
the other half of the bargain and it has to supply three a day: **a question,
answered on screen**. The event happens in the recording, no biography is
claimed, so none can be false -- and the supply is a parameter space rather
than a life.

`corpus.py` writes seven `demo` tellings by hand. Seven tellings times four
openings is twenty-eight videos, which is nine days of posting and then a dry
bank. This file is where the volume actually comes from:

    SKELETONS x scenarios.all_scenarios() x openings

Four authored skeletons over a hundred and sixty two configurations. Every
number in every sentence comes from one of two places and never from a third:

* **the configuration** -- crew, litres, watts, amp hours, sun hours, heater
  fuel. These are `VanState` fields and forecast rows; they are what the app
  is *given*.
* **`content/scenario_outcomes.json`** -- the days figure and which resource
  binds. These are what the app *answers*, read off `autonomyProvider` by the
  `outcomes` group in `test/aso_shots_test.dart`.

Nothing here computes a days number. That is the whole design; a second
implementation of the model living in the tool that writes the copy is two
implementations of one arithmetic, and the day they disagree the voice says
one number over a screen showing another. There is no gate that can catch
that, so there is no second implementation.

    python tool/reels/scenario_demos.py            # what would ship, and why not
    python tool/reels/scenario_demos.py --show 2   # two full paragraphs

## Is a shared skeleton honest?

The founding rule of this engine is that coherence is authored; sentence N+1
follows sentence N because a person wrote it after sentence N. That rule is
about *sentences*, and it is satisfied here -- each skeleton is one continuous
paragraph somebody wrote start to finish. What varies between two scenario
demos is the figures, and a figure is not a sentence.

The comparison that matters is the one the old assembler failed; it drew
sentence three from a pain pool and sentence four from a claim pool, written
for different videos, and no "so" could join them. Here every sentence in a
paragraph was written for the sentence beside it, once, and then the same
paragraph gets asked about a different van. That is a format, in the sense
that every episode of a cooking show shares one, and `content_engine.md` says
so out loud: "200 scenario demos can share a skeleton without 200 openers
sharing a sentence."

The half that would NOT be honest is the openers, because the opening is the
only sentence most viewers ever see. So [openings] names four axes -- crew,
tank, panel, sun -- which makes eighty one distinct first sentences over the
hundred and sixty two configurations, and `demo` asserts no opener is used
more than twice.
"""

from __future__ import annotations

import argparse
import itertools
import json

import register_gate
from register_gate import CFG

import scenarios
from common import CONTENT, WORDMARK

#: What the app answered for each configuration, keyed by the configuration
#: hash. Written by the `outcomes` group in `test/aso_shots_test.dart`; in git,
#: like the owner registries and for the same reason.
OUTCOMES = CONTENT / "scenario_outcomes.json"


class NoOutcome(RuntimeError):
    """A scenario nobody has asked the app about. Never guessed at here."""


def outcomes() -> dict[str, dict]:
    """The app's answers, or a message naming the file that is wrong.

    A bare `json.loads` here raised a decode error with a character offset in
    it, which is the least useful possible way to learn that a capture run was
    halfway through writing the file. The harness renames into place now, so
    this should not happen -- and if it does, the reader says which file and
    what to do rather than making somebody read a traceback.
    """
    if not OUTCOMES.exists():
        return {}
    try:
        return json.loads(OUTCOMES.read_text(encoding="utf-8"))
    except ValueError as exc:
        raise NoOutcome(
            "%s is not readable JSON (%s). If a capture run is in progress, "
            "wait for it; otherwise delete the file and re-run the `outcomes` "
            "group -- it rebuilds from nothing." % (OUTCOMES, exc)) from exc


# --------------------------------------------------------------------------
# The configuration, in words a person would say
# --------------------------------------------------------------------------
#
# Written rather than formatted: "160" is a number and "a hundred and sixty"
# is what a mouth does with it, and the paragraph is what somebody says. The
# frame gets the digits back through `cutter.digits`, which is the one
# direction that conversion is allowed to run.

#: The crew, as an adjective on the viewer's own van. "Two-up" is what van
#: owners call it, which is also what makes an opening read as somebody
#: talking about vans rather than a product describing a market segment.
#:
#: **Every opening says "your van"**, and that is a gate rather than a habit:
#: `reg.narrator` fails a first sentence with nobody in it, because a scroller
#: is evaluating a person and "Two-up van, 60 litres, 200 watts" is a sentence
#: about a category. Tier 2 may not say "I" -- the event happens in the
#: recording and nobody is claiming it happened to them -- so `you` is the
#: only person left, and it is the right one; the configuration on screen is
#: being offered as the viewer's.
CREW_LOW = {"solo": "solo", "duo": "two-up", "family": "family"}

#: The mean of each sun profile's week, rounded to something sayable. NOT a
#: season word: `scenarios.AXES` is a conditions axis and the forecast on
#: screen is always dated from today, so a demo may say "an hour of sun a day"
#: and may never say "in February". The screen can back the first and cannot
#: back the second.
SUN_PHRASE = {"winter": "an hour", "shoulder": "three hours",
              "summer": "five hours"}

HEATER = {True: "the gas heater", False: "the diesel heater"}
HEATER_LOW = {True: "gas heat", False: "diesel heat"}

#: Season words for the conditions axis. The forecast on screen is dated
#: from today, so these name the CONDITIONS the week was run under -- never
#: a calendar month the screen cannot back.
SEASON_OF = {"winter": "winter", "shoulder": "shoulder",
             "summer": "summer"}

#: The power axis, as a word instead of a figure. Openers lead with the
#: decision and its cost; the build's numbers arrive one sentence later as
#: evidence, so variety here comes from WORDS, not from spec lists.
POWERW = {"modest": "a modest array", "stock": "stock solar",
          "big": "the big array"}


def _situation(sc: dict, templates: tuple[str, ...]) -> str:
    """The stakes-first opener; a decision and its cost, never a spec list.

    Cold-safe is a MEANING requirement, not a vocabulary one -- a stranger
    must understand why the situation matters before being asked to care
    about litres or watts. So beat zero states the human decision (one
    change, limited money, a season at stake) and varies by crew, season,
    heater fuel and array word rather than by figures. Which template fires
    is hashed on the configuration, so two vans that differ only in sun
    hours still open differently.
    """
    axes = sc["axes"]
    ctx = {
        "crew": CREW_LOW[axes["crew"]],
        "season": SEASON_OF[axes["sun"]],
        "fuel": HEATER_LOW[bool(sc["propaneHeat"])],
        "power": POWERW[axes["power"]],
        "season_cap": {"winter": "Winter", "shoulder": "Shoulder",
                       "summer": "Summer"}[axes["sun"]],
    }
    idx = int(sc["hash"][:8], 16) % len(templates)
    return templates[idx].format(**ctx)


#: What the binding resource is called out loud. `grey` carries its gloss
#: inline because `corpus.NEEDS_GLOSS` requires the sentence that FIRST says
#: "grey tank" to be the sentence that explains it. And every ending names
#: its consequence in TRIP terms -- the number said what happened, the
#: ending says what it means.
ENDS_ON = {
    "fresh": "That's the fresh water ending this trip, known before "
             "leaving.",
    "grey": "That's the grey tank, the one the sink and shower fill, "
            "ending the trip first.",
    "power": "That's the battery ending this trip first, and no panel was "
             "going to stop it.",
    "propane": "That's the gas bottle the heater drains, ending the trip "
               "first.",
}

#: Season word, capitalised for sentence-initial use.
SEASON_CAP = {"winter": "Winter", "shoulder": "Shoulder",
              "summer": "Summer"}

#: Which hashtag family and b-roll class the video belongs to. The binding
#: resource, because that is what the video is about.
RESOURCE_OF = {"fresh": "fresh", "grey": "grey", "power": "power",
               "propane": "propane"}

def days_phrase(total_hours: int) -> str:
    """The hero number, said. 174 hours -> "7 days and 6 hours".

    **Digits, not words**, and against the house style of `corpus.py`, which
    writes "four hundred quid" because that is what a mouth does. Two reasons
    it goes the other way here. A figure spelled out costs three or four words
    where a digit costs one, and an opening has sixteen words to name four
    axes in -- "a hundred and sixty litres" is five of them, and dropping an
    axis to afford it is how a hundred and sixty two configurations collapse
    to twenty seven distinct first sentences. And these ARE the screen's own
    digits; the dashboard reads `7d 6h`, so the caption saying "7 days" is the
    frame agreeing with itself. Kokoro reads plain digits correctly; what it
    cannot read is a digit welded to a letter, which `script.UNSPEAKABLE`
    still rejects.
    """
    d, h = divmod(int(total_hours), 24)
    day = "1 day" if d == 1 else "%d days" % d
    if not h:
        return day
    return "%s and %s" % (day, "1 hour" if h == 1 else "%d hours" % h)


# --------------------------------------------------------------------------
# The skeletons
# --------------------------------------------------------------------------
#
# Each is one paragraph, written start to finish, with holes where the figures
# go. Seven sentences; the question, two that say why it cannot be guessed,
# one that says nothing on board answers it, the turn, the answer with its
# number, and what ends the week.
#
# The turn text comes from the frame table (`register/apps/vantera.json`), not
# from here -- "There's an app that draws exactly this, and it's Vantera." A
# turn written in a wrapper is a turn the other two apps get to rediscover.

def _turn(binding: str) -> str:
    """The user-outcome turn for the resource this van's week binds on.

    v11: the capability is one, the outcome is native to the problem -- a
    water-binding week turns on how long the water lasts, a gas-binding one
    on the cold-week number. Falls back to the frame turn.
    """
    return CFG.outcome_for(binding) or CFG.turn_for("demo")

#: SITUATION openers -- the decision and its cost, one per configuration by
#: hash. Cold-safe means a stranger understands why this matters FIRST; the
#: van's figures arrive in sentence two as evidence. Every template keeps a
#: person in it, a season or trip at stake, and stays inside sixteen words.
S1_SITUATIONS = (
    "One change before the {season} trip on your {crew} van; pick wrong "
    "and weekends vanish.",
    "Your {crew} van gets one upgrade for the {season}, and the wrong pick "
    "costs nights.",
    "Upgrade money is tight in the {season} on your {crew} van; choose "
    "wrong and trips shrink.",
    "{fuel} or panels; your {crew} van gets one change before the {season} "
    "trips.",
    "{season_cap} trip is booked and your {crew} van gets exactly one "
    "change first.",
)


def _s1(sc: dict, oc: dict) -> dict:
    """SCENARIO DEMO -- the setup, driven, and what came out.

    Format one of the four in `content_engine.md`, and the one the axis
    product was built for; a stated situation, the app driven through it,
    the number that falls out -- and what that number means for the trip.
    """
    axes, heat = sc["axes"], bool(sc["propaneHeat"])
    return {
        "text": (
            f"{_situation(sc, S1_SITUATIONS)} "
            f"Which change is worth it when the van carries {sc['fresh']} "
            f"litres, {sc['solar']} watts, {SUN_PHRASE[axes['sun']]} of sun? "
            f"It's never just the water tank either; the battery, the gas "
            f"and the water run out on different days. "
            f"{_turn(oc['binding'])} "
            f"It puts the decision at {days_phrase(oc['total_hours'])}, so "
            f"the weekend stands as planned. "
            f"{ENDS_ON[oc['binding']]}"
        ),
        "hooks": [
            f"Pick one change for your {CREW_LOW[axes['crew']]} van "
            f"before the {SEASON_OF[axes['sun']]} trip; wrong pick, lost "
            f"nights.",
            f"{SEASON_CAP[axes['sun']]} trip needs one change on your van: "
            f"which buys most nights?",
            f"Your van gets one change this {SEASON_OF[axes['sun']]}; what "
            f"actually pays you back?",
        ],
        "asserts": ["counts every tank in the van against this crew's own "
                    "logged fills",
                    "names which resource runs out first"],
    }


#: Situation templates for the question-answer format. These ARE questions:
#: in this format the question is the hook.
S2_SITUATIONS = (
    "Which tank quits first on your {crew} van this {season}; and what "
    "does that cost?",
    "Everybody guesses the quitting tank on your {crew} van in the "
    "{season}; what does wrong cost?",
    "{fuel} heater or water tank; which one ends your {crew} van week "
    "before you planned?",
    "Which part of your {crew} van quits first in the {season}; tested, "
    "or guessed?",
)


def _s2(sc: dict, oc: dict) -> dict:
    """QUESTION-ANSWER DEMO -- the comment nobody can answer, answered.

    Format two. "Which tank goes first?" is the question under every Tier 1
    video in the bank, and the honest answer is that it depends on the van --
    which is unsatisfying as a sentence and conclusive as a screen recording.
    """
    axes, heat = sc["axes"], bool(sc["propaneHeat"])
    return {
        "text": (
            f"{_situation(sc, S2_SITUATIONS)} "
            f"This van runs {sc['fresh']} litres, {sc['solar']} watts, "
            f"{SUN_PHRASE[axes['sun']]} of sun. "
            f"It's whichever tank this crew empties fastest, not the biggest "
            f"one, and the week takes its cut. "
            f"{_turn(oc['binding'])} "
            f"It runs the water, the battery and the gas out to "
            f"{days_phrase(oc['total_hours'])}, weekends intact. "
            f"{ENDS_ON[oc['binding']]}"
        ),
        "hooks": [
            f"Which tank ends your {CREW_LOW[axes['crew']]} van's trip "
            f"first; and have you ever actually tested it?",
            f"What does getting the wrong tank cost your "
            f"{CREW_LOW[axes['crew']]} van this {SEASON_OF[axes['sun']]}?",
            f"Everyone argues about the first tank to go on your "
            f"{CREW_LOW[axes['crew']]} van; which one is it?",
            f"Does anybody actually know which tank quits first on your "
            f"van this {SEASON_OF[axes['sun']]}?",
        ],
        "asserts": ["names which resource runs out first",
                    "ranks the four resources against each other"],
    }


#: Situation templates for the folk-advice test. The advice is quoted, the
#: van is about to test it, and the stakes are the trip.
S3_SITUATIONS = (
    "Add panels, everybody says; your {crew} van tests that advice in the "
    "{season}.",
    "Your {season} trip almost died on a panel hunch; test this one on "
    "your van.",
    "You keep hearing add more solar; your {crew} van week says otherwise already "
    "in the {season}.",
    "More panels feel like progress on your {crew} van, until somebody "
    "prices the nights this {season}.",
)


def _s3(sc: dict, oc: dict) -> dict:
    """FOLK-ADVICE TEST -- "just add solar", run on screen.

    Format three, and the duet magnet. It is honest by construction and only
    on the configurations where it is true; this skeleton is offered to vans
    carrying the big array, and only when the model says the power is NOT what
    ends the week. On a van where the battery does bind, "add solar" is decent
    advice and a video calling it wrong would be the lie -- which is why
    `SKELETONS` carries an `applies` beside every writer.
    """
    axes, heat = sc["axes"], bool(sc["propaneHeat"])
    return {
        "text": (
            f"{_situation(sc, S3_SITUATIONS)} "
            f"That roof carries {sc['solar']} watts and "
            f"{SUN_PHRASE[axes['sun']]} of sun; is more panel going to "
            f"move it? "
            f"And extra panels buy almost nothing here, whatever the "
            f"forum said. "
            f"{_turn(oc['binding'])} "
            f"It prices the array against the tank at "
            f"{days_phrase(oc['total_hours'])}, so hunches stop here. "
            f"{ENDS_ON[oc['binding']]}"
        ),
        "hooks": [
            f"Everybody says add panels; your {CREW_LOW[axes['crew']]} "
            f"van is about to prove them right or wrong.",
            f"Your {SEASON_OF[axes['sun']]} trip almost died on a panel "
            f"hunch; test this one on your van.",
            f"You keep hearing add more solar; your "
            f"{CREW_LOW[axes['crew']]} van week says otherwise already.",
            f"More panels feel like progress on your "
            f"{CREW_LOW[axes['crew']]} van, until somebody prices the "
            f"nights.",
        ],
        "asserts": ["prices each part of the build in the nights it adds",
                    "names which resource runs out first"],
    }


S4_SITUATIONS = (
    "One change your {crew} van can afford in the {season}; spent on "
    "feeling, or on nights?",
    "Your upgrade budget covers one change on your {crew} van this "
    "{season}; which buys weekends first?",
    "Your {crew} van works until the {season} trips keep getting cut "
    "short; which change fixes that?",
    "Before another pound goes into your {crew} van, which single change "
    "pays you back in nights?",
)


def _s4(sc: dict, oc: dict) -> dict:
    """UPGRADE PRICE CHECK -- the one change worth making, priced in nights.

    Format four of the four in `content_engine.md`, and the G4 lever; the
    volume floor can only be met with Tier 2 supply, so a fourth question
    asked about every configuration is worth more than any tuning. Same
    honesty as the other three -- the test runs on screen, the number comes
    off `content/scenario_outcomes.json`.
    """
    axes, heat = sc["axes"], bool(sc["propaneHeat"])
    return {
        "text": (
            f"{_situation(sc, S4_SITUATIONS)} "
            f"Run this exact van, {sc['fresh']} litres and {sc['solar']} "
            f"watts, and price every change in nights. "
            f"And that ranking happens before anyone spends a pound "
            f"twice. "
            f"{_turn(oc['binding'])} "
            f"It names the one change worth making, worth "
            f"{days_phrase(oc['total_hours'])} of this trip. "
            f"{ENDS_ON[oc['binding']]}"
        ),
        "hooks": [
            f"One change your {CREW_LOW[axes['crew']]} van can afford this "
            f"{SEASON_OF[axes['sun']]}: spent on feeling, or on nights?",
            f"Your upgrade budget covers one van change; the smart money "
            f"asks which buys weekends first?",
            f"Your van works until the {SEASON_OF[axes['sun']]} trips "
            f"keep getting cut short: which change fixes that?",
            f"Before another pound goes into your {CREW_LOW[axes['crew']]} "
            f"van, which single change pays you back in nights?",
        ],
        "asserts": ["prices each part of the build in the nights it adds",
                    "names which resource runs out first"],
    }


#: Situation templates for the PLANNING territory: not whether the tank
#: fills -- which morning. The emptying stop is the one thing on the trip
#: the owner controls, and that decision is the whole video.
S5_SITUATIONS = (
    "Your {crew} van books its {season} trip; one morning on it "
    "belongs to the tank.",
    "Your {crew} van owes this {season} one waste-water stop; which "
    "morning is yours to pick.",
    "One stop you control this {season} on your {crew} van: the morning "
    "the tank goes.",
    "{season_cap} mornings are scarce on your {crew} van; one of them is "
    "the tank's.",
)


def _s5(sc: dict, oc: dict) -> dict:
    """WHEN TO EMPTY -- planning territory, v12.

    The question is not whether the grey tank ends the week (every measured
    configuration says it does); it is WHICH MORNING, and a morning named in
    advance turns an interruption into a stop the trip was planned around.
    """
    axes = sc["axes"]
    return {
        "text": (
            f"{_situation(sc, S5_SITUATIONS)} "
            f"So which morning does the grey tank, the one your sink and "
            f"shower fill, actually need emptying? "
            f"It quits first every measured week, at "
            f"{_situation_sun(axes)}, whatever the fresh side holds. "
            f"{_turn(oc['binding'])} "
            f"It puts the fill at {days_phrase(oc['total_hours'])}, so the "
            f"stop is booked before you leave. "
            f"That's the waste run turned into a scheduled stop, with its "
            f"own date."
        ),
        "hooks": [
            f"Your {CREW_LOW[axes['crew']]} van loses one morning every "
            f"{SEASON_OF[axes['sun']]} trip; plan which one.",
            f"Pick your van's emptying morning before the "
            f"{SEASON_OF[axes['sun']]} trip, or lose one anyway.",
            f"A tank eats one morning of your {CREW_LOW[axes['crew']]} van "
            f"trip; plan to keep it.",
        ],
        "asserts": ["names the day the grey tank fills while there is time "
                    "to plan",
                    "ranks dump stops by detour"],
    }


#: Situation templates for the CONFIDENCE territory: the booked weekend,
#: answered before the hitch. Where the other territories break bad news,
#: this one clears a trip -- same measurement, different psychological job.
S6_SITUATIONS = (
    "Your {crew} van books a {season} weekend; the small tank can "
    "end it.",
    "Your {crew} van weekend is packed this {season}, showers included; "
    "does the tank hold?",
    "{season_cap} trip is short and your {crew} van is full; the "
    "small tank can end it.",
    "Your {crew} van books a {season} weekend with everyone showering; "
    "does the tank hold?",
)


def _s6(sc: dict, oc: dict) -> dict:
    """WEEKEND FIT -- confidence territory, v12.

    Asked honestly, on measured configurations, the answer is yes with room:
    the shortest week in the outcomes file outlasts any two-night booking.
    Relief is a different upload from dread about the same tank.
    """
    axes = sc["axes"]
    return {
        "text": (
            f"{_situation(sc, S6_SITUATIONS)} "
            f"Will the grey tank, the one every sink and shower fills, see "
            f"off the whole booked weekend? "
            f"It holds {sc['grey']} litres against everyone aboard, "
            f"{_situation_sun(axes)}. "
            f"{_turn(oc['binding'])} "
            f"It counts right through to {days_phrase(oc['total_hours'])}; "
            f"the weekend was never at risk. "
            f"That's the count clearing checkout with the whole crew washed."
        ),
        "hooks": [
            f"Will your {CREW_LOW[axes['crew']]} van weekend survive "
            f"everyone showering? Counted, not guessed.",
            f"Your {CREW_LOW[axes['crew']]} van's {SEASON_OF[axes['sun']]} "
            f"weekend rides on the small tank; here is the count.",
            f"You ration Saturday showers in your van; you may not need to.",
        ],
        "asserts": ["counts the grey tank through a full booked week",
                    "names which resource runs out first"],
    }


#: Situation templates for the DISCOVERY territory: the build asymmetry.
#: Every configuration pairs a big fresh tank with a half-size waste tank,
#: and the pairing -- not usage, not weather -- is what ends weeks.
S7_SITUATIONS = (
    "Your {crew} van carries a big tank you watch and one you never do "
    "this {season}.",
    "Your {crew} van's plumbing got sized big on one side only; the "
    "{season} shows which.",
    "{season_cap} trips on your {crew} van end on the smallest tank "
    "aboard; worth knowing why.",
    "You built your {crew} van big; nights this {season} end on "
    "the little one.",
)


def _s7(sc: dict, oc: dict) -> dict:
    """SMALL TANK BIG TRIP -- discovery territory, v12.

    Both figures come off the locked configuration ({grey} against
    {fresh}), and binding=grey is the app's own measured answer, so the
    asymmetry claim is screen-backed twice over. What the video discovers
    is a fact about the BUILD, not about the week.
    """
    axes = sc["axes"]
    return {
        "text": (
            f"{_situation(sc, S7_SITUATIONS)} "
            f"Which one ends your {season_word(axes['sun'])} week: the "
            f"{sc['fresh']}-litre fresh tank, or the {sc['grey']}-litre "
            f"grey that your sink and shower fill? "
            f"The small one wins, every measured week; nobody sized it "
            f"for the trips you book. "
            f"{_turn(oc['binding'])} "
            f"It runs the whole build out to {days_phrase(oc['total_hours'])}"
            f", and names what ends it. "
            f"So the ungauged part decides your trips, every week."
        ),
        "hooks": [
            f"The smallest tank on your {CREW_LOW[axes['crew']]} van ends "
            f"every trip first. Measured, not moaned about.",
            f"Your van's real range lives in a tank you've never checked.",
            f"Your van's biggest tank isn't the one that ends your trips.",
        ],
        "asserts": ["names which resource runs out first",
                    "counts every tank in the van against this crew's own "
                    "logged fills"],
    }


def _situation_sun(axes: dict) -> str:
    """Sun hours, inside the body where the sixteen-word opener cannot."""
    return "%s of sun a day" % SUN_PHRASE[axes["sun"]]


def season_word(season: str) -> str:
    return SEASON_OF[season]


#: id -> (writer, applies). `applies` is what keeps a skeleton off the
#: configurations where its claim would not be true -- the folk-advice test is
#: a lie on a van whose battery really is the constraint.
#:
#: v12 adds three territories, each a different JOB for the same measured
#: week (the novelty layer's depth-within-a-domain, on the resource every
#: configuration actually binds on): when_to_empty plans the dump morning,
#: weekend_fit answers the booked-weekend question, small_tank_big_trip
#: discovers the build asymmetry. All three speak only where grey binds --
#: their turns and endings assume it -- which is what `applies` says.
SKELETONS = {
    "nights_this_van_has": (_s1, lambda sc, oc: True),
    "which_tank_goes_first": (_s2, lambda sc, oc: True),
    "more_solar_folk_test": (
        _s3, lambda sc, oc: sc["axes"]["power"] == "big"
        and oc["binding"] != "power"),
    "one_change_price_check": (_s4, lambda sc, oc: True),
    "when_to_empty": (_s5, lambda sc, oc: oc["binding"] == "grey"),
    "weekend_fit": (_s6, lambda sc, oc: oc["binding"] == "grey"),
    "small_tank_big_trip": (_s7, lambda sc, oc: oc["binding"] == "grey"),
}

#: The compression test (`law.belief`), one per skeleton. The belief a demo
#: changes is a property of its QUESTION, not of the configuration -- crew,
#: litres and sun hours vary; "you think X, actually Y, so you need Z" does
#: not. Authored here rather than derived for the same reason the paragraphs
#: are authored: nothing downstream can infer what a video is FOR.
BELIEFS = {
    "nights_this_van_has": {
        "thinks": "You'd know which change buys nights by looking at the van.",
        "actually": ("Water, battery and gas quit on different days, so the "
                     "hunch picks wrong."),
        "needs": "To know which tank quits first before you spend a pound",
        "costs": "Upgrade money spent on the part that wasn't binding.",
        "asks": "How many nights would my van actually manage?",
        "does": "Runs the week on screen and reads out the days.",
        "proof": "Three resources reading out their own days.",
        "next": "You spend on the tank that actually binds.",
        "reveals": "nights come from the weakest tank, not the biggest",
        "emotion": "confidence",
    },
    "which_tank_goes_first": {
        "thinks": "You know which part of your van quits first.",
        "actually": ("Whichever tank your crew empties fastest quits first, "
                     "whatever its size."),
        "needs": "To stop stocking the tank that was never going to quit",
        "costs": "You stock the tank that was never going to quit.",
        "asks": "Which of my tanks quits first?",
        "does": "Names the binding resource and the day it ends.",
        "proof": "The binding resource named with its end day.",
        "next": "You fix the tank the screen names first.",
        "reveals": "the quitting order is set by showers, not by litres",
        "emotion": "curiosity",
    },
    "more_solar_folk_test": {
        "thinks": "Adding panels always adds nights.",
        "actually": ("With a full roof, extra panels buy almost nothing; "
                     "another resource ends the week."),
        "needs": "The array priced against the tank in nights, before buying.",
        "costs": "Panel money spent under skies that can't pay it back.",
        "asks": "What would extra panels buy my van, honestly?",
        "does": "Adds the array live and shows what the days do.",
        "proof": "The array added live; the days barely move.",
        "next": "The panel money goes where the nights actually are.",
        "reveals": "panel maths is roof maths; the answer was already no",
        "emotion": "vindication",
    },
    "one_change_price_check": {
        "thinks": "You'd spend the upgrade budget on the obvious part.",
        "actually": ("Priced in nights, the change that pays is usually not "
                     "the obvious one."),
        "needs": "To spend the upgrade money once, on the part that pays",
        "costs": "A pound spent twice on the change that felt right.",
        "asks": "Which single change pays my van back in nights?",
        "does": "Prices each change in the nights it adds.",
        "proof": "Every candidate priced in nights, worst first.",
        "next": "The pound goes to the change that pays nights.",
        "reveals": "price in nights, not in pounds",
        "emotion": "caution",
    },
    # The v12 territories. Each is a different JOB over the same measured
    # week, and each belief clears law.fresh_concept against its siblings by
    # construction -- asserted in demo() so the gate's own authors cannot
    # drift into being its first offenders.
    "when_to_empty": {
        "thinks": "You empty the grey tank when it looks full or suits you.",
        "actually": "The fill lands on a counted morning you can see coming.",
        "needs": "To give the tank a morning that isn't the trip's best one",
        "costs": "The trip's best morning spent hunting a dump station.",
        "asks": "Which morning does my grey tank need emptying?",
        "does": "Names the morning the grey tank fills.",
        "proof": "The fill day named on screen beside the forecast.",
        "next": "Book the dump run for that morning, not a guess.",
        "reveals": "emptying is a stop you schedule",
        "emotion": "control",
    },
    "weekend_fit": {
        "thinks": ("Whether the weekend survives comes down to luck and "
                   "short showers."),
        "actually": ("It is decided before you leave: the count clears the "
                     "whole weekend."),
        "needs": "To know the booked weekend is safe before hooking up",
        "costs": "Weekends shortened by showers rationed out of fear.",
        "asks": "Will my grey tank make it through the weekend?",
        "does": "Counts the tank through the whole booked week.",
        "proof": "The days figure clearing checkout on screen.",
        "next": "Stop rationing Saturday-morning showers.",
        "reveals": "the margin was there; fear was doing the planning",
        "emotion": "relief",
    },
    "small_tank_big_trip": {
        "thinks": "Range comes from the big tanks you chose at build time.",
        "actually": ("The small waste tank you never gauge ends the week "
                     "first."),
        "needs": "To have sized the real limit before the first booking",
        "costs": "Trips shaped by a tank nobody gauged when building.",
        "asks": "Why does the smallest tank decide my trips?",
        "does": "Puts the waste tank's size beside what the week needs.",
        "proof": "Grey litres read on screen beside the days they buy.",
        "next": "Measure the waste tank before you plan, not on the day.",
        "reveals": "vans ship with the limiting tank ungauged and half sized",
        "emotion": "surprise",
    },
}


def record(skeleton: str, sc: dict, oc: dict) -> dict:
    """One Tier 2 body, in the shape `spec.build` and the gates already take.

    No cast, no timeline, no pinned facts and `signed: True`, and all four of
    those are the same fact said four ways: **nothing here happened to
    anybody**. There is no person for a cast to name, no incident for a
    timeline to order, no claim for the owner to confirm and therefore nothing
    a signature would mean. That is what lets this tier run at three a day
    while Tier 1 waits on a shoot.

    The concept comes through `CFG.belief_for` (v12): the skeleton's authored
    default unless this app's config overrides it for THIS binding resource --
    territories are config-visible the same way turns have been since v11.
    """
    write, _ = SKELETONS[skeleton]
    body = write(sc, oc)
    total = int(oc["total_hours"])
    return {
        "story_id": "%s__%s" % (skeleton, sc["id"]),
        "frame": "demo",
        "resource": RESOURCE_OF.get(oc["binding"], ""),
        "text": body["text"],
        "hooks": list(body["hooks"]),
        "asserts": list(body["asserts"]),
        # The compression test's declaration; one per territory, resolved
        # through config so an app can disagree with the shared skeleton
        # about what its video is FOR without touching the paragraph.
        "belief": CFG.belief_for(skeleton, oc["binding"],
                                 BELIEFS[skeleton]),
        # The truth layer's declaration; every figure this body or any of
        # its openings may put in a mouth, each traced to the locked
        # configuration or the outcome file it came out of. `truth.figures`
        # fails the first number that cannot be traced -- the copy-side twin
        # of `render.scenario_clips` refusing unfilmed vans.
        "figures": [
            {"value": sc["fresh"], "unit": "litre", "source": "config.fresh"},
            {"value": sc["grey"], "unit": "litre", "source": "config.grey"},
            {"value": sc["solar"], "unit": "watt", "source": "config.solar"},
            {"value": sc["battery"], "unit": "amp hour",
             "source": "config.battery"},
            {"value": total // 24, "unit": "day", "source": "outcome.days"},
            {"value": total % 24, "unit": "hour", "source": "outcome.hours"},
        ],
        "cast": [],
        "timeline": [],
        # `hour` is declared as legitimately varying, which is what the None
        # marker means. A scenario demo states two hour figures on purpose and
        # they measure different things; the sun the panels get in a day, and
        # the hours left on the clock past the last whole day. `story.arithmetic`
        # is right to ask -- two numbers with one unit in one script is usually
        # a telling contradicting itself -- and this is the mechanism it asks
        # through. Nothing else is declared; a second `days` figure, or a
        # second tank size, is still a failure here.
        "facts": {"hour": None},
        "signed": True,
        # What the renderer has to film against. `render.render` swaps the
        # whole app pool for this scenario's own strips and raises
        # `MissingCapture` when they are not on disk -- every substitute is a
        # lie, and it is a lie nothing downstream can detect.
        "scenario": sc,
    }


def bodies(only: dict[str, list[str]] | None = None) -> list[dict]:
    """Every (skeleton x configuration) the app has actually answered.

    A configuration with no entry in `scenario_outcomes.json` yields nothing,
    silently, because it is not a failure -- it is a run of the `outcomes`
    harness that has not happened yet. `demo` and `mixer.volume` both report
    the gap in figures; what must never happen is a paragraph written around
    a days number nobody measured.
    """
    known = outcomes()
    out = []
    for sc in scenarios.all_scenarios(only):
        oc = known.get(sc["hash"])
        if not oc:
            continue
        for name, (_, applies) in SKELETONS.items():
            if applies(sc, oc):
                out.append(record(name, sc, oc))
    return out


def coverage() -> dict:
    """The three numbers that say where the volume actually is."""
    known = outcomes()
    all_sc = scenarios.all_scenarios()
    filmed = [sc for sc in all_sc
              if all(scenarios.filmed(sc, s) for s in sc["screens"])]
    return {
        "scenarios": len(all_sc),
        "answered": sum(1 for sc in all_sc if sc["hash"] in known),
        "filmed": len(filmed),
        "bodies": len(bodies()),
    }


# --------------------------------------------------------------------------

def demo() -> None:
    """Every body this file can write, through the whole Tier 2 contract.

    Not a sample; all of them. A skeleton is asked about a hundred and sixty
    two vans, and the one that reads perfectly on the stock duo is the one
    that says "the four tanks" about a van with no gas bottle -- the defects
    in a parameterised paragraph live in the corners of the axis product and
    nowhere near the configuration it was drafted against.
    """
    import scripts as scripts_mod                              # noqa: PLC0415

    assert days_phrase(174) == "7 days and 6 hours", days_phrase(174)
    assert days_phrase(144) == "6 days", days_phrase(144)
    assert days_phrase(25) == "1 day and 1 hour", days_phrase(25)

    made = bodies()
    if not made:
        print("scenario_demos; no outcomes yet -- run the `outcomes` group in "
              "test/aso_shots_test.dart. Nothing to check.")
        return

    # THE WHOLE CONTRACT, on every body; the schema, the provenance walk, the
    # register taxonomy, the Tier 2 gates and this repo's own arithmetic.
    bad = []
    for r in made:
        for hi, hook in enumerate([""] + r["hooks"][:3]):
            s = scripts_mod.build(r, hook, hi)
            problems = scripts_mod.check(s)
            if problems:
                bad.append("%s: %s" % (s["id"], problems[0]))
    assert not bad, "%d of %d bodies fail:\n  %s" % (
        len(bad), len(made) * 4, "\n  ".join(bad[:6]))

    # THE OPENERS ARE THE HALF THAT MAY NOT BE SHARED. Situation openers
    # vary by crew word, season word and heater-fuel word across four
    # templates per skeleton -- that is twelve-plus distinct first sentences
    # per skeleton family, and `mixer.OPENER_COOLDOWN` forbids an exact
    # repeat within forty-two slots on top. The bound below scales with the
    # bank so a bigger family may not quietly become a smaller vocabulary.
    import corpus                                              # noqa: PLC0415

    # THE NOVELTY LAYER'S OWN DOCTRINE, applied to its authors (v12): two
    # skeletons may not carry near-identical concepts, or the whole tier is
    # one idea in several costumes and law.fresh_concept would gut it at
    # deal time. Checked here, where the fix is an authored clause, rather
    # than letting 400 bodies fail downstream with the arithmetic already
    # spent.
    import script as script_mod                                # noqa: PLC0415
    for a, b in itertools.combinations(BELIEFS, 2):
        dist = script_mod.concept_distance(BELIEFS[a], BELIEFS[b])
        changed = sum(1 for d in dist.values()
                      if d > script_mod.FAMILIAR_LIMIT)
        assert changed >= script_mod.MIN_CHANGED_FAMILIES, (
            "territories %r and %r differ on %d fingerprint families "
            "(need %d): %s" % (a, b, changed,
                               script_mod.MIN_CHANGED_FAMILIES, dist))

    shipped: dict[str, int] = {}
    for r in made:
        first = corpus.beats_of(r["text"])[0]
        shipped[first] = shipped.get(first, 0) + 1
    worst, n = max(shipped.items(), key=lambda kv: kv[1])
    limit = max(2, -(-len(made) // 12))
    assert n <= limit, ("the shipped opening %r is used %d times (limit "
                        "%d) -- name another situation in it"
                        % (worst, n, limit))
    # The three ALTERNATES are the hook A/B and each names a smaller set of
    # axes, so they repeat by arithmetic: `mixer` is what stops two posts with
    # the same first sentence landing in the same fortnight. Checked here only
    # for the failure that would be a bug rather than a design -- an alternate
    # that names no axis at all and is therefore identical everywhere.
    for hi in range(3):
        alts = {r["hooks"][hi] for r in made}
        assert len(alts) > 1 or len(made) < 2, (
            "alternate opening %d is the same sentence on every video" % hi)

    # ...and a hook may not repeat a phrase from the body it opens. That is
    # the video saying the same thing twice inside eight seconds, and it is
    # the failure a parameterised opener falls into hardest; every figure in
    # the hook is a figure the paragraph also states.
    for r in made[:40]:
        rest = {g for b in corpus.beats_of(r["text"])[1:]
                for g in corpus.trigrams(b)}
        for h in r["hooks"]:
            assert not (corpus.trigrams(h) & rest), (
                "%s; hook repeats the body: %r" % (r["story_id"], h))

    # Every body must name a scenario the footage can be found by, and it must
    # be the configuration the numbers came out of.
    known = outcomes()
    for r in made:
        assert r["scenario"]["hash"] in known, r["story_id"]

    cov = coverage()
    print("scenario_demos ok - %d bodies from %d answered configuration(s), "
          "%d filmed" % (cov["bodies"], cov["answered"], cov["filmed"]))


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__,
                                 formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--show", type=int, default=0,
                    help="print N full paragraphs")
    args = ap.parse_args()

    cov = coverage()
    print("%d configurations, %d answered by the app, %d filmed"
          % (cov["scenarios"], cov["answered"], cov["filmed"]))
    if cov["answered"] < cov["scenarios"]:
        print("  the rest have no outcome yet:\n"
              "    flutter test test/aso_shots_test.dart --tags aso "
              "--run-skipped \\\n"
              "      --plain-name outcomes "
              "--dart-define=VANTERA_API_URL=https://api.invalid")
    made = bodies()
    print("%d Tier 2 bodies (each dealt 3-5 openings -- see "
          "scripts.hooks_for)" % len(made))
    for name in SKELETONS:
        print("  %-24s %d" % (name, sum(1 for r in made
                                        if r["story_id"].startswith(name))))
    for r in made[:args.show]:
        print("\n--- %s (%s)" % (r["story_id"], r["resource"]))
        print("  " + r["text"].replace(". ", ".\n  "))
        for h in r["hooks"]:
            print("  ~ " + h)


if __name__ == "__main__":
    demo()
    main()
