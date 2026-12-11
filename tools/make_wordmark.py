# Bakes the game's wordmark (Sara, Dec 11: lettering "more like" her reference picture) into
#   assets/splash/wordmark.png     the lettering, RGBA (straight alpha), 1600 x 1150
#   assets/splash/wordmark_fx.png  what the live shader animates: R = lava/flame glow, G = gold (the shine sweep),
#                                  B = flame (the flicker)
#   assets/splash/wordmark_flow.png  (Dec 11, Ted: "little sparks of fire going through" the HORNS streaks) grey: 0 off
#                                  the lava cracks; on them 1..255 = how far along its crack a pixel is (wrapping every
#                                  FLOW_PERIOD px, each crack starting at its own random place), so the shader can run
#                                  a spark down every crack and on into its branches. Sampled unfiltered.
# "Halos" in a gold calligraphic script with swashes, a gold "&" licked by flames, "HORNS" in cracked dark stone with
# lava in the cracks and a pair of ridged horns rising from the H. The halo ring (with the chapel's star inside it)
# is NOT baked: title_art.gd's Logo draws it live at HALO_* below (keep the two in step).
# Faces: Windows' Script MT Bold shapes "Halos", Freestyle Script the "&" (only these pictures ship, never the font) and the
# bundled New Rocker (SIL OFL) shapes HORNS. Run from the project folder:  py tools/make_wordmark.py
# then re-run tools/make_splash.gd (the boot splash has the logo baked in).
import math
import os
import random

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "assets", "splash")
SCRIPT_FONT = r"C:\Windows\Fonts\SCRIPTBL.TTF"
AMP_FONT = r"C:\Windows\Fonts\FREESCPT.TTF"
STONE_FONT = os.path.join(HERE, "..", "assets", "fonts", "NewRocker-Regular.ttf")
W, H = 1600, 1150          # the output
S = 2                      # supersampling
W2, H2 = W * S, H * S
# the live halo (fractions of the picture): its centre and its half-width (title_art.gd HALO_C / HALO_RX)
HALO_C = (0.5, 0.085)
HALO_RX = 0.115

rng = random.Random(1211)
nrng = np.random.default_rng(1211)


# ------------------------------------------------------------------ helpers (arrays are (H2, W2) float32, 0..1)

def blank():
    return np.zeros((H2, W2), np.float32)


def to_img(a):
    return Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8), "L")


def from_img(im):
    return np.asarray(im, np.float32) / 255.0


def _box(a, r, axis):
    if r < 1:
        return a
    pad = [(0, 0), (0, 0)]
    pad[axis] = (r + 1, r)
    c = np.cumsum(np.pad(a, pad, mode="edge"), axis=axis, dtype=np.float64)
    if axis == 0:
        return ((c[2 * r + 1:] - c[:-2 * r - 1]) / (2 * r + 1)).astype(np.float32)
    return ((c[:, 2 * r + 1:] - c[:, :-2 * r - 1]) / (2 * r + 1)).astype(np.float32)


def blur(a, r):
    r = max(1, int(r / 1.7))
    for _ in range(3):
        a = _box(_box(a, r, 0), r, 1)
    return a


def dilate(a, px):
    return np.clip(blur(a, px) * 2.6, 0, 1) if px > 0 else a


def erode(a, px):
    return np.clip((blur(a, px) - 0.62) * 2.6, 0, 1)


def noise(cell, seed, octaves=3):
    """smooth value noise 0..1 over the canvas, cell in canvas px"""
    g = np.random.default_rng(seed)
    out = blank()
    amp, tot = 1.0, 0.0
    for o in range(octaves):
        c = max(2, int(cell / (2 ** o)))
        small = g.random((H2 // c + 2, W2 // c + 2)).astype(np.float32)
        im = Image.fromarray(small, "F").resize((W2 + c * 2, H2 + c * 2), Image.BICUBIC)
        out += np.asarray(im, np.float32)[:H2, :W2] * amp
        tot += amp
        amp *= 0.5
    return np.clip(out / tot, 0, 1)


def normals(h, depth):
    gy, gx = np.gradient(h)
    nx, ny, nz = -gx * depth, -gy * depth, np.ones_like(h)
    ln = np.sqrt(nx * nx + ny * ny + nz * nz)
    return nx / ln, ny / ln, nz / ln


LIGHT = np.array([-0.45, -0.7, 0.55])
LIGHT = LIGHT / np.linalg.norm(LIGHT)
HALF = LIGHT + np.array([0, 0, 1.0])
HALF = HALF / np.linalg.norm(HALF)


def ramp(t, stops):
    t = np.clip(t, 0, 1)
    xs = [s[0] for s in stops]
    out = np.zeros(t.shape + (3,), np.float32)
    for ch in range(3):
        out[..., ch] = np.interp(t, xs, [s[1][ch] / 255.0 for s in stops])
    return out


class Canvas:
    """premultiplied RGBA layers composited bottom-up"""
    def __init__(self):
        self.rgb = np.zeros((H2, W2, 3), np.float32)
        self.a = blank()

    def over(self, rgb, a):
        a = np.clip(a, 0, 1)
        self.rgb = rgb * a[..., None] + self.rgb * (1 - a[..., None])
        self.a = a + self.a * (1 - a)

    def over_rgba(self, im):
        arr = np.asarray(im, np.float32) / 255.0
        self.over(arr[..., :3], arr[..., 3])


# ------------------------------------------------------------------ pen strokes (swashes, flourishes)

def catmull(points, per=24):
    pts = [points[0]] + list(points) + [points[-1]]
    out = []
    for i in range(1, len(pts) - 2):
        p0, p1, p2, p3 = [np.array(p, float) for p in pts[i - 1:i + 3]]
        for k in range(per):
            t = k / per
            out.append(0.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t
                              + (-p0 + 3 * p1 - 3 * p2 + p3) * t * t * t))
    out.append(np.array(points[-1], float))
    return out


def spiral_end(path, turns, shrink, sense, radius=40.0):
    """carry on from the path's end into a curl (a log spiral tightening by `shrink` per turn)"""
    p = path[-1]
    d = path[-1] - path[-3]
    d = d / (np.linalg.norm(d) + 1e-9)
    step = 2 * math.pi * radius / 90.0
    ang = math.atan2(d[1], d[0])
    n = int(turns * 90)
    out = list(path)
    for i in range(n):
        k = shrink ** (i / 90.0)
        ang += sense * (2 * math.pi / 90) * (1.0 + 0.0 * i)
        p = p + np.array([math.cos(ang), math.sin(ang)]) * step * k
        out.append(p)
    return out


def pen(draw, path, nib, nib_ang=math.radians(-35), taper=(0.15, 0.25), fill=255, min_w=0.3):
    """a broad-nib stroke: the nib (length `nib`, at `nib_ang`) dragged along the path; thick-thin comes free.
    taper: share of the path over which it swells in / thins out to a point."""
    n = len(path)
    nd = np.array([math.cos(nib_ang), math.sin(nib_ang)])
    def half(i):
        t = i / max(1, n - 1)
        w = 1.0
        if t < taper[0]:
            w = t / taper[0]
            w = min_w + (1 - min_w) * w ** 0.7
        elif t > 1 - taper[1]:
            w = 0.06 + 0.94 * ((1 - t) / taper[1]) ** 0.8
        return nd * nib * 0.5 * w
    for i in range(n - 1):
        a, b = path[i] * S, path[i + 1] * S
        ha, hb = half(i) * S, half(i + 1) * S
        # (a hair of width too, so a stroke running along the nib still shows)
        perp = (b - a)
        ln = np.linalg.norm(perp) + 1e-9
        perp = np.array([-perp[1], perp[0]]) / ln * 1.4 * S
        poly = [tuple(a + ha + perp), tuple(b + hb + perp), tuple(b - hb - perp), tuple(a - ha - perp)]
        draw.polygon(poly, fill=fill)


# ------------------------------------------------------------------ the lettering's masks

def text_mask(text, font, x, y):
    im = Image.new("L", (W2, H2), 0)
    ImageDraw.Draw(im).text((x * S, y * S), text, font=font, fill=255)
    return im


def layout():
    f_script = ImageFont.truetype(SCRIPT_FONT, 400 * S)
    f_amp = ImageFont.truetype(AMP_FONT, 330 * S)
    f_stone = ImageFont.truetype(STONE_FONT, 310 * S)
    L = {}
    # Halos: centred, its top under the halo
    bb = f_script.getbbox("Halos")
    wd = (bb[2] - bb[0]) / S
    L["halos_xy"] = (W * 0.5 - wd * 0.5 - bb[0] / S, 205 - bb[1] / S)
    L["halos_box"] = (W * 0.5 - wd * 0.5, 205, W * 0.5 + wd * 0.5, 205 + (bb[3] - bb[1]) / S)
    # HORNS: below, wider
    bb = f_stone.getbbox("HORNS")
    wd = (bb[2] - bb[0]) / S
    top = 690
    L["horns_xy"] = (W * 0.5 - wd * 0.5 - bb[0] / S, top - bb[1] / S)
    L["horns_box"] = (W * 0.5 - wd * 0.5, top, W * 0.5 + wd * 0.5, top + (bb[3] - bb[1]) / S)
    hb = f_stone.getbbox("H")
    L["h_box"] = (L["horns_xy"][0] + hb[0] / S, top, L["horns_xy"][0] + hb[2] / S, top + (hb[3] - hb[1]) / S)
    # the &: right of centre, between the words, its foot over HORNS's top
    bb = f_amp.getbbox("&")
    aw, ah = (bb[2] - bb[0]) / S, (bb[3] - bb[1]) / S
    cx, cy = W * 0.56, 610
    L["amp_xy"] = (cx - aw * 0.5 - bb[0] / S, cy - ah * 0.5 - bb[1] / S)
    L["amp_box"] = (cx - aw * 0.5, cy - ah * 0.5, cx + aw * 0.5, cy + ah * 0.5)
    L["fonts"] = (f_script, f_amp, f_stone)
    return L


def swashes(L):
    """the gold flourishes, as one mask"""
    im = Image.new("L", (W2, H2), 0)
    d = ImageDraw.Draw(im)
    x0, y0, x1, y1 = L["halos_box"]
    hg = y1 - y0
    def sw(pts, turns, shrink, sense, nib, taper=(0.12, 0.22)):
        pen(d, spiral_end(catmull(pts), turns, shrink, sense, nib * 1.5), nib, taper=taper)
    # left: a scroll out of the H's waist, waving out and curling down, a smaller curl above it
    sw([(x0 + 70, y0 + hg * 0.55), (x0 - 10, y0 + hg * 0.6), (x0 - 90, y0 + hg * 0.52), (x0 - 160, y0 + hg * 0.6),
        (x0 - 175, y0 + hg * 0.78)], 1.35, 0.28, -1, 40)
    sw([(x0 - 70, y0 + hg * 0.55), (x0 - 115, y0 + hg * 0.36), (x0 - 175, y0 + hg * 0.33)], 0.95, 0.3, -1, 24, (0.2, 0.3))
    sw([(x0 - 130, y0 + hg * 0.62), (x0 - 150, y0 + hg * 0.85), (x0 - 125, y0 + hg * 0.98)], 0.8, 0.3, -1, 18, (0.2, 0.3))
    # right: from the s's tail up and over into a big curl; a lower branch curling down; a leaf of a curl between
    sw([(x1 - 40, y0 + hg * 0.8), (x1 + 25, y0 + hg * 0.55), (x1 + 85, y0 + hg * 0.22), (x1 + 155, y0 + hg * 0.12),
        (x1 + 195, y0 + hg * 0.24)], 1.35, 0.28, 1, 36)
    sw([(x1 + 45, y0 + hg * 0.6), (x1 + 115, y0 + hg * 0.62), (x1 + 165, y0 + hg * 0.8), (x1 + 150, y0 + hg * 1.0)],
       1.3, 0.28, 1, 30)
    sw([(x1 + 40, y0 + hg * 0.45), (x1 + 20, y0 + hg * 0.2), (x1 - 30, y0 + hg * 0.1)], 0.85, 0.3, -1, 18, (0.2, 0.3))
    # from the &, trailing right under "os" in a wave, ending in a curl, with a small curl hanging off it
    ax0, ay0, ax1, ay1 = L["amp_box"]
    ah = ay1 - ay0
    sw([(ax1 - 30, ay0 + ah * 0.42), (ax1 + 60, ay0 + ah * 0.3), (ax1 + 160, ay0 + ah * 0.4), (ax1 + 260, ay0 + ah * 0.3),
        (ax1 + 330, ay0 + ah * 0.12)], 1.3, 0.28, -1, 30)
    sw([(ax1 + 150, ay0 + ah * 0.39), (ax1 + 185, ay0 + ah * 0.6), (ax1 + 160, ay0 + ah * 0.72)], 0.85, 0.3, 1, 18, (0.2, 0.3))
    return from_img(im)


# ------------------------------------------------------------------ materials

def gold(mask, extra_shade=None):
    h = 0.5 * blur(mask, 6 * S) + 0.5 * blur(mask, 2 * S)
    nx, ny, nz = normals(h, 40.0)
    dif = np.clip(nx * LIGHT[0] + ny * LIGHT[1] + nz * LIGHT[2], 0, 1)
    spec = np.clip(nx * HALF[0] + ny * HALF[1] + nz * HALF[2], 0, 1) ** 36
    yy = np.linspace(0, 1, H2, dtype=np.float32)[:, None]
    # a metal's look: what the face reflects (sky above, dark ground below) + light
    t = 0.46 + 0.9 * (-ny) + 0.45 * (dif - 0.7) + 0.12 - 0.16 * yy + 0.35 * nx * (-1)
    col = ramp(t + 0.06, [(0.0, (56, 28, 4)), (0.25, (140, 82, 14)), (0.45, (222, 160, 40)),
                   (0.62, (250, 208, 90)), (0.8, (255, 236, 150)), (1.0, (255, 252, 228))])
    col += spec[..., None] * np.array([1.0, 0.95, 0.8]) * 0.9
    return np.clip(col, 0, 1)


def outline(mask, px, col, a=1.0):
    m = dilate(mask, px * S)
    return np.broadcast_to(np.array(col, np.float32) / 255.0, (H2, W2, 3)), np.clip(m, 0, 1) * a


def chip(mask, seed):
    """bite jagged chips out of the stone letters' edges"""
    b = blur(mask, 6 * S)
    n = noise(26 * S, seed, 3)
    keep = b > 0.5 + (n - 0.5) * 0.85
    return mask * keep.astype(np.float32)


FLOW_PERIOD = 260.0         # px (output size) a spark travels between one start of the flow values and the next
FLOW = None                 # cracks() leaves the flow picture here (W x H, uint8: see wordmark_flow.png above)


def cracks(mask, box, seed):
    """lava cracks: jittered walks from the letters' edges inward, branching. Returns (core, width map)"""
    global FLOW
    r = random.Random(seed)
    fr = random.Random(seed + 991)   # (its own stream: the cracks themselves come out exactly as before)
    im = Image.new("L", (W2, H2), 0)
    d = ImageDraw.Draw(im)
    fim = Image.new("I", (W, H), 0)
    fd = ImageDraw.Draw(fim)
    x0, y0, x1, y1 = box
    m8 = mask > 0.5
    tries = 0
    made = 0
    while made < 110 and tries < 6000:
        tries += 1
        x = r.uniform(x0, x1)
        y = r.uniform(y0 + (y1 - y0) * 0.15, y1)
        if not m8[int(y * S), int(x * S)]:
            continue
        made += 1
        ang = r.uniform(0, math.tau)
        w = r.uniform(2.5, 5.5)
        stack = [(x, y, ang, w, r.randint(6, 16), fr.uniform(0.0, FLOW_PERIOD))]
        while stack:
            x, y, ang, w, steps, run = stack.pop()
            for _ in range(steps):
                ang += r.uniform(-0.7, 0.7)
                nx, ny = x + math.cos(ang) * 9, y + math.sin(ang) * 9
                d.line([(x * S, y * S), (nx * S, ny * S)], fill=255, width=max(1, int(w * S)))
                # the flow: this step's place along the crack (a branch carries on from where it leaves)
                for k in range(3):
                    v = 1 + int(((run + 3.0 * k) % FLOW_PERIOD) / FLOW_PERIOD * 254.0)
                    ax, ay = x + (nx - x) * k / 3.0, y + (ny - y) * k / 3.0
                    bx, by = x + (nx - x) * (k + 1) / 3.0, y + (ny - y) * (k + 1) / 3.0
                    fd.line([(ax, ay), (bx, by)], fill=v, width=max(2, int(round(w))))
                run += 9.0
                x, y = nx, ny
                w *= 0.9
                if w < 0.8:
                    break
                if r.random() < 0.12:
                    stack.append((x, y, ang + r.choice([-1, 1]) * r.uniform(0.6, 1.2), w * 0.75, r.randint(3, 8), run))
    c = from_img(im.filter(ImageFilter.GaussianBlur(0.8 * S)))
    inside = erode(mask, 2 * S).reshape(H, S, W, S).mean(axis=(1, 3)) > 0.5
    FLOW = np.where(inside, np.asarray(fim, np.int32), 0).clip(0, 255).astype(np.uint8)
    return c * erode(mask, 2 * S)


def stone(mask, box, seed):
    h = 0.6 * blur(mask, 6 * S) + 0.4 * blur(mask, 2 * S)
    n1 = noise(40 * S, seed, 4)
    n2 = noise(9 * S, seed + 1, 2)
    h = h + (n1 - 0.5) * 0.08 + (n2 - 0.5) * 0.04
    nx, ny, nz = normals(h, 30.0)
    dif = np.clip(nx * LIGHT[0] + ny * LIGHT[1] + nz * LIGHT[2], 0, 1)
    spec = np.clip(nx * HALF[0] + ny * HALF[1] + nz * HALF[2], 0, 1) ** 14
    base = ramp(0.25 + 0.5 * n1 + 0.25 * (n2 - 0.5), [(0.0, (34, 28, 28)), (0.5, (70, 62, 60)), (1.0, (112, 102, 98))])
    col = base * (0.35 + 0.95 * dif[..., None]) + spec[..., None] * 0.25
    # molten from below: the lower part of each letter and its rims run hot
    x0, y0, x1, y1 = box
    yy = (np.arange(H2, dtype=np.float32)[:, None] / S - y0) / (y1 - y0)
    rim = np.clip(mask - erode(mask, 5 * S), 0, 1)
    heat = np.clip(rim * (0.3 + 1.6 * np.clip(yy - 0.3, 0, 1) ** 1.1) * (0.6 + 0.8 * n1), 0, 1)
    heat = np.clip(heat + 0.55 * np.clip(yy - 0.6, 0, 1) * (n2 > 0.55) * erode(mask, 3 * S), 0, 1)
    lava = ramp(heat, [(0.0, (90, 10, 0)), (0.5, (230, 70, 10)), (1.0, (255, 190, 80))])
    col = col * (1 - heat[..., None] * 0.85) + lava * heat[..., None] * 0.95
    cr = cracks(mask, box, seed + 2)
    glow_c = blur(cr, 3 * S)
    hot = ramp(cr, [(0.0, (120, 15, 0)), (0.45, (240, 80, 10)), (0.8, (255, 180, 60)), (1.0, (255, 240, 170))])
    edge = np.clip(glow_c * 1.6, 0, 1) * (1 - cr)
    col = col * (1 - edge[..., None] * 0.7) + np.array([0.75, 0.13, 0.02]) * edge[..., None] * 0.7
    col = col * (1 - cr[..., None]) + hot * cr[..., None]
    return np.clip(col, 0, 1), np.clip(cr + heat * 0.8, 0, 1)


# ------------------------------------------------------------------ horns (ridged, rising from the H)

def horn(canvas_im, root, side, length, w0, seed):
    """side -1: the left horn (bows out left, tip curling in to the right). Drawn as strips across x rings along."""
    r = random.Random(seed)
    rx, ry = root
    pts = [(rx, ry + 10), (rx + side * length * 0.3, ry - length * 0.22), (rx + side * length * 0.38, ry - length * 0.55),
           (rx + side * length * 0.27, ry - length * 0.86), (rx + side * length * 0.08, ry - length * 1.04), (rx - side * length * 0.02, ry - length * 1.12)]
    sp = catmull(pts, 40)
    n = len(sp)
    seg = [0.0]
    for i in range(1, n):
        seg.append(seg[-1] + np.linalg.norm(sp[i] - sp[i - 1]))
    total = seg[-1]
    period = w0 * 0.42
    d = ImageDraw.Draw(canvas_im)
    M = 22
    lit = np.array([-0.55, 0.83])     # the light across the horn (from upper left)
    def width(i):
        t = seg[i] / total
        s = seg[i] / period
        groove = (abs(math.sin(math.pi * s)) ** 0.35)
        return w0 * (1 - t) ** 0.85 * (0.9 + 0.1 * groove) + 1.2
    def tang(i):
        a, b = sp[max(0, i - 1)], sp[min(n - 1, i + 1)]
        v = b - a
        v = v / (np.linalg.norm(v) + 1e-9)
        return np.array([-v[1], v[0]])
    for i in range(n - 1):
        t = seg[i] / total
        na, nb = tang(i), tang(i + 1)
        wa, wb = width(i), width(i + 1)
        for j in range(M):
            u0, u1 = -1 + 2 * j / M, -1 + 2 * (j + 1) / M
            uc = (u0 + u1) * 0.5
            # rings wrap round the horn: the groove bends with the across position
            s = seg[i] / period + 0.18 * uc * uc
            groove = abs(math.sin(math.pi * s))
            ridge = 0.5 + 0.5 * groove ** 0.6
            # across shading: a round section lit from one side (the light flips with the horn's side)
            sh = max(0.0, uc * lit[0] * -side * 0.9 + math.sqrt(max(0.0, 1 - uc * uc)) * lit[1])
            shade = 0.22 + 0.9 * sh
            base = np.array([52, 40, 36], float)
            hi = np.array([150, 128, 116], float)
            ember = np.array([150, 38, 12], float)
            c = base * shade * ridge + hi * max(0.0, sh - 0.75) * 1.6 * ridge
            k = max(0.0, 1 - t / 0.32)
            c = c * (1 - k * 0.6) + ember * k * (0.35 + 0.65 * (1 - sh)) * ridge
            c = c + np.array([18, 6, 3]) * (1 - ridge)
            col = tuple(int(min(255, max(0, v))) for v in c) + (255,)
            a0, b0 = sp[i], sp[i + 1]
            poly = [tuple((a0 + na * wa * u0) * S), tuple((b0 + nb * wb * u0) * S),
                    tuple((b0 + nb * wb * u1) * S), tuple((a0 + na * wa * u1) * S)]
            d.polygon(poly, fill=col)


# ------------------------------------------------------------------ flames round the &

def flames(L, seed):
    """tongues of fire licking up round the &'s lower half (most behind it), layered red > orange > yellow > white"""
    r = random.Random(seed)
    col = Image.new("RGBA", (W2, H2), (0, 0, 0, 0))
    d = ImageDraw.Draw(col)
    ax0, ay0, ax1, ay1 = L["amp_box"]
    aw, ah = ax1 - ax0, ay1 - ay0
    # (x across the &, y down it, height as a share of it, lean)
    spots = [(-0.1, 0.75, 0.5, -0.3), (0.02, 0.95, 0.42, -0.15), (0.2, 1.0, 0.32, -0.05), (0.45, 1.0, 0.3, 0.05),
             (0.7, 0.98, 0.36, 0.15), (0.92, 0.85, 0.48, 0.3), (1.05, 0.62, 0.4, 0.35)]
    tongues = []
    for (fx, fy, fs, lean) in spots:
        for k in range(r.randint(3, 5)):
            tongues.append((ax0 + aw * (fx + r.uniform(-0.07, 0.07)), ay0 + ah * (fy + r.uniform(-0.05, 0.03)),
                            ah * fs * r.uniform(0.35, 0.8), lean + r.uniform(-0.25, 0.25), r.uniform(1.5, 3.0),
                            r.uniform(0, 6.28)))
    layers = [((190, 25, 0, 150), 1.0), ((245, 95, 8, 200), 0.78), ((255, 180, 50, 225), 0.55), ((255, 240, 180, 235), 0.3)]
    for (lc, ls) in layers:
        for (x, y, hgt, lean, wig, ph) in tongues:
            h = hgt * (0.45 + 0.55 * ls)
            wb = hgt * 0.2 * (0.35 + 0.65 * ls)
            pl, pr = [], []
            for i in range(25):
                t = i / 24.0
                cx = x + lean * h * t * t + math.sin(t * math.pi * wig + ph) * h * 0.16 * t
                cy = y - h * t
                ww = wb * math.sin(math.pi * (0.5 + 0.5 * t)) ** 1.6 * (1.0 + 0.3 * math.sin(t * 11 + ph))
                pl.append(((cx - ww) * S, cy * S))
                pr.append(((cx + ww) * S, cy * S))
            bottom = [((x + math.cos(a) * wb) * S, (y + math.sin(a) * wb * 0.8) * S) for a in np.linspace(0, math.pi, 12)]
            d.polygon(pl + pr[::-1] + bottom[::-1], fill=lc)
    col = col.filter(ImageFilter.GaussianBlur(2.2 * S))
    arr = np.asarray(col, np.float32) / 255.0
    return arr[..., :3], arr[..., 3]


# ------------------------------------------------------------------ the whole thing

def main():
    L = layout()
    f_script, f_amp, f_stone = L["fonts"]
    m_halos = from_img(text_mask("Halos", f_script, *L["halos_xy"]))
    m_sw = swashes(L)
    m_gold_top = np.maximum(m_halos, m_sw)
    m_amp = np.clip((blur(from_img(text_mask("&", f_amp, *L["amp_xy"])), 3 * S) - 0.2) * 3.0, 0, 1)
    m_horns = chip(from_img(text_mask("HORNS", f_stone, *L["horns_xy"])), 5)

    # horns: roots on top of the H's two stems
    hx0, hy0, hx1, hy1 = L["h_box"]
    hw = hx1 - hx0
    horn_im = Image.new("RGBA", (W2, H2), (0, 0, 0, 0))
    hl = (hy1 - hy0) * 0.78
    horn(horn_im, (hx0 + hw * 0.22, hy0 + 24), -1, hl, hw * 0.19, 1)
    horn(horn_im, (hx0 + hw * 0.78, hy0 + 24), 1, hl, hw * 0.19, 2)
    horn_im = horn_im.filter(ImageFilter.GaussianBlur(0.5 * S))
    m_horn = np.asarray(horn_im, np.float32)[..., 3] / 255.0

    fl_rgb, fl_a = flames(L, 3)
    every = np.maximum.reduce([m_gold_top, m_amp, m_horns, m_horn, fl_a * 0.6])

    cv = Canvas()
    # a soft dark bed under everything (reads over any backdrop)
    cv.over(np.zeros((H2, W2, 3), np.float32), np.clip(blur(dilate(every, 6 * S), 22 * S) * 0.75, 0, 1))
    # the horns, then HORNS (dark outline, the stone, cracks)
    rgb, a = outline(m_horn, 2.5, (14, 4, 2))
    cv.over(rgb, a)
    cv.over_rgba(horn_im)
    rgb, a = outline(m_horns, 4, (20, 4, 2))
    cv.over(rgb, a)
    st_rgb, st_glow = stone(m_horns, L["horns_box"], 7)
    cv.over(st_rgb, m_horns)
    # flames behind the &, the & in gold, a few licks over it
    cv.over(fl_rgb, fl_a * 0.9)
    rgb, a = outline(m_amp, 3, (38, 16, 2))
    cv.over(rgb, a)
    cv.over(gold(m_amp), m_amp)
    yy = np.arange(H2, dtype=np.float32)[:, None] / S
    low = np.clip((yy - (L['amp_box'][1] + (L['amp_box'][3] - L['amp_box'][1]) * 0.6)) / 40.0, 0, 1)
    fl2 = fl_a * np.clip(noise(24 * S, 9, 2) * 2.6 - 1.3, 0, 1) * low
    cv.over(fl_rgb, fl2 * 0.85)
    # Halos and its swashes
    rgb, a = outline(m_gold_top, 3, (38, 16, 2))
    cv.over(rgb, a)
    cv.over(gold(m_gold_top), m_gold_top)

    # straight alpha out
    a = np.clip(cv.a, 0, 1)
    rgb = np.where(a[..., None] > 1e-4, cv.rgb / np.maximum(a[..., None], 1e-4), 0)
    out = np.dstack([np.clip(rgb, 0, 1), a])
    im = Image.fromarray((out * 255).astype(np.uint8), "RGBA").resize((W, H), Image.LANCZOS)
    im.save(os.path.join(OUT, "wordmark.png"))
    # fx: R glow (lava + flames, spread a little), G gold, B flame
    glow = np.clip(np.maximum(st_glow * m_horns, fl_a * 0.85), 0, 1)
    glow = np.clip(glow * 0.6 + blur(glow, 10 * S) * 0.9, 0, 1)
    gmask = np.clip(np.maximum(m_gold_top, m_amp), 0, 1)
    fx = np.dstack([glow, gmask, np.clip(fl_a * 1.2, 0, 1)])
    Image.fromarray((fx * 255).astype(np.uint8), "RGB").resize((W, H), Image.LANCZOS).save(os.path.join(OUT, "wordmark_fx.png"))
    Image.fromarray(FLOW, "L").save(os.path.join(OUT, "wordmark_flow.png"))
    print("wordmark written", L["halos_box"], L["horns_box"], L["amp_box"])


if __name__ == "__main__":
    main()
