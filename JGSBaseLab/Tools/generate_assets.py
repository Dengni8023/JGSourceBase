#!/usr/bin/env python3
"""Generate JGSBase Lab brand assets (App Icon, Launch Logo, Launch Gradient).

Design tokens (see docs/PRD-JGSBaseLab.md §4.1):
  hero background : #0B0C2A
  brand gradient  : #4F46E5 -> #7C3AED

Usage: python3 Tools/generate_assets.py
"""

from __future__ import annotations

import math
import os
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parent.parent
ASSETS = ROOT / "JGSBaseLab" / "Resources" / "Assets.xcassets"

NAVY = (11, 12, 42)
INDIGO = (79, 70, 229)
PURPLE = (124, 58, 237)
WHITE = (255, 255, 255)

SF_ROUNDED = "/System/Library/Fonts/SFNSRounded.ttf"
SF_REGULAR = "/System/Library/Fonts/SFNS.ttf"


def lerp(a: float, b: float, t: float) -> float:
    return a + (b - a) * t


def lerp_color(c1, c2, t):
    return tuple(int(round(lerp(c1[i], c2[i], t))) for i in range(3))


def gradient_background(size: tuple[int, int], diagonal: bool = True) -> Image.Image:
    """Navy base with a soft diagonal indigo -> purple glow."""
    w, h = size
    base = Image.new("RGB", size, NAVY)
    px = base.load()
    for y in range(h):
        for x in range(w):
            if diagonal:
                t = (x / max(w - 1, 1) + y / max(h - 1, 1)) / 2.0
            else:
                t = y / max(h - 1, 1)
            # 0.0 -> NAVY, 0.42 -> INDIGO, 1.0 -> PURPLE
            if t < 0.42:
                c = lerp_color(NAVY, INDIGO, t / 0.42)
            else:
                c = lerp_color(INDIGO, PURPLE, (t - 0.42) / 0.58)
            px[x, y] = c
    return base


def soft_glow(size: tuple[int, int], color, center, radius: float, alpha: int) -> Image.Image:
    layer = Image.new("RGBA", size, (0, 0, 0, 0))
    draw = ImageDraw.Draw(layer)
    cx, cy = center
    draw.ellipse((cx - radius, cy - radius, cx + radius, cy + radius), fill=(*color, alpha))
    return layer.filter(ImageFilter.GaussianBlur(radius / 2.2))


def draw_tracked_text(draw: ImageDraw.ImageDraw, text: str, font, center_x: int, y: int, fill, tracking: int = 0):
    widths = [draw.textlength(ch, font=font) for ch in text]
    total = sum(widths) + tracking * max(len(text) - 1, 0)
    x = center_x - total / 2
    for ch, w in zip(text, widths):
        draw.text((x, y), ch, font=font, fill=fill)
        x += w + tracking


def make_icon() -> Image.Image:
    size = 1024
    img = gradient_background((size, size), diagonal=True).convert("RGBA")

    img = Image.alpha_composite(img, soft_glow((size, size), INDIGO, (250, 210), 430, 120))
    img = Image.alpha_composite(img, soft_glow((size, size), PURPLE, (800, 780), 460, 130))
    # subtle vignette toward navy on edges
    vignette = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    vd = ImageDraw.Draw(vignette)
    vd.rounded_rectangle((0, 0, size, size), radius=0, outline=(*NAVY, 140), width=120)
    img = Image.alpha_composite(img, vignette.filter(ImageFilter.GaussianBlur(70)))

    draw = ImageDraw.Draw(img)
    # thin inner frame
    draw.rounded_rectangle((86, 86, size - 86, size - 86), radius=170, outline=(255, 255, 255, 46), width=6)

    # "JG" monogram
    try:
        font_big = ImageFont.truetype(SF_ROUNDED, 430)
    except OSError:
        font_big = ImageFont.truetype(SF_ROUNDED, 430, index=1)
    draw_tracked_text(draw, "JG", font_big, size // 2, 250, (255, 255, 255, 255), tracking=8)

    # accent divider
    draw.rounded_rectangle((size // 2 - 78, 742, size // 2 + 78, 752), radius=5, fill=(255, 255, 255, 210))

    # "LAB" caption
    font_small = ImageFont.truetype(SF_ROUNDED, 84)
    draw_tracked_text(draw, "LAB", font_small, size // 2, 790, (255, 255, 255, 225), tracking=34)

    return img.convert("RGB")


def make_launch_logo(icon: Image.Image) -> Image.Image:
    """256pt logo with its own rounded corner, transparent outside."""
    size = 512
    small = icon.resize((size, size), Image.LANCZOS).convert("RGBA")
    mask = Image.new("L", (size, size), 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, size, size), radius=118, fill=255)
    small.putalpha(mask)
    return small


def make_launch_gradient() -> Image.Image:
    size = (1170, 2532)
    img = gradient_background(size, diagonal=False).convert("RGBA")
    img = Image.alpha_composite(img, soft_glow(size, INDIGO, (300, 1400), 760, 110))
    img = Image.alpha_composite(img, soft_glow(size, PURPLE, (1000, 2300), 820, 130))
    return img.convert("RGB")


def write_png(image: Image.Image, path: Path, mode: str = "RGB"):
    path.parent.mkdir(parents=True, exist_ok=True)
    image.convert(mode).save(path, format="PNG", optimize=True)


def main():
    icon = make_icon()
    write_png(icon, ASSETS / "AppIcon.appiconset" / "AppIcon-1024.png")

    logo = make_launch_logo(icon)
    for scale, name in ((1, "LaunchLogo.png"), (2, "LaunchLogo@2x.png"), (3, "LaunchLogo@3x.png")):
        token = logo.resize((128 * scale, 128 * scale), Image.LANCZOS)
        write_png(token, ASSETS / "LaunchLogo.imageset" / name, "RGBA")

    gradient = make_launch_gradient()
    for scale, name in ((1, "LaunchGradient.png"), (2, "LaunchGradient@2x.png")):
        target = (585 * scale, 1266 * scale)
        write_png(gradient.resize(target, Image.LANCZOS), ASSETS / "LaunchGradient.imageset" / name)

    print("Generated brand assets under", ASSETS)


if __name__ == "__main__":
    main()
