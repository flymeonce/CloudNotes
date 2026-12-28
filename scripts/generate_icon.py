#!/usr/bin/env python3
"""Generate the 云中札记 macOS AppIcon set from the approved SVG master.

The mark is a single paper-white “札” on an ink-black squircle. The design
source of truth lives in docs/icon/yunzhong-zaji-icon.svg. Requires Pillow and
CairoSVG (pip install pillow cairosvg).
"""

from __future__ import annotations

import io
import sys
from pathlib import Path

import cairosvg
from PIL import Image


ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "docs" / "icon" / "yunzhong-zaji-icon.svg"
OUT = ROOT / "Shixu" / "Assets.xcassets" / "AppIcon.appiconset"
MASTER = ROOT / "docs" / "app-icon-1024.png"
ICON_1024 = ROOT / "docs" / "icon" / "yunzhong-zaji-icon-1024.png"

SIZE = 1024


def render_master() -> Image.Image:
    """Rasterize the SVG design source at 1024 × 1024 with transparency."""
    if not SOURCE.is_file():
        raise FileNotFoundError(f"Missing icon source: {SOURCE}")

    png_data = cairosvg.svg2png(
        url=str(SOURCE),
        output_width=SIZE,
        output_height=SIZE,
    )
    if png_data is None:
        raise RuntimeError("CairoSVG returned no PNG data")

    master = Image.open(io.BytesIO(png_data)).convert("RGBA")
    if master.size != (SIZE, SIZE):
        raise RuntimeError(f"Unexpected icon master size: {master.size}")
    return master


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

    master = render_master()
    for logical, scale, filename in variants:
        px = logical * scale
        resized = master.resize((px, px), Image.Resampling.LANCZOS)
        resized.save(OUT / filename, optimize=True)

    MASTER.parent.mkdir(parents=True, exist_ok=True)
    ICON_1024.parent.mkdir(parents=True, exist_ok=True)
    master.save(MASTER, optimize=True)
    master.save(ICON_1024, optimize=True)


if __name__ == "__main__":
    try:
        build_appiconset()
    except Exception as exc:  # pragma: no cover - a developer helper
        print(f"Could not generate icon: {exc}", file=sys.stderr)
        raise
    print(f"Generated app icon masters in {OUT}")
    print(f"Updated 1024px master at {MASTER}")
