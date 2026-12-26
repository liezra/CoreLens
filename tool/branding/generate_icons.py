#!/usr/bin/env python3
"""Generate CoreLens launcher icons and adaptive-icon layers.

Requires Pillow. Run from anywhere:

    python3 tool/branding/generate_icons.py
"""

from __future__ import annotations

import math
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[2]
RES = ROOT / "android" / "app" / "src" / "main" / "res"
DOCS = ROOT / "docs" / "branding"

# Brand palette (matches lib/ui/widgets/core_logo.dart).
GRADIENT = (
    (0.00, (90, 124, 255)),
    (0.55, (140, 109, 255)),
    (1.00, (241, 165, 125)),
)
WHITE = (255, 255, 255)

DENSITIES = {
    "mdpi": 1.0,
    "hdpi": 1.5,
    "xhdpi": 2.0,
    "xxhdpi": 3.0,
    "xxxhdpi": 4.0,
}


def lerp_color(t: float) -> tuple[int, int, int]:
    for i in range(len(GRADIENT) - 1):
        t0, c0 = GRADIENT[i]
        t1, c1 = GRADIENT[i + 1]
        if t0 <= t <= t1:
            local = (t - t0) / (t1 - t0)
            return tuple(
                round(c0[j] + (c1[j] - c0[j]) * local) for j in range(3)
            )
    return GRADIENT[-1][1]


def make_background(size: int = 1024) -> Image.Image:
    image = Image.new("RGB", (size, size))
    pixels = image.load()
    denominator = 2 * (size - 1)
    for y in range(size):
        base = y
        for x in range(size):
            pixels[x, y] = lerp_color((x + base) / denominator)

    # Soft ambient light, echoing the in-app "Soft Light Glass" background.
    glow = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    draw = ImageDraw.Draw(glow)
    draw.ellipse(
        (-size * 0.05, -size * 0.22, size * 0.66, size * 0.50),
        fill=(255, 255, 255, 58),
    )
    draw.ellipse(
        (size * 0.50, size * 0.52, size * 1.22, size * 1.24),
        fill=(255, 218, 178, 66),
    )
    draw.ellipse(
        (size * 0.55, -size * 0.18, size * 1.12, size * 0.42),
        fill=(195, 175, 255, 40),
    )
    glow = glow.filter(ImageFilter.GaussianBlur(size * 0.115))
    image = Image.alpha_composite(image.convert("RGBA"), glow)
    return image.convert("RGB")


def _round_cap(
    draw: ImageDraw.ImageDraw,
    center: tuple[float, float],
    radius: float,
    angle_deg: float,
    width: int,
    fill: tuple[int, int, int, int],
) -> None:
    angle = math.radians(angle_deg)
    x = center[0] + radius * math.cos(angle)
    y = center[1] + radius * math.sin(angle)
    r = width / 2
    draw.ellipse((x - r, y - r, x + r, y + r), fill=fill)


def make_lens_mark(size: int = 2048, only_white: bool = False) -> Image.Image:
    """Transparent drawing of the glass lens, with the same proportions as
    CoreLensMark in the app. `only_white` is unused for now but kept for a
    future themed-icon layer."""
    del only_white
    canvas = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    center = (size / 2, size / 2)
    radius = size * 0.27
    stroke = size * 0.066
    outer_radius = radius + stroke / 2

    # Back glow.
    drive_glow = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    gd = ImageDraw.Draw(drive_glow)
    gd.ellipse(
        (
            center[0] - radius,
            center[1] - radius,
            center[0] + radius,
            center[1] + radius,
        ),
        outline=(255, 255, 255, 150),
        width=int(round(stroke * 1.15)),
    )
    gd.ellipse(
        (
            center[0] - size * 0.30,
            center[1] - size * 0.30,
            center[0] + size * 0.30,
            center[1] + size * 0.30,
        ),
        fill=(255, 255, 255, 26),
    )
    drive_glow = drive_glow.filter(
        ImageFilter.GaussianBlur(size * 0.036)
    )
    canvas = Image.alpha_composite(canvas, drive_glow)
    draw = ImageDraw.Draw(canvas)

    # Soft inner fill.
    inner_fill = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    fd = ImageDraw.Draw(inner_fill)
    fd.ellipse(
        (
            center[0] - radius,
            center[1] - radius,
            center[0] + radius,
            center[1] + radius,
        ),
        fill=(255, 255, 255, 26),
    )
    inner_fill = inner_fill.filter(ImageFilter.GaussianBlur(size * 0.055))
    canvas = Image.alpha_composite(canvas, inner_fill)
    draw = ImageDraw.Draw(canvas)

    # Main glass ring.
    outer_box = (
        center[0] - outer_radius,
        center[1] - outer_radius,
        center[0] + outer_radius,
        center[1] + outer_radius,
    )
    inner_width = int(round(stroke))
    draw.ellipse(outer_box, outline=(255, 255, 255, 247), width=inner_width)

    # Specular rim highlight (upper-left arc), with rounded caps.
    highlight_width = int(round(size * 0.023))
    arc_box = (
        center[0] - radius,
        center[1] - radius,
        center[0] + radius,
        center[1] + radius,
    )
    start, end = -160.0, -109.0
    draw.arc(
        arc_box,
        start=start,
        end=end,
        fill=(255, 255, 255, 255),
        width=highlight_width,
    )
    _round_cap(draw, center, radius, start, highlight_width, (255, 255, 255, 255))
    _round_cap(draw, center, radius, end, highlight_width, (255, 255, 255, 255))

    # Inner aperture ring.
    inner_ring_radius = size * 0.148
    draw.ellipse(
        (
            center[0] - inner_ring_radius,
            center[1] - inner_ring_radius,
            center[0] + inner_ring_radius,
            center[1] + inner_ring_radius,
        ),
        outline=(255, 255, 255, 112),
        width=max(2, int(round(size * 0.018))),
    )

    # Lens core.
    core_radius = size * 0.072
    draw.ellipse(
        (
            center[0] - core_radius,
            center[1] - core_radius,
            center[0] + core_radius,
            center[1] + core_radius,
        ),
        fill=(255, 255, 255, 255),
    )

    # Refraction sparkle.
    spark_radius = size * 0.024
    sx = center[0] - size * 0.16
    sy = center[1] - size * 0.17
    draw.ellipse(
        (sx - spark_radius, sy - spark_radius, sx + spark_radius, sy + spark_radius),
        fill=(255, 255, 255, 235),
    )
    return canvas


def rounded(image: Image.Image, radius_ratio: float = 0.225) -> Image.Image:
    size = image.size[0]
    mask = Image.new("L", (size * 2, size * 2), 0)
    md = ImageDraw.Draw(mask)
    r = size * 2 * radius_ratio
    md.rounded_rectangle((0, 0, size * 2 - 1, size * 2 - 1), radius=r, fill=255)
    mask = mask.resize((size, size), Image.Resampling.LANCZOS)
    result = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    result.paste(image.convert("RGBA"), (0, 0), mask)
    return result


def save(image: Image.Image, path: Path) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    image.save(path, "PNG", optimize=True)


def main() -> None:
    background = make_background(1024)
    lens = make_lens_mark(2048)
    # Adaptive foregrounds should leave breathing room inside Android's
    # 66dp safe zone. Scaling the lens to 84% puts the ring at ~55dp.
    scaled_lens_size = round(2048 * 0.84)
    scaled_lens = lens.resize(
        (scaled_lens_size, scaled_lens_size), Image.Resampling.LANCZOS
    )
    adaptive_foreground = Image.new("RGBA", (2048, 2048), (0, 0, 0, 0))
    adaptive_foreground.alpha_composite(
        scaled_lens,
        ((2048 - scaled_lens_size) // 2, (2048 - scaled_lens_size) // 2),
    )

    # Full icon for legacy launchers and documentation.
    legacy_master = Image.alpha_composite(
        background.convert("RGBA"), lens.resize((1024, 1024), Image.Resampling.LANCZOS)
    )
    legacy_master = rounded(legacy_master, 0.225)
    save(legacy_master, DOCS / "icon_master.png")

    # Adaptive background (full bleed) and foreground (safe-zone content).
    bg_master = background
    fg_master = adaptive_foreground
    save(rounded(bg_master.convert("RGBA"), 0.225), DOCS / "adaptive_background_rounded.png")
    save(fg_master, DOCS / "adaptive_foreground.png")

    for density, scale in DENSITIES.items():
        folder = RES / f"mipmap-{density}"
        legacy_px = round(48 * scale)
        adaptive_px = round(108 * scale)
        save(
            legacy_master.resize((legacy_px, legacy_px), Image.Resampling.LANCZOS),
            folder / "ic_launcher.png",
        )
        save(
            bg_master.resize((adaptive_px, adaptive_px), Image.Resampling.LANCZOS),
            folder / "ic_launcher_background.png",
        )
        save(
            fg_master.resize((adaptive_px, adaptive_px), Image.Resampling.LANCZOS),
            folder / "ic_launcher_foreground.png",
        )

    # Compose a documentation preview mimicking a circular launcher mask:
    # the launcher shows the central 72dp of the 108dp adaptive canvas.
    preview = Image.alpha_composite(
        bg_master.convert("RGBA"),
        fg_master.resize((1024, 1024), Image.Resampling.LANCZOS),
    )
    crop = round(1024 * (1 - 72 / 108) / 2)
    preview = preview.crop((crop, crop, 1024 - crop, 1024 - crop))
    save(rounded(preview, 0.5), DOCS / "icon_circle_preview.png")

    anydpi = RES / "mipmap-anydpi-v26"
    anydpi.mkdir(parents=True, exist_ok=True)
    (anydpi / "ic_launcher.xml").write_text(
        """<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@mipmap/ic_launcher_background" />
    <foreground android:drawable="@mipmap/ic_launcher_foreground" />
</adaptive-icon>
""",
        encoding="utf-8",
    )
    print("Generated CoreLens icons.")


if __name__ == "__main__":
    main()
