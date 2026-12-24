"""Makes the skin patterns people get once you know them: assets/patterns/<name>.png.
They are white on see-through and as big as the body art (320 pixels), so Godot can give them any colour.
Run it from the project folder: python tools/make_patterns.py"""
import os
import numpy as np
from PIL import Image

SIZE, SHARP = 320, 3
n = SIZE * SHARP
y, x = np.mgrid[0:n, 0:n] / n


def grid(across, down=None, shift=True):
    # Splits the picture in cells: how far each pixel is from the middle of its cell. Every other row moves half a cell.
    gx, gy = x * across, y * (down or across)
    if shift:
        gx = gx + np.floor(gy) % 2 * 0.5
    return gx % 1 - 0.5, gy % 1 - 0.5


def seeds():
    # Strawberry seeds: little drops with the point up.
    fx, fy = grid(6.0, 5.5)
    fx = fx * (1 + np.maximum(0, -fy) * 2.5)
    return np.hypot(fx * 1.7, fy) < 0.18


def stripes():
    return np.abs(y * 5 % 1 - 0.5) > 0.34


def stars():
    fx, fy = grid(5.5)
    return np.hypot(fx, fy) < 0.17 + 0.09 * np.cos(np.arctan2(fx, -fy) * 5)


def slanted():
    return np.abs((x + y) * 4 % 1 - 0.5) > 0.34


def dots():
    fx, fy = grid(6.0)
    return np.hypot(fx, fy) < 0.23


def checks():
    return (np.floor(x * 6) + np.floor(y * 6)) % 2 == 1


os.makedirs("assets/patterns", exist_ok=True)
for make in (seeds, stripes, stars, slanted, dots, checks):
    alpha = Image.fromarray((make() * 255).astype("uint8")).resize((SIZE, SIZE), Image.LANCZOS)
    picture = Image.new("RGBA", (SIZE, SIZE), (255, 255, 255, 0))
    picture.putalpha(alpha)
    picture.save(f"assets/patterns/{make.__name__}.png", optimize=True)
    print(make.__name__)
