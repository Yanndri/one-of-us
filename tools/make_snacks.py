"""Draws the merienda for the breaks: assets/snacks/<name>.png. Three bowls of chips, a plate of banana cue and one chip.
Everything is drawn three times as big and made smaller, so the edges are smooth.
Run it from the project folder: python tools/make_snacks.py"""
import os
import numpy as np
from PIL import Image

SHARP = 3


class Picture:
    def __init__(self, wide, high):
        self.w, self.h = wide * SHARP, high * SHARP
        self.y, self.x = (np.mgrid[0:self.h, 0:self.w] + 0.5) / SHARP
        self.colour = np.zeros((self.h, self.w, 3))
        self.alpha = np.zeros((self.h, self.w))

    def paint(self, mask, colour, strength=1.0):
        # colour is one colour, or a different one for every pixel.
        share = np.clip(mask, 0, 1) * strength
        colour = np.asarray(colour, float)
        out = share + self.alpha * (1 - share)
        keep = np.where(out > 0, share / np.maximum(out, 1e-6), 0)[..., None]
        self.colour = colour * keep + self.colour * (1 - keep)
        self.alpha = out

    def fade(self, top, bottom, from_y, to_y):
        t = np.clip((self.y - from_y) / (to_y - from_y), 0, 1)[..., None]
        return np.array(top, float) * (1 - t) + np.array(bottom, float) * t

    def ellipse(self, cx, cy, rx, ry, turn=0.0):
        dx, dy = self.x - cx, self.y - cy
        u, v = dx * np.cos(turn) + dy * np.sin(turn), -dx * np.sin(turn) + dy * np.cos(turn)
        return (np.hypot(u / rx, v / ry) < 1).astype(float)

    def pill(self, x1, y1, x2, y2, r):
        dx, dy = x2 - x1, y2 - y1
        t = np.clip(((self.x - x1) * dx + (self.y - y1) * dy) / (dx * dx + dy * dy), 0, 1)
        return (np.hypot(self.x - x1 - t * dx, self.y - y1 - t * dy) < r).astype(float)

    def save(self, name):
        rgb = Image.fromarray(np.dstack([self.colour, self.alpha * 255]).clip(0, 255).astype("uint8"), "RGBA")
        # Smaller with the see-through part taken into account, so there is no dark line around it.
        rgb.convert("RGBa").resize((self.w // SHARP, self.h // SHARP), Image.LANCZOS).convert("RGBA").save(
            f"assets/snacks/{name}.png", optimize=True)
        print(name)


def chip(p, cx, cy, r, turn, light, dark):
    # A curled chip: a darker edge, a lighter middle that sits a bit higher.
    p.paint(p.ellipse(cx, cy + 2.5, r, r * 0.66, turn), dark)
    p.paint(p.ellipse(cx, cy, r, r * 0.66, turn), p.fade(light, np.array(light) * 0.86 + np.array(dark) * 0.14, cy - r, cy + r))
    p.paint(p.ellipse(cx - r * 0.18, cy - r * 0.16, r * 0.5, r * 0.24, turn), (255, 255, 255), 0.22)


def bowl(name, paint, light, dark, seed):
    p = Picture(150, 116)
    rng = np.random.default_rng(seed)
    paint = np.array(paint, float)
    # The shadow on the table.
    p.paint(p.ellipse(75, 100, 52, 11), (60, 30, 10), 0.28)
    # The back of the rim, then the chips, then the front of the bowl over them.
    p.paint(p.ellipse(75, 54, 64, 21), paint * 0.72)
    places = [(x, 50 - 26 * (1 - ((x - 75) / 56) ** 2) * row / 2 + rng.uniform(-2, 2)) for row in (2, 1, 0)
              for x in np.linspace(75 - (54 - row * 14), 75 + (54 - row * 14), 6 - row)]
    for cx, cy in places:
        chip(p, cx + rng.uniform(-3, 3), cy, rng.uniform(14, 17), rng.uniform(-0.6, 0.6), light, dark)
    front = p.ellipse(75, 54, 66, 52) * (p.y > 54)
    lip = p.ellipse(75, 54, 66, 23) * (p.y > 54) * (1 - p.ellipse(75, 51, 62, 19))
    inside = p.ellipse(75, 52, 62, 18)
    p.paint(front * (1 - inside * (p.y > 54)), p.fade(paint, paint * 0.74, 60, 104))
    p.paint(lip, np.minimum(paint * 1.0 + 38, 255))
    p.paint(p.ellipse(40, 80, 8, 13, 0.5), (255, 255, 255), 0.2)
    p.save(name)


def banana_cue():
    p = Picture(190, 116)
    p.paint(p.ellipse(95, 82, 88, 27), (60, 30, 10), 0.28)
    p.paint(p.ellipse(95, 74, 88, 30), (206, 214, 224))
    p.paint(p.ellipse(95, 70, 88, 30), p.fade((255, 255, 255), (232, 238, 244), 42, 98))
    p.paint(p.ellipse(95, 71, 66, 20), (222, 230, 238))
    for sx, sy in ((0, -8), (10, 14)):
        # The stick goes through three bananas, brown and shiny from the sugar.
        p.paint(p.pill(14 + sx, 62 + sy, 176 + sx, 50 + sy, 2.6), (222, 184, 120))
        for i in range(3):
            cx, cy = 58 + i * 34 + sx, 58.5 - i * 2.5 + sy
            p.paint(p.pill(cx - 3, cy - 9, cx + 3, cy + 11, 14.5), (122, 62, 20))
            p.paint(p.pill(cx - 3, cy - 10, cx + 3, cy + 8, 13.5), p.fade((236, 158, 58), (186, 100, 30), cy - 22, cy + 20))
            p.paint(p.pill(cx - 7, cy - 13, cx - 5, cy - 2, 2.6), (255, 246, 214), 0.65)
    p.save("banana_cue")


os.makedirs("assets/snacks", exist_ok=True)
CHEESE, SALTY, MYSTERY = ((255, 172, 64), (206, 104, 20)), ((255, 226, 128), (214, 156, 52)), ((190, 226, 120), (112, 150, 52))
bowl("chips_cheese", (92, 140, 220), *CHEESE, 1)
bowl("chips_salty", (232, 96, 96), *SALTY, 2)
bowl("chips_mystery", (250, 246, 236), *MYSTERY, 3)
banana_cue()
for name, (light, dark) in (("chip", SALTY),):
    p = Picture(40, 32)
    chip(p, 20, 14, 16, 0.2, light, dark)
    p.save(name)
