'''
Author: Dengni8023
Date: 2026-12-16 22:11:32
LastEditors: Dengni8023
LastEditTime: 2026-12-25 20:09:24
FilePath: /JGSourceBase/JGSBaseLab/Tools/generate_assets.py

Copyright © 2026 by Dengni8023, All Rights Reserved. 
'''
#!/usr/bin/env python3
#
#  generate_assets.py
#  JGSBaseLab
#
#  Created by 梅继高 on 2026/12/16 22:11.
#  Modified by 梅继高 on 2026/12/25 20:09.
#
#  Copyright © 2026 MeiJiGao. All rights reserved.
#
#  功能说明：按引入方式从对应应用图标派生启动 Logo，并生成共享启动渐变背景与强调色。
#

"""Generate JGSBase Lab launch assets for each dependency mode.

Design tokens (docs/PRD-JGSBaseLab.md §4.1), sampled from the app icon:
  icon canvas   : deep navy #071026 -> violet #3B0B63
  neon accents  : cyan #7CE8FF / #22D3EE, magenta #D946EF
  hero base     : #0A1238
  brand colors  : #2563EB (primary) / #7C3AED (secondary)

The manually maintained 1024pt app icons live at
`JGSBaseLab/Resources/Assets.xcassets/AppIcon-<type>.appiconset/icon.png`
(Framework / Pod / SPM / Source). This script reads the matching icon per
type to derive `LaunchLogo-<type>.imageset` (128pt @1x/@2x/@3x) and never
modifies AppIcon assets. It also generates the shared neon navy
`LaunchGradient` (585x1266 @1x/@2x/@3x) and `AccentColor` under
`JGSBaseLab/Resources/Assets.xcassets`.

Usage: python3 Tools/generate_assets.py
"""

import json
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
ASSETS = ROOT / "JGSBaseLab" / "Resources" / "Assets.xcassets"
TYPES = ("Framework", "Pod", "SPM", "Source")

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


def source_icon(mode: str) -> Path:
    return ASSETS / f"AppIcon-{mode}.appiconset" / "icon.png"


def generate_launch_logos() -> None:
    for mode in TYPES:
        icon_path = source_icon(mode)
        if not icon_path.exists():
            raise FileNotFoundError(f"missing {icon_path}")

        logo = make_logo(Image.open(icon_path).convert("RGB"))
        imageset = ASSETS / f"LaunchLogo-{mode}.imageset"
        for scale, name in (
            (1, "LaunchLogo.png"),
            (2, "LaunchLogo@2x.png"),
            (3, "LaunchLogo@3x.png"),
        ):
            logo.resize((128 * scale, 128 * scale), Image.LANCZOS).save(
                imageset / name, format="PNG", optimize=True
            )


def generate_launch_gradient() -> None:
    gradient = make_launch_gradient()
    imageset = ASSETS / "LaunchGradient.imageset"
    for scale, name in (
        (1, "LaunchGradient.png"),
        (2, "LaunchGradient@2x.png"),
        (3, "LaunchGradient@3x.png"),
    ):
        gradient.resize((585 * scale, 1266 * scale), Image.LANCZOS).save(
            imageset / name, format="PNG", optimize=True
        )


def generate_accent_color() -> None:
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
    contents = ASSETS / "AccentColor.colorset" / "Contents.json"
    if contents.exists() and json.loads(contents.read_text()) == accent:
        return
    contents.write_text(json.dumps(accent, indent=2) + "\n")


def main() -> None:
    generate_launch_logos()
    generate_launch_gradient()
    generate_accent_color()
    print("Generated LaunchLogo-<type> / LaunchGradient / AccentColor under", ASSETS)


if __name__ == "__main__":
    main()
