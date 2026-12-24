# Takes the steps off the edges of the Leader's mask (assets/Kenney_Shapes/PNG/Default/mask_design_smooth.png).
# Every colour of the drawing becomes its own smooth shape, and they are put back on top of each other.
# Usage: python tools/smooth_mask.py old_mask.png new_mask.png   (needs Pillow, numpy and scipy)
import sys
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, label, zoom

COLOURS = {"white": (255, 255, 255), "gold": (201, 182, 15), "blue": (93, 124, 183), "red": (170, 15, 15), "crimson": (170, 15, 70)}
BIGGER = 4      # worked out this many times bigger, then made small again
SOFT = 6.0      # how far the steps are rounded off on the big shapes, in pixels of the picture
SMALL_SOFT = 2.0  # the same for the small ones (stars, jewels)
BIG = 3000      # a shape with more pixels than this is a big one
SHADE = 0.10    # how much darker the bottom is than the top, like the bodies

art = np.asarray(Image.open(sys.argv[1]).convert("RGBA")).astype(float)
solid = art[..., 3] > 127
names = list(COLOURS)
distance = np.stack([((art[..., :3] - COLOURS[name]) ** 2).sum(-1) for name in names])
closest = distance.argmin(0)
# The two reds are close: the crimson jewel is only at the top.
crimson = closest == names.index("crimson")
crimson[70:] = False
closest[(closest == names.index("crimson")) & ~crimson] = names.index("red")


def smooth(shape, level=0.5):
    # Each separate piece is rounded off as much as its size allows.
    pieces, count = label(shape)
    cover = np.zeros(shape.shape)
    for piece in range(1, count + 1):
        one = pieces == piece
        if one.sum() > 12:
            cover = np.maximum(cover, round_off(one, SOFT if one.sum() > BIG else SMALL_SOFT, level))
    return cover


def round_off(shape, soft, level):
    big = zoom(shape.astype(float), BIGGER, order=1, grid_mode=True, mode="nearest")
    big = gaussian_filter(big, soft * BIGGER)
    edge = np.clip((big - level) * 14.0 * soft / 2.0 + 0.5, 0.0, 1.0)
    h, w = shape.shape
    return edge.reshape(h, BIGGER, w, BIGGER).mean((1, 3))


out = np.zeros(art.shape[:2] + (3,))
face = solid & (closest != names.index("blue")) & ~crimson
face[60:] |= solid[60:]
alpha = np.zeros(art.shape[:2])
for name in ["crimson", "blue", "white", "gold", "red"]:
    shape = solid & (closest == names.index(name))
    if name == "white":
        # The white is under everything else, so there are no gaps between the colours.
        shape = face
    # It stays a bit inside them, so it doesn't show around the edges.
    cover = smooth(shape, 0.75 if name == "white" else 0.5)
    new_alpha = cover + alpha * (1 - cover)
    out = (np.array(COLOURS[name]) * cover[..., None] + out * (alpha * (1 - cover))[..., None]) / np.maximum(new_alpha, 1e-6)[..., None]
    alpha = new_alpha
    if name == "white":
        # The blue glasses are on the face, so they go on again.
        cover = smooth(solid & (closest == names.index("blue")))
        cover[:58] = 0
        out = np.array(COLOURS["blue"]) * cover[..., None] + out * (1 - cover)[..., None]
rows = np.linspace(0.0, 1.0, art.shape[0])[:, None, None]
out = out * (1.0 - SHADE * rows * np.array([1.0, 1.0, 0.45]))
out[alpha <= 0] = COLOURS["gold"]
Image.fromarray(np.dstack([out, alpha * 255]).round().clip(0, 255).astype("uint8"), "RGBA").save(sys.argv[2])
