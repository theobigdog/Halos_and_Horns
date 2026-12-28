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


sheet = Image.new("RGB", (2048, 2048), CREAM)
menu_a()
menu_b()
small()
out = os.path.join(HERE, "assets/textures/shop/print.png")
sheet.save(out, optimize=True)
print(out, os.path.getsize(out) // 1024, "KB")
