# The testimony-and-volume rebuild — two tiers, one honesty floor, hundreds of videos

## Read the arc honestly before planning again

Three "root level" plans landed partially; each audit found the same leaks (fixes in one repo, gates recalibrated away, the owner shoot never done). The last plan fixed those — and quietly broke the founding requirement: under its rules the engine produces ~50 anchor videos per app, ever, because every video must be a lived anecdote and real life produces anecdotes slowly. The original goal was a *stream*: 3–5 posts/day, kill losers in 48 hours, let the platform find winners.

The error was equating *testimony* with *autobiography*. The actual standard was always narrower: **nothing ships that asserts what it cannot show.** A lived incident proves its claims by having happened. A screen recording proves its claims by happening on screen. Both are honest; only one is scarce. So: two tiers, one floor, and the volume math run *first* this time —

**Target: 3–4 posts/day/app ≈ 100/month/app. Tier 1 supplies 1–2/week. Tier 2 supplies everything else, from a parameter space that doesn't run out.**

---

## Part 1 — The standard, split by what makes each tier honest

### Tier 1 — ANCHOR: an event, told by its owner, ending in what they got (scarce, 1–2/week per app)

The previous plan's testimony standard survives *unchanged, scoped here*:

**T1 — An event.** A past-tense incident spine (time anchor + event verb + consequence) before the turn. The restored deletion test at full strength — **for this tier**: an anchor paragraph must break when any middle sentence is deleted; survivability means assembly, reject. The 151 flagged corpus sentences get triaged (weld or reclassify to Tier 2), not silenced.

**T2 — An owner.** First person from word one; facts pinned to owner notes and never drifting; `you` survives only as warning-from-incident with the same pinning — an unanchored hypothetical may describe, only an incident may quantify. Turn grammar from the closed table ("So I built X" class); `This is X` / `Introducing X` / `Meet X` banned; `brand_card` deleted from the picker. **The ownership assets gate the tier**: no founder/you-incident batch until `assets/owner/` exists (the half-day phone shoot, one talking clip included) and the voice policy is config (owner VO / hybrid with owner-voiced turn / clone / frame-flip; a stock synthetic voice speaking biographical "I" stays banned). Until the shoot lands, the app posts Tier 2 only — the debt finally costs something.

**T3 — An outcome.** The outcome noun stated and its screen shown ≥2s, at least once in a hand.

### Tier 2 — VOLUME: a question, answered on screen (infinite, 2–4/day per app)

The event happens *in the recording*; no biography is claimed, so none can be false. Four formats, each an inexhaustible generator:

1. **Scenario demo** — a stated setup driven through the app live: "two people, one week, February — watch what the water number does." Parameter space per app is combinatorial (Vantera: resource × season × occupancy × tank size × weather; Migraine Meta: frequency patterns × report windows; Endonem: symptom spans × report sections). Hundreds of distinct honest videos from configs alone.
2. **Question-answer demo** — a real comment or search query answered by driving the app. Every Tier-1 video's comment section becomes an input queue; the SEO query list finally gets consumed as *topics* instead of pasted strings.
3. **Folk-advice test** — "'just add solar' — let's add it in the model and watch what it buys." Honest by construction: the test runs on screen. Duet/stitch magnet.
4. **Single-fact beat** — one credited stat or one mechanism, 12–15s, captions-first. This is also the trending-audio play, which makes **the silent-cohort length bug a Phase-0 item**: until it's fixed, the tier's cheapest format and the replaced-audio distribution strategy are both offline.

**The Tier-2 frame contract** (its own gate set, replacing — not weakening — the incident gates for this tier):
- Voice: impersonal or "let's"; **no biographical "I" anywhere**; a first-person pronoun in a Tier-2 script is a gate failure, which is what keeps the tier from drifting into fake testimony.
- Turn class: "there's an app for exactly this — X" / "so here's the same setup in X"; name spoken over app-in-hand or screen, never a card.
- Visuals: majority app footage; the setup stated in the first beat (the question IS the cold open — "what do two guests actually do to your water?" locates world + stake in one line); outcome noun mandatory; the number/page shown *changing*, ≥2s legible.
- Honesty floor, identical to Tier 1: real capabilities only (asserts-diffed), credited stats, glosses at first use, knowledge ledger, one CTA, availability tense-check, no invented specifics *about people* — the demo's numbers come from the screen, which is the point.
- Deletion test **not applied** (a demo is an explanation, not a chain) — replaced by the forward-retell check: at each checkpoint the judge answers *what's the question, what's being shown, what came out*.

### The feed is a surface: the mixer

Tier 2 alone drifts back to faceless-channel texture. Scheduling gates, enforced in `--schedule` not remembered: never >5 consecutive posts without a Tier-1 anchor; the pinned profile video is always an anchor; Tier-2 videos open on the app or the question, never on scenic stock (stock survives only as mid-video texture); style-seed variation (grade / rhythm / framing / entry object, seeded per body) is mandatory across Tier 2 — the uniqueness machinery finally has the volume it was built for. Bank-wide n-gram caps scope *within* tier and format, so 200 scenario demos can share a skeleton without 200 openers sharing a sentence.

---

## Part 2 — Governance, unchanged plus one rule

**G1 port freeze** (all repos green on the shared core before anything new lands — Endonem is red today), **G2 recalibration rule** (a gate weakened only with a fixture proving a false positive, never in response to firing), **G3 flags block** (0061 behavioral test: three flags reject it, three overrides unblock, removing one re-blocks) — all exactly as written.

**G4 — The volume floor.** New, because this plan exists to fix a goal-inversion nobody caught for fifteen rounds: CI computes each app's *sustainable monthly output* from current stories × frames × formats × parameter coverage, and a change that drops it below 60/app/month fails the build with the math in the error. The system can never again silently optimize itself into a library.

---

## Part 3 — Execution

**Phase 0 — Stop the leaks + unlock the cheap volume (~4 days).** G1–G3 live with their behavioral tests; deletion gate restored *scoped to Tier 1*; **the silent-cohort length bug fixed** (the ~5s drift in the captions-only path) — it gates format 4 and the trending-audio strategy, making it worth more than any script change in this plan. *Landed when: CI blocks cross-repo divergence, the 0061 test passes, the February script fails Tier-1 gates, and a captions-only render prices within 0.5s of its beat math.*

**Phase 1 — The capture harness (the real volume bottleneck, ~3 days).** Tier 2 is app-footage-first, so the constraint is filmable app states, not anecdotes. Parameterize the shot harness: drive each app through scenario configs (occupancy, season, weather, spans) and film the outcome number *changing*; emit a manifest keyed by config hash so scripts request footage by scenario, not by filename. *Landed when: 20 distinct Vantera scenario clips render from configs alone, and a script referencing an unfilmed scenario fails with a missing-capture error instead of silently reusing wrong footage.*

**Phase 2 — The two frame tables + Tier-2 generation (~3 days).** Tier-1 table per the previous plan; Tier-2 contract as above; generators emit question-paragraphs for Tier 2 (setup → drive → outcome, same paragraph-first provenance, no beat tables); the corpus triage sorts the 151 into weld-or-reclassify. *Landed when: the February paragraph is rejected as Tier 1 and accepted, rewritten, as a Tier-2 scenario demo — same topic, honest shape — and a Tier-2 script containing "I" fails.*

**Phase 3 — Ownership assets (owner half-days, gating Tier 1 only).** The shoot, owner_facts, voice policy — exactly as before, but the engine now posts at volume from Tier 2 while the debt is unpaid, instead of posting ownerless testimony or nothing. *Landed when: a founder batch renders from `owner/` and a batch without it dies loudly.*

**Phase 4 — Regenerate, mix, measure.** Banks regenerated; legacy quarantined by stamp; hooks 3–5 per body; the mixer live; insights daily; kill/clone at 48h–7d with per-account medians; per-gate reject rates plotted — a gate above 40% moves its lesson into the brief. *Landed when: each app sustains 4 weeks at ≥80 posts/month with the mixer's anchor cadence intact and reject rates falling batch-over-batch.*

**The release ritual, now tier-aware:** one fresh video per app per tier, muted, half attention, phone, mid-feed, cold viewer. Tier 1: *who is this person* (0:03), *what happened to them* (turn), *what did they get* (end). Tier 2: *what's the question* (0:03), *what did the app show* (turn), *what came out* (end). Both retells must include the name.

One sentence: the engine ships **events told by their owner** a few times a week and **questions answered on screen** every day — the first earns the trust, the second spends it at scale, one honesty floor governs both, and G4 guarantees the system can never again refine itself below the volume it was built to produce.
---

# Content Engine v3 — the five writing laws, end to end

Landed 2026-08-24, across the shared core (`register/`) and this repo's foundry. The two tiers and the honesty floor above are unchanged; v3 adds the layer every shipped script now obeys, in gates, renderer, corpus, planner, mixer and reports. Phases A–E of the plan all landed; A+B were independent and C needed A, exactly as drawn.

## Part I — where each law lives

**Law 1 — one idea per video → `law.one_idea` (shared core).** The pre-turn chain must be one connected idea: beats attach through shared content stems, shared quantity units, a declared cause, or a pointing-back pronoun. Two clusters is the audited bank's splice — seven sentences, five topics — caught structurally instead of by a reader. The judge asks the twin as question six: which sentence serves the second idea nothing else shares.

**Law 2 — universal first, cold-safe → `law.universal` (shared core).** Sentence one leads with an everyday life word — a night, a drive, a cost, a person doing something ordinary — before any hobby vocabulary. `cold.gloss` remains the second half: niche terms are explained in the breath they first appear.

**Law 3 — the product is the payoff, never the subject → `law.payoff` (shared core).** Nothing names the product before the turn; singular product nouns and the brand are pitches until the problem has earned them. Plural competitor clutter stays legal — forty apps on a phone is a setup, not a pitch. Judge question seven asks whether the pitch happened without a noun to catch.

**Law 4 — one take (sound) → the renderer (`render.synth_take`).** Each body is synthesised as ONE continuous Kokoro generation after the hook; beats are sliced out of that take by planned spans. Per-sentence wavs glued at boundaries were the seven-clips sound. The hook keeps its own take on purpose — it is the autoplay frame, and keeping it separate preserves the hook-variant economy. Recorded per video as `sound_take: one`.

**Law 5 — the script is a shot list (pictures) → `render.shot_plan`, gated repo-side as `law.shot_list`.** Every beat plans its picture up front: subject noun, screen hints or stock class, motion, payoff pin, hook hold. The picker executes the plan rather than re-deriving it; meta.json records it; the gate proves the payoff pins the days-number screen and the hook holds one shot.

## Part II — truth layer

Scenario bodies declare their figures: every value-and-unit the locked configuration or `content/scenario_outcomes.json` can produce, traced per source. `truth.figures` fails the first number neither answers for — the copy-side twin of the render-time refusal to substitute footage. Tier 1 keeps its owner-pinned facts; nothing changes there.

## Part III — gate and judge changes

Four new gate codes with firing fixtures and passing twins (`v3-*` in `fixtures.json`), the checks registry extended (families `laws` and `truth`), the judge grown from four questions to six with law twins in the cache key, register version bumped to 4 so legacy renders quarantine on next build, and reject-rate reports group on the new codes automatically.

## Part IV — dials and measurement

Mixer cadences are config now: anchor cadence, opener cooldown, sibling gap and posts-per-day live under `mixer` in the app JSON, read by both the deal (`scripts`) and the schedule (`mixer`), reported by `mixer.py volume` and `insights.py`. Brand-light attribution finally has a measurable surface: every render writes its pinned comment beside the caption, and the daily report counts how much of the bank actually carries one.

## Part V — corpus scope

All signed tellings and all four skeleton families pass every law on every opening; three openers were rewritten because they were genuinely niche-first posters, not because the proxy was tight. A fourth Tier-2 format landed (upgrade price check) because G4 demanded supply, not tuning — sustainable output moved from 58 to over 80 posts per app per month against the floor of sixty.

## Part VI — known ceilings, stated rather than hidden

Stock libraries cap shot-plan fidelity until roughly ten real interiors are filmed; TTS stays synthetic until the owner records VO; brand-light attribution reads near zero directly, which is why pinned-comment discipline is the measured path; anecdotes remain scarce by design, and the mixer spends them like the budget they are.

---

# Content Engine v4 — story physics above the laws

Landed 2026-08-24, same day as v3. The five laws are production and communication constraints; underneath them sat nothing that said whether a video should exist at all. v4 adds that layer and makes one sentence the entry ticket to every script in every tier.

## Layer 1 — story physics

**One video = one changed belief.** Not one topic, not one feature, not one story: the video exists to move the viewer from belief X to belief Y. Before any prose is written, the author must finish the compression —

> You think X. But actually Y. So you need Z.

— where X is something a cold viewer already assumes about their own life, Y is the reality that breaks it, and Z is what they therefore need. The gap between X and Y is the prediction/reality conflict that turns an observer into a participant; Z is why the product arrives as the answer rather than the topic. A video whose author cannot finish that sentence is watchable and forgettable, and forgettable loses to everything.

The mechanism generalises across every resource and every feature, because the subject changes and the cognitive structure does not: gas (*you think five nights* → *winter makes it three*), water (*enough for the weekend* → *empty Saturday*), battery (*80% means plenty* → *weather erases the margin*), storage (*the van looks full* → *the thing you actually need isn't packed*).

Three subordinate physics fall out of it:

1. **Prediction → reality gap.** Every script opens a gap between the viewer's expected outcome and the actual one. This is the engine of the piece; everything else is transmission.
2. **Human consequence before mechanism.** Make me care about what happens before explaining why it happens. That's two nights off your trip comes before cold weather increases heater usage — always, as a hard ordering enforced on the judge.
3. **Self-relevant question.** The viewer should end the first eight seconds wondering what this means for them — would mine do that, how much do I actually have, am I making the same mistake. The hook rule sharpens accordingly: the first sentence must open an information gap built around something the viewer ALREADY understands. A gap around unknown jargon is not a gap, it is homework.

## Where each piece lives

**`law.belief` (shared core).** The structural half: every spec carries a `belief` declaration (`thinks` / `actually` / `needs`), authored beside the paragraph — per story in `corpus.py`, per skeleton family in `scenario_demos.py` — and gated. Missing clauses, clauses over fourteen words, or thinks and actually saying the same thing all fail. A declaration cannot be derived from prose nobody thought about; absence is the default state and absence fails.

**Judge questions 10–14 (shared core).** The semantic twins: THE BELIEF (what did the viewer assume, what should they believe, which sentence moved them), THE COMPRESSION (produce the You-think/actually/need sentence truthfully or fail), THE GAP IN SENTENCE ONE (a familiar-shaped question or empty), CONSEQUENCE BEFORE MECHANISM (hard false fails), and DESIRE — curiosity, identification, surprise, memorability, desire, product inevitability, each 1–5, floor three. A script clean on every earlier rule that scores under the floor anywhere is competent and forgettable, and competent-and-forgettable does not ship. The floor is a dial moved with batch evidence, never because it fired.

The judge cache key carries the questions, so v3 verdicts cannot be read back against the new contract. Register version 5; banked renders below it quarantine on next build.

## Port cost, stated

G1 applies: the other two apps go red on their next pull until they author `belief` declarations for their corpora — the same debt Endonem carried when the shared core landed, and the same shape: an afternoon of finishing twenty-six sentences, not a redesign. Nothing about the rule is Vantera-specific.

---

# Content Engine v4, tightened — the six story laws and the two-stage judge

Landed 2026-08-24, same day as v4, on top of it. Register version 6; banked renders below the stamp quarantine on next build.

**The concept object (`law.belief`, extended).** The compression grew from three clauses to six, authored before prose and gated: `thinks` / `actually` (the gap IS the video), plus `costs` — what being wrong costs, in human terms; `asks` — the question the viewer ends up asking about their own van; `does` — the specific job the app does. A concept missing any clause fails before a word of copy exists, which kills mediocre scripts at the cheapest possible moment.

**`cold.hook_abstract`.** Sentence one may no longer stand on an abstraction noun — routine, system, setup, decision, process and friends carry the idea nowhere. Something happens in sentence one, or nothing starts.

**`str.reveal_tell`.** The product completes the thought; it never arrives on a hinge. The frame table's turn for `you`/`demo` was rebuilt off the banned pattern ("That decision is exactly what Vantera runs") to **"Vantera works that out."** — four words that answer whatever the line before them raised. Thirty corpus tellings moved with it.

**The judge, two stages now.** Questions 1–13 stay hard structural failures. Stage two scores eight dimensions — comprehension, curiosity, identification, surprise, memorability, desire, inevitability, voice — each 1–10 with a floor of six, plus two new hard requirements: `aloud` (every line must sound like speech, not polished copy) and `memorable_line` (one sentence a viewer could quote tomorrow, quoted verbatim or rejected). First bank under the new contract: the judge killed lines it previously waved through — "clever before clear" is the most common rejection reason, which is the point.

Skipped, stated: the cold-stranger rewrite runs inside the judge (comprehension + aloud + unclear) rather than as a separate generation pass, because paragraphs here are hand-written and there is no generation loop to insert one into; "would I tell someone?" rides on memorability/desire rather than its own field; the reveal-tell regex matches the runs/does/built family only, so Endonem's and Migraine Meta's turn tables carry the same debt Vantera carried when v4 landed.

## Known ceilings, stated

Whether a compression is TRUE of its script is judged semantically or not at all — no regex reads meaning, so the structural gate proves existence and shape while questions 10–11 prove substance. The desire scores are one cold reader's numbers, anchored both directions like every other judgement here; treat streaks of 5s with the suspicion you would give streaks of 3s.

---

# Content Engine v7 — the concept ceiling

Landed 2026-08-24. Register version 7; banked renders below the stamp quarantine on next build (one so far). v6 could prevent bad scripts; it could not tell a mediocre IDEA from a great one before prose, render and TTS had been spent on it. v7 adds that layer and makes two of v6's philosophy statements mechanical.

## The two machine-enforced invariants

**`law.question_first` — the viewer's question must exist before the product appears.** The concept object's `asks` clause names the question the video exists to leave the viewer asking about their own van. If none of its content words land anywhere in the pre-turn region, the product arrived to answer a question the video never made anybody ask — an advert's rhetorical setup, not a realisation. Structural half: shared-stem overlap (`law.question_first`); semantic twin: judge **question 17, THE COMMISSIONED QUESTION** — the judge is handed the commissioned `thinks`/`actually`/`asks` for the first time (deliberately breaking its text-alone frame, and told so), quotes verbatim the sentence that plants the question, and the deterministic side verifies the quote exists and sits BEFORE the first brand mention. Judge cache key now carries the clauses too: same prose under two briefs is two verdicts, never one.

**`law.gap_open` — a measurable gap reaches sentence one.** When BOTH `thinks` and `actually` quantify — either side carrying "five" means the author had numbers and chose folklore — sentence one must carry a figure too. "Winter changes what your gas gives you" gets nodded at; "You think five nights, you get three" gets repeated. Scoped to beat zero on purpose: hooks are variants of sentence one and inherit the duty. Standing semantic twin: the existing GAP IN SENTENCE ONE judge question plus the surprise score.

## The idea is judged before the writing

`concept_judge` in the shared core scores the six-clause concept object ALONE — no prose exists yet to hide behind — on six idea-level dimensions: legible, gap, consequence, self_question, surprise, inevitable, each 1–10 with a **concept floor of seven**, deliberately above the prose floor of six: a merely shippable concept has not earned a paragraph, a render and a feed slot against ideas that clear seven. Quotability and voice stay prose-side; their judges already run later. In `scripts.generate` the concept stage runs between the spread and the prose judge — one verdict per distinct belief object, every script carrying a failed concept rejected together — so compute stops being spent polishing mediocre ideas at exactly the moment that spend would begin.

## What moved in the corpus

The gates fired nine times on shipping copy and every one was a real defect the feedback predicted: seven concepts whose `asks` clause named a question their own prose never planted (each asks rewritten to the question the telling actually raises), and two openings stating numeric gaps as weather folklore — brochure_said_seven's you-telling now opens "The brochure promised your van seven off-grid days; you get four." and all four of its hook variants carry the pair. Both new lessons are written into LESSONS.md per the 40% rule machinery.

Skipped, stated: no reveal-line n-gram cap was added against the "Vantera works that out" fingerprint — the turn table is per-frame config, opener cooldown and style seeds already vary delivery, and if bank-wide reject data shows the turn converging again, the mixer's existing n-gram machinery takes it without new law. Outcome-before-mechanism post-turn rides the existing consequence-first judge question, which is worded globally already.

---

# Content Engine v8 — the cold-viewer journey, made load-bearing

Landed 2026-08-24. Register version 8; banked renders below the stamp quarantine on next build. Landed against the Endonem cold-viewer directive: stranger → interested → invested → convinced → desiring → action, with every stage owned by machinery rather than by good intentions. Much of the directive was already enforced — the table below is the honest mapping; only the delta was built.

## The directive, mapped

| Directive requirement | Enforced since | Machinery |
|---|---|---|
| Never start from the product (§3) | v3 | `law.payoff`, frame tables, asserts-diffed claims |
| Cold viewer = zero context (§5–6) | v3 | `cold.*` family, sentence-one-alone judge question |
| Stop/orient/recognize (§7.1–3) | v3 | `law.universal`, world word, STAKES-in-opener |
| Care / truthful stakes (§7.4) | v4 | `costs` clause, `law.stakes` |
| Insight, not trivia (§9–10) | v4/v8 | `actually` clause, judge Q10–11, **Q18 THE REVELATION** (`revelation` field: what the viewer can say at the end that survives the product never being installed) |
| Feature ≠ benefit ≠ desire (§16) | v3 | design-tour gate, outcome-noun rule |
| Earned reveal, not ad pivot (§12) | v4/v6 | `str.reveal_tell`, EARNED question, "works that out" turn class |
| Medical & product truth (§39–40) | v2 | honesty floor: asserts diff, owner registry, no invented specifics |
| One dominant idea (§30) | v3 | `law.one_idea` + ONE IDEA judge twin |
| Human language (§28–29) | v6 | `aloud`, CLARITY BEFORE CLEVERNESS |
| No cognitive jumps (§20) | v3 | adjacency, dangle, causation, one_idea chain |
| Mute test / visual specificity (§22, §38) | v3 | `render.shot_plan` per beat; render refuses unfilmed scenarios |

## What v8 added

**The concept object grows from six clauses to nine.** Three authored beside the paragraph, gated for existence and one-breath length before any prose exists:

- **`proof`** — what on screen shows the mechanism working: input changing, output updating. "Show the app" is not proof; the days number moving as showers get logged is.
- **`next`** — projection to action: what the viewer now does differently. The bridge between understanding the product and wanting it.
- **`reveals`** — what the viewer can say at the end that they could not have said at the start; the insight worth having even if nothing gets installed.

**The want is ordered before the answer.** `law.question_first` widened: the base paragraph must plant BOTH the declared question (`asks`) AND the declared pre-product desire (`needs`) before the turn. Hook cuts replace sentence one — often the plant's carrier — so each shipped cut must keep at least ONE alive; the judge's commissioned-question check reads every cut semantically regardless.

**"Cool" is a failure state, scored.** Two new stage-two dimensions: `proof` (is the mechanism shown or merely said?) and `projection` (does the viewer leave with a concrete moment of their own?), joining the ten-score panel at floor six. A script can now comprehend 10 and still die at proof 5.

**The concept ceiling judges conversion readiness.** Three new idea-stage dimensions at floor seven: `desired` (needs reads as a felt want somebody would say aloud, not a capability description), `provable` (proof could genuinely be shown without inventing anything), `actionable` (next hands the viewer a reason to want, not admire). Nine dimensions now decide whether prose gets written at all.

## What moved

Twenty-six Vantera stories and four skeletons authored the three new clauses; five `needs` clauses were rewritten from capability-speak into felt wants ("Stops sorted by distance off the actual route" → "The cheaper stop known before the detour happens") because they failed the new ordering — which is the gate teaching the brief, not the brief dodging the gate. Seventeen fixture concepts extended likewise. Endonem and Migraine Meta go red on next pull until their corpora author the same three sentences per concept — the same afternoon-shaped debt v4 priced, unchanged in kind.

---

# Content Engine v10 — idea language vs expression language

Landed 2026-08-25. Register version 10; banked renders below the stamp quarantine on next build. Landed against a cold-viewer review of three rendered videos whose verdict was precise: the engine had stopped being obscure and started being a copywriter — every defect named was a sentence that *understood* the audience and still compressed it for punch.

## The distinction, made structural

**The engine may think in concepts; it must speak in ordinary words.** Three pieces of machinery enforce the translation:

1. **`str.stock` (shared core, config-owned).** Each app declares its manufactured phrases (`banned_phrases`) — formulas a person understands but would never say ("tells you the days you've got left"). Plus one regex arm: the punch qualifier, a noun doing its own arguing ("water nobody counted") with its quantity left unsourced. Vantera's turn table moved with it: `you`/`demo` turns are now "X works out how many days you can stay." — user outcome, not product operation.

2. **Judge questions 19–20.** THE MISREADING makes the judge ambiguity-averse rather than comprehension-positive: not "is this clear?" but "could somebody understand it wrong?" — a quantity with no named source, a verb heard literally where it was figurative, a claim clever rather than true, all fail now. THE ADVANCE kills the other named failure: beats that restate the running idea in fresh words instead of adding information.

3. **The plain-language translator pass.** Between the concept ceiling and the prose judge, every surviving body is rewritten by the model under a hard contract: same claims, same numbers (digits and spelled-out), same person, name-count, world word in sentence one, length within ±15% (`translation_faults`, deterministic) — then a meaning-preservation judge over what survived. A rewrite that drifts anywhere falls back to the human paragraph; the translator may only improve, never replace. Skipped under `--no-judge`, like everything semantic.

## What moved in the corpus

The three reviewed tellings were rewritten to their strongest plain versions — battery/you rebuilt around situation → contradiction → cause → turn → mechanism → outcome; february's "rule of thumb written in July" replaced with the true claim it stood for; grey-tank's "has a date / lands that date" metaphor chain replaced with the viewer's actual problem (when do I empty it). Every you/demo turn in the corpus swept to the new table; twelve fixtures re-authored; four new fixtures (firing + passing twins per arm).

---

# Content Engine v11 — capability vs outcome

Landed 2026-08-25, hours after v10, against its first cold review: v10 had killed cleverness and immediately grew a new templating — "works out how many days you can stay" stamped on water, gas and grey alike. One product said three ways nobody wanted.

## The split

**Product capability is one; the desired outcome is native to the problem.** Water asks how long it lasts, gas asks how long in THIS week's cold, a grey tank asks when to empty it. So apps now declare `outcome_verbs` keyed by resource beside the frame table, `Config.outcome_for(resource)` hands it to prose and generator alike, and `str.turn` accepts either the frame turn or the declared resource line — never anything else. Templating cannot come back through the prose without coming back through config, where it is visible.

Scenario demos resolve their turn from the configuration's BINDING resource at build time (`scenario_demos._turn(binding)`), so a water-binding week and a gas-binding week from the same skeleton turn differently — the axis product finally varies the one sentence every viewer hears.

## The one-breath test

Judge question 21, THE ONE-BREATH RETELL: in one sentence of at most forty words, what happened, why it mattered, what the product does, why you would want it. Empty or over-length fails. A video whose information needs a second breath was noise around its point — and no per-sentence score could see that, because every line was fine.

## Copy that moved

Grey-tank's demo rewritten around the viewer's actual decision (when do I empty it) with the mechanism said plainly ("when it's full, the sinks stop draining"); battery says "log showers" not the internal "washes" and "how fast that water goes"; february's warning line replaced with the true claim (every guess assumed summer). Outcome lines are budgeted like any other beat — two were tightened after the duration model flagged them.

# Content Engine v12 -- the novelty layer

Landed 2026-08-25. Register version 12; banked renders below the stamp
quarantine on next build. Landed against the objective change: the engine no
longer counts unique videos, it counts **videos independently worth
publishing, at maximal creative distance from each other**. Quality was
already gated (concept floor before prose, prose floor after). What was
missing was the second axis -- novelty, judged against the whole bank --
and the territories to be novel WITH.

## The distinction that makes distance computable

The concept object grows from nine clauses to ten: **`emotion`** -- the
feeling the video does its work through (surprise, control, relief, dread,
vindication). Not decoration. Two concepts can share an idea and differ in
nothing a viewer would name first; the feeling is what they would name, and
declaring it is what turns psychological distance into arithmetic instead of
assertion. Port cost, per app repo: one more authored sentence per concept,
fixtures extended likewise -- an afternoon, not a redesign (Endonem and
Migraine Meta go red on next pull until paid, same shape as every prior
clause).

## The fingerprint, and the gate it feeds

Concepts are compared across four families, in priority order:
`situation` (thinks+actually -- the idea), `psychology` (asks+needs+
costs+emotion -- the job), `insight` (reveals), `role` (does). Jaccard
distance on content words per family; a family counts as CHANGED above a
calibrated limit.

**`law.fresh_concept`** fires when a candidate's nearest banked neighbour
differs on fewer than two families -- the deterministic half of novelty.
Its semantic twin is **the same-idea judge**: each distinct concept is shown
beside its five nearest banked neighbours -- global corpus memory, not a
recency window -- and must quote the job-or-insight difference or die with
its whole cluster. Both run at deal time, where the bank exists, exactly as
one-take runs where the sound exists.

## Where diversity stopped being an output property

Three enforcement points, all upstream of render:

1. **The deal spreads by CONCEPT, not story name.** Spreading by story id
   dealt 75 configurations of one skeleton as 75 different stories, which
   they are by id and are not by idea.
2. **The schedule cools territories down.** `manifest.csv` now carries
   `concept_id`, `emotion` and `resource`; two new scheduling gates: a
   concept may not reappear within `concept_cooldown` slots (dial, default
   8), and no two consecutive posts may share problem AND feeling. A row
   without a concept id names itself rather than passing silently.
3. **The floor measures diversity.** `mixer volume` reports raw supply AND
   creative-equivalent supply -- what survives the cooldown. Below sixty
   fails the build either way. The bank currently posts 158 raw but only
   ~83 diverse posts/app/month off 32 territories; that gap, printed every
   report, is the honest inventory.

## Territories: depth inside a domain

The grey tank binds every measured configuration, so depth-within-domain
is where volume actually lives. Three new skeleton territories joined the
four, each a different JOB over the same measured week: **when_to_empty**
(planning the dump morning; control), **weekend_fit** (the booked weekend,
answered before the hitch; relief), **small_tank_big_trip** (the build
asymmetry discovered; surprise). Their beliefs default beside their
paragraphs and resolve through `CFG.belief_for(skeleton, binding)` --
config-overridable per territory like outcome verbs since v11, so templating
cannot return through the prose without returning through config, visibly.
All three speak only where grey binds; `applies` keeps them honest.

Tier-2 supply moved from 982 to 1,808 videos and, the number that matters,
from four Tier-2 concepts to nine.

## Skipped, stated

No weighted per-dimension novelty score vector: floors plus the nearest-
neighbour judge make the same accept/reject decisions without another
calibration project to maintain. No cross-configuration comparison claims
("same van, half the usage") until outcomes capture records two
configurations side by side -- the honesty floor outranks the angle. And
no forced mutation of strong concepts to satisfy the gate: a duplicate is
rejected and the search moves on, which is what "short is the correct
outcome" has meant all along.

## Known ceilings, stated

Distance is word overlap over authored clauses -- two concepts sharing none
of their clause vocabulary can still feel alike, which is why the judge's
same-idea question stands behind the regex, and why cluster reports read
territories rather than truth. Nine Tier-2 territories sustain this feed;
the user-visible ceiling on variety is the authoring queue, not the
machinery, and the volume report now says so in numbers every day.
