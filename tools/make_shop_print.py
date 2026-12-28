# Draws assets/textures/shop/print.png: every written or printed thing of the coffee shop, market and carnival props
# (scripts/coffee_props.gd, market_props.gd, carnival_props.gd). Where each goes is SHEET in scripts/coffee_props_shaders.gd.
# All of it our own words and drawings. Run: python -I tools/make_shop_print.py
import math, os, random, re
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
S = 2   # (drawn at twice the size)
SHEET = {m[0]: [int(x) for x in m[1].split(",")] for m in re.findall(r'"(\w+)": \[(\d+, \d+, \d+, \d+)\]', open(os.path.join(HERE, "scripts/coffee_props_shaders.gd"), encoding="utf-8").read())}
FONTS = {"slab": "rockeb.ttf", "rock": "rockb.ttf", "fat": "coopbl.ttf", "hand": "segoeprb.ttf", "ink": "inkfree.ttf", "show": "showg.ttf", "circus": "playbill.ttf", "serif": "georgiab.ttf"}
CREAM, INK = (246, 236, 212), (52, 34, 26)
random.seed(27)


def font(name, size):
    return ImageFont.truetype("C:/Windows/Fonts/" + FONTS[name], int(size * S))


class Tile:
    def __init__(self, name, bg=CREAM):
        self.name = name
        self.w, self.h = SHEET[name][2], SHEET[name][3]
        self.im = Image.new("RGB", (self.w * S, self.h * S), bg)
        self.d = ImageDraw.Draw(self.im)

    def p(self, *xy):
        return [v * S for v in xy]

    def box(self, x0, y0, x1, y1, fill=None, line=None, w=0, r=0):
        self.d.rounded_rectangle(self.p(x0, y0, x1, y1), r * S, fill, line, int(w * S))

    def oval(self, cx, cy, rx, ry, fill=None, line=None, w=0):
        self.d.ellipse(self.p(cx - rx, cy - ry, cx + rx, cy + ry), fill, line, int(w * S))

    def path(self, pts, col, w, closed=False):
        pts = [(x * S, y * S) for x, y in pts] + ([(pts[0][0] * S, pts[0][1] * S)] if closed else [])
        self.d.line(pts, col, int(w * S), "curve")
        for x, y in (pts[0], pts[-1]):
            r = w * S / 2
            self.d.ellipse([x - r, y - r, x + r, y + r], col)

    def poly(self, pts, col):
        self.d.polygon([(x * S, y * S) for x, y in pts], col)

    def text(self, words, cx, cy, size, col, face="slab", fit=None, shadow=None, turn=0.0, gap=0):
        f = font(face, size)
        wide = lambda f: sum(f.getlength(c) + gap * S for c in words) - gap * S if gap else f.getlength(words)
        while fit and wide(f) > fit * S:
            size *= 0.97
            f = font(face, size)
        m = Image.new("L", self.im.size, 0)
        d = ImageDraw.Draw(m)
        x0, y0, x1, y1 = f.getbbox(words)
        y = cy * S - (y0 + y1) / 2
        if gap:
            x = cx * S - wide(f) / 2
            for c in words:
                d.text((x, y), c, 255, f)
                x += f.getlength(c) + gap * S
        else:
            d.text((cx * S - (x0 + x1) / 2, y), words, 255, f)
        if turn:
            m = m.rotate(turn, Image.BICUBIC, center=(cx * S, cy * S))
        if shadow:
            self.im.paste(shadow[0], (int(shadow[1] * S), int(shadow[2] * S)), m)
        self.im.paste(col, (0, 0), m)

    def around(self, words, cx, cy, r, size, col, face="slab", mid=-90.0, step=None, inside=False):   # letters round a circle
        f = font(face, size)
        lens = [f.getlength(c) / S + size * 0.06 for c in words]
        a = -sum(lens) / 2
        for c, l in zip(words, lens):
            th = math.radians(mid) + (a + l / 2) / r * (-1 if inside else 1)
            a += l
            m = Image.new("L", (int(size * 3 * S),) * 2, 0)
            ImageDraw.Draw(m).text((size * 1.5 * S, size * 1.5 * S), c, 255, f, "mm")
            m = m.rotate(-math.degrees(th) - 90 + (180 if inside else 0), Image.BICUBIC)
            self.im.paste(col, (int((cx + math.cos(th) * r - size * 1.5) * S), int((cy + math.sin(th) * r - size * 1.5) * S)), m)

    def worn(self, how=0.05, spots=0.5):   # a printer's grain and a little age
        n = Image.effect_noise((self.im.width // 3, self.im.height // 3), 60).resize(self.im.size, Image.BICUBIC)
        n = n.point(lambda v: int(255 - max(0, 128 - v) * how * 6))
        self.im = ImageChops.multiply(self.im, Image.merge("RGB", (n, n, n)))
        self.d = ImageDraw.Draw(self.im)

    def chalk(self, words, cx, cy, size, col=(238, 236, 226), face="hand", fit=None, turn=0.0):
        t = Image.new("RGB", self.im.size)
        old, self.im = self.im, t
        self.text(words, cx, cy, size, (255, 255, 255), face, fit, None, turn)
        self.im = old
        self.rub(t.convert("L"), col)

    def rub(self, m, col):   # (chalk skips over a board's grain)
        n = Image.effect_noise(self.im.size, 90).filter(ImageFilter.GaussianBlur(0.9)).point(lambda v: 255 if v > 116 else (int(max(0, v - 92) * 10)))
        m = ImageChops.multiply(m.filter(ImageFilter.GaussianBlur(0.8)), n)
        self.im.paste(col, (0, 0), m)
        self.d = ImageDraw.Draw(self.im)

    def chalk_path(self, strokes, col=(238, 236, 226), w=5):
        t = Tile(self.name, (0, 0, 0))
        for s in strokes:
            t.path(s, (255, 255, 255), w)
        self.rub(t.im.convert("L"), col)

    def done(self, sheet):
        x, y, w, h = SHEET[self.name]
        im = self.im.resize((w, h), Image.LANCZOS)
        g = 6   # (its edge drawn on outward, so a far view doesn't mix in its neighbor)
        big = im.resize((w + 2 * g, h + 2 * g))
        sheet.paste(big, (x - g, y - g))
        sheet.paste(im, (x, y))


def arc(cx, cy, rx, ry, a0, a1, n=24):
    return [(cx + math.cos(math.radians(a0 + (a1 - a0) * i / n)) * rx, cy + math.sin(math.radians(a0 + (a1 - a0) * i / n)) * ry) for i in range(n + 1)]


def slate(name):
    t = Tile(name, (43, 49, 48))
    n = Image.effect_noise((t.im.width // 24, t.im.height // 24), 70).resize(t.im.size, Image.BICUBIC).point(lambda v: int(205 + v * 0.38))
    t.im = ImageChops.multiply(t.im, Image.merge("RGB", (n, n, n)))
    t.d = ImageDraw.Draw(t.im)
    smear = Image.new("L", t.im.size, 0)   # (what the last wipe left)
    d = ImageDraw.Draw(smear)
    for i in range(16):
        y = random.uniform(0, t.h) * S
        d.line([(random.uniform(-0.1, 0.4) * t.w * S, y), (random.uniform(0.6, 1.1) * t.w * S, y + random.uniform(-160, 160))], random.randint(10, 26), int(random.uniform(30, 80) * S))
    t.im.paste((190, 196, 190), (0, 0), smear.filter(ImageFilter.GaussianBlur(26)))
    t.d = ImageDraw.Draw(t.im)
    return t


def cup(t, cx, cy, s, col, w, horns):
    k = [arc(cx, cy, 62 * s, 14 * s, 0, 360), [(cx - 62 * s, cy)] + arc(cx, cy + 34 * s, 58 * s, 52 * s, 170, 10)[0:] + [(cx + 62 * s, cy)],
         arc(cx + 66 * s, cy + 30 * s, 24 * s, 22 * s, -100, 110), arc(cx, cy + 92 * s, 92 * s, 12 * s, 0, 360)]
    t.chalk_path(k, col, w)
    eyes = [arc(cx - 20 * s, cy + 40 * s, 9 * s, 9 * s, 0, 180, 8), arc(cx + 20 * s, cy + 40 * s, 9 * s, 9 * s, 0, 180, 8), arc(cx, cy + 52 * s, 15 * s, 11 * s, 20, 160, 8)]
    if horns:
        eyes = [[(cx - 32 * s, cy + 32 * s), (cx - 12 * s, cy + 42 * s)], [(cx + 32 * s, cy + 32 * s), (cx + 12 * s, cy + 42 * s)], arc(cx, cy + 50 * s, 20 * s, 14 * s, 0, 180, 10)]
        for q in (-1, 1):
            t.chalk_path([[(cx + q * 52 * s, cy - 12 * s)] + arc(cx + q * 44 * s, cy - 40 * s, q * 26 * s, 26 * s, 60, -20, 8) + [(cx + q * 56 * s, cy - 78 * s), (cx + q * 36 * s, cy - 44 * s), (cx + q * 24 * s, cy - 14 * s)]], (236, 120, 104), w)
    else:
        t.chalk_path([arc(cx, cy - 62 * s, 50 * s, 13 * s, 0, 360)], (246, 214, 110), w)
    t.chalk_path(eyes, col, w)


def menu_a():
    t = slate("menu_a")
    t.chalk("Today's Brews", 310, 82, 74, (246, 214, 110), fit=560)
    t.chalk_path([[(90, 140), (200, 148), (310, 140), (420, 147), (530, 139)]], w=5)
    for i, (a, b) in enumerate([("Halo Latte", "3"), ("Flat Fright", "3"), ("Devil's Cup", "6.66"), ("Cold Boo", "4"), ("Decaf", "but why?")]):
        y = 212 + i * 86
        t.chalk(a, 180 if i != 4 else 128, y, 52, fit=300)
        t.chalk(b, 500 if i != 4 else 430, y, 52, (240, 168, 150) if i == 2 else (178, 220, 214), fit=230)
        if i != 4:
            t.chalk_path([[(x, y + 18), (x + 4, y + 18)] for x in range(350, 430, 20)], w=4)
    cup(t, 310, 700, 1.25, (238, 236, 226), 6, False)
    t.done(sheet)


def menu_b():
    t = slate("menu_b")
    t.chalk("Shop Rules", 310, 82, 74, (240, 150, 130), fit=560)
    t.chalk_path([[(100, 142), (220, 136), (310, 143), (420, 137), (520, 143)]], w=5)
    for i, a in enumerate(["1. No haunting", "before coffee.", "2. Horns off", "the tables.", "3. Free refills", "until midnight."]):
        t.chalk(a, 310, 208 + i * 68 + (i // 2) * 14, 54, (178, 220, 214) if i % 2 == 0 else (238, 236, 226), fit=520)
    cup(t, 310, 712, 1.15, (238, 236, 226), 6, True)
    t.done(sheet)


def wing(t, cx, cy, s, q, col, w):
    for i in range(3):
        t.path(arc(cx + q * (10 + i * 9) * s, cy + (i * 9 - 8) * s, q * (46 - i * 11) * s, (17 - i * 2) * s, 200, 20), col, w)


def small():
    t = Tile("tips")
    t.box(10, 10, 410, 290, None, (188, 72, 62), 5, 12)
    t.text("TIPS", 210, 98, 118, (188, 72, 62), "fat")
    t.text("saving up for wings", 210, 196, 40, INK, "hand", 370)
    for q in (-1, 1):
        wing(t, 210 + q * 26, 246, 0.9, q, (96, 128, 158), 4)
    t.worn()
    t.done(sheet)

    t = Tile("beans", (203, 172, 118))   # (printed right on the sacking: its ground is the cloth's color)
    b = (70, 38, 26)
    t.oval(210, 210, 192, 192, None, b, 9)
    t.oval(210, 210, 174, 174, None, b, 3)
    t.text("NIGHT SHIFT", 210, 130, 48, b, "slab", 262)
    t.text("ROAST", 210, 290, 56, b, "slab", 220)
    t.oval(210, 212, 56, 40, b)
    t.path([(160, 224), (192, 204), (226, 220), (260, 200)], (203, 172, 118), 7)
    for q in (-1, 1):
        t.poly([(210 + q * 44, 192), (210 + q * 66, 176), (210 + q * 64, 150), (210 + q * 50, 170), (210 + q * 24, 178)], b)
    t.text("DARK AS IT GETS", 210, 340, 22, b, "slab", 170)
    t.worn(0.09)
    t.done(sheet)

    t = Tile("daily", (38, 60, 58))
    t.box(6, 6, 318, 124, None, (214, 178, 96), 4, 10)
    t.text("THE DAILY", 162, 42, 34, (240, 224, 184), "slab", 250)
    t.text("GRIND", 162, 88, 56, (240, 196, 92), "fat")
    t.done(sheet)

    t = Tile("wake", (150, 32, 36))
    t.box(5, 5, 319, 105, None, (238, 208, 132), 4, 12)
    t.text("WAKE THE DEAD", 162, 55, 46, (250, 236, 200), "circus", 290, ((74, 10, 16), 2, 2), gap=2)
    t.done(sheet)

    t = Tile("gauge", (248, 244, 232))   # from asleep to flying
    t.oval(150, 150, 147, 147, (250, 246, 236), (60, 56, 54), 4)
    for i in range(60):
        a0 = 150 + 240 * i / 60
        c = (92, 138, 184) if i < 18 else ((104, 164, 96) if i < 38 else ((232, 168, 60) if i < 50 else (206, 58, 48)))
        t.path(arc(150, 150, 112, 112, a0, a0 + 4.2, 3), c, 15)
    for i in range(11):
        a = math.radians(150 + 24 * i)
        t.path([(150 + math.cos(a) * 92, 150 + math.sin(a) * 92), (150 + math.cos(a) * (76 if i % 5 else 68), 150 + math.sin(a) * (76 if i % 5 else 68))], (52, 48, 46), 4)
    t.text("ASLEEP", 74, 236, 22, (52, 48, 46), "rock", 80)
    t.text("FLYING", 226, 236, 22, (190, 48, 40), "rock", 80)
    t.done(sheet)

    for i, (a, b2, bg, fg, blob) in enumerate([("HOLY", "VANILLA", (250, 238, 200), (120, 84, 30), (240, 206, 110)), ("SIN-", "NAMON", (150, 40, 34), (252, 232, 206), (226, 120, 60)),
            ("HAZEL-", "NOT", (92, 118, 74), (248, 240, 214), (190, 142, 84)), ("CARA-", "HELL", (232, 158, 62), (78, 32, 20), (150, 60, 24))]):
        t = Tile("syrup_%d" % i, bg)
        t.box(6, 6, 174, 244, None, fg, 4, 10)
        t.text(a, 90, 46, 44, fg, "fat", 150)
        t.text(b2, 90, 92, 44, fg, "fat", 150)
        if i == 0:   # a flower with a halo
            for q in range(5):
                an = math.radians(q * 72 - 90)
                t.oval(90 + math.cos(an) * 26, 178 + math.sin(an) * 26, 17, 17, (255, 255, 250), fg, 2)
            t.oval(90, 178, 13, 13, blob, fg, 2)
            t.oval(90, 132, 28, 7, None, (214, 164, 40), 5)
        elif i == 1:   # rolled bark, on fire
            t.poly([(60, 220), (44, 178), (62, 188), (66, 146), (88, 176), (100, 134), (114, 174), (130, 154), (136, 186), (122, 220)], blob)
            t.poly([(74, 220), (72, 194), (90, 200), (102, 172), (112, 204), (112, 220)], (250, 206, 96))
        elif i == 2:   # a nut that isn't one
            t.poly([(56, 170), (124, 170), (116, 206), (90, 228), (64, 206)], blob)
            t.box(50, 148, 130, 174, (120, 78, 44), None, 0, 12)
            t.path([(46, 136), (134, 230)], (206, 58, 48), 10)
            t.oval(90, 184, 52, 50, None, (206, 58, 48), 9)
        else:   # a drip with horns
            t.poly([(90, 128), (120, 182), (60, 182)], blob)
            t.oval(90, 190, 33, 33, blob)
            for q in (-1, 1):
                t.poly([(90 + q * 20, 166), (90 + q * 34, 172), (90 + q * 44, 136)], (120, 26, 22))
                t.oval(90 + q * 12, 186, 4, 6, (255, 240, 210))
            t.path(arc(90, 196, 14, 11, 10, 170, 8), (255, 240, 210), 4)
        t.worn(0.03)
        t.done(sheet)

    t = Tile("last_one")
    t.box(6, 6, 318, 144, None, (96, 128, 158), 4, 10)
    t.text("LAST ONE", 162, 52, 54, (188, 72, 62), "fat", 280)
    t.text("(it always is)", 162, 108, 34, INK, "hand", 260)
    t.worn()
    t.done(sheet)


def burst(t, cx, cy, r0, r1, n, col):
    for i in range(n):
        a, b = 2 * math.pi * i / n, 2 * math.pi * (i + 0.5) / n
        t.poly([(cx + math.cos(a) * r0, cy + math.sin(a) * r0), (cx + math.cos(a) * r1, cy + math.sin(a) * r1), (cx + math.cos(b) * r1, cy + math.sin(b) * r1), (cx + math.cos(b) * r0, cy + math.sin(b) * r0)], col)


def crate(name, big, small_, bg, ray, fg, edge, draw):   # an old fruit crate's label
    t = Tile(name, bg)
    burst(t, 116, 134, 0, 560, 26, ray)
    draw(t, 116, 134)
    t.text(big[0], 344, 70, 62, fg, "fat", 262, (INK, 3, 3))
    t.text(big[1], 344, 134, 62, fg, "fat", 262, (INK, 3, 3))
    t.box(236, 180, 452, 222, edge, None, 0, 8)
    t.text(small_, 344, 201, 28, fg, "slab", 200)
    t.box(7, 7, 489, 241, None, edge, 8, 14)
    t.box(15, 15, 481, 233, None, fg, 2, 9)
    t.worn(0.07)
    t.done(sheet)


def face(t, cx, cy, s, col, mean=False):
    for q in (-1, 1):
        t.oval(cx + q * 17 * s, cy, 5.5 * s, 8 * s, col)
        if mean:
            t.path([(cx + q * 30 * s, cy - 20 * s), (cx + q * 9 * s, cy - 11 * s)], col, 5 * s)
    t.path(arc(cx, cy + 12 * s, 17 * s, 13 * s, 15, 165, 12), col, 5 * s)


def market():
    def orange(t, x, y):
        for q in (-1, 1):   # (wings)
            for i in range(3):
                t.poly([(x + q * 40, y - 6 + i * 14)] + arc(x + q * 70, y - 16 + i * 17, q * (36 - 7 * i), 13, 200, 20, 12), (250, 246, 236))
        t.oval(x, y + 8, 60, 58, (206, 96, 22))
        t.oval(x - 3, y + 5, 56, 54, (242, 142, 34))
        t.oval(x - 20, y - 18, 15, 10, (252, 186, 92))
        t.poly([(x, y - 46), (x + 18, y - 66), (x + 44, y - 62), (x + 24, y - 46)], (84, 138, 62))
        t.oval(x, y - 82, 38, 10, None, (246, 208, 84), 7)
        face(t, x, y + 4, 1.0, INK)

    def pepper(t, x, y):
        t.poly([(x - 70, y + 60), (x - 78, y - 6), (x - 52, y + 14), (x - 46, y - 52), (x - 18, y - 20), (x, y - 96), (x + 22, y - 24), (x + 48, y - 60), (x + 52, y + 12), (x + 78, y - 12), (x + 70, y + 60)], (250, 176, 44))
        t.poly([(x - 50, y - 6)] + arc(x - 28, y - 10, 24, 22, 180, 330, 8) + arc(x + 28, y - 10, 24, 22, 210, 360, 8) + [(x + 46, y + 40), (x + 24, y + 86), (x, y + 74), (x - 24, y + 86), (x - 46, y + 40)], (186, 30, 24))
        t.path([(x, y - 14), (x + 4, y - 34), (x + 20, y - 44)], (84, 138, 62), 11)
        t.oval(x - 30, y + 6, 6, 18, (226, 96, 76))
        face(t, x, y + 26, 1.0, (255, 240, 210), True)

    def corn(t, x, y):
        t.oval(x, y - 6, 39, 84, (214, 150, 30))
        for i in range(-4, 5):
            for j in range(-10, 11):
                px, py = x + i * 9.4, y - 6 + j * 8.2 + (i % 2) * 4
                if ((px - x) / 36) ** 2 + ((py - y + 6) / 80) ** 2 < 0.96:
                    t.oval(px, py, 4.5, 3.9, (252, 214, 84))
        t.oval(x, y - 6, 30, 26, (252, 222, 110))
        for q in (-1, 1):
            t.poly([(x + q * 6, y + 98), (x + q * 58, y + 58), (x + q * 66, y - 6), (x + q * 40, y + 20), (x + q * 18, y + 52)], (92, 146, 60) if q < 0 else (72, 122, 48))
        face(t, x, y - 12, 1.0, INK)

    def eggplant(t, x, y):
        t.oval(x, y + 32, 54, 58, (66, 28, 80))
        t.oval(x + 4, y - 24, 36, 48, (66, 28, 80))
        t.oval(x - 26, y + 18, 8, 26, (150, 104, 168))
        for q in (-1, 1):
            t.poly([(x + 4 + q * 14, y - 60), (x + 4 + q * 34, y - 44), (x + 4 + q * 46, y - 94)], (206, 52, 40))
        t.poly([(x - 28, y - 44), (x - 12, y - 74), (x + 4, y - 60), (x + 20, y - 74), (x + 36, y - 44), (x + 18, y - 50), (x + 4, y - 32), (x - 10, y - 50)], (92, 138, 66))
        t.path([(x + 4, y - 66), (x + 8, y - 92)], (92, 138, 66), 11)
        face(t, x, y + 28, 1.05, (250, 226, 150), True)

    crate("crate_oranges", ("SOUR", "SAINTS"), "ORANGES", (42, 92, 150), (58, 112, 172), (252, 238, 200), (226, 120, 34), orange)
    crate("crate_peppers", ("HOT", "HEADS"), "PEPPERS", (222, 98, 38), (234, 120, 50), (255, 242, 206), (140, 24, 22), pepper)
    crate("crate_corn", ("CORNY", "JOKES"), "SWEET CORN", (44, 104, 74), (56, 122, 88), (255, 236, 170), (212, 146, 36), corn)
    crate("crate_eggplants", ("UNDER-", "WORLD"), "EGGPLANTS", (190, 150, 206), (204, 168, 218), (255, 244, 214), (84, 34, 98), eggplant)

    t = Tile("dial", (246, 242, 230))   # from nothing, clockwise, to too much
    t.oval(150, 150, 146, 146, (248, 245, 235), (62, 58, 54), 4)
    t.path(arc(150, 150, 122, 122, 128, 206, 20), (206, 58, 48), 16)
    for i in range(50):
        a = math.radians(i * 7.2 - 90)
        r = 100 if i % 5 == 0 else 113
        t.path([(150 + math.cos(a) * 131, 150 + math.sin(a) * 131), (150 + math.cos(a) * r, 150 + math.sin(a) * r)], (46, 42, 40), 4 if i % 5 == 0 else 2)
    for i in range(10):
        a = math.radians(i * 36 - 90)
        if i not in (6, 7):
            t.text(str(i), 150 + math.cos(a) * 83, 150 + math.sin(a) * 83, 29, (46, 42, 40), "slab")
    t.text("OOF", 150 + math.cos(math.radians(152)) * 78, 150 + math.sin(math.radians(152)) * 78, 31, (196, 44, 36), "fat")
    t.text("HONEST", 158, 108, 19, (46, 92, 70), "rock", 78)
    t.text("WEIGHT", 158, 190, 19, (46, 92, 70), "rock", 78)
    t.done(sheet)

    t = Tile("plaid", (150, 40, 44))   # nobody's tartan
    band = [(0, 44, (150, 40, 44)), (44, 62, (32, 52, 76)), (62, 68, (236, 222, 190)), (68, 86, (32, 52, 76)), (86, 128, (150, 40, 44))]
    a = Image.new("RGB", t.im.size)
    b2 = Image.new("RGB", t.im.size)
    for im, up in ((a, True), (b2, False)):
        d = ImageDraw.Draw(im)
        for k in range(2):
            for x0, x1, c in band:
                q = [(x0 + k * 128) * S, 0, (x1 + k * 128) * S, 256 * S]
                d.rectangle(q if up else [q[1], q[0], q[3], q[2]], c)
    m = Image.new("L", t.im.size)   # (over and under, slantwise)
    px = m.load()
    for y in range(m.height):
        for x in range(m.width):
            px[x, y] = 255 if (x + y) // 3 % 4 < 2 else 0
    t.im = Image.composite(a, b2, m)
    t.done(sheet)

    t = Tile("holey", (246, 224, 150))
    t.oval(120, 120, 117, 117, (250, 238, 200), (150, 40, 34), 7)
    t.oval(120, 120, 84, 84, None, (150, 40, 34), 3)
    t.around("HOLEY CHEESE", 120, 120, 98, 26, (150, 40, 34), "slab")
    t.around("SINCE ALWAYS", 120, 120, 98, 18, (150, 40, 34), "slab", 90.0, inside=True)
    t.poly([(62, 146), (178, 146), (178, 118), (142, 92), (62, 118)], (240, 180, 54))
    t.poly([(62, 118), (178, 118), (142, 92)], (252, 210, 100))
    for x, y, r in ((84, 134, 8), (118, 130, 6), (150, 136, 9), (104, 141, 4)):
        t.oval(x, y, r, r * 0.8, (186, 118, 28))
    t.oval(122, 76, 32, 8, None, (222, 168, 40), 6)
    t.worn(0.04)
    t.done(sheet)

    t = Tile("fresh", (246, 242, 230))
    t.box(6, 6, 258, 144, None, (40, 92, 140), 5, 10)
    t.text("FRESH-ISH", 132, 54, 50, (40, 92, 140), "fat", 232)
    t.text("ask the cat", 132, 108, 32, (188, 60, 50), "hand", 220)
    t.worn(0.04)
    t.done(sheet)

    t = Tile("sunny")
    t.box(5, 5, 205, 145, None, (92, 118, 60), 4, 10)
    burst(t, 105, 52, 26, 42, 12, (232, 158, 40))
    t.oval(105, 52, 24, 24, (246, 190, 60))
    face(t, 105, 48, 0.62, INK)
    t.text("NO SHADE", 105, 116, 34, (92, 70, 30), "fat", 180)
    t.worn(0.05)
    t.done(sheet)

    for i, (w, c, n) in enumerate([("HOT", (206, 130, 20), 1), ("HOTTER", (196, 74, 24), 2), ("OOPS", (156, 26, 22), 3)]):
        t = Tile("spice_%d" % i)
        t.box(5, 5, 211, 115, None, c, 4, 8)
        t.text(w, 108, 40, 46, c, "fat", 184)
        for k in range(n):   # (little flames)
            x = 108 + (k - (n - 1) / 2) * 34
            t.poly([(x - 12, 100), (x - 13, 84), (x - 6, 88), (x + 1, 68), (x + 8, 86), (x + 13, 80), (x + 11, 100)], c)
        t.worn(0.06)
        t.done(sheet)

    t = Tile("souls", (112, 74, 38))
    t.box(4, 4, 296, 66, None, (232, 196, 120), 3, 8)
    t.text("CASH OR SOULS", 150, 35, 36, (246, 220, 160), "slab", 262, ((56, 34, 16), 2, 2))
    t.done(sheet)

    t = Tile("no_sale", (238, 232, 214))
    t.box(5, 5, 195, 115, None, INK, 3, 4)
    t.text("NO", 100, 34, 40, INK, "slab")
    t.text("REFUNDS", 100, 82, 40, INK, "slab", 170)
    t.done(sheet)

    t = Tile("maker", (28, 66, 62))
    t.box(5, 5, 327, 85, None, (226, 188, 104), 3, 10)
    t.text("SOULS & SONS", 166, 34, 38, (240, 212, 140), "slab", 296)
    t.text("honest since never", 166, 66, 22, (240, 226, 190), "hand", 250)
    t.done(sheet)

    t = Tile("price", (246, 240, 224))
    t.box(5, 5, 195, 115, None, (190, 40, 34), 3, 4)
    t.text("6.66", 100, 60, 82, (190, 40, 34), "slab", 174)
    t.done(sheet)


sheet = Image.new("RGB", (2048, 2048), CREAM)
menu_a()
menu_b()
small()
market()
out = os.path.join(HERE, "assets/textures/shop/print.png")
sheet.save(out, optimize=True)
print(out, os.path.getsize(out) // 1024, "KB")
