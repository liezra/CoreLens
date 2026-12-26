#!/usr/bin/env python3
"""Generate the clean glass capsules used by the compact bottom dock.

The dock follows the shape and proportions of Miuix's Floating/Glass
navigation bar (54 dp capsule, fully rounded ends) but bakes the translucent
surface into a 4× bitmap so it costs no runtime backdrop filter. The selected
indicator and the icons are drawn by Flutter on top of this image.

The previous revision baked a drop shadow, dark bottom shading and light
"clouds" into the texture. Those read as black smudges on-device, so this
revision keeps only the clean capsule body, a subtle top light and a thin
prismatic rim.

Output (4x, downscaled by Flutter):
  assets/images/dock_glass_light.png
  assets/images/dock_glass_dark.png
"""

from __future__ import annotations

from pathlib import Path

from PIL import Image, ImageChops, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets" / "images"

SCALE = 4
WIDTH = 342
HEIGHT = 54
RADIUS = 27

Color = tuple[int, int, int, int]


def _px(value: float) -> int:
    return round(value * SCALE)


def _rounded_mask(
    size: tuple[int, int],
    inset: float,
    radius: float,
) -> Image.Image:
    width, height = size
    mask = Image.new("L", size, 0)
    draw = ImageDraw.Draw(mask)
    draw.rounded_rectangle(
        (_px(inset), _px(inset), width - _px(inset), height - _px(inset)),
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
    width, height = size
    column = Image.new("RGBA", (1, height))
    column.putdata(
        [_interpolate(stops, y / max(height - 1, 1)) for y in range(height)]
    )
    return column.resize((width, height))


def _diagonal_gradient(
    size: tuple[int, int],
    stops: list[tuple[float, Color]],
) -> Image.Image:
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


def _dock(dark: bool) -> Image.Image:
    size = (_px(WIDTH), _px(HEIGHT))
    canvas = Image.new("RGBA", size, (0, 0, 0, 0))
    pill_mask = _rounded_mask(size, 0, RADIUS)

    # Clean translucent capsule body. No drop shadow and no dark
    # bottom-heavy shading: both previously looked like black smudges.
    if dark:
        body = _vertical_gradient(
            size,
            [
                (0.0, (255, 255, 255, 46)),
                (0.5, (255, 255, 255, 30)),
                (1.0, (255, 255, 255, 22)),
            ],
        )
    else:
        body = _vertical_gradient(
            size,
            [
                (0.0, (255, 255, 255, 128)),
                (0.5, (255, 255, 255, 104)),
                (1.0, (255, 255, 255, 86)),
            ],
        )
    canvas.alpha_composite(_multiply_alpha(body, pill_mask))

    # Very soft top highlight, still part of the clean glass surface.
    top_light = _vertical_gradient(
        size,
        [
            (0.0, (255, 255, 255, 40 if dark else 66)),
            (0.42, (255, 255, 255, 0)),
            (1.0, (255, 255, 255, 0)),
        ],
    )
    canvas.alpha_composite(_multiply_alpha(top_light, pill_mask))

    # Thin prismatic rim. Light comes from the top-left; the accent only
    # appears at the bottom-right edge.
    inset_mask = _rounded_mask(size, 1.25, RADIUS - 1.25)
    rim_mask = ImageChops.subtract(pill_mask, inset_mask)
    rim = _diagonal_gradient(
        size,
        [
            (0.0, (255, 255, 255, 235 if dark else 245)),
            (0.5, (255, 255, 255, 132 if dark else 150)),
            (0.8, (180, 194, 255, 95 if dark else 110)),
            (1.0, (138, 121, 255, 112 if dark else 105)),
        ],
    )
    canvas.alpha_composite(_multiply_alpha(rim, rim_mask))

    # Crisp inner lip. It stays light, so no dark edge builds up.
    inner_mask = _rounded_mask(size, 2.2, RADIUS - 2.2)
    inner_rim_mask = ImageChops.subtract(inset_mask, inner_mask)
    lip = _vertical_gradient(
        size,
        [
            (0.0, (255, 255, 255, 95)),
            (0.38, (255, 255, 255, 30)),
            (0.62, (255, 255, 255, 0)),
            (1.0, (255, 255, 255, 0)),
        ],
    )
    canvas.alpha_composite(_multiply_alpha(lip, inner_rim_mask))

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
