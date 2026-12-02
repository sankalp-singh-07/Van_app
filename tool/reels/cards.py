"""Typesetting for the foundry: hook cards, captions, end cards, slides.

Pillow rather than a browser. The repo already ships Inter and JetBrains Mono,
Pillow is already installed, and every card here is text on a flat brand
colour -- downloading Chromium to draw a headline is a dependency bought with
someone else's disk.

The one real constraint is that Inter stops at SemiBold in this repo. There is
no Black weight to load, so headline weight comes from size and a hairline
stroke instead of from the file. At the sizes a hook is set in, the difference
is not visible; at caption sizes the stroke is what keeps white text legible
over unpredictable b-roll.

**Type fills the frame.** The first cut set hooks at a fixed 132 px, which on a
1920 px frame is a two-line hook occupying 15% of the picture and 85% empty
lime. That reads as a slide, not as an advert. [fit] now solves for the largest
size whose wrapped block fills a *share of the frame height*, so a three-word
hook is enormous and a nine-word hook is merely large, and neither leaves the
card looking unfinished.

**Nothing on a card is static.** [hook_reveals] and [caption_chunks] return a
sequence of images rather than one, laid out from the complete text so nothing
shifts as it arrives, and `render` times them against the beat's own audio.
Short-form is watched muted and thumbed through at speed; type that arrives is
the cheapest motion there is and the only kind that also aids comprehension.

Run:  python tool/reels/cards.py     # writes samples to content/cards/
"""

from __future__ import annotations

import math
import re
from functools import lru_cache

from PIL import Image, ImageDraw, ImageEnhance, ImageFont

from common import (ACCENT, BG, CARDS, FONT_MONO, FONT_SANS, FONT_SANS_REG, H,
                    ICON, MARK, MUTED, TEXT, W)

# Text never runs to the edge of a phone screen. 8% a side is the margin the
# app's own layout uses and it is roughly where a thumb sits.
MARGIN = int(W * 0.08)
SAFE = W - 2 * MARGIN

# The 4:5 slot a carousel posts into: W x SLIDE_H.
SLIDE_H = 1350

# How much of the frame the headline block is allowed to take.
#
# The hook was 0.52 -- half the frame as type -- and that made the two hooks
# fight each other. The opening beat holds one unbroken shot precisely
# because the footage is doing hook work too (a van interior at dawn, a tank
# draining), and burying it under a wall of words means the viewer gets a
# text card with something moving behind it. 0.36 still sets the sentence
# large enough to read in the one second that decides the video, and leaves
# the room legible underneath it.
HOOK_FILL = 0.36
CAPTION_FILL = 0.20

# Where the framed phone sits and where the caption band centres. The audit
# found the caption band crossing the framed phone's own type through the
# scrim -- text on text. The phone is raised and slightly shrunk (top 6% of
# frame, 68% tall, so it ends at 74%) and the band centres at 84%, on the
# ground below the screen body and above the platform's bottom chrome.
PHONE_TOP = 0.06
PHONE_H = 0.68
CAPTION_BAND = 0.84

# The cap on words per caption chunk. Chunks are cut at clause punctuation
# first -- see [chunk_texts] -- so a chunk is a phrase, not a window: the
# audited bank's fixed 3-word windows shipped mid-phrase fragments ("TRIP
# ENDED FOUR") and one 0.25-second orphan flash.
CHUNK_WORDS = 4

# Clause boundaries a voice already pauses at. Cutting captions there means
# every chunk reads as a phrase somebody chose.
CLAUSE_END = re.compile(r"(?<=[,;:.!?—])\s+")


def chunk_texts(text: str) -> list[str]:
    """The spoken line as caption chunks: clause-first, capped, no orphans.

    Split at clause punctuation, then divide any long clause EVENLY under the
    [CHUNK_WORDS] cap -- an even division cannot leave a one-word remainder,
    which is where the orphan flashes came from.
    """
    out: list[str] = []
    for clause in CLAUSE_END.split(text.strip()):
        words = clause.split()
        if not words:
            continue
        n = max(1, math.ceil(len(words) / CHUNK_WORDS))
        size = math.ceil(len(words) / n)
        out += [" ".join(words[i:i + size]) for i in range(0, len(words), size)]
    return out or [""]


@lru_cache(maxsize=64)
def font(path: str, size: int) -> ImageFont.FreeTypeFont:
    return ImageFont.truetype(path, size)


@lru_cache(maxsize=8)
def _mark(height: int, color: tuple[int, int, int]) -> Image.Image | None:
    """The brand mark, recoloured, or None if it is not in the repo.

    Recoloured through its own alpha rather than shipped in two colours: the
    mark is a single flat lime shape, so the alpha channel *is* the artwork
    and tinting it costs nothing. The card needs it dark on lime and lime on
    dark, and neither file exists.

    A missing mark is not an error. Cards without it are still on-brand; a
    foundry that refuses to render because an Android drawable moved is not.
    """
    if not MARK.exists():
        return None
    src = Image.open(MARK).convert("RGBA")
    scale = height / src.height
    src = src.resize((max(1, round(src.width * scale)), height), Image.LANCZOS)
    tinted = Image.new("RGBA", src.size, (*color, 0))
    tinted.putalpha(src.getchannel("A"))
    return tinted


def wrap(draw: ImageDraw.ImageDraw, text: str, f: ImageFont.FreeTypeFont, width: int) -> list[str]:
    """Greedy wrap on measured width, not on character count.

    Character counts lie for proportional fonts: "WILL IT" and "in it in" are
    the same length and nowhere near the same width.
    """
    lines: list[str] = []
    for para in text.split("\n"):
        line = ""
        for word in para.split():
            probe = f"{line} {word}".strip()
            if draw.textlength(probe, font=f) <= width or not line:
                line = probe
            else:
                lines.append(line)
                line = word
        lines.append(line)
    return lines


def balance(draw: ImageDraw.ImageDraw, text: str, f: ImageFont.FreeTypeFont,
            width: int) -> list[str]:
    """Wraps into the same number of lines, but evens out their lengths.

    Greedy wrapping packs each line to the margin and dumps the remainder,
    which on centred display type produces exactly the rag a designer would
    reject: "IT IS NOT / THE / BATTERY. IT / IS THE GREY / TANK." -- a
    one-word line stranded between two full ones.

    Narrowing the measure and re-wrapping greedily was tried first and is not
    enough: greedy strands "THE" at *every* width, because the line before it
    can always take one more short word and the line after it cannot take
    "BATTERY." However the margin moves, the same word ends up alone.

    So this picks the break points properly. Greedy-wrap once to learn how many
    lines the text needs, then choose, over every way of cutting the words into
    exactly that many lines, the one whose lines are closest to equal -- least
    sum of squared deviation from their mean width. A hook is at most a dozen
    words over at most five lines, so the search is a few hundred options and
    exact beats clever.

    Only ever fewer than a hundred words. This is not a paragraph setter and
    the quadratic does not need to be Knuth-Plass.
    """
    words = text.split()
    lines = wrap(draw, text, f, width)
    if len(lines) < 2 or len(words) > 40:
        return lines

    measure = lru_cache(maxsize=None)(
        lambda i, j: draw.textlength(" ".join(words[i:j]), font=f)
    )
    target = len(lines)

    best: tuple[float, list[str]] | None = None

    def search(start: int, remaining: int, widths: list[float], cuts: list[int]) -> None:
        nonlocal best
        if remaining == 1:
            w = measure(start, len(words))
            if w > width:
                return
            spans = widths + [w]
            mean = sum(spans) / len(spans)
            cost = sum((s - mean) ** 2 for s in spans)
            if best is None or cost < best[0]:
                edges = [0] + cuts + [len(words)]
                best = (cost, [" ".join(words[a:b]) for a, b in zip(edges, edges[1:])])
            return
        # Every line must hold at least one word, and leave one for each of
        # the lines still to come.
        for end in range(start + 1, len(words) - remaining + 2):
            w = measure(start, end)
            if w > width:
                break
            search(end, remaining - 1, widths + [w], cuts + [end])

    search(0, target, [], [])
    return best[1] if best else lines


def fit(
    draw: ImageDraw.ImageDraw,
    text: str,
    path: str,
    width: int,
    *,
    start: int,
    minimum: int,
    max_lines: int = 99,
    max_height: int | None = None,
    leading: float = 1.1,
) -> tuple[ImageFont.FreeTypeFont, list[str]]:
    """Largest size at which [text] fits [max_lines] lines and [max_height] px.

    Autofitting rather than picking one size is what lets a hook be three words
    or nine without the caller caring -- and fitting to a *height* rather than
    to a line count is what makes a short hook fill the card instead of
    floating in the middle of it. Six words at 132 px and three words at 132 px
    are the same small block on a 1920 px frame; six words and three words each
    filling half the frame are two different, deliberate-looking cards.

    Text that still will not fit at [minimum] is a script-gate problem, not a
    typesetting one, so the smallest size is returned and the gate is left to
    reject it.
    """
    size = start
    while size > minimum:
        f = font(path, size)
        lines = wrap(draw, text, f, width)
        tall = len(lines) * int(f.size * leading)
        if len(lines) <= max_lines and (max_height is None or tall <= max_height):
            return f, balance(draw, text, f, width)
        size -= 2
    f = font(path, minimum)
    return f, balance(draw, text, f, width)


def _block(
    draw: ImageDraw.ImageDraw,
    lines: list[str],
    f: ImageFont.FreeTypeFont,
    *,
    top: int,
    fill: tuple[int, int, int],
    leading: float = 1.12,
    stroke: int = 0,
    centre: bool = True,
    upto: int | None = None,
    hot: int | None = None,
    hot_fill: tuple[int, int, int] | None = None,
    stroke_fill: tuple[int, int, int] | None = None,
) -> int:
    """Draws stacked lines, returns the y the block ends at.

    [upto] draws only the first N words, at the positions they occupy in the
    complete block. That is the whole trick behind the reveal: layout is
    solved once for the finished sentence, so words arrive into their final
    places instead of the line re-centring under them on every frame.

    [hot] paints the word at that global index in [hot_fill] -- the karaoke
    highlight. Layout is identical whichever word is hot, for the same
    reason [upto] measures against the full line: nothing may shift between
    frames.

    [stroke_fill] defaults to [fill] (the fake-bold trick); a contrasting
    stroke is what keeps type legible over footage.
    """
    step = int(f.size * leading)
    y, seen = top, 0
    for line in lines:
        words = line.split()
        start = seen
        seen += len(words)
        if upto is not None and start >= upto:
            y += step
            continue
        shown = words if upto is None else words[: upto - start]
        if shown:
            # Measured against the *full* line so a partial reveal keeps the
            # finished line's centre, rather than sliding as words land.
            x = (W - draw.textlength(line, font=f)) / 2 if centre else MARGIN
            if hot is None:
                draw.text((x, y), " ".join(shown), font=f, fill=fill,
                          stroke_width=stroke, stroke_fill=stroke_fill or fill)
            else:
                for k, word in enumerate(shown):
                    colr = hot_fill if start + k == hot and hot_fill else fill
                    draw.text((x, y), word, font=f, fill=colr,
                              stroke_width=stroke,
                              stroke_fill=stroke_fill or colr)
                    x += draw.textlength(word + " ", font=f)
        y += step
    return y


def _tracked(draw: ImageDraw.ImageDraw, text: str, f: ImageFont.FreeTypeFont,
             *, x: int, y: int, fill, tracking: float = 0.18) -> None:
    """Letter-spaced small caps. Pillow has no tracking, so it is drawn by hand.

    Only ever used on eyebrows. A tracked mono eyebrow over a headline is the
    cheapest signal available that a person laid the page out, and it is what
    the app's own `gateEyebrow` and `payoffEyebrow` already do on screen.
    """
    extra = f.size * tracking
    for ch in text:
        draw.text((x, y), ch, font=f, fill=fill)
        x += draw.textlength(ch, font=f) + extra


def _chrome(img: Image.Image, eyebrow: str, ink: tuple[int, int, int]) -> None:
    """Eyebrow at the top, brand mark at the foot. Every card wears both."""
    d = ImageDraw.Draw(img)
    if eyebrow:
        _tracked(d, eyebrow.upper(), font(str(FONT_MONO), 30),
                 x=MARGIN, y=int(H * 0.075), fill=ink)
    mark = _mark(64, ink)
    if mark:
        img.paste(mark, (MARGIN, int(H * 0.90)), mark)


@lru_cache(maxsize=256)
def _hook_layout(text: str) -> tuple[int, tuple[str, ...]]:
    """The hook's solved size and line breaks. Cached -- every reveal reuses it.

    The line ceiling scales with the word count, at roughly two words a line.
    Without it, "largest size that fits" always wins by adding lines: "Grey
    water runs out first." came out as five lines of one word each at 180 px,
    which is even, enormous, and a column rather than a sentence. Capping at
    three lines for five words sets it a little smaller and reads as a
    headline. The 5-line ceiling still applies to the longest hooks the gate
    allows.
    """
    probe = ImageDraw.Draw(Image.new("RGB", (8, 8)))
    words = max(1, len(text.split()))
    f, lines = fit(
        probe, text.upper(), str(FONT_SANS), SAFE,
        start=240, minimum=54,
        max_lines=max(1, min(5, math.ceil(words / 2))),
        max_height=int(H * HOOK_FILL),
    )
    return f.size, tuple(lines)


def hook_card(text: str, *, eyebrow: str = "Vantera", upto: int | None = None,
              invert: bool = False) -> Image.Image:
    """The opening card: the largest type in the video, on brand lime.

    Lime ground, near-black text. BRIEF.md argues this for the App Store set
    and the argument is stronger for video: the first frame competes against a
    scrolling thumb, and this is the highest-contrast pairing the brand owns.

    [invert] swaps to lime-on-near-black, which is the only other pairing the
    brand owns and the obvious thing to test a thumbnail against. It exists so
    every video ships two covers -- see `render.render`.

    [upto] draws only the first N words -- see [hook_reveals].
    """
    ground, ink = (BG, ACCENT) if invert else (ACCENT, BG)
    img = Image.new("RGB", (W, H), ground)
    d = ImageDraw.Draw(img)
    size, lines = _hook_layout(text)
    f = font(str(FONT_SANS), size)
    height = len(lines) * int(f.size * 1.08)
    _block(d, list(lines), f, top=(H - height) // 2, fill=ink, stroke=1,
           leading=1.08, upto=upto)
    _chrome(img, eyebrow, ink)
    return img


def _steps(text: str) -> list[int]:
    """Cumulative word counts to reveal at -- one step per *sentence*.

    Line-based steps were the first fix and the audit showed why they are not
    enough: "POV: YOU" is a complete layout line and still a fragment of a
    thought, and it was both the autoplay frame and the loop target. A
    sentence boundary is the only cut at which a partial state is a complete
    thought, so frame 0 always carries the full first sentence -- a one-
    sentence hook simply lands whole at t=0 and the reveal machinery has
    nothing to do.
    """
    words = text.split()
    total = len(words)
    if total <= 1:
        return [total]
    steps, seen = [], 0
    for part in re.split(r"(?<=[.!?])\s+", text.strip()):
        seen += len(part.split())
        steps.append(min(seen, total))
    steps = sorted({s for s in steps if s > 0})
    if not steps or steps[-1] != total:
        steps = (steps or []) + [total]
    return steps


def hook_reveals(text: str, *, eyebrow: str = "Vantera") -> list[Image.Image]:
    """The hook card as a sequence, a line at a time."""
    return [hook_card(text, eyebrow=eyebrow, upto=n) for n in _steps(text)]


def caption_chunks(text: str) -> list[Image.Image]:
    """The spoken line as a sequence of overlays, a few words at a time.

    Short-form is watched muted, so this is not an accessibility extra -- for
    most viewers it *is* the audio. The first cut set the whole line at once,
    up to four lines of dense capitals held for the length of the beat, which
    is a wall of text rather than a caption. Two or three words at a time,
    landing with the voice, is what every caption tool converges on and it is
    the single largest retention lever available in the format.

    No aligner is involved and none is needed: the beat's wav is measured by
    `ffprobe` and the chunks are distributed across it by character count.
    Knowing the words in advance is worth more than any speech recogniser.
    """
    return [_caption_frame(g) for g in chunk_texts(text)]


def _caption_frame(text: str, hot: int | None = None) -> Image.Image:
    """One caption chunk, scrimmed, sitting clear of the platform's own UI.

    [hot] is the karaoke highlight: that word (global index within this
    chunk) is set in the accent while the rest stay white. Layout never
    moves between hot states -- `_block` solves it from the full chunk.
    """
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    if not text:
        return img
    d = ImageDraw.Draw(img)
    f, lines = fit(d, text.upper(), str(FONT_SANS), SAFE, start=104, minimum=44,
                   max_lines=2, max_height=int(H * CAPTION_FILL))

    step = int(f.size * 1.14)
    height = len(lines) * step

    # A scrim rather than a box, and *constant geometry*: the band is always
    # the two-line height, centred on CAPTION_BAND of frame, whatever this
    # chunk's own line count is. Sizing it per chunk made the dark band jump
    # between a one-line and a two-line chunk -- the clearest "generated"
    # tell in the whole caption strip. The band sits on the ground BELOW the
    # framed phone (see `device_chrome` / `render.app_clips`): the audit
    # found captions overlapping the app's own type through the scrim, which
    # is text on text.
    band_h = 2 * step + 68
    band_top = int(H * CAPTION_BAND) - band_h // 2
    top = int(H * CAPTION_BAND) - height // 2
    d.rectangle([0, band_top, W, band_top + band_h], fill=(*BG, 170))
    _block(d, lines, f, top=top, fill=TEXT, leading=1.14, stroke=1,
           hot=hot, hot_fill=ACCENT)
    return img


def caption_word_frames(text: str, groups: list[list[str]] | None = None
                        ) -> list[list[Image.Image]]:
    """Karaoke: per chunk, one frame per word with that word in the accent.

    The single most standard retention device in the format. A chunk is one
    PNG per word whose only difference is which word is lime; `render` swaps
    them on the word clock, so the highlight tracks the voice. [groups] lets
    `render` pass chunks it has already merged against the cps/min-display
    rule; by default the clause chunking decides.
    """
    if groups is None:
        groups = [c.split() for c in chunk_texts(text)]
    out = []
    for g in groups:
        chunk = " ".join(g)
        out.append([_caption_frame(chunk, hot=j) for j in range(len(g))])
    return out or [[_caption_frame("")]]


def hook_overlay(text: str, *, upto: int | None = None) -> Image.Image:
    """The hook in display type over footage, not on a slate.

    The first 800 ms decide the video, and a flat lime card is the one frame
    every automated account opens on -- so the default open is now the hook
    *over the app in motion*. Display size (a step down from the card), a
    dark stroke and a soft scrim keep it readable over anything.

    Sits with its centre around 42% of frame height: below the app's hero
    number, above the caption band.
    """
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    if not text:
        return img
    d = ImageDraw.Draw(img)
    size, lines = _hook_layout(text)
    size = max(54, int(size * 0.7))
    f = font(str(FONT_SANS), size)
    step = int(size * 1.1)
    height = len(lines) * step
    top = int(H * 0.42) - height // 2
    # Near-opaque, not a tint. At alpha 150 the app's own body copy read
    # straight through the hook -- text on text, the same fault the caption
    # band had against the framed phone. The hook owns the first second; the
    # product is still visible above and below the band.
    d.rectangle([0, top - 48, W, top + height + 40], fill=(*BG, 232))
    _block(d, list(lines), f, top=top, fill=ACCENT,
           stroke=max(2, size // 30), stroke_fill=BG, leading=1.1, upto=upto)
    return img


def hook_overlay_reveals(text: str) -> list[Image.Image]:
    """The over-footage hook arriving a line at a time, like the card."""
    return [hook_overlay(text, upto=n) for n in _steps(text)]


def end_card(name: str, line: str, store: str = "", *, upto: int | None = None) -> Image.Image:
    """The CTA tail, concat'd rather than burned into the body.

    [store] is empty until there is a listing URL, and when it is empty this
    card makes no store claim at all -- it is a brand end card. That is the
    whole reason the CTA is a separate segment: filling it in later is one
    config change and one concat pass, not a re-render of the bank.

    When it is set, it is set in the **accent** on a chip rather than in muted
    grey below the fold. On an organic feed there is no link to tap: the only
    route from wanting the app to having it is the viewer remembering a name
    and typing it into a store search. That row is therefore not a footnote,
    it is the entire call to action, and the first cut had it as the quietest
    thing on the card.
    """
    img = Image.new("RGB", (W, H), BG)
    d = ImageDraw.Draw(img)

    mark = _mark(150, ACCENT)
    top = int(H * 0.26)
    if mark:
        img.paste(mark, ((W - mark.width) // 2, top), mark)
        top += mark.height + 40

    # The wordmark is set as written -- "Vantera", one canonical casing
    # everywhere. Force-uppercasing it here made the end card spell the brand
    # differently from the voice, the caption and the pinned comment.
    f, lines = fit(d, name, str(FONT_SANS), SAFE, start=170, minimum=80,
                   max_lines=1, max_height=int(H * 0.14))
    end = _block(d, lines, f, top=top, fill=ACCENT, stroke=1)

    if upto is None or upto >= 1:
        sf, slines = fit(d, line, str(FONT_SANS), SAFE, start=62, minimum=32,
                         max_lines=3, max_height=int(H * 0.16))
        end = _block(d, slines, sf, top=end + 44, fill=TEXT)

        if store and (upto is None or upto >= 1):
            tf, tlines = fit(d, store, str(FONT_SANS), SAFE, start=54,
                             minimum=30, max_lines=2, max_height=int(H * 0.12))
            step = int(tf.size * 1.16)
            box_top = end + 64
            box_h = len(tlines) * step
            # A filled chip, because this is a button the viewer has to perform
            # themselves. Grey text under a logo reads as legal small print.
            d.rounded_rectangle(
                [MARGIN - 8, box_top - 26, W - MARGIN + 8, box_top + box_h + 20],
                radius=28, fill=ACCENT,
            )
            _block(d, tlines, tf, top=box_top, fill=BG, leading=1.16)
    return img


def end_reveals(name: str, line: str, store: str = "") -> list[Image.Image]:
    """Mark and name, then the line, then the store row.

    The loop frame is *not* appended here, and that is deliberate. It has to be
    the video's real opening frame, and only `render` knows what that is: an
    archetype that opens on `number` starts on a dark mono card, not on the
    lime hook card, and appending a hook card to it produced a "loop" between
    two frames that looked nothing like each other. `render.render` extracts
    frame zero of its own first segment instead, which is exact by
    construction whatever the opening visual turns out to be.

    Two steps only. The audit found the CTA was the densest beat in the
    video -- four text elements in as many arrivals -- so the line and the
    store chip now land together.
    """
    return [end_card(name, line, store, upto=n) for n in (0, 1)]


def end_overlay(name: str, line: str, store: str = "",
                *, upto: int | None = None) -> Image.Image:
    """The CTA over the product, not over a slate.

    The first bank spent its last 5.7 seconds on a static logo card -- nearly
    a third of every video on the frame with the least to look at. This is
    the same content on transparency with a bottom scrim, composited over app
    footage by `render.cta_segment`, so the close plays over the thing being
    sold.
    """
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    band_top = int(H * 0.50)
    d.rectangle([0, band_top, W, H], fill=(*BG, 190))
    y = band_top + 64

    mark = _mark(110, ACCENT)
    if mark:
        img.paste(mark, ((W - mark.width) // 2, y), mark)
        y += 110 + 28

    # One canonical wordmark casing -- never force-uppercased.
    f, lines = fit(d, name, str(FONT_SANS), SAFE, start=140, minimum=70,
                   max_lines=1, max_height=int(H * 0.10))
    y = _block(d, lines, f, top=y, fill=ACCENT, stroke=1)

    if upto is None or upto >= 1:
        sf, slines = fit(d, line, str(FONT_SANS), SAFE, start=56, minimum=30,
                         max_lines=3, max_height=int(H * 0.12))
        y = _block(d, slines, sf, top=y + 32, fill=TEXT)

        if store and (upto is None or upto >= 1):
            tf, tlines = fit(d, store, str(FONT_SANS), SAFE, start=52,
                             minimum=30, max_lines=2, max_height=int(H * 0.10))
            step = int(tf.size * 1.16)
            box_top = y + 48
            box_h = len(tlines) * step
            d.rounded_rectangle(
                [MARGIN - 8, box_top - 22, W - MARGIN + 8, box_top + box_h + 16],
                radius=26, fill=ACCENT,
            )
            _block(d, tlines, tf, top=box_top, fill=BG, leading=1.16)
    return img


def end_overlay_reveals(name: str, line: str, store: str = "") -> list[Image.Image]:
    """Mark and name, then line and chip together -- two arrivals, no more."""
    return [end_overlay(name, line, store, upto=n) for n in (0, 1)]


@lru_cache(maxsize=4)
def _icon(size: int) -> Image.Image | None:
    """The store icon, squircle-rounded with a hairline ring, or None.

    Radius 0.23 matches `tool/gen_icons.py`, so the card shows the shape the
    store will. The ring separates the dark tile from the near-black ground --
    a drop shadow is invisible on this palette.
    """
    if not ICON.exists():
        return None
    src = Image.open(ICON).convert("RGBA").resize((size, size), Image.LANCZOS)
    mask = Image.new("L", (size, size), 0)
    ImageDraw.Draw(mask).rounded_rectangle(
        [0, 0, size - 1, size - 1], radius=int(size * 0.23), fill=255)
    src.putalpha(mask)
    ring = tuple(v // 2 for v in MUTED)
    ImageDraw.Draw(src).rounded_rectangle(
        [1, 1, size - 2, size - 2], radius=int(size * 0.23),
        outline=ring, width=3)
    return src


def brand_card(name: str, *, upto: int | None = None) -> Image.Image:
    """Name drop #1: the real store icon with the name, said and shown at once.

    The strategy this serves: never name the app while the viewer still thinks
    it might be an ad, then -- at peak desire -- say it and show it in the same
    beat, with the icon, because the icon is what they will recognise in the
    App Store search results. The store instruction is NOT here: that claim
    lives in the retaggable CTA tail so the whole bank stays honest about a
    listing that does not exist yet.
    """
    img = Image.new("RGB", (W, H), BG)
    d = ImageDraw.Draw(img)
    icon = _icon(380)
    y = int(H * 0.32)
    if icon:
        img.paste(icon, ((W - icon.width) // 2, y), icon)
        y += icon.height + 64
    if upto is None or upto >= 1:
        # The wordmark as written -- "Vantera" -- the same casing the voice
        # spells, the caption prints and the store listing will show.
        f, lines = fit(d, name, str(FONT_SANS), SAFE, start=190,
                       minimum=80, max_lines=1, max_height=int(H * 0.14))
        _block(d, lines, f, top=y, fill=ACCENT, stroke=1)
    return img


def brand_reveals(name: str) -> list[Image.Image]:
    """The icon lands first, then the name arrives under it."""
    return [brand_card(name, upto=0), brand_card(name)]


def device_chrome(sw: int, sh: int, top: int | None = None
                  ) -> tuple[Image.Image, Image.Image]:
    """Ground and rounded-corner mask for framed app footage.

    A (sw x sh) screen sits on the brand ground behind phone-like corner
    radii and a hairline outline, so app footage reads as somebody's phone
    rather than a UI filling the frame. [top] is the screen's y -- the
    caption-band geometry depends on it (see PHONE_TOP); default is centred
    for callers that composite their own layout. Returned as (background,
    mask) for ffmpeg's alphamerge/overlay; `render.app_clips` composites.
    """
    radius = int(sw * 0.09)
    x = (W - sw) // 2
    y = (H - sh) // 2 if top is None else top
    bg = Image.new("RGB", (W, H), BG)
    ImageDraw.Draw(bg).rounded_rectangle(
        [x - 4, y - 4, x + sw + 3, y + sh + 3], radius=radius + 4,
        outline=tuple(v // 2 for v in MUTED), width=3)
    mask = Image.new("L", (sw, sh), 0)
    ImageDraw.Draw(mask).rounded_rectangle(
        [0, 0, sw - 1, sh - 1], radius=radius, fill=255)
    return bg, mask


def cover_product(hook: str, frame) -> Image.Image:
    """A product-forward cover: the real dashboard with the hook over it.

    Both first-bank covers were text slates, so the one thing every viewer
    saw first never showed the product. This crops a real home-screen frame
    the way `render.app_clips` does (top-biased, hero number kept), scrims
    the lower third, and sets the hook there in the accent.
    """
    img = Image.open(frame).convert("RGB")
    scale = W / img.width
    img = img.resize((W, max(H, round(img.height * scale))), Image.LANCZOS)
    y0 = int((img.height - H) * 0.35)
    img = img.crop((0, y0, W, y0 + H)).convert("RGBA")

    d = ImageDraw.Draw(img)
    f, lines = fit(d, hook.upper(), str(FONT_SANS), SAFE, start=150, minimum=54,
                   max_lines=4, max_height=int(H * 0.24))
    step = int(f.size * 1.1)
    height = len(lines) * step
    top = H - height - 150
    scrim = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(scrim).rectangle([0, top - 56, W, H], fill=(*BG, 200))
    img.alpha_composite(scrim)
    d = ImageDraw.Draw(img)
    _block(d, list(lines), f, top=top, fill=ACCENT,
           stroke=max(2, f.size // 30), stroke_fill=BG, leading=1.1)
    _chrome(img, "Vantera", ACCENT)
    return img.convert("RGB")


# -- carousels ---------------------------------------------------------------

# The 4:5 panel's content band: below the counter/mark chrome, above the
# pips. Every builder centres its stack inside the band. The old cut
# anchored content at a fixed y and let the bottom third of every panel
# sit empty, which read as unfinished rather than minimal.
BAND_TOP = MARGIN + 120
BAND_BOT = SLIDE_H - MARGIN - 80

# The product slide's screenshot treatment. Frames film at 1179x2556 and
# the dashboard's hero number lives in the top half, so the source is
# halved before fitting: the whole-screen crop of the old cut sliced the
# resource rings mid-arc at the window edge, which read as a mis-crop.
# The dark UI sits on a near-black panel, so a small brightness/contrast
# gain lifts it off the ground -- knobs, not laws: raise the gain if a
# future screen films darker.
SHOT_TOP_CROP = 0.5
SHOT_BRIGHT = 1.12
SHOT_CONTRAST = 1.06


def _centred(stack_h: int, band: tuple[int, int] = (BAND_TOP, BAND_BOT)) -> int:
    """Top y that centres a stack of [stack_h] px inside the content band."""
    top, bot = band
    return top + max(0, (bot - top - stack_h) // 2)


def _slide(index: int, total: int, ground: tuple[int, int, int]
           ) -> tuple[Image.Image, ImageDraw.ImageDraw, dict]:
    """A blank 4:5 panel with the chrome already on: counter, mark, pips.

    Every panel wears the same chrome so the set reads as one post; the
    builders below differ only in what they put between it and the pips.
    Returns the image, its draw, and the palette for that ground.
    """
    img = Image.new("RGB", (W, SLIDE_H), ground)
    d = ImageDraw.Draw(img)
    pal = {"ink": BG, "accent": BG} if ground == ACCENT else \
          {"ink": TEXT, "accent": ACCENT}
    d.text((MARGIN, MARGIN), f"{index:02d}/{total:02d}",
           font=font(str(FONT_MONO), 36), fill=pal["accent"])
    mark = _mark(46, pal["accent"])
    if mark:
        img.paste(mark, (W - MARGIN - mark.width, MARGIN - 8), mark)
    r, gap = 12, 34
    cx = (W - (total - 1) * gap) // 2
    cy = SLIDE_H - MARGIN
    for i in range(1, total + 1):
        box = [cx - r, cy - r, cx + r, cy + r]
        d.ellipse(box, fill=pal["accent"] if i == index else None,
                  outline=pal["accent"], width=4)
        cx += gap
    return img, d, pal


def _swipe_chip(img: Image.Image, d: ImageDraw.ImageDraw, y: int,
                fill: tuple[int, int, int], ink: tuple[int, int, int]) -> None:
    """Slide one's affordance: SWIPE and a drawn arrow, bottom left.

    The grid preview shows the first panel alone, so the first panel is the
    only one that has to say there are more. The arrow is drawn, not typed:
    no font in the repo is guaranteed to carry a glyph for it.
    """
    label = "SWIPE"
    f = font(str(FONT_MONO), 34)
    tw = d.textlength(label, font=f)
    pad, arrow, h = 40, 64, 76
    w = int(pad * 2 + tw + 18 + arrow)
    d.rounded_rectangle([MARGIN, y, MARGIN + w, y + h], radius=h // 2,
                        fill=fill)
    ty = y + (h - f.size) // 2 - 6
    d.text((MARGIN + pad, ty), label, font=f, fill=ink)
    ax, ay = MARGIN + pad + tw + 18, y + h // 2
    d.line([ax, ay, ax + arrow - 12, ay], fill=ink, width=8)
    d.line([ax + arrow - 26, ay - 15, ax + arrow - 10, ay], fill=ink, width=8)
    d.line([ax + arrow - 26, ay + 15, ax + arrow - 10, ay], fill=ink, width=8)


def slide_hook(text: str, index: int, total: int) -> Image.Image:
    """Slide one: the hook, set like a reel hook so the formats match.

    Uppercase display type on brand lime, centred in the band -- the grid
    preview shows this panel alone, so it has to hold the canvas by
    itself: a short hook renders enormous, a long one merely large, and
    neither floats in the top half over dead lime. The swipe chip stays:
    a first slide that does not say "there is more" is a single post.
    """
    img, d, pal = _slide(index, total, ACCENT)
    f, lines = fit(d, text.upper(), str(FONT_SANS), SAFE, start=200, minimum=54,
                   max_lines=4, max_height=int(SLIDE_H * 0.55))
    top = _centred(len(lines) * int(f.size * 1.08))
    _block(d, lines, f, top=top, fill=pal["ink"], leading=1.08,
           centre=False, stroke=1)
    _swipe_chip(img, d, SLIDE_H - MARGIN - 38, BG, ACCENT)
    return img


def slide_myth(thinks: str, actually: str, index: int, total: int) -> Image.Image:
    """Slide two: the belief the viewer holds, then the correction.

    The myth is small, light and muted; the truth is the largest thing on
    the panel. The size contrast is the argument -- the slide reads
    correctly before it is read at all -- and the whole stack is centred
    so the correction lands in the panel's middle, not its top third.
    """
    img, d, pal = _slide(index, total, BG)
    mf, mlines = fit(d, thinks, str(FONT_SANS_REG), SAFE, start=60, minimum=42,
                     max_lines=3, max_height=190)
    tf, tlines = fit(d, actually, str(FONT_SANS), SAFE, start=96, minimum=58,
                     max_lines=4, max_height=360)
    myth_h = len(mlines) * int(mf.size * 1.25)
    truth_h = len(tlines) * int(tf.size * 1.12)
    y = _centred(30 + 64 + myth_h + 120 + 30 + 64 + truth_h)
    _tracked(d, "YOU THINK", font(str(FONT_MONO), 30), x=MARGIN, y=y, fill=MUTED)
    y = _block(d, mlines, mf, top=y + 64, fill=MUTED, leading=1.25, centre=False)
    y += 120
    _tracked(d, "ACTUALLY", font(str(FONT_MONO), 30), x=MARGIN, y=y, fill=ACCENT)
    _block(d, tlines, tf, top=y + 64, fill=pal["ink"], leading=1.12, centre=False,
           stroke=1)
    return img


def slide_reveals(label: str, hue: tuple[int, int, int], ask: str,
                  reveal: str, index: int, total: int) -> Image.Image:
    """Slide three: the thesis, at the size only a thesis earns.

    The old cut gave this panel to the viewer's own question at display
    size -- a wall of type that added nothing the viewer did not already
    wonder, while the answer hid inside slide four's screenshot. The
    question survives as a small muted line under the resource eyebrow,
    and the belief's distilled reveal takes the canvas: one short
    statement, the largest type in the set, underlined in the resource
    hue. Without a reveal the question itself carries the panel at
    display size, as before.
    """
    img, d, pal = _slide(index, total, BG)
    y0 = BAND_TOP
    _tracked(d, label.upper(), font(str(FONT_MONO), 30), x=MARGIN, y=y0,
             fill=hue)
    d.rectangle([MARGIN, y0 + 64, MARGIN + 140, y0 + 76], fill=hue)
    band = (y0 + 140, BAND_BOT)
    if not reveal:
        f, lines = fit(d, ask, str(FONT_SANS), SAFE, start=110, minimum=56,
                       max_lines=4, max_height=int(SLIDE_H * 0.34))
        top = _centred(len(lines) * int(f.size * 1.12), band)
        _block(d, lines, f, top=top, fill=pal["ink"], leading=1.12,
               centre=False, stroke=1)
        return img
    af, alines = (fit(d, ask, str(FONT_SANS_REG), SAFE, start=44, minimum=34,
                      max_lines=2, max_height=120)
                  if ask else (None, []))
    rf, rlines = fit(d, reveal, str(FONT_SANS), SAFE, start=130, minimum=64,
                     max_lines=3, max_height=int(SLIDE_H * 0.42))
    ask_h = len(alines) * int(af.size * 1.25) if af else 0
    reveal_h = len(rlines) * int(rf.size * 1.12)
    bar_w = min(SAFE, int(max(d.textlength(t, font=rf) for t in rlines)))
    stack = (ask_h + 90 if ask_h else 0) + reveal_h + 44 + 14
    y = _centred(stack, band)
    if ask_h:
        _block(d, alines, af, top=y, fill=MUTED, leading=1.25, centre=False)
        y += ask_h + 90
    _block(d, rlines, rf, top=y, fill=pal["ink"], leading=1.12, centre=False,
           stroke=1)
    y += reveal_h + 44
    d.rectangle([MARGIN, y, MARGIN + bar_w, y + 14], fill=hue)
    return img


def _framed_shot(frame: str, hue: tuple[int, int, int],
                 win_w: int, win_h: int) -> Image.Image:
    """An app frame cropped into the panel's window, rounded and ringed.

    Frames film at 1179x2556 and the dashboard's hero number lives in the
    top half, so the source is halved before fitting (SHOT_TOP_CROP): the
    whole-screen crop of the old cut ran the window over the resource
    rings and sliced them mid-arc, which read as a mis-crop. The dark UI
    sits on the near-black ground, so a small brightness/contrast gain
    lifts it off, and the ring is drawn at full hue -- the half-strength
    ring of the old cut vanished against the panel.
    """
    src = Image.open(frame).convert("RGB")
    src = src.crop((0, 0, src.width, int(src.height * SHOT_TOP_CROP)))
    scale = win_w / src.width
    src = src.resize((win_w, round(src.height * scale)), Image.LANCZOS)
    if src.height > win_h:
        src = src.crop((0, 0, win_w, win_h))
    elif src.height < win_h:
        pad = Image.new("RGB", (win_w, win_h), BG)
        pad.paste(src, (0, 0))
        src = pad
    src = ImageEnhance.Brightness(src).enhance(SHOT_BRIGHT)
    src = ImageEnhance.Contrast(src).enhance(SHOT_CONTRAST)
    mask = Image.new("L", (win_w, win_h), 0)
    radius = int(win_w * 0.055)
    ImageDraw.Draw(mask).rounded_rectangle(
        [0, 0, win_w - 1, win_h - 1], radius=radius, fill=255)
    src.putalpha(mask)
    ImageDraw.Draw(src).rounded_rectangle(
        [1, 1, win_w - 2, win_h - 2], radius=radius, outline=hue, width=4)
    return src


def slide_product(headline: str, frame: str | None,
                  hue: tuple[int, int, int], index: int, total: int,
                  proof: str = "") -> Image.Image:
    """Slide four: what the app does, above the app itself.

    A tool pitched in prose is a claim; the same sentence above a screenshot
    of the tool doing it is a demonstration, and the screenshot carries the
    proof line's job -- so with a frame the proof is not also set as prose.
    The stack is centred and the window takes a bounded share of the panel
    instead of draining to the pips, so the screenshot reads as a placed
    object rather than a filler. Without filmed frames the proof supports
    the headline and type owns the panel.
    """
    img, d, pal = _slide(index, total, BG)
    _tracked(d, "VANTERA", font(str(FONT_MONO), 30), x=MARGIN, y=BAND_TOP,
             fill=hue)
    f, lines = fit(d, headline, str(FONT_SANS), SAFE, start=88, minimum=52,
                   max_lines=3, max_height=int(SLIDE_H * 0.20))
    head_h = len(lines) * int(f.size * 1.12)
    stack = 64 + head_h
    if frame:
        win_h = min(int(SLIDE_H * 0.52), BAND_BOT - BAND_TOP - stack - 56)
        stack += 56 + win_h
        y = _centred(stack)
        _block(d, lines, f, top=y + 64, fill=pal["ink"], leading=1.12,
               centre=False, stroke=1)
        img.paste(_framed_shot(frame, hue, SAFE, win_h),
                  (MARGIN, y + 64 + head_h + 56))
    else:
        y = _centred(stack + (56 if proof else 0))
        _block(d, lines, f, top=y + 64, fill=pal["ink"], leading=1.12,
               centre=False, stroke=1)
        if proof:
            pf, plines = fit(d, proof, str(FONT_SANS_REG), SAFE, start=56,
                             minimum=40, max_lines=3, max_height=int(SLIDE_H * 0.14))
            _block(d, plines, pf, top=y + 64 + head_h + 56, fill=TEXT,
                   leading=1.3, centre=False)
    return img


def slide_cta(name: str, line: str, store: str, index: int, total: int
              ) -> Image.Image:
    """The last panel: the brand moment, on the loudest ground the brand owns.

    The end card's anatomy -- icon, wordmark, line, store chip -- adapted to
    the 4:5 slot and inverted for lime, the whole group centred so the
    panel reads as one deliberate object instead of a top-anchored stack
    over empty lime.
    """
    img, d, pal = _slide(index, total, ACCENT)
    ink = pal["ink"]
    icon = _icon(280)
    f, lines = fit(d, name, str(FONT_SANS), SAFE, start=170, minimum=80,
                   max_lines=1, max_height=int(SLIDE_H * 0.13))
    name_h = len(lines) * int(f.size * 1.12)
    line_h = chip_h = 0
    sf, slines, tf, tlines = None, [], None, []
    if line:
        sf, slines = fit(d, line, str(FONT_SANS_REG), SAFE, start=52,
                         minimum=36, max_lines=2, max_height=int(SLIDE_H * 0.09))
        line_h = len(slines) * int(sf.size * 1.25)
    if store:
        tf, tlines = fit(d, store, str(FONT_SANS), SAFE - 112, start=44,
                         minimum=30, max_lines=2)
        chip_h = len(tlines) * int(tf.size * 1.2) + 56
    icon_h = icon.height + 70 if icon else 0
    stack = (icon_h + name_h + (36 + line_h if line else 0)
             + (56 + chip_h if store else 0))
    y = _centred(stack)
    if icon:
        img.paste(icon, ((W - icon.width) // 2, y), icon)
        y += icon.height + 70
    y = _block(d, lines, f, top=y, fill=ink, stroke=1)
    if line:
        y = _block(d, slines, sf, top=y + 36, fill=ink, leading=1.25)
    if store:
        chip_w = int(max(d.textlength(t, font=tf) for t in tlines)) + 112
        x0 = (W - chip_w) // 2
        d.rounded_rectangle([x0, y + 56, x0 + chip_w, y + 56 + chip_h],
                            radius=chip_h // 2, fill=BG)
        _block(d, tlines, tf, top=y + 56 + 28, fill=ACCENT, leading=1.2)
    return img


def demo() -> None:
    """Self-check plus a visual sample set, since type is judged by eye."""
    probe = ImageDraw.Draw(Image.new("RGB", (10, 10)))

    # Wrapping must measure, not count. This string is far too wide for 200px
    # at 60pt, so it has to break into several lines.
    f = font(str(FONT_SANS), 60)
    assert len(wrap(probe, "the grey tank is what sends you home", f, 200)) > 3
    assert wrap(probe, "short", f, 2000) == ["short"], "no needless wrapping"
    assert wrap(probe, "a\nb", f, 2000) == ["a", "b"], "explicit newlines kept"

    # A word wider than the line must still emit, not loop forever.
    assert wrap(probe, "Pneumonoultramicroscopicsilicovolcanoconiosis", f, 50) == [
        "Pneumonoultramicroscopicsilicovolcanoconiosis"
    ], "an unbreakable word must be emitted whole"

    # The contract that matters: a hook must FILL the card. The first cut set
    # everything at 132px, so a three-word hook took 15% of a 1920px frame and
    # looked like a slide. Both of these have to come out large, and the short
    # one has to come out larger than the long one.
    short_f, short_l = fit(probe, "YOUR NUMBER, LIVE.", str(FONT_SANS), SAFE,
                           start=240, minimum=54, max_lines=5, max_height=int(H * HOOK_FILL))
    long_f, long_l = fit(probe, "EVERYONE BUILDS FOR POWER BUT GREY WATER DECIDES",
                         str(FONT_SANS), SAFE, start=240, minimum=54, max_lines=5,
                         max_height=int(H * HOOK_FILL))
    short_fill = len(short_l) * short_f.size * 1.08 / H
    long_fill = len(long_l) * long_f.size * 1.08 / H
    assert short_fill > 0.30, f"a short hook must fill the card, got {short_fill:.0%}"
    assert long_fill > 0.30, f"a long hook must fill the card too, got {long_fill:.0%}"
    assert short_f.size > long_f.size, "fewer words must be set larger"
    assert long_fill <= HOOK_FILL + 0.02, "and neither may overflow its share"

    # A nine-word hook -- the gate's ceiling -- must still be readable.
    assert long_f.size >= 70, f"the longest allowed hook set at {long_f.size}px"

    # Lines must hold words, not stack them. Fitting purely to height always
    # wins by adding lines, and "Grey water runs out first." came out as five
    # single-word lines: even, enormous, and a column rather than a sentence.
    for probe_text in ("Grey water runs out first.", "Your number, live.",
                       "Not the battery. The grey tank.",
                       "Most van dwellers guess. You are about to know."):
        n_words = len(probe_text.split())
        _, plines = _hook_layout(probe_text)
        assert len(plines) <= math.ceil(n_words / 2), (
            f"{probe_text!r} stacked to {len(plines)} lines: {plines}"
        )
    # The case that motivated the cap: five words used to come out as five
    # single-word lines because more lines meant a larger size.
    _, stacked = _hook_layout("Grey water runs out first.")
    assert len(stacked) == 3, f"expected a three-line headline, got {stacked}"
    assert all(len(x.split()) >= 1 for x in stacked)

    # Wrapping must be balanced, not greedy. Greedy left a one-word line
    # stranded between two full ones on the most common hook shape in the
    # corpus, which is the sort of rag that reads as "generated".
    ragged = "IT IS NOT THE BATTERY. IT IS THE GREY TANK."
    bf = font(str(FONT_SANS), 120)
    greedy = wrap(probe, ragged, bf, SAFE)
    evened = balance(probe, ragged, bf, SAFE)
    assert len(evened) == len(greedy), "balancing must not add or drop a line"
    assert " ".join(evened).split() == ragged.split(), "and must not lose a word"
    span = lambda ls: max(probe.textlength(x, font=bf) for x in ls) - min(
        probe.textlength(x, font=bf) for x in ls)
    assert span(evened) < span(greedy), (
        f"balanced rag {span(evened):.0f}px is no better than greedy {span(greedy):.0f}px"
    )
    # Word counts are the wrong metric -- "BATTERY." alone is a full line and
    # "IT IS" alone is not. Evenness of *width* is the property, so that is
    # what gets asserted: no line may sit far off the block's mean measure.
    spans = [probe.textlength(x, font=bf) for x in evened]
    mean = sum(spans) / len(spans)
    worst = max(abs(x - mean) for x in spans) / SAFE
    assert worst < 0.34, f"line {worst:.0%} off the mean measure: {evened}"

    # The reveal must be cumulative, must end on the whole sentence, and must
    # not move the words that are already on screen.
    text = "Not the battery. The grey tank."
    steps = _steps(text)
    assert steps[-1] == len(text.split()), "the last frame is the whole hook"
    assert steps == sorted(set(steps)), "strictly increasing, no repeats"
    frames = hook_reveals(text)
    assert len(frames) == len(steps) >= 2, "a two-sentence hook arrives in stages"

    # Every partial state must be a complete SENTENCE -- "POV: YOU" was a
    # complete layout line and still a fragment of a thought, and it was both
    # the autoplay frame and the loop target. Frame 0 carries the whole first
    # sentence.
    assert steps == [3, 6], f"reveal must break on sentences: {steps}"

    # A one-sentence hook has no earlier stopping point that is a complete
    # thought, so it lands whole at t=0 -- frame 0 is never a partial.
    assert _steps("POV: you know exactly how long you have got.") == [9]
    one = _steps("Your number, live.")
    assert one == [3], one
    assert frames[0] != frames[-1], "the first frame is not the finished card"
    assert all(im.size == (W, H) for im in frames)

    # Layout is solved from the full text, so the finished frame and the card
    # drawn in one go must be byte-identical -- that is what proves nothing
    # re-centres as words land.
    assert hook_reveals(text)[-1].tobytes() == hook_card(text).tobytes(), (
        "the last reveal must equal the finished card"
    )

    # Captions must arrive a few words at a time, not as a wall -- and cut at
    # clause boundaries, so no chunk is a mid-phrase fragment or an orphan.
    line = "Grey water fills before fresh water runs out on most vans today"
    chunks = caption_chunks(line)
    assert len(chunks) == math.ceil(len(line.split()) / CHUNK_WORDS), "one frame per chunk"
    assert all(c.mode == "RGBA" for c in chunks), "captions must composite"
    assert caption_chunks("")[0].mode == "RGBA", "an empty line must not crash"
    clause = chunk_texts("The trip ended four days early, and nobody worked out why.")
    assert all(len(c.split()) <= CHUNK_WORDS for c in clause), clause
    assert not any("," in c[:-1] for c in clause), (
        f"a chunk must not cross a clause boundary: {clause}"
    )
    assert all(len(c.split()) >= 2 for c in clause), f"orphan chunk: {clause}"
    assert " ".join(clause).split() == (
        "The trip ended four days early, and nobody worked out why.".split()
    ), "chunking must not lose a word"

    # The caption band must sit clear of the framed phone -- the audit found
    # captions crossing the app's own type through the scrim. Worst case is
    # the largest caption face (start size 104).
    band_top = int(H * CAPTION_BAND) - (2 * int(104 * 1.14) + 68) // 2
    phone_bottom = int(H * PHONE_TOP) + int(H * PHONE_H)
    assert band_top > phone_bottom, (
        f"caption band ({band_top}) overlaps the framed phone ({phone_bottom})"
    )

    # Sizes are the platform's, and the end card must be honest with no URL.
    assert hook_card("KNOW HOW LONG YOU CAN STAY OUT").size == (W, H)
    # Carousel: five panels, all the 4:5 slot; lime bookends, dark middle.
    water = (76, 201, 232)
    panels = (
        slide_hook("You planned to keep the van parked till Saturday.", 1, 5),
        slide_myth("Power is what ends a van trip early.",
                   "Two of us showering emptied the fresh tank.", 2, 5),
        slide_reveals("Fresh water", water,
                      "How many days would my water last?",
                      "water was the clock, not power", 3, 5),
        slide_product("Counts water and power into one days-left number.",
                      None, water, 4, 5,
                      proof="The days number falls as showers get logged."),
        slide_cta("Vantera", "the van app that counts the days",
                  "Search Vantera on the App Store", 5, 5),
    )
    for im in panels:
        assert im.size == (W, SLIDE_H), "carousel is the 4:5 slot"
    assert panels[0].getpixel((10, 10)) == ACCENT, "the hook opens on lime"
    assert panels[-1].getpixel((10, 10)) == ACCENT, "the CTA closes on lime"
    assert all(p.getpixel((10, 10)) == BG for p in panels[1:-1]), (
        "body panels sit on the dark ground"
    )
    # The reveal slide falls back to the question at display size when a
    # belief carries no distilled reveal.
    assert slide_reveals("Fresh water", water,
                         "How many days would my water last?", "", 3, 5
                         ).size == (W, SLIDE_H)
    # The longest gated hook must survive the bigger caps.
    from corpus import STORIES
    hooks = [h for s in STORIES
             for t in s["tellings"].values() for h in t.get("hooks", ())]
    if hooks:
        longest = max(hooks, key=lambda t: len(t.split()))
        assert slide_hook(longest, 1, 5).size == (W, SLIDE_H)
    # The product slide must survive a real frame without crowding the pips.
    framed = slide_product("Counts the days.", "content/frames/home/0009.png",
                           water, 4, 5)
    assert framed.size == (W, SLIDE_H)
    # Two arrivals only -- the CTA was the densest beat in the audited video.
    assert len(end_reveals("Vantera", "line")) == 2
    assert len(end_reveals("Vantera", "line", "On the App Store")) == 2

    # The loop frame belongs to `render`, not here -- an archetype that opens
    # on a number card does not loop back to a hook card. See `end_reveals`.
    assert len(end_reveals("Vantera", "line", "Search Vantera")) == 2

    assert hook_card("x").getpixel((10, 10)) == ACCENT, "hook ground is lime"

    # Karaoke: one frame per word per chunk, RGBA, and the hot word actually
    # moves between frames while the layout stays put.
    kf = caption_word_frames("Grey water runs out first")
    assert len(kf) == 2 and len(kf[0]) == 3 and len(kf[1]) == 2, (
        "5 words at 3 a chunk is a 3-frame chunk and a 2-frame chunk"
    )
    assert all(fr.mode == "RGBA" and fr.size == (W, H) for fs in kf for fr in fs)
    assert kf[0][0].tobytes() != kf[0][1].tobytes(), "the highlight must move"

    # The over-footage hook: transparent, display-sized, cumulative.
    ho = hook_overlay_reveals("Not the battery. The grey tank.")
    assert all(fr.mode == "RGBA" for fr in ho)
    assert len(ho) >= 2 and ho[0].tobytes() != ho[-1].tobytes()

    # The CTA overlay is transparent and lands in two arrivals, chip included.
    assert len(end_overlay_reveals("Vantera", "line")) == 2
    assert len(end_overlay_reveals("Vantera", "line", "Search Vantera")) == 2
    assert end_overlay("Vantera", "x").mode == "RGBA"

    # The brand card: icon first, then the name -- and no store claim at all,
    # because that claim lives in the retaggable CTA tail.
    br = brand_reveals("Vantera")
    assert len(br) == 2 and br[0].tobytes() != br[1].tobytes()
    assert br[0].size == (W, H)

    # Device chrome: ground + mask for framed footage, mask corners cut.
    ground, dmask = device_chrome(692, 1500)
    assert ground.size == (W, H) and dmask.size == (692, 1500)
    assert dmask.getpixel((0, 0)) == 0 and dmask.getpixel((346, 750)) == 255

    # The product cover survives an arbitrary tall frame.
    import io
    buf = io.BytesIO()
    Image.new("RGB", (1179, 2556), BG).save(buf, format="PNG")
    buf.seek(0)
    cov = cover_product("Know your number", buf)
    assert cov.size == (W, H) and cov.mode == "RGB"

    CARDS.mkdir(parents=True, exist_ok=True)
    samples = {
        "hook": hook_card("It is not the battery. It is the grey tank."),
        "hook_short": hook_card("Your number, live."),
        "hook_reveal": hook_reveals("Not the battery. The grey tank.")[1],
        "caption": Image.alpha_composite(
            Image.new("RGBA", (W, H), (40, 60, 30, 255)),
            caption_chunks("Grey water runs out first. Not power.")[0],
        ).convert("RGB"),
        "karaoke": Image.alpha_composite(
            Image.new("RGBA", (W, H), (40, 60, 30, 255)),
            caption_word_frames("Grey water runs out first")[0][1],
        ).convert("RGB"),
        "hook_overlay": Image.alpha_composite(
            Image.new("RGBA", (W, H), (40, 60, 30, 255)),
            hook_overlay("Not the battery. The grey tank."),
        ).convert("RGB"),
        "end_overlay": Image.alpha_composite(
            Image.new("RGBA", (W, H), (40, 60, 30, 255)),
            end_overlay("Vantera", "Free trial · your number in about a minute",
                        "Search Vantera"),
        ).convert("RGB"),
        "end_nostore": end_card("Vantera", "How long can you stay out?"),
        "end_store": end_card("Vantera", "How long can you stay out?", "Search Vantera"),
        "slide_hook": slide_hook(
            "You planned to keep the van parked till Saturday, but you "
            "packed up early.", 1, 5),
        "slide_myth": slide_myth(
            "Power is what ends a van trip early.",
            "Two of us showering emptied the fresh tank with the battery "
            "still full.", 2, 5),
        "slide_reveals": slide_reveals(
            "Fresh water", water, "How many days would my water actually "
            "last?", "water was the clock, not power", 3, 5),
        "slide_reveals_ask": slide_reveals(
            "Fresh water", water, "How many days would my water actually "
            "last?", "", 3, 5),
        "slide_product": slide_product(
            "Counts water and power into one days-left number.",
            None, water, 4, 5,
            proof="The days number falls as showers get logged."),
        "slide_product_framed": slide_product(
            "Counts water and power into one days-left number.",
            "content/frames/home/0009.png", water, 4, 5,
            proof="The days number falls as showers get logged."),
        "slide_cta": slide_cta("Vantera", "the van app that counts the days",
                               "Search Vantera on the App Store", 5, 5),
    }
    for name, img in samples.items():
        img.save(CARDS / f"sample_{name}.png")
    print(f"cards demo ok - {len(samples)} samples in content/cards/")


if __name__ == "__main__":
    demo()
