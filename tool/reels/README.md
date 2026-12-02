# Content foundry

Generates short-form video (Reels / TikTok / Shorts) and carousels promoting
Vantera on the App Store. **Creation only** — nothing here posts, schedules or
distributes. Everything runs locally and free: no paid API is on any code path.

```bash
python tool/reels/selftest.py                 # the eight passes, before anything
python tool/reels/batch.py build --n 40       # 40 videos, 3-5 openings per body
python tool/reels/batch.py schedule --days 28 # the mixer: posting order, gates enforced
python tool/reels/batch.py insights           # daily: kill, clone, gate rates
python tool/reels/batch.py volume --check     # G4: the volume floor, or a red build
python tool/reels/batch.py quarantine         # legacy renders out of the bank, by stamp
python tool/reels/batch.py cta                # swap the CTA across the whole bank
python tool/reels/batch.py index              # rebuild content/manifest.csv
python tool/reels/batch.py report             # rank stories/frames/openings by pasted stats
```

`build` is resumable: anything already in `content/bank/` is skipped, so an
interrupted run or a larger `--n` picks up where it stopped. It quarantines
first, runs `selftest.py` second, and renders nothing if that fails.

**The rules are not in this directory.** They are in `../../../register/`, the
module Vantera, Endonem and Migraine Meta share, and `register_gate.py` is the
config that makes them Vantera's. `python register_gate.py` prints what the
corpus currently fails, one line at a time.

## What comes out

```
content/bank/<id>/video.mp4      1080x1920, 30fps, h264 high/crf18, ~25-30s, -14 LUFS, loops
                  cover.jpg      the finished hook card (lime)
                  cover_b.jpg    the real dashboard with the hook over it — the A/B
                  caption.txt    the story as post copy + comment prompt + hashtags
                  meta.json      the experiment cell (see below)
                  carousel/*.png 1080x1350 slides
content/manifest.csv             one row per video
```

## Two tiers, one honesty floor

Nothing ships that asserts what it cannot show. There are exactly two ways to
satisfy that, they are honest for different reasons, and they cost wildly
different amounts to produce:

| | **Tier 1 · anchor** | **Tier 2 · volume** |
| --- | --- | --- |
| what it is | an event, told by its owner, ending in what they got | a question, answered on screen |
| why it is honest | it happened | the event happens in the recording |
| supply | a person's life. 1-2 a week, forever | a parameter space. 3-4 a day |
| frames | `founder`, `consequence`, `you` | `demo`, and `scenario_demos.py` |
| its own gates | incident spine, deletion test at full strength, outcome noun | no first person anywhere, the question IS the cold open, a figure on the app between the turn and the end |
| where | `corpus.py` | `corpus.py` + `scenario_demos.py` |

The previous plan had one tier and it was Tier 1, which is why it produced
about fifty videos per app and then stopped: every video had to be a lived
anecdote, and real life produces anecdotes slowly. The correction was not to
loosen the standard. It was to notice that a screen recording proves its
claims by happening on screen, which is just as honest and not scarce.

**The deletion test is Tier 1 only** (`script.deletion_fault`), and that is a
scope rather than an exemption: an anchor is a causal chain and a demo is an
explanation. A demo's middle sentences are supposed to survive each other, so
running the strict test over one would be measuring the format. What replaces
it is the forward retell -- three checkpoints (`t2.question`, `t2.retell`)
that a viewer must be able to answer with the sound off.

**Tier 2 may not say I.** One first-person pronoun in a Tier 2 script is a
gate failure (`t2.person`), because the drift is always the same drift, from
here is the week to here is my week, and it happens one word at a time.

## The one idea

**Every script is a story somebody wrote, start to finish, as one paragraph.**

That is the whole architecture, and it is a correction. The previous engine
assembled each video from independent pools — a hook pattern, a pain line, a
number card, a claim, an offer — and then ran twenty gates over the result.
It produced videos like this:

> Day three. Full battery. Driving home anyway. / The one place you needed the
> map, the phone had no signal. / 7 litres a day. Day six, that tank sends you
> home. / No signal changes nothing. Everything computes right on the phone. /
> This app is called Vantera. / One logged water fill moves the estimate more
> than anything else you do. / No charge today. Cancel any time in Settings.

Seven sentences, five unrelated topics, no causal chain, store terms read
aloud, and a cold viewer learns nothing. **No gate can fix that**, because a
sentence written for one video and a sentence written for another cannot be
made to follow from each other after the fact. Coherence is not a property
you check. It is a property you write.

So `corpus.STORIES` holds hand-written paragraphs, `beats_of` splits them at
sentence boundaries, and sentence N+1 follows sentence N because a human
wrote it after sentence N. Everything else in the pipeline got smaller.

## The shape of a story

Six moves, every one of them holding its nouns:

```
the moment, in a van  ->  the resource that actually did it, named
  ->  how it works and why nothing warned you  ->  the cost in nights
  ->  so I built Vantera.  ->  what it counts, and the days it gives back
```

```
I drove the van home on day three with a full battery.
Not the power, it was the fresh water that beat me.
That's two of us showering, and the water tank was gone by then.
I lost four nights that summer to a tank I never measured.
So I built Vantera.
It counts the water and the battery against what I actually use.
Now it gives me one number: how many days I can stay.
```

Rules the shared gate enforces on every telling (`register_gate.findings` --
see **Where the rules live**):

* **Sentence one says the word `van`.** Not a synonym, not a cousin: it is
  how the right viewer self-selects, it is the search term the video rides,
  and it is the only thing that tells a cold viewer what world they are in
  before sentence two. ≤16 words, plus a quantity or something at stake.
* **Sentence two opens on a connective or a pronoun.** This is what makes
  hook swapping safe: every alternate opening is followed by this sentence,
  so all four openings are coherent by construction rather than by luck.
* **Nothing dodges its nouns** — see the law below.
* **Van vocabulary is glossed in the breath it is used in.** The sentence
  that first says "grey tank" is the sentence that says "the one the sink
  and shower drain into". A gloss four sentences later arrives after the
  viewer has already decided they are not the audience.
* **The turn is its own sentence**, second or third from last, ≤14 words —
  room for the payoff clause *said with its nouns* and not for a paragraph.
  The anti-abstraction law, not a word count, is what keeps that clause from
  being the vague half. **Which sentence it is comes from the frame table**
  in `register/apps/vantera.json`: `founder` and `consequence` say "So I built
  Vantera." because claiming authorship is what makes it a founder story, and
  `you` and `demo` say "This is Vantera." because they claim nobody's anecdote
  — and because a synthesised voice may not say "I built" at all, which is
  **The voice decision** below.
* **The name lands once, or twice.** The turn always; the closing sentence
  optionally. One drop meant a muted viewer who blinked at that beat left
  without the word they have to type into a store search. Only the turn
  gets the brand card — two cards in three sentences is a slate show.
* **No price, trial or store terms in the body.** That is the end card's
  whole job; the audited bank said it in both places and the second one
  turned a story into an advert.
* **Somebody is in sentence one** — an I, a you, or a named person. A
  scroller is evaluating a *person*, and "A new van is a stranger with four
  tanks in it" is a sentence about a category. Thirty-four openings in this
  corpus had nobody in them.
* **A "so" has to be earned.** A sentence claiming causation shares a noun or
  a person with something before it. Counting connectives is not enough —
  that is the gate a pool-based assembler passes by typing "So".
* **The ending may not re-perform the premise.** A video that opens on a
  ferry booked for Sunday does not close by telling you to book the Sunday.
* First person is *wanted* — the founder voice is the format, and it is the
  one thing a competitor cannot copy. What it needs is a person for it to be
  true of: see **Ground truth**.

## The anti-abstraction law

The rule this rewrite exists for, and it replaced the jargon blocklist rather
than joining it. The old gate banned product words — "your number", "the
verdict", "estimate" — so the copy learned to write *around* its nouns:

> I didn't know how long I had. / So I built it to do the sum. / Now I have
> the answer.

Three sentences, no jargon, every gate green, and not one of them is a
picture anybody could draw. So the ban moved. Naming things is required now
and dodging them is the fault (`corpus.abstraction_fault`, applied per
sentence in both `corpus.demo` and `scripts.check`):

* **Banned outright**: thing, stuff, anything, something, resources, levels,
  usage. If a sentence survives having its nouns deleted, it was never
  concrete enough to ship.
* **Banned without their referent**: "the sum", "the maths", "the answer",
  "the number" — legal exactly when the same sentence names a resource or a
  quantity. "one number: how many days I can stay" passes; "now I have the
  answer" does not.
* **The test for every line**: could a viewer draw a crude picture of it?
  *"I left the best spot of the year because my grey tank was full"* —
  drawable. *"I left because I didn't know how long I had"* — not drawable,
  not shippable.

## Frames, openings, and where the bank size comes from

A **frame** is a retelling, not a beat swap. It rewrites every connective in
the paragraph, because the connectives *are* the frame:

| Frame | Brief |
| --- | --- |
| `founder` | I hit this, I got tired of it, so I built the thing. Past tense, first person. |
| `you` | You already know this feeling. Second person throughout, no anecdote. |
| `consequence` | Open at the bad ending and backfill the cause. |
| `demo` | Narrate what is on screen as the story's answer. Present tense. |

**26 stories × 2-3 tellings × 3-5 openings.** The honest lever for more is
writing another telling. There is no dedup, no reuse cap and no score — every
candidate is hand-written, so there is nothing to rank and uniqueness is
structural (the id is `story__frame~hN`).

That is the whole of Tier 1 and it is not where the volume comes from. See
**Scenario demos** below.

**`you` and `demo` are where volume comes from.** They describe a situation
van owners are in and a screen that answers it; nothing in them happened to
anybody, so nobody has to sign them off and nothing stops the corpus growing
by another twenty-five of them. Founder anecdotes stay scarce and true,
which is the only state in which they are worth anything.

Openings are the A/B unit, and every body deals **three to five** of them
(`scripts.hooks_for`), capped by what its author actually wrote — four
alternates per shipping telling, so five is reachable — and deterministic in
the body id so two runs deal the same hand. Siblings share
`body_id`, differ only in beat 0, and reuse the parent's rendered body
segments, so five openings cost one body render plus five hook segments.

It was a fixed four, and before that a fixed one. Both are the same mistake at
different sizes: a constant is not an experiment. Every body spending exactly
the same on openings means `report`'s by-body table is one number repeated,
whether the opening is the thing carrying that video or the thing killing it.
The first sentence is most of the variance in whether a video gets watched and
the only part of it testable for the price of one segment.

**A batch deals one alternate every third slot** (`scripts._spread`), with
at least `MIN_SIBLING_GAP` videos between a body and any of its openings.
The rule used to be "every distinct body before any alternate", which meant
the fifty-first video was the first hook test ever posted and a `--n 20`
batch contained no experiment at all. A twelve-video batch is now eight
stories plus four openings of stories it already has, and no follower sees
the same seven sentences twice in two days.

## Two rules about the bank rather than the telling

Every other gate judges one paragraph, and a file of individually good
paragraphs can still be one video posted two hundred times. Nobody sees that
while writing — you are looking at the story in front of you. The viewer sees
it on their second video. Both of these are in `corpus.demo`:

* **`MAX_STORIES_PER_PHRASE = 2`** — no content-word 3-gram may appear in
  three different stories. The turn is exempt and deliberately identical.
  This caught eight stories resolving on some version of *"it counts the
  water, the battery and the gas"*: every one passed every per-telling gate,
  and the payoff — the sentence the whole story exists to reach — was stock.
  Each is now specific to its own culprit ("it prices the gas bottle against
  the forecast", "it learns what a shower costs in this van").
* **`MAX_OPENER_SHARE = 0.25`** — no first word may open a given sentence in
  more than a quarter of tellings. Thirty-two of fifty opened their fourth
  sentence on "And" or "That". The connectives *are* the frame, so a corpus
  that pivots one way has three frames pretending to be four. **Discourse
  connectives are exempt from the count**: sentence two is *required* to
  open on one, so counting them here set this gate against the linkage rule
  and left the copy stuck between two contradicting instructions. What it
  counts now is the shape a writer falls into unawares — "Turns out",
  "Nobody", "Every".

## Ground truth

**Nothing downstream can be true if the true things never enter the system.**
Two owner-written files, both in git, both outside the code:

```
content/owner/vantera/owner_facts.json      every first-person claim the engine may make
content/owner/vantera/stories.json          per story: cast, timeline, pinned numbers, scene, sign-off
content/owner/vantera/pending_signoff.json  the queue (generated: register_gate.py --queue)
content/owner/vantera/pending_scenes.json   the other queue (register_gate.py --scenes)
```

**Two debts, and they are not the same debt.** `pending_signoff.json` asks
whether a story HAPPENED — one word, and it ships. `pending_scenes.json` asks
whether anybody wrote down what it looked like: when, where, who, what they
did, what it cost. A story whose notes are a summary cannot be *generated* at
all, because a generator handed bullets returns bullets and the invention ban
means it may not fill the gaps in. That blocks writing new tellings and
nothing else — every paragraph in `corpus.py` was written by a person — which
is exactly why the debt is easy to carry forever without noticing. All 26
stories are one field short, and it is the same field: nobody was ever asked
`where`.

`owner_facts.json` is the registry the model may **cite** and may never
**author**. "I built Vantera" is in it and is true — the evidence is this
repository. "I own a campervan" is in it as `true: null`, meaning written down
and not confirmed, and until somebody sets it to `true` no telling may say "my
van". That is one field, deliberately: confirming a fact about a person should
cost a person ten seconds and cost a model nothing less than a person.

`stories.json` is the skeleton the engine is allowed to prose-ify — who was
there, what happened in order, and the numbers, pinned. Retellings vary the
frame and never the facts, and `story.facts` fails a telling that says sixty
litres where the story says forty.

**Sign-off used to be `draft: True` next to the paragraph**, which is the
model marking its own homework: whoever wrote the story also wrote down
whether anybody had confirmed it. It is a `signed` field in `stories.json`
now. All 27 anecdotal tellings are unsigned and held out of the bank — not
because they fail anything, but because nobody has said they happened. They
are listed with their bullets in `pending_signoff.json`, and signing one is
reading a page and typing one word.

`you` and `demo` tellings are not held back with them. They claim nobody's
trip, so there is nobody to sign them off and nothing a signature would mean.
They are 30 tellings — 120 videos at four openings each — and **that is the
bank until somebody signs an anecdote.** It is the right shape: founder
stories stay scarce and true, and the frames that need no lived experience
carry the volume.

## The voice decision

A stock synthetic voice saying "I built" is banned outright. It is the
loudest lie a founder-story format can tell and nothing downstream can undo
it. `register/apps/vantera.json` records the decision — option **c**: TTS is
reserved for the frames that claim nobody's anecdote, and anecdotal frames
are caption-only until the owner records them — and `str.voice` enforces it
rather than trusting the config to have been set correctly. Recording the VO
is one edit, adding those frames to `owner_recorded_frames`, and nothing else
changes.

## Where the rules live

**Not here.** Vantera, Endonem and Migraine Meta each learned "sound like a
person" separately and each learned a different half of it — the
speaker-switch bug was fixed in Vantera, reappeared in Endonem, reappeared in
Migraine Meta. So the rules are one module, beside the three repos:

```
../register/register.py    D1-D7: verbs, causation, trailers, narrator, formal
                           register, rhythm, surfaces, the deletion test,
                           adjacency, biography
../register/script.py      cold.* story.* hon.* str.* — the families that need a
                           spec, an app's vocabulary and the owner's registry
../register/spec.py        the schema, the paragraph hash, the provenance walk
../register/cutter.py      paragraph -> beats -> pictures -> frame text, one way
../register/owner.py       the two registries above
../register/generate.py    what the generator is given, and the judge
../register/apps/*.json    the only per-app config there is
../register/fixtures.json  82 fixtures: every defect this project has caught,
                           each naming the gate that has to reject it
```

`register_gate.py` is Vantera's whole share of it: a config lookup and two
call sites. **A rule that lives in a wrapper is a rule the other two repos
get to rediscover**, so there are none in this directory.

What stays in `scripts.check` is the arithmetic only this repo can do: how
long the video runs against a real voice's measured speed, whether any beat
is longer than one picture can hold, and the effective words per second
including the CTA tail.

**The judge is on by default** (`--no-judge` skips it, knowingly). It asks the
local `opencode` CLI (ox-alpha) the four questions a regex cannot: what earlier sentence
causes each sentence, and whether any middle one can be deleted without the
paragraph breaking; what sentence one is about, read alone; what the person
did differently at the end and whether it was possible in the world the
opening set up; and whether any line describes the app rather than what the
person walks out with. It is content-addressed, so a re-run on unchanged copy
costs nothing, and an unreachable CLI **raises** — a filter that sometimes
silently does not run is worse than no filter.

**A gate without a firing fixture is a comment.** Every rule above has a real
string in `fixtures.json` that it must reject and, as importantly, a passing
twin: a rule that rejects good copy gets relaxed by whoever is trying to ship,
and then it is not a rule.

**Exemplars teach harder than rules.** `selftest.py` pulls every quoted
examples out of this README, `corpus.py`, `scripts.py` and `content_engine.md`
and runs every one through the gate, then sweeps every CTA line, comment
prompt, frame brief and turn sentence as well. A brief that says
"kitchen-table speech" and then demonstrates a poster teaches the poster.

## Pacing, measured rather than guessed

`common.py` holds **one** duration model that both the gate and the renderer
use, and `render.demo` synthesises a probe and fails if the two drift by more
than 8%. That assert earned its place immediately: `WORDS_PER_SEC` was 3.2,
measured on the old doc-register corpus, and conversational sentences full of
contractions actually synthesise at **3.81**. The gate had been pricing every
video 17% longer than it rendered.

The targets: **≤3.2 effective words/sec** including the CTA, 20–35s total,
captions clause-shaped at ≤17 chars/sec with nothing under 0.4s. Tellings
price at 30–34s against the slowest voice and render at 27–31s depending on
which one they draw.

**Both pacing numbers were corrections of a correction.** The audited bank
ran 3.1 words/sec with ~0.07s of real silence between lines and was too fast
to follow; the fix — Kokoro at 0.90, `BEAT_PAD` at 1.15, a 2.7 ceiling —
overshot. A pad is paid once per beat, so 1.15 on a seven-sentence script is
eight seconds of air in a thirty-second video, and 0.90 is the setting that
makes a synthetic voice sound most synthetic: it stretches phonemes without
adding any of the breaths a slow human speaker uses. Slow did not read as
clear. It read as low energy, which is a scroll-away.

So the voice runs at **1.0** and `BEAT_PAD` is **0.6** (~0.32s of real
silence after the crossfade). Comprehension comes from the gap between
sentences and from copy that carries its own connectives, not from dragging
the words inside them. `PAYOFF_PAD` still gives the name drop its hold —
that is the one beat that has to be remembered rather than followed.

**The duration model prices a beat as `words / rate + a constant`**, and it
used to price it as a rate alone. A beat is one utterance and an utterance
opens and closes more slowly than it runs through its middle, so a rate
measured across a whole corpus at once is accurate only for the average
sentence length in it — and increasingly wrong the shorter the sentences
get, which is exactly what the loosened register produces. One telling of
six-to-nine-word sentences priced 23.9s and rendered 30.7s.

**The six voices are not one timing.** On the same calibration line they
span 2.89 (`bm_george`) to 3.78 (`af_sarah`) words a second, and `render`
picks one from a seed the gate never sees — the same telling is 26.9s in
one voice and 30.7s in another. So `WORDS_PER_SEC` is the *slowest* voice's
rate: `MIN/MAX_SECONDS` is a band a video must not leave, and a ceiling
checked against the average voice is one that half the bank walks through.

Consequence: the effective-words/sec ceiling can no longer fire — the
arithmetic tops out near 2.8 inside the length band. It is kept as a target
for whoever next changes the voice speed or the pad, and `scripts.demo`
exercises it against a lowered ceiling and asserts it is inert at 3.2, so
the day that stops being true a test says so.

## Pipeline

| Stage | File | Notes |
| --- | --- | --- |
| Ground truth | `content/owner/vantera/` | owner facts, story notes, sign-off |
| Ground truth | `content/scenario_outcomes.json` | what the app answered per configuration — the only figure a demo may quote |
| Rules | `../register/` | the taxonomy, the cut, the schema, the judge — three apps share it |
| Stories | `corpus.py` | the hand-written paragraphs, both tiers |
| Tier 2 | `scenario_demos.py` | skeletons × configurations — where the volume is |
| Wrapper | `register_gate.py` | the config that makes the shared rules Vantera's |
| Assets | `assets.py` | Kokoro TTS model; CC0 b-roll from Pexels/Pixabay; CC0 music from Openverse |
| Type | `cards.py` | Pillow: hook overlays, karaoke word frames, CTA, covers |
| Scripts | `scripts.py` | bodies × openings -> cut -> check -> deal -> judge -> emit |
| Render | `render.py` | Kokoro -> per-beat ffmpeg segments (zoompan/xfade/karaoke/duck/SFX) -> `join_body` -> CTA concat |
| Feed | `mixer.py` | the scheduling gates, and G4's volume floor |
| Measurement | `insights.py` | kill/clone against per-account medians, gate reject rates |
| Front door | `batch.py` | quarantine / build / schedule / insights / volume / index / cta / report |
| Selftest | `selftest.py` | eight passes; `batch build` runs it and blocks |

Every module has a `demo()` that runs before it does any work.

## What makes a video not look generated

* **A person is talking, in one take.** Past tense, first person where a
  life is claimed, contractions, the occasional run-on. And the narration
  after the hook is ONE continuous synthesised take (`render.synth_take`),
  sliced into beats afterwards — per-sentence wavs glued at boundaries was
  the seven-clips sound.
* **The app is the punchline**, arriving once, near the end, on a card with
  the real store icon — because that icon is what the viewer has to
  recognise in a store search later.
* **Footage follows the words.** `screen_hint` maps a line's keywords to the
  app screen it should play over; `broll_class` maps it to the fetch query
  its footage came from. Nine classes, ordered so the **resource a line
  names beats the place it happens in** — the grey-tank line plays over a
  draining sink, not over the campsite it drained at. A line that names
  nothing photographable ("neither of you can prove it") holds the shot the
  hook opened on rather than cutting to a new subject for one sentence;
  that is 9% of pre-turn lines and it is what an editor would do. Before
  this there were six classes and no power, gas or grey among them, so a
  sentence about a gas bottle played over whatever the pool held.
* **The hook holds one unbroken shot** and lands complete on frame 0 — the
  autoplay frame is also the loop target, so it is never a partial sentence.
  It is set to **36% of frame height**, not the 52% it used to be: at half
  the frame the type and the footage were both hooks and they fought, and
  what a viewer saw was a text card with something moving behind it.
* **Type fills the frame and arrives**, fitted to a share of frame height,
  wrapped by least-squared-deviation so the rag is even, over a near-opaque
  band so the app's own copy never reads through it.
* **Every shot moves, every cut transitions.** B-roll drifts or Ken-Burns
  pushes; app footage gets an eased `zoompan` toward the hero number. Beat
  boundaries are crossfades via `join_body`; the only hard cut is body→CTA,
  which is the stream-copy point the retag depends on.
* **App footage runs at 1.6x, framed like a phone**, raised to 0.06–0.74 of
  frame so the caption band at 0.84 sits clear of the screen — text on text
  was a real defect in the audited bank.
* **Captions are karaoke**, clause-shaped, one PNG per word, timed across the
  measured wav by syllable weight. No aligner: the words are known.
* **Written and spoken are two strings.** espeak reads "6d 0h" as *"six DEE
  zero AITCH"*; `corpus.speakable` hands the voice "6 days and 0 hours".
* **The payoff beat is pinned to the days number.** The sentence right after
  the name drop is the answer arriving, so it plays over `home` whatever its
  keywords hint at — and `home` now outranks the gesture strips generally.
  The `*_drag` strips prove the number is live; the dashboard *is* the
  number, and ranking a finger on a slider above it lost the money shot to
  coin flips.
* **The last frame is the first frame**, so a rewatch costs nothing.
* Narration is on for every video. The unnarrated cohort (`SILENT_EVERY`) is
  off pending an unclosed ~5s length bug in the silent path — see the
  comment in `render.py`.

## App footage is the point

`content/frames/` comes from `film()` in `test/aso_shots_test.dart`, which pumps
the real app one video frame at a time and dumps a PNG sequence — no device, no
simulator. It is the one asset a competitor cannot copy.

```bash
flutter test test/aso_shots_test.dart --tags aso --run-skipped \
  --update-goldens --plain-name reels \
  --dart-define=VANTERA_API_URL=https://api.invalid
```

The teardown "failure" is the known pending-timer assertion (see
`screenshots/BRIEF.md`); the frames still land. Then delete `content/clips/` so
they re-encode.

## Filming more than one van

Those thirteen strips are one van: a duo, a 100 L tank, 400 W of solar, a
summer week of sun. Every video in the bank therefore cuts to the same
dashboard, which is fine while the bank is stories about one person and fatal
for the format that has to carry volume. A scenario demo says *two of you, a
60 L tank, a week of January light — watch the number* and is honest only if
the number on screen is that van's number, **computed rather than captioned**.

`scenarios.py` is the axis product: crew × sun × tank × power × heater, 162
configurations, each a real `VanState` and a real forecast week.

```bash
python tool/reels/scenarios.py                          # what would be filmed
python tool/reels/scenarios.py --write --only sun=winter --only crew=duo
flutter test test/aso_shots_test.dart --tags aso --run-skipped \
  --update-goldens --plain-name scenarios \
  --dart-define=VANTERA_API_URL=https://api.invalid
```

**Two runs, not one, and forgetting the second is the easy mistake.** Filming
writes the PNGs; the `outcomes` group writes what the app *said* about each
configuration, and a scenario demo cannot be written without it — see
**Scenario demos**. Outcomes are cheap (one mount each, no goldens) and
filming is not, so capture the outcomes for the whole product once and film
in slices as the bank needs them.

`--only` exists because filming is the expensive half — one scenario is ~22 MB
of PNGs and a minute of harness. The Flutter side skips any strip already on
disk, so slices accumulate and an interrupted run resumes. Its own group, not
`reels`, so a slice does not re-walk the thirteen shared strips to get at
itself.

**The directory carries the hash of the configuration that produced it** —
`content/frames/home@duo-winter-mid-stock-propane-4f2a91c8/`. An id alone
would let somebody edit the winter sun profile and keep serving footage shot
under the old one, and then the voice says one number while the screen shows
another. Change any axis and the footage is *missing* rather than *stale*:
`render.scenario_clips` raises `MissingCapture` naming the two commands that
fix it, and never substitutes. Every substitute is a lie, and it is a lie
nothing downstream can detect.

Scenario strips are held out of the general pool (`app_clips` drops anything
with an `@` in its name) for the same reason: a story about a summer water
tank must not draw a January dashboard out of a shuffle. `_screen` still reads
them as their screen, so `SCREEN_RANK` and `screen_hint` are unaffected.

**The rate belongs to the crew and the interval belongs to the tank**, which
is the opposite of the obvious arrangement and the only one that works. The
first cut scaled the seeded *fills* with the tank, so the model read a
proportionally smaller use rate off them, and 0.6 tank ÷ 0.6 rate is the same
answer: a small-tank winter solo van filmed at **5d 23h** against the stock
duo's **6d 0h**. One hour of spread across the whole product, from a bank
whose premise is that the number moves. Two people get through what two people
get through whatever they carry it in; a bigger tank means they stop less
often. Rates from the crew, `tank ÷ rate` for the interval, and the same four
corners now film 2d 10h, 3d 23h, 6d 0h and 17d 4h — with `LPG` binding in the
winter propane-heated ones, which is the product's claim making itself.

The duo-at-100 L baselines are exactly what the unparameterised seed produced,
so the App Store stills do not move.

## Scenario demos: where a hundred posts a month come from

`scenario_demos.py` is Tier 2 at the rate Tier 2 exists for. Four authored
skeletons, asked about every configuration in `scenarios.py` — scenario demo,
question-answer, folk-advice test, and the upgrade price check:

```
SKELETONS x all_scenarios() x openings
```

Each skeleton is one continuous paragraph somebody wrote start to finish, with
holes where the figures go. Every figure comes from one of two places and
never from a third — the configuration (crew, litres, watts, amp hours, sun
hours, heater fuel: what the app is *given*) and
`content/scenario_outcomes.json` (the days figure and which resource binds:
what the app *answers*).

**Nothing in Python computes a days number**, and that is the design rather
than an omission. A second implementation of the model, living in the tool
that writes the copy, is two implementations of one arithmetic — and the day
they disagree the voice says one number over a screen showing another. No gate
can catch that, so there is no second implementation. The `outcomes` group in
`test/aso_shots_test.dart` mounts the real screen with the real seeds, reads
`autonomyProvider`, and writes down what it said:

```bash
flutter test test/aso_shots_test.dart --tags aso --run-skipped   --plain-name outcomes --dart-define=VANTERA_API_URL=https://api.invalid
```

Cheap next to filming — no goldens, no PNG sequence, one mount per scenario —
so the copy side can have every answer in an afternoon while the footage
arrives over a weekend. A demo whose scenario has an outcome but no footage
fails at render with `MissingCapture` rather than cutting to the wrong van.

**A shared skeleton is honest and a shared opening is not.** The founding rule
is about sentences: sentence N+1 follows sentence N because a person wrote it
after sentence N, and that holds here. What varies between two scenario demos
is figures, and a figure is not a sentence. So the n-gram caps scope *within
tier and format* (`corpus.MAX_STORIES_PER_PHRASE`) and two hundred demos may
share a skeleton — but the opening is the only sentence most viewers ever see,
so each one names four axes, which is eighty one distinct first sentences over
the axis product, and the mixer keeps any of them off the feed for a fortnight
after it is used.

## Style seeds

Mandatory across Tier 2, and the reason is arithmetic rather than taste. Tier
1 is thirty bodies of somebody's life and no two look alike because no two
*are* alike. Tier 2 is one skeleton asked about a hundred and sixty two vans:
same seven sentences, same screen, same dashboard. The fix cannot be more
writing, because the writing is the part that has to stay identical for a
format to be a format. So the look varies instead — `render.style_for`, seeded
per body so it is stable across a re-render and shared by a body's hook
siblings (a sibling graded differently is a confound in the one experiment
this bank runs):

| knob | what changes | where |
| --- | --- | --- |
| `grade` | the colour, one pass over the joined body | `join_body` |
| `rhythm` | how often it cuts, on `SHOT_SECONDS` | `plan_shots` |
| `framing` | how far the push-in travels | `_shot_chain` |
| `entry` | which screen it opens on | `_picker` |

Recorded in `meta.json`, not merely applied: the mixer refuses two consecutive
Tier 2 posts with the same look, and `report` can rank by grade the week there
are numbers to rank with.

## The writing laws, in three layers (v3 + story physics)

The laws are a hierarchy, not a flat list. Layer 1 decides whether a video
should exist; layer 2 decides whether it communicates; layer 3 is production.
Every script obeys all of them, and each law is enforced where its artefact
lives rather than remembered:

**Layer 1 — story physics.** One video = one changed belief, declared before
prose as the compression *You think X. But actually Y. So you need Z.* The
gap between X and Y is the prediction/reality conflict that turns a viewer
from observer into participant; Z is why the product is the answer rather
than the topic. No strong compression, no script yet.

| Law | Enforced by |
| --- | --- |
| one changed belief (`law.belief`) | authored `belief` on every story and skeleton, gated in the shared core; judge questions 10–14 are its semantic twins |

**Layer 2 — communication physics.**

| Law | Enforced by |
| --- | --- |
| one idea per video | `law.one_idea` in the shared core, plus judge question six |
| universal first, cold-safe | `law.universal` + `cold.gloss`; sentence one must open an information gap around something the viewer already understands (judge question twelve) |
| consequence before mechanism | human cost lands before any why-it-happens (judge question thirteen) |
| the product is the payoff, never the subject | `law.payoff` + `str.name`/`cold.tour`, plus judge question seven |

**Layer 3 — production.**

| Law | Enforced by |
| --- | --- |
| one take (sound) | `render.synth_take` — one continuous generation per body, beats sliced from it; recorded as `sound_take: one` |
| the script is a shot list (pictures) | `render.shot_plan`, gated as `law.shot_list`, recorded in meta |

The judge also scores desire — curiosity, identification, surprise,
memorability, desire itself, product inevitability, each 1–5 with a floor of
three — because a script can be clean on every rule above and still be
nobody's must-watch.

The truth layer rides beside them: scenario bodies declare every figure they
may quote (`figures`, traced to the configuration or to
`content/scenario_outcomes.json`) and `truth.figures` fails the first number
neither answers for. Mixer cadences are dials now — anchor cadence, opener
cooldown, sibling gap, posts a day — config-driven under `mixer` in the app
JSON, shared by deal and schedule, reported by `insights`. And every render
writes its pinned comment beside its caption, because brand-light attribution
is invisible in platform stats and the only measurable path is discipline.

## The mixer, and the volume floor

`mixer.py`. Both halves are rules about a **feed**, which is why no per-video
gate could ever have held them and why every previous round lost them.

`schedule` puts the bank in posting order and enforces six sequence rules: an
anchor at least every five posts, the pinned profile video is an anchor, a
Tier 2 post opens on the app and never on scenic stock, consecutive Tier 2
posts differ in style seed, no first sentence twice inside a fortnight, and a
body is spaced from its own alternate openings. A slot that cannot be filled
without breaking one is left **empty with its reason written into the row** —
a schedule that quietly drops the anchor cadence to reach a post count is this
whole plan's failure mode in miniature.

`volume` is **G4**, and `--check` fails the build under sixty posts per app
per month with the arithmetic in the error:

```
sustainable = min(tier1_videos / 12, 8) + tier2_videos / 12
```

Twelve months, because sustainable has to mean something longer than the next
batch. The Tier 1 cap is the anchor cadence: a hundred more signed anecdotes
lengthen the runway and do not raise the rate, so **the floor can only be met
with Tier 2 supply** — which is the entire point. It exists because a goal
inversion survived fifteen rounds of review: every round tightened the gates,
every round the honest output got smaller, and nothing was computing the
number that would have said so.

Capacity is counted as gated scripts rather than as renders. What the floor
protects is the engine's ability to produce; filming is a machine-hour, and a
floor that went red for every unfilmed weekend is a floor somebody disables.
The report prints filmed coverage beside it, loudly.

## Insights: kill at 48 hours, clone at 7 days

`insights.py`, run daily. Two clocks, because the two signals arrive at
different times. Whether a video will be watched is settled inside two days;
whether it converts takes a week.

At 48 hours a post is judged on **hold** and one below its account's median is
killed. At 7 days it is judged on **installs per ten thousand views** and one
above its account's median is cloned — the same body dealt its remaining
openings, the same skeleton dealt its other configurations. Clone beats kill
when both fire: a post nobody finishes and everybody installs from is the most
interesting thing in a bank.

**Per-account medians, never absolute thresholds.** A 32% hold is excellent on
one account and unremarkable on another, and a fixed number encodes whichever
account was posting when somebody picked it. Below eight posts on an account
the verdict is hold, and says so — ranking four videos against each other is
astrology.

The same command plots **per-gate reject rates** over every candidate the
engine can write. A gate firing on more than 40% of them is not a corpus
problem; it is a rule the brief never taught, and its lesson is written into
`tool/reels/LESSONS.md` — in prose, with **no example**, because an exemplar
in a brief teaches harder than the rule beside it and quoting the rejected
line would teach the defect in the one place the writer is certain to read.

## Quarantine by stamp

Every render carries the gate version that passed it. When the shared core
moves, the videos already in the bank were passed by rules that no longer
exist, and nothing in the file can say which would still pass. So they are
neither re-judged nor deleted: `batch.py quarantine` **moves** them to
`content/bank_legacy/`, by stamp, and `build` does it first so that nothing
downstream is measuring a mixture of two banks. Their specs are deleted rather
than moved — a spec is four kilobytes of pure derivation from `corpus.py` and
comes back from one command; a render is an hour of ffmpeg.

## Why `manifest.csv` exists

Nothing in this pipeline can tell you what converts, because nothing has been
posted. What it can do is make the bank *measurable*: three deliberate axes
(`story_id`, `frame`, `variant`) plus the incidental ones the render seed
varies for free (`voice`, `voiced`, `music`, `cover_variant`, `cta_variant`,
`hashtags`). Paste per-video stats into `content/stats.csv` and `batch.py
report` ranks by each.

Since v12 the manifest also carries the novelty ledger: `concept_id` (which
territory of idea the video belongs to -- what the deal spreads over and
what the mixer's concept cooldown gates), `emotion` (the feeling its concept
declares) and `resource` (the problem). Together they make two sequence
gates checkable instead of intended: one territory per `concept_cooldown`
slots, and no consecutive posts sharing problem AND feeling. `mixer volume`
reports raw supply beside creative-equivalent supply -- what survives the
cooldown -- because videos are not the unit of scarcity; concepts are.

## Setup

`tool/reels/.env` (gitignored) holds `PEXELS_API_KEY` and `PIXABAY_API_KEY`.
Both are free and optional — without them the bank renders on app footage alone.
Music needs no key at all.

```bash
python tool/reels/assets.py --voices    # Kokoro model + voice pack, ~340 MB
python tool/reels/assets.py --broll     # ~150 CC0 clips
python tool/reels/assets.py --music     # ~20 CC0 beds from Openverse
```

`content/broll/manifest.json` and `content/music/manifest.json` record source,
author and licence for every file — and `render.music_beds()` **skips any bed
that is not in the manifest**, so an interrupted fetch cannot slip a track of
unknown provenance under a thousand commercial posts.

## Future levers

* More territories. A new skeleton in `scenario_demos.py` with its own
  belief object is the only lever on *diverse* bank size, and it is the
  right one; more configurations of an existing territory lengthen the
  runway without widening it.
* "Run your van" duet-bait follow-ups answering commenters' numbers.
* Winter b-roll reskin (`--season` tag on the fetch queries).
