# The Truce Hall on the realm map: an islet between the lands, half snow and half burnt rock, with the hall of Box 27 on it. Writes
# assets/realms/hall.webp and cards/truce_hall_1.webp, and its place, tag, crop and outline into realms.json ("hall"; the rest of the
# file stays as it is). No image model: the house is cut out of the picture of it at noon, everything else is worked out here.
#   python tools/realm_hall.py            (needs numpy, scipy and Pillow)
#   python tools/realm_hall.py --try DIR  only writes the picture to DIR, over the sea and see-through
# The islet is a height field seen from above at a slant. One unit is one of the realm map's drawing (1600 x 900), (0, 0) the hall's middle.
import json, os, sys
import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter
from scipy import ndimage

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
AT = (828.0, 271.0)                                # where the middle stands on the realm map
TAG = (828.0, 349.0)                               # the top of its name
X0, Y0, X1, Y1 = -150.0, -116.0, 150.0, 106.0      # what the picture shows
OUT = (1000, 740)
FINE = 2                                           # drawn this much bigger, then made smaller
P = OUT[0] / (X1 - X0) * FINE                      # dots a unit
W, H = OUT[0] * FINE, OUT[1] * FINE
rng = np.random.default_rng(27)


def noise(shape, cell, seed):
    r = np.random.default_rng(seed)
    n = [int(np.ceil(s / c)) + 4 for s, c in zip(shape, cell if isinstance(cell, tuple) else (cell, cell))]
    big = ndimage.zoom(r.random(n), [cell[0], cell[1]] if isinstance(cell, tuple) else cell, order=3)
    return big[:shape[0], :shape[1]] * 2.0 - 1.0


def clouds(shape, cell, seed, steps=4):
    out, a, whole = np.zeros(shape), 1.0, 0.0
    for i in range(steps):
        c = max(cell / 2 ** i, 2)
        out += a * noise(shape, c, seed + i)
        whole += a
        a *= 0.5
    return out / whole


def ease(a, b, x):
    t = np.clip((x - a) / (b - a), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def mix(a, b, t):
    return a + (b - a) * (t[..., None] if np.ndim(t) else t)


def rgb(h):
    return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], float) / 255.0


# ---------------------------------------------------------------- the islet

G = 5.0                                            # grid lines a unit
SLANT, UP = 0.44, 0.90                             # how a step back and a step up look on the picture
MID = 19.0                                         # the middle of its top on the picture
HIGH = 27.0                                        # the cliff
gx = np.arange(-120, 120, 1 / G)
gy = np.arange(-95, 95, 1 / G)
X, Y = np.meshgrid(gx, gy)


def islet():
    turn = np.arctan2(Y / 0.70, X)
    far = np.hypot(X, Y / 0.70)
    edge = np.interp(turn, np.linspace(-np.pi, np.pi, 721), rim(np.linspace(-np.pi, np.pi, 721)))
    deep = (edge - far) * 0.85                     # how far inside the edge
    ragged = clouds(X.shape, 26, 5) * 2.4
    # snow to the left, rock to the right, and the snow blows over in tongues
    rock = ease(-7.0, 7.0, X - 20.0 + clouds(X.shape, 70, 40, 5) * 34.0 + Y * 0.16)
    ribs = noise(X.shape, (9, 9), 77) * 1.3 + ragged * 0.6
    cliff = ease(-5.0, 1.2, deep + ribs)
    soft = clouds(X.shape, 60, 11, 3) * 2.2 - 2.6 * ease(9.0, 0.0, deep)         # (round at the edge, as snow is)
    rough = clouds(X.shape, 46, 21, 4) * 7.0 + np.abs(clouds(X.shape, 40, 31, 2)) * 4.0 - 2.0
    # cracks between the plates of the rock
    pts = np.stack([rng.uniform(-10, 115, 34), rng.uniform(-75, 75, 34)], 1)
    q = np.stack([X + noise(X.shape, 22, 61) * 3.0, Y + noise(X.shape, 22, 62) * 3.0], -1)
    d = np.sort(np.stack([np.hypot(q[..., 0] - p[0], q[..., 1] - p[1]) for p in pts], -1), -1)[..., :2]
    crack = ease(1.9, 0.3, d[..., 1] - d[..., 0]) * ease(0.6, 1.0, rock) * ease(28.0, 46.0, X + clouds(X.shape, 50, 71) * 30.0) * ease(-0.45, 0.0, clouds(X.shape, 90, 171, 2))
    z = HIGH * cliff + ease(0.4, 1.0, cliff) * ((1 - rock) * soft + rock * rough - crack * 3.0)
    # (the house stands on level ground)
    yard = ease(1.25, 0.75, np.hypot((X + 2.0) / 74.0, (Y + 8.0) / 34.0))
    z = np.where(cliff > 0.9, z + (HIGH - 0.4 - z) * yard * 0.8, z)
    return z, rock, crack, cliff, deep


def rim(t):
    r = 85.5 + 3.0 * np.sin(3 * t + 0.6) + 2.6 * np.sin(5 * t + 2.0) + 1.5 * np.sin(9 * t + 1.0) + 1.1 * np.sin(14 * t)
    return r + 1.6 * np.sin(23 * t + 0.4) * (np.cos(t) > 0)


def see(z):
    # for every dot of the picture: the grid line (from the front) it shows
    across = (np.arange(W) + 0.5) / P + X0
    col = np.clip((across - gx[0]) * G, 0, len(gx) - 1.001)
    c0 = col.astype(int)
    f = (col - c0)[None, :]
    zz = z[:, c0] * (1 - f) + z[:, c0 + 1] * f
    sy = MID + gy[:, None] * SLANT - (zz - HIGH) * UP
    low = np.minimum.accumulate(sy[::-1], 0)       # front to back: what stands in front hides the rest
    down = (np.arange(H) + 0.5) / P + Y0
    row = np.empty((H, W))
    for i in range(W):
        m = low[:, i]
        n = np.searchsorted(-m, -down, side="left")
        n = np.clip(n, 1, len(m) - 1)
        a, b = m[n - 1], m[n]
        t = np.where(a > b, (a - down) / np.where(a > b, a - b, 1), 0.0)
        row[:, i] = np.where(down > m[0], np.nan, len(gy) - 1 - (n - 1 + np.clip(t, 0, 1)))
        row[down < m[-1], i] = np.nan
    return row, np.broadcast_to(col, row.shape)


def draw_islet():
    z, rock, crack, cliff, deep = islet()
    zs = ndimage.gaussian_filter(z, 1.2)
    dy, dx = np.gradient(zs, 1 / G)
    n = np.stack([-dx, -dy, np.ones_like(z)], -1)
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    sun = np.array([-0.62, 0.30, 0.86])
    sun /= np.linalg.norm(sun)
    lit = np.clip(n @ sun, 0, 1)
    hollow = np.clip((zs - ndimage.gaussian_filter(z, 9)) * 0.16, -0.5, 0.35)
    # the shadow of the ground itself, toward the light
    shade = np.zeros_like(z)
    for s in np.linspace(1.0, 26.0, 26):
        up = np.roll(zs, (int(-sun[1] * s * G), int(-sun[0] * s * G)), (0, 1))
        shade = np.maximum(shade, ease(0.3, 2.2, up - zs - sun[2] * s * 1.0))
    light = np.clip(0.30 + 0.92 * lit * (1 - 0.75 * shade) + hollow, 0, 1.25)

    snow = mix(rgb("8d9fd0"), rgb("ffffff"), np.clip((light - 0.42) / 0.58, 0, 1))
    grit = clouds(z.shape, 12, 91, 3)
    up = np.clip(z / HIGH, 0, 1)
    jag = ndimage.map_coordinates(clouds((400, 1300), 70, 301, 4), [up * 150 + 60, (X + 120) * G], order=1)
    rock = np.where(cliff < 0.97, np.minimum(ease(-3.0, 3.0, X - 25.0 + jag * 34.0 * ease(-12, 14, X) - up * 7.0), ease(0.0, 0.3, rock + (1 - up) * 2)), rock)
    stone = mix(rgb("2a1a22"), rgb("b27f73"), np.clip(light * 0.98 - 0.16 + grit * 0.10, 0, 1) ** 1.25)
    top = mix(snow, stone, rock)
    # the cliffs: pale and ribbed below the snow, dark with a glow at the foot below the rock
    tall = np.clip(z / HIGH, 0, 1)
    ribs = noise(z.shape, 14, 77) * 0.5 + noise(z.shape, 6, 78) * 0.25
    pale = mix(rgb("8c9bc4"), rgb("eceaf0"), np.clip(0.30 + 0.62 * lit + ribs * 0.42 + 0.20 * tall, 0, 1))
    pale = mix(pale, rgb("6f9ac6"), 0.55 * ease(0.42, 0.0, tall))
    dark = mix(rgb("1b151b"), rgb("5d4a50"), np.clip(0.10 + 0.55 * lit + ribs * 0.40 + 0.15 * tall, 0, 1))
    dark = mix(dark, rgb("ff7a2c"), 0.85 * ease(0.40, 0.0, tall + ribs * 0.10))
    wall = mix(pale, dark, rock)
    steep = ease(0.80, 0.55, n[..., 2]) * ease(0.96, 0.86, tall)
    color = mix(top, wall, steep)
    # lava in the cracks, and running over the edge
    hot = np.clip(crack, 0, 1)
    color = mix(color, rgb("f2581a"), ease(0.10, 0.50, hot) * 0.95)
    color = mix(color, rgb("ffb040"), ease(0.66, 1.0, hot) * 0.9)
    warm = ndimage.gaussian_filter(hot, 9)
    color = color + warm[..., None] * np.array([0.55, 0.17, 0.02]) * rock[..., None]
    row, col = see(z)
    there = ~np.isnan(row)
    r = np.where(there, row, 0)
    pic = np.stack([ndimage.map_coordinates(color[..., i], [r, col], order=1) for i in range(3)], -1)
    height = ndimage.map_coordinates(z, [r, col], order=1)
    rocky = ndimage.map_coordinates(rock, [r, col], order=1)
    a = ease(0.5, 1.6, height) * there
    return np.clip(pic, 0, 1), a, rocky


# ---------------------------------------------------------------- the house

S = 0.0725                                         # units a dot of the photograph
HX, HY = -87.5, -78.0                              # where its corner lies
Q = 2                                              # (its own drawing is this much finer than the picture)
T = S * P                                          # photograph -> picture


def shape(points, size, blur=0.0, over=2):
    m = Image.new("L", (size[0] * over, size[1] * over), 0)
    ImageDraw.Draw(m).polygon([(x * over, y * over) for x, y in points], fill=255)
    m = m.resize(size, Image.LANCZOS)
    return m.filter(ImageFilter.GaussianBlur(blur)) if blur else m


# (traced on the photograph, a hair inside its edges)
ROOF = [(952, 419), (1010, 432), (1072, 441), (1086, 437), (1180, 458), (1330, 491), (1450, 517), (1556, 547), (1650, 592), (1760, 655), (1880, 722), (1990, 777), (2076, 818), (2080, 824), (2040, 820), (1960, 803),
        (1860, 783), (1700, 748), (1560, 719), (1440, 693), (1346, 672), (1334, 668), (1230, 598), (1120, 522), (1040, 470)]
WALLS = [(948, 424), (1334, 668), (1346, 676), (1560, 726), (1860, 790), (2010, 817), (1996, 850), (1994, 1275), (1960, 1300), (1200, 1290), (380, 1190), (376, 886), (330, 886), (420, 850), (700, 780), (714, 722), (820, 566)]
LEFT_SNOW = [(709, 722), (740, 672), (808, 590), (812, 594), (752, 676), (720, 724)]
PORCH = [(318, 884), (320, 866), (345, 847), (420, 822), (520, 790), (620, 757), (700, 733), (770, 727), (860, 726), (915, 736), (955, 750), (977, 768), (978, 780), (900, 795), (800, 822), (700, 836), (600, 836), (480, 850), (380, 872), (330, 884)]
WINDOWS = [(397, 872, 492, 1072), (500, 868, 590, 1072), (609, 864, 706, 1072), (985, 904, 1097, 1032), (1147, 898, 1252, 1034), (1480, 928, 1552, 1100), (1682, 953, 1736, 1110), (1836, 974, 1921, 1122), (987, 590, 1052, 676)]
YARD = [(300, 1200), (372, 1172), (440, 1185), (540, 1158), (640, 1165), (820, 1125), (1040, 1112), (1100, 1160), (1140, 1212), (1250, 1180), (1330, 1130), (1400, 1090), (1550, 1102), (1700, 1146), (1860, 1186), (1950, 1222), (2003, 1282),
        (1998, 1300), (1982, 1385), (1900, 1384), (1700, 1382), (1500, 1352), (1250, 1335), (900, 1330), (600, 1300), (300, 1250)]


def house():
    noon = Image.open(os.path.join(ROOT, "assets/box27/hnoon.jpg")).convert("RGB")
    night = Image.open(os.path.join(ROOT, "assets/box27/hnight.jpg")).convert("RGB")
    size = noon.size
    a = np.asarray(noon, float) / 255.0
    b = np.asarray(night, float) / 255.0
    grey = a.mean(-1)
    m = {k: np.asarray(shape(p, size, 1.2), float) / 255.0 for k, p in {"roof": ROOF, "walls": WALLS, "left": LEFT_SNOW, "porch": PORCH, "yard": YARD}.items()}
    win = Image.new("L", size, 0)
    for w in WINDOWS:
        ImageDraw.Draw(win).rectangle(w, fill=255)
    win = np.asarray(win.filter(ImageFilter.GaussianBlur(2)), float) / 255.0

    # boards: as warm as the cabins on the other islands, and light enough to be seen
    g = np.clip(grey, 0, 1)
    boards = mix(rgb("28130f"), rgb("a05a34"), np.clip((g - 0.045) / 0.22, 0, 1))
    wood = mix(boards, np.clip(a ** 0.70, 0, 1), 0.30)
    yy, xx = np.mgrid[0:size[1], 0:size[0]]
    porch = np.interp(xx, [320, 420, 700, 978], [880, 855, 836, 780])
    eaves = np.where((xx < 978) & (yy > porch), porch, np.interp(xx, [708, 945, 1335, 1560, 2080], [725, 440, 676, 726, 822]))
    wood = wood * (0.62 + 0.46 * ease(0, 210, yy - eaves))[..., None] * np.where(xx > 1340, 0.86, 1.12)[..., None]
    # what is white on it is snow (window frames too)
    white = ease(0.42, 0.66, g)
    snowy = mix(rgb("8fa2d6"), rgb("ffffff"), np.clip((a[..., 0] - 0.40) / 0.52, 0, 1))
    pic = mix(wood, snowy, white)
    stone = mix(rgb("2a1c1c"), rgb("b29a8a"), np.clip((g - 0.06) / 0.40, 0, 1))
    pic = mix(pic, mix(stone, rgb("ffffff"), white), ease(1190, 1215, yy) * ease(1190, 1230, xx) * m["yard"] * (1 - m["roof"]))
    pic = mix(pic, mix(pic, rgb("f6f8ff"), 0.75), m["yard"] * ease(0.44, 0.6, g))
    # the roof was blue from the sky: white at the eaves, a cool shade up at the ridge
    down = np.interp(xx, [950, 1335, 1560, 2080], [640, 690, 730, 830])
    ridge = np.interp(xx, [950, 1335, 1556, 2080], [415, 490, 546, 818])
    t = np.clip((yy - ridge) / np.maximum(down - ridge, 1), 0, 1)
    fall = mix(rgb("c3cdec"), rgb("ffffff"), ease(-0.1, 0.62, t + noise((size[1], size[0]), 90, 8) * 0.10))
    fall = mix(fall, rgb("b9c4e6"), 0.55 * ease(0.86, 1.0, t))
    pic = mix(pic, fall, m["roof"] * ease(0.35, 0.6, g))
    # light in every window
    glow = np.clip(np.maximum(a * np.array([1.75, 1.35, 0.85]), b * np.array([1.1, 1.05, 0.95])), 0, 1)
    glow = np.clip(glow * 0.72 + rgb("ffb43c") * 0.40, 0, 1)
    pic = mix(pic, glow, win)
    alpha = np.maximum.reduce(list(m.values()))
    # the yard's snow runs out into the islet's
    foot = ease(1345, 1230, yy + noise((size[1], size[0]), 60, 9) * 26) * ease(300, 420, xx)
    stones = ease(1185, 1215, xx) * ease(1400, 1384, yy) * ease(1205, 1225, yy) * (1 - white * ease(1290, 1310, yy))
    only_yard = (alpha - np.maximum.reduce([m["walls"], m["porch"], m["roof"], m["left"]])).clip(0, 1)
    alpha = alpha - only_yard * (1 - np.maximum(foot, stones))
    firm = np.maximum.reduce([m["walls"], m["porch"], m["roof"], m["left"], only_yard * stones])
    return pic, alpha, win, firm


def put(pic, alpha, at, scale):
    # a picture of the photograph's size, laid onto the islet's
    size = (W, H)
    k = 1.0 / scale
    m = (k, 0, -at[0] * k, 0, k, -at[1] * k)
    blur = max(0.0, k * 0.36)
    out = []
    pre = np.dstack([pic * alpha[..., None], alpha])
    for i in range(4):
        c = ndimage.gaussian_filter(pre[..., i], blur)
        out.append(np.asarray(Image.fromarray(c.astype(np.float32)).transform(size, Image.AFFINE, m, Image.BICUBIC)))
    a = np.clip(out[3], 0, 1)
    return np.dstack([np.clip(out[i] / np.maximum(a, 1e-4), 0, 1) for i in range(3)]), a


# ---------------------------------------------------------------- the bell loft, the trees

class Pen:
    # draws in units onto a see-through picture of the islet's size
    def __init__(self):
        self.k = 2
        self.im = Image.new("RGBA", (W * self.k, H * self.k), (0, 0, 0, 0))
        self.d = ImageDraw.Draw(self.im)

    def to(self, p):
        return [((x - X0) * P * self.k, (y - Y0) * P * self.k) for x, y in p]

    def poly(self, p, c):
        self.d.polygon(self.to(p), fill=self.color(c))

    def line(self, p, c, wide):
        self.d.line(self.to(p), fill=self.color(c), width=max(1, round(wide * P * self.k)), joint="curve")

    def shaded(self, p, c0, c1, a, b):
        # from c0 at `a` to c1 at `b`
        q = self.to(p)
        x0, y0 = int(min(x for x, _ in q)) - 1, int(min(y for _, y in q)) - 1
        x1, y1 = int(max(x for x, _ in q)) + 2, int(max(y for _, y in q)) + 2
        m = Image.new("L", (x1 - x0, y1 - y0), 0)
        ImageDraw.Draw(m).polygon([(x - x0, y - y0) for x, y in q], fill=255)
        yy, xx = np.mgrid[y0:y1, x0:x1]
        (ax, ay), (bx, by) = self.to([a, b])
        t = np.clip(((xx - ax) * (bx - ax) + (yy - ay) * (by - ay)) / ((bx - ax) ** 2 + (by - ay) ** 2), 0, 1)
        c = (mix(rgb(c0), rgb(c1), t) * 255).astype(np.uint8)
        self.im.paste(Image.fromarray(c, "RGB"), (x0, y0), m)

    @staticmethod
    def color(c):
        return tuple(int(v * 255) for v in rgb(c)) + (255,)

    def done(self):
        im = np.asarray(self.im, float) / 255.0
        im = np.dstack([im[..., :3] * im[..., 3:], im[..., 3]])
        k = self.k
        im = im.reshape(H, k, W, k, 4).mean((1, 3))
        a = im[..., 3]
        return np.clip(im[..., :3] / np.maximum(a[..., None], 1e-4), 0, 1), a


def arch(x, y, w, h, lean=0.0, n=14):
    # an opening: straight sides and a round top. lean: how much lower its right side stands
    r = w * 0.5
    pts = [(x - r, y), (x - r, y - h + r)]
    pts += [(x - r * np.cos(np.pi * i / n), y - h + r - r * 1.05 * np.sin(np.pi * i / n)) for i in range(1, n)]
    pts += [(x + r, y - h + r), (x + r, y)]
    return [(px, py + (px - x) * lean) for px, py in pts]


def loft(pen):
    # On the ridge. Two of its sides can be seen, each with an open arch, and one looks right through: nobody and nothing in it.
    def at(x, y):
        return HX + x * S, HY + y * S
    L, C, R = at(862, 0)[0], at(1012, 0)[0], at(1102, 0)[0]
    foot = at(0, 402)[1]
    top = foot - 15.6
    fl, fr = 0.0, -1.0                             # (how much higher the ends stand than the corner in front)
    front = [(L, foot + 14.0), (C, foot + 14.0), (C, top), (L, top + 0.3)]
    side = [(C, foot + 14.0), (R, foot + 14.0), (R, top + fr), (C, top)]
    pen.shaded(front, "a86a42", "6d3f2a", (L, top), (C, foot))
    pen.shaded(side, "5c3426", "3a2019", (C, top), (R, foot))
    for i in range(1, 6):
        x = L + (C - L) * i / 6
        pen.line([(x, top), (x, foot + 3)], "5a3324", 0.16)
    # the openings: a pale frame, the dark inside, and the light from the far side
    f = arch((L + C) / 2, foot - 1.0, 8.4, 12.4)
    pen.poly(f, "f1e2c4")
    f = arch((L + C) / 2, foot - 1.0, 6.7, 11.4)
    pen.shaded(f, "140c14", "3a2620", (0, foot - 12), (0, foot))
    pen.d.polygon(pen.to(arch((L + C) / 2 + 0.9, foot - 1.0, 4.9, 9.9)), fill=(0, 0, 0, 0))
    f = arch((C + R) / 2, foot - 1.6, 4.9, 11.6, -0.1)
    pen.poly(f, "c9b08c")
    f = arch((C + R) / 2 + 0.1, foot - 1.6, 3.7, 10.8, -0.1)
    pen.shaded(f, "08050c", "1d131f", (0, foot - 12), (0, foot))
    # snow on the sills and at the foot
    pen.poly([(L - 0.3, foot + 0.6), (L + 1.5, foot - 0.7), ((L + C) / 2, foot - 1.5), (C - 0.6, foot - 0.7), (C + 0.6, foot - 0.8), ((C + R) / 2, foot - 2.1), (R + 0.3, foot - 1.6), (R + 0.3, foot + 2.0), (L - 0.3, foot + 2.0)], "f4f7ff")
    # the cap: a bell of a roof, as on the photograph
    e = 2.6
    eave = top + 1.0
    peak = (at(972, 0)[0], top - 15.5)
    def cap(k, dx=0.0):
        return peak[0] + (k - peak[0]) + dx
    left = [(L - e, eave + 0.5), (L + 0.6, top - 3.2), (L + 2.6, top - 8.0), (L + 4.4, top - 12.0), (peak[0] - 1.5, peak[1])]
    right = [(peak[0] + 1.6, peak[1]), (R - 4.4, top - 12.0), (R - 2.6, top - 8.2), (R - 0.6, top - 3.6), (R + e, eave - 0.8)]
    mid = (C + 0.4, eave + 0.7)
    pen.shaded(left + [(peak[0] + 0.6, peak[1]), (C - 1.0, top - 8.0), mid], "8fa0c0", "46506c", (L, top - 10), (C, eave))
    pen.shaded([(peak[0] + 0.6, peak[1])] + right + [mid, (C - 1.0, top - 8.0)], "434a64", "272c40", (C, top - 10), (R, eave))
    # snow on it
    pen.shaded([(peak[0] - 1.6, peak[1] - 0.3), (peak[0] + 1.7, peak[1] - 0.3), (R - 4.0, top - 12.2), (R - 3.6, top - 10.0), (R - 5.4, top - 10.9), (C - 0.6, top - 9.4), (C - 2.6, top - 7.2), (C - 5.0, top - 9.0), (L + 3.2, top - 7.4), (L + 3.8, top - 11.6)],
               "ffffff", "d3dcf4", (L + 4, peak[1]), (R - 2, top - 9))
    pen.line([left[0], (L + 5, eave + 0.7), mid, right[-1]], "f7f9ff", 0.75)
    # and the balls on top
    x, y = peak
    pen.line([(x, y + 0.4), (x, y - 9.6)], "8a5a24", 0.5)
    for dy, r in [(-1.9, 1.5), (-4.6, 1.25), (-7.0, 0.95), (-9.0, 0.55)]:
        ring = [(x + r * 1.15 * np.cos(t), y + dy + r * np.sin(t)) for t in np.linspace(0, 2 * np.pi, 20)]
        pen.shaded(ring, "ffdf8a", "8f5a1e", (x - r, y + dy - r), (x + r, y + dy + r))


def fir(pen, x, y, high):
    # like the ones on Snowed In's island: green rings with snow on them
    w = high * 0.29
    pen.line([(x, y - high * 0.1), (x, y + high * 0.03)], "5a3a28", high * 0.07)
    n = 4
    for i in range(n):
        r = w * (1.0 - i / n * 0.86)
        low = y - high * (0.06 + 0.235 * i)
        up = low - high * 0.33
        p = [(x - r, low)] + [(x - r + 2 * r * j / 8, low + (0.055 if j % 2 else 0.0) * high * (1 - i * 0.18)) for j in range(9)] + [(x + r * 0.20, up), (x - r * 0.20, up)]
        pen.shaded(p, "3f9e8c", "155349", (x - r, up), (x + r, low))
        if i > 0 or True:
            q = [(x - r * 0.62, low - high * 0.115)] + [(x - r * 0.62 + 1.24 * r * j / 6, low - high * (0.115 if j % 2 else 0.072)) for j in range(7)] + [(x + r * 0.18, up - 0.02 * high), (x - r * 0.18, up - 0.02 * high)]
            pen.shaded(q, "ffffff", "c3d2f0", (x - r * 0.5, up), (x + r * 0.6, low))


def thorn(pen, x, y, high, c="b3203a"):
    # the red drops that grow on hell's rocks
    w = high * 0.27
    t = np.linspace(0, 1, 24)
    prof = np.where(t < 0.68, (t / 0.68) ** 1.25, np.sqrt(np.clip(1 - ((t - 0.68) / 0.32) ** 2, 0, 1)))
    left = [(x - w * a, y - high + high * b) for a, b in zip(prof, t)]
    right = [(x + w * a, y - high + high * b) for a, b in zip(prof, t)][::-1]
    pen.shaded(left + right, "f0607a" if c != "d8481e" else "ff9a50", c, (x - w, y - high * 0.6), (x + w * 0.1, y - high * 0.4))
    pen.shaded([(x + (px - x) * 0.30, py) for px, py in left[::-1]][::-1] + right, c, "4a0a1a", (x - w * 0.2, y), (x + w, y))


# ---------------------------------------------------------------- all of it together

def over(base, top):
    (c0, a0), (c1, a1) = base, top
    a = a1 + a0 * (1 - a1)
    c = (c1 * a1[..., None] + c0 * (a0 * (1 - a1))[..., None]) / np.maximum(a, 1e-5)[..., None]
    return c, a


def rim_of(a, wide, dark, strong):
    grown = ndimage.gaussian_filter(ndimage.grey_dilation(a, size=(wide, wide)), wide * 0.18)
    return np.broadcast_to(rgb(dark), a.shape + (3,)), grown * strong


def make():
    yy, xx = np.mgrid[0:H, 0:W]
    ux, uy = (xx + 0.5) / P + X0, (yy + 0.5) / P + Y0
    ground, solid, rocky = draw_islet()

    # shadows on the ground, down to the right
    pic, alpha, win, firm = house()
    where = ((HX - X0) * P, (HY - Y0) * P)
    hp, ha = put(pic, alpha, where, T)
    hf = put(pic, firm, where, T)[1]
    trees_back, trees_front = Pen(), Pen()
    for x, y, h in [(-73, 8, 27), (-62, 1, 34)]:
        fir(trees_back, x, y, h)
    for x, y, h in [(-75, 21, 21), (-66, 28, 15)]:
        fir(trees_front, x, y, h)
    for x, y, h, c in [(70, 13, 15, "b3203a"), (63, 7, 11, "8f1836"), (77, 21, 10, "d8481e"), (60, 35, 9.5, "b3203a"), (52, 39, 7, "8f1836")]:
        thorn(trees_front if y > 9 else trees_back, x, y, h, c)
    tower = Pen()
    loft(tower)
    tb, tf, tw = trees_back.done(), trees_front.done(), tower.done()

    dim = np.zeros((H, W))
    for a, dx, dy, low in [(ha, 13, 4.5, 14), (tb[1], 6, 2.0, 6), (tf[1], 5, 1.8, 26)]:
        flat = ndimage.shift(a, (dy * P, dx * P), order=1)
        dim = np.maximum(dim, ndimage.gaussian_filter(flat, 1.1 * P) * ease(low - 8, low + 2, uy))
    ground = mix(ground, ground * np.array([0.60, 0.64, 0.86]), np.clip(dim, 0, 1) * 0.8)
    near = ndimage.gaussian_filter(np.maximum(ha, 0), 2.4 * P) * ease(10, 26, uy)
    ground = mix(ground, ground * np.array([0.78, 0.80, 0.93]), near * 0.35)

    # round it: shallow water to the left with ripples, embers' light on it to the right
    line = solid > 0.5
    dist = ndimage.distance_transform_edt(~line) / P
    body = ease(0, 0.62, ndimage.gaussian_filter(np.where(line, 1.0, 0.0), 9.0 * P))
    wob = clouds((H, W), 150, 201, 4)
    side = ease(8, 44, ux + wob * 16)
    shallow = np.clip(body * (1.15 + wob * 0.35), 0, 1) * ease(-30, 16, uy)
    water = mix(mix(rgb("1479b4"), rgb("63d6ea"), np.clip(body * 1.15 - 0.1, 0, 1)), mix(rgb("a8330f"), rgb("ffa23c"), np.clip(body * 1.2 - 0.05, 0, 1)), side)
    out = (water, np.clip(shallow * mix(np.array([0.86]), np.array([0.74]), side)[..., 0], 0, 1))
    wave = noise((H, W), (70, 130), 230) * 2.6 + noise((H, W), (30, 60), 231) * 0.9
    lines = np.zeros((H, W))
    for d, wide, much in [(1.1, 0.75, 0.95), (4.6, 0.42, 0.72), (8.6, 0.32, 0.45)]:
        gap = ease(-0.25, 0.25, noise((H, W), (60, 90), 240 + int(d * 10)) + (0.7 if d < 2 else 0.05))
        lines = np.maximum(lines, ease(wide, wide * 0.3, np.abs(dist + (wave if d > 2 else wave * 0.25) - d)) * much * gap)
    lines *= ease(MID, MID + 12, uy) * (dist > 0)
    foam = mix(rgb("f4fdff"), rgb("ffe07a"), side)
    out = over(out, (foam, ndimage.gaussian_filter(lines, 0.8) * mix(np.array([1.0]), np.array([0.75]), side)[..., 0]))

    # behind the house a little light, so that it stands out from the sea
    halo = np.exp(-((ux + 2) / 62) ** 2 - ((uy + 22) / 36) ** 2)
    out = over(out, (np.broadcast_to(rgb("ffe2a4"), (H, W, 3)), halo * 0.30))

    out = over(out, rim_of(solid, 5, "1d1826", 0.55))
    out = over(out, (ground, solid))
    for piece in [tb, tw, (hp, ha), tf]:
        out = over(out, rim_of(piece[1] if piece[1] is not ha else hf, 5, "1a0f12", 0.62))
        out = over(out, piece)
    # the light of the windows: on themselves, and on the snow before them
    lit = put(np.ones(win.shape + (3,)), win, where, T)[1]
    bloom = ndimage.gaussian_filter(lit, 1.3 * P) * 0.55 + ndimage.gaussian_filter(lit, 4.5 * P) * 0.75
    c, a = out
    c = 1 - (1 - np.clip(c, 0, 1)) * (1 - np.clip(bloom, 0, 1)[..., None] * np.array([1.0, 0.62, 0.20]) * 0.62)
    out = (np.clip(c, 0, 1), np.clip(a, 0, 1))
    solidly = np.maximum.reduce([solid, hf, tb[1], tf[1], tw[1]])
    return out, solidly


def small(pic, a):
    pre = np.dstack([pic * a[..., None], a]).reshape(OUT[1], FINE, OUT[0], FINE, 4).mean((1, 3))
    al = pre[..., 3:]
    c = np.clip(pre[..., :3] / np.maximum(al, 1e-4), 0, 1)
    # a little crisper, as it is mostly seen small
    im = Image.fromarray((c * 255 + 0.5).astype(np.uint8), "RGB").filter(ImageFilter.UnsharpMask(1.6, 60, 2))
    im.putalpha(Image.fromarray((np.clip(al[..., 0], 0, 1) * 255 + 0.5).astype(np.uint8), "L"))
    # (nothing at all at the picture's own edge)
    ya, xa = np.mgrid[0:OUT[1], 0:OUT[0]]
    border = np.minimum.reduce([xa, ya, OUT[0] - 1 - xa, OUT[1] - 1 - ya])
    im.putalpha(ImageChops.multiply(im.getchannel("A"), Image.fromarray((ease(0, 40, border.astype(float)) * 255).astype(np.uint8), "L")))
    return im


# The outline of what is solid, once round it, in the picture's own dots.
def outline(solid):
    m = np.asarray(Image.fromarray((np.clip(solid, 0, 1) * 255).astype(np.uint8), "L").resize(OUT, Image.BOX), float) / 255.0
    m = ndimage.binary_closing(np.pad(m > 0.5, 20), iterations=9)
    lab, n = ndimage.label(m)
    m = lab == 1 + np.argmax(ndimage.sum(m, lab, range(1, n + 1)))
    m = ndimage.gaussian_filter(ndimage.binary_fill_holes(m).astype(float), 2.0) > 0.5
    # walk round it, the inside to the right
    ys, xs = np.nonzero(m)
    p = s = (int(ys[0]), int(xs[ys == ys[0]][0]))
    turn, path = 0, []
    steps = [(0, 1), (1, 1), (1, 0), (1, -1), (0, -1), (-1, -1), (-1, 0), (-1, 1)]
    while True:
        for i in range(8):
            d = (turn + 5 + i) % 8 if path else i
            q = (p[0] + steps[d][0], p[1] + steps[d][1])
            if m[q]:
                break
        path.append((q[1] - 20 + 0.5, q[0] - 20 + 0.5))
        p, turn = q, d
        if p == s and len(path) > 2:
            break

    def simpler(pts, tol):
        if len(pts) < 3:
            return pts
        a, b = np.array(pts[0]), np.array(pts[-1])
        v = np.array(pts) - a
        ab = b - a
        far = np.abs(ab[0] * v[:, 1] - ab[1] * v[:, 0]) / max(np.hypot(*ab), 1e-6) if np.hypot(*ab) > 1e-6 else np.hypot(v[:, 0], v[:, 1])
        i = int(np.argmax(far))
        return [pts[0], pts[-1]] if far[i] <= tol else simpler(pts[:i + 1], tol)[:-1] + simpler(pts[i:], tol)
    half = len(path) // 2
    return simpler(path[:half + 1], 1.3)[:-1] + simpler(path[half:] + path[:1], 1.3)[:-1]


def main():
    (c, a), solid = make()
    im = small(c, a)
    if "--try" in sys.argv:
        to = sys.argv[sys.argv.index("--try") + 1]
        im.save(os.path.join(to, "hall.png"))
        world = Image.open(os.path.join(ROOT, "assets/realms/world.webp")).convert("RGBA")
        k = world.width / 1600.0
        for name, zoom in [("sea", 3.3), ("seen", 1.042)]:
            r = (AT[0] - 190, AT[1] - 150, AT[0] + 190, AT[1] + 190) if name == "sea" else (AT[0] - 330, AT[1] - 230, AT[0] + 330, AT[1] + 260)
            part = world.crop([int(v * k) for v in r]).resize((round((r[2] - r[0]) * zoom), round((r[3] - r[1]) * zoom)), Image.LANCZOS)
            h = im.resize((round((X1 - X0) * zoom), round((Y1 - Y0) * zoom)), Image.LANCZOS)
            part.alpha_composite(h, (round((AT[0] + X0 - r[0]) * zoom), round((AT[1] + Y0 - r[1]) * zoom)))
            part.convert("RGB").save(os.path.join(to, "hall_%s.png" % name))
        print(len(outline(solid)), "points")
        return
    im.save(os.path.join(ROOT, "assets/realms/hall.webp"), quality=90, method=6)
    night = Image.open(os.path.join(ROOT, "assets/box27/hnight.jpg")).convert("RGB")
    w = night.width
    h = round(w * 756 / 1344)
    night.crop((0, 230, w, 230 + h)).resize((1344, 756), Image.LANCZOS).save(os.path.join(ROOT, "assets/realms/cards/truce_hall_1.webp"), quality=86, method=6)
    k = (X1 - X0) / OUT[0]
    flat = [round(v, 1) for p in outline(solid) for v in p]
    its = {"place": [round(k, 4), round(AT[0] + X0, 2), round(AT[1] + Y0, 2)], "tag": list(TAG), "crop": [0, 0, OUT[0], OUT[1]], "outline": [flat]}
    path = os.path.join(ROOT, "assets/realms/realms.json")
    text = open(path, encoding="utf-8", newline="").read()
    cut = text.find(',"hall":')
    text = (text[:cut] if cut >= 0 else text.rstrip()[:-1]) + ',"hall":' + json.dumps(its, separators=(",", ":")) + "}"
    json.loads(text)
    open(path, "w", encoding="utf-8", newline="").write(text)


if __name__ == "__main__":
    main()
