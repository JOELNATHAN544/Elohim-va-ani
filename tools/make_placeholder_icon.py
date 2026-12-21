#!/usr/bin/env python3
"""Generate PLACEHOLDER app icon artwork (an open book under a small light).

This is stand-in artwork so the app has a recognisable icon until a designer
provides the real one. Replace assets/branding/icon.png and
assets/branding/icon_foreground.png, then run:

    dart run flutter_launcher_icons
    dart run flutter_native_splash:create

Usage: python3 tools/make_placeholder_icon.py
"""
from PIL import Image, ImageDraw

NAVY = (31, 58, 95, 255)       # matches appSeedColor 0xFF1F3A5F
CREAM = (250, 244, 230, 255)
GOLD = (232, 189, 90, 255)
SIZE = 1024


def glyph(draw: ImageDraw.ImageDraw, scale: float = 1.0) -> None:
    """Open book with a spine and a light above it, centred on the canvas."""
    def p(x, y):
        return (SIZE / 2 + (x - 512) * scale, SIZE / 2 + (y - 540) * scale)

    # left and right pages (slightly curved tops)
    left = [p(512, 700), p(240, 640), p(240, 400), p(380, 430), p(512, 480)]
    right = [p(512, 700), p(784, 640), p(784, 400), p(644, 430), p(512, 480)]
    draw.polygon(left, fill=CREAM)
    draw.polygon(right, fill=CREAM)
    # spine
    draw.line([p(512, 480), p(512, 700)], fill=NAVY, width=int(10 * scale))
    # light above the book
    r = 46 * scale
    cx, cy = p(512, 290)
    draw.ellipse([cx - r, cy - r, cx + r, cy + r], fill=GOLD)


def main() -> None:
    # Full icon: opaque navy background (no alpha, required by iOS).
    full = Image.new("RGBA", (SIZE, SIZE), NAVY)
    glyph(ImageDraw.Draw(full), 1.0)
    full.convert("RGB").save("assets/branding/icon.png")

    # Adaptive foreground: transparent, glyph inside the central safe zone (~60%).
    fg = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    glyph(ImageDraw.Draw(fg), 0.62)
    fg.save("assets/branding/icon_foreground.png")


if __name__ == "__main__":
    main()
