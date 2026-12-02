"""The stories. Everything a video says is written here, by hand, as prose.

**This file is the product.** Every previous version of it derived copy from
somewhere -- the app's own ARB strings, a pain fragment, a claim pool, an
offer list -- and then asked a gate whether the result made sense. It never
did, and it could not have: a sentence drawn from one pool and a sentence
drawn from another were written for different videos, so nothing followed
from anything. The audited bank said "Day three. Full battery. Driving home
anyway." and then "The one place you needed the map, the phone had no
signal." Two topics, no connective, no story.

So the unit is no longer a fragment. It is a **telling**: one paragraph,
written start to finish, spoken by one person. Sentence N+1 follows sentence
N because a human wrote it after sentence N. That is the entire coherence
mechanism, and it is the only one that works. `beats_of` splits the
paragraph for the renderer; nothing ever assembles one.

**The register** is a van owner talking, not a brand announcing. Past tense,
first person, contractions, the occasional run-on. The shape is always the
same six moves:

    the moment, in a van  ->  the resource that did it, named
      ->  how it works and why nothing warned you  ->  the cost in nights
      ->  so I built Vantera.  ->  what it counts, and the days it gives back

**Every noun stays on the table.** Sentence one contains the word `van`,
every resource is named every time (water, battery, gas, the grey tank --
glossed in the same breath the first time), every quantity is a day or a
night or a litre, and the words that dodge a noun are banned outright: see
[abstraction_fault]. The previous corpus passed every gate in this file while
saying "I didn't know how long I had" and "so I built it to do the sum",
which are sentences about nothing. If a line survives having its nouns
deleted, it was never concrete enough to ship.

The app is the *resolution of a story*, never its subject. It is named once,
second or third from last, in a sentence of its own -- "So I built Vantera."
-- and the outcome follows in the next sentence, with its nouns. Naming it
earlier marks the video as an advert and the thumb moves. Nothing in a body
mentions price, a trial, or the store: that is the end card's whole job, and
saying it twice is what made the last bank read like documentation.

**Frames** are how one story becomes several videos. A frame is not a beat
swap -- swapping beats is what the old engine did. A frame rewrites every
connective in the paragraph, because the connectives *are* the frame.

Run:  python tool/reels/corpus.py
"""

from __future__ import annotations

import re
from collections import Counter
from functools import lru_cache

from common import WORDMARK
import register_gate
from register_gate import CFG as REGISTER_CFG, check_telling

# --------------------------------------------------------------------------
# Saying it out loud
# --------------------------------------------------------------------------
#
# What is written on screen and what a voice should say are not the same
# string. Kokoro phonemises through espeak, and espeak reads "6d 0h" as
# "six DEE zero AITCH" and "7 L/day" as "seven ELL SLASH day".
#
# Stories are written in words rather than in units, so most of these rarely
# fire now. They stay because the failure mode is silent and ugly: the day a
# telling says "150 L" the voice spells it out, and nothing downstream is
# listening.
SPOKEN_RULES: list[tuple[re.Pattern, str]] = [
    (re.compile(r"\b1\s*d\b(?!\w)"), "1 day"),
    (re.compile(r"\b(\d+)\s*d\b(?!\w)"), r"\1 days"),
    (re.compile(r"\b1\s*h\b(?!\w)"), "1 hour"),
    (re.compile(r"\b(\d+)\s*h\b(?!\w)"), r"\1 hours"),
    (re.compile(r"(\d+ days?) (\d+ hours?)"), r"\1 and \2"),
    (re.compile(r"\bL\s*/\s*day\b", re.I), "litres a day"),
    (re.compile(r"\b(\d+(?:\.\d+)?)\s*L\b"), r"\1 litres"),
    (re.compile(r"\b(\d+(?:\.\d+)?)\s*Ah\b"), r"\1 amp hours"),
    (re.compile(r"\b(\d+(?:\.\d+)?)\s*W\b"), r"\1 watts"),
    # The hedge that vanished: "~50%" spoken as "50%" is a different promise.
    (re.compile(r"~\s*(\d)"), r"about \1"),
    # An em dash is a pause in speech, not a word. Without this the voice
    # runs the two halves of a sentence together.
    (re.compile(r"\s*â€”\s*"), ", "),
    (re.compile(r"\s*Â·\s*"), ", "),
    (re.compile(r"[Â©Â§Â®â„¢|]"), ""),
    (re.compile(r"\s{2,}"), " "),
]


@lru_cache(maxsize=4096)
def speakable(text: str) -> str:
    """The spoken form of a written string. Identical when nothing applies."""
    out = text
    for pattern, replacement in SPOKEN_RULES:
        out = pattern.sub(replacement, out)
    return out.strip()


# --------------------------------------------------------------------------
# Paragraph -> beats
# --------------------------------------------------------------------------
#
# This lives in `../../../register/cutter.py` now, along with the visual
# assignment `scripts.visual_of` used to own. It was written here first and
# the other two apps did not have it - they were still emitting a beat table
# and calling the spoken line a view of the frame text, which is the failure
# this file's docstring is about - so it went up rather than sideways.
#
# It went up UNCHANGED, and there is a golden test for exactly that: cut every
# one of the 57 tellings both ways and the beats have to be identical. What
# the shared version adds is `register.sentences` in place of the local split,
# which guards the abbreviation ("Four a.m.") and the decimal inside a
# sentence that this one cut in half.

from cutter import SPLIT_WORDS, cut as beats_of                # noqa: E402,F401
from register import sentences                                 # noqa: E402,F401


# --------------------------------------------------------------------------
# The three text rules that survived
# --------------------------------------------------------------------------
#
# Coherence is authored now, so almost every gate the old engine ran is gone.
# These are what authoring cannot catch on its own.

STOP = frozenset(
    """a an and are as at be been but by can could did do does for from get got had has
    have how i if in into is it its just like made make me more most my no not of off on
    once one only or our out over own same so some such than that the their them then
    there these they this those to too under until up us use very was way we were what
    when where which while who why will with without you your yours""".split()
)

# --------------------------------------------------------------------------
# The anti-abstraction law
# --------------------------------------------------------------------------
#
# This replaced the jargon blocklist, and the swap is the point. The old rule
# banned product words ("your number", "the verdict", "estimate"), so the
# copy learned to write *around* its nouns and produced videos about nothing:
# "I didn't know how long I had", "so I built it to do the sum", "now I have
# the answer". Every one of those passed a jargon gate and none of them is a
# sentence anybody could draw.
#
# So the ban moved. Naming things is now required and dodging them is the
# fault: a resource is water, battery, gas or the grey tank, a quantity is a
# day or a night or a litre, and a sentence that survives having its nouns
# deleted was never concrete enough to ship.
ABSTRACT = re.compile(
    r"\b(thing|things|stuff|anything|something|resources?|levels?|usage)\b",
    re.I)

# Second class: a noun that is fine WITH its referent and empty without it.
# "the sum" is only a sentence if the sum is of something; "one number" is
# only a sentence if the number is of days. So these are legal exactly when
# the same sentence also names a resource or a quantity.
VAGUE = re.compile(r"\b(the|a|one|that|its) (maths|math|sum|answer|number)\b", re.I)

CONCRETE = re.compile(
    r"\b(water|tanks?|batter(y|ies)|power|solar|panels?|gas|bottles?|"
    r"propane|litres?|showers?|days?|nights?|weeks?|hours?|amp hours?|"
    r"grey|fresh|heater|fridge|kettle)\b", re.I)


def abstraction_fault(sentence: str) -> str:
    """Why this sentence dodges its nouns. Empty when it doesn't."""
    m = ABSTRACT.search(sentence)
    if m:
        return f"abstraction {m.group(0)!r}"
    m = VAGUE.search(sentence)
    if m and not CONCRETE.search(sentence):
        return f"abstraction {m.group(0)!r} with nothing it is of"
    return ""

# --------------------------------------------------------------------------
# The turn: the sentence that names the app
# --------------------------------------------------------------------------
#
# In an ANECDOTAL frame it has to say **I built this**. "So Vantera counts it
# for you" describes a product that already existed and that the narrator
# found; "so I built Vantera" is the only sentence in the video that makes
# the story a founder story, and the founder story is the one thing a
# competitor cannot copy.
#
# This was measured, not assumed: the first cut of STORIES had 7 of 50
# tellings claiming authorship. The other 43 read as an ad with an anecdote
# glued to the front, which is precisely the register the whole rewrite was
# supposed to leave behind.
#
# **But it is a rule about anecdote, not about copy, and applying it to every
# frame was capping the bank.** `you` and `demo` are the frames that need no
# lived experience -- nothing in them happened to anybody, so they are the
# pool that can grow without waiting for somebody to have had the trip. They
# have their own natural turn ("There's an app that does exactly this",
# "This is the screen that answers it") and forcing "I built" into a
# second-person telling either makes it a founder story wearing a "you" hat
# or blocks the telling from existing at all. So authorship is required
# where a person is claiming something happened to them, and elsewhere the
# turn has only to name the app and hand off to the outcome.
ANECDOTAL = ("founder", "consequence")

BUILDER = re.compile(
    r"\bI (built|made|wrote|put together|ended up building|started building)\b", re.I)

# Still banned in EVERY frame: "got Vantera to count it" parses as
# *commissioned* or *persuaded*, so it implies somebody else's app that the
# narrator went and acquired -- which is a weaker claim than either the
# founder turn or the plain "there is an app for this" one.
COMMISSIONED = re.compile(r"\b(got|get|had|asked)\s+\w{0,12}\s?" + WORDMARK, re.I)

# --------------------------------------------------------------------------
# Domain vocabulary that needs its own explanation
# --------------------------------------------------------------------------
#
# Not product jargon -- van jargon. A cold viewer does not know that grey
# tanks get emptied at stations, so "the dump run" arrives as a definite noun
# phrase with no referent. That is the same failure the cold-open rule gates
# in sentence one, appearing in a late beat where nothing was looking.
#
# The rule: use the term and the SENTENCE THAT FIRST USES IT must contain a
# plain word that explains it -- "the grey tank, the one the sink and shower
# drain into", in that breath. Telling-wide was not enough: a gloss four
# sentences later arrives long after the viewer decided they were not the
# audience, and an opening swap can move it further still.
NEEDS_GLOSS: dict[str, tuple[str, ...]] = {
    "dump run": ("empty", "emptying", "emptied", "waste"),
    "dump station": ("empty", "emptying", "emptied", "waste"),
    "grey water": ("sink", "shower", "wash", "waste", "drain"),
    "grey tank": ("sink", "shower", "wash", "waste", "drain"),
    "shore power": ("plug", "mains", "hookup"),
    "boondocking": ("park", "camp"),
    "amp hour": ("battery", "power"),
}

# The body never mentions price, a trial, or the store. That is the end
# card's entire job; the audited bank said it in both places and the second
# one turned a story into an advert.
STORE_TERMS = re.compile(
    r"\bfree trial|subscription|subscribe|cancel any ?time|no charge|"
    r"app ?store|download|install|in settings|per month|paywall|"
    r"link in bio\b", re.I)

# --------------------------------------------------------------------------
# The cold open
# --------------------------------------------------------------------------
#
# Sentence one is judged by somebody with zero context, mid-scroll, in about
# a second. It has to put them somewhere before it tells them anything: a
# concrete noun they already own, plus something at stake or a quantity.
# "POV: you know exactly how long you've got" has the change and neither of
# the other two, which is why the audited bank was illegible cold.
#
# These live here rather than in `scripts` because they are rules about
# *copy*, and copy is edited in this file -- a hook that cannot stand alone
# should fail where somebody just wrote it, not two modules downstream.

# **The word `van`, in sentence one, always.** This replaced a forty-noun
# `WORLD` list that any of "tanks", "weather", "phones" or "spots" satisfied
# -- so an opening cleared the gate while a cold viewer still could not tell
# what world the video was set in by the end of the first sentence. It is
# also the search term the video rides and what the right viewer
# self-selects on, and neither of those survives a synonym.
VAN = re.compile(r"\b(vans?|van's|vanlife|campervans?|motorhomes?)\b", re.I)

QUANT = re.compile(
    r"\d|\b(one|two|three|four|five|six|seven|eight|nine|ten|eleven|twelve|"
    r"twenty|thirty|forty|fifty|sixty|hundred|thousand|zero|half|quarter|"
    r"days?|weekends?|weeks?|nights?|hours?|minutes?|months?|years?|grand|"
    r"first|second|third|february|march|july|august|december|sunday|monday|"
    r"tuesday|wednesday|thursday|friday|overnight|month|forty)\b", re.I)

# Something has to be *at issue* in the first sentence. That is not only
# damage -- a negation, a contradiction or an absolute ("nobody", "every",
# "not") makes a sentence contested, and a contested sentence is one a
# stranger stays for. A neutral statement of fact is what they scroll past.
STAKES = re.compile(
    r"\b(end(s|ed|ing)?|dead|die[sd]?|wrong|home|ran out|runs? out|never|"
    r"lost|lose|losing|wasted|late|early|empty|flat|cut|kill(s|ed)?|"
    r"broke|packing|packed|argument|guess(ing|ed|es)?|problem|mistake|"
    r"costs?|eats?|ate|surprise|useless|grim|stuck|blame[sd]?|dodged|drove|"
    r"beat|sent|sends|rubbish|miserable|innocent|paperweight|brick|"
    r"nothing|none|drains?|draining|undoes|pays|dies|"
    # negation and contradiction -- the sentence is contested
    r"no|not|nobody|nowhere|isn't|aren't|wasn't|weren't|doesn't|don't|"
    r"didn't|won't|can't|couldn't|wouldn't|hasn't|haven't|neither|nor|"
    r"everyone|everybody|every|only|worst|wrongly|instead|without|"
    r"bragged|admit|ignore[sd]?)\b", re.I)

# Deixis points at context a cold viewer does not have. Sentence one only --
# inside a paragraph, pointing back is exactly what a sentence should do.
DEICTIC0 = re.compile(r"^(it|its|they|them|there|this|that|these|those)\b", re.I)


# A sentence that opens on one of these is explicitly continuing the last
# one. Discourse connectives and negations only -- deliberately NOT
# elaboration markers like "every" or a bare number, which would let any two
# sentences on earth read as linked and turn this gate into a comment.
CONNECTIVE = re.compile(
    r"^(so|and|but|then|because|that|this|it|its|they|now|which|nothing|"
    r"nobody|never|not|no|just|only|instead|meanwhile|same|either|neither|"
    r"turns out|except|until|after|by the time|half|most)\b",
    re.I)

# Pronouns that point BACK at the sentence before. In continuous prose that
# is correct and expected -- the old engine banned it outright, which is a
# large part of why its output read as a list of statements rather than as a
# paragraph.
BACKREF = re.compile(
    r"\b(it|its|that|this|they|them|their|those|these|there|then|mine|ours|"
    r"yours|theirs|one|ones|each|both|other|others|another|same|here)\b", re.I)


def _stem(word: str) -> str:
    """Crude plural/third-person fold: tanks->tank, says->say, apps->app.

    ponytail: one rstrip, not a stemmer. Exact matching missed "my partner
    says" against "I say", and "days" against "day" -- pairs no reader would
    question. `ss` is excluded so "less" does not become "les". The ceiling
    is that it will not fold "ran"/"run" or "left"/"leave"; the upgrade path
    is a real stemmer, and it is not worth a dependency until copy the owner
    wrote gets rejected for a word it plainly repeats.
    """
    if len(word) > 3 and word.endswith("s") and not word.endswith("ss"):
        return word[:-1]
    return word


def trigrams(text: str) -> set[tuple[str, str, str]]:
    """Content-word 3-grams. They are what the repetition checks compare."""
    w = [x for x in re.findall(r"[a-z']+", text.lower()) if x not in STOP]
    return {tuple(w[i:i + 3]) for i in range(len(w) - 2)}


def content_words(text: str) -> set[str]:
    return {_stem(w) for w in re.findall(r"[a-z']+", text.lower())
            if w not in STOP and len(w) > 2}


def linked(a: str, b: str) -> bool:
    """Does sentence [b] follow sentence [a]?

    One of three ways: it opens on a connective, it points back with a
    pronoun, or the two share a content word. Inside an authored paragraph
    this is true by construction -- its real job is the alternate openings,
    which are the one place anything is still recombined: a hook written for
    a different second sentence fails here, in the file you just edited,
    rather than in a rendered video.

    ponytail: two closed word lists and a set intersection, not a parser. The
    ceiling is that a sentence like "It rained." links to anything, so this
    proves nothing about quality -- it catches the specific, mechanical
    failure of a beat that belongs to another story. Taste stays the author's
    job, which is the entire point of the rewrite.
    """
    b = b.strip()
    if WORDMARK in b:
        # The turn follows anything by design -- the name lands once and
        # shares no vocabulary with the sentence before it, which is exactly
        # why register.check_dangle exempts it. Demanding a link here measured
        # the format, not the copy: every `you`/`demo` telling failed on the
        # same pair into "Vantera tells you the days you've got left."
        return True
    return bool(CONNECTIVE.match(b) or BACKREF.search(b) or (content_words(a) & content_words(b)))


# --------------------------------------------------------------------------
# Frames
# --------------------------------------------------------------------------
#
# A writing brief, not a transform. There is no code that turns a founder
# telling into a direct-address one, because there cannot be: rewriting the
# connective tissue *is* the frame. The id is a dict key, a manifest column,
# and this comment.

FRAMES: dict[str, str] = {
    "founder": "I hit this, I got tired of it, so I built the app, and I tell it in the past tense.",
    "you": "You already know this feeling, so I describe it to you and nothing happened to me.",
    "consequence": "I open at the bad ending and then I backfill the cause that got me there.",
    "demo": "You watch the screen answer the question, and I narrate what it is doing as it does it.",
}

# --------------------------------------------------------------------------
# The stories
# --------------------------------------------------------------------------
#
# `text` is the telling, written to be spoken start to finish. `hooks` are
# alternate FIRST SENTENCES -- each one has to hand off to the telling's
# second sentence unchanged, which `demo` checks with [linked]. That is what
# keeps the hook A/B (four openings sharing one body render) from
# reintroducing the incoherence this rewrite removed.
#
# `resource` feeds hashtags and the b-roll class. `asserts` names the real
# capability the telling leans on, so a claim can still be walked back to the
# thing that makes it true without the copy being lifted from the app.
#
# **Sign-off is NOT in this file.** It used to be `draft: True` next to the
# paragraph, which is the model marking its own homework: whoever wrote the
# story also wrote down whether anybody had confirmed it. It lives in
# `content/owner/vantera/stories.json` now -- the owner's file, in git -- and
# `stories()` reads it from there along with the cast, the timeline and the
# pinned numbers. `batch build` refuses unsigned anecdotes without
# `--unsigned`: the whole value of a first-person story is that it happened,
# and a foundry that ships invented ones is worth less than no foundry.

STORIES: list[dict] = [
    {
        "story_id": "battery_full_water_empty",
        "resource": "fresh", "asserts": ["names which resource ends the trip", "learned use rates"],
        # The compression test (`law.belief`): you think X, actually Y,
        # so you need Z. One changed belief per video, declared before prose.
        "belief": {
            "thinks": "Power is what ends a van trip early.",
            "actually": "Two of us showering emptied the fresh tank with the battery still full.",
            "needs": "A day count that learns what each shower costs.",
            "costs": "Two nights off a trip nobody saw coming.",
            "asks": "How many days would my water actually last?",
            "does": "Counts water and power into one days-left number.",
            "proof": "The days number falling as showers get logged.",
            "next": "You plan the extra night off the count, not a guess.",
            "reveals": "water was the clock, not power",
            "emotion": "surprise",
        },
        "tellings": {
            "founder": {
                "text": (
                    "I drove the van home on day three, battery still full. "
                    "Not the power; we'd emptied the fresh-water tank. "
                    "With two of us showering, we went through about forty litres of water a day. "
                    "I never measured the tank, and it cost us four nights last summer. "
                    "My plan said Saturday; the tank ran out on Wednesday. "
                    f"So I built {WORDMARK}. "
                    "It learns how much water my showers actually use. "
                    "So the next trip, I knew by Tuesday that Saturday was real."
                ),
                "hooks": [
                    "The trip that sent my van home early ended on day three.",
                    "My van battery has never once been what sends me home.",
                    "Day three, and my van went home with the battery still full.",
                ],
            },
            "you": {
                "text": (
                    "You planned to keep the van parked till Saturday, but you packed up early. "
                    "It wasn't the power; the fresh water ran out on Wednesday with the battery still nearly full. "
                    "Two of you were showering all week, and you'd never worked out how fast that water goes. "
                    f"{WORDMARK} works out how many days your water will last. "
                    "It learns how much water your showers actually use, and keeps counting as you log showers. "
                    "So the next trip you know by Tuesday whether Saturday is real."
                ),
                "hooks": [
                    "Your van's water tank sends you home, not your battery.",
                    "You've packed the van up early over water you never measured.",
                    "The tank that ends your van trip is almost never the battery.",
                    "Your van's battery is fine and the trip still ends on Thursday.",
                ],
            },
        },
    },
    {
        "story_id": "grey_tank_packed_me_up",
        "resource": "grey", # "night two" is when this trip ended; "four nights" is what the tank
        # has cost across the year. Two different counts, both true.
        "facts": {"night": None},
        "asserts": ["lands the date the grey tank fills while you can still choose",
                    "ranks dump stops by detour"],
        # The compression test (`law.belief`): you think X, actually Y,
        # so you need Z. One changed belief per video, declared before prose.
        "belief": {
            "thinks": "The battery decides when the trip is over.",
            "actually": "The ungauged grey tank my sink and shower fill had me leaving night two.",
            "needs": "To know how many nights the sinks still buy you",
            "costs": "Trips ended on night two, all summer.",
            "asks": "Would my sink tank send me home early too?",
            "does": "Counts the grey tank and names the morning it fills.",
            "proof": "The screen naming grey as what ends the trip.",
            "next": "You empty it on a morning you chose.",
            "reveals": "the tank that ends the trip fills up, not down",
            "emotion": "dread",
        },
        "tellings": {
            "consequence": {
                "text": (
                    "Best spot I ever parked the van, and on night two I left. "
                    "It wasn't the battery, and it wasn't the fresh water either. "
                    "It was the grey tank, the one the sink and shower drain into. "
                    "Every wash fills it, and that tank cost me four nights this year. "
                    f"So I built {WORDMARK}. "
                    "It counts the grey tank as well as the water and the power. "
                    "Now emptying it is a stop on the trip, not the end."
                ),
                "hooks": [
                    "I left the best van spot of the year over waste water.",
                    "The tank that ended my van trip is one I never filled.",
                    "I never once thought about the tank under my van sink until night two.",
                ],
            },
            "founder": {
                "text": (
                    "Everyone builds their van around the battery, and I did the same. "
                    "Then three years of trips taught me which tank actually sends me home. "
                    "It's the grey tank, the one your sink and shower drain into. "
                    "Nobody puts a gauge on it, and it has cost me nights every year. "
                    f"So I built {WORDMARK}. "
                    "It watches that tank fill with every wash and every washing up. "
                    "Now it names the day that tank fills, before I book a week."
                ),
                "hooks": [
                    "I built my van around the battery and lost three years to it.",
                    "I planned my whole van build around every tank except the one that fills itself.",
                    "Three years in the van and I'd built the wrong one.",
                ],
            },
            "demo": {
                "text": (
                    "Which tank fills fastest in your van, and what does it cost you? "
                    "It's the grey tank, the one your sink and shower drain into. "
                    "When it's full, the sinks stop draining. "
                    "And emptying it means the trip's best morning spent at a dump station. "
                    f"{WORDMARK} says when your sink-and-shower tank needs emptying. "
                    "It counts every wash and every washing-up, and gives you three clear days of warning. "
                    "So you empty it on a day you picked, before it wrecks any plan."
                ),
                "hooks": [
                    "What does the tank under your van cost you, in nights?",
                    "Which tank in your van ends the trip, and when does it fill?",
                    "How many days has the waste tank in your van got?",
                    "Which tank in your van fills without you ever putting water in it?",
                ],
            },
        },
    },
    {
        "story_id": "february_gas_bottle",
        "resource": "propane", "asserts": ["prices the gas bottle against the forecast for the week",
                    "runs seven days ahead of where the van is parked"],
        # The compression test (`law.belief`): you think X, actually Y,
        # so you need Z. One changed belief per video, declared before prose.
        "belief": {
            "thinks": "My gas bottle gives the same days all year.",
            "actually": "In February's cold week the heater drains that trusted bottle and costs two days.",
            "needs": "To know, before you pack, whether one bottle lasts the week",
            "costs": "Two February days gone to a bottle you trusted.",
            "asks": "How long would my gas last in a cold week?",
            "does": "Prices the gas bottle against the forecast before leaving.",
            "proof": "The bottle's days fall across a cold week.",
            "next": "You pack the second bottle when March calls for it.",
            "reveals": "the same bottle is two different tanks in august and february",
            "emotion": "dread",
        },
        "tellings": {
            "founder": {
                "text": (
                    "Every February my van loses two days to a gas bottle. "
                    "Not because the bottle is small, but because I never see it coming. "
                    "The heater runs all night in a cold week and drains it in days. "
                    "That's two days off every winter trip, always the same bottle. "
                    f"So I built {WORDMARK}. "
                    "It prices the gas bottle against the forecast for the week outside. "
                    "Now the bottle gets filled before I go, not on the drive home."
                ),
                "hooks": [
                    "A bottle that lasts my van a month in August lasts nine days.",
                    "Winter quietly takes two days off my van trips, every year.",
                    "I've never run my van out of gas in summer.",
                ],
            },
            "you": {
                "text": (
                    "Your van gas never let you down until the first properly cold week. "
                    "Then the heater runs all night and the bottle you trusted is gone. "
                    "Every guess you made assumed summer, and this week isn't summer. "
                    "And that's two nights off the trip, in the coldest week of it. "
                    f"{WORDMARK} works out how long your gas will last out there. "
                    "It reads the cold week you're actually parked in, not the one you planned for. "
                    "So you find out Tuesday instead of on the motorway."
                ),
                "hooks": [
                    "Your van gas bottle lasts a month in August, nine days in February.",
                    "Every winter rule you were given for the van was written in summer.",
                    "The first cold week is the one that ends your van trip.",
                    "The gas rule you were given for the van assumes it never gets cold.",
                ],
            },
            # The first `demo` telling in the corpus, and the frame that
            # exists to carry volume: it claims nobody's trip, so it needs no
            # sign-off, and its turn names the app without claiming
            # authorship. Present tense, narrating the screen.
            "demo": {
                "text": (
                    "How many days has your van's gas bottle got in a cold week? "
                    "That's nine days on a bottle that gives you thirty in August. "
                    "So the trusted bottle is empty and you're refilling in the rain. "
                    "And that refill costs two nights of the trip you booked. "
                    f"{WORDMARK} works out how long your gas will last out there. "
                    "It puts the empty day on screen while there's time to fill the bottle. "
                    "So you fill it before you leave, and the two nights stay in the trip."
                ),
                "hooks": [
                    "How many days is your van's gas bottle good for in February?",
                    "What does a cold week take off the gas bottle in your van?",
                    "Does your van's gas bottle last the same week in February?",
                    "What does a freezing night take out of your van's gas bottle?",
                ],
            },
        },
    },
    {
        "story_id": "solar_bought_nothing",
        "resource": "power", "asserts": ["lets you drag the panels bigger and watch the days move",
                    "works the solar out from the sky where the van is parked"],
        # The compression test (`law.belief`): you think X, actually Y,
        # so you need Z. One changed belief per video, declared before prose.
        "belief": {
            "thinks": "Going flat means buy more solar.",
            "actually": "Four hundred quid of panels bought nothing under the grey skies that beat me.",
            "needs": "To know what an upgrade buys before it costs again",
            "costs": "Four hundred quid spent on a fix that fixed nothing.",
            "asks": "How do I know an upgrade paid before I buy the next one?",
            "does": "Replays the week with any change before money goes.",
            "proof": "Extra panels added on screen buying almost nothing.",
            "next": "Your upgrade money goes to the tank that binds.",
            "reveals": "upgrades only pay when they touch the limiting resource",
            "emotion": "frustration",
        },
        "tellings": {
            "founder": {
                "text": (
                    "I kept going flat two days into every van trip. "
                    "Then I bought more solar, four hundred quid of it. "
                    "It bought me nothing, because the days that beat me were grey and wet. "
                    "Panels make almost no power under cloud, whatever size they are. "
                    f"So I built {WORDMARK}. "
                    "It lets me drag the panels bigger and watch what the days do. "
                    "That would have saved me the money and about a year of trips."
                ),
                "hooks": [
                    "More solar has never bought my van another night out.",
                    "Four hundred pounds of van panels bought me zero extra days.",
                    "The panels on my van roof are twice the size, for nothing.",
                ],
            },
            "you": {
                "text": (
                    "More solar is the first upgrade anyone tells you to buy for the van. "
                    "It's also the one upgrade you can't test before it's bolted down. "
                    "Panels make almost nothing under a grey sky, and grey is when you need them. "
                    "So four hundred quid of panel buys you the same four nights. "
                    f"{WORDMARK} works out how many days your battery lasts. "
                    "It lets you try the bigger array and the bigger tank before you buy either. "
                    "Sometimes it's a bigger water tank, sometimes nothing at all."
                ),
                "hooks": [
                    "The van upgrade everyone recommends to you is the one that changes least.",
                    "You can spend a grand on van panels and gain nothing.",
                    "More solar is an expensive way to buy your van no days.",
                    "You could bolt another panel to the van and gain no nights.",
                ],
            },
            "demo": {
                "text": (
                    "What do bigger van panels actually buy you, in nights? "
                    "They barely move the days, because panels make almost nothing under a grey sky. "
                    "Then drag the tank instead of the panels, and the week gains a night. "
                    "That's four hundred quid answered before you spend it. "
                    f"{WORDMARK} works out how many days your battery lasts. "
                    "It works your solar roof out against the sky the van parks under, and panels buy zero nights. "
                    "So the money goes on the tank that adds a night, or nowhere."
                ),
                "hooks": [
                    "What do bigger solar panels on your van buy, in extra nights?",
                    "Does doubling the panels on your van add a single night?",
                    "How many nights does a bigger array on your van roof buy?",
                    "Does another panel on your van roof add one single night?",
                ],
            },
        },
    },
    {
        "story_id": "left_early_just_in_case",
        "resource": "fresh", "asserts": ["names the day the trip has to end"],
        # The compression test (`law.belief`): you think X, actually Y,
        # so you need Z. One changed belief per video, declared before prose.
        "belief": {
            "thinks": "Leaving good spots early is just being safe.",
            "actually": "Half a tank and an untouched battery; guessing low cost two more nights there.",
            "needs": "The safe day and the real day made the same day.",
            "costs": "Two good nights at the best spot of the year.",
            "asks": "Am I leaving places early for no reason either?",
            "does": "Shows the safe day and the real day side by side.",
            "proof": "The count holding past the day you'd have left.",
            "next": "You stay the fourth night because the number holds.",
            "reveals": "early exits aren't breakdowns; they are uncounted resources running out",
            "emotion": "regret",
        },
        "tellings": {
            "founder": {
                "text": (
                    "I've driven the van off good spots a day early, again and again. "
                    "It was never because the water ran out, and never because the battery did. "
                    "Just because nobody could tell me how many days the van still had. "
                    "Guessing low feels safe, and it costs me a night every single trip. "
                    f"So I built {WORDMARK}. "
                    "It works out which tank empties first and names me that day. "
                    "Now the safe day and the real day are the same day."
                ),
                "hooks": [
                    "I've left beautiful spots in the van a day early for nothing.",
                    "Playing it safe has cost my van more nights than running out.",
                    "My safety margin quietly eats a day from each van trip.",
                ],
            },
            "consequence": {
                "text": (
                    "The nicest spot of the year, and I drove the van off early. "
                    "Nothing had run out, and nothing was close to running out. "
                    "That water tank was half full and the battery hadn't moved. "
                    "I guessed low, and that guess cost me two more nights there. "
                    f"So I built {WORDMARK}. "
                    "It counts what the van really uses and names the day I go. "
                    "Two days I could have stayed, and I drove home instead."
                ),
                "hooks": [
                    "I drove my van away from the best spot of the year.",
                    "The day I left, my van still had two days of water.",
                    "Guessing low costs my van a night on every single trip.",
                ],
            },
        },
    },
    {
        "story_id": "brochure_said_seven",
        "resource": "fresh", # "seven days" is the brochure's claim and "three days" is how early
        # the water actually goes. The story is the gap between them.
        "facts": {"day": None},
        "asserts": ["watches what your van uses and replaces the factory guess"],
        # The compression test (`law.belief`): you think X, actually Y,
        # so you need Z. One changed belief per video, declared before prose.
        "belief": {
            "thinks": "This van does the seven off-grid days they promised.",
            "actually": "It does four, because the figure assumed somebody who showers less than me.",
            "needs": "Days learned from what my van does, not the factory's figure.",
            "costs": "A week you paid for turns out to be four days.",
            "asks": "How many off-grid days does my van really do?",
            "does": "Learns real days from what your van actually uses.",
            "proof": "Your own four days replacing the sheet's seven.",
            "next": "You plan the week on your own four days.",
            "reveals": "specs don't decide trips; this week's usage does",
            "emotion": "disappointment",
        },
        "tellings": {
            "founder": {
                "text": (
                    "The brochure said my van does seven days off grid. "
                    "Mine does four, and it took two trips to work out why. "
                    "That seven assumes somebody who showers less and cooks less than I do. "
                    "Which means the water goes three days before the brochure says it should. "
                    f"So I built {WORDMARK}. "
                    "It learns what my van actually uses instead of what a factory assumed. "
                    "Now the days it gives me are boring, and boring is what I wanted."
                ),
                "hooks": [
                    "My van was sold as a seven day van, and it isn't.",
                    "My van's spec sheet described somebody else, and I believed it for two years.",
                    "The brochure for my van was never wrong, just not about me.",
                ],
            },
            "you": {
                "text": (
                    "The brochure promised your van seven off-grid days; you get four. "
                    "That figure was measured on somebody who showers less than you do. "
                    "And nobody re-measures that figure once the van is yours. "
                    "Which means your water goes two or three days before the sheet says. "
                    f"{WORDMARK} works out how many days your water will last. "
                    "It watches what your van actually uses, not what a factory assumed. "
                    "So you plan the week on your own four days, not on their seven."
                ),
                "hooks": [
                    "Your van doesn't do the seven days off grid; it does four.",
                    "A van spec sheet promised your van seven off-grid days.",
                    "You planned on seven van days because a sheet said so.",
                    "You were sold seven off-grid days; your van does four.",
                ],
            },
        },
    },
    {
        "story_id": "partner_argument",
        "resource": "fresh", # "two days left" is the disagreement; "one day on the screen" is the
        # readout that ends it. Both are correct, so `day` is cleared to vary.
        "facts": {"day": None},
        "asserts": ["reads the tanks and the battery and settles on one day"],
        # The compression test (`law.belief`): you think X, actually Y,
        # so you need Z. One changed belief per video, declared before prose.
        "belief": {
            "thinks": "One of us is right about two days versus four.",
            "actually": "Neither of us could prove it, so caution won and cost a night.",
            "needs": "One day both of us can see, read off the van.",
            "costs": "One night went to an argument neither of us could prove.",
            "asks": "Whose guess would win an argument in my van?",
            "does": "Puts one day number where both of you can see it.",
            "proof": "One shared count you both read off the screen.",
            "next": "The argument ends because the screen settles it.",
            "reveals": "caution isn't a plan; an unread tank decides by default",
            "emotion": "self-doubt",
        },
        "tellings": {
            "founder": {
                "text": (
                    "My partner says the van has two days of water left. "
                    "I say four, and neither of us can prove it. "
                    "That argument happens on the same night of every single trip. "
                    "The cautious one always wins, and that costs us a night. "
                    f"So I built {WORDMARK}. "
                    "It reads the tanks and the battery and settles on one day. "
                    "Now the van says one day out loud, and nobody has to win."
                ),
                "hooks": [
                    "We're two people in one van with two different numbers for the water.",
                    "Neither of us can prove the water, and the cautious one wins every van trip.",
                    "My partner and I have the same van argument every trip.",
                ],
            },
            "you": {
                "text": (
                    "Somebody in your van thinks two days, somebody thinks four. "
                    "Neither of you can prove it, so it turns into a personality contest. "
                    "The cautious one wins that argument, which is how you get home Thursday. "
                    "It's a night of water still in the tank when you leave. "
                    f"{WORDMARK} works out how many days your water will last. "
                    "It reads your tanks and your battery and settles on one day. "
                    "Then the van says a day out loud where you can both see it."
                ),
                "hooks": [
                    "Every van argument you've had about water is really about who is cautious.",
                    "The most cautious person in your van decides when the trip ends.",
                    "Two of you in a van never agree on the water left.",
                    "Two of you in a van hold two different numbers, and neither can prove one.",
                ],
            },
        },
    },
    {
        "story_id": "gauge_stuck_at_third",
        "resource": "fresh", "asserts": ["takes the tank level and gives you the day instead"],
        # The compression test (`law.belief`): you think X, actually Y,
        # so you need Z. One changed belief per video, declared before prose.
        "belief": {
            "thinks": "The water gauge warns me before empty.",
            "actually": "It read a third for two days, then empty arrived without warning.",
            "needs": "To be handed a day instead of a fraction, the night before",
            "costs": "A checkout morning spent at a dump station instead.",
            "asks": "Is my gauge telling me when, or just how much?",
            "does": "Turns tank fractions into the day it runs out.",
            "proof": "Days to empty counted from your logs, not the gauge.",
            "next": "Wednesday night, the count names Thursday for the dump run.",
            "reveals": "eyeballing a level isn't counting what tomorrow takes out of it",
            "emotion": "unease",
        },
        "tellings": {
            "consequence": {
                "text": (
                    "My van water gauge read a third for two days, then empty. "
                    "Which isn't a fault, it's just what those gauges do. "
                    "A gauge tells you where the water is, never when it runs out. "
                    "And that cost me a night, because empty arrived without warning. "
                    f"So I built {WORDMARK}. "
                    "It turns the same tank into a date instead of a fraction. "
                    "Now a third means Thursday, and Thursday I can plan around."
                ),
                "hooks": [
                    "My van's water gauge sat on a third for two days.",
                    "My van gauge told me where the water was, never the day it ran out.",
                    "The gauge in my van has never once told me enough.",
                ],
            },
            "you": {
                "text": (
                    "Your van gauge has said a third of a tank for days. "
                    "Nobody who fitted that gauge knew how long you shower. "
                    "That gauge gives you a place in the tank, never a date. "
                    "Empty arrives one morning, and that morning is a night you lose. "
                    f"{WORDMARK} works out how many days your water will last. "
                    "It takes the same tank and gives you the day instead. "
                    "So a third means Thursday, and you book Thursday instead of guessing."
                ),
                "hooks": [
                    "Your van gauge answers a question about space, not about time.",
                    "A third of a van tank isn't a date you can plan around.",
                    "You never needed to know how full the van tank is.",
                    "The van gauge you keep checking has never once given you a day.",
                ],
            },
        },
    },
    {
        "story_id": "no_signal_dead_apps",
        "resource": "fresh", "asserts": ["counts the water and the battery down with no signal at all",
                    "keeps your saved stops on the phone"],
        # The compression test (`law.belief`): you think X, actually Y,
        # so you need Z. One changed belief per video, declared before prose.
        "belief": {
            "thinks": "Vanlife apps work where vans park.",
            "actually": "Two hours off the ferry every app died, back to guessing water.",
            "needs": "To take the no-signal spot without gambling the week on bars",
            "costs": "Two hours from the ferry, the guesses started.",
            "asks": "Would my apps work where I park the van?",
            "does": "Runs the count on the phone, stops saved offline.",
            "proof": "The count running with the phone showing nothing.",
            "next": "You take the no-signal spot without guessing.",
            "reveals": "a full battery doesn't carry maps; coverage does",
            "emotion": "defeat",
        },
        "tellings": {
            "consequence": {
                "text": (
                    "I was two hours off the ferry in the van, and every app died. "
                    "Which is funny for a vanlife app, given where vans actually go. "
                    "The whole point of the spots I drive to is that nobody's there. "
                    "That put me back to guessing the water on the night it mattered. "
                    f"So I built {WORDMARK}. "
                    "It does the whole count on the phone, with the stops already saved. "
                    "Now no signal is the normal state out here, not an error."
                ),
                "hooks": [
                    "Every app on my phone died where I actually park the van.",
                    "My vanlife apps all died in exactly the places I take the van.",
                    "I spent two hours in the van with no signal and not one working app.",
                ],
            },
            "you": {
                "text": (
                    "The best spots you will ever park a van have no signal. "
                    "That's what makes them good, and it kills every app you use. "
                    "Then you're guessing at the water in the place you needed a day. "
                    "One bad guess there costs you a night, or a whole trip. "
                    f"{WORDMARK} works out how many days your water will last. "
                    "It runs on your phone alone, with the stops already saved. "
                    "So you stay the extra night out there, instead of driving back for a bar."
                ),
                "hooks": [
                    "The best places you'll ever park a van have no signal at all.",
                    "Your phone is a brick exactly where you parked the van.",
                    "No bars on your phone is the normal state of a good van spot.",
                    "Your phone does nothing in exactly the van spots you drove for.",
                ],
            },
            "demo": {
                "text": (
                    "What does your van count down when the phone has no signal? "
                    "That's the night you need a day count and get a spinning wheel. "
                    "So you're guessing the water again, with that wheel still spinning. "
                    "And a bad guess out here costs you the rest of the week. "
                    f"{WORDMARK} works out how many days your water will last. "
                    "That's four days on the water, with the phone still showing nothing. "
                    "So you stay the week out there, instead of driving back for a bar."
                ),
                "hooks": [
                    "What does your van know when nothing on the phone will load?",
                    "Can your van still count the days where there is no signal?",
                    "How many days has your van got, with no bars at all?",
                    "Can your van answer on a night the phone can't?",
                ],
            },
        },
    },
    {
        "story_id": "dump_station_day_late",
        "resource": "grey", "asserts": ["gives the day the tank needs emptying",
                    "sorts the stops by how far off the route they are"],
        # The compression test (`law.belief`): you think X, actually Y,
        # so you need Z. One changed belief per video, declared before prose.
        "belief": {
            "thinks": "Emptying waste is a quick chore near the route.",
            "actually": "I found the station a day late and drove ninety minutes back in rain.",
            "needs": "The fill day named and the cheap stop picked in advance.",
            "costs": "I drove ninety minutes back in rain for one stop.",
            "asks": "When does my tank actually need emptying?",
            "does": "Names the fill day and sorts stops by detour cost.",
            "proof": "The empty-by day moves up as the tank fills.",
            "next": "You drive to the dump on the day it names.",
            "reveals": "trips end on arithmetic, not on failures",
            "emotion": "regret",
        },
        "tellings": {
            "founder": {
                "text": (
                    "I found somewhere to empty my van's waste tank a day too late. "
                    "That's twenty minutes off the route, which I would happily have driven. "
                    "Instead it cost me ninety minutes back the way I came, in rain. "
                    "That's a whole morning of the trip, for a tank with no gauge. "
                    f"So I built {WORDMARK}. "
                    "It names the day the tank fills and which stop costs least. "
                    "Now the chore stops eating whole days of the van trip."
                ),
                "hooks": [
                    "I found the place to empty the van one day too late.",
                    "A twenty minute stop became ninety, purely because my van was late.",
                    "The chore isn't emptying my van tank, it's finding out a day late.",
                ],
            },
            "you": {
                "text": (
                    "The nearest place to empty a van tank is never on your way. "
                    "That's fine on the Tuesday and expensive on the Wednesday. "
                    "One is a twenty minute detour and the other is most of a day. "
                    "And you find out which one you're getting on the morning it fills. "
                    f"{WORDMARK} says when your sink-and-shower tank needs emptying. "
                    "It gives you the day it needs emptying and the nearest place. "
                    "So you make the stop on the Tuesday and keep the day."
                ),
                "hooks": [
                    "Emptying your van costs twenty minutes or a whole day.",
                    "A van tank you never look at decides when you leave.",
                    "You lose a day to the van tank, not to the chore.",
                    "The tank you never think about picks the day your van leaves.",
                ],
            },
        },
    },
    {
        "story_id": "rationed_showers",
        "resource": "fresh", "asserts": ["works the water out from what really goes through the tank",
                    "names the water still in the tank at the end of a trip"],
        # The compression test (`law.belief`): you think X, actually Y,
        # so you need Z. One changed belief per video, declared before prose.
        "belief": {
            "thinks": "Rationing showers is what makes van water last.",
            "actually": "The tank came home a third full after I'd washed grimly in a bowl.",
            "needs": "The real shower cost, so normal washing when days allow.",
            "costs": "I washed in a cold bowl all week for nothing.",
            "asks": "How much is a shower really costing my tank?",
            "does": "Works the water out from what really goes through.",
            "proof": "Shower cost counted in litres against your real tank.",
            "next": "You stop rationing showers the count says you can afford.",
            "reveals": "the rationing came from not knowing, not from not having",
            "emotion": "resentment",
        },
        "tellings": {
            "founder": {
                "text": (
                    "I rationed showers in the van for a week for no reason. "
                    "The tank came home a third full, and I had been grim about it. "
                    "I had guessed high on what a shower costs in this van. "
                    "That guess cost me a week of washing in a cold bowl. "
                    f"So I built {WORDMARK}. "
                    "It works the water out from what really goes through the tank. "
                    "Turns out I could have showered like a normal person all week."
                ),
                "hooks": [
                    "I rationed water in the van for a week, then came home.",
                    "I guessed high on my van water tank all week and it felt like being careful.",
                    "I washed cold in the van for a week, and all of it was for nothing.",
                ],
            },
            "you": {
                "text": (
                    "You're probably rationing water in the van you don't need. "
                    "Not because you're careful, but because nobody told you what a shower costs. "
                    "Then you guess high, feel virtuous, and drive home with a third left. "
                    "Which is a week of cold washing you didn't have to do. "
                    f"{WORDMARK} works out how many days your water will last. "
                    "It works your water out from what really goes through your tank. "
                    "Half the time the days say you can relax."
                ),
                "hooks": [
                    "You're almost certainly rationing van water you don't need.",
                    "The cost of one shower in your van is a mystery.",
                    "Being careful with your van water isn't the same as being right.",
                    "Your van showers are shorter than they need to be, for no reason.",
                ],
            },
        },
    },
    {
        "story_id": "first_van_no_idea",
        "resource": "fresh", "asserts": ["turns the tank sizes off the build into one day count"],
        # The compression test (`law.belief`): you think X, actually Y,
        # so you need Z. One changed belief per video, declared before prose.
        "belief": {
            "thinks": "Numbers on tanks mean I understand the van.",
            "actually": "Four tanks, nothing about Friday; the whole first year went to guessing.",
            "needs": "Four tank sizes turned into one day count immediately.",
            "costs": "The whole first year went to guessing.",
            "asks": "How many days can my new van actually do?",
            "does": "Turns four tank sizes into one day count.",
            "proof": "Four tanks become one days number.",
            "next": "Your first week gets planned off numbers, not nerves.",
            "reveals": "a new van's weak point hides in whatever you never measure",
            "emotion": "overwhelm",
        },
        "tellings": {
            "founder": {
                "text": (
                    "My first van was four tanks and absolutely no idea. "
                    "That build had a number on every tank and nothing about Friday. "
                    "Then the first year went on finding out, one short trip at a time. "
                    "That's a whole season of nights I gave away to guessing. "
                    f"So I built {WORDMARK}. "
                    "It reads the tank sizes off the build and gives me a day. "
                    "Now the first weekend gets a straight day count, not the twentieth."
                ),
                "hooks": [
                    "My first van came with four tanks and zero instructions.",
                    "My first year in a van was finding out the hard way.",
                    "My first van gave me four tanks and no idea at all.",
                ],
            },
            "you": {
                "text": (
                    "Nobody tells you your new van's four tanks are four "
                    "different clocks. "
                    "One of them is water, one is waste, and none of them mention Friday. "
                    "Most people find that out on the second night, in the dark. "
                    "That's a whole first year spent working out what four tanks mean. "
                    f"{WORDMARK} works out how many days your water will last. "
                    "It turns four tank sizes into one day count on the first weekend. "
                    "So the first trip gets a straight answer, and you take the whole weekend."
                ),
                "hooks": [
                    "Your new van is four tanks and a lot of guessing.",
                    "Your van spec sheet won't tell you if Friday works.",
                    "You learn your van the expensive way, one trip at a time.",
                    "Nobody hands you a manual for the four tanks in a new van.",
                ],
            },
        },
    },
    {
        "story_id": "never_the_full_week",
        "resource": "fresh", "asserts": ["seven-day outlook before committing"],
        # The compression test (`law.belief`): you think X, actually Y,
        # so you need Z. One changed belief per video, declared before prose.
        "belief": {
            "thinks": "Our van isn't ready for a full week.",
            "actually": "It ran seven days fine on tanks we'd owned three years.",
            "needs": "All seven days checked on existing tanks before booking.",
            "costs": "A year of trips planned short for no reason.",
            "asks": "Could my van already do the full week?",
            "does": "Checks seven days against the tanks you own now.",
            "proof": "The full week fitting inside every tank's days.",
            "next": "You book the seven nights the count already allowed.",
            "reveals": "the week was always there; nobody ever counted it",
            "emotion": "relief",
        },
        "tellings": {
            "founder": {
                "text": (
                    "I had the van three years before I dared a full week. "
                    "Not because it couldn't do one, but because I had no way to know. "
                    "Then every trip was a long weekend that ended a day early. "
                    "That's three years of nights I never took, for one question. "
                    f"So I built {WORDMARK}. "
                    "It ran all seven days on the tanks I already had. "
                    "That van was fine all along, and had been for three years."
                ),
                "hooks": [
                    "I owned the van three years before daring a full week.",
                    "My van could always do a week, and I never knew.",
                    "I spent three years of long van weekends on one question nobody could answer.",
                ],
            },
            "you": {
                "text": (
                    "You've probably never taken the van out for a full week. "
                    "Not because it can't, but because finding out halfway would be miserable. "
                    "So the week gets booked at four nights, the length that feels safe. "
                    "And that's two or three nights a year you never take. "
                    f"{WORDMARK} works out how many days your water will last. "
                    "It runs all seven days on the tanks you already have. "
                    "So you book the seven nights, and the tanks you own carry them."
                ),
                "hooks": [
                    "You've never taken the van out for a full week.",
                    "Your van week is as long as you dare, not as long as the tanks.",
                    "Your van has probably never been out for a full week.",
                    "You've never risked a full week in the van, and you know exactly why.",
                ],
            },
        },
    },
    {
        "story_id": "two_am_maths",
        "resource": "grey", "asserts": ["shows the arithmetic behind the day"],
        # The compression test (`law.belief`): you think X, actually Y,
        # so you need Z. One changed belief per video, declared before prose.
        "belief": {
            "thinks": "Doing sums at night keeps the trip safe.",
            "actually": "Bad two-in-the-morning sums over an ungauged grey tank cost sleep, then a night.",
            "needs": "Water and grey counted once, with working shown.",
            "costs": "Sleep lost, then a night lost to bad arithmetic.",
            "asks": "Are my midnight sums right about my own tanks?",
            "does": "Counts water and grey once, with the working shown.",
            "proof": "The morning re-check replaced by the days left on screen.",
            "next": "You sleep instead of summing tanks at two am.",
            "reveals": "how long you last is a calculation, not a feeling",
            "emotion": "anxiety",
        },
        "tellings": {
            "consequence": {
                "text": (
                    "First night in a new spot and I was doing van sums. "
                    "That's a bad hour for arithmetic, and a worse one to trust. "
                    "It was the grey tank, the one every wash and shower drains into. "
                    "Nobody gauges that tank, so it cost me sleep and then a night. "
                    f"So I built {WORDMARK}. "
                    "It counts the water and the grey tank once, and shows its working. "
                    "Now I sleep in the van better than I used to."
                ),
                "hooks": [
                    "I lost a night of sleep in the van doing tank sums.",
                    "First night in a new spot and the van keeps me up.",
                    "I did van tank sums at two in the morning and lost a night to it.",
                ],
            },
            "you": {
                "text": (
                    "First night in a new spot and the van has you doing sums. "
                    "It isn't the battery you're summing, it's the grey tank your sink drains into. "
                    "That one has no gauge, so you're guessing in the dark. "
                    "And a bad guess there costs you a night and a bad sleep. "
                    f"{WORDMARK} says when your sink-and-shower tank needs emptying. "
                    "It counts every wash into that tank and names the day it fills. "
                    "The not knowing is what keeps you up, and that's what goes."
                ),
                "hooks": [
                    "In the van you lie awake not worried, just not knowing.",
                    "First night in a new van spot, you don't sleep through it.",
                    "You shouldn't be doing van tank sums at two in the morning.",
                    "The van keeps you awake over a tank with no gauge on it.",
                ],
            },
            "demo": {
                "text": (
                    "What has your van got left, in days, at two in the morning? "
                    "It's not the battery, it's the grey tank your sink and shower drain into. "
                    "So it fills on a day nobody tells you about. "
                    "And that date lands long before the night you'd lie there wondering. "
                    f"{WORDMARK} says when your sink-and-shower tank needs emptying. "
                    "That's six days left on it, with the working printed under it. "
                    "Then you sleep on a date instead of tank sums in the dark."
                ),
                "hooks": [
                    "What has your van got left at two in the morning, in days?",
                    "Which tank in your van fills first, and on what date?",
                    "How many days does your van have while you lie there guessing?",
                    "Which tank in your van wakes you up at two in the morning?",
                ],
            },
        },
    },
    {
        "story_id": "wrong_upgrade_four_grand",
        "resource": "power", "asserts": ["lets you drag any part of the build bigger and watch which one moves days",
                    "prices each part of the build in the nights it adds"],
        # The compression test (`law.belief`): you think X, actually Y,
        # so you need Z. One changed belief per video, declared before prose.
        "belief": {
            "thinks": "Battery and panel spend buys longer trips.",
            "actually": "Four grand solved nothing; a forty-five-litre waste tank ended every trip.",
            "needs": "Every build part priced in nights before buying.",
            "costs": "Four grand went, and every trip still ran short.",
            "asks": "Which change to my van actually buys nights?",
            "does": "Prices every build change in the nights it adds.",
            "proof": "Each build change priced in nights before buying.",
            "next": "The forty-pound fix gets bought before another grand.",
            "reveals": "the expensive part is rarely the binding one",
            "emotion": "regret",
        },
        "tellings": {
            "founder": {
                "text": (
                    "I spent four grand on the van solving a problem I never had. "
                    "Bigger battery, more panels, the lot, because that's what forums do. "
                    "Meanwhile a forty five litre waste tank was ending every trip. "
                    "It cost me four grand and two years of nights, for nothing. "
                    f"So I built {WORDMARK}. "
                    "It lets me drag any part bigger and watch which one moves days. "
                    "A minute of that would have told me what four grand didn't."
                ),
                "hooks": [
                    "Four grand of van upgrades, and my trips got no longer.",
                    "A forty pound plastic tank was ending my van trips.",
                    "Everybody in the van forums upgrades the wrong part, me included.",
                ],
            },
            "you": {
                "text": (
                    "The van upgrade you're saving for probably won't buy days. "
                    "Everyone reaches for the battery, because the battery has a number on it. "
                    "Meanwhile the tank that ends your trips is a cheap plastic box. "
                    "So four grand goes on lithium and the trips stay exactly as long. "
                    f"{WORDMARK} works out how many days your battery lasts. "
                    "It works every part of the build out in nights before you buy it. "
                    "It's usually not the expensive one."
                ),
                "hooks": [
                    "The van upgrade you're saving for is probably the wrong one.",
                    "You upgrade the van battery because it's the only part with a number on it.",
                    "The cheapest fix in your van is usually the one that buys a night.",
                    "You're saving for the van part that adds the fewest nights.",
                ],
            },
            "demo": {
                "text": (
                    "Which part of your van, dragged bigger, actually adds a night? "
                    "It's almost never the battery, and the battery is what you're saving for. "
                    "So four grand of battery moves the days on screen by nothing at all. "
                    "And a forty five litre waste tank moves the same week by two. "
                    f"{WORDMARK} works out how many days your battery lasts. "
                    "That's two nights for forty pounds, against zero nights for four grand. "
                    "So you spend the forty pounds and take the two nights."
                ),
                "hooks": [
                    "What does four grand of van battery actually buy you, in nights?",
                    "Which part of your van build adds a night, and which adds none?",
                    "Can you test the van upgrade on screen before four grand goes?",
                    "Which part of your van build is the one that buys nothing?",
                ],
            },
        },
    },
    {
        "story_id": "forty_apps_no_answer",
        "resource": "fresh", "asserts": ["tells you how long the van has left, and stops there"],
        # The compression test (`law.belief`): you think X, actually Y,
        # so you need Z. One changed belief per video, declared before prose.
        "belief": {
            "thinks": "One of these apps must say how long the van lasts.",
            "actually": "Forty apps for spots and taps, none gave a day count.",
            "needs": "One app answering just how long the van stays parked.",
            "costs": "Every app tried, and none answered the only question.",
            "asks": "Does any app know how long MY van lasts?",
            "does": "Answers one question: how many days the van stays parked.",
            "proof": "One app answering the days question the others couldn't.",
            "next": "Thirty-nine apps come off; the day count stays.",
            "reveals": "not everything promising your answer exists yet",
            "emotion": "defeat",
        },
        "tellings": {
            "founder": {
                "text": (
                    "I had about forty vanlife apps on the phone at one point. "
                    "Apps for spots, apps for taps, two weather ones, a converter. "
                    "Not one would say how many days the van could stay parked. "
                    "Which meant guessing, and driving the van home a night early. "
                    f"So I built {WORDMARK}. "
                    "It tells me how long the van has left, and stops there. "
                    "Thirty nine of the others came off the phone."
                ),
                "hooks": [
                    "I had forty vanlife apps and none of them knew my van.",
                    "My phone held a folder of vanlife apps and every one of them dodged the question.",
                    "My phone was full of apps that dodged one van question.",
                ],
            },
            "you": {
                "text": (
                    "You've got about forty vanlife apps and not one day count between them. "
                    "You checked four of them the night the water got low, and none helped. "
                    "Two of them told you where the nearest tap was, an hour away. "
                    "So the van moves on a Thursday because none of those apps said Friday. "
                    f"{WORDMARK} works out how many days your water will last. "
                    "How long can this van stay parked is all it does. "
                    "So you get the day, and the other thirty nine come off the phone."
                ),
                "hooks": [
                    "Forty apps on the phone and none of them know your van.",
                    "One vanlife app should tell you when the van has to move.",
                    "Forty van apps on your phone, and none of them counts days.",
                    "Not one of the apps on your phone knows this van.",
                ],
            },
        },
    },
    {
        "story_id": "fridge_took_the_blame",
        "resource": "power", "asserts": ["breaks the day down by what draws it"],
        # The compression test (`law.belief`): you think X, actually Y,
        # so you need Z. One changed belief per video, declared before prose.
        "belief": {
            "thinks": "The fridge is what kills the battery.",
            "actually": "Four brews a day; that kettle pulls more in ten minutes.",
            "needs": "The battery day broken down by what actually draws.",
            "costs": "Weekends cut short while the wrong thing got blamed.",
            "asks": "What really drains my battery when I'm not looking?",
            "does": "Breaks the battery day down by what really draws.",
            "proof": "The day broken down by what actually draws.",
            "next": "You blame the kettle, and the fridge comes back.",
            "reveals": "ten minutes of kettle beat the fridge's whole afternoon",
            "emotion": "surprise",
        },
        "tellings": {
            "founder": {
                "text": (
                    "Everyone said the van fridge would kill my battery, so I swapped it. "
                    "It was the kettle, four brews a day between the two of us. "
                    "That kettle pulls more in ten minutes than the fridge does all afternoon. "
                    "That fridge cost me a weekend and two hundred quid, for nothing. "
                    f"So I built {WORDMARK}. "
                    "It breaks the battery day down by what is actually taking it. "
                    "That fridge had been innocent the whole time."
                ),
                "hooks": [
                    "Everyone blames the van fridge, and mine was never guilty.",
                    "I replaced a van fridge that was never the problem.",
                    "Four cups of tea cost my van more than the fridge.",
                ],
            },
            "you": {
                "text": (
                    "Somebody has told you the van fridge kills your battery. "
                    "It usually doesn't, and the kettle you boil twice a day does. "
                    "That kettle pulls more in ten minutes than the fridge does all afternoon. "
                    "And you spend a weekend swapping the one part that was innocent. "
                    f"{WORDMARK} works out how many days your battery lasts. "
                    "It breaks your battery day down by what is really taking it. "
                    "So you keep the fridge, boil the kettle once, and the battery holds."
                ),
                "hooks": [
                    "Your van fridge takes the blame for a battery it never touched.",
                    "Whatever you think drains your van battery, it probably doesn't.",
                    "The part costing your van battery is the one you ignore.",
                    "Whatever you blame for the van battery, the kettle is worse.",
                ],
            },
        },
    },
    {
        "story_id": "cold_snap_plan_died",
        "resource": "power", "asserts": ["follows the forecast where the van is parked and moves the day count"],
        # The compression test (`law.belief`): you think X, actually Y,
        # so you need Z. One changed belief per video, declared before prose.
        "belief": {
            "thinks": "The plan worked out on Sunday holds all week.",
            "actually": "Heater ran all night, battery never recovered; Tuesday was a different week.",
            "needs": "A plan that survives what the weather does next",
            "costs": "Tuesday became a different week, mid-trip.",
            "asks": "Would my plan survive the first cold night?",
            "does": "Counts the days against the forecast where you're parked.",
            "proof": "The forecast priced into the plan overnight.",
            "next": "The second bottle goes in before the frost does.",
            "reveals": "consumption changes with the weather faster than habit notices",
            "emotion": "dread",
        },
        "tellings": {
            "consequence": {
                "text": (
                    "The weather turned overnight and my van plan was rubbish by breakfast. "
                    "That week was worked out on Sunday, and Tuesday was a different week. "
                    "That one had the heater on all night and the battery never recovered. "
                    "It cost me the last two nights of a week I had booked. "
                    f"So I built {WORDMARK}. "
                    "It follows the forecast where the van is parked, not where I set off. "
                    "Now the day count changes itself while I sleep."
                ),
                "hooks": [
                    "The weather turned overnight and my van plan died by breakfast.",
                    "My van plan was perfect on Sunday and rubbish by Tuesday.",
                    "My van week changed while I was asleep, and nothing warned me.",
                ],
            },
            "you": {
                "text": (
                    "You worked the van trip out before you left, the weather didn't. "
                    "Now the sums you did on Sunday describe a week that isn't happening. "
                    "That week has the heater on all night and the battery never recovers. "
                    "And two nights come off the end of the trip before you notice. "
                    f"{WORDMARK} works out how many days your battery lasts. "
                    "It follows the forecast where the van is parked and moves the day. "
                    "So you move on the Tuesday and keep the two nights you booked."
                ),
                "hooks": [
                    "Your Sunday van plan describes a week that never happened.",
                    "Weather doesn't care what you worked out before the van left.",
                    "Your van trip plan quietly stopped being true on Tuesday.",
                    "Your van plan stopped being true the Tuesday the weather turned.",
                ],
            },
        },
    },
    {
        "story_id": "march_advice_useless",
        "resource": "propane", "asserts": ["prices the gas bottle against the field you are parked in"],
        # The compression test (`law.belief`): you think X, actually Y,
        # so you need Z. One changed belief per video, declared before prose.
        "belief": {
            "thinks": "Summer rules of thumb cover March too.",
            "actually": "Written in July; by four the heater drinks gas, bottle gone in nine days.",
            "needs": "The bottle's real cost known before the cold week lands",
            "costs": "The bottle died in nine days instead of a month.",
            "asks": "How long would my gas bottle last in a cold week?",
            "does": "Prices gas against the forecast for the actual field.",
            "proof": "Gas priced against the field's actual forecast.",
            "next": "March gets planned like winter, not like July.",
            "reveals": "march isn't summer or winter; advice from neither works",
            "emotion": "mistrust",
        },
        "tellings": {
            "founder": {
                "text": (
                    "In March my van behaves like neither summer nor winter. "
                    "It's the van heater that barely touches the gas by day. "
                    "By four in the afternoon it's running flat out, and it runs all night. "
                    "A bottle that lasted all summer was empty inside nine days, "
                    "and that cut two nights off the trip. "
                    f"So I built {WORDMARK}. "
                    "It uses the forecast where I'm parked to work out how much gas I'll need. "
                    "Now I plan March like winter, and I stopped avoiding it."
                ),
                "hooks": [
                    "My van gets March wrong every single year.",
                    "My van gas bottle ran a whole summer, then died inside nine March days.",
                    "I couldn't find one piece of van advice written for a field in March.",
                ],
            },
            "you": {
                "text": (
                    "Your van cruises through summer, then the first properly cold week lands. "
                    "It's warm enough by day that you never plan for heating. "
                    "Then it's freezing by four in the afternoon, "
                    "and the heating runs all night on that bottle. "
                    "Nothing warned you, and it's two nights off the trip. "
                    f"{WORDMARK} works out how long your gas will last out there. "
                    "It uses the forecast where you're parked to work out how long that bottle lasts. "
                    "So you take a second bottle in March, and you stay the week."
                ),
                "hooks": [
                    "Your van in March is a completely different van.",
                    "The first cold week undoes what your van learned in summer.",
                    "Warm by day, freezing by evening, and your van pays for it.",
                    "Your van behaves like a different van the week it turns cold.",
                ],
            },
        },
    },
    {
        "story_id": "water_maths_never_done",
        "resource": "fresh", "asserts": ["keeps the water count running in the background"],
        # The compression test (`law.belief`): you think X, actually Y,
        # so you need Z. One changed belief per video, declared before prose.
        "belief": {
            "thinks": "We'd know it if our water use was a problem.",
            "actually": "It ran forty litres a day for two, uncounted for three years.",
            "needs": "The water count kept running in the background while driving.",
            "costs": "Three years of forty-litre days nobody counted.",
            "asks": "What does my household actually get through a day?",
            "does": "Keeps the water count running while you drive.",
            "proof": "Household use measured from what your taps did.",
            "next": "Your own litre figure replaces somebody else's average.",
            "reveals": "forty litres a day ran three years without anybody counting",
            "emotion": "shock",
        },
        "tellings": {
            "founder": {
                "text": (
                    "Two of us live in the van, with a shower each, washing up and brews. "
                    "That's about forty litres a day, which I know now. "
                    "For three years I didn't know it, because nobody sits down to count. "
                    "And I lost nights I never needed to lose, every summer. "
                    f"So I built {WORDMARK}. "
                    "It keeps the water count running in the background while I drive. "
                    "That's three years of worry, replaced by a day I can read."
                ),
                "hooks": [
                    "We take two showers, wash up, and half my van tank is gone.",
                    "I never sat down in the van and counted what we use in a day.",
                    "I didn't know what my own van used for three years.",
                ],
            },
            "you": {
                "text": (
                    "Two of you live in the van, with a shower each, washing up and brews. "
                    "Most of forty litres a day, and you've never counted it. "
                    "Some days it's two showers and some days it's none, so an average lies. "
                    "Then the tank runs out two days before you thought it would. "
                    f"{WORDMARK} works out how many days your water will last. "
                    "It keeps the water count running while you drive so you don't. "
                    "So you fill up on the Wednesday, before the tank decides for you."
                ),
                "hooks": [
                    "Two of you, two showers, and half the van tank gone by Friday.",
                    "You've never actually counted what your van uses in a day.",
                    "The count that decides your van trip is one nobody does.",
                    "Nobody in your van has ever added up a single day's water.",
                ],
            },
        },
    },
    {
        "story_id": "checking_the_monitor",
        "resource": "power", "asserts": ["gives one line: how many days the battery and the water last"],
        # The compression test (`law.belief`): you think X, actually Y,
        # so you need Z. One changed belief per video, declared before prose.
        "belief": {
            "thinks": "Checking the battery monitor often is keeping watch.",
            "actually": "Eleven readings a day never said whether Friday worked.",
            "needs": "One line saying how many days battery and water last.",
            "costs": "Eleven checks a day said nothing about Friday.",
            "asks": "Is my watching telling me when to leave?",
            "does": "Says how many days battery and water last.",
            "proof": "Days-left standing in for eleven monitor checks.",
            "next": "You check it once a day now, not eleven times.",
            "reveals": "watching a level isn't the same as knowing the day",
            "emotion": "helplessness",
        },
        "tellings": {
            "founder": {
                "text": (
                    "I used to check the van battery monitor eleven times a day. "
                    "Not because it changed, but because looking felt like doing my bit. "
                    "Eleven readings, and not one of them said whether Friday worked. "
                    "And I moved the van on Thursday every time, just in case. "
                    f"So I built {WORDMARK}. "
                    "It gives me one line: how many days the battery and water last. "
                    "Now I look once in the morning and get on with it."
                ),
                "hooks": [
                    "I checked my van battery monitor eleven times a day.",
                    "I took eleven readings a day in the van and Friday stayed a guess.",
                    "I stared at my van battery monitor eleven times a day and still didn't know.",
                ],
            },
            "you": {
                "text": (
                    "You check the van battery monitor more often than you would admit. "
                    "It doesn't tell you much, but looking feels like keeping watch. "
                    "That percentage is a place in the battery, not a day of the trip. "
                    "Which is why you move the van on Thursday when Saturday was fine. "
                    f"{WORDMARK} works out how many days your battery lasts. "
                    "It gives you one line: how many days the battery and water last. "
                    "Then you can leave the poor monitor alone."
                ),
                "hooks": [
                    "You check that van battery monitor more often than you admit.",
                    "A percentage on your van battery monitor isn't a day.",
                    "Checking your van battery monitor feels productive and changes nothing.",
                    "Your van battery monitor has never once told you a date.",
                ],
            },
        },
    },
    {
        "story_id": "moved_for_nothing",
        "resource": "fresh", "asserts": ["names remaining days from the current state"],
        # The compression test (`law.belief`): you think X, actually Y,
        # so you need Z. One changed belief per video, declared before prose.
        "belief": {
            "thinks": "That packing-up feeling means the van is nearly done.",
            "actually": "Half a tank, battery barely touched; the feeling cost three perfect nights.",
            "needs": "Packing decided by the count, not a feeling",
            "costs": "A feeling gave away three perfect nights.",
            "asks": "How often does the feeling move my van?",
            "does": "Puts a day where the packing-up feeling was.",
            "proof": "The count showing three more days the feeling missed.",
            "next": "You stay put until the days-left count says move.",
            "reveals": "the bank was always readable; nobody was reading it",
            "emotion": "annoyance",
        },
        "tellings": {
            "consequence": {
                "text": (
                    "I broke camp where the van could have stayed three more days. "
                    "Nobody around, perfect weather, and I packed the van up on a feeling. "
                    "That van had half a tank of water and a battery barely touched. "
                    "That feeling cost me three nights, and it does most trips. "
                    f"So I built {WORDMARK}. "
                    "It counts what the van has left and gives a day, not a mood. "
                    "There's a difference between leaving a spot and being finished."
                ),
                "hooks": [
                    "I packed up a perfect van camp because of a feeling.",
                    "I had three more days at that spot and I moved the van anyway.",
                    "A feeling has cost my van more nights than any tank.",
                ],
            },
            "you": {
                "text": (
                    "You've packed the van up somewhere lovely on a feeling. "
                    "Those tanks were half full and that battery had barely moved. "
                    "That feeling was set by the worst van trip you ever had. "
                    "It takes two or three nights off a good week, every time. "
                    f"{WORDMARK} works out how many days your water will last. "
                    "It reads your tanks and gives you a day instead of a mood. "
                    "So you stay the third night, because the water says you can."
                ),
                "hooks": [
                    "You leave good van spots early on a feeling, not a warning.",
                    "Your van gut was calibrated by one bad trip years ago.",
                    "You move the van on a feeling, not an empty tank.",
                    "You've driven away from a good van spot for no reason at all.",
                ],
            },
        },
    },
    {
        "story_id": "someone_elses_van",
        "resource": "power", "asserts": ["measures this van rather than an average"],
        # The compression test (`law.belief`): you think X, actually Y,
        # so you need Z. One changed belief per video, declared before prose.
        "belief": {
            "thinks": "Experienced vanners' figures apply to my van too.",
            "actually": "Solar from Spain, water from a family of four; none measured on mine.",
            "needs": "Numbers measured on my van and my showers.",
            "costs": "Every borrowed figure was measured on somebody else's van.",
            "asks": "Whose numbers am I running my van on?",
            "does": "Measures the rates on the van you actually drive.",
            "proof": "Rates measured on your van and your showers.",
            "next": "Your plans run on your numbers from then on.",
            "reveals": "their figures were true; they were never yours",
            "emotion": "mistrust",
        },
        "tellings": {
            "founder": {
                "text": (
                    "I took van advice from people whose vans were nothing like mine. "
                    "That's solar figures from Spain and water from a family of four. "
                    "All good advice, and none of it measured on my van. "
                    "That mismatch cost me a season of trips cut short. "
                    f"So I built {WORDMARK}. "
                    "It measures my van instead of averaging everybody else's. "
                    "The advice was never wrong, it just wasn't about my van."
                ),
                "hooks": [
                    "Every number I took came off somebody else's van.",
                    "I took solar advice from Spain and it didn't survive one British van winter.",
                    "I planned a van week on somebody else's numbers for three years.",
                ],
            },
            "you": {
                "text": (
                    "Every figure you've been given came off somebody else's van. "
                    "Theirs has a different roof, a different climate, different showers. "
                    "It sounds authoritative until you plan a real week on it. "
                    "Then your water goes early, because their showers weren't your showers. "
                    f"{WORDMARK} works out how many days your battery lasts. "
                    "It works from your van and the way you actually live in it. "
                    "So you plan the week on your own showers, and the week holds."
                ),
                "hooks": [
                    "Every number you've been given came off another van.",
                    "Advice from a van in Spain won't survive your February.",
                    "No average van exists, and you don't own one anyway.",
                    "Every figure you trust about the van was true for another roof.",
                ],
            },
        },
    },
    {
        "story_id": "built_on_a_spec_sheet",
        "resource": "fresh", "asserts": ["lets you drag the tank bigger and read the days before you buy"],
        # The compression test (`law.belief`): you think X, actually Y,
        # so you need Z. One changed belief per video, declared before prose.
        "belief": {
            "thinks": "Spec-sheet builds are sized right by whoever wrote the table.",
            "actually": "Nobody measured it; the short tank sealed in and cut two years of trips.",
            "needs": "The tank sized right before it's sealed in",
            "costs": "A sealed-in mistake cut two years of trips short.",
            "asks": "Which tank in my van was sized too small?",
            "does": "Tries changes in days before the jigsaw comes out.",
            "proof": "The change tried in days before the jigsaw comes out.",
            "next": "The small tank gets caught before it's sealed in.",
            "reveals": "a build sized by tables stays untested until it is sealed in",
            "emotion": "embarrassment",
        },
        "tellings": {
            "founder": {
                "text": (
                    "I built a whole van around a spec sheet I never checked. "
                    "That's every tank and every panel picked off a table nobody measured. "
                    "By the time I knew the water was short, it was all sealed in. "
                    "Two years of trips got cut a day short by that table. "
                    f"So I built {WORDMARK}. "
                    "Now I drag the tank bigger and read the days before I buy. "
                    "That's ten seconds of dragging against a weekend with a jigsaw."
                ),
                "hooks": [
                    "I built a van around numbers in a table I never checked.",
                    "By the time I knew, the van was sealed in and a night gone every trip.",
                    "Every part of my van came off a spec I never verified.",
                ],
            },
            "you": {
                "text": (
                    "You built your van on numbers nobody ever checked. "
                    "That tank came off a table and those panels off a forum post. "
                    "You find out which tank was too small after it's sealed in. "
                    "It's a night lost on every trip for the life of the van. "
                    f"{WORDMARK} works out how many days your water will last. "
                    "It lets you try the change first and see it in days. "
                    "So you find the small tank before the jigsaw comes out, not after."
                ),
                "hooks": [
                    "Your van is a stack of guesses from a spec sheet.",
                    "The wrong tank in your van only shows up once sealed.",
                    "One slider answers what your weekend with a van jigsaw can't.",
                    "You sealed the van up around numbers nobody ever checked.",
                ],
            },
        },
    },
    {
        "story_id": "dump_detour_ate_the_day",
        "resource": "grey", "asserts": ["sorts the stops by how far off the route they are, not by distance"],
        # The compression test (`law.belief`): you think X, actually Y,
        # so you need Z. One changed belief per video, declared before prose.
        "belief": {
            "thinks": "The nearest emptying place costs the least time.",
            "actually": "Forty minutes the wrong way spent one of only four monthly van days.",
            "needs": "The cheaper stop known before the detour happens",
            "costs": "One of four monthly van days went the wrong way.",
            "asks": "What does the quick stop really cost my van?",
            "does": "Sorts stops by distance off the route you're driving.",
            "proof": "Stops sorted by minutes off your actual route.",
            "next": "The quick stop costs twenty minutes, not the day.",
            "reveals": "nearest and cheapest are different stops",
            "emotion": "frustration",
        },
        "tellings": {
            "founder": {
                "text": (
                    "I get four van days a month, and I spent one emptying. "
                    "Not because the chore is long, but the nearest place was wrong. "
                    "Forty minutes the wrong way, for a waste tank my shower drains into. "
                    "A quarter of my month, gone on one detour. "
                    f"So I built {WORDMARK}. "
                    "It sorts the stops by how far off my route they really are. "
                    "Because nearest and least out of the way are different stops."
                ),
                "hooks": [
                    "I get four van days a month, and emptying a tank took one of them.",
                    "The nearest stop cost my van a quarter of its month.",
                    "The nearest stop was a straight line away, and my van doesn't drive straight lines.",
                ],
            },
            "you": {
                "text": (
                    "You get a few van days a month, so every detour is expensive. "
                    "And the nearest place to empty a tank is rarely the cheapest. "
                    "The one twice as far can sit on the road you were taking anyway. "
                    "The nearest one can be forty minutes the wrong way down a lane. "
                    f"{WORDMARK} says when your sink-and-shower tank needs emptying. "
                    "It sorts the emptying stops by how far off your route they are. "
                    "So you empty it at the stop that costs twenty minutes, not the day."
                ),
                "hooks": [
                    "If your van gets four days a month, detours are expensive.",
                    "Your van doesn't travel in straight lines, and maps do.",
                    "A van detour of forty minutes can eat a quarter of your month.",
                    "Your forty minute van detour costs more than forty minutes.",
                ],
            },
        },
    },
    {
        # Written against the loosened rules, and it uses all of them: a
        # sixteen-word opener, a turn that carries its payoff instead of
        # being the name alone, no authorship claim (the `demo` frame does
        # not tell anybody's anecdote), and a second name drop in the close.
        # None of this was expressible a revision ago.
        "story_id": "ferry_booked_for_sunday",
        "resource": "fresh", # "four days" is what the van holds for one person; "two" is what it
        # holds once somebody else is aboard. Same tank, two true counts --
        # declared, so the drift check knows this one legitimately varies.
        "facts": {"day": None},
        "asserts": ["names the day the trip has to end", "learned use rates"],
        # The compression test (`law.belief`): you think X, actually Y,
        # so you need Z. One changed belief per video, declared before prose.
        "belief": {
            "thinks": "Booked days hold when someone else joins the trip.",
            "actually": "Four days count on one person washing; two of you halve the fresh water.",
            "needs": "To know which day the water ends before the ferry is booked",
            "costs": "The booked trip stood or fell on a guess.",
            "asks": "Which day would my water end if someone joined?",
            "does": "Names the day the fresh water ends, before booking.",
            "proof": "The number of days drops as the crew grows.",
            "next": "You book the Sunday crossing with Friday's emptying already planned.",
            "reveals": "one extra person halves every number you had",
            "emotion": "alarm",
        },
        "tellings": {
            "demo": {
                "text": (
                    "What happens to your van's four days when somebody else gets in? "
                    "That's Friday, and nothing warns you. "
                    "Those four days assume one person washing, and there's two of you. "
                    "So the fresh water halves, and it goes days before the boat does. "
                    f"{WORDMARK} works out how many days your water will last. "
                    "That's two nights it takes off, and it names the Wednesday the water ends. "
                    "Now you fill up on the Wednesday and still make the Sunday boat with days to spare."
                ),
                "hooks": [
                    "What did you book the ferry home for, before counting the van?",
                    "What does a second person in the van do to your days?",
                    "Do your van's four days survive somebody else getting in?",
                    "Does your van still make Sunday with somebody else on board?",
                ],
            },
        },
    },
]


# --------------------------------------------------------------------------
# Self-check
# --------------------------------------------------------------------------
#
# This is where a bad telling has to fail, because this is the file somebody
# just edited. Everything here is a property of the prose: the renderer
# cannot fix a paragraph and the gate in `scripts.py` should never be the
# first thing to notice one.

# The name is the resolution, and the resolution is never the last thing
# said: "...so I built Vantera to do it. / Now I know before I leave."
# Stated in sentences rather than as a fraction of runtime, deliberately -- a
# fraction is a property of how fast the voice happens to read, and the
# author is choosing a sentence, not a timestamp. In practice this lands the
# name at 65-85% of the body.
BRAND_BEAT = (-2, -3)

# A SECOND drop is allowed, in the last sentence only. One drop total meant
# every viewer whose attention lapsed for one sentence -- or who is watching
# muted and misses the spoken half -- got the whole video and never caught
# the name. The brand card carries the first one, the close carries the
# second, and the end card carries the third; that is three chances to
# remember a word they have to type into a store search later. Anywhere
# other than the last sentence and it stops being a close and starts being
# an advert repeating itself.
MAX_BRAND_MENTIONS = 2

# Sentence one is the autoplay frame, the loop target, and the only thing set
# in display type. Was 13, which the corpus's own best openers brushed
# against -- "Best spot I ever parked the van, and on night two I left" is
# exactly 13, and a rule the good copy only just clears is rejecting good
# copy you never wrote. 16 fits at the new HOOK_FILL without stepping the
# type down to unreadable.
MAX_OPENER_WORDS = 16

# The turn. Was 8, which forced it to be the name and nothing else ("So I
# built Vantera.") -- and that was an overcorrection. The fault it was
# fixing was real: "So I built Vantera to keep that sum for me" buries the
# payoff under a subordinate clause, and the clause was always the vague
# half ("to do the sum", "to keep that number"). But the anti-abstraction
# law now catches exactly that, per sentence, and it catches it better than
# a word count does -- a turn that carries its payoff WITH ITS NOUNS ("So I
# built Vantera to count all three tanks against what I actually use") is
# the strongest sentence in the video and the eight-word cap made it
# illegal. 14 leaves room for the payoff clause and not for a paragraph.
MAX_TURN_WORDS = 14

# --------------------------------------------------------------------------
# Rules about the BANK rather than about a telling
# --------------------------------------------------------------------------
#
# Everything else in this file judges one paragraph, and a file of individually
# excellent paragraphs can still be a bank of one video posted two hundred
# times. Nobody notices that while writing -- you are looking at the story in
# front of you -- and the viewer notices it on their second video.
#
# The measurement that put these here: eight stories resolved on some version
# of "it counts the water, the battery and the gas", and thirty-two of fifty
# tellings opened their fourth sentence on "And" or "That". Both passed every
# per-telling gate.

# How many different stories may share one content-word phrase. The turn is
# exempt -- "So I built Vantera." is deliberately identical in all fifty. Any
# OTHER phrase in three stories is a stock sentence, and a stock sentence is
# what a viewer recognises as an advert on the second video they see.
#
# **The count is scoped within tier and format**, and that scoping is the one
# thing that lets the volume tier exist. A viewer meets a bank as a feed, and
# what reads as an advert is the SAME KIND of video saying the same sentence:
# four founder anecdotes resolving on "it counts the water, the battery and
# the gas" is a template with four coats of paint. Two hundred scenario demos
# sharing a skeleton is a format -- the same way every episode of a cooking
# show shares one -- and holding those to a bank-wide count would have made
# the tier that has to carry a hundred posts a month structurally illegal.
# What still has to vary inside a format is the OPENING, which is the only
# sentence most viewers ever see, and that is `MAX_OPENER_SHARE` plus the
# per-scenario opener check in `scenario_demos.py`.
MAX_STORIES_PER_PHRASE = 2

# How much of the bank may open a given sentence on the same word. The
# connectives ARE the frame (see FRAMES), so a corpus where a third of the
# tellings pivot on "And" has three frames pretending to be four.
#
# Discourse connectives are EXEMPT, and they have to be: sentence two is
# required to open on one (see `demo`), and half the sentences after it earn
# their linkage the same way. Counting "So"/"And"/"But" against a variety
# cap set this rule fighting the linkage rule -- two gates, opposite
# instructions, and the copy caught in between. What this is actually for is
# the shape a writer falls into unawares ("Turns out", "Nobody", "Every"),
# so it counts only the words that were a choice.
MAX_OPENER_SHARE = 0.25


# Episodic numbers a story states about itself. Retellings vary the frame;
# they never vary the facts. A story that is "night two" in one telling and
# "day three" in another reads as invented, which is fatal to a format whose
# entire credibility is that it happened.
#
# Declared rather than inferred, on purpose: "one day on the screen" is a
# reading, not a date, and an inference rule cannot tell the two apart. What
# is inferred is reported as a warning below, so undeclared drift still
# surfaces without failing a build over a false positive.
FACT_NOUNS = ("day", "night", "week", "year", "month", "trip", "grand",
              "litre", "hour", "shower")
_NUMS = ("one", "two", "three", "four", "five", "six", "seven", "eight",
         "nine", "ten", "eleven", "twenty", "thirty", "forty", "fifty",
         "hundred", "thousand")
_FACT_RE = re.compile(
    rf"\b({'|'.join(_NUMS)})\s+({'|'.join(FACT_NOUNS)})s?\b"
    rf"|\b({'|'.join(FACT_NOUNS)})s?\s+({'|'.join(_NUMS)})\b", re.I)


def stated_facts(text: str) -> set[tuple[str, str]]:
    """The (noun, number) pairs a telling asserts about its own story."""
    out = set()
    for m in _FACT_RE.finditer(text):
        g = [x for x in m.groups() if x]
        num, noun = (g[0], g[1]) if g[0].lower() in _NUMS else (g[1], g[0])
        out.add((noun.lower().rstrip("s"), num.lower()))
    return out


def stories() -> list[dict]:
    """Every telling, flattened, with the owner's ground truth folded in.

    **Sign-off is not a flag in this file any more.** It used to be
    `draft: True` next to the paragraph, which is the model marking its own
    homework: whoever wrote the story also wrote whether it had been
    confirmed. It now comes from `content/owner/vantera/stories.json`, which
    is the owner's file, lives in git, and is the only place a `signed: true`
    can be typed. Phase 0.4.

    **Only an anecdotal frame can be unsigned.** The flag means "a person has
    not yet confirmed this happened to them", and that question only exists
    for a telling that claims it did. A `you` or `demo` telling asserts
    nothing about anybody's trip -- it describes a situation van owners are
    in and a screen that answers it -- so there is nobody to sign it off and
    nothing for a signature to mean. Blanket-drafting the whole story held
    those back too, which is what made a default `batch build` render zero
    videos out of a corpus of fifty tellings.

    `cast`, `timeline` and `facts` come from the same registry, so the gate,
    the generator and the judge are all looking at one set of facts rather
    than three readings of the same paragraph.
    """
    return [register_gate.story_record(
                s["story_id"], frame, t["text"],
                hooks=t.get("hooks", ()), asserts=s["asserts"],
                resource=s["resource"], belief=s.get("belief"))
            for s in STORIES
            for frame, t in s["tellings"].items()]


def demo() -> None:
    """Every telling must read as one person talking, before anything renders."""
    seen = set()
    for s in STORIES:
        assert s["story_id"] not in seen, f"duplicate story {s['story_id']}"
        seen.add(s["story_id"])
        assert s["resource"] in {"fresh", "grey", "power", "propane"}, s["resource"]
        assert s["asserts"], f"{s['story_id']} names no real capability"
        assert s["tellings"], f"{s['story_id']} has no tellings"

        # THE COMPRESSION TEST, at authoring time. Every story declares what
        # it changes before any prose exists; `law.belief` re-checks on the
        # spec, but a story written without one should die here, where the
        # fix is finishing the sentence rather than debugging a gate.
        bel = s.get("belief") or {}
        missing = [k for k in ("thinks", "actually", "needs")
                   if not str(bel.get(k) or "").strip()]
        assert not missing, (
            f"{s['story_id']} has no compression ({', '.join(missing)}): "
            "declare You think X, But actually Y, So you need Z first")
        long = {k: len(str(bel[k]).split())
                for k in ("thinks", "actually", "needs")
                if len(str(bel[k]).split()) > 14}
        assert not long, f"{s['story_id']} compression clauses run over 14 words: {long}"

        for frame, t in s["tellings"].items():
            where = f"{s['story_id']}/{frame}"
            assert frame in FRAMES, f"{where}: unknown frame"
            beats = beats_of(t["text"])

            # A story is six to eight sentences: the moment, the culprit, how
            # it works, the cost in nights, the turn, and the outcome said
            # with its nouns. Fewer is a slogan; more is a list, and a list is
            # what this rewrite exists to stop.
            assert 5 <= len(beats) <= 8, f"{where}: {len(beats)} beats"
            # The ceiling was 95 and some stories genuinely need the extra
            # clause -- a winter battery telling has to say what the heater
            # does before the number means anything. In practice
            # `scripts.MAX_EFFECTIVE_WPS` binds first (~88 words at seven
            # sentences), so this is the outer wall, not the working limit.
            words = len(t["text"].split())
            assert 55 <= words <= 110, f"{where}: {words} words"

            # Sentence one is the autoplay frame and gets set in display type
            # over footage. Past about thirteen words `cards` has to set it
            # small enough that nobody reads it in the first second, which is
            # the only second that matters.
            assert len(beats[0].split()) <= MAX_OPENER_WORDS, (
                f"{where}: opener is {len(beats[0].split())} words"
            )

            # **Sentence two must open on a connective or a pronoun.** This is
            # the structural rule that makes hook swapping safe: every
            # alternate opening is followed by this sentence, so if it hands
            # off from anything, the four openings are all coherent by
            # construction rather than by four separate strokes of luck.
            assert CONNECTIVE.match(beats[1].strip()) or BACKREF.search(beats[1]), (
                f"{where}: sentence two must hand off: {beats[1][:46]!r}"
            )

            # The name: the turn, second or third from last, and optionally
            # once more in the closing sentence -- nowhere else.
            at = [i for i, b in enumerate(beats) if WORDMARK in b]
            assert 1 <= len(at) <= MAX_BRAND_MENTIONS, (
                f"{where}: name appears {len(at)} times"
            )
            assert at[0] - len(beats) in BRAND_BEAT, (
                f"{where}: name at sentence {at[0] + 1} of {len(beats)}"
            )
            for extra in at[1:]:
                assert extra == len(beats) - 1, (
                    f"{where}: the second name drop belongs in the closing "
                    f"sentence, not at sentence {extra + 1} of {len(beats)}"
                )
            # Authorship is a claim about an anecdote, so it is required of
            # the frames that tell one and optional of the frames that do
            # not -- see ANECDOTAL.
            if frame in ANECDOTAL:
                assert BUILDER.search(beats[at[0]]), (
                    f"{where}: an anecdotal frame's turn must claim "
                    f"authorship: {beats[at[0]]!r}"
                )
            # ...and it is that sentence and nothing else. The outcome goes in
            # the next one, where it has to be said with its nouns.
            assert len(beats[at[0]].split()) <= MAX_TURN_WORDS, (
                f"{where}: the turn carries a clause: {beats[at[0]]!r}"
            )
            assert not COMMISSIONED.search(t["text"]), (
                f"{where}: 'got/had {WORDMARK} to ...' reads as commissioning "
                f"an app that already existed"
            )

            # Van vocabulary a stranger cannot resolve is explained in the
            # same breath it is used in -- the sentence that FIRST says
            # "grey tank" is the sentence that has to say sink or shower.
            for term, glosses in NEEDS_GLOSS.items():
                first = next((b for b in beats if term in b.lower()), None)
                if first is not None:
                    assert any(g in first.lower() for g in glosses), (
                        f"{where}: {term!r} is used before it is explained "
                        f"(its first sentence needs one of {glosses}): {first!r}"
                    )

            # Nothing dodges its nouns. Per sentence, because that is the unit
            # a viewer either can or cannot draw.
            for b in beats:
                assert not abstraction_fault(b), f"{where}: {abstraction_fault(b)}: {b!r}"

            # Every sentence follows the one before it.
            for a, b in zip(beats, beats[1:]):
                assert linked(a, b), f"{where}: {b[:46]!r} does not follow"

            # An alternate opening has to hand off to sentence two AND be
            # about this story -- the hand-off is nearly free once sentence
            # two starts on a connective, so the real check is that the hook
            # shares a noun with the paragraph it opens.
            body = content_words(t["text"])
            rest = {g for b in beats[1:] for g in trigrams(b)}
            for h in [beats[0]] + list(t.get("hooks", [])):
                assert len(h.split()) <= MAX_OPENER_WORDS, f"{where}: hook too long: {h!r}"
                assert WORDMARK not in h, f"{where}: hook names the app"
                # Cold-legible on its own: somewhere to stand, something at
                # stake, and nothing pointing at context nobody has.
                assert not DEICTIC0.match(h.strip()), f"{where}: deictic hook: {h!r}"
                assert VAN.search(h), f"{where}: sentence one does not say van: {h!r}"
                assert QUANT.search(h) or STAKES.search(h), (
                    f"{where}: hook has no quantity or stake: {h!r}"
                )
                assert not abstraction_fault(h), f"{where}: {abstraction_fault(h)}: {h!r}"
                # An alternate opening replaces sentence one, so it must not
                # repeat a phrase from the sentences that follow it -- that
                # is the video saying the same thing twice in eight seconds.
                assert not (trigrams(h) & rest), (
                    f"{where}: hook repeats the body: {h!r}"
                )
            for h in t.get("hooks", []):
                assert linked(h, beats[1]), f"{where}: hook leads nowhere: {h[:46]!r}"
                assert content_words(h) & body, f"{where}: hook is off-topic: {h[:46]!r}"

            # Register.
            assert not STORE_TERMS.search(t["text"]), (
                f"{where}: store terms {STORE_TERMS.search(t['text']).group(0)!r}"
            )
            for h in t.get("hooks", []):
                assert not STORE_TERMS.search(h), h

    # ---- the bank, not the telling -------------------------------------
    flat = stories()

    # No phrase belongs to more than two stories -- WITHIN one tier and one
    # frame. A founder anecdote and a scenario demo are two different kinds of
    # video and a viewer does not meet them as the same thing; what reads as a
    # template is three of the SAME kind of video saying one sentence. See
    # MAX_STORIES_PER_PHRASE for why the volume tier could not exist without
    # this scoping.
    said_in: dict[tuple, set[str]] = {}
    for t in flat:
        bucket = (register_gate.CFG.tier_of(t["frame"]), t["frame"])
        beats = beats_of(t["text"])
        # Only the TURN is exempt -- "So I built Vantera." is deliberately
        # identical in every telling. A closing sentence that happens to
        # name the app as well is ordinary copy and is held to the same
        # stock-phrasing cap as everything else; exempting it by looking for
        # the wordmark anywhere would have handed every telling a free pass
        # on its most important sentence the moment the second drop was
        # allowed.
        turn = next((i for i, b in enumerate(beats) if WORDMARK in b), None)
        for i, b in enumerate(beats + list(t["hooks"])):
            if i == turn:
                continue
            for g in trigrams(b):
                said_in.setdefault((bucket, g), set()).add(t["story_id"])
    stock = sorted(((len(s), " ".join(g), f"tier {b[0]} {b[1]}", sorted(s))
                    for (b, g), s in said_in.items()
                    if len(s) > MAX_STORIES_PER_PHRASE), reverse=True)
    assert not stock, (
        "stock phrasing -- these say the same thing in "
        f"{stock[0][0]} different stories of one kind:\n  "
        + "\n  ".join(f"{n}x {g!r} in {where}: {ids}"
                      for n, g, where, ids in stock[:5])
    )

    # No shape belongs to more than a quarter of the bank. Position 0 is
    # exempt: it is swapped by `hooks` anyway and judged on its own terms.
    # Discourse connectives are exempt too -- sentence two is REQUIRED to
    # open on one, so counting them here set this gate against the linkage
    # rule. What is left is the words a writer chose freely.
    for pos in (1, 2, 3):
        openers = Counter(
            w for w in (beats_of(t["text"])[pos].split()[0].lower().strip(",")
                        for t in flat)
            if not CONNECTIVE.match(w)
        )
        if not openers:
            continue
        word, n = openers.most_common(1)[0]
        assert n <= MAX_OPENER_SHARE * len(flat), (
            f"sentence {pos + 1} opens on {word!r} in {n} of {len(flat)} "
            f"tellings -- the connectives are the frame, so vary them"
        )

    # Facts hold across retellings. Declared facts are a hard failure;
    # anything else that looks like drift is reported, because "one day on
    # the screen" and "day one of the trip" are not distinguishable by rule.
    drift = []
    for s in STORIES:
        declared = s.get("facts", {})
        seen: dict[str, set[tuple[str, str]]] = {}
        for frame, t in s["tellings"].items():
            for noun, num in stated_facts(t["text"]):
                want = declared.get(noun, num)
                # `None` means "checked, and this noun legitimately varies" --
                # "two days left" is the story's fact, "one day on the screen"
                # is a readout, and no rule can tell those apart.
                if want is not None:
                    assert want == num, (
                        f"{s['story_id']}/{frame}: says {num} {noun}, but the "
                        f"story's fact is {want} {noun}"
                    )
                seen.setdefault(noun, set()).add((num, frame))
        for noun, vals in seen.items():
            if len({v[0] for v in vals}) > 1 and noun not in declared:
                drift.append(f"{s['story_id']}.{noun}: {sorted(vals)}")

    # The scoping is a narrowing, not a hole: three tellings of the SAME kind
    # sharing a phrase still has to be a failure, or the cap stopped existing
    # the day the second tier arrived.
    def _stock(records) -> list:
        counts: dict = {}
        for r in records:
            key = (register_gate.CFG.tier_of(r["frame"]), r["frame"])
            for g in trigrams(r["text"]):
                counts.setdefault((key, g), set()).add(r["story_id"])
        return [g for k, s in counts.items()
                if len(s) > MAX_STORIES_PER_PHRASE for g in [k[1]]]

    same_kind = [{"story_id": f"s{i}", "frame": "you",
                  "text": "The grey tank fills first."} for i in range(3)]
    assert _stock(same_kind), (
        "three tellings of one kind saying one sentence must still fail")
    across = [{"story_id": f"s{i}", "frame": f,
               "text": "The grey tank fills first."}
              for i, f in enumerate(("you", "demo", "founder"))]
    assert not _stock(across), (
        "one sentence in three DIFFERENT kinds of video is a format, not a "
        "template -- this is the scoping the volume tier needs")

    # The gates have to bite, or they are comments.
    assert BUILDER.search("So I built Vantera to keep that sum for me.")
    assert not BUILDER.search("So Vantera keeps that sum for me."), (
        "a sentence that does not claim authorship must not pass"
    )
    assert COMMISSIONED.search("So I got Vantera to count it for me."), (
        "commissioning grammar must fire"
    )
    assert STORE_TERMS.search("Free trial, cancel any time."), "store gate must fire"

    # The anti-abstraction law, in both directions. The sentences below are
    # the four the old corpus was full of and the four it could not write.
    assert abstraction_fault("I didn't know how long I had, so I did the sum.")
    assert abstraction_fault("It shows you the levels and that sort of thing.")
    assert abstraction_fault("Now I have the answer before I leave.")
    assert not abstraction_fault(
        "Now it gives me one number, which is how many days I can stay."), (
        "a number OF DAYS is the concrete version, not the banned one"
    )
    assert not abstraction_fault(
        "It counts the water and the battery against what I use.")
    # And sentence one has to say the word, not a cousin of it.
    assert VAN.search("Best spot I ever parked the van, and on night two I left.")
    assert not VAN.search("My water gauge read a third for two days, then empty."), (
        "a tank is not a world -- forty nouns satisfied the old WORLD gate "
        "and none of them told a cold viewer what this was about"
    )
    # Linkage: consecutive prose links, two sentences from different stories
    # do not. This is the check the whole rewrite turns on.
    assert linked("It wasn't the power that beat me, it was the water.",
                  "So I started writing down every fill.")
    assert linked("I drove home on day three.", "It wasn't the power.")
    assert linked("My partner says we've got two days left.", "I say four."), (
        "says/say is a pair no reader would question -- _stem must fold it"
    )
    assert not linked("I drove home on day three once with the battery still full.",
                      "Ferries book up solid in August."), (
        "two beats from different stories must not read as linked"
    )

    # Speech, not spelling. The bug that motivated the whole spoken/written
    # split: espeak reads "6d 0h" as "six DEE zero AITCH".
    assert speakable("6d 0h") == "6 days and 0 hours", speakable("6d 0h")
    assert speakable("150 L") == "150 litres"
    assert (speakable("Not the power â€” it was the water.")
            == "Not the power, it was the water.")
    for plain in ("The grey tank fills first.", "I had no idea", "day three"):
        assert speakable(plain) == plain, plain

    flat = stories()

    # THE SHARED TAXONOMY, and it BLOCKS. Everything above this line is a rule
    # Vantera worked out on its own; D1 to D7 are the ones the other two
    # engines worked out on theirs. Run over this corpus the first time they
    # found 136 things that had passed every check in this file: sixty-four
    # sentences left in the formal register, ten fragments with no verb in
    # them, and twenty-five alternate openings that moved the first person to
    # sentence two of a paragraph written in it.
    #
    # A gate that reports and does not block is a comment, so this is an
    # assert. `python register_gate.py` prints them one at a time when there
    # are enough to work through.
    found = register_gate.findings(flat)
    assert not found, "register: %d finding(s), first: %s" % (
        len(found), found[0])

    # Phase 0.4, structurally: sign-off is the owner's file, and a `draft`
    # key back beside the paragraph would be the model marking its own
    # homework again.
    for s in STORIES:
        assert "draft" not in s, (
            f"{s['story_id']} carries a `draft` flag. Sign-off moved to "
            f"content/owner/vantera/stories.json in Phase 0 -- it is a fact "
            f"about a person, and it belongs in the file that person owns.")
        assert register_gate.REGISTRY.story(s["story_id"]), (
            f"{s['story_id']} has no entry in the owner registry: no cast, no "
            f"timeline, no pinned numbers, nothing for the Story family to "
            f"check against and nothing for the generator to prose-ify.")

    unsigned = [t for t in flat if not t["signed"]]
    openings = sum(1 + len(t["hooks"]) for t in flat)
    print(f"stories ok - {len(STORIES)} stories, {len(flat)} tellings, "
          f"{openings} videos' worth of openings, register v"
          f"{register_gate.VERSION}")
    for d in drift:
        print(f"  NOTE: possible fact drift {d} - declare it in `facts` if real")
    if unsigned:
        print(f"  {len(unsigned)} anecdotal telling(s) unsigned and held out of "
              f"the bank.\n"
              f"  They are not failing: nobody has confirmed they happened. "
              f"See content/owner/vantera/pending_signoff.json.\n"
              f"  The other {len(flat) - len(unsigned)} "
              f"({'/'.join(sorted(set(FRAMES) - set(ANECDOTAL)))} frames) claim "
              f"nobody's anecdote and ship by default.")


if __name__ == "__main__":
    demo()
