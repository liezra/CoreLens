#!/usr/bin/env python3
"""Generate the static glass images used by the compact bottom dock.

The dock is intentionally a baked bitmap rather than a live BackdropFilter:
it gives a HyperOS-style frosted pill with crisp prismatic edges at almost no
runtime cost. Icons and the selection indicator are drawn by Flutter on top.

Output (4x, downscaled by Flutter):
  assets/images/dock_glass_light.png
  assets/images/dock_glass_dark.png

Usage:
  python3 tool/branding/generate_dock_assets.py
"""

from __future__ import annotations

from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets" / "images"

SCALE = 4
WIDTH = 304
HEIGHT = 76

# Logical geometry of the pill inside the canvas. The remaining space holds
# the soft drop shadow and the inner specular highlight.
PILL_LEFT = 8
PILL_TOP = 2
PILL_RIGHT = 296
PILL_BOTTOM = 62
PILL_RADIUS = 30

Rect = tuple[float, float, float, float]
Color = tuple[int, int, int, int]


def _px(value: float) -> int:
    return round(value * SCALE)


def _box(left: float, top: float, right: float, bottom: float) -> tuple[int, int, int, int]:
    return (_px(left), _px(top), _px(right), _px(bottom))


def _rounded_mask(
    image_size: tuple[int, int],
    box: Rect,
    radius: float,
) -> Image.Image:
    mask = Image.new("L", image_size, 0)
    draw = ImageDraw.Draw(mask)
    draw.rounded_rectangle(
        _box(*box),
        radius=_px(radius),
        fill=255,
    )
    return mask


def _interpolate(stops: list[tuple[float, Color]], t: float) -> Color:
    t = min(max(t, 0.0), 1.0)
    for index in range(len(stops) - 1):
        left_t, left = stops[index]
        right_t, right = stops[index + 1]
        if t <= right_t:
            span = right_t - left_t
            local = 0.0 if span <= 0 else (t - left_t) / span
            return tuple(
                round(left[channel] + (right[channel] - left[channel]) * local)
                for channel in range(4)
            )
    return stops[-1][1]


def _vertical_gradient(
    size: tuple[int, int],
    stops: list[tuple[float, Color]],
) -> Image.Image:
    """Create a vertical RGBA gradient at full output resolution."""
    width, height = size
    column = Image.new("RGBA", (1, height))
    pixels = [
        _interpolate(stops, y / max(height - 1, 1)) for y in range(height)
    ]
    column.putdata(pixels)
    return column.resize((width, height))


def _diagonal_gradient(
    size: tuple[int, int],
    stops: list[tuple[float, Color]],
) -> Image.Image:
    """Create a smooth top-left → bottom-right gradient cheaply."""
    low_w, low_h = 48, 24
    small = Image.new("RGBA", (low_w, low_h))
    pixels: list[Color] = []
    for y in range(low_h):
        for x in range(low_w):
            t = (x / (low_w - 1) + y / (low_h - 1)) / 2
            pixels.append(_interpolate(stops, t))
    small.putdata(pixels)
    return small.resize(size, Image.Resampling.BICUBIC)


def _multiply_alpha(image: Image.Image, mask: Image.Image) -> Image.Image:
    result = image.copy()
    result.putalpha(ImageChops.multiply(result.getchannel("A"), mask))
    return result


def _shadow(
    size: tuple[int, int],
    offset_y: float,
    blur: float,
    color: Color,
    inset: float = 0,
) -> Image.Image:
    layer = Image.new("RGBA", size, (0, 0, 0, 0))
    draw = ImageDraw.Draw(layer)
    draw.rounded_rectangle(
        _box(
            PILL_LEFT + inset,
            PILL_TOP + inset + offset_y,
            PILL_RIGHT - inset,
            PILL_BOTTOM - inset + offset_y,
        ),
        radius=_px(PILL_RADIUS - inset),
        fill=color,
    )
    return layer.filter(ImageFilter.GaussianBlur(_px(blur)))


def _edge_window(size: tuple[int, int], feather: float) -> Image.Image:
    """Fades alpha to zero at the bitmap edges so the shadow never clips."""

    def smoothstep(value: float) -> float:
        value = min(max(value, 0.0), 1.0)
        return value * value * (3 - 2 * value)

    width, height = size
    feather_px = max(feather * SCALE, 1)
    x_ramp = Image.new("L", (width, 1))
    x_ramp.putdata(
        [
            round(255 * smoothstep(min(x, width - 1 - x) / feather_px))
            for x in range(width)
        ]
    )
    y_ramp = Image.new("L", (1, height))
    y_ramp.putdata(
        [
            round(255 * smoothstep(min(y, height - 1 - y) / feather_px))
            for y in range(height)
        ]
    )
    x_full = x_ramp.resize(size)
    y_full = y_ramp.resize(size)
    return ImageChops.darker(x_full, y_full)


def _dock(dark: bool) -> Image.Image:
    size = (_px(WIDTH), _px(HEIGHT))
    canvas = Image.new("RGBA", size, (0, 0, 0, 0))

    # --- Outer shadow -----------------------------------------------------
    window = _edge_window(size, feather=9)
    if dark:
        outer = _shadow(size, offset_y=8, blur=12, color=(0, 0, 0, 145))
        contact = _shadow(size, offset_y=3, blur=4, color=(0, 0, 0, 80))
    else:
        outer = _shadow(size, offset_y=8, blur=12, color=(45, 68, 128, 78))
        contact = _shadow(size, offset_y=3, blur=4, color=(45, 68, 128, 44))
    canvas.alpha_composite(_multiply_alpha(outer, window))
    canvas.alpha_composite(_multiply_alpha(contact, window))

    pill_mask = _rounded_mask(
        size,
        (PILL_LEFT, PILL_TOP, PILL_RIGHT, PILL_BOTTOM),
        PILL_RADIUS,
    )

    # --- Frosted body -----------------------------------------------------
    if dark:
        body_gradient = _vertical_gradient(
            size,
            [
                (0.0, (40, 52, 86, 164)),
                (0.52, (24, 33, 58, 150)),
                (1.0, (10, 16, 32, 140)),
            ],
        )
    else:
        body_gradient = _vertical_gradient(
            size,
            [
                (0.0, (255, 255, 255, 136)),
                (0.48, (255, 255, 255, 98)),
                (1.0, (255, 255, 255, 80)),
            ],
        )
    body = _multiply_alpha(body_gradient, pill_mask)
    canvas.alpha_composite(body)

    # --- Internal specular light -----------------------------------------
    sheen = Image.new("RGBA", size, (0, 0, 0, 0))
    draw = ImageDraw.Draw(sheen)
    if dark:
        draw.ellipse(_box(34, -24, 194, 44), fill=(255, 255, 255, 40))
        draw.ellipse(_box(192, -30, 322, 42), fill=(147, 160, 255, 38))
        draw.ellipse(_box(8, 44, 150, 92), fill=(28, 78, 255, 20))
    else:
        draw.ellipse(_box(26, -26, 200, 48), fill=(255, 255, 255, 55))
        draw.ellipse(_box(184, -34, 332, 46), fill=(187, 158, 255, 40))
        draw.ellipse(_box(0, 42, 164, 96), fill=(110, 145, 255, 24))
    sheen = sheen.filter(ImageFilter.GaussianBlur(_px(18)))
    canvas.alpha_composite(_multiply_alpha(sheen, pill_mask))

    # A faint cool shade at the bottom gives the pill some thickness.
    bottom_shade = _vertical_gradient(
        size,
        [
            (0.0, (0, 0, 0, 0)),
            (0.58, (0, 0, 0, 0)),
            (1.0, (40, 60, 120, 20) if dark else (54, 78, 140, 16)),
        ],
    )
    canvas.alpha_composite(_multiply_alpha(bottom_shade, pill_mask))

    # --- Outer prismatic rim ---------------------------------------------
    inset_mask = _rounded_mask(
        size,
        (PILL_LEFT + 1.35, PILL_TOP + 1.35, PILL_RIGHT - 1.35, PILL_BOTTOM - 1.35),
        PILL_RADIUS - 1.35,
    )
    rim_mask = ImageChops.subtract(pill_mask, inset_mask)
    rim_gradient = _diagonal_gradient(
        size,
        [
            (0.0, (255, 255, 255, 240)),
            (0.45, (255, 255, 255, 165)),
            (0.78, (183, 197, 255, 125) if not dark else (171, 185, 255, 105)),
            (1.0, (124, 142, 255, 110) if not dark else (137, 113, 255, 125)),
        ],
    )
    canvas.alpha_composite(_multiply_alpha(rim_gradient, rim_mask))

    # --- Inner top highlight ---------------------------------------------
    inner_mask = _rounded_mask(
        size,
        (PILL_LEFT + 2.4, PILL_TOP + 2.4, PILL_RIGHT - 2.4, PILL_BOTTOM - 2.4),
        PILL_RADIUS - 2.4,
    )
    inner_rim_mask = ImageChops.subtract(inset_mask, inner_mask)
    top_glow = _vertical_gradient(
        size,
        [
            (0.0, (255, 255, 255, 120)),
            (0.35, (255, 255, 255, 46)),
            (0.7, (255, 255, 255, 0)),
            (1.0, (255, 255, 255, 0)),
        ],
    )
    canvas.alpha_composite(_multiply_alpha(top_glow, inner_rim_mask))

    # Tiny top-left sparkle to echo the HyperOS lens glow.
    sparkle = Image.new("RGBA", size, (0, 0, 0, 0))
    sparkle_draw = ImageDraw.Draw(sparkle)
    sparkle_draw.ellipse(
        _box(PILL_LEFT + 16, PILL_TOP + 5, PILL_LEFT + 66, PILL_TOP + 18),
        fill=(255, 255, 255, 118 if dark else 150),
    )
    sparkle = sparkle.filter(ImageFilter.GaussianBlur(_px(4)))
    canvas.alpha_composite(_multiply_alpha(sparkle, pill_mask))

    return canvas


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    light = _dock(dark=False)
    dark = _dock(dark=True)
    light.save(OUT / "dock_glass_light.png", optimize=True)
    dark.save(OUT / "dock_glass_dark.png", optimize=True)
    print(f"wrote {OUT / 'dock_glass_light.png'} ({light.width}x{light.height})")
    print(f"wrote {OUT / 'dock_glass_dark.png'} ({dark.width}x{dark.height})")


if __name__ == "__main__":
    main()
