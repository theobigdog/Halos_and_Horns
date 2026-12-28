# Sculpts Ash Island's stone (scripts/ash_rock.gd): the outcrops, the ledges, the leaning stack and the great petrified tree;
# and its burnt trees (ash_wood.py, drawn by scripts/ash_wood.gd).
# Each is one solid body of rock described by its distance to the surface, cut by bedding planes and joints the way rock breaks,
# then skinned with triangles; what is finer than a triangle (chips, cracks, grain) goes into a picture of its own. Needs numpy,
# scipy, pillow and torch (a graphics card helps: C:\devtools\imagegen\venv has them). From the project folder:
#   python tools/ash_sculpt.py shape [piece ...]     -> tools/previews/ash_raw/PIECE.bin, PIECE_solid.bin, PIECE.json
#   godot --headless -s res://tools/ash_bake.gd      -> assets/ash/PIECE.res + PIECE_solid.res, and PIECE_uv.bin for the next step
#   python tools/ash_sculpt.py paint [piece ...]     -> tools/previews/ash_raw/PIECE_n.png, PIECE_c.png (and grain_n.png)
#   godot --headless -s res://tools/ash_bake.gd -- --pictures     -> assets/ash/PIECE_n.res, PIECE_c.res, grain.res
# PIECE_n.png: rgb which way the surface faces (the piece's own axes), a how open it is to the sky.
# PIECE_c.png: r how light the stone is, g ash lying on it, b rust, a (tree) how hot.
# The grain comes from three pictures made on the PC's own graphics card (SDXL): tools/ash_grain/*.jpg.
# +y up, the origin on the ground in the middle, metres. Every size here is a first guess.
import json
import math
import os
import sys

import numpy as np
import torch
from PIL import Image
from scipy.ndimage import distance_transform_edt, gaussian_filter
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from swamp_sculpt import skin, spline  # noqa: E402

RAW = os.path.join(HERE, "previews", "ash_raw")
OUT = os.path.join(HERE, "..", "assets", "ash")
DEV = "cuda" if torch.cuda.is_available() else "cpu"
BIG = 9.0
torch.set_grad_enabled(False)


def T(a):
    return torch.as_tensor(np.asarray(a), dtype=torch.float32, device=DEV)


def sm(a, b, x):
    t = ((x - a) / (b - a)).clamp(0, 1)
    return t * t * (3 - 2 * t)


def smin(a, b, k):
    h = (k - (a - b).abs()).clamp(min=0) / k
    return torch.minimum(a, b) - h * h * h * k / 6


def smax(a, b, k):
    return -smin(-a, -b, k)


# ---------------------------------------------------------------- noise

def _i32(k):
    return k - (1 << 32) if k >= 1 << 31 else k


_K = [_i32(k) for k in (1597334677, 3812015801, 2798796415, 1103515245, 2654435761)]
_K2, _K3 = _i32(2246822519), _i32(3266489917)


def hsh(*ii):
    """whole numbers -> 0..1"""
    h = 0
    for i, k in zip(ii, _K):
        h = (i * k) ^ h
    h = (h ^ ((h >> 15) & 0x1FFFF)) * _K2
    h = (h ^ ((h >> 13) & 0x7FFFF)) * _K3
    h = h ^ ((h >> 16) & 0xFFFF)
    return (h & 0xFFFFFF).float() / 16777215.0


def noise(P, seed=0):
    """soft lumps, -1..1"""
    i = torch.floor(P)
    f = P - i
    f = f * f * f * (f * (f * 6 - 15) + 10)
    i = i.int()
    s = torch.full_like(i[:, 0], seed)
    r = 0
    for a in (0, 1):
        for b in (0, 1):
            for c in (0, 1):
                w = (f[:, 0] if a else 1 - f[:, 0]) * (f[:, 1] if b else 1 - f[:, 1]) * (f[:, 2] if c else 1 - f[:, 2])
                r = r + w * hsh(i[:, 0] + a, i[:, 1] + b, i[:, 2] + c, s)
    return r * 2 - 1


def fbm(P, seed=0, n=3):
    r, a, t = 0, 1.0, 0.0
    for o in range(n):
        r = r + a * noise(P * 2.03 ** o + 7.3 * o, seed + o)
        t += a
        a *= 0.5
    return r / t


def cells2(q, k, seed, jit=0.78):
    """the cell of a broken-up plane a point is in: how far from its edge (cells), its four numbers, the way from its middle.
    k: a whole number per point that shuffles the pattern"""
    i = torch.floor(q)
    f = q - i
    i = i.int()
    s = torch.full_like(k, seed)
    best = torch.full_like(q[:, 0], BIG)
    rel = torch.zeros_like(q)
    who = torch.zeros_like(i)
    off = []
    for y in (-1, 0, 1):
        for x in (-1, 0, 1):
            gx, gy = i[:, 0] + x, i[:, 1] + y
            o = torch.stack([x + 0.5 + (hsh(gx, gy, k, s) - 0.5) * jit, y + 0.5 + (hsh(gx, gy, k, s + 1) - 0.5) * jit], -1) - f
            off.append(o)
            d = (o * o).sum(-1)
            near = d < best
            best = torch.where(near, d, best)
            rel = torch.where(near[:, None], o, rel)
            who = torch.where(near[:, None], torch.stack([gx, gy], -1), who)
    e = torch.full_like(best, BIG)
    for o in off:
        df = o - rel
        l = df.norm(dim=-1)
        e = torch.where(l > 1e-4, torch.minimum(e, ((o + rel) * 0.5 * df).sum(-1) / l.clamp(min=1e-4)), e)
    r = [hsh(who[:, 0], who[:, 1], k, s + 2 + n) for n in range(5)]
    return e, r, -rel


def cells3(p, seed, jit=0.85):
    i = torch.floor(p)
    f = p - i
    i = i.int()
    s = torch.full_like(i[:, 0], seed)
    best = torch.full_like(p[:, 0], BIG)
    rel = torch.zeros_like(p)
    who = torch.zeros_like(i)
    off = []
    for z in (-1, 0, 1):
        for y in (-1, 0, 1):
            for x in (-1, 0, 1):
                g = (i[:, 0] + x, i[:, 1] + y, i[:, 2] + z)
                o = torch.stack([x + 0.5 + (hsh(*g, s) - 0.5) * jit, y + 0.5 + (hsh(*g, s + 1) - 0.5) * jit, z + 0.5 + (hsh(*g, s + 2) - 0.5) * jit], -1) - f
                off.append(o)
                d = (o * o).sum(-1)
                near = d < best
                best = torch.where(near, d, best)
                rel = torch.where(near[:, None], o, rel)
                who = torch.where(near[:, None], torch.stack(g, -1), who)
    e = torch.full_like(best, BIG)
    for o in off:
        df = o - rel
        l = df.norm(dim=-1)
        e = torch.where(l > 1e-4, torch.minimum(e, ((o + rel) * 0.5 * df).sum(-1) / l.clamp(min=1e-4)), e)
    r = [hsh(who[:, 0], who[:, 1], who[:, 2], s + 3 + n) for n in range(4)]
    return e, r, -rel


# ---------------------------------------------------------------- rock

def scallop(p, seed, jit=0.9):
    """how far to the nearest of a scatter of points: hollows with sharp ridges between, as stone chips"""
    i = torch.floor(p)
    f = p - i
    i = i.int()
    s = torch.full_like(i[:, 0], seed)
    best = torch.full_like(p[:, 0], BIG)
    for z in (-1, 0, 1):
        for y in (-1, 0, 1):
            for x in (-1, 0, 1):
                g = (i[:, 0] + x, i[:, 1] + y, i[:, 2] + z)
                o = torch.stack([x + 0.5 + (hsh(*g, s) - 0.5) * jit, y + 0.5 + (hsh(*g, s + 1) - 0.5) * jit, z + 0.5 + (hsh(*g, s + 2) - 0.5) * jit], -1) - f
                best = torch.minimum(best, (o * o).sum(-1) + 0.12 * hsh(*g, s + 3))
    return best.sqrt()


def broken(P, seed, size=0.55, deep=0.11):
    """the finer breakage every face of stone has: shallow hollows where chips came away, sharp ridges between them"""
    w = torch.stack([noise(P * 1.6, seed + 40), noise(P * 1.6 + 11, seed + 41), noise(P * 1.6 + 23, seed + 42)], -1)
    q = P + w * 0.13
    a = 0.55 - scallop(q / T([size * 1.3, size * 0.7, size * 1.3]), seed)
    b = 0.55 - scallop(q / T([size * 0.45, size * 0.27, size * 0.45]) + 5.0, seed + 7)
    much = 0.35 + 0.65 * sm(-0.35, 0.4, w[:, 0])      # (worn smooth in places)
    return a * deep + b * deep * 0.34 * much


class Beds:
    """Layered rock: a stack of beds, never quite level or even, each broken by its own joints into blocks that weathered back
    by different amounts. plan(P, k) -> metres outside bed k's outline."""
    def __init__(self, seed, cuts, dip=(0.0, 0.0), wave=0.05, cell=(0.7, 1.7)):
        self.seed, self.cuts, self.dip, self.wave = seed, cuts, dip, wave
        g = np.random.default_rng(seed)
        n = len(cuts) - 1
        self.inset = np.zeros(n)
        self.soft = np.zeros(n)              # 1: a thinly leaved bed that weathers back
        self.cell = g.uniform(cell[0], cell[1], n)
        self.lean = g.uniform(-0.3, 0.3, (n, 2))
        self.joint = np.arange(n) * 7
        for k in range(1, n):                # (some joints run on through two beds)
            if g.random() < 0.45:
                self.joint[k] = self.joint[k - 1]
                self.cell[k] = self.cell[k - 1]
                self.lean[k] = self.lean[k - 1]

    def bed(self, P):
        X, Y, Z = P[:, 0], P[:, 1], P[:, 2]
        q = torch.stack([X * 0.42, Y * 0.3, Z * 0.42], -1)
        return Y + self.dip[0] * X + self.dip[1] * Z + self.wave * (noise(q, self.seed + 9) + 0.35 * noise(q * 3.1, self.seed + 10))

    def dist(self, R, plan, block=0.13, miss=0.14, top_k=0.06, rough=1.0):
        P = R[:, :3]
        b = self.bed(P)
        w1 = torch.stack([fbm(P * T([0.9, 0.5, 0.9]), self.seed + 5, 2), fbm(P * T([0.9, 0.5, 0.9]) + 9, self.seed + 6, 2)], -1) * 0.22
        best = torch.full_like(b, BIG)
        chips = broken(P, self.seed + 100) * rough
        # how open the joints are, and how far back the soft beds went, here
        open_ = sm(-0.45, 0.35, fbm(P * 0.75, self.seed + 12, 2))
        back = 0.1 + 1.15 * sm(-0.5, 0.5, fbm(P * T([0.6, 0.2, 0.6]), self.seed + 13, 2))
        n = len(self.cuts) - 1
        for k in range(n):
            lo, hi = self.cuts[k], self.cuts[k + 1]
            m = torch.nonzero((b > lo - 0.32) & ((b < hi + 0.28) if k < n - 1 else (b < 1e9)))[:, 0]
            if not len(m):
                continue
            Q, bb, op = P[m], b[m], open_[m]
            c = float(self.cell[k])
            mid = (lo + hi) * 0.5
            xz = Q[:, [0, 2]] + w1[m] + (bb - mid)[:, None] * T(self.lean[k])
            kk = torch.full((len(Q),), int(self.joint[k]), dtype=torch.int32, device=P.device)
            e, r, rel = cells2(xz / c * T([1.0, 1.25]) + 0.37 * self.joint[k], kk, self.seed + 20)
            e = e * c * 0.9
            soft = float(self.soft[k])
            p = plan(R[m], k) + float(self.inset[k]) * (back[m] if soft > 0 else 1.0)
            blk = (r[0] - 0.42) * 2 * block * (1 - 0.6 * soft)
            blk = blk + ((rel * torch.stack([r[1] - 0.5, r[2] - 0.5], -1)).sum(-1) * c + (bb - mid) * (r[3] - 0.5)) * 0.5
            blk = torch.where(r[4] < miss, blk + 0.10 + 0.2 * r[3], blk)       # (a block gone)
            p = p + blk * sm(0.0, 0.07, e) + 0.06 * op * (1 - (e / 0.13).clamp(0, 1)) ** 2 + 0.08 * op * (1 - sm(0.004, 0.035, e))
            if soft > 0:             # its leaves
                u = bb / 0.075 + 1.3 * noise(Q * T([0.9, 2.0, 0.9]), self.seed + 31)
                f = u - torch.floor(u)
                lk = torch.floor(u).int()
                p = p + soft * ((hsh(lk, lk * 0 + k) - 0.5) * 0.08 * sm(0.0, 0.3, torch.minimum(f, 1 - f)) + 0.02 * (1 - sm(0.0, 0.25, torch.minimum(f, 1 - f))))
            top = k == n - 1
            rise = 0.0 if top else (0.05 * (r[1] - 0.5) * 2 + (rel * torch.stack([r[2] - 0.5, r[3] - 0.5], -1)).sum(-1) * c * 0.16) * sm(0.0, 0.06, e)     # each block's top its own height and tilt
            t = bb - hi - rise + op * (0.03 * (1 - (e / 0.10).clamp(0, 1)) ** 2 + 0.06 * (1 - sm(0.004, 0.028, e)))
            d = smax(p + chips[m], t + chips[m] * 0.3, top_k)
            d = torch.maximum(d, lo - 0.12 - bb)
            best[m] = smin(best[m], d, 0.05)
        return best


_heaps = {}


def stones(P, lst, seed=0):
    """angular fallen stones: [middle, half sizes, turn (3 angles), number]"""
    key = str([lst[0], len(lst)]) + str(lst[-1])
    if key not in _heaps:
        C, R, W, far = [], [], [], []
        for c, h, turn, n in lst:
            g = np.random.default_rng(n * 13 + 5)
            B = turned(*turn)
            nr = [np.eye(3)[i % 3] * (1 if i < 3 else -1) + g.normal(0, 0.16, 3) for i in range(6)] + [g.normal(0, 1, 3) for _ in range(7)]
            nr = np.array([a / np.linalg.norm(a) for a in nr])
            C.append(c)
            R.append(nr @ B.T)
            W.append(np.abs(nr * np.asarray(h)).sum(1) * np.array([0.78] * 6 + [g.uniform(0.62, 0.80) for _ in range(7)]))
            far.append(max(h) * 1.7)
        _heaps[key] = [T(C), T(R), T(W), T(far)]
    C, R, W, far = _heaps[key]
    best = torch.full_like(P[:, 0], BIG)
    near = torch.cdist(P, C) - far
    m = torch.nonzero(near.min(dim=1).values < 0.25)[:, 0]
    if not len(m):
        return best
    Q = P[m]
    d = torch.full_like(Q[:, 0], BIG)
    for i in near[m].topk(min(2, len(C)), dim=1, largest=False).indices.T:       # (the two nearest)
        q = torch.einsum("nij,nj->ni", R[i], Q - C[i]) - W[i]
        d = torch.minimum(d, 0.012 * torch.logsumexp(q / 0.012, dim=1) - 0.008)
    best[m] = d + broken(Q, seed + 60, 0.22, 0.03)
    return best


def turned(ax, ay, az):
    cx, sx, cy, sy, cz, sz = math.cos(ax), math.sin(ax), math.cos(ay), math.sin(ay), math.cos(az), math.sin(az)
    return np.array([[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]]) @ np.array([[1, 0, 0], [0, cx, -sx], [0, sx, cx]]) @ np.array([[cz, -sz, 0], [sz, cz, 0], [0, 0, 1]])


def boxy(X, Z, hx, hz, corner):
    """metres outside a rectangle with cut-off corners: corner = how much of each (++, -+, --, +-)"""
    qx, qz = X.abs() - hx, Z.abs() - hz
    d = torch.minimum(torch.maximum(qx, qz), torch.zeros_like(qx)) + torch.stack([qx.clamp(min=0), qz.clamp(min=0)], -1).norm(dim=-1)
    for (sx, sz), c in zip(((1, 1), (-1, 1), (-1, -1), (1, -1)), corner):
        n = np.array([sx * c[0], sz * c[1]])
        l = np.linalg.norm(n)
        d = smax(d, (X * float(n[0]) + Z * float(n[1])) / float(l) - float((hx * c[0] + hz * c[1]) / l - c[2]), 0.25)
    return d


# ---------------------------------------------------------------- the pieces

class Piece:
    """name, box, h (grid, m), tex (picture size), field(P) -> distance, solid(): hulls, or None and solid_field"""
    grain = "rock"
    floor = -0.02
    tris = 6000
    solid_tris = 0
    tex = 1024
    coarser = (2, 4, 6)
    shut = 0.0
    ao = 1.6

    def hulls(self):
        return []

    def solid_field(self, D, h):
        return D


SIZES = {"slab_ledge_low": (5.0, 0.9, 3.5), "slab_ledge_mid": (5.0, 1.8, 3.5), "slab_ledge_high": (5.5, 3.4, 4.0),
         "slab_mound_small": (3.0, 0.9, 2.6), "slab_mound_large": (6.5, 2.2, 5.5), "stone_pillar_leaning": (3.0, 8.0, 3.0)}


class Ledge(Piece):
    """An outcrop with a level top: hard beds standing out over soft ones, joints down its faces, stones fallen at its foot.
    Everything stays inside the old box; the top is where it was."""
    shut = 0.04
    #         where its beds part, how far back each is, which are soft; its dip; triangles; number; corners (++, -+, --, +-)
    HOW = {"slab_ledge_low": ([-0.5, 0.26, 0.47, 1.5], [0.05, 0.14, 0.06], [1], (0.05, -0.04), 3600, 410,
                              [(1, 1.2, 0.45), (1.5, 1, 0.6), (1, 1, 0.4), (1, 1.6, 0.55)]),
           "slab_ledge_mid": ([-0.7, 0.20, 0.36, 1.02, 1.26, 2.6], [0.04, 0.12, 0.07, 0.15, 0.10], [1, 3], (0.09, 0.05), 5200, 521,
                              [(1, 1.7, 0.55), (1, 1, 0.42), (1.4, 1, 0.6), (1, 1, 0.4)]),
           "slab_ledge_high": ([-0.9, 0.42, 0.66, 1.62, 1.92, 2.62, 2.80, 4.4], [0.03, 0.12, 0.08, 0.16, 0.11, 0.17, 0.12], [1, 3, 5], (-0.10, 0.07), 8000, 633,
                               [(1.3, 1, 0.6), (1, 1.5, 0.65), (1, 1, 0.5), (1.6, 1, 0.6)])}

    def __init__(self, name):
        self.name = name
        self.w, self.t, self.l = SIZES[name]
        self.lo, self.hi, self.h = (-self.w / 2 - 0.1, -0.12, -self.l / 2 - 0.1), (self.w / 2 + 0.1, self.t + 0.14, self.l / 2 + 0.1), 0.032
        cuts, inset, soft, dip, self.tris, self.seed, self.corner = self.HOW[name]
        self.beds = Beds(self.seed, cuts, dip, 0.11)
        self.beds.inset[:] = inset
        self.beds.soft[soft] = 1.0
        g = np.random.default_rng(self.seed + 1)
        self.fallen = []
        n = {"slab_ledge_low": 30, "slab_ledge_mid": 34, "slab_ledge_high": 40}[name]
        for i in range(n):   # (they lie at its foot, inside the box, more of them on some sides)
            a = (i + g.uniform(-0.6, 0.6)) / n * 2 * math.pi
            e = np.array([math.cos(a), math.sin(a)])
            e = e / max(abs(e[0]) / (self.w / 2 - 0.13), abs(e[1]) / (self.l / 2 - 0.13))
            s = 0.06 + 0.19 * g.random() ** 2.0
            h = (s * g.uniform(0.9, 1.6), s * g.uniform(0.45, 0.85), s * g.uniform(0.8, 1.2))
            e = e * (1 - (max(h) * 0.9 - 0.12) / np.linalg.norm(e))
            while float(boxy(T([e[0]]), T([e[1]]), self.w / 2 - 0.02, self.l / 2 - 0.02, self.corner)[0]) > -max(h) * 0.75:
                e = e * 0.98                   # (none beyond a cut corner, where nothing would stop you)
            self.fallen.append(((e[0], h[1] * 0.55, e[1]), h, (g.uniform(-0.4, 0.4), g.uniform(0, 6.28), g.uniform(-0.4, 0.4)), i))

    def field(self, P):
        w, l, seed = self.w / 2, self.l / 2, self.seed
        bay = 0.13 * fbm(P * T([0.75, 0.22, 0.75]), seed + 70, 2) + 0.12        # (its sides swing in and out)

        def plan(Q, k):
            return boxy(Q[:, 0], Q[:, 2], w - 0.02, l - 0.02, self.corner)
        d = self.beds.dist(P, plan, block=0.09, miss=0.10)
        low = 1 - sm(0.12, 0.5, P[:, 1])                          # (undercut at the foot, more in some places, and rubble lies in there)
        d = d + bay.clamp(min=0.0) * (1 - sm(0.5, 0.95, P[:, 1] / self.t) * 0.4) + low * (0.03 + 0.13 * fbm(P * T([0.9, 0.0, 0.9]), seed + 73, 2)).clamp(min=0.0)
        joint = ((d + 0.10) / 0.10).clamp(0, 1)
        top = P[:, 1] - self.t + 0.012 + 0.014 * fbm(P * T([1.2, 0, 1.2]), seed + 71, 2) + 0.012 * joint
        d = smax(d, top, 0.09)
        d = smin(d, stones(P, self.fallen, seed), 0.02)
        return torch.maximum(d, (torch.maximum(P[:, 0].abs() - w, P[:, 2].abs() - l)))

    def hulls(self):
        pts = []
        for (sx, sz), c in zip(((1, 1), (-1, 1), (-1, -1), (1, -1)), self.corner):
            x, z, cut = self.w / 2 - 0.09, self.l / 2 - 0.09, c[2]
            l = math.hypot(c[0], c[1])
            pts += [(sx * (x - max(cut * l / c[0] - 0.05, 0.0)), sz * z), (sx * x, sz * (z - max(cut * l / c[1] - 0.05, 0.0)))]
        return [[(x, y, z) for x, z in pts for y in (-0.02, self.t - 0.016)]]


class Steps:
    """For each bed how far a place is outside its outline (m), when the outline is where a height map stands over the bed's top"""
    def __init__(self, high, half, cuts, dip, belongs):
        n = 2 * int(half / 0.02) + 1
        g = np.linspace(-half, half, n)
        X, Z = np.meshgrid(g, g, indexing="ij")
        H = high(X, Z) + dip[0] * X + dip[1] * Z
        maps = []
        for k in belongs:
            m = H > cuts[k + 1] - 0.45 * min(cuts[k + 1] - max(cuts[k], 0.0), 0.4)
            maps.append(np.where(m, 0.01 - distance_transform_edt(m) * 0.02, distance_transform_edt(~m) * 0.02 - 0.01))
        self.t, self.half = T(np.stack(maps))[None], half

    def __call__(self, Q, k):
        q = (Q[:, [2, 0]] / self.half).clamp(-1, 1)
        return torch.nn.functional.grid_sample(self.t[:, k:k + 1], q[None, None], mode="bilinear", align_corners=True)[0, 0, 0]


def ring_of(n, hx, hz, g, big, inn=0.0):
    """fallen stones round the foot of an oval"""
    out = []
    for i in range(n):
        a = (i + g.uniform(-0.6, 0.6)) / n * 2 * math.pi
        s = big * (0.4 + 0.6 * g.random() ** 1.5)
        h = (s * g.uniform(0.9, 1.6), s * g.uniform(0.45, 0.85), s * g.uniform(0.8, 1.2))
        k = 1 - g.random() ** 2 * inn
        x, z = math.cos(a) * (hx - max(h) * 0.95) * k, math.sin(a) * (hz - max(h) * 0.95) * k
        out.append(((x, h[1] * 0.5, z), h, (g.uniform(-0.4, 0.4), g.uniform(0, 6.28), g.uniform(-0.4, 0.4)), i))
    return out


def rim(P, hx, hz, seed, much):
    """a broken line round a piece, an oval with corners, that its beds don't cross (never straight, or it looks sawn off)"""
    x, z = (P[:, 0] / hx).abs(), (P[:, 2] / hz).abs()
    e = (x ** 2.6 + z ** 2.6 + 1e-6) ** (1 / 2.6)
    return (e - 1) * min(hx, hz) + much * (0.5 + broken(P * T([1.0, 0.45, 1.0]), seed, 0.42, 1.0))


class MoundSmall(Piece):
    """A low outcrop: tilted beds coming up out of the ground, a broken scarp on one side, stones all round it"""
    name = "slab_mound_small"
    tris, solid_tris, seed = 4200, 700, 77
    lo, hi, h = (-1.6, -0.12, -1.4), (1.6, 1.02, 1.4), 0.024
    core = 0.4

    def __init__(self):
        cuts = [-1.2, -0.42, -0.16, 0.07, 0.17, 0.40, 0.48, 0.71, 1.0, 1.6]
        dip = (0.30, -0.14)

        def high(X, Z):
            e = np.hypot(X / 1.36, Z / 1.17)
            t = np.clip((e - 0.1) / 1.0, 0, 1)
            return 0.80 * (1 - t * t * (3 - 2 * t)) + 0.10 + 0.05 * np.sin(X * 2.3 + 1) * np.cos(Z * 2.9)
        self.beds = Beds(self.seed, cuts, dip, 0.06, (0.45, 0.9))
        self.beds.soft[[3, 5]] = 1.0
        self.beds.inset[:] = [0, 0, 0.0, 0.10, 0.0, 0.12, 0.0, 0.0, 0.0]
        self.steps = Steps(high, 1.7, cuts, dip, [0, 1, 2, 4, 4, 6, 6, 7, 8])
        self.fallen = ring_of(30, 1.5, 1.3, np.random.default_rng(5), 0.21, 0.28)

    def field(self, P):
        d = self.beds.dist(P, self.steps, block=0.07, miss=0.10, top_k=0.05, rough=0.8)
        d = smax(d, rim(P, 1.42, 1.22, self.seed + 5, 0.12), 0.04)
        d = smin(d, stones(P, self.fallen, self.seed), 0.02)
        d = smax(d, P[:, 1] - 0.885, 0.06)
        return torch.maximum(d, torch.maximum(P[:, 0].abs() - 1.5, P[:, 2].abs() - 1.3))

    def solid_field(self, D, h):
        return closed(D, h, 0.16)


class MoundLarge(Piece):
    """An outcrop you climb in steps, with a cave under its cap: beds you could count, a scree of fallen blocks"""
    name = "slab_mound_large"
    tris, solid_tris, seed = 9500, 2000, 91
    lo, hi, h = (-3.35, -0.12, -2.85), (3.35, 2.32, 2.85), 0.034
    core = 0.55
    HOLLOW, OUT, WIDE, BACK = (0.55, 0.45), (0.3, 1.0), 1.36, 0.62
    LAYERS = [(0.0, 0.0, 2.86, 2.40, 0.42), (0.14, 0.0, 2.50, 2.1, 0.92), (0.28, 0.06, 2.16, 1.82, 1.42), (0.4, 0.1, 1.74, 1.46, 1.9), (0.5, 0.2, 1.3, 1.12, 2.2)]

    def __init__(self):
        cuts = [-0.9, 0.31, 0.43, 0.80, 0.93, 1.30, 1.43, 1.87, 3.0]
        dip = (0.075, -0.055)

        def high(X, Z):
            H = np.zeros_like(X)
            a = np.arctan2(Z, X)
            for i, (cx, cz, hx, hz, top) in enumerate(self.LAYERS):
                rough = 0.97 + 0.075 * np.sin(a * 2 + i * 2.6) + 0.055 * np.sin(a * 3 + i * 4.1) + 0.035 * np.sin(a * 7 + i * 1.7)
                H = np.where((np.abs((X - cx) / hx) ** 2.4 + np.abs((Z - cz) / hz) ** 2.4) ** (1 / 2.4) < rough * 0.985, top, H)
            return H + dip[0] * -X + dip[1] * -Z
        self.beds = Beds(self.seed, cuts, dip, 0.05, (0.8, 1.5))
        self.beds.soft[[1, 3, 5]] = 1.0
        self.beds.inset[:] = [0.02, 0.10, 0.0, 0.12, 0.0, 0.12, 0.0, 0.02]
        self.steps = Steps(high, 3.5, [-0.9, 0.42, 0.42, 0.92, 0.92, 1.42, 1.42, 1.9, 2.2], (0, 0), [0, 2, 2, 4, 4, 6, 6, 7])
        self.fallen = ring_of(52, 3.2, 2.7, np.random.default_rng(8), 0.30, 0.17)
        # great blocks that slid off it and stopped on its steps
        self.great = [((-2.05, 0.62, 1.15), (0.62, 0.30, 0.46), (0.35, 0.5, -0.25), 41), ((2.35, 0.55, -0.9), (0.55, 0.34, 0.50), (-0.3, 1.9, 0.3), 42),
                      ((-1.15, 1.18, -1.35), (0.60, 0.26, 0.42), (-0.32, 2.7, 0.1), 43), ((-0.62, 1.62, 1.12), (0.40, 0.24, 0.34), (0.3, 0.9, 0.25), 44),
                      ((1.72, 1.98, 0.75), (0.42, 0.18, 0.52), (0.16, 0.35, -0.14), 45), ((0.2, 0.36, -2.25), (0.5, 0.36, 0.33), (0.25, 0.2, 0.2), 46)]
        d = np.array(self.OUT) / np.hypot(*self.OUT)
        keep = []
        for f in self.fallen:      # (none in the way in)
            q = np.array([f[0][0] - self.HOLLOW[0], f[0][2] - self.HOLLOW[1]])
            if q @ d < 0 or abs(q @ np.array([-d[1], d[0]])) > self.WIDE / 2 + 0.35:
                keep.append(f)
        self.fallen = keep

    def cave(self, P):
        d = np.array(self.OUT) / np.hypot(*self.OUT)
        x, z = P[:, 0] - self.HOLLOW[0], P[:, 2] - self.HOLLOW[1]
        along, across = x * float(d[0]) + z * float(d[1]), x * float(-d[1]) + z * float(d[0])
        lean = 0.10 * torch.sin(P[:, 1] * 1.7 + 0.6)               # (its walls lean, one in and one out)
        rough = 0.05 + 0.17 * fbm(P * T([1.3, 0.9, 1.3]), self.seed + 3, 3).clamp(min=-0.25)
        side = (across + lean).abs() - self.WIDE / 2 - rough
        back = -(along + self.BACK + rough)
        # (the cap hangs lower at the sides, and one way more than the other)
        roof = P[:, 1] - 1.93 - 0.05 * noise(P * 1.3, 4) + 0.55 * sm(0.30, 0.95, (across + 0.10).abs()) + 0.10 * across
        return smax(smax(side, back, 0.25), roof, 0.10)

    def field(self, P):
        d = self.beds.dist(P, self.steps, block=0.15, miss=0.13, top_k=0.06)
        d = smax(d, rim(P, 3.05, 2.58, self.seed + 5, 0.22), 0.05)
        d = smin(d, stones(P, self.great, self.seed + 1), 0.03)
        d = smax(d, P[:, 1] - 2.19 - 0.02 * noise(P * 1.5, 3), 0.08)
        d = smax(d, -self.cave(P) + broken(P, self.seed + 200, 0.5, 0.10) - 0.02, 0.07)
        d = smin(d, stones(P, self.fallen, self.seed), 0.02)
        return torch.maximum(d, torch.maximum(P[:, 0].abs() - 3.25, P[:, 2].abs() - 2.75))

    def solid_field(self, D, h):
        return closed(D, h, 0.2)


class Pillar(Piece):
    """A leaning stack the wind cut: a narrow waist, a great overhang, beds that slope across it"""
    name = "stone_pillar_leaning"
    tris, seed, tex = 9000, 12, 1024
    lo, hi, h = (-1.6, -0.12, -1.6), (1.6, 8.12, 1.6), 0.036
    SHAPE = [[0.0, 0.98, 0.42, 0.05], [0.7, 0.92, 0.42, 0.05], [1.5, 0.74, 0.42, 0.06], [2.3, 0.64, 0.38, 0.08], [2.9, 0.72, 0.26, 0.08], [3.3, 0.98, 0.02, 0.03],
             [4.0, 1.16, -0.18, -0.02], [4.9, 1.1, -0.14, -0.04], [5.4, 0.94, 0.0, -0.02], [6.0, 1.16, -0.12, 0.0], [6.8, 1.22, -0.12, 0.03], [7.5, 0.98, 0.04, 0.06], [8.0, 0.66, 0.14, 0.06]]
    SLICES = [0.0, 0.7, 1.5, 2.3, 2.9, 3.5, 4.2, 5.0, 5.7, 6.4, 7.2, 7.95]

    def __init__(self):
        cuts = [-1.2, 0.62, 1.35, 1.52, 2.22, 2.42, 2.98, 4.05, 4.22, 5.22, 5.50, 6.55, 6.66, 7.45, 9.5]
        self.beds = Beds(self.seed, cuts, (0.13, -0.09), 0.09, (0.9, 1.7))
        self.beds.soft[[2, 4, 7, 9, 11]] = 1.0
        self.beds.inset[:] = [0.0, 0.03, 0.14, 0.02, 0.12, 0.02, 0.0, 0.17, 0.0, 0.16, 0.0, 0.14, 0.0, 0.04]
        y = np.linspace(-1, 9, 1001)
        t = np.array(self.SHAPE)
        self.tab = T(np.stack([gaussian_filter(np.interp(y, t[:, 0], t[:, c]), 14) for c in (1, 2, 3)], -1))
        self.fallen = ring_of(9, 1.45, 1.45, np.random.default_rng(3), 0.22, 0.05)

    def field(self, P):
        i = ((P[:, 1] + 1) * 100).clamp(0, 1000).round().long()
        r, cx, cz = self.tab[i].T
        x, z = P[:, 0] - cx, P[:, 2] - cz
        a = 0.16 * P[:, 1]                                      # (it twists as it climbs)
        u, v = x * torch.cos(a) + z * torch.sin(a), z * torch.cos(a) - x * torch.sin(a)
        rad = (u.abs() ** 2.6 + v.abs() ** 2.6 + 1e-6) ** (1 / 2.6)
        out = rad - r * (1.0 + 0.16 * fbm(P * T([0.8, 0.6, 0.8]), self.seed + 3, 2)) - 0.03
        d = self._layers(P, out)
        d = smax(d, P[:, 1] - 7.93 + 0.35 * (x * 0.3 - z * 0.2) + 0.10 * noise(P * 1.4, 9), 0.12)
        d = smin(d, stones(P, self.fallen, self.seed), 0.02)
        return torch.maximum(d, torch.maximum(P[:, 0].abs() - 1.49, P[:, 2].abs() - 1.49))

    def _layers(self, P, out):
        q = torch.cat([P, out[:, None]], 1)
        return self.beds.dist(q, lambda Q, k: Q[:, 3], block=0.09, miss=0.05, rough=1.15)

    def slices(self, D):
        out = []
        ax = [np.array(self.lo[k]) + self.h * np.arange(D.shape[k]) for k in range(3)]
        for y0, y1 in zip(self.SLICES[:-1], self.SLICES[1:]):
            pts = []
            for y in (y0, y1):
                j = int(round((y - self.lo[1]) / self.h))
                m = (gaussian_filter(D[:, max(j - 2, 0):j + 3].mean(1), 1.5) < 0.0)
                X, Z = np.meshgrid(ax[0], ax[2], indexing="ij")
                x, z = X[m], Z[m]
                far = np.hypot(x - np.median(x), z - np.median(z)) < (1.6 if y > 0.4 else 1.15)     # (not the stones lying round it)
                for a in np.arange(12) * math.pi / 6:
                    i = np.argmax(np.where(far, x * math.cos(a) + z * math.sin(a), -9))
                    pts.append((x[i], y, z[i]))
            out.append(pts)
        return out


PIECES = {k: (lambda k=k: Ledge(k)) for k in ("slab_ledge_low", "slab_ledge_mid", "slab_ledge_high")}
PIECES.update({"slab_mound_small": MoundSmall, "slab_mound_large": MoundLarge, "stone_pillar_leaning": Pillar})


def tree():
    import ash_tree
    return ash_tree.Tree()


PIECES["stone_tree"] = tree


def charred(name):
    import ash_wood
    return ash_wood.PIECES[name]()


for _k in ("charred_snag", "charred_leaning", "charred_hollow", "charred_fallen", "charred_stump"):
    PIECES[_k] = lambda k=_k: charred(k)


# ---------------------------------------------------------------- what you bump into

def spaced(D, h):
    """the distances put right: near the surface as they are, farther off measured"""
    out, inn = distance_transform_edt(D > 0) - 0.5, distance_transform_edt(D <= 0) - 0.5
    far = np.where(D > 0, out, -inn).astype(np.float32) * h
    near = np.clip(D, -1.5 * h, 1.5 * h)
    w = np.clip((np.abs(far) - h) / h, 0, 1)
    return near * (1 - w) + far * w


def closed(D, h, r):
    """gaps narrower than 2 r filled in, so nobody is held fast in a crack"""
    fat = distance_transform_edt(D > 0) * h < r
    fat = np.pad(fat, 1, mode="edge")
    f = r - distance_transform_edt(fat)[1:-1, 1:-1, 1:-1].astype(np.float32) * h
    return gaussian_filter(f, 1.3)


def boxes(F, lo, h, cell, top=99.0):
    """solid blocks well inside it, from the ground up (someone inside a hollow shell isn't felt by the game's checks)"""
    n = max(1, int(round(cell / h)))
    j0 = int(round((0.05 - lo[1]) / h))
    solid = F < -0.06
    run = np.cumprod(solid[:, j0:], axis=1).sum(1) * h + 0.05
    A = np.zeros((run.shape[0] // n, run.shape[1] // n))
    for i in range(A.shape[0]):
        for k in range(A.shape[1]):
            A[i, k] = min(run[i * n:(i + 1) * n + 1, k * n:(k + 1) * n + 1].min(), top)
    A[A < 0.25] = 0
    out = []
    while A.max() > 0:       # (the biggest block of cells about as high as each other, again and again)
        best = None
        for i, k in np.argwhere(A > 0):
            for i1 in range(i, A.shape[0]):
                if A[i1, k] <= 0:
                    break
                for k1 in range(k, A.shape[1]):
                    b = A[i:i1 + 1, k:k1 + 1]
                    if b.min() < b.max() * 0.72 or b.min() <= 0:
                        break
                    v = b.size * b.min()
                    if best is None or v > best[0]:
                        best = (v, i, i1, k, k1, b.min())
        _, i, i1, k, k1, t = best
        A[i:i1 + 1, k:k1 + 1] = 0
        x0, x1, z0, z1 = lo[0] + i * n * h, lo[0] + (i1 + 1) * n * h, lo[2] + k * n * h, lo[2] + (k1 + 1) * n * h
        out.append([(x, y, z) for x in (x0, x1) for y in (-0.02, float(t)) for z in (z0, z1)])
    return out


# ---------------------------------------------------------------- skinning

def grid(pc):
    lo = np.array(pc.lo, dtype=np.float64)
    n = np.ceil((np.array(pc.hi) - lo) / pc.h).astype(int) + 1
    ax = [torch.arange(int(n[k]), device=DEV, dtype=torch.float32) * pc.h + float(lo[k]) for k in range(3)]
    D = np.zeros(n, dtype=np.float32)
    step = max(1, int(5e5 // (n[1] * n[2])))
    for i in range(0, n[0], step):
        X, Y, Z = torch.meshgrid(ax[0][i:i + step], ax[1], ax[2], indexing="ij")
        D[i:i + step] = pc.field(torch.stack([X.ravel(), Y.ravel(), Z.ravel()], -1)).reshape(X.shape).cpu().numpy()
    return D


class Lump:   # (as swamp_sculpt.skin wants it)
    def __init__(self, D, lo, h):
        self.D, self.lo, self.h, self.n = D, np.array(lo, dtype=np.float64), h, np.array(D.shape)


def write(name, D, lo, h, floor, crumbs=300):
    v, nrm, f, _ = skin(Lump(D, lo, h), floor, 0.0, crumbs)
    p = (np.array(lo) + v * h).astype("<f4")
    if floor is not None:
        p[:, 1] = np.maximum(p[:, 1], floor)
    a, b, c = p[f[:, 0]], p[f[:, 1]], p[f[:, 2]]
    fn = np.cross(b - a, c - a)
    keep = np.linalg.norm(fn, axis=1) > 1e-10
    f, fn = f[keep], fn[keep]
    # (nothing hangs in the air: chips the joints cut right off)
    part = connected_components(coo_matrix((np.ones(len(f) * 2, bool), (f[:, [0, 1]].ravel(), f[:, [1, 2]].ravel())), (len(p), len(p))), directed=False)[1]
    low = np.full(part.max() + 1, 9.0)
    np.minimum.at(low, part, p[:, 1])
    hung = low[part[f[:, 0]]] > 0.25
    if hung.any() and not name.startswith("stone_tree"):
        print("   (%d hanging triangles left out)" % hung.sum())
        f, fn = f[~hung], fn[~hung]
        used = np.zeros(len(p), bool)
        used[f] = True
        new = np.cumsum(used) - 1
        p, nrm, f = p[used], nrm[used], new[f]
    flip = (fn * nrm[f].mean(1)).sum(1) > 0      # (wound clockwise seen from outside, as Godot draws them)
    f = np.where(flip[:, None], f[:, ::-1], f)
    with open(os.path.join(RAW, name + ".bin"), "wb") as fh:
        fh.write(np.array([len(p), len(f)], dtype="<i4").tobytes())
        fh.write(p.tobytes())
        fh.write(nrm.astype("<f4").tobytes())
        fh.write(f.astype("<i4").tobytes())
    print("%s: %d corners, %d triangles, box %s .. %s" % (name, len(p), len(f), np.round(p.min(0), 2), np.round(p.max(0), 2)), flush=True)


def shape(name):
    pc = PIECES[name]()
    os.makedirs(RAW, exist_ok=True)
    D = pc.grid() if hasattr(pc, "grid") else grid(pc)
    np.save(os.path.join(RAW, name + "_grid.npy"), spaced(D, pc.h))
    # (cracks under a hand wide are left to the picture: a skin with thousands of little tunnels can't be thinned out)
    S = np.minimum(gaussian_filter(np.minimum(closed(D, pc.h, pc.shut), D), 0.7), D + 0.35 * pc.h) if pc.shut else D
    write(name, S, pc.lo, pc.h, pc.floor)
    # plainer ones to be seen from farther off: its narrow gaps shut, skinned with bigger triangles
    F = np.minimum(closed(D, pc.h, 0.07), D)
    F = np.maximum(F, (pc.floor - pc.lo[1] - pc.h * np.arange(D.shape[1]))[None, :, None].astype(np.float32))
    for i, k in enumerate(pc.coarser):
        G = gaussian_filter(F, k * 0.6)[::k, ::k, ::k] - 0.14 * k * pc.h
        write("%s_%d" % (name, i + 1), np.pad(G, 1, constant_values=1.0), [c - k * pc.h for c in pc.lo], pc.h * k, None, 60)
    hulls = pc.hulls()
    if hasattr(pc, "slices"):
        hulls = pc.slices(D)
    if pc.solid_tris:
        F = pc.solid_field(D, pc.h)
        G = np.pad(gaussian_filter(F, 0.9)[::2, ::2, ::2] - 0.15 * pc.h, 1, constant_values=1.0)    # (evenly, or it won't thin out well)
        write(name + "_solid", G, [c - 2 * pc.h for c in pc.lo], pc.h * 2, None, 1000)
        hulls = hulls + boxes(F, pc.lo, pc.h, pc.core, getattr(pc, "core_top", 99.0))
    if hasattr(pc, "extras"):
        pc.extras(RAW)
    print("%s: %d solid blocks" % (name, len(hulls)))
    said = {"tris": pc.tris, "solid_tris": pc.solid_tris, "tex": pc.tex, "hulls": [[[round(float(c), 4) for c in p] for p in h] for h in hulls]}
    if hasattr(pc, "goals"):          # (a kit that says how many triangles each part gets: swamp_field_bake.gd)
        said["parts"] = pc.goals()
    with open(os.path.join(RAW, name + ".json"), "w") as fh:
        json.dump(said, fh)


# ---------------------------------------------------------------- the pictures

_grain = {}


def grain(name):
    """a seamless picture of stone: [how high, how light], both around 0, as a tensor to look up"""
    if name not in _grain:
        im = np.asarray(Image.open(os.path.join(HERE, "ash_grain", name + ".jpg")).convert("L"), dtype=np.float32) / 255
        big = np.pad(im, 256, mode="wrap")
        broad = gaussian_filter(big, 90)[256:-256, 256:-256]
        g = im - broad                                  # (no big light or dark patches to give the tiles away)
        hi = gaussian_filter(np.pad(g, 32, mode="wrap"), 1.1)[32:-32, 32:-32]
        t = torch.stack([T(hi / (hi.std() * 2.5)), T(g / (g.std() * 2.5))])[None].clamp(-1.6, 1.2)
        _grain[name] = torch.nn.functional.pad(t, (1, 1, 1, 1), mode="circular")
    return _grain[name]


def look(name, uv):
    """uv in tiles -> [height, light]"""
    t = grain(name)
    n = t.shape[-1] - 2
    q = (uv - torch.floor(uv)) * n + 1.0
    q = q / (n + 2) * 2 - 1
    return torch.nn.functional.grid_sample(t, q[None, None], mode="bilinear", align_corners=False)[0, :, 0].T


def look3(name, P, N, tile):
    """laid on from three sides"""
    w = N.abs() ** 6
    w = w / w.sum(-1, keepdim=True)
    q = P / tile
    a = look(name, torch.stack([q[:, 2], -q[:, 1]], -1) + 0.31)
    b = look(name, torch.stack([q[:, 0], q[:, 2]], -1) + 0.57)
    c = look(name, torch.stack([q[:, 0], -q[:, 1]], -1))
    return a * w[:, :1] + b * w[:, 1:2] + c * w[:, 2:]


def chunks(n, k):
    return [slice(i, min(i + k, n)) for i in range(0, n, k)]


AT_ONCE = 250000 if DEV == "cpu" else 800000         # (a graphics card takes as long over a few places as over a million; over 2 million it runs out of memory)


def fields(pc, Ps):
    """pc.field() of several lists of places, all in one go"""
    n = len(Ps[0])
    if DEV == "cpu":
        return [pc.field(P) for P in Ps]
    Q = torch.cat(Ps)
    d = torch.cat([pc.field(Q[s]) for s in chunks(len(Q), 3 * AT_ONCE)])
    return [d[i * n:(i + 1) * n] for i in range(len(Ps))]


def raster(p, nrm, uv, f, res, tall, across=False):
    """for every texel a triangle covers: its place, the smooth normal there, and which texel
    (across: also how place and normal change from one texel to the next, [texels, right and down, 3] each)"""
    P, N, at, G = [], [], [], []
    t = uv * np.array([res, tall])
    for tri in f:
        a, b, c = t[tri]
        lo = np.floor(np.minimum(np.minimum(a, b), c) - 1.0).astype(int)
        hi = np.ceil(np.maximum(np.maximum(a, b), c) + 1.0).astype(int)
        lo, hi = np.maximum(lo, 0), np.minimum(hi, [res, tall])
        if (hi <= lo).any():
            continue
        x, y = np.meshgrid(np.arange(lo[0], hi[0]) + 0.5, np.arange(lo[1], hi[1]) + 0.5)
        d = (b[0] - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (b[1] - a[1])
        if abs(d) < 1e-9:
            continue
        v = ((x - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (y - a[1])) / d
        w = ((b[0] - a[0]) * (y - a[1]) - (x - a[0]) * (b[1] - a[1])) / d
        u = 1 - v - w
        # (a little past its edges too, so nothing shows along the seams)
        ln = max(np.linalg.norm(b - a), np.linalg.norm(c - b), np.linalg.norm(a - c))
        eps = 0.75 * ln / abs(d)
        m = (u > -eps) & (v > -eps) & (w > -eps)
        if not m.any():
            continue
        B = np.stack([u[m], v[m], w[m]], -1)
        P.append(B @ p[tri])
        N.append(B @ nrm[tri])
        if across:
            by = np.array([[b[1] - c[1], c[1] - a[1], a[1] - b[1]], [c[0] - b[0], a[0] - c[0], b[0] - a[0]]]) / d
            G.append(np.broadcast_to(np.stack([by @ p[tri], by @ nrm[tri]]).astype(np.float32), (len(B), 2, 2, 3)))
        ins = (u[m] >= 0) & (v[m] >= 0) & (w[m] >= 0)
        at.append(np.stack([(y[m]).astype(int), (x[m]).astype(int), ins.astype(int)], -1))
    P, N, at = np.concatenate(P), np.concatenate(N), np.concatenate(at)
    o = np.argsort(at[:, 2], kind="stable")          # (a triangle's own texels win over a neighbour's margin)
    key = at[o, 0] * res + at[o, 1]
    _, last = np.unique(key[::-1], return_index=True)
    o = o[::-1][last]
    ln = np.maximum(np.linalg.norm(N[o], axis=1, keepdims=True), 1e-9)
    out = P[o].astype(np.float32), (N[o] / ln).astype(np.float32), at[o, :2]
    if across:
        G = np.concatenate(G)[o]
        out += G[:, 0], G[:, 1] / ln[:, None].astype(np.float32)
    return out


class Air:
    """the sculpted grid as something to look distances up in"""
    def __init__(self, D, lo, h):
        self.t = T(np.clip(D, -3, 3))[None, None]
        self.lo, self.h = T(lo), h
        self.n = T(np.array(D.shape))

    def at(self, P):
        q = (P - self.lo) / self.h
        out = (q - q.clamp(min=0).minimum(self.n - 1)).norm(dim=-1) * self.h
        q = (q + 0.5) / self.n * 2 - 1
        return torch.nn.functional.grid_sample(self.t, q[None, None, None][..., [2, 1, 0]], mode="bilinear", padding_mode="border", align_corners=False)[0, 0, 0, 0] + out


def sky(air, P, N, far, rays=48, ground=True):
    """how much of the sky each place sees, 0..1"""
    g = np.random.default_rng(1)
    i = np.arange(rays) + 0.5
    z = np.sqrt(1 - i / rays)                       # (more of them near straight out)
    a = i * 2.39996323
    dirs = np.stack([np.cos(a) * np.sqrt(1 - z * z), np.sin(a) * np.sqrt(1 - z * z), z], -1)
    up = torch.where(N[:, 1:2].abs() < 0.9, T([[0.0, 1, 0]]), T([[1.0, 0, 0]]))
    tx = torch.nn.functional.normalize(torch.cross(up.expand_as(N), N, dim=-1), dim=-1)
    ty = torch.cross(N, tx, dim=-1)
    seen = torch.zeros(len(P), device=P.device)
    steps = 0.03 * (far / 0.03) ** np.linspace(0, 1, 11)
    for d in dirs:
        r = tx * float(d[0]) + ty * float(d[1]) + N * float(d[2])
        s = torch.ones(len(P), device=P.device)
        for t in steps:
            q = P + N * 0.02 + r * float(t)
            dd = air.at(q)
            if ground:
                dd = torch.minimum(dd, q[:, 1] + 0.02)
            s = torch.minimum(s, (dd / (0.25 * float(t)) + 0.5).clamp(0, 1))
        seen += s
    return seen / rays


def paint(name, rough=False, more=0):
    """rough: every other texel each way (a quarter of the time), for a first look
    more: so many looks more at every texel near which something changes, and the mean of them all. (One look at a texel's middle hits a
    crack finer than a texel here and misses it there: it came out as a row of dots, like stitching. Ted's lava swamp, Dec 27)"""
    pc = PIECES[name]()
    with open(os.path.join(RAW, name + "_uv.bin"), "rb") as fh:
        nv, nt, res, tall = [int(i) for i in np.frombuffer(fh.read(16), "<i4")]
        p = np.frombuffer(fh.read(nv * 12), "<f4").reshape(-1, 3)
        nrm = np.frombuffer(fh.read(nv * 12), "<f4").reshape(-1, 3)
        uv = np.frombuffer(fh.read(nv * 8), "<f4").reshape(-1, 2)
        f = np.frombuffer(fh.read(nt * 12), "<i4").reshape(-1, 3)
    P0, N0, at, *step = raster(p, nrm, uv, f, res, tall, more > 0)
    if rough:
        k = (at[:, 0] % 2 == 0) & (at[:, 1] % 2 == 0)
        P0, N0, at = P0[k], N0[k], at[k]
    air = Air(np.load(os.path.join(RAW, name + "_grid.npy")), pc.lo, pc.h)
    def at_places(P, N, seen=None):
        """normal and openness, colours, and how much sky these places see (seen: known already)"""
        # onto the true surface: the crossing nearest the triangle, along its normal (first by the grid, then by the sculpt itself)
        ts = np.linspace(-0.11, 0.11, 23)
        was, found = None, torch.full((len(P),), BIG, device=DEV)
        for t in ts:
            d = air.at(P + N * float(t))
            if was is not None:
                x = (was < 0) != (d < 0)
                tt = float(t) - (d / (d - was + 1e-9)) * float(ts[1] - ts[0])
                better = x & (tt.abs() < found.abs())
                found = torch.where(better, tt, found)
            was = d
        t = torch.where(found.abs() < 1, found, torch.zeros_like(found))
        P = P + N * t[:, None]
        for much in (0.05, 0.03, 0.012):
            P = P - N * (pc.field(P) * 0.8).clamp(-much, much)[:, None]
        e = 0.005
        d6 = fields(pc, [P + T([w * e if q == k else 0.0 for q in range(3)]) for k in range(3) for w in (1, -1)])
        g = torch.stack([(d6[2 * k] - d6[2 * k + 1]) / (2 * e) for k in range(3)], -1).clamp(-6, 6)
        n1 = torch.nn.functional.normalize(g, dim=-1)
        bad = (n1 * N).sum(-1) < 0.05
        n1 = torch.where(bad[:, None], N, n1)
        n1 = torch.nn.functional.normalize(n1 + N * 0.18, dim=-1)       # (the steps between chips a little softer)
        # how much it bulges: worn edges and dark corners
        bulge = 0
        for r in (0.02, 0.05):
            m = 0
            up = torch.where(N[:, 1:2].abs() < 0.9, T([[0.0, 1, 0]]), T([[1.0, 0, 0]])).expand_as(N)
            tx = torch.nn.functional.normalize(torch.cross(up, N, dim=-1), dim=-1)
            ty = torch.cross(N, tx, dim=-1)
            sides = [P + o * r for o in (tx, -tx, ty, -ty)]
            for q in fields(pc, sides) if r < 0.03 else [air.at(o) for o in sides]:
                m = m + q / 4
            bulge = bulge + (m / r).clamp(-1.2, 1.2) * 0.5
        up = torch.where(n1[:, 1:2].abs() < 0.9, T([[0.0, 1, 0]]), T([[1.0, 0, 0]])).expand_as(n1)
        tx = torch.nn.functional.normalize(torch.cross(up, n1, dim=-1), dim=-1)
        ty = torch.cross(n1, tx, dim=-1)
        e = 0.004
        fine, light = pc.grained(P, N)
        dx = pc.grained(P + tx * e, N)[0] - fine
        dy = pc.grained(P + ty * e, N)[0] - fine
        n2 = torch.nn.functional.normalize(n1 - tx * (dx / e)[:, None] - ty * (dy / e)[:, None], dim=-1)
        if seen is None:
            seen = sky(air, P, N, pc.ao)
        ao = seen * (0.72 + 0.28 * sm(-0.7, 0.15, bulge))
        return torch.cat([n2 * 0.5 + 0.5, ao.clamp(0, 1)[:, None]], -1), pc.colours(P, n1, N, fine, light, bulge, ao).clamp(0, 1), seen

    nor = np.zeros((len(P0), 4), np.float32)
    col = np.zeros((len(P0), 4), np.float32)
    open_ = np.zeros(len(P0), np.float32)
    for s in chunks(len(P0), AT_ONCE):
        n, c, o = at_places(T(P0[s]), T(N0[s]))
        nor[s], col[s], open_[s] = n.cpu().numpy(), c.cpu().numpy(), o.cpu().numpy()
    if more and not rough:
        looked = closer(P0, N0, at, step, nor, col, open_, res, tall, at_places, more)
        print("   %s: %d texels looked at %d times" % (name, looked, more + 1), flush=True)

    for tag, a, bg in (("_n", nor, (0.5, 1.0, 0.5, 1.0)), ("_c", col, (0.4, 0.0, 0.0, 0.0))):
        img = np.zeros((tall, res, 4), np.float32)
        img[:] = bg
        img[at[:, 0], at[:, 1]] = a
        have = np.zeros((tall, res), bool)
        have[at[:, 0], at[:, 1]] = True
        near = distance_transform_edt(~have, return_distances=False, return_indices=True)     # (carried on past every edge)
        img = img[near[0], near[1]]
        Image.fromarray((img * 255 + 0.5).astype(np.uint8), "RGBA").save(os.path.join(RAW, name + tag + ".png"), compress_level=1)
    if hasattr(pc, "parts"):
        assemble(name, pc, p, nrm, uv)
    print("painted %s: %d of %d texels, %.1f mm each" % (name, len(P0), res * tall, 1000 * math.sqrt(area(p, f) / len(P0))), flush=True)


def closer(P0, N0, at, step, nor, col, seen, res, tall, at_places, more):
    """paint()'s second round: more looks at each texel where one of its neighbours on the same bit of skin came out otherwise, or a
    neighbour's neighbour did (between two hits of a fine crack lies a miss). nor and col are changed in place"""
    which = np.full((tall, res), -1)
    which[at[:, 0], at[:, 1]] = np.arange(len(P0))
    size = np.linalg.norm(step[0], axis=2).max(1)                      # (m from texel to texel)
    look_ = np.concatenate([nor[:, :3] * 0.5, nor[:, 3:], col], 1)
    mark = np.zeros(len(P0), bool)
    total, many = seen.copy(), np.ones(len(P0), np.float32)
    ways = [(y, x) for y in (-1, 0, 1) for x in (-1, 0, 1) if y or x]
    nbs = []
    for y, x in ways:
        nb = which[np.clip(at[:, 0] + y, 0, tall - 1), np.clip(at[:, 1] + x, 0, res - 1)]
        same = (nb >= 0) & (np.linalg.norm(P0[nb] - P0, axis=1) < 3.0 * size)
        nbs.append((nb, same))
        mark |= same & (np.abs(look_[nb] - look_).max(1) > 0.08)
        total += np.where(same, seen[nb], 0)
        many += same
    seen = total / many                                               # (what they see of the sky changes little from texel to texel)
    for _ in range(2):
        was = mark.copy()
        for nb, same in nbs:
            mark |= same & was[nb]
    k = np.flatnonzero(mark)
    sums_n, sums_c = nor[k].copy(), col[k].copy()
    off = np.array([[((0.5 + (i + 1) * g) % 1 - 0.5) * 1.3 for g in (0.7548776662, 0.5698402910)] for i in range(more)], np.float32)
    for s in chunks(len(k), max(AT_ONCE // more, 1)):                  # (evenly strewn over a little more than the texel)
        q = k[s]
        P = P0[q][:, None] + np.einsum("nda,md->nma", step[0][q], off)
        N = N0[q][:, None] + np.einsum("nda,md->nma", step[1][q], off)
        n, c, _ = at_places(T(P.reshape(-1, 3)), torch.nn.functional.normalize(T(N.reshape(-1, 3)), dim=-1), T(np.repeat(seen[q], more)))
        sums_n[s] += n.reshape(-1, more, 4).sum(1).cpu().numpy()
        sums_c[s] += c.reshape(-1, more, 4).sum(1).cpu().numpy()
    sums_n, sums_c = sums_n / (more + 1), sums_c / (more + 1)
    d = sums_n[:, :3] - 0.5
    sums_n[:, :3] = d / np.maximum(np.linalg.norm(d, axis=1, keepdims=True), 1e-6) * 0.5 + 0.5
    nor[k], col[k] = sums_n, sums_c
    return len(k)


def assemble(name, pc, p, nrm, uv):
    """a burnt tree's mesh once more, its corners knowing where on the shared picture they lie (ash_wood.py parts()): PIECE_mesh.bin.
    A corner whose triangles go by different strands becomes several."""
    with open(os.path.join(RAW, name + "_lods.bin"), "rb") as fh:
        lists = []
        for _ in range(int(np.frombuffer(fh.read(4), "<i4")[0])):
            edge = float(np.frombuffer(fh.read(4), "<f4")[0])
            lists.append((edge, np.frombuffer(fh.read(4 * int(np.frombuffer(fh.read(4), "<i4")[0])), "<i4").reshape(-1, 3)))
    f = np.concatenate([l for _, l in lists])
    at = pc.parts(p, f)
    at[(uv[f][:, :, 0] < -0.5).any(axis=1)] = [0, 0, 1, 0, 0]          # (its underside)
    q = np.concatenate([f.reshape(-1, 1), np.round(at.reshape(-1, 5)[:, :2] * 1024), np.round(at.reshape(-1, 5)[:, 2:] * 40)], 1).astype(np.int64)
    _, first, new = np.unique(q, axis=0, return_index=True, return_inverse=True)
    old = f.reshape(-1)[first]
    a = at.reshape(-1, 5)[first]
    n = nrm[old]
    d = a[:, 2:] - n * (a[:, 2:] * n).sum(1, keepdims=True)               # (along the skin)
    side = np.cross(n, np.where(np.abs(n[:, 1:2]) < 0.8, [[0.0, 1, 0]], [[1.0, 0, 0]]))
    d = np.where(np.linalg.norm(d, axis=1, keepdims=True) > 0.05, d, side)
    d /= np.maximum(np.linalg.norm(d, axis=1, keepdims=True), 1e-9)
    with open(os.path.join(RAW, name + "_mesh.bin"), "wb") as fh:
        fh.write(np.array([len(old), len(lists)], dtype="<i4").tobytes())
        for x in (p[old], n, uv[old], np.round(a[:, :2] * 2048) / 2048, np.concatenate([d, np.ones((len(d), 1))], 1)):
            fh.write(x.astype("<f4").tobytes())
        k = 0
        new = new.reshape(-1)
        for edge, l in lists:
            fh.write(np.array([edge], dtype="<f4").tobytes() + np.array([l.size], dtype="<i4").tobytes() + new[k:k + l.size].astype("<i4").tobytes())
            k += l.size
    print("   %d corners, now %d" % (len(p), len(old)))


def close_up():
    """the grain seen from close by, 0.6 m across: rg which way it faces, b how light; a: how high the crust on lava stands"""
    def pic(name, n):
        im = Image.open(os.path.join(HERE, "ash_grain", name + ".jpg")).convert("L")
        a = np.asarray(im, dtype=np.float32) / 255
        a = a - gaussian_filter(a, 60, mode="wrap")
        return np.asarray(Image.fromarray(a).resize((n, n), Image.LANCZOS)) / a.std()
    n = 1024
    a = pic("basalt", n)
    hi = gaussian_filter(a, 0.8, mode="wrap")
    gx, gy = (np.roll(hi, -1, 1) - np.roll(hi, 1, 1)) / 2, (np.roll(hi, -1, 0) - np.roll(hi, 1, 0)) / 2
    k = 0.55
    im = np.stack([0.5 - gx * k, 0.5 - gy * k, 0.5 + a * 0.16, 0.5 + pic("crust", n) * 0.2], -1).clip(0, 1)
    Image.fromarray((im * 255 + 0.5).astype(np.uint8), "RGBA").save(os.path.join(RAW, "grain.png"))


def area(p, f):
    return float(np.linalg.norm(np.cross(p[f[:, 1]] - p[f[:, 0]], p[f[:, 2]] - p[f[:, 0]]), axis=1).sum() / 2)


def rock_grained(self, P, N):
    a = look3("basalt", P, N, 1.7)
    b = look3("strata", P, N, 1.25)
    side = (1 - N[:, 1:2].abs() * 1.3).clamp(0, 1) * 0.4
    q = a * (1 - side) + b * side
    return q[:, 0] * 0.0085 + 0.003 * noise(P * 45, 5) * 0.6, q[:, 1]


def rock_colours(self, P, n1, N, fine, light, bulge, ao):
    broad = fbm(P * 0.9, 81, 3)
    mid = fbm(P * 3.1, 84, 3)
    r = 0.46 + 0.10 * broad + 0.07 * mid + 0.17 * light
    r = r + 0.20 * sm(0.10, 0.55, bulge) - 0.24 * sm(0.05, 0.6, -bulge)         # worn edges pale, corners dark
    ash = sm(0.45, 0.92, n1[:, 1] + 0.18 * mid + 0.08 * light) * (0.55 + 0.45 * sm(-0.5, 0.3, broad)) * sm(0.25, 0.7, ao)
    rust = sm(0.05, 0.5, fbm(P * T([0.8, 1.9, 0.8]), 88, 3)) * 0.6 + 0.35 * (1 - sm(0.0, 0.5, P[:, 1])) + 0.3 * sm(0.1, 0.8, -n1[:, 1])
    return torch.stack([r, ash, rust.clamp(0, 1), torch.zeros_like(r)], -1)


Piece.grained = rock_grained
Piece.colours = rock_colours


if __name__ == "__main__":
    if sys.argv[1] == "paint":
        close_up()
    for name in sys.argv[2:] or PIECES:
        {"shape": shape, "paint": paint}[sys.argv[1]](name)
