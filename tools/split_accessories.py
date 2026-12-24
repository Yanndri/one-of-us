"""Cuts the accessories that go around the head into a back and a front piece, and makes their shadows.

The game draws <name>_back.png behind the head and <name>_front.png over it, so the head looks like
it is inside the hat. Change the drawing (<name>.png) and run this again from the project folder:
    python tools/split_accessories.py
"""
import math
from PIL import Image, ImageChops, ImageEnhance, ImageFilter

FOLDER = "assets/accessories/"


def save_split(name, picture, back_mask):
    alpha = picture.getchannel("A")
    front, back = picture.copy(), picture.copy()
    front.putalpha(ImageChops.multiply(alpha, ImageChops.invert(back_mask)))
    back.putalpha(ImageChops.multiply(alpha, back_mask))
    front.save(FOLDER + name + "_front.png")
    back.save(FOLDER + name + "_back.png")


def mask(size, inside):
    # Drawn 4 times bigger and shrunk, so the cut has a smooth edge.
    big = Image.new("L", (size[0] * 4, size[1] * 4), 0)
    pixels = big.load()
    for x in range(big.width):
        for y in range(big.height):
            if inside(x / 4, y / 4):
                pixels[x, y] = 255
    return big.resize(size, Image.LANCZOS)


def under_brim(cx, cy, rx, ry):
    # Everything under the near edge of the opening: the inside of the hat.
    return lambda x, y: abs(x - cx) < rx and y > cy - ry * math.sqrt(1 - ((x - cx) / rx) ** 2)


for name, brim in {"salakot": (152, 126, 152, 28), "beanie": (131, 234, 117, 17)}.items():
    art = Image.open(FOLDER + name + ".png").convert("RGBA")
    save_split(name, art, mask(art.size, under_brim(*brim)))

# The near half of the ring passes in front of the head, the far half behind it.
halo = Image.open(FOLDER + "halo.png").convert("RGBA")
save_split("halo", halo, mask(halo.size, lambda x, y: y < halo.height * 0.5))
# The far half reaches a little under the near half, so no line shows where they meet.
under = halo.copy()
under.paste((0, 0, 0, 0), (0, halo.height // 2 + 4, halo.width, halo.height))
under.save(FOLDER + "halo_back.png")

# The band goes around the back of the head, and the ear cups are in front of it.
phones = Image.open(FOLDER + "headphones.png").convert("RGBA")
save_split("headphones", phones, mask(phones.size, lambda x, y: y < 168 and not (y > 150 and 46 < x < phones.width - 46)))

# The crown's bottom edge bends around the head, and its far side shows between the points.
crown = Image.open(FOLDER + "crown.png").convert("RGBA")
BEND = 16
BIG = 8
tall = crown.resize((crown.width * BIG, crown.height * BIG), Image.LANCZOS)
bent = Image.new("RGBA", (tall.width, tall.height + BEND * BIG))
for x in range(tall.width):
    side = (x - tall.width / 2) / (tall.width / 2)
    bent.paste(tall.crop((x, 0, x + 1, tall.height)), (x, round(BEND * BIG * (1 - side * side))))
bent.resize((crown.width, crown.height + BEND), Image.LANCZOS).save(FOLDER + "crown_front.png")
far = ImageEnhance.Brightness(crown).enhance(0.8).transpose(Image.FLIP_LEFT_RIGHT)
far = far.resize((round(crown.width * 0.8), round(crown.height * 0.85)), Image.LANCZOS)
back = Image.new("RGBA", (crown.width, crown.height + BEND))
back.paste(far, ((crown.width - far.width) // 2, 6))
back.save(FOLDER + "crown_back.png")

# A soft shadow for everything that touches the body. It is bigger than the art, so the blur fits.
EDGE = 30
for name in ["party_hat", "flower", "crown_front", "mask", "headphones_front", "sunglasses", "star", "salakot_front",
        "sampaguita", "parol", "bow", "beanie_front", "halo_front", "plaster"]:
    alpha = Image.open(FOLDER + name + ".png").convert("RGBA").getchannel("A")
    soft = Image.new("L", (alpha.width + EDGE * 2, alpha.height + EDGE * 2))
    soft.paste(alpha, (EDGE, EDGE))
    shadow = Image.new("RGBA", soft.size, (255, 255, 255, 0))
    shadow.putalpha(soft.filter(ImageFilter.GaussianBlur(7)))
    shadow.save(FOLDER + name.replace("_front", "") + "_shadow.png")
