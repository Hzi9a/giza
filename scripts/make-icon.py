#!/usr/bin/env python3
"""Draw the Giza mark: a glowing XMB cross on the dark wave background.

Run from the repository root:
    python3 scripts/make-icon.py
"""

from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

SIZE = 1024
SS = 2  # supersample

OUT = Path("Giza/Resources/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png")


def background() -> Image.Image:
    image = Image.new("RGBA", (SIZE * SS, SIZE * SS))
    draw = ImageDraw.Draw(image)
    for y in range(SIZE * SS):
        t = y / (SIZE * SS)
        color = (
            int(4 + 10 * t),
            int(10 + 26 * t),
            int(30 + 74 * t),
            255,
        )
        draw.line([(0, y), (SIZE * SS, y)], fill=color)
    return image


def cross_layer(color: tuple[int, int, int, int], thickness: float) -> Image.Image:
    image = Image.new("RGBA", (SIZE * SS, SIZE * SS), (0, 0, 0, 0))
    draw = ImageDraw.Draw(image)
    cx = SIZE * SS // 2
    cy = SIZE * SS // 2
    length = int(SIZE * SS * 0.60)
    weight = int(SIZE * SS * thickness)
    radius = weight // 2
    draw.rounded_rectangle(
        [cx - length // 2, cy - weight // 2, cx + length // 2, cy + weight // 2],
        radius=radius,
        fill=color,
    )
    draw.rounded_rectangle(
        [cx - weight // 2, cy - length // 2, cx + weight // 2, cy + length // 2],
        radius=radius,
        fill=color,
    )
    return image


def main() -> None:
    image = background()

    glow = cross_layer((118, 168, 255, 255), 0.055).filter(ImageFilter.GaussianBlur(SIZE * SS * 0.05))
    image = Image.alpha_composite(image, glow)

    core = cross_layer((245, 250, 255, 255), 0.016).filter(ImageFilter.GaussianBlur(SIZE * SS * 0.0025))
    image = Image.alpha_composite(image, core)

    node = Image.new("RGBA", (SIZE * SS, SIZE * SS), (0, 0, 0, 0))
    draw = ImageDraw.Draw(node)
    cx = SIZE * SS // 2
    cy = SIZE * SS // 2
    radius = int(SIZE * SS * 0.030)
    draw.ellipse([cx - radius, cy - radius, cx + radius, cy + radius], fill=(255, 255, 255, 255))
    image = Image.alpha_composite(image, node)

    image = image.resize((SIZE, SIZE), Image.Resampling.LANCZOS).convert("RGB")
    OUT.parent.mkdir(parents=True, exist_ok=True)
    image.save(OUT)
    print(f"wrote {OUT} ({OUT.stat().st_size} bytes)")


if __name__ == "__main__":
    main()
