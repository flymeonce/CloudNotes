#!/usr/bin/env python3
"""Generate the 云中札记 app icon set.

The mark is a deep-charcoal squircle holding a warm-white checkmark, with an
ink orbit suggesting the passing of a day. Requires Pillow.
"""

from __future__ import annotations

import math
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter


ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "Shixu" / "Assets.xcassets" / "AppIcon.appiconset"

SIZE = 1024
ACCENT = (232, 230, 222, 255)
CREAM = (248, 246, 239, 255)
INK = (22, 22, 21, 255)


def rounded_mask(size: int, box: tuple[int, int, int, int], radius: int) -> Image.Image:
    mask = Image.new("L", (size, size), 0)
    ImageDraw.Draw(mask).rounded_rectangle(box, radius=radius, fill=255)
    return mask


def diagonal_gradient(size: int, start: tuple[int, int, int], end: tuple[int, int, int]) -> Image.Image:
    image = Image.new("RGB", (size, size))
    pixels = image.load()
    for y in range(size):
        for x in range(size):
            t = (x * 0.35 + y * 0.65) / (size - 1)
            pixels[x, y] = tuple(round(start[i] + (end[i] - start[i]) * t) for i in range(3))
    return image


def draw_round_arc(
    draw: ImageDraw.ImageDraw,
    center: tuple[int, int],
    radius: int,
    start_deg: float,
    end_deg: float,
    width: int,
    fill: tuple[int, int, int, int],
) -> None:
    box = (
        center[0] - radius,
        center[1] - radius,
        center[0] + radius,
        center[1] + radius,
    )
    draw.arc(box, start=start_deg, end=end_deg, fill=fill, width=width)
    cap_radius = width // 2
    for angle in (start_deg, end_deg):
        rad = math.radians(angle)
        px = center[0] + math.cos(rad) * radius
        py = center[1] + math.sin(rad) * radius
        draw.ellipse(
            (px - cap_radius, py - cap_radius, px + cap_radius, py + cap_radius),
            fill=fill,
        )


def make_master() -> Image.Image:
    canvas = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))

    # Soft grounded shadow, in the macOS icon grid.
    shadow = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    ImageDraw.Draw(shadow).rounded_rectangle((104, 117, 920, 940), radius=200, fill=(0, 0, 0, 105))
    shadow = shadow.filter(ImageFilter.GaussianBlur(30))
    canvas.alpha_composite(shadow)

    box = (100, 100, 924, 924)
    mask = rounded_mask(SIZE, box, 202)

    gradient = diagonal_gradient(SIZE, (43, 42, 39), (14, 14, 13))
    canvas.paste(gradient, (0, 0), mask)

    art = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    draw = ImageDraw.Draw(art)

    center = (512, 506)

    # A quiet orbit, with a bright citron sector for the passing hours.
    draw.ellipse(
        (
            center[0] - 288,
            center[1] - 288,
            center[0] + 288,
            center[1] + 288,
        ),
        outline=(244, 242, 234, 30),
        width=22,
    )
    draw_round_arc(draw, center, 288, 203, 337, 52, ACCENT)

    # A small orbit bead.
    draw.ellipse((706, 290, 742, 326), fill=CREAM)
    draw.ellipse((716, 300, 732, 316), fill=INK)

    # The check is the hero: generous, warm and hand-set.
    points = [(338, 518), (454, 632), (692, 365)]
    width = 68
    draw.line(points, fill=CREAM, width=width, joint="curve")
    r = width // 2
    for x, y in points:
        draw.ellipse((x - r, y - r, x + r, y + r), fill=CREAM)

    # Clip all artwork to the squircle.
    art.putalpha(Image.composite(art.getchannel("A"), Image.new("L", (SIZE, SIZE), 0), mask))
    canvas.alpha_composite(art)

    # Glass edge: a thin light rim and a darker bottom bevel.
    edge = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    edge_draw = ImageDraw.Draw(edge)
    edge_draw.rounded_rectangle(box, radius=202, outline=(255, 255, 255, 34), width=3)
    canvas.alpha_composite(edge)

    return canvas


def build_appiconset() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    # Each row is (logical points, scale, filename).
    variants = [
        (16, 1, "icon_16x16.png"),
        (16, 2, "icon_16x16@2x.png"),
        (32, 1, "icon_32x32.png"),
        (32, 2, "icon_32x32@2x.png"),
        (128, 1, "icon_128x128.png"),
        (128, 2, "icon_128x128@2x.png"),
        (256, 1, "icon_256x256.png"),
        (256, 2, "icon_256x256@2x.png"),
        (512, 1, "icon_512x512.png"),
        (512, 2, "icon_512x512@2x.png"),
    ]
    master = make_master()
    for logical, scale, filename in variants:
        px = logical * scale
        resized = master.resize((px, px), Image.Resampling.LANCZOS)
        resized.save(OUT / filename)
    master.save(ROOT / "docs" / "app-icon-1024.png")


if __name__ == "__main__":
    try:
        build_appiconset()
    except Exception as exc:  # pragma: no cover - a developer helper
        print(f"Could not generate icon: {exc}", file=sys.stderr)
        raise
    print(f"Generated app icon masters in {OUT}")
