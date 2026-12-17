#!/usr/bin/env python3
#
#  generate_assets.py
#  JGSBaseLab
#
#  Created by 梅继高 on 2026/12/16 22:11.
#  Modified by 梅继高 on 2026/12/17 22:01.
#
#  Copyright © 2026 MeiJiGao. All rights reserved.
#
#  功能说明：资源生成脚本，从应用图标派生启动 Logo、启动渐变背景与强调色。
#

"""Generate JGSBase Lab launch assets from the shared app icon.

Design tokens (docs/PRD-JGSBaseLab.md §4.1), sampled from the app icon:
  icon canvas   : deep navy #071026 -> violet #3B0B63
  neon accents  : cyan #7CE8FF / #22D3EE, magenta #D946EF
  hero base     : #0A1238
  brand colors  : #2563EB (primary) / #7C3AED (secondary)

The manually updated 1024pt app icon lives at
`JGSBaseLab/Resources/Assets.xcassets/AppIcon.appiconset/Icon.png` and is exported as
`AppIcon-1024.png`; this script derives the rounded LaunchLogo and the neon navy
LaunchGradient from it (plus the AccentColor).

Usage: python3 Tools/generate_assets.py
"""

from __future__ import annotations

import json
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
ASSETS = ROOT / "JGSBaseLab" / "Resources" / "Assets.xcassets"
SOURCE_ICON = ASSETS / "AppIcon.appiconset" / "Icon.png"

NEON_CYAN = (34, 211, 238)
NEON_MAGENTA = (168, 85, 247)
NAVY_TOP = (10, 18, 56)
NAVY_BOTTOM = (5, 10, 30)
BRAND_PRIMARY = (0x25, 0x63, 0xEB)


def make_logo(icon: Image.Image) -> Image.Image:
    size = 512
    small = icon.resize((size, size), Image.LANCZOS).convert("RGBA")
    mask = Image.new("L", (size, size), 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, size, size), radius=118, fill=255)
    small.putalpha(mask)
    return small


def glow(size: tuple[int, int], color, center, radius: float, alpha: int) -> Image.Image:
    layer = Image.new("RGBA", size, (0, 0, 0, 0))
    draw = ImageDraw.Draw(layer)
    cx, cy = center
    draw.ellipse((cx - radius, cy - radius, cx + radius, cy + radius), fill=(*color, alpha))
    return layer.filter(ImageFilter.GaussianBlur(radius / 2.2))


def make_launch_gradient() -> Image.Image:
    width, height = 1170, 2532
    base = Image.new("RGB", (width, height))
    px = base.load()
    for y in range(height):
        t = y / (height - 1)
        color = tuple(int(round(NAVY_TOP[i] + (NAVY_BOTTOM[i] - NAVY_TOP[i]) * t)) for i in range(3))
        for x in range(width):
            px[x, y] = color
    img = base.convert("RGBA")
    img = Image.alpha_composite(img, glow((width, height), NEON_CYAN, (240, 520), 760, 110))
    img = Image.alpha_composite(img, glow((width, height), NEON_MAGENTA, (960, 2080), 860, 130))
    return img.convert("RGB")


def main() -> None:
    icon = Image.open(SOURCE_ICON).convert("RGB")
    icon.resize((1024, 1024), Image.LANCZOS).save(
        ASSETS / "AppIcon.appiconset" / "AppIcon-1024.png", format="PNG", optimize=True
    )

    logo = make_logo(icon)
    for scale, name in ((1, "LaunchLogo.png"), (2, "LaunchLogo@2x.png"), (3, "LaunchLogo@3x.png")):
        logo.resize((128 * scale, 128 * scale), Image.LANCZOS).save(
            ASSETS / "LaunchLogo.imageset" / name, format="PNG", optimize=True
        )

    gradient = make_launch_gradient()
    for scale, name in ((1, "LaunchGradient.png"), (2, "LaunchGradient@2x.png")):
        gradient.resize((585 * scale, 1266 * scale), Image.LANCZOS).save(
            ASSETS / "LaunchGradient.imageset" / name, format="PNG", optimize=True
        )

    accent = {
        "colors": [{
            "color": {
                "color-space": "srgb",
                "components": {
                    "alpha": "1.000",
                    "red": f"0x{BRAND_PRIMARY[0]:02X}",
                    "green": f"0x{BRAND_PRIMARY[1]:02X}",
                    "blue": f"0x{BRAND_PRIMARY[2]:02X}",
                },
            },
            "idiom": "universal",
        }],
        "info": {"author": "xcode", "version": 1},
    }
    (ASSETS / "AccentColor.colorset" / "Contents.json").write_text(json.dumps(accent, indent=2) + "\n")
    print("Generated app icon / launch assets / AccentColor under", ASSETS)


if __name__ == "__main__":
    main()
