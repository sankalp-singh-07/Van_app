#!/usr/bin/env python3
"""Regenerates every launcher/notification/splash asset from the VANTERA mark.

The mark's source of truth is design/logo/vantera-mark.svg; this script redraws
the same geometry (100-unit canvas, ring R32, band 13, V aperture apex (50,37)
with corners (29,0)/(71,0), ticks 9deg on 6deg gaps, dot R6.5) with PIL so the
whole icon set is reproducible after the planned rename:

    python tool/gen_icons.py

Outputs: Android mipmap ic_launcher.png (main/dev/staging x 5 densities),
adaptive-icon foregrounds, the alpha-only notification/tile icon, splash marks,
and every PNG listed in the three iOS AppIcon*.appiconset Contents.json files
plus the LaunchImage set.
"""

import json
import math
import os
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
RES = ROOT / "android" / "app" / "src"
XCASSETS = ROOT / "ios" / "Runner" / "Assets.xcassets"

LIME = (228, 255, 84, 255)
ORANGE = (255, 158, 74, 255)
VOID = (11, 13, 14, 255)
DEEP = (7, 8, 9, 255)
WHITE = (255, 255, 255, 255)

SS = 4  # supersampling factor; everything is drawn at SS x and LANCZOS-downscaled

# Visible arc segments in PIL degrees (clockwise from 3 o'clock). The solid
# sweep and the terminal block deliberately run into the aperture wedge, which
# is erased afterwards so both terminals get the angled chisel cut.
FULL_SEGMENTS = [(270, 535), (541, 550), (556, 565), (571, 580), (586, 630)]
SMALL_SEGMENTS = [(0, 360)]


def mark_layer(d_px, color, small=False):
    """The bare mark on a transparent square layer of side d_px."""
    s = d_px * SS
    u = s / 100.0
    img = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    dr = ImageDraw.Draw(img)
    bbox = [50 * u - 32 * u, 50 * u - 32 * u, 50 * u + 32 * u, 50 * u + 32 * u]
    for a, b in (SMALL_SEGMENTS if small else FULL_SEGMENTS):
        dr.arc(bbox, a, b, fill=color, width=round(13 * u))
    # the V aperture: ImageDraw writes raw pixels, so a transparent polygon erases
    dr.polygon([(29 * u, 0), (50 * u, 37 * u), (71 * u, 0)], fill=(0, 0, 0, 0))
    r = (7.5 if small else 6.5) * u
    dr.ellipse([50 * u - r, 50 * u - r, 50 * u + r, 50 * u + r], fill=color)
    return img


def band_font(px):
    for name in ("consolab.ttf", "arialbd.ttf"):
        try:
            return ImageFont.truetype(os.path.join(os.environ.get("WINDIR", r"C:\Windows"), "Fonts", name), px)
        except OSError:
            continue
    return None


def paste_mark(img, size, band_color, mark_color=LIME, label=None):
    """Dark tile content: mark (shifted up when banded) + flavor band + label."""
    s = size * SS
    mark_d = round(0.58 * size)
    small = mark_d < 44
    m = mark_layer(mark_d, mark_color, small=small).resize((mark_d * SS, mark_d * SS))
    y = round((s - m.height) / 2 - (0.07 * s if band_color else 0))
    img.alpha_composite(m, (round((s - m.width) / 2), y))
    if band_color:
        dr = ImageDraw.Draw(img)
        dr.rectangle([0, round(0.84 * s), s, s], fill=band_color)
        if label and size >= 64:
            f = band_font(round(0.095 * s))
            if f:
                dr.text((s / 2, 0.92 * s), label, font=f, fill=VOID, anchor="mm")


def rounded_mask(size, radius_frac=0.23):
    s = size * SS
    mask = Image.new("L", (s, s), 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, s - 1, s - 1], radius=round(radius_frac * s), fill=255)
    return mask


def finish(img, size):
    return img.resize((size, size), Image.LANCZOS)


def legacy_icon(size, band_color=None, label=None):
    s = size * SS
    img = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    ImageDraw.Draw(img).rounded_rectangle([0, 0, s - 1, s - 1], radius=round(0.23 * s), fill=VOID)
    paste_mark(img, size, band_color, label=label)
    img.putalpha(rounded_mask(size))
    return finish(img, size)


def ios_icon(size, band_color=None, label=None):
    # iOS icons are full-bleed and must carry no alpha channel
    s = size * SS
    img = Image.new("RGBA", (s, s), VOID)
    paste_mark(img, size, band_color, label=label)
    return finish(img, size).convert("RGB")


def adaptive_foreground(size, band_color=None):
    # 108dp canvas; everything must sit inside the central 66dp safe circle
    s = size * SS
    u = s / 108.0
    img = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    mark_d = round(size * 46 / 108)
    m = mark_layer(mark_d, LIME, small=mark_d < 44).resize((mark_d * SS, mark_d * SS))
    dy = round(-4 * u) if band_color else 0
    img.alpha_composite(m, (round((s - m.width) / 2), round((s - m.height) / 2) + dy))
    if band_color:
        ImageDraw.Draw(img).rounded_rectangle(
            [38 * u, 73 * u, 70 * u, 82 * u], radius=4.5 * u, fill=band_color)
    return finish(img, size)


def plain_mark(size, color=LIME, small=None):
    small = (size < 44) if small is None else small
    return finish(mark_layer(size, color, small=small), size)


def save(img, path):
    path.parent.mkdir(parents=True, exist_ok=True)
    img.save(path)
    print(f"  {path.relative_to(ROOT)}")


FLAVORS = {  # flavor -> (band color, band label)
    "main": (None, None),
    "dev": (LIME, "DEV"),
    "staging": (ORANGE, "STG"),
}
DENSITIES = {"mdpi": 1, "hdpi": 1.5, "xhdpi": 2, "xxhdpi": 3, "xxxhdpi": 4}


def android():
    for flavor, (band, label) in FLAVORS.items():
        for dpi, k in DENSITIES.items():
            save(legacy_icon(round(48 * k), band, label),
                 RES / flavor / "res" / f"mipmap-{dpi}" / "ic_launcher.png")
            save(adaptive_foreground(round(108 * k), band),
                 RES / flavor / "res" / f"drawable-{dpi}" / "ic_launcher_foreground.png")
    for dpi, k in DENSITIES.items():
        # status bar / quick-settings icon: the OS renders alpha only, so white
        save(plain_mark(round(24 * k), WHITE, small=True),
             RES / "main" / "res" / f"drawable-{dpi}" / "ic_stat_autonomy.png")
        save(plain_mark(round(96 * k)),
             RES / "main" / "res" / f"drawable-{dpi}" / "splash_mark.png")


def ios():
    for setname, flavor in [("AppIcon", "main"), ("AppIcon-dev", "dev"), ("AppIcon-staging", "staging")]:
        band, label = FLAVORS[flavor]
        d = XCASSETS / f"{setname}.appiconset"
        for spec in json.loads((d / "Contents.json").read_text())["images"]:
            px = round(float(spec["size"].split("x")[0]) * int(spec["scale"][0]))
            save(ios_icon(px, band, label), d / spec["filename"])
    li = XCASSETS / "LaunchImage.imageset"
    for scale, px in [("", 96), ("@2x", 192), ("@3x", 288)]:
        save(plain_mark(px), li / f"LaunchImage{scale}.png")


if __name__ == "__main__":
    android()
    ios()
    print("done")
