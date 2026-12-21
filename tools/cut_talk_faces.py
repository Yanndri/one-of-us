"""Cut a sheet of open-mouth (talking) faces and line each one up with its normal face.

Usage (from the project folder):
    python tools/cut_talk_faces.py SHEET.png COLUMNS ROWS name1 name2 ...

Each name is an existing face, for example "shy" for assets/faces/face_shy.png.
The sheet is cut and scaled like tools/cut_faces.py (eye whites 19 px), then each talking face
is moved so its eyes and eyebrows sit on exactly the same pixels as the normal face. That way
only the mouth moves while a character talks. Saved as assets/faces/face_<name>_talk.png.
Run tools/add_lashes.py afterwards to make the eyelash versions.
"""
import os
import sys
from statistics import median
from PIL import Image, ImageChops
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import cut_faces as cf  # noqa: E402


def top_difference(a, b, rows):
    # How different the top rows (eyebrows and eyes) of two same-size faces are.
    box = (0, 0, a.width, rows)
    diff = ImageChops.difference(a.crop(box), b.crop(box))
    return sum(sum(p) for p in diff.get_flattened_data())


def main():
    path, cols, rows, names = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]), sys.argv[4:]
    sheet = cf.remove_background(Image.open(path))
    cells = [c.crop(c.getbbox()) for c in cf.split_faces(sheet, cols, rows)]
    scale = cf.EYE_WIDTH / median([w for c in cells for w in cf.round_eye_widths(c)])
    print("Eye width on the sheet: %d px, scale %.3f" % (round(cf.EYE_WIDTH / scale), scale))
    for name, cell in zip(names, cells):
        normal = Image.open("assets/faces/face_%s.png" % name).convert("RGBA")
        small = cell.resize((round(cell.width * scale), round(cell.height * scale)), Image.LANCZOS)
        # The eyes are in the top part of the face; the mouth below is what changed.
        eye_rows = normal.getbbox()[1] + round(normal.getbbox()[3] - normal.getbbox()[1]) * 6 // 10
        best = None
        base_x = (normal.width - small.width) // 2
        base_y = (normal.height - small.height) // 2
        for dx in range(-8, 9):
            for dy in range(-8, 9):
                trial = Image.new("RGBA", normal.size, (0, 0, 0, 0))
                trial.paste(small, (base_x + dx, base_y + dy), small)
                score = top_difference(trial, normal, eye_rows)
                if best is None or score < best[0]:
                    best = (score, dx, dy, trial)
        _, dx, dy, out = best
        x, y = base_x + dx, base_y + dy
        # Too big for the canvas: grow it by the same amount on both sides, so the centre (and
        # with it the eyes) stays in the same place in the game. You decide whether to keep it.
        pad_x = max(0, -x, x + small.width - normal.width)
        pad_y = max(0, -y, y + small.height - normal.height)
        if pad_x or pad_y:
            size = (normal.width + 2 * pad_x, normal.height + 2 * pad_y)
            out = Image.new("RGBA", size, (0, 0, 0, 0))
            out.paste(small, (x + pad_x, y + pad_y), small)
            print("TOO BIG: face_%s_talk is saved on a %dx%d canvas, centred like the normal face."
                  % (name, size[0], size[1]))
        out.save("assets/faces/face_%s_talk.png" % name)
        print("saved face_%s_talk.png (moved %d, %d to line up the eyes)" % (name, dx, dy))


if __name__ == "__main__":
    main()
