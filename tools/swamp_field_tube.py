# The lava swamp's three collapsed lava tubes (loaded by tools/swamp_field.py): "tube_w", "tube_e", "tube_n", each a single sculpt
# with a picture of its own. A flow left them behind: glassy and lined inside, where the lava stood and ran; broken basalt outside.
#   python tools/swamp_field.py shape tube_w     paint tube_w
# Each stands in its own frame: the origin lies at SITES[name]["at"] on the map (x, z) and at the map's height 0 (NOT on the ground,
# which is up to 1.3 m higher here), the tube runs along z, and yaw (degrees, round y) turns it on to the map: a building at
# pos (at.x, 0, at.z), rot (0, yaw, 0). `out` is the side (sign of x) its steps are on.
# What people touch comes from the rough map's blocks (swamp_field_layout.json, 24 a tube, in the order of _tube in
# tools/new_maps/lava_swamp_cover.gd); `land` is the map's own ground round it, cm, a number a metre from `corner` on.
import math
import os

import numpy as np
import torch
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components

import ash_sculpt as A
from ash_sculpt import BIG, T, fbm, look3, sm, smax, smin, turned
from swamp_field import _N27, noise

SITES = {
    "tube_w": dict(at=(-34.4, 12.2), yaw=0, out=1,
                   walls=[(0.643, 2.109), (0.556, 2.081), (0.463, 2.081), (1.602, 2.107), (1.031, 2.091), (0.429, 2.075)],
                   H=[1.265, 1.327, 0.607, 0.15], roofs=[(3.835, -1.151, 0.744, -2.206), (3.897, 0.344, -1.746, 1.48), (2.72, 0.901, 1.104, 0.372)],
                   slab=((-0.78, 1.236, 0.8), -24.0), lump=((1.75, 0.816, 1.55), (12.0, 25.0, 8.0)), steps=[(-6.2, 0.981, -6.0), (-4.9, 1.992, 7.0), (-3.6, 3.004, -6.0), (6.2, 0.688, -6.0), (4.9, 1.425, 7.0), (3.6, 2.162, -6.0)],
                   corner=(-39, 3), land="""
0 0 3 3 3 -5 -5 -5 -3 12 5
0 0 2 -3 -1 -5 -5 -5 -5 -4 -5
0 0 2 -3 -5 -5 -3 -3 -5 -5 -8
0 0 2 -3 0 9 17 14 9 1 -31
0 0 0 1 14 32 44 43 44 17 -25
0 0 3 7 30 70 82 82 85 38 -62
0 0 3 24 43 77 121 115 94 22 -78
0 0 4 24 51 84 130 134 63 -37 -95
0 0 5 26 50 77 101 118 18 -82 -95
0 0 3 8 30 57 70 98 -2 -95 -95
0 0 0 1 14 32 41 60 32 -68 -95
0 0 -1 -1 5 31 21 32 19 -81 -95
0 0 -1 8 18 14 7 13 16 -84 -95
0 0 1 -2 5 -5 -5 -5 15 -79 -95
0 0 2 -3 -5 -5 -5 -5 -5 -32 -95
0 0 3 -1 -5 -5 -5 -5 -4 8 -9
0 0 2 0 -5 -5 -5 -5 0 22 13
0 0 4 11 -5 -5 -5 -5 -5 -9 -47
0 0 1 6 -5 -4 -2 1 5 1 -79
"""),
    "tube_e": dict(at=(34.4, 21.5), yaw=0, out=-1,
                   walls=[(0.446, 2.073), (0.537, 2.083), (1.475, 2.119), (0.439, 2.127), (0.42, 2.123), (0.656, 2.092)],
                   H=[0.193, -0.006, 0.614, 1.32], roofs=[(2.763, -0.221, -1.233, 2.437), (2.564, 0.52, -1.643, -0.033), (3.89, 1.298, -1.829, -0.559)],
                   slab=((0.78, 1.254, 0.8), 24.0), lump=((-1.75, 0.834, 1.55), (12.0, 25.0, 8.0)), steps=[(-6.2, 0.721, -6.0), (-4.9, 1.461, 7.0), (-3.6, 2.202, -6.0), (6.2, 1.897, -6.0), (4.9, 2.622, 7.0), (3.6, 3.346, -6.0)],
                   corner=(29, 13), land="""
-4 -5 -5 -5 -5 -3 0 -2 2 0 0
17 3 -5 -5 -5 -4 -5 -3 -1 0 0
23 7 -6 3 8 0 -5 -3 -1 0 0
18 1 12 21 26 16 -5 -3 -1 0 0
2 -23 -5 -3 6 31 10 -3 -1 0 0
-26 1 -5 -5 -2 26 5 -3 -1 0 0
-34 19 2 -5 -5 -2 0 -1 0 0 0
-13 22 18 -5 -5 -5 -3 1 -1 0 0
7 21 15 1 -2 -5 -3 -3 -1 0 0
30 22 22 27 24 8 1 -3 -1 0 0
67 46 50 46 55 33 11 4 -1 0 0
81 86 79 75 67 70 41 15 2 0 0
94 107 107 111 100 77 37 17 1 0 0
101 120 144 147 123 75 39 10 0 0 0
107 127 149 146 114 79 42 11 0 0 0
101 120 127 125 101 75 39 11 0 0 0
85 105 112 119 84 61 40 8 0 0 0
84 101 114 94 61 48 37 10 -1 0 0
"""),
    "tube_n": dict(at=(24, -33.6), yaw=90, out=1,
                   walls=[(0.426, 2.09), (0.605, 2.124), (1.141, 2.12), (0.4, 2.124), (0.545, 2.086), (0.495, 2.106)],
                   H=[0.029, 0.178, 0.663, 0.957], roofs=[(2.599, -0.799, 1.583, -0.863), (2.748, 0.211, -1.095, -1.59), (3.527, 1.211, -1.59, 1.819)],
                   slab=((-0.78, 1.296, 0.8), -24.0), lump=((1.75, 0.876, 1.55), (12.0, 25.0, 8.0)), steps=[(-6.2, 0.674, -6.0), (-4.9, 1.376, 7.0), (-3.6, 2.078, -6.0), (6.2, 0.924, -6.0), (4.9, 1.852, 7.0), (3.6, 2.78, -6.0)],
                   corner=(15, -39), land="""
0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0
0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0
-1 -1 -1 -1 -1 -1 0 4 3 -1 1 4 1 3 1 -1 -1 2 3
-3 -1 -3 -3 -3 -3 0 14 13 7 10 17 7 3 5 -3 -3 11 8
-3 7 -4 -5 -5 -5 -5 14 10 8 15 15 9 1 12 11 9 9 -3
7 9 -4 -5 -5 -5 1 -5 -5 2 2 9 18 18 31 37 28 15 1
-2 23 12 -5 -5 -5 -5 -5 -4 13 21 37 49 44 51 44 43 44 17
14 28 18 8 -5 -1 -3 -1 4 18 47 60 65 77 90 75 71 69 56
8 11 -3 15 7 16 10 12 15 37 74 91 100 122 131 107 95 85 77
-5 -5 2 -2 0 3 -1 18 34 68 98 107 128 147 167 138 124 113 89
-17 -5 -5 -5 -39 -26 -17 -59 -37 34 107 124 155 164 187 166 148 130 98
"""),
}

_N9 = T([[x, y] for y in (-1, 0, 1) for x in (-1, 0, 1)])


def cells(q, k, seed, jit=0.78):
    """ash_sculpt.cells2, all nine neighbours in one go: how far from the cell's edge (cells), its five numbers (n, 5), the way from its middle"""
    i = torch.floor(q)
    g = (i[:, None] + _N9[None]).int()
    s = torch.full_like(g[..., 0], seed)
    kk = k[:, None].expand_as(s)
    o = _N9[None] + 0.5 + (torch.stack([A.hsh(g[..., 0], g[..., 1], kk, s), A.hsh(g[..., 0], g[..., 1], kk, s + 1)], -1) - 0.5) * jit - (q - i)[:, None]
    b = (o * o).sum(-1).argmin(1)
    n = torch.arange(len(q), device=q.device)
    rel, who = o[n, b], g[n, b]
    df = o - rel[:, None]
    l = df.norm(dim=-1)
    e = torch.where(l > 1e-4, ((o + rel[:, None]) * 0.5 * df).sum(-1) / l.clamp(min=1e-4), torch.full_like(l, BIG)).min(dim=1).values
    w = torch.arange(5, device=q.device, dtype=torch.int32)[None].expand(len(q), 5)
    r = A.hsh(who[:, :1].expand_as(w), who[:, 1:].expand_as(w), k[:, None].expand_as(w), seed + 2 + w)
    return e, r, -rel


_g = np.random.default_rng(77)
_TURNS = T(np.stack([np.linalg.qr(_g.normal(size=(3, 3)))[0] for _ in range(32)]))


def facets(P, seed, size, deep):
    """flat faces meeting in sharp creases, as basalt breaks: about `size` across, `deep` between their highest and lowest"""
    p = P / T(size)
    i = torch.floor(p)
    g = (i[:, None] + _N27[None]).int()
    s = torch.full_like(g[..., 0], seed)
    at = (g[..., 0], g[..., 1], g[..., 2])
    o = _N27[None] + 0.5 + (torch.stack([A.hsh(*at, s), A.hsh(*at, s + 1), A.hsh(*at, s + 2)], -1) - 0.5) * 0.9 - (p - i)[:, None]
    M = _TURNS[(A.hsh(*at, s + 3) * 31.99).long()]
    q = (M @ o[..., None])[..., 0].abs() * T([1.0, 0.72, 0.5])
    return (0.52 - q.max(dim=-1).values.min(dim=1).values) * deep * 1.6


def crag(P, seed, deep=1.0):
    """how a face of it is broken (m): great flat faces, smaller ones here and there"""
    a = facets(P + 0.02 * noise(P * 5.0, seed)[:, None], seed + 1, (0.52, 0.36, 0.52), 0.036)
    b = facets(P + 1.7, seed + 9, (0.19, 0.12, 0.19), 0.010) * sm(0.0, 0.5, noise(P * 1.9, seed + 17))
    return (a + b) * deep


def pit(e, wide, deep):
    """a crack: deep at e = 0, its lips a little worn"""
    return deep * (1 - sm(0.002, wide, e)) + 0.10 * deep * (1 - (e / 0.03).clamp(0, 1)) ** 2


class Heap:
    """Broken blocks, each cut by planes of its own: [middle, turn (3 x 3), planes (n, 3), how far out each lies, how plain each is]"""
    def __init__(self, lst):
        k = max(len(b[2]) for b in lst)
        far, C, N, W, F = [], [], [], [], []
        for c, R, n, w, f in lst:
            pad = k - len(n)
            C.append(c)
            N.append(np.concatenate([n @ R.T, np.tile((n @ R.T)[:1], (pad, 1))]))
            W.append(np.concatenate([w, np.full(pad, BIG)]))
            F.append(np.concatenate([f, np.zeros(pad)]))
            # (how far its farthest corner is: by many ways out of it, each stopped by the nearest plane)
            d = np.random.default_rng(1).normal(size=(4000, 3))
            d /= np.linalg.norm(d, axis=1, keepdims=True)
            q = d @ np.asarray(n).T
            far.append(np.where(q > 1e-3, np.asarray(w) / np.maximum(q, 1e-3), BIG).min(1).max())
        self.C, self.N, self.W, self.F, self.far = T(C), T(np.stack(N)), T(np.stack(W)), T(np.stack(F)), T(far)

    def near(self, P, reach=0.25):
        out = torch.zeros(len(P), dtype=torch.bool, device=P.device)
        for s in range(0, len(self.C), 8):
            out |= (torch.cdist(P, self.C[s:s + 8]) - self.far[s:s + 8]).min(dim=1).values < reach
        return torch.nonzero(out)[:, 0]

    def dist(self, Q, look=5, k=0.010):
        """[distance, how near an edge of its block, how plain the face is, which block]"""
        near = torch.cdist(Q, self.C) - self.far
        best = torch.full((len(Q),), BIG, device=Q.device)
        edge, plain = torch.zeros_like(best), torch.zeros_like(best)
        who = torch.zeros(len(Q), dtype=torch.long, device=Q.device)
        for i in near.topk(min(look, len(self.C)), dim=1, largest=False).indices.T:
            q = torch.einsum("nij,nj->ni", self.N[i], Q - self.C[i]) - self.W[i]
            two = q.topk(2, dim=1).values
            d = k * torch.logsumexp(q / k, dim=1)
            m = d < best
            best = torch.where(m, d, best)
            edge = torch.where(m, two[:, 0] - two[:, 1], edge)
            plain = torch.where(m, (torch.softmax(q / 0.010, dim=1) * self.F[i]).sum(1), plain)
            who = torch.where(m, i, who)
        return best, edge, plain, who


def block(c, half, R, seed, rough=0.10, cuts=6, keep=(0.70, 0.86), flat=False, inn=0.0, sides=None):
    """one broken block for a Heap. flat: its top is level and exactly where it should be"""
    g = np.random.default_rng(seed)
    h = np.asarray(half, dtype=float)
    n, w, f = [], [], []
    for a in range(6):
        ax = np.eye(3)[a % 3] * (1 if a < 3 else -1)
        v = ax + (0 if flat and a == 1 else g.normal(0, rough, 3))
        v /= np.linalg.norm(v)
        n.append(v)
        w.append(v @ (ax * h) - (0 if a == 1 else g.uniform(0, inn) if inn else 0))
        f.append(1.0 if flat and a == 1 else 0.0)
    for _ in range(cuts):
        v = g.normal(0, 1, 3)
        if flat:
            v[1] = -abs(v[1]) * 0.9               # (only from below: its top stays whole)
        v /= np.linalg.norm(v)
        n.append(v)
        w.append(np.abs(v) @ h * g.uniform(*keep))
        f.append(0.0)
    for s in sides or []:                         # corners broken off, seen from above: which way, how much of it stays
        v = np.array([math.cos(s[0]), s[2] if len(s) > 2 else 0.0, math.sin(s[0])])
        v /= np.linalg.norm(v)
        n.append(v)
        w.append(np.abs(v[[0, 2]]) @ h[[0, 2]] + v[1] * h[1] - s[1])
        f.append(0.0)
    return np.asarray(c, dtype=float), np.asarray(R), np.stack(n), np.array(w), np.array(f)


def deg(x, y, z):
    return turned(*(math.radians(a) for a in (x, y, z)))


HALF, WALL_IN, WALL_OUT = 5.0, 1.20, 1.62         # (half its length; its walls' two faces)


class Tube(A.Piece):
    """Four stretches, each 2.5 m with a roof slab at its own height; the third has fallen in. The rock is three layers of plates
    round the hollow (`plates`), its cracks run between them, and where it is torn each plate ends somewhere else.
    What differs from tube to tube: LOOK."""
    h = 0.032
    tris, solid_tris, tex = 26000, 6000, 1280
    coarser = (2, 4, 6)
    shut = 0.03
    ao = 1.3
    core = 0.30
    grounded = False
    LOOK = {}

    def __init__(self):
        o = SITES[self.name]
        self.o, self.out = o, o["out"]
        L = np.array([[int(v) for v in r.split()] for r in o["land"].strip().split("\n")], dtype=np.float32) / 100
        self.L, self.Lt = L, T(L)
        self.H, self.R = o["H"], []
        for (y, *turn), z in zip(o["roofs"], (-3.75, -1.25, 3.75)):
            self.R.append((np.array([0, y, z]), deg(*turn)))
        self.R.insert(2, None)
        k = self.out
        self.sill = {s: o["walls"][(1 if s < 0 else 4)][0] + o["walls"][(1 if s < 0 else 4)][1] / 2 for s in (-1, 1)}, {s: o["walls"][(2 if s < 0 else 5)][0] + o["walls"][(2 if s < 0 else 5)][1] / 2 for s in (-1, 1)}
        self.holes = [(-1, -2.12), (-1, 1.94), (1, -1.42), (1, 1.84)]
        self.hz = {s: [z for a, z in self.holes if a == s] for s in (-1, 1)}
        self.lintel = {}
        for s, z in self.holes:                   # (so tall that a small demon walks through anywhere across the wall)
            g = max(float(self.ground(s * x, z + d)) for x in (1.1, 1.4, 1.7) for d in (-0.2, 0, 0.2))
            self.lintel[(s, z)] = 9.0 if s == k and z > 0 else g + 1.16
        top = max(max(r[0] for r in o["roofs"]) + 0.18, max(s[1] for s in o["steps"]))
        self.lo = (-3.25 if k < 0 else -1.95, -0.78, -7.16)
        self.hi = (1.95 if k < 0 else 3.25, top + 0.16, 7.16)
        self.floor = self.lo[1] + 0.05
        self.Hs = T([-9, *self.H, 9])
        z = np.linspace(-8, 8, 801)
        self.level = T(A.gaussian_filter(np.interp(z, [-3.75, -1.25, 1.25, 3.75], self.H), 40, mode="nearest"))    # (how high the lava stood, along the tube)
        self.build()

    # ---- the ground under it

    def ground(self, x, z):
        """(numpy) the map's ground at a place of the tube's own frame"""
        o = self.o
        mx, mz = (o["at"][0] + x, o["at"][1] + z) if o["yaw"] == 0 else (o["at"][0] + z, o["at"][1] - x)
        fx, fz = np.clip(mx - o["corner"][0], 0, self.L.shape[1] - 1.001), np.clip(mz - o["corner"][1], 0, self.L.shape[0] - 1.001)
        i, j = np.asarray(fx).astype(int), np.asarray(fz).astype(int)
        u, v = fx - i, fz - j
        a, b, c, d = self.L[j, i], self.L[j, i + 1], self.L[j + 1, i], self.L[j + 1, i + 1]
        return np.maximum(np.where(u >= v, a + (b - a) * u + (d - b) * v, a + (d - c) * u + (c - a) * v), -0.55)

    def land(self, P):
        o = self.o
        mx, mz = (o["at"][0] + P[:, 0], o["at"][1] + P[:, 2]) if o["yaw"] == 0 else (o["at"][0] + P[:, 2], o["at"][1] - P[:, 0])
        fx, fz = (mx - o["corner"][0]).clamp(0, self.L.shape[1] - 1.001), (mz - o["corner"][1]).clamp(0, self.L.shape[0] - 1.001)
        i, j = fx.long(), fz.long()
        u, v = fx - i, fz - j
        a, b, c, d = self.Lt[j, i], self.Lt[j, i + 1], self.Lt[j + 1, i], self.Lt[j + 1, i + 1]
        return torch.where(u >= v, a + (b - a) * u + (d - b) * v, a + (d - c) * u + (c - a) * v).clamp(min=-0.55)

    # ---- what lies about: blocks

    def build(self):
        o, k, g = self.o, self.out, np.random.default_rng(self.seed)
        self.piles, self.pile_core = [], []
        for n, (z, top, yaw) in enumerate(o["steps"]):
            self.pile(n, k * 2.3, z, top, yaw, g)
        self.piles = Heap(self.piles)
        self.fill = []
        for i, j in ((0, 1), (1, 2), (3, 4), (4, 5)):
            a, b = o["steps"][i], o["steps"][j]
            self.fill.append(((a[0] + b[0]) / 2, (0.50, 0.20, 2.3), min(a[1], b[1]) - 0.10))
        for z, top, _ in o["steps"]:
            a, b = abs(z) - 0.55, min(abs(z) + 0.55, HALF - 0.16)
            if b > a:
                self.fill.append((math.copysign((a + b) / 2, z), (0.14, (b - a) / 2, 1.68), top - 0.12))
        # the slab that leans, the old lining towards the way through; the heap it slid down on; the lump that took the wall with it
        c, tilt = np.array(o["slab"][0]), o["slab"][1]
        self.slab_c, self.slab_R = c, deg(0, 6.0, tilt)
        self.slab = Heap(self.slab_blocks(g))
        self.heap = Heap(self.heap_blocks(g))
        c, turn = np.array(o["lump"][0]), o["lump"][1]
        self.lump_c, self.lump_R = c, deg(*turn)
        self.lump = Heap(self.lump_blocks(g))
        self.rubble = Heap(self.rubble_blocks(g))

    def pile(self, n, x, z, top, yaw, g):
        """fallen blocks, one flat stone on top of them"""
        R = deg(0, yaw, 0)
        foot = min(float(self.ground(x + a, z + b)) for a in (-0.5, 0.5) for b in (-0.5, 0.5))
        thick = g.uniform(0.22, 0.40)
        lost = g.choice(4, 2, replace=False)
        s = [(math.radians(45 + 90 * c + g.uniform(-22, 22)), g.uniform(0.12, 0.23) * (1.0 if c in lost else 0.6), g.uniform(-0.3, 0.3)) for c in range(4)]
        self.piles.append(block((x, top - thick / 2, z), (0.60, thick / 2, 0.60), R, self.seed + 71 * n, rough=0.055, cuts=3, keep=(0.86, 0.94), flat=True, sides=s))
        y, lay = top - thick, 0
        while y > foot - 0.45:
            t = min(g.uniform(0.34, 0.62), y - foot + 0.62)
            split = [(2, 1), (1, 2), (2, 2), (1, 2), (2, 1)][int(g.integers(5))] if t > 0.3 else (1, 1)
            wx, wz = g.uniform(0.42, 0.58), g.uniform(0.42, 0.58)
            for a in range(split[0]):
                for b in range(split[1]):
                    sx = 1.2 * (1.0 if split[0] == 1 else (wx if a == 0 else 1 - wx))
                    sz = 1.2 * (1.0 if split[1] == 1 else (wz if b == 0 else 1 - wz))
                    cx = 0.0 if split[0] == 1 else (-0.6 + sx / 2 if a == 0 else 0.6 - sx / 2)
                    cz = 0.0 if split[1] == 1 else (-0.6 + sz / 2 if b == 0 else 0.6 - sz / 2)
                    p = R @ np.array([cx + g.uniform(-0.05, 0.04) * np.sign(cx), g.uniform(-0.05, 0.03), cz + g.uniform(-0.05, 0.04) * np.sign(cz)])
                    tt = t * g.uniform(1.12, 1.40)
                    self.piles.append(block((x + p[0], y - t / 2 + p[1], z + p[2]), (sx / 2 + 0.02, tt / 2, sz / 2 + 0.02), R @ deg(g.normal(0, 8), g.normal(0, 9), g.normal(0, 8)),
                                            self.seed + 1000 + 97 * n + 13 * lay + 5 * a + b, rough=0.15, cuts=7, keep=(0.70, 0.88)))
            y -= t
            lay += 1
        self.pile_core.append((x, z, top - 0.09, R))

    def slab_blocks(self, g):
        """a piece of the roof on edge: three sheets, as it broke off"""
        R, c = self.slab_R, self.slab_c
        out, k = [], self.out
        cracked = self.LOOK["slab"]
        for i, (x0, x1) in enumerate(((-0.15, -0.045), (-0.055, 0.065), (0.055, 0.15))):
            hy, hz = 0.85 - (0.0 if i == 1 else g.uniform(0.01, 0.07)), 0.60 - (0.0 if i == 1 else g.uniform(0.0, 0.05))
            for part in range(2 if cracked else 1):
                cy, h2 = (0.0, hy) if not cracked else ((-hy + 0.62) if part == 0 else (0.62 + 0.0), 0.0)
                if cracked == 1:                      # (snapped across)
                    lo, hi = (-hy, 0.12) if part == 0 else (0.135, hy)
                    cc, hh, zz, wz = (lo + hi) / 2, (hi - lo) / 2, 0.0, hz
                elif cracked == 2:                    # (split along its height)
                    lo, hi = (-hz, 0.05) if part == 0 else (0.065, hz)
                    cc, hh, zz, wz = 0.0, hy, (lo + hi) / 2, (hi - lo) / 2
                else:
                    cc, hh, zz, wz = 0.0, hy, 0.0, hz
                tw = deg(*(g.normal(0, 1.3, 3) * (1.0 if cracked else 0.3)))
                b = block(c + R @ np.array([k * (x0 + x1) / 2, cc, zz]), ((x1 - x0) / 2, hh, wz), R @ tw, self.seed + 300 + 7 * i + part, rough=0.03, cuts=0)
                n, w = [b[2]], [b[3]]
                for sy, sz in ((1, 1), (1, -1), (-1, 1), (-1, -1)):       # its corners, broken off (not where a crack meets it)
                    if cracked == 1 and (sy > 0) != (part == 1) or cracked == 2 and (sz > 0) != (part == 1):
                        continue
                    at = (sy > 0) * 2 + (sz > 0)
                    a = math.radians(self.LOOK["corner"][at] + g.uniform(-5, 5))
                    v = np.array([0.0, sy * math.sin(a), sz * math.cos(a)])
                    n.append(v[None])
                    w.append([abs(v[1]) * hh + abs(v[2]) * wz - self.LOOK["chipped"][at] - g.uniform(0.0, 0.03)])
                f = np.zeros(sum(len(q) for q in w))
                f[[0, 3]] = 1.0                       # (its two great faces)
                out.append((b[0], b[1], np.concatenate(n), np.concatenate(w), f))
        return out

    def heap_blocks(self, g):
        """between the slab and the far wall, nearly as high as the slab, so nobody drops in behind it"""
        k, out = self.out, []
        base = lambda z: float(self.ground(-k * 1.0, z))
        top = self.slab_c[1] + 0.85 * math.cos(math.radians(24)) - 0.05
        for i, (x, dy, z, hx, hy, hz) in enumerate(((0.92, 0.10, 0.98, 0.34, 0.26, 0.36), (0.98, 0.14, 0.42, 0.30, 0.24, 0.30), (0.88, 0.36, 0.70, 0.30, 0.22, 0.44), (1.05, 0.62, 0.95, 0.24, 0.24, 0.38), (1.06, 0.66, 0.42, 0.24, 0.22, 0.27),
                                                   (0.88, 0.90, 0.72, 0.26, 0.20, 0.42), (1.02, 1.0, 0.52, 0.22, 0.20, 0.30), (0.98, 1.05, 1.05, 0.25, 0.19, 0.30))):
            y = min(base(z) + dy * (top - base(z)) / 1.25, top - hy * 0.9)
            out.append(block((-k * x, y, z), (hx, hy, hz), deg(g.normal(0, 14), g.uniform(-30, 30), g.normal(0, 14)), self.seed + 400 + i, cuts=6))
        # smaller ones slid off its two ends
        for i, (x, z, s) in enumerate(((0.98, 1.46, 0.15), (0.80, 1.42, 0.10), (1.06, 0.02, 0.19), (0.84, 0.0, 0.12), (1.08, -0.30, 0.12), (0.62, 0.16, 0.08))):
            y = base(z) + s * 0.4
            out.append(block((-k * x, y, z), (s * 1.25, s * 0.8, s), deg(g.uniform(-25, 25), g.uniform(0, 360), g.uniform(-25, 25)), self.seed + 440 + i, cuts=6))
        return out

    def lump_blocks(self, g):
        R, c = self.lump_R, self.lump_c
        out = [block(c, (0.45, 0.45, 0.55), R, self.seed + 500, rough=0.05, cuts=5, keep=(0.80, 0.88))] if not self.LOOK["lump"] else [
            block(c + R @ np.array([0, 0, -0.17]), (0.45, 0.45, 0.375), R @ deg(1.5, -1, 1), self.seed + 501, rough=0.05, cuts=4, keep=(0.82, 0.9)),
            block(c + R @ np.array([0.01, -0.03, 0.385]), (0.44, 0.42, 0.165), R @ deg(-3, 2, -2), self.seed + 502, rough=0.05, cuts=3, keep=(0.84, 0.9))]
        k = self.out
        # what it came down on, where the ground lies lower
        for i, (a, b) in enumerate(((-0.12, -0.34), (0.14, 0.02), (-0.10, 0.36), (0.2, -0.36), (0.24, 0.34))):
            x, z = c[0] + k * a, c[2] + b
            low, high = float(self.ground(x, z)) - 0.12, c[1] - 0.36
            if high - low > 0.2:
                out.append(block((x, (low + high) / 2, z), (g.uniform(0.24, 0.32), (high - low) / 2, g.uniform(0.20, 0.27)), deg(g.normal(0, 6), g.uniform(-40, 40), g.normal(0, 6)), self.seed + 530 + i, cuts=6, keep=(0.74, 0.9)))
        # what closes the corners between it and the two ends of the wall, up to its own height
        for i, (x, dy, z, h) in enumerate(((1.42, 0.02, 2.10, (0.24, 0.40, 0.17)), (1.40, -0.02, 0.98, (0.24, 0.42, 0.22)), (1.66, -0.22, 2.22, (0.20, 0.26, 0.19)), (1.98, -0.24, 0.92, (0.22, 0.24, 0.20)))):
            z = z if k > 0 else 3.1 - z
            y = c[1] + dy
            low = float(self.ground(k * x, z))
            hy = max(h[1], (y + h[1] - low) / 2 + 0.05)
            out.append(block((k * x, y + h[1] - hy, z), (h[0], hy, h[2]), deg(g.normal(0, 6), g.uniform(-20, 20), g.normal(0, 6)), self.seed + 510 + i, cuts=6, keep=(0.76, 0.9)))
        return out

    def rubble_blocks(self, g):
        """small stones at the walls of the fallen stretch, a few at the mouths and round the piles: never in a way through"""
        k, out = self.out, []
        spots = []
        for i in range(self.LOOK["rubble"]):          # inside
            s = k if g.random() < 0.55 else -k
            spots.append((s, s * g.uniform(0.93, 1.12), g.uniform(-0.35, 2.85), 0.05 + 0.10 * g.random() ** 1.6))
        for i in range(self.LOOK["rubble"] // 2):     # outside, by the lump and at the foot of the far wall
            s = k if g.random() < 0.7 else -k
            spots.append((s, s * g.uniform(1.66, 1.96 if s == k else 1.72), g.uniform(0.0, 2.9), (0.06 + 0.12 * g.random() ** 1.5) * (1.0 if s == k else 0.6)))
        for e in (-1, 1):                             # at the piles' feet
            for i in range(9):
                t = g.uniform(0, 1)
                s = 0.08 + 0.15 * g.random() ** 1.3
                spots.append((0, k * (3.02 - 0.9 * s + g.uniform(-0.03, 0.03)), e * (3.0 + 3.8 * t), s) if i < 6 else (0, k * g.uniform(1.8, 2.8), e * (6.92 - 0.9 * s + g.uniform(-0.03, 0.03)), s))
        for i, (side, x, z, s) in enumerate(spots):
            if side and any(abs(z - h) < 0.30 + 1.5 * s for h in self.hz[side]) and not (side == k and abs(x) > 1.62 and z < 1.5):
                continue
            if any(abs(z + a) < 0.5 + s and abs(x - b) < 0.5 + s for a, b in self.LOOK.get("clear", [])):
                continue
            y = float(self.ground(x, z)) + s * 0.25
            out.append(block((x, y, z), (s * 1.3, s * 0.85, s), deg(g.uniform(-20, 20), g.uniform(0, 360), g.uniform(-20, 20)), self.seed + 600 + i, cuts=7, keep=(0.66, 0.84)))
        return out

    # ---- its rock

    def chips(self, P, near_edge, seed=0):
        c = facets(P + 0.03 * noise(P * 3.2, self.seed + 2 + seed)[:, None], self.seed + 3 + seed, (0.24, 0.17, 0.24), 1.0)
        return near_edge * (0.040 * (c + 0.05).clamp(min=0) + 0.040 * (noise(P * 3.1, self.seed + 4 + seed) - 0.1).clamp(min=0))

    def blocks(self, P, heap, seed, plain=0.30, open_=0.35, much=1.0, chip=1.0, lip=0.07, torn=0.0):
        """a Heap as rock: its blocks' faces chipped, broken"""
        out = torch.full_like(P[:, 0], BIG)
        m = heap.near(P)
        if not len(m):
            return out
        Q = P[m]
        d, edge, flat, who = heap.dist(Q)
        n = torch.exp(-(edge / lip) ** 2)
        if torn:                                      # (a plate: its great faces whole, its rim ragged)
            d = d + (1 - flat) * (facets(Q, self.seed + seed + 14, (0.15, 0.13, 0.15), torn) + 0.35 * torn * noise(Q * 9.0, self.seed + seed + 15))
        d = d + chip * self.chips(Q, n, seed) * (1 - 0.45 * flat) + crag(Q, self.seed + seed + 5, much) * (1 - (1 - plain) * flat)
        # a crack or two of its own
        q = Q + 0.05 * torch.stack([noise(Q * 3.0, seed + 8), noise(Q * 3.0, seed + 9), noise(Q * 3.0, seed + 10)], -1)
        e, r, _ = cells(torch.stack([(q[:, 0] + 0.6 * q[:, 1]) / 0.42, (q[:, 2] - 0.5 * q[:, 1]) / 0.42], -1), who.int() * 3, self.seed + seed + 11)
        d = d + (r[:, 0] > 1 - open_).float() * 0.016 * (1 - sm(0.004, 0.028, e))
        out[m] = d
        return out

    def height(self, i, Z):
        """how high stretch i's hollow stands, eased from one roof slab to the next where nothing broke"""
        if i > 1:
            return torch.full_like(Z, float(self.H[i]))
        t = sm(-2.9, -2.1, Z)
        return self.H[0] + (self.H[1] - self.H[0]) * t

    def cav(self, ax, y):
        """the hollow (negative inside): y over the stretch's height"""
        return smax(smax(ax - WALL_IN, 0.788 * ax + 0.616 * y - 1.924, 0.34), y - 2.39, 0.34)

    def lining(self, P, i, y, ax):
        """[how far the lining stands into the hollow (m), 1 where it has come off, how near a ledge's lip, how near a crack of it]"""
        X, Z = P[:, 0], P[:, 2]
        L = self.LOOK
        side = (X > 0).float() * 7.0
        s = torch.where(y < 1.0, y - 1.0, 1.35 * torch.atan2(y - 1.0, ax))        # (up the wall and on over the ceiling)
        q = torch.stack([s, side, Z], -1)
        d = 0.012 * fbm(q * T([1.7, 1.0, 0.45]), self.seed + 20, 2)
        # flow lines: long, along the tube, a little up and down
        w = s + 0.05 * noise(q * T([0.6, 1.0, 0.55]), self.seed + 21)
        n = noise(torch.stack([w * 8.5, side, Z * 0.30], -1), self.seed + 22)
        n2 = noise(torch.stack([w * 21.0, side, Z * 0.55], -1), self.seed + 23)
        d = d + 0.011 * (0.4 - n.abs()) * 1.6 + 0.0042 * n2
        # ledges, where the lava stood for a while: level on top, hollow under
        at = ((Z + 8) * 50).clamp(0, 799)
        j = at.long()
        v = P[:, 1] - (self.level[j] + (self.level[j + 1] - self.level[j]) * (at - j))
        lip = torch.zeros_like(d)
        for a, (up, much, tall) in enumerate(L["ledges"]):
            u = v - up - 0.03 * noise(torch.stack([Z * 0.5, side, Z * 0.0 + a * 3.0], -1), self.seed + 24)
            full = 0.30 + 0.70 * sm(-0.35, 0.15, noise(torch.stack([Z * 0.75, side, Z * 0.0 + a * 5.0], -1), self.seed + 25))
            under = ((u + tall) / tall).clamp(0, 1) ** 2.2
            d = d + much * full * torch.where(u <= 0, under, 1 - sm(0.0, 0.030, u))
            lip = torch.maximum(lip, full * torch.exp(-(u / 0.022) ** 2))
        d = d - 0.020
        # where it came off: whole plates of it, most by the breaks
        worst = torch.minimum(torch.minimum((Z - 0.0).abs(), (Z - 2.5).abs()), (5.0 - Z.abs()).clamp(min=0) * 1.5)
        c = 0.46
        e, r, _ = cells(torch.stack([s / c + 0.18 * noise(P * 2.6, self.seed + 26), Z / (c * 1.35) + 0.18 * noise(P * 2.6, self.seed + 27)], -1), side.int(), self.seed + 28)
        e = e * c
        off = (r[:, 4] < L["bare"] + 0.42 * torch.exp(-worst / 0.55)).float() * sm(0.0, 0.012, e)
        crack = (1 - sm(0.002, 0.010, e)) * (r[:, 2] > 0.62).float()
        return d, off, lip, crack

    def stretch(self, P, i, parts=False):
        """one of the four stretches, its walls with it. P: only points round it"""
        L, k, seed = self.LOOK, self.out, self.seed
        X, Y, Z = P[:, 0], P[:, 1], P[:, 2]
        ax, H = X.abs(), self.H[i]
        y = Y - H
        z0, z1 = -5.0 + 2.5 * i, -2.5 + 2.5 * i
        away = X * k < 0                              # the side without steps
        # outside: the wall, the haunch, the roof slab lying on them
        low = smax(smax(ax - WALL_OUT, 0.788 * ax + 0.616 * y - 2.283, 0.06), y - 2.57, 0.05)
        walk = torch.zeros_like(X)
        if self.R[i] is not None:
            c, R = self.R[i]
            q = (P - T(c)) @ T(R)
            bite = 0.05 * (0.5 + 0.5 * noise(torch.stack([X * 0, X.sign() * 3.0, Z * 2.1], -1), seed + 40)) + 0.02 * noise(P * 5.0, seed + 41)
            slab = smax(q[:, 0].abs() - 1.005 + bite, q[:, 1] - 0.18, 0.02)
            outer = smin(low, slab, 0.10)
            walk = sm(0.0, 0.03, low - slab) * sm(0.06, 0.11, q[:, 1]) * sm(1.03, 0.97, q[:, 0].abs())
        else:
            outer = low
        yc = y if i > 1 else Y - self.height(i, Z)
        cav = self.cav(ax, yc)
        near = torch.nonzero((torch.maximum(outer, -cav) < 0.22) & (Z > z0 - 0.4) & (Z < z1 + 0.4))[:, 0]
        out = torch.maximum(torch.maximum(outer, -cav), torch.maximum(z0 - 0.3 - Z, Z - z1 - 0.3))
        if not len(near):
            return (out, None) if parts else out
        P, X, Y, Z, y, yc, ax, away, outer, cav, walk = P[near], X[near], Y[near], Z[near], y[near], yc[near], ax[near], away[near], outer[near], cav[near], walk[near]
        left = (X < 0).float()
        # the plates it is broken into: up the wall, on over the roof
        seam = y - 1.46 - 0.15 * noise(torch.stack([X * 0, X.sign(), Z * 1.1], -1), seed + 30) - 0.09 * noise(P * 2.4, seed + 48) - 0.03 * noise(P * 6.0, seed + 47)
        up = seam > 0
        rise = sm(-0.014, 0.014, seam)
        if i == 2:
            up, rise = up & away, rise * away.float()
            seam = torch.where(away, seam, torch.full_like(seam, 1.0))
        phi = torch.atan2(y - 1.0, X)
        S = torch.where(up, 1.45 * phi + 11.0 * i, Y + 23.0 * left + 3.0)
        W = [0.045 * noise(P * 1.7, seed + 31 + a) + 0.016 * noise(P * 6.5, seed + 37 + a) for a in (0, 1)]
        t = -outer
        T1, T2 = L["layers"]
        w = 0.045 * noise(P * 1.3, seed + 33) + 0.014 * noise(P * 5.0, seed + 42)
        cu, cz = L["plate"]
        c = min(cu, cz)
        pat = []
        for lay in range(3):
            f = (1.0, *L["under"])[lay]
            e, r, rel = cells(torch.stack([(S + W[0]) / (cu * f), (Z + W[1]) / (cz * f) + 0.31 * lay], -1), torch.full_like(near, lay * 5 + 1).int(), seed + 34, L["even"])
            e = torch.minimum(e * c * f, seam.abs() * 1.6)           # (every plate ends where the vault starts from the wall)
            step = sm(0.0, 0.014, e)[:, None]                  # (all it has of its own fades out at its rim: no jumps, or the pictures come out in stripes)
            pat.append((e, 0.5 + (r - 0.5) * step, rel * step, r, sm(0.0, 0.05, e)))
        # (the layers are not one as thick as the next, nor the same from plate to plate)
        t1, t2 = t - T1 - w - 0.09 * (pat[0][3][:, 2] - 0.5) * pat[0][4], t - T2 - w - 0.09 * (pat[1][3][:, 2] - 0.5) * pat[1][4]
        lay = sm(-0.012, 0.012, t1), sm(-0.012, 0.012, t2)

        def layered(f):
            a = [f(p) for p in pat]
            return (a[0] + (a[1] - a[0]) * lay[0]) * (1 - lay[1]) + a[2] * lay[1]

        fade = sm(-0.25, 0.35, noise(P * 1.35, seed + 43))                       # (a crack opens and closes again on its way)

        def face(p, amp, tilt, wide, deep):
            e, r, rel = p[:3]
            b = (r[:, 0] - 0.5) * 2 * amp + (rel[:, 0] * (r[:, 1] - 0.5) + rel[:, 1] * (r[:, 2] - 0.5)) * c * tilt
            return b + pit(e, wide * (0.2 + (0.4 + 0.9 * r[:, 3]) * fade), deep * (0.08 + 0.92 * fade))
        amp = (L["bumps"][0] + (L["bumps"][1] - L["bumps"][0]) * rise) * (1 - walk) + 0.009 * walk
        tilt = 0.28 * (1 - walk) + 0.030 * walk
        wide, deep = 0.019 - 0.008 * walk, 0.040 - 0.022 * walk
        d0, d1 = face(pat[0], amp, tilt, wide, deep), face(pat[1], amp, tilt * 0.7, wide, deep)
        # each of them split again, finer
        f = L["split"]
        e, r, rel = cells(torch.stack([(S + 1.6 * W[1]) / f, (Z - 1.6 * W[0]) / (f * 1.25)], -1), torch.full_like(near, 23).int(), seed + 44, 0.85)
        sub = (r[:, 0] - 0.5) * 0.022 + (rel[:, 0] * (r[:, 1] - 0.5) + rel[:, 1] * (r[:, 2] - 0.5)) * f * 0.17
        fine = sub * sm(0.0, 0.010, e * f) * (1 - 0.75 * walk) + 0.011 * (1 - sm(0.002, 0.012, e * f)) * (r[:, 3] > 0.35).float()
        d0, d1 = d0 + fine, d1 + fine
        gone = (pat[0][3][:, 4] < torch.where(up, torch.full_like(X, L["gone"][1]), torch.full_like(X, L["gone"][0])) * (1 - walk) + L["gone"][2] * walk).float() * sm(0.0, 0.016, pat[0][0])
        d0 = d0 + (d1 + (0.045 + 0.04 * rise) * (1 - walk) + 0.018 * walk - d0) * gone
        rough = crag(P, seed + 5, 0.9)
        chip = self.chips(P, torch.ones_like(X))
        edge = torch.exp(-(pat[0][0] / 0.04) ** 2)
        face_out = outer + d0 + (rough + chip * edge) * (1 - 0.45 * walk) - 0.006 - 0.008 * walk
        # torn: each plate of each layer ends somewhere else, the lower ones farther back
        r3, r1, eL = layered(lambda p: p[1][:, 3]), layered(lambda p: p[1][:, 1]), layered(lambda p: p[0])
        relL = layered(lambda p: (p[2] * (p[1][:, [0, 4]] - 0.5)).sum(-1)) * c
        deepr = 0.5 * (lay[0] + lay[1])
        haunch = rise * (1 - sm(1.10, 0.74, ax)) * (0.6 if i in (0, 3) else 1.0)
        big = noise(torch.stack([S * 1.7, X.sign(), Z.sign() * 2.0], -1), seed + 45)
        J = (1 - haunch) * (rise * (0.045 * (2 * r3 - 1) + 0.34 * deepr * r3 ** 1.4) + (1 - rise) * (0.16 * r3 + 0.10 * big).clamp(min=-0.05)) + haunch * (L["torn"] * (0.15 + 0.85 * r3) * (0.75 + 0.5 * big) - 0.05)
        J = J + 0.55 * relL * (1 - 0.7 * walk) + 0.8 * fine
        soft = torch.where(away, 1 - 0.7 * haunch, torch.ones_like(X))            # (where its neighbour's haunch goes on)
        J = J + 0.026 * L["sheet"] * fade * (1 - sm(0.002, 0.012, torch.minimum(t1.abs(), t2.abs()))) + L["joint"] * pit(eL, 0.014, 0.03) + 1.4 * rough
        for x, h, z, wide_ in L.get("calm", ()):       # (one plate's end stood out here with a round lower rim: it looked like a drip)
            g = torch.exp(-((((X - x) / wide_) ** 2 + ((Y - h) / (1.5 * wide_)) ** 2 + ((Z - z) / 0.5) ** 2) ** 2))
            J = J + g * (0.07 + 0.10 * big + 1.4 * rough - J)
        lo_end, hi_end = z0 - Z, Z - z1
        # (inner joints: the walls run on into each other, the roof only as far as its own stretch)
        free = rise
        if i in (1, 3):       # (and a wall that stands higher than what is left of the next stretch's ends there too)
            free = torch.maximum(rise, sm(-0.014, 0.014, Y - torch.where(away, torch.full_like(Y, self.H[2] + 1.44), torch.full_like(Y, self.sill[i // 2][k] - 0.03))))
        lo_end = lo_end + J if i == 0 else lo_end - 0.25 + free * (0.25 - {1: 0.05, 2: 0.14, 3: 0.0}[i] + (soft * J if i == 3 else 0.4 * J))
        hi_end = hi_end + J if i == 3 else hi_end - 0.25 + free * (0.25 - {0: 0.05, 1: 0.0, 2: 0.10}[i] + (soft * J if i == 1 else 0.4 * J))
        # (steep where one plate ends and the next goes on: measured back to about true distance, near the surface)
        hump = lambda x: 4 * x * (1 - x)
        much = 0.17 + (L["torn"] - 0.17) * haunch
        jump = [(pat[a_][1][:, 3] - pat[a_ + 1][1][:, 3]).abs() * much / 0.024 * 1.5 for a_ in (0, 1)]
        steep = 1 + jump[0] * hump(lay[0]) + jump[1] * hump(lay[1]) + 4 * hump(sm(0.0, 0.014, eL))

        def true(v):
            w_ = sm(0.025, 0.08, v.abs())
            return v * ((1 - w_) / steep + w_)
        ends = true(torch.maximum(lo_end, hi_end))
        if i == 2:      # nothing left of the roof; its far haunch stands, the near one is gone down to the wall
            far = (1.2 - ax) * 0.616 + (y - 1.88) * 0.788 - 0.60 + J + 0.09 * noise(Z[:, None] * T([[1.4, 0, 0]]), seed + 46)
            wall = torch.where(Z < self.hz[k][1], torch.full_like(Y, self.sill[0][k]), torch.full_like(Y, self.sill[1][k]))
            stub = Y - wall + 0.5 * J + 0.035 * (2 * r1 - 1) + 0.01
            ends = smax(ends, true(torch.where(away, far, stub)), 0.02)
        # inside
        lin, off, lip, crack = self.lining(P, i, yc, ax)
        skin = -cav - lin + 0.010 * crack
        inner = skin + (-cav + 0.030 + 0.6 * face(pat[2], 0.012, 0.10, 0.02, 0.03) + 1.2 * rough - skin) * off
        # (the lining's own thickness shows where the tube is torn)
        ends = ends + 0.022 * (1 - sm(0.003, 0.014, (cav + 0.045).abs())) - 0.02 * sm(-0.045, -0.03, cav)
        rim = torch.exp(-((face_out - ends) / 0.06) ** 2) * (1 - 0.6 * walk)      # (corners knocked off all along the torn edges)
        d = smax(smax(face_out, ends, 0.016) + rim * (0.9 * chip + 0.010), inner, 0.018)
        # the holes in its walls: clear width kept, the outside of them broken wider
        for s, z in self.holes:
            m = torch.nonzero((X * s > 0) & ((Z - z).abs() < 0.6))[:, 0]
            if not len(m):
                continue
            flare = 0.24 * sm(0.21, 0.03, t[m]) * r3[m] ** 1.5
            dz = Z[m] - z
            r9 = torch.where(dz > 0, r3[m], r1[m])
            gap = dz.abs() - 0.281 - 0.026 * r9 - 0.4 * pit(eL[m], 0.014, 0.02) - flare - (0.6 * rough[m]).clamp(min=0.0, max=0.014) - 0.012 * sm(-0.03, 0.0, cav[m])
            to = 1 if z * s > 0 else -1              # (a slab that came down on one end lies over it)
            lint = (Y[m] - self.lintel[(s, z)] - (0.80 if s > 0 else 0.5) * (dz * to + 0.27) - 0.07 * r3[m] - 1.5 * rough[m]) * 0.85
            cut = smax(gap, lint, 0.04) if self.lintel[(s, z)] < 8 else gap
            d[m] = smax(d[m], -cut, 0.016)
        out[near] = d
        if not parts:
            return out
        inside = ((inner > face_out - 0.012) & (inner > ends - 0.012)).float()
        return out, (near, dict(inside=inside * (1 - off), bare=inside * off, lip=lip * inside, walk=walk, edge=torch.minimum(pat[0][0], torch.full_like(X, 1.0)), tone=pat[0][3][:, 1] - 0.5, torn=(ends > torch.maximum(face_out, inner)).float(), up=rise, crack=crack))

    def apron(self, P, land):
        """at the walls' feet inside: ropes of the last lava that crept along here; in the fallen stretch crumbled rock"""
        X, Y, Z = P[:, 0], P[:, 1], P[:, 2]
        side = (X > 0).float() * 9.0
        u = WALL_IN - X.abs()
        flat = torch.stack([X, torch.zeros_like(X), Z], -1)
        broke = sm(-0.5, -0.1, Z) * sm(3.0, 2.6, Z)
        clear = sm(5.0, 4.7, Z.abs())
        for s, z in self.holes:                       # (none before the side holes)
            clear = torch.where(X * s > 0, clear * sm(0.33, 0.62, (Z - z).abs()), clear)
        # toes of lava that crept out along the wall and stopped, each wrinkled into ropes round the place it came from
        long, tight = self.LOOK["ropes"]
        c = torch.floor(Z / long)
        best = torch.full_like(X, -1.0)
        for j in (-1, 0, 1):
            n = (c + j).int()
            r = [A.hsh(n, side.int(), n * 0 + self.seed + 50 + q) for q in range(4)]
            z = (c + j + 0.5 + 0.6 * (r[0] - 0.5)) * long
            R = 0.17 + 0.19 * r[1]
            d = torch.stack([(Z - z) * R / (long * (0.52 + 0.25 * r[2])), u + 0.03], -1).norm(dim=-1) + 0.035 * noise(flat * 4.0, self.seed + 51) + 0.008 * noise(flat * 14.0, self.seed + 52)
            t = d / R
            top = 0.028 + (0.030 + 0.045 * r[3]) * (1 - t * t) - 0.30 * (d - R).clamp(min=0)
            top = top + 0.017 * ((torch.sin(d / tight * math.pi).abs() - 0.6) * sm(1.05, 0.85, t) * sm(0.05, 0.3, t))
            best = torch.maximum(best, top)
        lump = 0.075 * (1 - u / 0.30) + facets(flat, self.seed + 53, (0.17, 1.0, 0.17), 0.045) + 0.015 * noise(flat * 5.0, self.seed + 54)
        top = land + torch.where(broke > 0.5, lump, best) * clear - 0.13 * (1 - clear)
        return torch.maximum(torch.maximum((Y - top) * 0.85, -0.07 - u), torch.maximum(land - 0.16 - Y, Z.abs() - 4.97))

    def field(self, P):
        land = self.land(P)
        X, Y, Z = P[:, 0], P[:, 1], P[:, 2]
        k = self.out
        d = torch.full_like(X, 0.6)
        m = torch.nonzero((X.abs() < 2.1) & (Z.abs() < 5.4))[:, 0]
        for i in range(4):
            z0 = -5.0 + 2.5 * i
            n = m[(Z[m] > z0 - 0.4) & (Z[m] < z0 + 2.9)]
            if len(n):
                d[n] = torch.minimum(d[n], self.stretch(P[n], i))
        # the piles, and what holds them together inside
        m = torch.nonzero((X * k > 1.35) & (Z.abs() > 2.7))[:, 0]
        if len(m):
            Q = P[m]
            a = self.blocks(Q, self.piles, 200)
            for x, z, top, R in self.pile_core:
                q = (Q - T([x, 0, z])) @ T(R)
                across = torch.maximum(torch.maximum(q[:, 0].abs(), q[:, 2].abs()) - 0.50, (q[:, 0].abs() + q[:, 2].abs()) * 0.7071 - 0.56)
                a = smin(a, torch.maximum(across, Q[:, 1] - top) + crag(Q, self.seed + 210, 1.6), 0.03)
            for z, w, top in self.fill:               # (between two piles, and between them and the wall)
                b = torch.maximum(torch.maximum((Q[:, 2] - z).abs() - w[1], (Q[:, 0] * k - w[2]).abs() - w[0]), Q[:, 1] - top - 0.06 * noise(Q * T([2.4, 0, 2.4]), 211)) + 0.05 * noise(Q * 2.7, self.seed + 213) + crag(Q, self.seed + 212, 2.0)
                a = smin(a, b, 0.02)
            d[m] = torch.minimum(d[m], a)
        m = torch.nonzero((Z > -0.9) & (Z < 3.4) & (X.abs() < 2.7))[:, 0]
        if len(m):
            Q = P[m]
            q = (Q - T(self.slab_c)) @ T(self.slab_R)
            a = self.blocks(Q, self.slab, 220, much=0.5, open_=0.0, chip=0.5, lip=0.025, torn=0.05)
            n = noise(torch.stack([q[:, 1] * 9.0, q[:, 0] * 0, q[:, 2] * 0.4], -1), self.seed + 221)
            a = a - sm(0.10, 0.135, q[:, 0] * k) * 0.006 * (0.4 - n.abs())                    # (the lining on it still shows its flow lines)
            behind = q[:, 0] * k + 0.06 - 2.0 * sm(-0.32, -0.45, q[:, 1])        # (the heap stays behind the slab, but for what holds its foot)
            a = torch.minimum(a, smax(self.blocks(Q, self.heap, 230), behind, 0.02))
            back = torch.maximum(torch.maximum(q[:, 0] * k + 0.05, (Q[:, 2] - 0.74).abs() - 0.52), torch.maximum(-1.30 - Q[:, 0] * k, Q[:, 1] - self.slab_c[1] - 0.56))
            a = smin(a, back + crag(Q, self.seed + 231, 2.0), 0.03)
            q = (Q - T(self.lump_c)) @ T(self.lump_R)
            a = torch.minimum(a, self.blocks(Q, self.lump, 240))
            d[m] = torch.minimum(d[m], a)
        d = torch.minimum(d, self.blocks(P, self.rubble, 250))
        m = torch.nonzero((X.abs() < 1.32) & (Z.abs() < 5.1) & ((Y - land).abs() < 0.3))[:, 0]
        if len(m):
            d[m] = smin(d[m], self.apron(P[m], land[m]), 0.02)
        return torch.maximum(d, land - 0.60 - Y)

    def solid_field(self, D, h):
        return A.closed(D, h, self.CLOSE)

    CLOSE = 0.17

    def extras(self, raw):
        """what nobody can ever see is left out: the undersides in the ground, and the walls of hollows shut in between the blocks"""
        for tag in ("", "_1", "_2", "_3", "_solid"):
            f = os.path.join(raw, self.name + tag + ".bin")
            if not os.path.exists(f):
                continue
            b = open(f, "rb").read()
            n, t = np.frombuffer(b[:8], "<i4")
            p, nr = np.frombuffer(b[8:8 + n * 12], "<f4").reshape(-1, 3), np.frombuffer(b[8 + n * 12:8 + n * 24], "<f4").reshape(-1, 3)
            i = np.frombuffer(b[8 + n * 24:], "<i4").reshape(-1, 3)
            under = self.ground(p[:, 0], p[:, 2]) - p[:, 1]
            fn = nr[i].mean(1)
            drop = (under[i].min(1) > 0.52) | ((under[i].min(1) > 0.08) & (fn[:, 1] < -0.45))
            part = connected_components(coo_matrix((np.ones(t * 2, bool), (i[:, [0, 1]].ravel(), i[:, [1, 2]].ravel())), (n, n)), directed=False)[1][i[:, 0]]
            q = p[i]
            cr = np.cross(q[:, 1] - q[:, 0], q[:, 2] - q[:, 0])
            cr = np.where(((cr * fn).sum(1) < 0)[:, None], -cr, cr)
            shut = np.bincount(part, (q.mean(1) * cr).sum(1)) < 0          # (its faces look inwards)
            print("   %d triangles of hollows shut in" % shut[part].sum(), end="")
            drop |= shut[part]
            up = np.full(part.max() + 1, 9.0)
            np.minimum.at(up, part, under[i].min(1))
            drop |= up[part] > 0.04                                        # (and whatever lies in the ground altogether)
            i = i[~drop]
            used = np.zeros(n, bool)
            used[i] = True
            new = np.cumsum(used) - 1
            with open(f, "wb") as fh:
                fh.write(np.array([used.sum(), len(i)], dtype="<i4").tobytes() + p[used].astype("<f4").tobytes() + nr[used].astype("<f4").tobytes() + new[i].astype("<i4").tobytes())
            print("   %s%s: %d triangles under the ground left out, %d stay" % (self.name, tag, drop.sum(), len(i)))

    # ---- its colours

    def what(self, P):
        """[inside skin, bare inside, ledge's lip, worn edge (m to it), the plate's own shade, torn, on a stretch at all]"""
        best = torch.full((len(P),), 0.03, device=P.device)
        out = torch.zeros(len(P), 7, device=P.device)
        out[:, 3] = 1.0
        for i in range(4):
            z0 = -5.0 + 2.5 * i
            m = torch.nonzero((P[:, 0].abs() < 1.95) & (P[:, 2] > z0 - 0.4) & (P[:, 2] < z0 + 2.9))[:, 0]
            if not len(m):
                continue
            d, got = self.stretch(P[m], i, True)
            if got is None:
                continue
            near, w = got
            mm = m[near]
            a = d[near].abs()
            b = a < best[mm]
            v = torch.stack([w["inside"], w["bare"], w["lip"], w["edge"], w["tone"], w["torn"], torch.ones_like(a)], -1)
            best[mm] = torch.where(b, a, best[mm])
            out[mm] = torch.where(b[:, None], v, out[mm])
        return out

    def grained(self, P, N):
        a = look3("basalt", P, N, 1.4)
        y = P[:, 1]
        # the glassy skin inside is finer, drawn out along the tube
        ins = self.inside(P)
        q = torch.stack([y * 34.0, P[:, 0] * 34.0 * N[:, 1].abs(), P[:, 2] * 1.3], -1)
        s = noise(q, 61)
        h = a[:, 0] * (0.0062 * (1 - 0.72 * ins)) + 0.0016 * s * ins + 0.0012 * noise(P * 48, 5)
        return h, a[:, 1] * (1 - 0.4 * ins) + 0.5 * s * ins

    def inside(self, P):
        """1 on the faces towards the hollow"""
        out = torch.zeros(len(P), device=P.device)
        for i in range(4):
            z0 = -5.0 + 2.5 * i
            m = (P[:, 2] >= z0) & (P[:, 2] < z0 + 2.5)
            y = P[:, 1] - (self.H[i] if i > 1 else self.height(i, P[:, 2]))
            c = self.cav(P[:, 0].abs(), y)
            out = torch.where(m, (1 - sm(0.03, 0.05, c)), out)
        return out

    def colours(self, P, n1, N, fine, light, bulge, ao):
        w = self.what(P)
        land = self.land(P)
        up = P[:, 1] - land
        broad, mid = fbm(P * 0.9, 81, 3), fbm(P * 3.1, 84, 3)
        ins = w[:, 0]
        n = noise(P * T([5.0, 3.2, 5.0]), self.seed + 60)
        some = sm(-0.35, 0.35, noise(P * 1.6, self.seed + 65))                  # (not every corner alike, or it looks like a laid wall)
        worn = torch.exp(-(w[:, 3] / (0.035 + 0.02 * n)) ** 2) * w[:, 6] * (1 - ins) * some
        # broken basalt: corners paler than faces
        r = 0.39 + 0.09 * broad + 0.07 * mid + 0.16 * light + 0.12 * w[:, 4] + 0.10 * worn
        r = r + (0.34 + 0.34 * some) * sm(0.05, 0.40, bulge + 0.12 * light + 0.05 * mid) - 0.26 * sm(0.05, 0.6, -bulge)
        r = r - 0.05 * w[:, 5]
        # the skin inside: glassy, paler along the ledges' lips (as light as the rock outside: it is dark enough in there, and painted dark it was black)
        g = 0.43 + 0.08 * broad + 0.05 * mid + 0.15 * light + 0.26 * sm(0.08, 0.42, bulge) + 0.26 * w[:, 2] - 0.12 * sm(0.05, 0.6, -bulge)
        r = r + (g - r) * ins
        ash = sm(0.60, 0.95, n1[:, 1] + 0.20 * mid + 0.10 * light) * (0.45 + 0.55 * sm(-0.4, 0.4, broad + 0.6 * mid)) * (1 - 0.75 * ins)
        # rust: thin runs down the outside; inside lines of it along the way the lava went
        rust = sm(0.10, 0.55, fbm(P * T([3.4, 0.75, 3.4]), 88, 3) + 0.25 * mid) * sm(-0.05, 0.4, fbm(P * T([0.7, 1.1, 0.7]), 92, 2)) * 0.75
        q = torch.stack([(P[:, 1] + 0.4 * P[:, 0].abs()) * 13.0, (P[:, 0] > 0).float() * 7.0, P[:, 2] * 0.35], -1)
        line = (1 - sm(0.02, 0.16, noise(q, self.seed + 62).abs())) * sm(-0.1, 0.3, noise(q * T([0.3, 1.0, 1.6]), self.seed + 63))
        rust = rust * (1 - ins) + ins * 0.95 * line + 0.45 * w[:, 1]
        r = r + 0.10 * ins * line
        # the ropes at the foot of the walls: glassy too, hardly any ash in here; and the shade where it all meets the ground
        toe = (1 - sm(1.20, 1.26, P[:, 0].abs())) * (P[:, 2].abs() < 5.05).float() * (1 - sm(0.13, 0.17, up)) * (1 - ins) * (1 - w[:, 6] * sm(0.10, 0.12, up))
        r = r + (0.38 + 0.07 * broad + 0.14 * light + 0.30 * sm(0.05, 0.45, bulge) - 0.14 * sm(0.05, 0.6, -bulge) - r) * toe
        ash = ash * (1 - 0.72 * toe)
        r = r - 0.09 * torch.exp(-(up.clamp(min=0) / 0.06) ** 2)
        return torch.stack([r, ash, rust.clamp(0, 1), self.hot(P, up, bulge, ao)], -1)

    def hot(self, P, up, bulge, ao):
        """how much a crack glows: only low down, only where the lava is near"""
        return torch.zeros(len(P), device=P.device)


class TubeWest(Tube):
    """by the lava: thick blocky rock, three ledges, the slab snapped across"""
    name, seed = "tube_w", 4100
    LOOK = dict(ledges=[(-0.62, 0.062, 0.20), (-0.16, 0.040, 0.12), (0.34, 0.070, 0.24), (0.86, 0.046, 0.15), (1.34, 0.036, 0.12)], bare=0.09, layers=(0.14, 0.27), plate=(0.80, 1.00), split=0.40, even=0.84, under=(0.86, 0.95), joint=0.5, sheet=0.7, chipped=(0.05, 0.10, 0.24, 0.02),
                bumps=(0.036, 0.055), gone=(0.14, 0.24, 0.10), torn=0.30, slab=1, corner=(42, 50, 38, 55), lump=0, rubble=30, ropes=(0.62, 0.052))

    def hot(self, P, up, bulge, ao):
        near = sm(-0.5, 2.0, P[:, 0]) * sm(-2.5, 0.5, P[:, 2])                  # (the lava lies on its +x side, from the middle on)
        return sm(0.10, 0.5, -bulge) * sm(0.42, 0.05, up) * sm(0.7, 0.3, ao) * near * sm(-0.1, 0.35, noise(P * 1.3, self.seed + 64))


class TubeEast(Tube):
    """a stack of thin flows: many sheets, big plates of them gone; the slab whole"""
    name, seed = "tube_e", 5200
    LOOK = dict(ledges=[(-0.70, 0.050, 0.16), (-0.28, 0.066, 0.26), (0.18, 0.040, 0.10), (0.56, 0.070, 0.20), (1.12, 0.046, 0.16)], bare=0.05, layers=(0.10, 0.22), plate=(0.46, 1.45), split=0.60, even=0.84, under=(1.9, 2.4), joint=0.2, sheet=1.0, chipped=(0.10, 0.03, 0.03, 0.27),
                bumps=(0.026, 0.035), gone=(0.30, 0.36, 0.22), torn=0.26, slab=0, corner=(50, 36, 48, 40), lump=1, rubble=26, ropes=(0.80, 0.046), clear=[(6.8, -1.44), (6.51, -3.39)], calm=[(-1.47, 1.25, -5.0, 0.30)])


class TubeNorth(Tube):
    """cooled slowly: small columns stand round the hollow, their ends outside; the slab split along its height"""
    name, seed = "tube_n", 6300
    LOOK = dict(ledges=[(-0.55, 0.062, 0.22), (0.22, 0.050, 0.12), (0.52, 0.036, 0.09), (0.72, 0.058, 0.13), (1.24, 0.046, 0.18)], bare=0.13, layers=(0.17, 0.30), plate=(1.55, 0.44), split=0.70, even=0.62, under=(1.0, 0.8), joint=0.4, sheet=0.25, chipped=(0.04, 0.13, 0.17, 0.04),
                bumps=(0.026, 0.040), gone=(0.10, 0.18, 0.08), torn=0.28, slab=2, corner=(46, 44, 56, 40), lump=0, rubble=34, ropes=(0.52, 0.058))


A.PIECES.update({c.name: c for c in (TubeWest, TubeEast, TubeNorth)})
