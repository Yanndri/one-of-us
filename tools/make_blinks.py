"""Make a closed-eye (blinking) copy of every face that has open eyes.

Usage (from the project folder):
    python tools/make_blinks.py

It looks for the white of the two eyes, wipes them out and draws a small curved line in their place.
Eyebrows, mouth, tears and eyelashes stay on the same pixels. Saved with the same file name in
assets/faces/blinks/ (faces with eyelashes in assets/faces/blinks/lashes/). Faces whose eyes are
already closed are skipped. Run it again after adding a face.
"""
import glob
import os
from PIL import Image, ImageChops, ImageDraw, ImageFilter

LINE = (61, 68, 92, 255)
KENNEY = "assets/Kenney_Shapes/PNG/Default/"
# Star eyes and tightly shut eyes have no round white to close.
SKIP = ("starstruck", "hurt")
# These look so far to the side that the pupil sticks out of the white, so it is wiped as well.
LOOKS_AWAY = ("sly", "skeptical")


def white_blobs(image):
    # Groups of touching white pixels, biggest first: (size, left, top, right, bottom, pixels).
    w, h = image.size
    px = image.load()
    white = {(x, y) for y in range(h) for x in range(w)
             if px[x, y][3] > 200 and min(px[x, y][:3]) > 215}
    blobs = []
    while white:
        start = white.pop()
        group, todo = [start], [start]
        while todo:
            x, y = todo.pop()
            for near in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                if near in white:
                    white.remove(near)
                    group.append(near)
                    todo.append(near)
        xs, ys = [p[0] for p in group], [p[1] for p in group]
        blobs.append((len(group), min(xs), min(ys), max(xs), max(ys), group))
    return sorted(blobs, key=lambda b: -b[0])


def hull(points):
    points = sorted(set(points))

    def half(pts):
        line = []
        for p in pts:
            while len(line) > 1 and (line[-1][0] - line[-2][0]) * (p[1] - line[-2][1]) - (line[-1][1] - line[-2][1]) * (p[0] - line[-2][0]) <= 0:
                line.pop()
            line.append(p)
        return line
    return half(points)[:-1] + half(points[::-1])[:-1]


def thin_leftovers(image):
    # Lines of only a few pixels high that nothing else touches: what is left of an eyelid.
    w, h = image.size
    alpha = image.getchannel("A").load()
    left = {(x, y) for y in range(h) for x in range(w) if alpha[x, y] > 8}
    thin = []
    while left:
        start = left.pop()
        group, todo = [start], [start]
        while todo:
            x, y = todo.pop()
            for near in ((x + a, y + b) for a in (-1, 0, 1) for b in (-1, 0, 1)):
                if near in left:
                    left.remove(near)
                    group.append(near)
                    todo.append(near)
        ys = [p[1] for p in group]
        if max(ys) - min(ys) <= 7 and len(group) < 260:
            thin += group
    return thin


def close_eyes(image, looks_away=False):
    image = image.convert("RGBA")
    w, h = image.size
    top, bottom = image.getbbox()[1], image.getbbox()[3]
    # A white mouth sits lower than the eyes, and small white dots are only the shine in an eye.
    eyes = {0: [], 1: []}
    for blob in white_blobs(image):
        if blob[0] >= 12 and (blob[2] + blob[4]) / 2 < top + (bottom - top) * 0.68:
            eyes[0 if (blob[1] + blob[3]) / 2 < w / 2 else 1].append(blob)
    if not eyes[0] or not eyes[1] or min(sum(b[0] for b in e) for e in eyes.values()) < 120:
        return None
    result = image.copy()
    lines = []
    for side in eyes.values():
        points = [p for blob in side for p in blob[5]]
        shape = Image.new("L", image.size, 0)
        ImageDraw.Draw(shape).polygon(hull(points), fill=255, outline=255)
        # The soft light edge just outside the eye goes too, but a dark eyebrow there stays.
        wider = shape.filter(ImageFilter.MaxFilter(7))
        light = image.convert("L").point(lambda v: 255 if v > 95 else 0)
        wipe = ImageChops.lighter(shape, ImageChops.multiply(wider, light))
        if looks_away:
            xs, ys = [p[0] for p in points], [p[1] for p in points]
            ImageDraw.Draw(wipe).rectangle((min(xs) - 4, min(ys) - 5, max(xs) + 15, max(ys) + 4), fill=255)
        keep = ImageChops.multiply(result.getchannel("A"), ImageChops.invert(wipe))
        result.putalpha(keep)
        left, right = min(p[0] for p in points), max(p[0] for p in points)
        up, down = min(p[1] for p in points), max(p[1] for p in points)
        # The closed eye: a small smile-shaped line, where the lower half of the eye was.
        width = max(right - left, 30)
        middle, low = (left + right) / 2, up + (down - up) * 0.72
        half_width, deep = width * 0.40, width * 0.17
        big = Image.new("RGBA", (w * 4, h * 4), LINE[:3] + (0,))
        draw = ImageDraw.Draw(big)
        for step in range(81):
            t = step / 40.0 - 1.0
            x, y = (middle + t * half_width) * 4, (low + (1 - t * t) * deep - deep * 0.6) * 4
            draw.ellipse((x - 18, y - 18, x + 18, y + 18), fill=LINE)
        lines.append(big.resize((w, h), Image.LANCZOS))
    for spot in thin_leftovers(result):
        result.putpixel(spot, (0, 0, 0, 0))
    for line in lines:
        result.alpha_composite(line)
    return result


def main():
    made = 0
    for folder, files in (("", glob.glob("assets/faces/face_*.png") + glob.glob(KENNEY + "face_*.png")),
                          ("lashes/", glob.glob("assets/faces/lashes/face_*.png"))):
        os.makedirs("assets/faces/blinks/" + folder, exist_ok=True)
        for path in sorted(files):
            name = os.path.basename(path)[5:-4].replace("_talk", "")
            closed = None if name in SKIP else close_eyes(Image.open(path), name in LOOKS_AWAY)
            if closed is None:
                continue
            closed.save("assets/faces/blinks/" + folder + os.path.basename(path), optimize=True)
            made += 1
    print("Made %d closed-eye faces." % made)


if __name__ == "__main__":
    main()
