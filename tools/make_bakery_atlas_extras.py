# Paints the bakery kitchen's small printed things into the free lower strip of assets/textures/bakery/atlas.png
# (Ted, Dec 7: better soap and towel dispensers, more kitchen detail). Rerunnable: it repaints only its own regions.
#   python tools/make_bakery_atlas_extras.py
# Regions (pixels in the 1024 atlas; bakery.gd's ATLAS_* constants must match):
#   soap dispenser face   (0, 770, 150, 250)        towel dispenser face (160, 770, 230, 250)
#   wall clock dial       (400, 770, 250, 250)      hand-washing sign     (288, 512, 192, 248)
#   three order tickets   (660, 770, 240, 120)      fridge temperature log (660, 892, 100, 130)
#   fire extinguisher sign (770, 892, 120, 60)
import math
import os
import random

from PIL import Image, ImageDraw, ImageFilter, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
ATLAS = os.path.join(HERE, "..", "assets", "textures", "bakery", "atlas.png")
FONTS = r"C:\Windows\Fonts"
SS = 4   # supersampling


def font(name, size):
    return ImageFont.truetype(os.path.join(FONTS, name), size * SS)


def canvas(w, h, col):
    return Image.new("RGBA", (w * SS, h * SS), col)


def done(img, w, h):
    return img.resize((w, h), Image.LANCZOS)


def vgrad(d, box, top, bot):
    x0, y0, x1, y1 = box
    for y in range(int(y0), int(y1)):
        t = (y - y0) / max(1, (y1 - y0 - 1))
        c = tuple(int(top[i] + (bot[i] - top[i]) * t) for i in range(3))
        d.line([(x0, y), (x1, y)], fill=c)


def rrect(d, box, r, **kw):
    d.rounded_rectangle([v * SS for v in box], radius=r * SS, **kw)


def centered(d, cx, y, text, f, fill):
    w = d.textlength(text, font=f)
    d.text((cx * SS - w / 2, y * SS), text, font=f, fill=fill)


def soap():
    w, h = 150, 250
    img = canvas(w, h, (246, 246, 244, 255))
    d = ImageDraw.Draw(img)
    # moulded white ABS: light from the top left, a soft shade toward the edges
    vgrad(d, (0, 0, w * SS, h * SS), (252, 252, 250), (228, 229, 228))
    for i in range(14):
        a = int(10 * (1 - i / 14))
        d.rectangle([i * SS, i * SS, (w - i) * SS, (h - i) * SS], outline=(200, 202, 204, 255 - a))
    # the smoked window, the pink soap showing up to its level, a highlight down it
    win = (22, 34, 128, 150)
    rrect(d, win, 10, fill=(70, 78, 88, 255))
    level = 92
    rrect(d, (win[0] + 4, level, win[2] - 4, win[3] - 4), 7, fill=(214, 120, 160, 255))
    d.rectangle([(win[0] + 4) * SS, level * SS, (win[2] - 4) * SS, (level + 3) * SS], fill=(240, 170, 200, 255))
    for i, a in enumerate([60, 40, 22]):
        d.line([((win[0] + 12 + i * 3) * SS, (win[1] + 8) * SS), ((win[0] + 12 + i * 3) * SS, (win[3] - 10) * SS)], fill=(255, 255, 255, a), width=SS * 2)
    rrect(d, win, 10, outline=(150, 154, 160, 255), width=2)
    # a drop moulded above it, the keyhole on top, a parting line round the push plate's recess
    cx = w / 2
    d.ellipse([(cx - 6) * SS, 13 * SS, (cx + 6) * SS, 25 * SS], fill=(214, 216, 220))
    d.polygon([((cx - 5.5) * SS, 17 * SS), ((cx + 5.5) * SS, 17 * SS), (cx * SS, 5 * SS)], fill=(214, 216, 220))
    rrect(d, (20, 166, 130, 236), 12, outline=(196, 198, 202, 255), width=2)
    d.ellipse([(cx - 4) * SS, 240 * SS, (cx + 4) * SS, 248 * SS], fill=(150, 152, 156))
    return done(img, w, h)


def towel():
    w, h = 230, 250
    img = canvas(w, h, (246, 246, 244, 255))
    d = ImageDraw.Draw(img)
    vgrad(d, (0, 0, w * SS, h * SS), (252, 252, 250), (226, 227, 226))
    for i in range(12):
        d.rectangle([i * SS, i * SS, (w - i) * SS, (h - i) * SS], outline=(204, 206, 208, 255 - int(9 * (1 - i / 12))))
    # moulded ribs down each side
    for sx in (18, w - 30):
        for r in range(4):
            x = sx + r * 4
            d.line([(x * SS, 30 * SS), (x * SS, 200 * SS)], fill=(214, 216, 218), width=SS)
    # the smoked window with the folded towels stacked inside
    win = (44, 40, 186, 150)
    rrect(d, win, 12, fill=(64, 70, 78, 255))
    y = 66
    k = 0
    while y < win[3] - 8:
        d.rectangle([(win[0] + 8) * SS, y * SS, (win[2] - 8) * SS, (y + 6) * SS], fill=(196, 196, 188))
        d.line([((win[0] + 8) * SS, (y + 6) * SS), ((win[2] - 8) * SS, (y + 6) * SS), ], fill=(120, 122, 118), width=SS)
        y += 8 + (k % 2)
        k += 1
    for i, a in enumerate([70, 45, 24]):
        d.line([((win[0] + 14 + i * 3) * SS, (win[1] + 8) * SS), ((win[0] + 14 + i * 3) * SS, (win[3] - 10) * SS)], fill=(255, 255, 255, a), width=SS * 2)
    rrect(d, win, 12, outline=(150, 154, 160, 255), width=2)
    # the keyhole, and PULL with an arrow down to the slot
    cx = w / 2
    d.ellipse([(cx - 5) * SS, 16 * SS, (cx + 5) * SS, 26 * SS], fill=(130, 132, 136))
    d.rectangle([(cx - 1.5) * SS, 21 * SS, (cx + 1.5) * SS, 31 * SS], fill=(130, 132, 136))
    centered(d, cx, 170, "PULL", font("arialbd.ttf", 20), (120, 124, 130))
    d.polygon([((cx - 12) * SS, 200 * SS), ((cx + 12) * SS, 200 * SS), (cx * SS, 216 * SS)], fill=(120, 124, 130))
    return done(img, w, h)


def clock():
    s = 250
    img = canvas(s, s, (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    c = s / 2
    d.ellipse([2 * SS, 2 * SS, (s - 2) * SS, (s - 2) * SS], fill=(250, 248, 242))
    for i in range(60):
        a = math.tau * i / 60
        big = i % 5 == 0
        r0 = 108 if big else 113
        d.line([((c + math.sin(a) * r0) * SS, (c - math.cos(a) * r0) * SS), ((c + math.sin(a) * 119) * SS, (c - math.cos(a) * 119) * SS)],
               fill=(30, 30, 34), width=(5 if big else 2) * SS)
    f = font("georgia.ttf", 26)
    for n in range(1, 13):
        a = math.tau * n / 12
        x = c + math.sin(a) * 88
        y = c - math.cos(a) * 88
        t = str(n)
        tw = d.textlength(t, font=f)
        d.text((x * SS - tw / 2, (y - 15) * SS), t, font=f, fill=(30, 30, 34))
    # (a baker's morning: twenty-five past seven)
    for ang, ln, wd in [(math.tau * (7 + 25 / 60) / 12, 56, 9), (math.tau * 25 / 60, 86, 6)]:
        d.line([(c * SS, c * SS), ((c + math.sin(ang) * ln) * SS, (c - math.cos(ang) * ln) * SS)], fill=(24, 24, 28), width=wd * SS)
    sa = math.tau * 41 / 60
    d.line([((c - math.sin(sa) * 22) * SS, (c + math.cos(sa) * 22) * SS), ((c + math.sin(sa) * 100) * SS, (c - math.cos(sa) * 100) * SS)], fill=(200, 30, 30), width=2 * SS)
    d.ellipse([(c - 7) * SS, (c - 7) * SS, (c + 7) * SS, (c + 7) * SS], fill=(200, 30, 30))
    img = done(img, s, s)
    bg = Image.new("RGBA", (s, s), (238, 236, 230, 255))
    bg.alpha_composite(img)
    return bg


def wash():
    w, h = 192, 248
    img = canvas(w, h, (255, 255, 255, 255))
    d = ImageDraw.Draw(img)
    blue = (30, 92, 170)
    rrect(d, (4, 4, w - 4, h - 4), 10, outline=blue, width=6)
    rrect(d, (14, 14, w - 14, 58), 6, fill=blue)
    centered(d, w / 2, 20, "WASH", font("arialbd.ttf", 30), (255, 255, 255))
    # a tap, water falling, two hands under it
    cx = w / 2
    d.rectangle([(cx - 34) * SS, 74 * SS, (cx + 10) * SS, 86 * SS], fill=blue)
    d.rectangle([(cx - 4) * SS, 74 * SS, (cx + 10) * SS, 100 * SS], fill=blue)
    for i in range(3):
        x = cx - 2 + i * 4
        d.line([(x * SS, 104 * SS), (x * SS, 124 * SS)], fill=(90, 160, 230), width=2 * SS)
    for sx in (-1, 1):
        pts = [(cx + sx * 4, 150), (cx + sx * 6, 128), (cx + sx * 14, 124), (cx + sx * 30, 132), (cx + sx * 46, 150), (cx + sx * 50, 168), (cx + sx * 18, 168)]
        d.polygon([(x * SS, y * SS) for x, y in pts], fill=(244, 206, 178), outline=blue)
        d.line([((cx + sx * 4) * SS, 150 * SS), ((cx + sx * 18) * SS, 168 * SS)], fill=blue, width=2 * SS)
    for i in range(5):
        a = random.Random(i).random() * math.tau
        x = cx + math.cos(a) * 30
        y = 142 + math.sin(a) * 10
        d.ellipse([(x - 3) * SS, (y - 3) * SS, (x + 3) * SS, (y + 3) * SS], outline=(120, 180, 235), width=SS)
    centered(d, w / 2, 182, "YOUR HANDS", font("arialbd.ttf", 22), blue)
    centered(d, w / 2, 210, "before you bake", font("ariali.ttf", 18), (60, 70, 90))
    return done(img, w, h)


def tickets():
    w, h = 240, 120
    img = canvas(w, h, (238, 236, 230, 255))
    d = ImageDraw.Draw(img)
    hand = font("ariali.ttf", 11)
    orders = [["#41", "2 doz rolls", "1 choc layer", "6 eclairs"], ["#42", "birthday cake", "- pink roses", "pick up 4pm"],
              ["#43", "3 baguette", "12 cupcakes", "1 lemon tart"]]
    rng = random.Random(7)
    for i, o in enumerate(orders):
        x0 = i * 80
        d.rectangle([(x0 + 2) * SS, 2 * SS, (x0 + 78) * SS, 118 * SS], fill=(252, 251, 244))
        d.rectangle([(x0 + 2) * SS, 2 * SS, (x0 + 78) * SS, 14 * SS], fill=(232, 120, 150) if i != 1 else (110, 170, 210))
        d.text(((x0 + 6) * SS, 2 * SS), "ORDER", font=font("arialbd.ttf", 10), fill=(255, 255, 255))
        d.text(((x0 + 50) * SS, 2 * SS), o[0], font=font("arialbd.ttf", 10), fill=(255, 255, 255))
        for j, line in enumerate(o[1:]):
            y = 24 + j * 22
            d.line([((x0 + 6) * SS, (y + 15) * SS), ((x0 + 74) * SS, (y + 15) * SS)], fill=(200, 205, 215), width=SS)
            d.text(((x0 + 6 + rng.random() * 3) * SS, y * SS), line, font=hand, fill=(40, 50, 110))
        d.line([((x0 + 6) * SS, 104 * SS), ((x0 + 40) * SS, 100 * SS)], fill=(40, 50, 110), width=SS)
    return done(img, w, h)


def templog():
    w, h = 100, 130
    img = canvas(w, h, (252, 252, 248, 255))
    d = ImageDraw.Draw(img)
    centered(d, w / 2, 4, "FRIDGE TEMPS", font("arialbd.ttf", 10), (30, 30, 40))
    for r in range(9):
        y = 22 + r * 11
        d.line([(6 * SS, y * SS), (94 * SS, y * SS)], fill=(150, 160, 175), width=SS)
    for x in (6, 38, 66, 94):
        d.line([(x * SS, 22 * SS), (x * SS, 110 * SS)], fill=(150, 160, 175), width=SS)
    hand = font("ariali.ttf", 9)
    rng = random.Random(3)
    for r in range(6):
        y = 23 + r * 11
        d.text((9 * SS, y * SS), "%d/12" % (r + 1), font=hand, fill=(40, 50, 110))
        d.text((41 * SS, y * SS), "%d°C" % rng.choice([2, 3, 3, 4]), font=hand, fill=(40, 50, 110))
        d.text((70 * SS, y * SS), "%d°C" % rng.choice([3, 4, 4, 5]), font=hand, fill=(40, 50, 110))
    return done(img, w, h)


def extinguisher_sign():
    w, h = 120, 60
    img = canvas(w, h, (200, 30, 36, 255))
    d = ImageDraw.Draw(img)
    rrect(d, (3, 3, w - 3, h - 3), 4, outline=(255, 255, 255), width=2)
    centered(d, w / 2, 9, "FIRE", font("arialbd.ttf", 17), (255, 255, 255))
    centered(d, w / 2, 30, "EXTINGUISHER", font("arialbd.ttf", 11), (255, 255, 255))
    d.polygon([((w / 2 - 6) * SS, 46 * SS), ((w / 2 + 6) * SS, 46 * SS), ((w / 2) * SS, 55 * SS)], fill=(255, 255, 255))
    return done(img, w, h)


def main():
    atlas = Image.open(ATLAS).convert("RGBA")
    for (x, y), part in [((0, 770), soap()), ((160, 770), towel()), ((400, 770), clock()), ((288, 512), wash()),
                         ((660, 770), tickets()), ((660, 892), templog()), ((770, 892), extinguisher_sign())]:
        atlas.paste(part, (x, y))
    atlas.save(ATLAS)
    print("painted", ATLAS)


if __name__ == "__main__":
    main()
