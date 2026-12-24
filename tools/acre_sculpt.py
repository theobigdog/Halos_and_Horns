# Sculpts the carved parts of the graveyard map's stones (scripts/acre_shapes.gd): the two statues, the reliefs on the tablets and
# the table tomb, the cloth over the urn; and cuts their lettering. Every part is a signed distance (metres to its surface)
# blended into its neighbours, then skinned with triangles (the skin: swamp_sculpt.py). Needs numpy, scipy, Pillow.
#   python tools/acre_sculpt.py [piece ...] [--look]   writes tools/previews/acre_raw/<piece>.bin (git-ignored); --look: pictures only
#   godot --headless -s res://tools/acre_bake.gd       thins them out and writes assets/graveyard/<piece>.res
# +y up, the front toward +z, the origin where the piece stands (a relief: the middle of the face it is carved on).
import json
import math
import os
import sys

import numpy as np
from PIL import Image
from scipy.interpolate import PchipInterpolator
from scipy.ndimage import gaussian_filter, map_coordinates

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from swamp_sculpt import V, noise3, openness, skin, step01, unit

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "previews", "acre_raw")
STONE = V(0.6, 0.6, 0.57)     # (flora_graves.gd STONE)


def rx(a):
    c, s = math.cos(a), math.sin(a)
    return np.array([[1, 0, 0], [0, c, -s], [0, s, c]])


def ry(a):
    c, s = math.cos(a), math.sin(a)
    return np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]])


def rz(a):
    c, s = math.cos(a), math.sin(a)
    return np.array([[c, -s, 0], [s, c, 0], [0, 0, 1]])


def spline(ctrl, n):
    """n points on a smooth curve through ctrl (rows of any width: sizes can ride along)"""
    c = np.asarray(ctrl, dtype=np.float64)
    c = np.concatenate([[2 * c[0] - c[1]], c, [2 * c[-1] - c[-2]]])
    out = []
    m = len(c) - 3
    for t in np.linspace(0, m, n):
        i = min(int(t), m - 1)
        u = t - i
        a, b, d, e = c[i], c[i + 1], c[i + 2], c[i + 3]
        out.append(0.5 * (2 * b + (d - a) * u + (2 * a - 5 * b + 4 * d - e) * u * u + (3 * b - a - 3 * d + e) * u ** 3))
    return np.array(out)


class Block:
    """the stone being carved: a grid of distances"""

    def __init__(self, lo, hi, h):
        self.lo, self.h = np.array(lo, dtype=np.float64), h
        self.n = np.ceil((np.array(hi) - self.lo) / h).astype(int) + 1
        self.D = np.full(self.n, 9.0, dtype=np.float32)
        self.hulls = []

    def box(self, lo, hi):
        a = np.clip(np.floor((np.array(lo) - self.lo) / self.h).astype(int), 0, self.n)
        b = np.clip(np.ceil((np.array(hi) - self.lo) / self.h).astype(int) + 1, 0, self.n)
        s = tuple(slice(i, j) for i, j in zip(a, b))
        ax = [self.lo[k] + self.h * np.arange(a[k], b[k]) for k in range(3)]
        return s, np.meshgrid(*ax, indexing="ij")

    def put(self, d, s, k=0.0, cut=False):
        D = self.D[s]
        d = (-d if cut else d).astype(np.float32)
        if k > 0:
            hh = np.maximum(k - np.abs(D - d), 0.0) / k
            self.D[s] = np.maximum(D, d) + hh ** 3 * k / 6.0 if cut else np.minimum(D, d) - hh ** 3 * k / 6.0
        else:
            self.D[s] = np.maximum(D, d) if cut else np.minimum(D, d)

    def field(self, fn, lo, hi, k=0.0, cut=False):
        s, (X, Y, Z) = self.box(lo, hi)
        if min(X.shape) > 0:
            self.put(fn(X, Y, Z), s, k, cut)

    def sweep(self, pts, wa, wb=None, wide=(1, 0, 0), k=0.02, pw=2.0, cut=False, ribs=None, mirror=False):
        """a bar along pts (n x 3): half sizes wa along `wide`, wb across it, at each point"""
        pts = np.asarray(pts, dtype=np.float64)
        n = len(pts)
        wa = np.broadcast_to(np.asarray(wa, dtype=np.float64), n)
        wb = wa if wb is None else np.broadcast_to(np.asarray(wb, dtype=np.float64), n)
        wide = np.broadcast_to(np.asarray(wide, dtype=np.float64), (n, 3))
        if mirror:
            self.sweep(pts, wa, wb, wide, k, pw, cut, ribs)
            f = V(-1, 1, 1)
            self.sweep(pts * f, wa, wb, wide * f, k, pw, cut, ribs)
            return
        m = max(wa.max(), wb.max()) + max(k, self.h * 3)
        s, (X, Y, Z) = self.box(pts.min(0) - m, pts.max(0) + m)
        if min(X.shape) == 0:
            return
        P = np.stack([X, Y, Z], -1)
        best = np.full(X.shape, 9.0)
        gone = 0.0
        for i in range(n - 1):
            a, b = pts[i], pts[i + 1]
            L = np.linalg.norm(b - a)
            if L < 1e-7:
                continue
            t = (b - a) / L
            r = P - a
            along = r @ t
            u = np.clip(along / L, 0, 1)
            wd = wide[i] * (1 - u[..., None]) + wide[i + 1] * u[..., None]
            wd = wd - (wd @ t)[..., None] * t
            wd = wd / np.maximum(np.linalg.norm(wd, axis=-1, keepdims=True), 1e-9)
            nd = np.cross(np.broadcast_to(t, wd.shape), wd)
            c = r - (u * L)[..., None] * t
            ca, cb = (c * wd).sum(-1), (c * nd).sum(-1)
            over = c @ t
            ra = np.maximum(wa[i] * (1 - u) + wa[i + 1] * u, 1e-4)
            rb = np.maximum(wb[i] * (1 - u) + wb[i + 1] * u, 1e-4)
            if ribs is not None:
                f = ribs(gone + u * L)
                ra, rb = ra * f, rb * f
            # (its ends, and the outside of its bends, are rounded off)
            rc = np.minimum(ra, rb)
            e = (np.abs(ca / ra) ** pw + np.abs(cb / rb) ** pw + np.abs(over / rc) ** pw) ** (1.0 / pw)
            lat = np.sqrt(ca * ca + cb * cb + over * over)
            d = np.maximum(np.where(e > 1e-6, lat * (1 - 1 / np.maximum(e, 1e-6)), -rc), -rc)
            best = np.minimum(best, d)
            gone += L
        self.put(best, s, k, cut)

    def egg(self, c, r, B=None, k=0.02, cut=False, pw=2.0, mirror=False):
        """an egg: middle c, half sizes r, turned by B (its columns the egg's own axes)"""
        c, r = np.asarray(c, dtype=np.float64), np.asarray(r, dtype=np.float64)
        B = np.eye(3) if B is None else np.asarray(B)
        if mirror:
            self.egg(c, r, B, k, cut, pw)
            F = np.diag([-1.0, 1, 1])
            self.egg(F @ c, r, F @ B, k, cut, pw)
            return
        reach = np.abs(B) @ r + max(k, self.h * 3)
        s, (X, Y, Z) = self.box(c - reach, c + reach)
        if min(X.shape) == 0:
            return
        L = (np.stack([X, Y, Z], -1) - c) @ B
        e = (np.abs(L / r) ** pw).sum(-1) ** (1.0 / pw)
        lat = np.linalg.norm(L, axis=-1)
        d = np.maximum(np.where(e > 1e-6, lat * (1 - 1 / np.maximum(e, 1e-6)), -r.min()), -r.min())
        self.put(d, s, k, cut)

    def hull(self, pts):
        self.hulls.append([list(map(float, p)) for p in pts])


# ---------------------------------------------------------------- looking at it (no game needed)

def look(name, b, views=((0, 0), (35, 0), (90, 0), (180, 0)), px=None, frame=None, high=460):
    """a sheet of plain pictures: each view (yaw, pitch) in degrees; frame: only this box of it"""
    lo, hi = b.lo, b.lo + b.h * (b.n - 1)
    if frame is not None:
        lo, hi = np.array(frame[0]), np.array(frame[1])
    mid, half = (lo + hi) / 2, np.linalg.norm(hi - lo) / 2
    H = (hi - lo)[1] / 2 * 1.04
    W = max((hi - lo)[0], (hi - lo)[2] if any(45 < abs(q[0]) < 135 for q in views) else 0) / 2 * 1.04
    px = px or high / (2 * H)
    ny, nx = int(2 * H * px), int(2 * W * px)
    top = (b.n - 1).astype(np.float64)

    def at(p):
        g = (p - b.lo) / b.h
        v = map_coordinates(b.D, np.clip(g, 0, top).T, order=1, mode="nearest")
        out = np.linalg.norm(np.maximum(np.maximum(-g, g - top), 0), axis=-1) * b.h
        return np.where(out > 0, np.maximum(out, b.h), v)
    tiles = []
    for yaw, pitch in views:
        R = ry(math.radians(yaw)) @ rx(math.radians(-pitch))
        U, Vv = np.meshgrid((np.arange(nx) + 0.5) / px - W, H - (np.arange(ny) + 0.5) / px)
        o = (mid + (U[..., None] * R[:, 0] + Vv[..., None] * R[:, 1]) + R[:, 2] * (half + 0.02)).reshape(-1, 3)
        d = -R[:, 2]
        t = np.zeros(len(o))
        hit = np.zeros(len(o), bool)
        go = np.arange(len(o))
        for _ in range(400):
            v = at(o[go] + t[go, None] * d)
            hit[go[v < 0.0003]] = True
            t[go] += np.where(v < 0.0003, 0, np.clip(v * 0.7, 0.0006, 0.03))
            go = go[(v >= 0.0003) & (t[go] < 2 * half + 0.04)]
            if len(go) == 0:
                break
        p = o[hit] + t[hit, None] * d
        e = b.h * 0.8
        g = np.stack([at(p + V(*(e * (k == i) for k in range(3)))) - at(p - V(*(e * (k == i) for k in range(3)))) for i in range(3)], -1)
        g /= np.maximum(np.linalg.norm(g, axis=-1, keepdims=True), 1e-9)
        ao = sum(np.clip(at(p + g * r) / r, 0, 1) for r in (b.h * 2, b.h * 5, b.h * 12)) / 3
        c = (0.1 + 0.75 * np.clip(g @ unit(R @ V(-0.5, 0.65, 0.6)), 0, 1) + 0.2 * np.clip(g @ unit(R @ V(0.8, 0.1, 0.5)), 0, 1)) * (0.3 + 0.7 * ao)
        im = np.full(len(o), 0.16)
        im[hit] = np.clip(c, 0, 1) ** 0.6
        tiles.append(im.reshape(ny, nx))
    os.makedirs(OUT, exist_ok=True)
    im = Image.fromarray((np.concatenate(tiles, 1) * 255).astype(np.uint8))
    im.save(os.path.join(OUT, "_look_%s.png" % name))
    print("looked", name, im.size, flush=True)


def save(name, b, smooth=0.0, reaches=((0.012, 1.0), (0.035, 1.0), (0.09, 0.8)), keep=None, floor=None, tone=None):
    v, nrm, f, at = skin(b, floor, smooth)
    o = openness(v, nrm, at, b.h, reaches)
    p = b.lo + v * b.h
    if keep is not None:   # (what is sunk in the stone behind it is not drawn)
        ok = keep(p)
        f = f[ok[f].any(1)]
    fa, fb, fc = p[f[:, 0]], p[f[:, 1]], p[f[:, 2]]
    fn = np.cross(fb - fa, fc - fa)
    good = np.linalg.norm(fn, axis=1) > 1e-12
    f, fn = f[good], fn[good]
    flip = (fn * nrm[f].mean(1)).sum(1) > 0     # (wound clockwise seen from outside, as Godot draws them)
    f = np.where(flip[:, None], f[:, ::-1], f)
    used = np.unique(f)
    now = np.full(len(p), -1)
    now[used] = np.arange(len(used))
    p, nrm, o, f = p[used], nrm[used], o[used], now[f]
    # darker in the hollows (its own colour, and alpha: how open it is, for the stone's grime)
    col = np.concatenate([STONE[None] * (0.62 + 0.42 * o[:, None]) * (1.0 if tone is None else tone(p)[:, None]), np.clip(0.25 + 0.85 * o, 0, 1)[:, None]], 1)
    os.makedirs(OUT, exist_ok=True)
    with open(os.path.join(OUT, name + ".bin"), "wb") as fh:
        for a in (p, nrm, np.clip(col, 0, 1)):
            fh.write(a.astype("<f4").tobytes())
        fh.write(f.astype("<i4").tobytes())
    with open(os.path.join(OUT, name + ".json"), "w") as fh:
        json.dump({"verts": len(p), "tris": len(f), "hulls": b.hulls}, fh)
    print("%s: %d corners, %d triangles, box %s .. %s" % (name, len(p), len(f), np.round(p.min(0), 3), np.round(p.max(0), 3)))


# ---------------------------------------------------------------- feathers and reliefs

def feather(b, a, tip, w, t, out, bend=(0, 0, 0), roll=0.0, k=0.0, shaft=True, mirror=False, n=12, pw=2.6):
    """a carved feather from its root a to its tip: half width w, half thickness t, its broad side facing `out`,
    bowed by `bend` in the middle; roll tips its broad side so one laps the next"""
    a, tip, out, bend = (np.asarray(q, dtype=np.float64) for q in (a, tip, out, bend))
    u = 1 - (1 - np.linspace(0, 1, n)) ** 1.5     # (closer together at the tip: it is round)
    pts = a[None] * (1 - u)[:, None] + tip[None] * u[:, None] + bend[None] * (4 * u * (1 - u))[:, None]
    along = unit(tip - a)
    side = unit(np.cross(along, out))
    face = np.cross(side, along)
    wide = side * math.cos(roll) + face * math.sin(roll)
    wa = w * np.interp(u, [0, 0.12, 0.35, 0.74, 0.88, 0.95, 0.985, 1.0], [0.45, 0.75, 1.0, 1.0, 0.86, 0.64, 0.4, 0.15])
    b.sweep(pts, wa, np.full(n, t), wide, k, pw, mirror=mirror)
    if shaft:
        lift = np.cross(wide, along)
        lift = lift * np.sign(lift @ out)
        b.sweep(pts[:-1] + lift * t * 0.8, np.linspace(max(t * 0.55, 0.0024), max(t * 0.3, 0.0018), n - 1), None, wide, 0.003, mirror=mirror)


def flat_wing(b, root, S, spread, z, rows, t=0.006):
    """a wing carved flat on a face. root: where it leaves the middle; S: its size; spread: folded down or held out.
    rows: feathers in the long row, the middle one, the short one"""
    if spread:
        arm = [[0.0, 0.0], [0.12, 0.2], [0.34, 0.31], [0.66, 0.28], [1.0, 0.12]]
        ends = [[0.06, -0.22], [0.3, -0.31], [0.66, -0.3], [1.02, -0.18], [1.36, 0.0]]
        bow = [0.0, 0.03]
    else:     # folded: the tips come together under the middle, the outside runs down in one long curve
        arm = [[0.02, 0.0], [0.15, 0.26], [0.42, 0.42], [0.7, 0.36], [0.84, 0.14]]
        ends = [[0.03, -0.3], [0.05, -0.5], [0.1, -0.68], [0.24, -0.72], [0.5, -0.52]]
        bow = [0.0, 0.16]
    line, ends = spline(arm, 60) * S, spline(ends, 60) * S

    def p3(q, up=0.0):
        return V(root[0] + q[0], root[1] + q[1], z + up)
    for r, (n, share, wide, up) in enumerate(((rows[0], 1.0, 0.078, 0.0), (rows[1], 0.6, 0.066, 0.0065), (rows[2], 0.32, 0.056, 0.013))):
        for i in range(n):
            f = (i + 0.4 * (r % 2)) / (n - 1 + 0.4)
            j = int(f * 59)
            a, e = line[j], ends[j]
            q = a + (e - a) * share
            feather(b, p3(a, up), p3(q, up * 0.75), wide * S, t, (0, 0, 1), ((bow[0] + (bow[1] - bow[0]) * f) * S * share, 0.0, 0.003), 0.3, mirror=True)
    for j in range(2, 58, 5):     # (the skin they grow from: no holes under the arm)
        b.sweep([p3(line[j], 0.002), p3(line[j] + (ends[j] - line[j]) * 0.5, -0.001)], 0.075 * S, 0.0085, (1, 0.3, 0), 0.0, mirror=True)
    top = np.array([p3(q, 0.015) for q in spline(line[::5], 40)])
    b.sweep(top, np.interp(np.linspace(0, 1, len(top)), [0, 0.45, 1], [0.034, 0.05, 0.026]) * S, 0.012, np.cross(np.gradient(top, axis=0), V(0, 0, 1)), 0.004, mirror=True)


def ring(b, c, rx_, ry_, w, t, k=0.0, tilt=0.0):
    a = np.linspace(0, 2 * math.pi, 49)
    pts = np.stack([c[0] + rx_ * np.cos(a), c[1] + ry_ * np.sin(a), c[2] + tilt * np.sin(a)], 1)
    b.sweep(pts, w, t, (0, 0, 1), k)


def tongue(b, foot, h, w, sway, t, z, lean=0.0):
    """one tongue of a carved flame: an S from its foot to its tip, a ridge down its middle"""
    u = np.linspace(0, 1, 30)
    x = foot[0] + lean * np.sin(u * math.pi * 0.5) + sway * np.sin(u * math.pi * 1.9 + 0.2) * (0.35 + 0.65 * u)
    pts = np.stack([x, foot[1] + h * u, np.full(30, z)], 1)
    wa = w * np.interp(u, [0, 0.05, 0.14, 0.27, 0.5, 0.75, 0.9, 1], [0.2, 0.55, 0.86, 1.0, 0.72, 0.34, 0.13, 0.02])
    side = np.cross(np.gradient(pts, axis=0), V(0, 0, 1))
    b.sweep(pts, wa, t * np.interp(u, [0, 0.3, 1], [0.7, 1, 0.5]), side, 0.0)
    b.sweep(pts[2:-2] + V(0, 0, t * 0.62), np.maximum(wa[2:-2] * 0.2, 0.002), t * 0.55, side[2:-2], 0.006)


def flame(b, at, s, z=0.0):
    x, y = at     # (each: across, up, tall, wide, sway, thick, lean)
    for q in ((-0.07, 0.012, 0.1, 0.025, 0.012, 0.008, -0.026), (0.072, 0.014, 0.142, 0.027, 0.017, 0.008, 0.016),
              (-0.034, 0.004, 0.212, 0.041, 0.024, 0.011, -0.036), (0.04, 0.004, 0.166, 0.038, 0.02, 0.011, 0.03), (0.0, 0.0, 0.29, 0.052, 0.03, 0.016, 0.004)):
        tongue(b, (x + q[0] * s, y + q[1] * s), q[2] * s, q[3] * s, q[4] * s, q[5] * s, z, q[6] * s)
    b.egg((x, y + 0.032 * s, z), (0.088 * s, 0.03 * s, 0.013 * s), None, 0.01)


def in_front(z):
    return lambda p: p[:, 2] > z


def wings_and_halo():
    """the blessed tablet's head: a halo between two folded wings, 0.52 x 0.4 m, its middle at the origin"""
    b = Block((-0.31, -0.24, -0.012), (0.31, 0.25, 0.05), 0.0025)
    flat_wing(b, (0.012, 0.0), 0.3, 0.0, 0.004, (9, 7, 6))
    ring(b, (0, 0.155, 0.014), 0.088, 0.036, 0.0115, 0.012, 0.0, -0.006)
    for i in range(7):     # its light: short rays standing up from it
        a = math.radians(90 + (i - 3) * 21)
        d = V(math.cos(a), math.sin(a) * 0.8, 0)
        c = V(0, 0.16, 0.004)
        b.sweep([c + d * 0.075 + V(0, 0.012, 0), c + d * (0.115 if i % 2 else 0.098) + V(0, 0.012, 0)], [0.0065, 0.002], 0.007, unit(np.cross(d, V(0, 0, 1))), 0.0)
    return b, in_front(-0.004), dict(reaches=((0.006, 1.0), (0.014, 1.0), (0.03, 0.8)))


def winged_halo():
    """the blessed tomb's frieze: a halo with its wings held out, 0.8 x 0.17 m"""
    b = Block((-0.45, -0.11, -0.012), (0.45, 0.12, 0.045), 0.0025)
    flat_wing(b, (0.035, -0.012), 0.29, 1.0, 0.004, (10, 8, 6), 0.0055)
    ring(b, (0, 0.046, 0.022), 0.07, 0.029, 0.0105, 0.012, 0.0, -0.005)
    return b, in_front(-0.004), dict(reaches=((0.006, 1.0), (0.014, 1.0), (0.03, 0.8)))


def horns_and_flame():
    """the damned tomb's frieze: a flame between two ringed horns, 0.8 x 0.17 m"""
    b = Block((-0.45, -0.11, -0.012), (0.45, 0.12, 0.05), 0.0025)
    flame(b, (0, -0.075), 0.66, 0.004)
    c = spline([[0.115, -0.055, 0.006], [0.2, -0.07, 0.01], [0.3, -0.035, 0.012], [0.36, 0.035, 0.01], [0.335, 0.088, 0.006]], 34)
    w = np.interp(np.linspace(0, 1, 34), [0, 0.1, 0.5, 0.85, 1], [0.03, 0.036, 0.027, 0.011, 0.002])
    side = np.gradient(c, axis=0)
    side = np.cross(side / np.linalg.norm(side, axis=1, keepdims=True), V(0, 0, 1))
    b.sweep(c, w, np.maximum(w * 0.62, 0.004), side, 0.0, ribs=lambda s: 1.0 - 0.17 * np.clip(np.cos(s * 2 * math.pi / 0.024), 0, 1) ** 2 * (s < 0.29), mirror=True)
    return b, in_front(-0.004), dict(reaches=((0.006, 1.0), (0.014, 1.0), (0.03, 0.8)))


def small_flame():
    """the damned tablet's head: a small flame, 0.24 x 0.3 m, its foot at the origin"""
    b = Block((-0.19, -0.05, -0.012), (0.19, 0.33, 0.045), 0.0025)
    flame(b, (0, 0.03), 1.08, 0.005)
    return b, in_front(-0.004), dict(reaches=((0.006, 1.0), (0.014, 1.0), (0.03, 0.8)))


# ---------------------------------------------------------------- the mourning angel (1.7 m, stood on her pedestal)

FINE = 1.0     # (--rough: bigger grid cells, for looking)


def column(rows, folds=None, cz=None):
    """a draped upright shape: rows of [y, half width, half depth, middle z]; folds(angle, y) -> how far its cloth stands out (m)"""
    rows = np.asarray(sorted(rows), dtype=np.float64)

    def d(X, Y, Z):
        a, b, c = (np.interp(Y, rows[:, 0], rows[:, i]) for i in (1, 2, 3))
        z = Z - c
        r = np.sqrt((X / a) ** 2 + (z / b) ** 2)
        m = np.sqrt(X * X + z * z)
        th = np.arctan2(X, z)
        rad = m / np.maximum(r, 1e-6)      # (how far out the plain shape is that way)
        if folds is not None:
            rad = rad + folds(th, Y)
        v = (m - rad) * 0.8
        return np.maximum(v, np.maximum(rows[0, 0] - Y, Y - rows[-1, 0]))
    return d


def pleats(th, y, n, seed=0.0, drift=0.6):
    """hanging folds, 0..1: round ridges, narrow valleys, no two as wide, wandering a little on the way down"""
    t = th + 0.22 * np.sin(2 * th + 1.3 + seed) + 0.1 * np.sin(5 * th + 0.7 + 2 * seed) + drift * 0.08 * np.sin(y * 5.0 + 3 * th + seed)
    return np.abs(np.cos(t * n / 2)) ** 0.75


def angel_wing(b):
    """folded, standing behind her: the arm up from the shoulder blade, over at the wrist, the long feathers down to her heels"""
    arm = spline([[0.05, 1.12, -0.135], [0.12, 1.36, -0.185], [0.235, 1.5, -0.2], [0.335, 1.4, -0.175], [0.38, 1.14, -0.14]], 80)
    ends = spline([[0.045, 0.62, -0.2], [0.07, 0.36, -0.215], [0.12, 0.13, -0.215], [0.2, 0.06, -0.2], [0.285, 0.24, -0.17]], 80)
    out = lambda f: unit(V(0.2 + 0.45 * f, 0.05, -1.0))
    rows = ((8, 1.0, 0.047, 0.0, 0.012), (7, 0.64, 0.05, 0.019, 0.012), (8, 0.4, 0.044, 0.036, 0.0115), (8, 0.22, 0.04, 0.051, 0.011))
    for r, (n, share, w, lift, t) in enumerate(rows):
        for i in range(n):
            f = (i + 0.45 * (r % 2)) / (n - 0.55)
            j = min(int(f * 79), 79)
            o = out(f)
            a = arm[j] + o * lift
            e = arm[j] + (ends[j] - arm[j]) * share + o * lift * 0.7
            feather(b, a, e, w, t, o, V(0.055 * f * share, 0, 0) + o * 0.012, 0.3, mirror=True, n=14 if share > 0.5 else 10, pw=2.0)
    for i in range(10):       # from the front: a row of short ones under the arm
        f = (i + 0.5) / 10
        j = int(f * 79)
        o = -out(f)
        feather(b, arm[j] + o * 0.012, arm[j] + (ends[j] - arm[j]) * 0.3 + o * 0.01, 0.036, 0.007, o, (0.01, 0, 0), -0.4, mirror=True, n=9)
    b.sweep(arm + out(0.5) * 0.018, np.interp(np.linspace(0, 1, 80), [0, 0.2, 0.55, 1], [0.04, 0.046, 0.044, 0.02]), np.interp(np.linspace(0, 1, 80), [0, 0.5, 1], [0.03, 0.032, 0.014]), out(0.5), 0.012, mirror=True)


def hand(b, wrist, B, side, curl=0.1, s=1.0, k=0.004):
    """an open hand: B's columns: across (toward the thumb), along the fingers, out of its back"""
    A, U, N = B[:, 0], B[:, 1], B[:, 2]
    w = np.asarray(wrist, dtype=np.float64)
    q = lambda a, u, n: w + (A * a + U * u + N * n) * s
    b.sweep([q(0, -0.02, 0), q(0, 0.025, 0.002), q(0.001, 0.058, 0.004), q(0.001, 0.078, 0.002)], [0.02 * s, 0.028 * s, 0.034 * s, 0.031 * s], [0.017 * s, 0.015 * s, 0.013 * s, 0.01 * s], A, k)
    for i, L in enumerate((0.072, 0.082, 0.077, 0.06)):     # first finger to little one
        a = 0.026 - i * 0.0172
        fan = (1.5 - i) * 0.05
        p = [q(a, 0.07, 0.003)]
        for g in (0.4, 0.72, 1.0):
            p.append(q(a + fan * L * g, 0.07 + L * g, 0.003 - curl * L * g * g))
        b.sweep(spline(p, 9), np.linspace(0.0098, 0.0072, 9) * s, None, A, 0.0015)
    p = [q(0.02, 0.012, 0), q(0.036, 0.034, -0.004), q(0.041, 0.058, -0.009), q(0.036, 0.08, -0.016)]
    b.sweep(spline(p, 9), np.linspace(0.0125, 0.0082, 9) * s, None, A, 0.004)


def mourning_angel():
    h = 0.0052 * FINE
    b = Block((-0.5, -0.03, -0.36), (0.5, 1.72, 0.38), h)
    # the robe, gathered at the girdle, its hem lying on the stone
    skirt = [[0.0, 0.3, 0.27, 0.02], [0.03, 0.292, 0.262, 0.02], [0.12, 0.262, 0.232, 0.018], [0.35, 0.226, 0.192, 0.012], [0.62, 0.202, 0.17, 0.005],
             [0.82, 0.186, 0.158, 0.0], [0.93, 0.158, 0.132, 0.0], [0.99, 0.142, 0.118, 0.0], [1.02, 0.14, 0.116, 0.0]]

    def robe(th, y):
        amp = np.interp(y, [0, 0.1, 0.5, 0.85, 0.98, 1.02], [0.05, 0.043, 0.031, 0.018, 0.007, 0.004])
        front = np.exp(-(th / 0.5) ** 2)
        return amp * (pleats(th, y, 17, 0.0) - 0.55) * (1 - 0.25 * front) + amp * 0.35 * (pleats(th, y, 41, 2.0) - 0.6) * np.clip((0.7 - y) / 0.5, 0, 1)
    b.field(column(skirt, robe), (-0.4, -0.03, -0.33), (0.4, 1.04, 0.36))
    for i in range(9):          # the hem turned out in soft tongues on the ground
        a = -2.4 + i * 0.6
        q = V(math.sin(a) * 0.3, 0.012, math.cos(a) * 0.27 + 0.02)
        b.egg(q, (0.052, 0.022, 0.03), ry(a), 0.03)
    # her weight on one leg: the other knee through the cloth, folds falling from it
    b.sweep(spline([[0.06, 0.86, 0.09], [0.082, 0.6, 0.165], [0.092, 0.42, 0.185], [0.095, 0.2, 0.215], [0.1, 0.03, 0.27]], 16), np.interp(np.linspace(0, 1, 16), [0, 0.4, 1], [0.07, 0.062, 0.04]), None, (1, 0, 0), 0.06)
    b.egg((0.1, 0.018, 0.315), (0.034, 0.024, 0.055), ry(0.15), 0.008)
    # the bodice, blousing over the girdle; the shoulders
    top = [[0.97, 0.14, 0.116, 0.0], [1.0, 0.152, 0.126, 0.004], [1.06, 0.165, 0.138, 0.008], [1.15, 0.172, 0.13, 0.004], [1.22, 0.165, 0.112, -0.004], [1.28, 0.11, 0.09, 0.005], [1.32, 0.07, 0.07, 0.02]]
    b.field(column(top, lambda th, y: 0.011 * (pleats(th, y, 27, 1.0) - 0.5) * np.interp(y, [0.97, 1.02, 1.2, 1.3], [1, 1, 0.5, 0])), (-0.25, 0.95, -0.2), (0.25, 1.34, 0.2), 0.02)
    b.egg((0.13, 1.185, -0.006), (0.075, 0.062, 0.07), rz(-0.45), 0.05, mirror=True)
    a = np.linspace(0, 2 * math.pi, 41)          # the girdle: a cord twice round, its ends hanging
    for y, r in ((0.972, 0.0105), (0.992, 0.0105)):
        b.sweep(np.stack([0.15 * np.sin(a), np.full(41, y) + 0.006 * np.sin(a), 0.126 * np.cos(a)], 1), r, None, (0, 1, 0), 0.002, ribs=lambda s: 1.0 + 0.1 * np.cos(s * 2 * math.pi / 0.022))
    for x, y1 in ((-0.026, 0.52), (-0.058, 0.6)):
        c = spline([[-0.036, 0.98, 0.132], [x, 0.9, 0.158], [x - 0.004, 0.75, 0.186], [x + 0.004, y1, 0.215]], 20)
        b.sweep(c, 0.0095, None, (1, 0, 0), 0.002, ribs=lambda s: 1.0 + 0.1 * np.cos(s * 2 * math.pi / 0.022))
        b.egg(c[-1], (0.016, 0.018, 0.016), None, 0.002)
        b.sweep([c[-1], c[-1] + V(0, -0.05, 0.006)], [0.011, 0.02], None, (1, 0, 0), 0.002)
    # the head, bowed into her hands, under a deep hood
    T = rx(0.5)
    H = V(0, 1.335, 0.085)
    b.egg(H + T @ V(0, -0.012, 0.012), (0.074, 0.098, 0.09), T, 0.01)
    b.sweep([(0, 1.25, 0.03), H], [0.05, 0.05], None, (1, 0, 0), 0.02)
    hood = Block.__new__(Block)
    hood.lo, hood.h, hood.n, hood.hulls = b.lo, b.h, b.n, []
    hood.D = np.full(b.n, 9.0, dtype=np.float32)
    hood.egg(H + T @ V(0, 0.012, -0.028), (0.116, 0.142, 0.13), T, 0.0)
    hood.sweep(spline([H + T @ V(0, 0.09, -0.11), (0, 1.34, -0.08), (0, 1.22, -0.12)], 24), np.linspace(0.05, 0.125, 24), 0.06, (1, 0, 0), 0.05)
    # (its cloth lies in swags over the breast and shoulders)
    for i, (y, wx, wz, z) in enumerate(((1.262, 0.105, 0.1, 0.03), (1.225, 0.142, 0.125, 0.018), (1.182, 0.178, 0.14, 0.004))):
        dip = 0.03 + 0.012 * i
        hood.sweep(np.stack([wx * np.sin(a), y - dip * np.cos(a) - 0.02 * np.abs(np.sin(a)) ** 3, z + wz * np.cos(a)], 1), 0.03, 0.015, (0, 1, 0.3), 0.03)
    cc, cr, hc, hr = V(0, -0.006, 0.07), V(0.084, 0.124, 0.15), V(0, 0.012, -0.028), V(0.116, 0.142, 0.13)
    hood.egg(H + T @ cc, cr, T, 0.006, cut=True)     # (its opening)
    for i in range(5):          # folds running back from the brow
        u = (i - 2) * 0.42
        c = [H + T @ V(math.sin(u) * 0.116, 0.012 + math.cos(u) * 0.142 * (1 - 0.12 * g) , 0.05 - 0.13 * g) for g in (0, 0.4, 0.8)]
        hood.sweep(spline(c, 7), 0.0055, 0.008, (1, 0, 0), 0.008, cut=True)
    rim = []                    # (a rolled edge, just where the opening meets the hood)
    for e in np.linspace(0, 2 * math.pi, 49):
        r0, r1 = 0.02, 0.2
        for _ in range(30):
            r = (r0 + r1) / 2
            q = V(r * math.sin(e), r * math.cos(e), 0) + V(0, cc[1], 0)
            inside = 1 - (((q - hc) / hr)[:2] ** 2).sum()
            q[2] = hc[2] + hr[2] * math.sqrt(max(inside, 0.0))
            r0, r1 = (r, r1) if (((q - cc) / cr) ** 2).sum() < 1 and inside > 0 else (r0, r)
        rim.append(H + T @ q)
    hood.sweep(rim, 0.0105, None, (1, 0, 0), 0.004)
    b.D = np.minimum(b.D, hood.D)
    # arms and wide sleeves; the hands over her face
    for sx in (-1, 1):
        F = V(sx, 1, 1)
        sh, el, wr = V(0.168, 1.165, 0.0) * F, V(0.165, 0.985, 0.13) * F, V(0.058, 1.212, 0.2) * F
        b.sweep([sh, (sh + el) / 2 + V(0.012 * sx, 0, 0), el], [0.06, 0.058, 0.056], None, (1, 0, 0), 0.03)
        fore = wr - el
        b.sweep([el, el + fore * 0.45, el + fore * 0.86], [0.054, 0.05, 0.05], None, (1, 0, 0), 0.02)
        for i, g in enumerate((0.0, 0.17, 0.34, 0.5, 0.66, 0.8)):     # the sleeve hanging from her forearm, fold by fold
            p = el + fore * g
            drop = 0.1 + 0.27 * g
            c = spline([p, p + V(0.012 * sx, -drop * 0.5, 0.012), p + V((0.02 - 0.015 * (i % 2)) * sx, -drop, 0.0 + 0.012 * (i % 2))], 9)
            b.sweep(c, np.linspace(0.044, 0.027, 9), np.linspace(0.04, 0.019, 9), (0, 0, 1), 0.012)
        b.sweep([el + fore * 0.80, el + fore * 1.02], [0.031, 0.036], None, (1, 0, 0), 0.006, cut=True)     # (the sleeve's mouth)
        b.sweep([el + fore * 0.6, wr], [0.026, 0.021], None, (1, 0, 0), 0.002)
        U = unit(V(-0.2 * sx, 1.0, -0.2))
        N = unit(V(0.42 * sx, 0.1, 1.0) - U * (V(0.42 * sx, 0.1, 1.0) @ U))
        A = np.cross(U, N) * 1.0
        if A[0] * sx < 0:
            A = -A
        hand(b, wr, np.stack([A, U, N], 1), sx, 0.42, 1.14)
    angel_wing(b)
    # the halo: a ring standing on the back of her hood
    c = V(0, 1.522, 0.04)
    R = rx(0.3)
    a = np.linspace(0, 2 * math.pi, 57)
    b.sweep((np.stack([0.15 * np.sin(a), 0 * a, 0.15 * np.cos(a)], 1) @ R.T) + c, 0.0185, 0.0135, (0, 1, 0.3), 0.0, 3.0)
    b.sweep(spline([(0, 1.41, -0.05), (0, 1.49, -0.09), c + R @ V(0, 0, -0.15)], 8), 0.018, 0.015, (1, 0, 0), 0.02)
    b.hull([(x * 0.3, y, z * 0.27 + 0.02) for x, z in ((1, 0.4), (0.4, 1), (-0.4, 1), (-1, 0.4), (-1, -0.4), (-0.4, -1), (0.4, -1), (1, -0.4)) for y in (0.0, 0.1)]
           + [(x * 0.2, 1.24, z * 0.16 + 0.02) for x, z in ((1, 0.4), (0.4, 1), (-0.4, 1), (-1, 0.4), (-1, -0.4), (1, -0.4))])
    b.hull([(x * 0.13, y, z * 0.15 + 0.05) for x, z in ((1, 0.4), (0.4, 1), (-0.4, 1), (-1, 0.4), (-0.6, -1), (0.6, -1)) for y in (1.2, 1.5)])
    b.hull([(x, y, z) for x, y in ((0.05, 1.45), (0.24, 1.53), (0.4, 1.2), (0.37, 0.6), (0.2, 0.05), (-0.05, 1.45), (-0.24, 1.53), (-0.4, 1.2), (-0.37, 0.6), (-0.2, 0.05)) for z in (-0.13, -0.24)])
    return b, None, dict(floor=0.0, reaches=((0.015, 1.0), (0.04, 1.0), (0.11, 0.9)))


# ---------------------------------------------------------------- the resting demon (a gargoyle sat on the edge of his pedestal)

def bat_wing(b):
    """furled: the arm up from the shoulder blade to a clawed wrist, four long fingers folded down from it, the skin slack between them"""
    wrist = V(0.27, 1.32, -0.17)
    arm = spline([[0.075, 0.76, -0.13], [0.15, 0.93, -0.2], [0.225, 1.14, -0.21], wrist], 26)
    b.sweep(arm, np.interp(np.linspace(0, 1, 26), [0, 0.3, 0.55, 1], [0.045, 0.034, 0.03, 0.027]), None, (1, 0, 0), 0.02, mirror=True)
    b.egg(wrist, (0.036, 0.034, 0.034), None, 0.015, mirror=True)
    b.sweep(spline([wrist + V(0, 0.01, 0.005), wrist + V(0.012, 0.075, 0.012), wrist + V(0.002, 0.125, 0.045), wrist + V(-0.012, 0.135, 0.085)], 14), np.linspace(0.021, 0.003, 14), None, (1, 0, 0), 0.008, mirror=True)
    tips = [[(0.4, 0.98, -0.125), (0.43, 0.7, -0.1), (0.405, 0.42, -0.1)], [(0.385, 0.95, -0.19), (0.4, 0.6, -0.2), (0.345, 0.2, -0.19)],
            [(0.31, 0.9, -0.235), (0.3, 0.55, -0.265), (0.235, 0.1, -0.27)], [(0.225, 0.88, -0.25), (0.19, 0.55, -0.285), (0.12, 0.17, -0.3)]]
    bones = [spline([wrist] + [V(*q) for q in t], 24) for t in tips] + [spline([arm[14], (0.12, 0.72, -0.235), (0.075, 0.5, -0.25), (0.05, 0.28, -0.25)], 24)]
    for i in range(4):
        b.sweep(bones[i], np.interp(np.linspace(0, 1, 24), [0, 0.33, 0.36, 0.7, 1], [0.021, 0.015, 0.018, 0.012, 0.005]), None, (1, 0, 0), 0.006, mirror=True)
        # the skin: strips from bone to bone, hollowed between them, its lower edge cut in a scallop
        p, q = bones[i], bones[i + 1]
        m = 9
        for g in range(m):
            u = (g + 0.5) / m
            c = p * (1 - u) + q * u
            sag = 4 * u * (1 - u)
            across = q - p
            wide = np.linalg.norm(across, axis=1)
            n = np.cross(across, np.gradient(c, axis=0))
            n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-6)
            n *= np.sign(n[:, 2:3] + 1e-9) * -1
            keep = int(24 - 4.5 * sag)
            c = c - n * (sag * 0.024 * np.clip(wide / 0.1, 0.2, 1.0))[:, None]
            b.sweep(c[1:keep], np.maximum(wide[1:keep] / m * 0.75, 0.006), 0.0072, across[1:keep], 0.004, mirror=True)


def claw_hand(b, palm, B, s=1.0, curls=(0.5, 0.5, 0.5), claws=True):
    """a broad stone hand: B's columns across, along the fingers, out of its back"""
    A, U, N = B[:, 0], B[:, 1], B[:, 2]
    q = lambda a, u, n: np.asarray(palm) + (A * a + U * u + N * n) * s
    b.egg(q(0, 0.02, 0), (0.044 * s, 0.05 * s, 0.024 * s), B, 0.012)
    for i, c in enumerate(curls):
        a = (i - 1) * 0.031
        p = [q(a, 0.05, 0.004)]
        ang = 0.0
        for L in (0.036, 0.032, 0.026):
            ang += c
            p.append(p[-1] + (U * math.cos(ang) - N * math.sin(ang) + A * (i - 1) * 0.12) * L * s)
        b.sweep(spline(p, 12), np.linspace(0.0175, 0.013, 12) * s, None, A, 0.004)
        for g in (1, 2):
            b.egg(p[g] + N * 0.003 * s, (0.0175 * s,) * 3, None, 0.004)
        if claws:
            d = unit(p[-1] - p[-2])
            b.sweep(spline([p[-1] - d * 0.006, p[-1] + d * 0.018 * s, p[-1] + (d * 0.036 - N * 0.012) * s], 7), np.linspace(0.0115, 0.0015, 7) * s, None, A, 0.002)


def resting_demon():
    h = 0.0052 * FINE
    b = Block((-0.5, -0.34, -0.4), (0.5, 1.5, 0.5), h)
    # the lump of rock he sits on
    rock = Block.__new__(Block)
    rock.lo, rock.h, rock.n, rock.hulls, rock.D = b.lo, b.h, b.n, [], np.full(b.n, 9.0, dtype=np.float32)
    rock.egg((0, 0.02, -0.1), (0.31, 0.2, 0.25), None, 0.0, pw=2.6)
    for i in range(17):       # (split and split again: flat faces, sharp edges)
        g = i * 2.4
        n = unit(V(math.cos(g), 0.9 * ((i * 0.618) % 1.0) ** 1.5, math.sin(g)))
        off = 0.25 - 0.05 * ((i * 0.37) % 1.0) - 0.1 * n[1]
        rock.field(lambda X, Y, Z: off - ((X * n[0]) + (Y - 0.02) * n[1] + (Z + 0.1) * n[2]), (-0.4, -0.2, -0.4), (0.4, 0.3, 0.3), 0.006, cut=True)
    b.D = np.minimum(b.D, rock.D)
    b.field(lambda X, Y, Z: Y + 0.008, (-0.352, -0.34, -0.37), (0.352, 0.01, 0.38), 0.0, cut=True)     # (nothing inside the pedestal)
    # the trunk, leaning forward over his knees
    b.egg((0, 0.25, -0.13), (0.165, 0.12, 0.135), None, 0.02)
    b.sweep(spline([(0, 0.25, -0.12), (0, 0.42, -0.115), (0, 0.58, -0.06), (0, 0.72, 0.0)], 34), np.interp(np.linspace(0, 1, 34), [0, 0.35, 0.8, 1], [0.15, 0.135, 0.18, 0.15]), np.interp(np.linspace(0, 1, 34), [0, 0.35, 0.8, 1], [0.12, 0.11, 0.135, 0.11]), (1, 0, 0), 0.04)
    b.egg((0.08, 0.668, 0.075), (0.09, 0.052, 0.036), rx(0.3) @ rz(-0.2), 0.03, mirror=True)       # the breast
    for y, z in ((0.55, 0.055), (0.49, 0.02), (0.43, -0.005)):                                   # his stomach, in folds
        b.egg((0.04, y, z), (0.047, 0.031, 0.034), None, 0.012, mirror=True)
    b.egg((0.105, 0.72, -0.075), (0.075, 0.11, 0.055), rz(0.35), 0.03, mirror=True)               # shoulder blades
    for i in range(9):                                                                               # knobs down his back
        u = i / 8
        c = spline([(0, 0.85, -0.045), (0, 0.72, -0.13), (0, 0.55, -0.19), (0, 0.38, -0.235), (0, 0.22, -0.265)], 9)[i]
        b.egg(c, (0.019, 0.026, 0.023), None, 0.012)
    b.sweep([(0, 0.74, 0.0), (0, 0.86, 0.09)], [0.085, 0.074], None, (1, 0, 0), 0.03)
    b.egg((0.215, 0.755, 0.005), (0.078, 0.076, 0.078), None, 0.03, mirror=True)
    # legs: knees up, feet over the edge
    for sx in (-1, 1):
        F = V(sx, 1, 1)
        hip, knee, ank = V(0.105, 0.245, -0.07) * F, V(0.225, 0.475, 0.215) * F, V(0.185, 0.095, 0.215) * F
        b.sweep(spline([hip, (hip + knee) / 2 + V(0.012 * sx, -0.012, 0.0), knee], 28), np.interp(np.linspace(0, 1, 28), [0, 0.35, 0.85, 1], [0.098, 0.098, 0.066, 0.062]), None, (1, 0, 0), 0.025)
        b.egg(knee + V(0, 0.008, 0.016), (0.058, 0.056, 0.05), None, 0.02)
        b.sweep(spline([knee, (knee + ank) / 2 + V(0.012 * sx, 0.03, -0.028), ank], 28), np.interp(np.linspace(0, 1, 28), [0, 0.35, 0.8, 1], [0.056, 0.062, 0.037, 0.036]), None, (1, 0, 0), 0.016)
        b.sweep([knee + V(0, -0.02, 0.05), ank + V(0, 0.03, 0.03)], [0.012, 0.012], None, (1, 0, 0), 0.02)        # the shin's edge
        out = unit(V(0.32 * sx, 0, 1))
        heel = ank + V(0, -0.06, -0.035)
        b.sweep([heel, ank + V(0, -0.055, 0.03), ank + out * 0.11 + V(0, -0.068, 0)], [0.036, 0.044, 0.052], [0.034, 0.034, 0.024], unit(V(1, 0, -0.32 * sx)), 0.02)
        for i in range(3):
            d = unit(out + unit(V(1, 0, -0.32 * sx)) * (i - 1) * 0.36 )
            r0 = ank + out * 0.1 + unit(V(1, 0, -0.32 * sx)) * (i - 1) * 0.034 + V(0, -0.066, 0)
            c = spline([r0, r0 + d * 0.036 + V(0, 0.012, 0), r0 + d * 0.068 + V(0, -0.002, 0)], 8)
            b.sweep(c, np.linspace(0.0235, 0.019, 8), None, (1, 0, 0), 0.005)
            b.sweep(spline([c[-1], c[-1] + d * 0.028 + V(0, 0.004, 0), c[-1] + d * 0.052 + V(0, -0.022, 0)], 8), np.linspace(0.0155, 0.002, 8), None, (1, 0, 0), 0.002)
    # a strip of cloth from his belt, down between his knees
    a = np.linspace(0, 2 * math.pi, 33)
    b.sweep(np.stack([0.155 * np.sin(a), 0.335 + 0.03 * np.cos(a), -0.115 + 0.125 * np.cos(a)], 1), 0.021, 0.013, (0, 1, 0), 0.005)
    for i in range(5):
        x = (i - 2) * 0.034
        b.sweep(spline([(x * 0.8, 0.36, 0.015), (x, 0.24, 0.075), (x * 1.15, 0.13, 0.1), (x * 1.25, 0.035 + 0.02 * abs(i - 2), 0.12)], 12), np.linspace(0.021, 0.026, 12), np.linspace(0.013, 0.012, 12), (1, 0, 0), 0.005)
    # his left arm (x > 0): elbow on the knee, chin on the fist
    sh, el, fist = V(0.232, 0.75, 0.02), V(0.228, 0.562, 0.215), V(0.034, 0.79, 0.262)
    b.sweep(spline([sh, (sh + el) / 2 + V(0.022, 0.0, 0.0), el], 28), np.interp(np.linspace(0, 1, 28), [0, 0.4, 0.85, 1], [0.062, 0.062, 0.044, 0.045]), None, (1, 0, 0), 0.016)
    wr = fist + unit(el - fist) * 0.05
    b.sweep(spline([el, el + (wr - el) * 0.4 + V(0.012, 0, 0.006), wr], 28), np.interp(np.linspace(0, 1, 28), [0, 0.35, 1], [0.045, 0.049, 0.032]), None, (1, 0, 0), 0.01)
    U = unit(V(-0.42, 0.62, 0.16))
    N = unit(V(0.15, 0.1, 1.0) - U * (V(0.15, 0.1, 1.0) @ U))
    A = np.cross(U, N)
    b.egg(fist, (0.047, 0.044, 0.04), np.stack([A, U, N], 1), 0.012, pw=2.6)
    for i in range(4):        # knuckles and folded fingers
        k0 = fist + U * 0.028 + A * (i - 1.5) * 0.0235 + N * 0.026
        c = spline([k0, k0 + N * 0.02 - U * 0.02, k0 + N * 0.016 - U * 0.052, k0 - N * 0.006 - U * 0.058], 9)
        b.sweep(c, np.linspace(0.0152, 0.0125, 9), None, A, 0.003)
    b.sweep(spline([fist - A * 0.04 - U * 0.02 + N * 0.01, fist - A * 0.045 + U * 0.012 + N * 0.035, fist - A * 0.02 + U * 0.015 + N * 0.055], 8), np.linspace(0.016, 0.013, 8), None, U, 0.004)
    # his right arm: laid across the other knee, the hand hanging
    sh, el, wr = V(-0.232, 0.75, 0.02), V(-0.325, 0.545, 0.075), V(-0.222, 0.572, 0.268)
    b.sweep(spline([sh, (sh + el) / 2 + V(-0.02, 0, 0), el], 28), np.interp(np.linspace(0, 1, 28), [0, 0.4, 0.85, 1], [0.062, 0.06, 0.044, 0.043]), None, (1, 0, 0), 0.016)
    b.sweep(spline([el, (el + wr) / 2 + V(-0.012, 0.006, 0), wr], 28), np.interp(np.linspace(0, 1, 28), [0, 0.35, 1], [0.043, 0.047, 0.031]), None, (0, 1, 0), 0.01)
    U = unit(V(0.2, -0.62, 0.72))
    N = unit(V(0.0, 0.75, 0.65) - U * (V(0.0, 0.75, 0.65) @ U))
    claw_hand(b, wr + U * 0.03, np.stack([np.cross(U, N), U, N], 1), 1.0, (0.28, 0.2, 0.32))
    # the head: broad, heavy-browed, half asleep
    T = rx(0.16) @ rz(-0.07)
    H = V(0.012, 0.955, 0.165)
    P = lambda x, y, z: H + T @ V(x, y, z)
    b.egg(P(0, 0.03, -0.022), (0.106, 0.1, 0.115), T, 0.02)
    b.egg(P(0, -0.05, 0.035), (0.086, 0.062, 0.088), T, 0.025)                                    # jaws
    b.egg(P(0, -0.04, 0.088), (0.056, 0.042, 0.06), T, 0.02)                                      # muzzle
    b.egg(P(0, -0.098, 0.088), (0.04, 0.026, 0.036), T, 0.018)                                    # chin
    b.egg(P(0.068, -0.012, 0.06), (0.034, 0.026, 0.034), T, 0.018, mirror=False)
    b.egg(P(-0.068, -0.012, 0.06), (0.034, 0.026, 0.034), T, 0.018)
    b.sweep([P(0, 0.045, 0.092), P(0, 0.012, 0.118), P(0, -0.012, 0.145)], [0.019, 0.02, 0.026], None, T @ V(1, 0, 0), 0.012)     # the nose
    b.egg(P(0, -0.012, 0.148), (0.03, 0.019, 0.017), T, 0.008)
    for sx in (-1, 1):
        q = lambda x, y, z: P(x * sx, y, z)
        Q = T @ np.diag([sx, 1.0, 1.0])
        b.egg(q(0.024, -0.017, 0.142), (0.0145, 0.0125, 0.013), T, 0.005)
        b.egg(q(0.018, -0.024, 0.157), (0.0068, 0.0052, 0.01), T, 0.002, cut=True)               # nostrils
        b.egg(q(0.047, 0.022, 0.082), (0.029, 0.021, 0.03), T, 0.01, cut=True)                   # sockets
        b.egg(q(0.046, 0.019, 0.068), (0.0235, 0.0235, 0.0235), T, 0.001)                        # eyes, their lids half down
        lid = [q(0.046 + 0.0262 * math.cos(g), 0.019 + 0.0105 * math.sin(g) - 0.001, 0.068 + 0.0262 * math.sqrt(max(1 - math.cos(g) ** 2 * 0.92, 0.02)) * 0.93) for g in np.linspace(0.0, math.pi, 13)]
        for up, w in ((0.0, 0.0058), (0.006, 0.0062), (0.012, 0.006)):
            b.sweep(np.array(lid) + T @ V(0, up * 0.9, -up * 0.32), w, None, T @ V(0, 1, 0), 0.002)
        b.sweep([p + T @ V(0, -0.0235 + 0.007 * math.sin(g), -0.003) for p, g in zip(lid, np.linspace(0, math.pi, 13))], 0.0048, None, T @ V(0, 1, 0), 0.004)
        b.sweep(spline([q(0.006, 0.046, 0.112), q(0.035, 0.06, 0.112), q(0.072, 0.066, 0.088), q(0.102, 0.05, 0.045)], 14), np.interp(np.linspace(0, 1, 14), [0, 0.35, 1], [0.017, 0.0215, 0.012]), None, T @ V(0, 1, 0), 0.01)    # brows
        # the mouth: a long line, up at the corners; a fang over the lip
        b.sweep(spline([q(0, -0.058, 0.152), q(0.026, -0.0595, 0.144), q(0.05, -0.055, 0.118), q(0.072, -0.043, 0.086), q(0.08, -0.03, 0.07)], 16), np.linspace(0.0052, 0.004, 16), 0.012, T @ V(0, 1, 0), 0.003, cut=True)
        b.sweep([q(0.034, -0.068, 0.137), q(0.0345, -0.05, 0.146), q(0.0345, -0.036, 0.148)], [0.0082, 0.0065, 0.0015], None, T @ V(1, 0, 0), 0.001)
        b.sweep(spline([q(0.03, -0.006, 0.138), q(0.056, -0.024, 0.118), q(0.078, -0.052, 0.085)], 9), 0.004, 0.006, T @ V(0, 1, 0), 0.006, cut=True)   # the crease beside the nose
        # ears: long leaves, hollowed
        e = spline([q(0.094, 0.01, 0.005), q(0.15, 0.022, -0.02), q(0.205, 0.05, -0.05), q(0.248, 0.088, -0.075)], 14)
        w = np.interp(np.linspace(0, 1, 14), [0, 0.3, 1], [0.024, 0.036, 0.003])
        b.sweep(e, w, np.interp(np.linspace(0, 1, 14), [0, 1], [0.015, 0.006]), T @ V(-0.25 * sx, 1, 0.1), 0.006)
        b.sweep(e[2:11] + T @ V(0.004 * sx, 0.0, 0.016), w[2:11] * 0.6, 0.012, T @ V(-0.25 * sx, 1, 0.1), 0.004, cut=True)
        # horns: out of the brow, back and up, ringed
        hn = spline([q(0.056, 0.1, 0.022), q(0.094, 0.165, -0.004), q(0.148, 0.225, -0.045), q(0.178, 0.305, -0.058), q(0.158, 0.39, -0.022)], 40)
        b.sweep(hn, np.interp(np.linspace(0, 1, 40), [0, 0.12, 0.5, 0.85, 1], [0.036, 0.037, 0.028, 0.013, 0.002]), None, (1, 0, 0), 0.008,
                ribs=lambda s: 1.0 - 0.17 * np.clip(np.cos(s * 2 * math.pi / 0.026), 0, 1) ** 2 * (s < 0.27))
        b.sweep([q(0.04, 0.088, 0.05), q(0.07, 0.083, 0.05), q(0.093, 0.085, 0.015)], 0.01, None, (0, 1, 0), 0.012)
    for i in range(4):        # a low crest between them
        b.egg(P(0, 0.118 + 0.012 * math.sin(i), 0.055 - 0.045 * i), (0.012, 0.022, 0.024), T, 0.008)
    bat_wing(b)
    # the tail: round behind him, over the edge, its barb hanging down the front of the pedestal
    c = spline([(0, 0.17, -0.24), (-0.13, 0.05, -0.33), (-0.3, 0.03, -0.27), (-0.385, 0.03, -0.08), (-0.385, 0.03, 0.12), (-0.365, 0.028, 0.29), (-0.325, 0.012, 0.395), (-0.29, -0.07, 0.445), (-0.27, -0.17, 0.44), (-0.25, -0.23, 0.436)], 60)
    b.sweep(c, np.interp(np.linspace(0, 1, 60), [0, 0.2, 0.7, 1], [0.052, 0.034, 0.025, 0.017]), None, (1, 0, 0), 0.012)
    t = c[-1]
    b.sweep([t + V(-0.004, 0.02, 0), t + V(0.003, -0.02, 0.0), t + V(0.012, -0.085, -0.004)], [0.012, 0.05, 0.003], [0.013, 0.013, 0.006], (1, 0.12, 0), 0.004)
    ring8 = ((1, 0.4), (0.4, 1), (-0.4, 1), (-1, 0.4), (-1, -0.4), (-0.4, -1), (0.4, -1), (1, -0.4))
    b.hull([(x * 0.27, y, z * 0.3 - 0.0) for x, z in ring8 for y in (0.0, 0.5)])
    b.hull([(x * 0.29, 0.5, z * 0.24 + 0.05) for x, z in ring8] + [(x * 0.25, 0.8, z * 0.13 + 0.03) for x, z in ring8])
    b.hull([(x * 0.115, y, z * 0.14 + 0.16) for x, z in ring8 for y in (0.8, 1.07)])
    for sx in (-1, 1):
        b.hull([(sx * x, y, z) for x, y in ((0.06, 0.76), (0.27, 1.38), (0.43, 0.8), (0.36, 0.25), (0.1, 0.2)) for z in (-0.13, -0.27)])
    return b, None, dict(reaches=((0.013, 1.0), (0.035, 1.0), (0.1, 0.9)))


# ---------------------------------------------------------------- the cloth over the urn

URN_CLOTH = [[0.0, 0.185], [0.2, 0.196], [0.4, 0.21], [0.5, 0.203], [0.545, 0.186], [0.6, 0.145], [0.66, 0.096], [0.71, 0.07], [0.75, 0.056], [0.775, 0.036], [0.79, 0.012]]   # [y, how far out]


def urn_drape():
    b = Block((-0.27, -0.02, -0.27), (0.27, 0.82, 0.27), 0.0046 * FINE)
    line = PchipInterpolator(*np.array(URN_CLOTH).T)

    def cloth(X, Y, Z):
        r = np.sqrt(X * X + Z * Z)
        th = np.arctan2(X, Z)
        near = lambda c, w: np.exp(-((np.angle(np.exp(1j * (th - c)))) / w) ** 2)
        low = 0.47 - 0.27 * near(0.55, 0.5) - 0.17 * near(3.5, 0.45) + 0.03 * np.cos(3 * th + 1.0)
        hang = np.clip((0.62 - Y) / 0.5, 0, 1)
        f = pleats(th, Y, 21, 2.9, 0.9)
        amp = 0.008 + 0.03 * hang
        R = line(np.clip(Y, 0.0, 0.79)) + amp * (f - 0.62) + 0.012 * near(0.55, 0.7) * hang
        low = low - 0.03 * f
        d = np.maximum((r - R) * 0.8, (R - 0.019 - r) * 0.8)
        d = np.maximum(d, low - Y)
        return np.maximum(d, Y - 0.787)
    b.field(cloth, (-0.27, -0.02, -0.27), (0.27, 0.82, 0.27))
    b.egg((0, 0.768, 0), (0.04, 0.026, 0.04), None, 0.012)
    # a cord tied round its neck, two tassels
    a = np.linspace(0, 2 * math.pi, 41)
    for y in (0.672, 0.688):
        b.sweep(np.stack([0.096 * np.sin(a), np.full(41, y), 0.096 * np.cos(a)], 1), 0.0095, None, (0, 1, 0), 0.002, ribs=lambda s: 1.0 + 0.12 * np.cos(s * 2 * math.pi / 0.02))
    for th, y1 in ((-0.35, 0.4), (-0.62, 0.47)):
        o = lambda r, y: V(math.sin(th) * r, y, math.cos(th) * r)
        c = spline([o(0.1, 0.68), o(0.14, 0.63), o(0.2, 0.55), o(0.224, y1 + 0.03), o(0.226, y1)], 18)
        b.sweep(c, 0.0078, None, (1, 0, 0), 0.002, ribs=lambda s: 1.0 + 0.12 * np.cos(s * 2 * math.pi / 0.02))
        b.egg(c[-1], (0.0145, 0.016, 0.0145), None, 0.002)
        b.sweep([c[-1] + V(0, -0.012, 0), c[-1] + V(0, -0.055, 0)], [0.01, 0.0185], None, (1, 0, 0), 0.002)
    return b, None, dict(reaches=((0.01, 1.0), (0.028, 1.0), (0.07, 0.9)))


# ---------------------------------------------------------------- the lettering: letters drawn as strokes, cut with a V

CAPS = {   # each letter in a box 1 high: its width, then its strokes: (thick 1 or thin 0, points...); a number pair is a point
    "A": (0.8, [(0, (0.04, 0), (0.4, 1)), (1, (0.4, 1), (0.76, 0)), (0, (0.18, 0.36), (0.62, 0.36))]),
    "D": (0.8, [(1, (0.12, 0), (0.12, 1)), (0, (0.12, 1), (0.38, 1), (0.62, 0.9), (0.74, 0.68), (0.76, 0.5), (0.74, 0.32), (0.62, 0.1), (0.38, 0), (0.12, 0)), (1, (0.73, 0.66), (0.75, 0.5), (0.73, 0.34))]),
    "E": (0.62, [(1, (0.12, 0), (0.12, 1)), (0, (0.12, 1), (0.56, 1), (0.56, 0.9)), (0, (0.12, 0.52), (0.46, 0.52)), (0, (0.12, 0), (0.58, 0), (0.58, 0.11))]),
    "G": (0.86, [(0, (0.76, 0.82), (0.62, 0.96), (0.45, 1), (0.25, 0.92), (0.1, 0.7), (0.07, 0.5), (0.1, 0.3), (0.25, 0.08), (0.45, 0), (0.62, 0.03), (0.76, 0.12)), (1, (0.1, 0.68), (0.07, 0.5), (0.1, 0.32)), (1, (0.76, 0.04), (0.76, 0.42)), (0, (0.56, 0.42), (0.86, 0.42))]),
    "H": (0.84, [(1, (0.12, 0), (0.12, 1)), (1, (0.72, 0), (0.72, 1)), (0, (0.12, 0.52), (0.72, 0.52))]),
    "I": (0.26, [(1, (0.13, 0), (0.13, 1))]),
    "J": (0.42, [(1, (0.28, 1), (0.28, 0.2)), (0, (0.28, 0.24), (0.25, 0.08), (0.15, -0.02), (0.03, 0.0))]),
    "L": (0.6, [(1, (0.12, 0), (0.12, 1)), (0, (0.12, 0), (0.56, 0), (0.56, 0.12))]),
    "M": (0.96, [(0, (0.12, 0), (0.14, 1)), (1, (0.14, 1), (0.48, 0.12)), (0, (0.48, 0.12), (0.82, 1)), (1, (0.82, 1), (0.84, 0))]),
    "N": (0.84, [(0, (0.12, 0), (0.12, 1)), (1, (0.12, 1), (0.72, 0)), (0, (0.72, 0), (0.72, 1))]),
    "O": (0.9, [(0, (0.45, 0), (0.63, 0.06), (0.77, 0.22), (0.83, 0.5), (0.77, 0.78), (0.63, 0.94), (0.45, 1), (0.27, 0.94), (0.13, 0.78), (0.07, 0.5), (0.13, 0.22), (0.27, 0.06), (0.45, 0)), (1, (0.79, 0.3), (0.83, 0.5), (0.79, 0.7)), (1, (0.11, 0.3), (0.07, 0.5), (0.11, 0.7))]),
    "P": (0.66, [(1, (0.12, 0), (0.12, 1)), (0, (0.12, 1), (0.38, 1), (0.55, 0.92), (0.61, 0.74), (0.55, 0.56), (0.38, 0.48), (0.12, 0.48)), (1, (0.59, 0.82), (0.61, 0.74), (0.59, 0.66))]),
    "R": (0.76, [(1, (0.12, 0), (0.12, 1)), (0, (0.12, 1), (0.36, 1), (0.53, 0.93), (0.59, 0.76), (0.53, 0.59), (0.36, 0.51), (0.12, 0.51)), (1, (0.36, 0.51), (0.72, 0))]),
    "S": (0.62, [(0, (0.52, 0.84), (0.42, 0.97), (0.28, 1), (0.13, 0.93), (0.08, 0.77), (0.14, 0.62), (0.3, 0.53), (0.46, 0.43), (0.54, 0.28), (0.49, 0.1), (0.33, 0), (0.17, 0.02), (0.06, 0.16)), (1, (0.12, 0.65), (0.3, 0.53), (0.49, 0.4))]),
    "T": (0.76, [(1, (0.38, 0), (0.38, 1)), (0, (0.04, 0.89), (0.04, 1), (0.72, 1), (0.72, 0.89))]),
    "U": (0.82, [(1, (0.12, 1), (0.12, 0.3)), (0, (0.12, 0.34), (0.16, 0.14), (0.28, 0.02), (0.42, 0), (0.56, 0.03), (0.67, 0.15), (0.7, 0.34), (0.7, 1))]),
    "V": (0.78, [(1, (0.04, 1), (0.4, 0)), (0, (0.4, 0), (0.74, 1))]),
    "W": (1.12, [(1, (0.04, 1), (0.32, 0)), (0, (0.32, 0), (0.56, 0.9)), (1, (0.56, 0.9), (0.8, 0)), (0, (0.8, 0), (1.08, 1))]),
    "Y": (0.76, [(1, (0.04, 1), (0.38, 0.5)), (0, (0.72, 1), (0.38, 0.5)), (1, (0.38, 0.5), (0.38, 0))]),
    "'": (0.22, [(1, (0.13, 1), (0.09, 0.82))]), " ": (0.42, []),
}
SERIFS = {   # where a short bar crosses the end of a stroke
    "A": [(0.04, 0), (0.76, 0)], "D": [(0.12, 0), (0.12, 1)], "E": [(0.12, 0), (0.12, 1)], "H": [(0.12, 0), (0.12, 1), (0.72, 0), (0.72, 1)], "I": [(0.13, 0), (0.13, 1)],
    "J": [(0.28, 1)], "L": [(0.12, 0), (0.12, 1)], "M": [(0.12, 0), (0.84, 0)], "N": [(0.12, 0), (0.08, 1), (0.72, 1)], "P": [(0.12, 0), (0.12, 1)], "R": [(0.12, 0), (0.12, 1), (0.74, 0)],
    "T": [(0.38, 0)], "U": [(0.12, 1), (0.7, 1)], "V": [(0.04, 1), (0.74, 1)], "W": [(0.04, 1), (1.08, 1)], "Y": [(0.04, 1), (0.72, 1), (0.38, 0)]}
SHEET = (2048, 1024)
CELLS = {   # name: [left, top, wide, high in pixels], lines of [text, middle down (0..1), cap height (0..1 of the cell's height)]
    "halo_face": ([0, 0, 580, 840], [["GONE UP", 0.6, 0.088], ["LOVELY VIEW", 0.735, 0.05]]),       # (a whole front face each)
    "horns_face": ([590, 0, 560, 840], [["GONE DOWN", 0.61, 0.062], ["IT'S A", 0.725, 0.043], ["DRY HEAT", 0.81, 0.043]]),
    "stood": ([1160, 0, 300, 430], [["STOOD", 0.22, 0.128], ["VERY", 0.48, 0.128], ["STILL", 0.74, 0.128]]),
    "sadly_missed": ([1160, 440, 520, 280], [["SADLY", 0.29, 0.27], ["MISSED", 0.71, 0.27]]),
    "just_resting": ([1480, 0, 520, 280], [["JUST", 0.29, 0.25], ["RESTING", 0.71, 0.25]]),
    "rest_easy": ([1480, 300, 560, 110], [["REST EASY", 0.5, 0.6]]),
    "sleeping_in": ([0, 860, 800, 140], [["SLEEPING IN", 0.5, 0.62]]),
    "still_warm": ([820, 860, 800, 140], [["STILL WARM", 0.5, 0.62]]),
}


def cut(im, pts, w):
    """a V-cut along pts, half as wide as w, deepest in its middle (0..1)"""
    pts = np.asarray(pts, dtype=np.float64)
    for a, b in zip(pts[:-1], pts[1:]):
        lo = np.maximum(np.floor(np.minimum(a, b) - w - 2), 0).astype(int)
        hi = np.minimum(np.ceil(np.maximum(a, b) + w + 2), [im.shape[1], im.shape[0]]).astype(int)
        if (hi <= lo).any():
            continue
        X, Y = np.meshgrid(np.arange(lo[0], hi[0]) + 0.5, np.arange(lo[1], hi[1]) + 0.5)
        t = b - a
        u = np.clip(((X - a[0]) * t[0] + (Y - a[1]) * t[1]) / max(t @ t, 1e-9), 0, 1)
        d = np.hypot(X - a[0] - u * t[0], Y - a[1] - u * t[1])
        part = im[lo[1]:hi[1], lo[0]:hi[0]]
        np.maximum(part, np.clip((w - d) / w * 1.25, 0, 1), out=part)


def letters():
    im = np.zeros((SHEET[1], SHEET[0]), dtype=np.float64)
    for name, (box, lines) in CELLS.items():
        x0, y0, W, H = box
        for text, mid, tall in lines:
            h = tall * H
            gap = 0.13
            wide = sum(CAPS[c][0] + gap for c in text) - gap
            x = x0 + W / 2 - wide * h / 2
            foot = y0 + mid * H + h / 2
            for c in text:
                w, strokes = CAPS[c]
                P = lambda q: (x + q[0] * h, foot - q[1] * h)
                for heavy, *pts in strokes:
                    if len(pts) > 4:
                        pts = spline(pts, len(pts) * 5)
                    cut(im, [P(q) for q in pts], (0.082 if heavy else 0.05) * h)
                for q in SERIFS.get(c, ()):
                    cut(im, [P((q[0] - 0.12, q[1])), P((q[0] + 0.12, q[1]))], 0.036 * h)
                x += (w + gap) * h
    # a crack: straight stretches, a few branches, dying out
    x0, y0, W, H = CELLS["horns_face"][0]
    rng = np.random.default_rng(5)

    def crack(p, ang, length, w):
        gone = 0.0
        while gone < length:
            step = rng.uniform(14, 40)
            turn = ang + rng.uniform(-0.6, 0.6)
            q = p + V(math.cos(turn), math.sin(turn)) * step
            cut(im, [p, q], max(w * (1 - gone / length), 1.3))
            gone += step
            p = q
            if w > 3 and rng.random() < 0.3:
                crack(p, ang + rng.choice([-1, 1]) * rng.uniform(0.6, 1.0), length * 0.22, w * 0.5)
    keep = im.copy()
    crack(V(x0 + W - 1, y0 + 292), 2.72, 400, 6.5)      # (from a nick in its right edge, in behind the flame)
    crack(V(x0 + 1, y0 + 640), 0.75, 190, 4.0)
    outside = np.ones_like(im, bool)
    outside[y0:y0 + H, x0:x0 + W] = False
    im = np.where(outside, keep, im)
    os.makedirs(OUT, exist_ok=True)
    Image.fromarray((im * 255).astype(np.uint8)).save(os.path.join(OUT, "letters.png"))
    with open(os.path.join(OUT, "letters.json"), "w") as fh:
        json.dump({n: [b[0] / SHEET[0], b[1] / SHEET[1], (b[0] + b[2]) / SHEET[0], (b[1] + b[3]) / SHEET[1]] for n, (b, _) in CELLS.items()}, fh)
    print("letters:", json.dumps({n: [round(v, 5) for v in (b[0] / SHEET[0], b[1] / SHEET[1], (b[0] + b[2]) / SHEET[0], (b[1] + b[3]) / SHEET[1])] for n, (b, _) in CELLS.items()}))


PIECES = {"wings_and_halo": wings_and_halo, "winged_halo": winged_halo, "horns_and_flame": horns_and_flame, "small_flame": small_flame,
          "mourning_angel": mourning_angel, "resting_demon": resting_demon, "urn_drape": urn_drape}
VIEWS = {n: ((0, 0), (40, 5), (90, 0), (180, 0)) for n in ("mourning_angel", "resting_demon", "urn_drape")}


def main():
    global FINE
    if "--rough" in sys.argv:
        FINE = 1.5
    names = [a for a in sys.argv[1:] if not a.startswith("--")] or list(PIECES)
    if "letters" in names or len(names) == len(PIECES):
        letters()
    for n in names:
        if n == "letters":
            continue
        zoom = next((json.loads(a[7:]) for a in sys.argv if a.startswith("--zoom=")), None)
        b, keep, more = PIECES[n]()
        b.D = gaussian_filter(np.clip(b.D, -0.6, 0.6), 0.55)   # (the seams between a bar's straight stretches rubbed out)
        look(n, b, VIEWS.get(n, ((0, 0), (32, 12))), frame=zoom)
        if "--look" not in sys.argv:
            save(n, b, keep=keep, **more)


if __name__ == "__main__":
    main()
