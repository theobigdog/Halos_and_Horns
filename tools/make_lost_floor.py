# The painted marks on the floor of the map Lost & Found (lost_shaders.gd "lf_floor"): bays, numbers, words, footprints. Drawn here, turned into
# a distance to the nearest edge of paint (so that they stay crisp close by in a small picture), then packed by tools/bake_lost_floor.gd.
#   python tools/make_lost_floor.py <raw file>     then  godot --headless --path . -s res://tools/bake_lost_floor.gd -- --raw=<raw file>
# Red: 0.5 is the edge, 1 is REACH meters inside the paint. Green: which paint (0 yellow, 1 white, 2 blue, 3 red). x runs east, z south.
import sys, math
import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy.ndimage import distance_transform_edt

W, H = 56.0, 48.0
OUT = (2048, 1755)
S = 2 * OUT[0] / W                       # dots per meter while drawing
REACH = 0.12
YELLOW, WHITE, BLUE, RED = 0, 1, 2, 3
size = (OUT[0] * 2, OUT[1] * 2)
paint = Image.new('L', size, 0)
which = Image.new('L', size, 0)
dp, dw = ImageDraw.Draw(paint), ImageDraw.Draw(which)
FONT = 'assets/fonts/Inter-SemiBold.otf'


def at(x, z):
    return ((x + W / 2) * S, (z + H / 2) * S)


def line(pts, wide, col, closed=False):
    p = [at(*q) for q in pts]
    if closed:
        p = p + p[:2]
    for d, c in ((dp, 255), (dw, col)):
        d.line(p, fill=c, width=max(1, round(wide * S)), joint='curve')


def poly(pts, col):
    for d, c in ((dp, 255), (dw, col)):
        d.polygon([at(*q) for q in pts], fill=c)


def box(x0, z0, x1, z1, wide, col, gap=0.0):   # a bay: its four edges, or with a gap only its corners
    if gap <= 0.0:
        line([(x0, z0), (x1, z0), (x1, z1), (x0, z1)], wide, col, True)
        return
    for x, z, a, b in ((x0, z0, 1, 1), (x1, z0, -1, 1), (x1, z1, -1, -1), (x0, z1, 1, -1)):
        line([(x + a * gap, z), (x, z), (x, z + b * gap)], wide, col)


def ring(x, z, r, wide, col):
    line([(x + r * math.cos(a * math.pi / 48), z + r * math.sin(a * math.pi / 48)) for a in range(96)], wide, col, True)


def words(text, x, z, high, look, col, bridge=True):
    """`look`: which way one looks who reads it, n e s w. Cut like a stencil: a bridge through every letter that has a hole in it."""
    f = ImageFont.truetype(FONT, round(high * S / 0.727))
    gap = round(high * S * 0.06)
    w = sum(round(f.getlength(c)) + gap for c in text)
    t = Image.new('L', (w + 8, round(high * S * 1.6)), 0)
    d = ImageDraw.Draw(t)
    cx = 4
    for c in text:
        adv = f.getlength(c)
        d.text((cx, high * S * 1.3), c, font=f, fill=255, anchor='ls')
        if bridge and c in 'ABDOPQR04689':
            m = cx + adv * (0.5 if c in 'AO0Q8' else 0.56)
            b = high * S * 0.05
            if c == 'A':
                d.rectangle([m - b, high * S * 0.86, m + b, high * S * 1.36], fill=0)
            else:
                d.rectangle([m - b, 0, m + b, high * S * 1.6], fill=0)
        cx += round(adv) + gap
    t = t.rotate({'n': 0, 'w': 90, 's': 180, 'e': 270}[look], expand=True)
    px, pz = at(x, z)
    o = (round(px - t.width / 2), round(pz - t.height / 2))
    hard = t.point(lambda v: 255 if v > 127 else 0)
    paint.paste(255, o, hard)
    which.paste(col, o, hard)


def shoes(x, z, look, col=WHITE):   # a pair of soles, the toes toward `look` (degrees: 0 north, 90 east)
    a = math.radians(look)
    for side in (-1, 1):
        for (fx, fy, rx, ry) in ((0.115, 0.075, 0.062, 0.115), (0.105, -0.125, 0.048, 0.062)):
            pts = []
            for i in range(28):
                b = i * math.tau / 28
                u, v = side * fx + rx * math.cos(b), fy + ry * math.sin(b)
                pts.append((x + u * math.cos(a) + v * math.sin(a), z + u * math.sin(a) - v * math.cos(a)))
            poly(pts, col)


def dashes(pts, wide, on, off, col):
    """Along a line of points, smoothed."""
    p = np.array(pts, float)
    t = np.arange(len(p))
    from scipy.interpolate import CubicSpline
    c = CubicSpline(t, p)(np.linspace(0, len(p) - 1, 1500))
    run = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(c, axis=0).T))])
    a = 0.0
    while a + on < run[-1]:
        line([tuple(c[np.searchsorted(run, a + on * j / 5)]) for j in range(6)], wide, col)
        a += on + off


# --- the claims hall: a queue of footprints to the counter, a bay before the great doors that nobody may block
for x, z, l in ((-1.55, 14.3, 180), (-2.95, 13.75, 110), (-4.4, 13.6, 90), (-5.85, 13.6, 90), (-7.3, 13.6, 90)):
    shoes(x, z, l, WHITE)
words('WAIT HERE', 1.75, 13.55, 0.46, 's', WHITE)
box(-2.7, 21.1, 2.7, 23.55, 0.09, YELLOW)
for i in range(-3, 9):   # the hatching, cut to the bay
    a, b = -2.7 + i * 0.9, -2.7 + i * 0.9 + 2.45
    p = [(max(a, -2.7), 21.1 + max(-2.7 - a, 0)), (min(b, 2.7), 23.55 - max(b - 2.7, 0))]
    if p[0][0] < p[1][0]:
        line(p, 0.12, YELLOW)
words('KEEP CLEAR', 0.0, 20.62, 0.46, 's', YELLOW)

# --- Lost Sleep: the beds are numbered, and somebody asks for quiet
for i, x in enumerate((-26.8, -24.0, -21.2, -18.4, -15.0, -11.9)):
    words(str(i + 1), x, 20.95, 0.5, 's', WHITE)
for i, x in enumerate((-12.4, -14.9, -20.5, -22.9)):
    words(str(i + 7), x, 15.2, 0.5, 'n', WHITE)
words('QUIET', -17.6, 14.1, 0.5, 's', WHITE)
words('PLEASE', -17.6, 14.85, 0.5, 's', WHITE)
for x, z, h in ((-16.5, 20.5, 0.34), (-17.2, 19.9, 0.5), (-18.2, 19.1, 0.72)):
    words('Z', x, z, h, 's', BLUE, False)

# --- Lost Appetite
words('DINNER WAS AT SIX', 17.5, 12.78, 0.4, 's', WHITE)

# --- Lost Youth: hopscotch between two racks, parking for tricycles
x = -13.6
n = 1
for two in (0, 0, 1, 0, 1, 0, 0, 1):
    for dz in ((-0.36, 0.36) if two else (0.0,)):
        box(x - 0.72, 4.3 + dz - 0.36, x, 4.3 + dz + 0.36, 0.05, [WHITE, YELLOW, BLUE][n % 3])
        words(str(n), x - 0.36, 4.3 + dz, 0.4, 'w', [WHITE, YELLOW, BLUE][n % 3], False)
        n += 1
    x -= 0.72
ring(x - 0.62, 4.3, 0.58, 0.05, RED)
words('HOME', x - 0.62, 4.3, 0.24, 'w', RED, False)
for i in range(8):
    line([(-23.95 + i * 1.5, 11.95), (-23.95 + i * 1.5, 10.95)], 0.06, WHITE)
words('TRICYCLES ONLY', -18.7, 10.25, 0.4, 's', WHITE)
# (a road for small wheels, in the aisle between the first two racks)
def oval(x, z, a, b, sharp=3.0):   # (a rounded block)
    q = lambda v: math.copysign(abs(v) ** (2.0 / sharp), v)
    return [(x + a * q(math.cos(t)), z + b * q(math.sin(t))) for t in np.linspace(0, math.tau, 160, endpoint=False)]


line(oval(-20.4, -0.7, 2.75, 1.15), 0.05, WHITE, True)
line(oval(-20.4, -0.7, 1.75, 0.38), 0.05, WHITE, True)
mid = oval(-20.4, -0.7, 2.25, 0.76)
for i in range(0, 160, 8):
    line(mid[i:i + 5], 0.045, YELLOW)

# --- Lost Battles: a line nobody may cross, and what became of it
for z, t in ((8.0, 'DO NOT CROSS'), (4.3, 'OR THIS ONE'), (0.6, 'LAST WARNING'), (-3.0, 'OH, FINE')):
    line([(15.55, z), (18.65, z)], 0.1, RED)
    words(t, 17.1, z + 0.45, 0.36, 'n', WHITE)

# --- Lost at Sea: the water itself is the shader's; on it the crests, and two notices
rng = np.random.default_rng(11)
free = [(-19.0, -15.0, 3.2), (-17.55, -19.4, 2.2), (-24.6, -12.6, 2.4), (-23.3, -19.6, 2.4), (-22.6, -9.6, 1.9)]
seen = []
for i in range(900):
    x, z = rng.uniform(-27.0, -17.2), rng.uniform(-23.3, -7.8)
    if any(math.hypot(x - a, z - b) < r for a, b, r in free) or any(math.hypot((x - a) * 0.8, z - b) < 1.45 for a, b in seen):
        continue
    seen.append((x, z))
    k = rng.uniform(0.85, 1.15)
    for l, dz in ((1.15, 0.0), (0.6, 0.2)):   # (two strokes of a brush, seen by who comes from the beach: across the way one looks)
        line([(x + dz * k + 0.055 * k * math.sin(t * math.tau * 1.5), z + (t - 0.5) * l * k) for t in np.linspace(0, 1, 30)], 0.065, WHITE)
words('SEA LEVEL', -17.55, -19.4, 0.46, 'w', WHITE)
words('NO DIVING', -24.6, -12.6, 0.46, 'w', WHITE)

# --- Lost Way: a path that goes nowhere, a compass that knows only north
words('YOU ARE', -5.2, -12.75, 0.4, 'n', WHITE)
words('NOT HERE', -5.2, -12.15, 0.4, 'n', WHITE)
ring(-7.35, -12.45, 0.34, 0.07, RED)
ring(-7.35, -12.45, 0.1, 0.12, RED)
dashes([(-7.35, -13.0), (-7.9, -14.3), (-8.9, -15.4), (-8.6, -17.2), (-6.4, -16.4), (-5.0, -17.6), (-6.2, -19.6), (-8.6, -20.0), (-9.0, -22.0), (-6.4, -22.0), (-4.2, -20.4), (-0.6, -20.7), (0.1, -18.6), (-0.4, -16.9),
        (1.3, -16.0), (3.2, -17.0), (3.0, -19.0), (0.9, -19.3), (-0.6, -17.6), (-2.2, -15.7), (-1.0, -14.2), (0.6, -13.2), (0.6, -12.3)], 0.07, 0.42, 0.3, YELLOW)
cx, cz = -3.2, -18.5
for i in range(4):
    a = i * math.pi / 2
    r = lambda u, v: (cx + u * math.cos(a) + v * math.sin(a), cz + u * math.sin(a) - v * math.cos(a))
    poly([r(0, 0.86), r(0.15, 0.15), r(-0.15, 0.15)], WHITE)
    a += math.pi / 4
    poly([r(0, 0.5), r(0.1, 0.12), r(-0.1, 0.12)], RED)
for x, z, l in ((0, -1.1, 'n'), (1.1, 0, 'e'), (0, 1.1, 's'), (-1.1, 0, 'w')):
    words('N', cx + x, cz + z, 0.3, l, WHITE, False)

# --- the sorting room: a bay for every kind of thing there is
for x0, x1, t in ((12.4, 14.9, 'NOT MINE'), (15.2, 17.7, 'MAYBE MINE'), (21.9, 24.4, 'MISC'), (24.7, 27.2, 'OTHER MISC')):
    box(x0, -8.9, x1, -6.25, 0.08, YELLOW)
    words(t, (x0 + x1) / 2, -9.3, 0.32, 's', WHITE)
for x0, x1, t in ((11.7, 15.6, 'TODAY'), (16.9, 20.9, 'TOMORROW'), (21.6, 27.6, 'NEVER')):
    box(x0, -23.7, x1, -21.9, 0.08, YELLOW)
    words(t, (x0 + x1) / 2, -21.45, 0.42, 'n', WHITE)

on = np.asarray(paint) > 127
dist_in = distance_transform_edt(on) - 0.5
dist_out, (iz, ix) = distance_transform_edt(~on, return_indices=True)
d = np.where(on, dist_in, -(dist_out - 0.5)) / S
colour = np.asarray(which)[iz, ix]
d = (d[0::2, 0::2] + d[1::2, 0::2] + d[0::2, 1::2] + d[1::2, 1::2]) / 4
red = np.clip(np.round((d / REACH * 0.5 + 0.5) * 255), 0, 255).astype(np.uint8)
green = (colour[0::2, 0::2] * 85).astype(np.uint8)
np.stack([red, green], -1).tofile(sys.argv[1])
if len(sys.argv) > 2:
    pal = np.array([[222, 168, 41], [224, 219, 201], [60, 120, 170], [170, 50, 40]], np.uint8)
    Image.fromarray(np.where((red > 127)[..., None], pal[green // 85], np.uint8(110))).save(sys.argv[2])
print('marks: %d x %d, %.1f%% painted' % (OUT[0], OUT[1], on.mean() * 100))
