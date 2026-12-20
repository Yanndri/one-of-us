"""Make eyelash versions of the faces, for Friend and the Leader.

Usage: python tools/add_lashes.py
Reads every assets/faces/face_*.png and writes assets/faces/lashes/face_*.png.

The lash is copied from Kenney's girlfaces/face_a.png: one small dark flick on the
outer side of each eye. It is only added to eyes that have white in them (open or
half-closed eyes), like Kenney's own lash faces. Closed, X and spiral eyes get none.
"""
import glob
import os

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FACES = os.path.join(ROOT, "assets", "faces")
OUT = os.path.join(FACES, "lashes")
KENNEY_LASH_FACE = os.path.join(ROOT, "assets", "Kenney_Shapes", "PNG", "girlfaces", "face_a.png")
MIN_EYE_WIDTH = 9       # White blobs narrower than this are not eyes (star centres, teeth).


def is_white(p):
    return p[3] >= 200 and min(p[:3]) >= 200


def white_blobs(face):
    # Each white blob as a dict of row -> (leftmost x, rightmost x).
    px = face.load()
    seen, blobs = set(), []
    for y in range(face.height):
        for x in range(face.width):
            if (x, y) in seen or not is_white(px[x, y]):
                continue
            stack, rows = [(x, y)], {}
            seen.add((x, y))
            while stack:
                cx, cy = stack.pop()
                lo, hi = rows.get(cy, (cx, cx))
                rows[cy] = (min(lo, cx), max(hi, cx))
                for nx, ny in ((cx + 1, cy), (cx - 1, cy), (cx, cy + 1), (cx, cy - 1)):
                    if 0 <= nx < face.width and 0 <= ny < face.height and (nx, ny) not in seen and is_white(px[nx, ny]):
                        seen.add((nx, ny))
                        stack.append((nx, ny))
            blobs.append(rows)
    return blobs


def blob_box(rows):
    return min(v[0] for v in rows.values()), min(rows), max(v[1] for v in rows.values()), max(rows)


def lash_start_row(rows, side):
    # The lash starts at the first row where the eye reaches (almost) its widest outer edge.
    edge = {y: (v[1] if side > 0 else -v[0]) for y, v in rows.items()}
    widest = max(edge.values())
    return min(y for y, e in edge.items() if e >= widest - 1)


def right_lash_template():
    # The right eye's lash from Kenney's face: dark pixels just outside the eye white.
    face = Image.open(KENNEY_LASH_FACE).convert("RGBA")
    eyes = sorted((b for b in white_blobs(face) if blob_box(b)[2] - blob_box(b)[0] >= MIN_EYE_WIDTH),
                  key=lambda b: blob_box(b)[0])
    rows = eyes[-1]
    edge_x = blob_box(rows)[2]
    start = lash_start_row(rows, 1)
    px = face.load()
    pixels = []
    for y in range(start - 2, start + 9):
        for x in range(edge_x + 1, face.width):
            p = px[x, y]
            if p[3] > 0 and not is_white(p):
                pixels.append((x - edge_x - 1, y - start, p))
    return pixels


def add_lashes(face, template):
    eyes = [b for b in white_blobs(face) if blob_box(b)[2] - blob_box(b)[0] + 1 >= MIN_EYE_WIDTH]
    eyes = sorted(eyes, key=lambda b: len(b) * (blob_box(b)[2] - blob_box(b)[0]), reverse=True)[:2]
    if not eyes:
        return face, 0
    reach = max(dx for dx, _, _ in template) + 1
    # Grow the canvas evenly on both sides so the face stays centred and nothing is cut off.
    pad = 0
    for rows in eyes:
        left, _, right, _ = blob_box(rows)
        side = 1 if (left + right) / 2 > face.width / 2 else -1
        need = right + 1 + reach - (face.width - 1) if side > 0 else reach - left
        pad = max(pad, need)
    out = Image.new("RGBA", (face.width + 2 * pad, face.height), (0, 0, 0, 0))
    out.paste(face, (pad, 0))
    px = out.load()
    for rows in eyes:
        left, _, right, _ = blob_box(rows)
        side = 1 if (left + right) / 2 > face.width / 2 else -1
        start = lash_start_row(rows, side)
        for dx, dy, p in template:
            y = start + dy
            if not 0 <= y < out.height:
                continue
            x = pad + (right + 1 + dx if side > 0 else left - 1 - dx)
            if px[x, y][3] < p[3]:
                px[x, y] = p
    return out, len(eyes)


def main():
    os.makedirs(OUT, exist_ok=True)
    template = right_lash_template()
    for path in sorted(glob.glob(os.path.join(FACES, "face_*.png"))):
        name = os.path.basename(path)
        face, count = add_lashes(Image.open(path).convert("RGBA"), template)
        face.save(os.path.join(OUT, name))
        note = "no open eyes, saved without lashes" if count == 0 else "%d lashes" % count
        print("%s: %dx%d, %s" % (name, face.width, face.height, note))


if __name__ == "__main__":
    main()
