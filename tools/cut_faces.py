"""Cut a sheet of face drawings into single face PNGs for One Of Us.

Usage (from the project folder):
    python tools/cut_faces.py SHEET.png COLUMNS ROWS name1 name2 ...

What it does:
1. Removes the sheet's flat background (the colour of the top-left pixel).
2. Splits the sheet into COLUMNS x ROWS cells and trims each face to its edges.
3. Shrinks the whole sheet by ONE amount, chosen so the round eye whites come out
   EYE_WIDTH pixels wide, the same as the Kenney faces. So faces match across sheets.
   The scale is never changed to squeeze a face in: a face too big for the canvas is
   still saved, on a bigger canvas, with a message saying so.
4. Centres each face on a CANVAS-sized transparent picture and saves it as
   assets/faces/face_<name>.png. Use "-" as a name to skip a cell.
"""
import sys
from statistics import median
from PIL import Image

EYE_WIDTH = 19          # Kenney eye whites are 19 to 21 pixels wide.
CANVAS = (59, 46)       # Every face file is this size.
# The only colours a face uses (dark slate, white, tear blue). Soft edge pixels are snapped to
# the closest one, so no background colour bleeds into the outlines.
PALETTE = [(61, 70, 93), (255, 255, 255), (127, 197, 245)]


def remove_background(sheet):
    sheet = sheet.convert("RGBA")
    px = sheet.load()
    bg = px[2, 2][:3]
    for y in range(sheet.height):
        for x in range(sheet.width):
            r, g, b, _ = px[x, y]
            distance = ((r - bg[0]) ** 2 + (g - bg[1]) ** 2 + (b - bg[2]) ** 2) ** 0.5
            alpha = max(0.0, min(1.0, (distance - 25) / 60))
            if alpha < 1:
                colour = min(PALETTE, key=lambda c: (c[0] - r) ** 2 + (c[1] - g) ** 2 + (c[2] - b) ** 2)
                px[x, y] = colour + (int(alpha * 255),)
    return sheet


def round_eye_widths(face, round_only=True):
    # Widths of white blobs that are about as tall as they are wide (round eyes).
    # With round_only off, every big white blob counts (for half-closed eyes).
    px = face.load()
    seen, widths = set(), []
    for y in range(face.height):
        for x in range(face.width):
            if (x, y) in seen or px[x, y][3] < 200 or min(px[x, y][:3]) < 200:
                continue
            stack, xs, ys = [(x, y)], [], []
            seen.add((x, y))
            while stack:
                cx, cy = stack.pop()
                xs.append(cx)
                ys.append(cy)
                for nx, ny in ((cx + 1, cy), (cx - 1, cy), (cx, cy + 1), (cx, cy - 1)):
                    if 0 <= nx < face.width and 0 <= ny < face.height and (nx, ny) not in seen:
                        p = px[nx, ny]
                        if p[3] >= 200 and min(p[:3]) >= 200:
                            seen.add((nx, ny))
                            stack.append((nx, ny))
            w, h = max(xs) - min(xs) + 1, max(ys) - min(ys) + 1
            if w > 10 and (not round_only or 0.8 < w / h < 1.25):
                widths.append(w)
    return widths


def split_at_gaps(filled, count):
    # filled[i] says whether line i has any drawing. Returns count (start, end) spans, split at
    # the widest empty gaps, so faces that are not evenly spaced still come apart cleanly.
    spans, start = [], None
    for i, on in enumerate(list(filled) + [False]):
        if on and start is None:
            start = i
        elif not on and start is not None:
            spans.append([start, i])
            start = None
    while len(spans) > count:
        # Join the two neighbours with the smallest gap between them (parts of one face).
        gaps = [spans[k + 1][0] - spans[k][1] for k in range(len(spans) - 1)]
        k = gaps.index(min(gaps))
        spans[k:k + 2] = [[spans[k][0], spans[k + 1][1]]]
    return spans


def split_faces(sheet, cols, rows):
    alpha = sheet.getchannel("A").point(lambda a: 255 if a > 40 else 0)
    w, h = sheet.size
    data = alpha.load()
    row_filled = [any(data[x, y] for x in range(0, w, 2)) for y in range(h)]
    cells = []
    for top, bottom in split_at_gaps(row_filled, rows):
        col_filled = [any(data[x, y] for y in range(top, bottom, 2)) for x in range(w)]
        for left, right in split_at_gaps(col_filled, cols):
            cells.append(sheet.crop((left, top, right, bottom)))
    return cells


def main():
    path, cols, rows, names = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]), sys.argv[4:]
    sheet = remove_background(Image.open(path))
    faces = []
    for i, cell in enumerate(split_faces(sheet, cols, rows)):
        if i < len(names) and names[i] != "-":
            faces.append((names[i], cell.crop(cell.getbbox())))
    eyes = [w for _, f in faces for w in round_eye_widths(f)]
    if not eyes:
        # No round eyes (for example only half-closed ones): use the widest eye whites instead.
        eyes = [max(round_eye_widths(f, round_only=False) or [0]) for _, f in faces]
        eyes = [w for w in eyes if w > 0]
        print("No round eyes here, so the size comes from the half-closed eyes.")
    if not eyes:
        sys.exit("No round eyes found on this sheet, so the size can't be matched.")
    scale = EYE_WIDTH / median(eyes)
    # The scale is never changed to make a face fit: every face uses the same eye size.
    # A face that is too big for the canvas is skipped, so its drawing can be fixed.
    print("Eye width on the sheet: %d px, scale %.3f" % (median(eyes), scale))
    for name, face in faces:
        small = face.resize((max(1, round(face.width * scale)), max(1, round(face.height * scale))), Image.LANCZOS)
        size = CANVAS
        if small.width > CANVAS[0] or small.height > CANVAS[1]:
            # Still saved, on a canvas just big enough, so nothing gets cut off. You decide what to do with it.
            size = (max(CANVAS[0], small.width), max(CANVAS[1], small.height))
            print("TOO BIG: face_%s is %dx%d, bigger than %dx%d. Saved on a %dx%d canvas instead."
                  % (name, small.width, small.height, CANVAS[0], CANVAS[1], size[0], size[1]))
        out = Image.new("RGBA", size, (0, 0, 0, 0))
        out.alpha_composite(small, ((size[0] - small.width) // 2, (size[1] - small.height) // 2))
        out.save("assets/faces/face_%s.png" % name)
        print("saved face_%s.png (drawing %dx%d)" % (name, small.width, small.height))


if __name__ == "__main__":
    main()
