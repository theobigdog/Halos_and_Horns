# Ash Island's burnt trees, for tools/ash_sculpt.py (the same steps as its stone): a tall snapped snag, a leaning tree with a few
# bare limbs, a split and hollow trunk, a fallen one and a stump. As in the stone tree (ash_tree.py) each is strands of wood,
# running from the tip of a root up the trunk or out along a limb, so nothing in it is joined on; but this is wood: a bark of
# char cracked into plates, fallen away here and there to gray heartwood, and splinters where it snapped.
# The char's finest cracks and the wood's fibres are ONE picture for all five (assets/ash/char.res, from ash_grain/char.jpg and
# heart.jpg, made on the PC's own graphics card with SDXL). It is wrapped round every strand: each corner of a mesh knows where on
# its strand it lies (PIECE_mesh.bin), so the grain runs the way the wood grew. A piece's own pictures hold only its big
# shapes, and can be small. Every number is a first guess.
import json
import math
import os

import numpy as np
import torch
from PIL import Image
from scipy.ndimage import gaussian_filter

from ash_sculpt import BIG, DEV, HERE, RAW, T, cells2, closed, fbm, noise, sm, smax, smin
from ash_tree import Tree, ease
from swamp_sculpt import spline

TILE_W, TILE_L = 0.46, 1.10       # what the shared picture covers on a trunk, round it and along it (m)

_tile = {}


def tile(uv, soft=True):
    """the shared picture: [how high the char stands, how high the wood's fibres stand], 0..1. soft: without what a piece's own
    pictures are too coarse for"""
    if not _tile:
        both = []
        for name, blur in (("char", 80), ("heart", 60)):
            a = np.asarray(Image.open(os.path.join(HERE, "ash_grain", name + ".jpg")).convert("L"), dtype=np.float32) / 255
            a = a / (gaussian_filter(a, blur, mode="wrap") + 0.05)       # (evenly light all over, so the tiles don't show)
            lo, hi = np.percentile(a, [1.0, 97.0])
            both.append(np.clip((a - lo) / (hi - lo), 0, 1))
        both[0] = both[0] * (0.72 + 0.28 * both[1])              # (the wood's grain still shows in its char)
        Image.fromarray((np.stack([both[0], both[1], both[0] * 0], -1) * 255 + 0.5).astype(np.uint8)).save(os.path.join(RAW, "char.png"))
        for key, s in ((False, 0.8), (True, 7.0)):
            t = torch.stack([T(gaussian_filter(b, s, mode="wrap")) for b in both])[None]
            _tile[key] = torch.nn.functional.pad(t, (1, 1, 1, 1), mode="circular")
    t = _tile[soft]
    n = t.shape[-1] - 2
    q = ((uv - torch.floor(uv)) * n + 1.0) / (n + 2) * 2 - 1
    return torch.nn.functional.grid_sample(t, q[None, None], mode="bilinear", align_corners=False)[0, :, 0].T


class Cut:
    """where a trunk or limb snapped: splinters standing up out of a slanted break. at: its middle; out: which way it pointed;
    r: how thick; tall: how high the splinters stand; cell: how wide one is; tip: the higher side (degrees) and how much higher"""
    def __init__(self, at, out, r, tall, cell, tip=(0.0, 0.0), seed=1):
        self.at, self.r, self.tall, self.cell, self.seed = T(at), r, tall, cell, seed
        o = np.asarray(out, dtype=np.float64) / np.linalg.norm(out)
        e = np.cross(o, [0.31, 0.2, 1.0] if abs(o[1]) > 0.7 else [0.05, 1.0, 0.1])
        e /= np.linalg.norm(e)
        self.o, self.e, self.f = T(o), T(e), T(np.cross(o, e))
        a = math.radians(tip[0])
        self.slope = (math.cos(a) * tip[1], math.sin(a) * tip[1])

    def __call__(self, P):
        """metres above the break (below it: less than 0), and how deep the cracks between its splinters are here"""
        q = P - self.at
        y, a, b = (q * self.o).sum(-1), (q * self.e).sum(-1), (q * self.f).sum(-1)
        ab = torch.stack([a, b], -1)
        near = torch.sqrt(a * a + b * b)
        w = torch.stack([noise(torch.stack([a, b, y * 0.3], -1) * 4.0, self.seed + 1), noise(torch.stack([a, b, y * 0.3], -1) * 4.0 + 7, self.seed + 2)], -1)
        k = torch.full((len(P),), self.seed, dtype=torch.int32, device=P.device)
        e, r, rel = cells2(ab / self.cell + w * 0.25, k, self.seed + 3, 0.9)
        e = e * self.cell
        # each splinter its own height, chisel-pointed; taller toward one side, and round the rim
        tall = self.tall * (r[0] ** 1.5 * 1.15 - 0.25)
        point = (rel * torch.stack([r[1] - 0.5, r[2] - 0.5], -1)).sum(-1) * self.cell * 9.0
        top = tall + point * 0.8 + a * self.slope[0] + b * self.slope[1] - 0.10 * self.tall * noise(ab[:, [0, 1, 1]] * 9.0, self.seed + 5)
        d = (y - top) * 0.33
        crack = (1 - sm(0.0, 0.011, e)) * sm(-0.55 * self.tall - 0.1, 0.0, y - top)
        d = torch.where((near < self.r * 1.7) & (y > -self.tall * 2 - self.r * 2), d, torch.full_like(d, -BIG))
        return d, crack


class Burnt(Tree):
    """A burnt tree. sculpt(): its strands (add), cuts, knots, embers"""
    coarser = (2, 4, 6)
    KEEP = 18
    tex, ao, floor = 1024, 1.8, -0.02
    solid_tris, core, core_top = 1500, 0.24, 9.0
    solid_r, solid_top = 2.4, 9.0       # what of it is felt as a skin: within so far of its foot, and so high up
    bark, blend, warp, thin, lumps = 1.0, 0.09, 0.035, 0.05, 0.06
    seed = 1

    def __init__(self):
        self.g = np.random.default_rng(self.seed)
        self.segs, self.tubes, self.cuts, self.knots, self.embers, self.stiff = [], [], [], [], [], []
        self.n = 0
        self.sculpt()
        S = self.segs
        self.A, self.B = T([s[0] for s in S]), T([s[1] for s in S])
        self.ra, self.rb = T([s[2] for s in S]), T([s[3] for s in S])
        self.id = torch.tensor([s[4] for s in S], device=DEV, dtype=torch.int32)
        self.root = torch.tensor([bool(s[5]) for s in S], device=DEV)
        self.sa, self.sb = T([s[6] for s in S]), T([s[7] for s in S])
        self.va, self.vb = T([s[8] for s in S]), T([s[9] for s in S])
        self.round, self.big = T([s[10] for s in S]), T([s[11] for s in S])
        self.ta, self.tb = T([s[12] for s in S]), T([s[13] for s in S])
        d = self.B - self.A
        self.len = d.norm(dim=-1).clamp(min=1e-5)
        self.dir = d / self.len[:, None]
        self._table()
        for i, (c, out, size) in enumerate(self.knots):          # (out to the skin of the wood)
            o = np.asarray(out, dtype=np.float64) / np.linalg.norm(out)
            t = np.linspace(-0.5, 0.7, 121)
            inn = np.nonzero(self.wood(T(np.asarray(c)[None] + o[None] * t[:, None]))[0].cpu().numpy() < 0)[0]
            self.knots[i] = (np.asarray(c) + o * (t[inn[-1]] if len(inn) else 0.0), o, size)

    # ------------------------------------------------------------ making its strands
    def add(self, pts, rad, root=None, front=None):
        """a strand: points along it, how thick it is at each, which of them lie on the ground; front: which way its outside
        faces at each (the shared picture's join is behind). Without one it stands free, and the picture goes evenly round it."""
        i = self.n
        self.n += 1
        p, rad = np.asarray(pts, dtype=np.float64), np.asarray(rad, dtype=np.float64)
        root = np.zeros(len(p), bool) if root is None else np.asarray(root, bool)
        face = None if front is None else np.broadcast_to(np.asarray(front, dtype=np.float64), p.shape)
        ln = np.linalg.norm(np.diff(p, axis=0), axis=1)
        keep = np.concatenate([[True], ln > 1e-4])
        p, rad, root = p[keep], rad[keep], root[keep]
        face = None if face is None else face[keep]
        d = np.diff(p, axis=0)
        ln = np.linalg.norm(d, axis=1)
        d = d / ln[:, None]
        tan = np.concatenate([d[:1], d[:-1] + d[1:], d[-1:]])
        tan /= np.maximum(np.linalg.norm(tan, axis=1, keepdims=True), 1e-9)
        side, s = [], np.cross(tan[0], [0.05, 1.0, 0.1] if abs(tan[0][1]) < 0.9 else [1.0, 0.1, 0.1])
        for j, t in enumerate(tan):
            if face is not None:
                q = face[j] / max(np.linalg.norm(face[j]), 1e-9)
                q = q - t * (q @ t)
                if np.linalg.norm(q) > 0.25:
                    s = q
            s = s - t * (s @ t)
            s = s / np.linalg.norm(s)
            side.append(s)
        k = 0 if front is not None else max(1, int(round(2 * math.pi * float(np.median(rad)) / TILE_W)))
        v = (i * 0.377) % 1.0
        for j in range(len(d)):
            q = (rad[j] + rad[j + 1]) * 0.5
            big = min(max(2 * math.pi * q / k / TILE_W, 0.40), 1.5) if k else min(max(q / 0.13, 0.45), 1.0)
            w = v + ln[j] / (TILE_L * big)
            self.segs.append((p[j], p[j + 1], rad[j], rad[j + 1], i, root[j], side[j], side[j + 1], v, w, float(k), big, tan[j], tan[j + 1]))
            v = w
        return i

    def trunk(self, line, rad, n, roots, twist=20.0, out=0.10, over=0.35, fat=0.5, turn=0.0, foot=1.0, core=0.86, plate=False):
        """a trunk along `line` (rad: how thick at each point) of n strands round a middle, each coming up out of its own root.
        roots: how far each reaches; over: how far the strands run on past the line's end; foot: how high up the roots come;
        plate: it came down, and its roots stand in the air"""
        L = spline(line, 60)
        t = np.linspace(0, 1, 60)
        R = np.interp(t, np.linspace(0, 1, len(rad)), rad)
        R = gaussian_filter(R, 2.0, mode="nearest")
        d = np.gradient(L, axis=0)
        d /= np.linalg.norm(d, axis=1, keepdims=True)
        e = np.array([1.0, 0, 0]) if abs(d[0][0]) < 0.8 else np.array([0, 0, 1.0])
        E = []
        for q in d:
            e = e - q * (e @ q)
            e = e / np.linalg.norm(e)
            E.append(e)
        E = np.array(E)
        F = np.cross(E, d)       # (so that angles run from +x towards +z)
        self.line, self.rad_, self.E, self.F = L, R, E, F
        long = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(L, axis=0), axis=1))])
        if core:
            c = np.arange(9 if plate else 0, 60, 3)
            self.add(L[c] - np.array([0, 0.0, 0]), R[c] * core)
        g = self.g
        self.out = lambda a: E[0] * math.cos(a) + F[0] * math.sin(a)
        for i in range(n):
            a0 = turn + (i + g.uniform(-0.22, 0.22)) / n * 2 * math.pi
            big = fat * g.uniform(0.82, 1.16)
            ph, sway = g.uniform(0, 6.28), g.uniform(0.08, 0.2) * (0.45 if plate else 1.0)
            pts, rr, root, front = [], [], [], []
            curl = g.uniform(-0.05, 0.30) if plate else 0.0
            reach = roots[i % len(roots)]
            R0 = R[0]
            if reach > 0:
                # in from the root's tip, under the ground, up over the flare
                for q in np.linspace(1, 0, 28):
                    x = R0 * 0.62 + (reach - R0 * 0.62) * q
                    a = a0 + sway * ease(0.1, 1.0, q) * math.sin(q * 5.0 + ph) * 1.5 - 0.12 * q
                    th = R0 * big * (0.86 * (1 - q) ** 0.8 + (0.03 if plate else 0.10)) + 0.012
                    top = foot * R0 * 1.55 * (1 - q) ** 2.1 + 0.17 * (1 - q) ** 0.7 - 0.02 - (curl * q ** 1.6 if plate else 0.13 * ease(0.72, 1.0, q))
                    top += (0.05 if plate else 0.035) * math.sin(q * 9.0 + ph) * ease(0, 0.3, q) * (1 if plate else ease(1.0, 0.8, q))
                    pts.append(tuple(L[0] + self.out(a) * x + d[0] * (top - th)))
                    rr.append(th)
                    root.append(not plate)
                    front.append(d[0] + self.out(a) * 0.5)
                y0 = (np.array(pts[-1]) - L[0]) @ d[0] + 0.16
            else:
                y0 = -0.1
            for s in np.arange(max(y0, 0.0), long[-1] + over, 0.16):
                f = min(s / long[-1], 1.0)
                k = f * 59
                j = min(int(k), 58)
                c = L[j] + (L[j + 1] - L[j]) * (k - j) + d[-1] * max(s - long[-1], 0)
                Rk = np.interp(k, range(60), R)
                rs = Rk * big * (1 + 0.10 * math.sin(s * 2.7 + ph))
                a = a0 + math.radians(twist) * s / 2.0 + 0.05 * math.sin(s * 1.9 + ph)
                w = Rk * (1 + out * math.sin(i * 2.4 + 1 + s * 0.8)) - rs
                o = E[j] * math.cos(a) + F[j] * math.sin(a)
                pts.append(tuple(c + o * w))
                rr.append(rs)
                root.append(False)
                front.append(o)
            q = np.array(pts)
            m = q.copy()
            for _ in range(self.ease):           # (no sharp knee where the root turns up)
                m[1:-1] = 0.25 * m[:-2] + 0.5 * m[1:-1] + 0.25 * m[2:]
            self.add(m, rr, root, front)
            if plate:
                self.rootlets(m[:26], rr[:26], i)
            # its side shoots
            if reach > R0 * 2.2:
                for s in ((-1, 1) if g.random() < 0.6 else (g.choice([-1, 1]),)):
                    self.shoot(m, a0, reach, s, R0 * big, d[0], plate)
        return L

    def rootlets(self, line, rad, i):
        """the thin roots left on one that was torn out of the ground, hanging from its end and its sides"""
        mine, self.g = self.g, np.random.default_rng(self.seed * 100 + i)      # (dice of their own: the rest stays as it is)
        g = self.g
        for k, ln, up in ((1, 0.55, -0.10), (3, 0.40, 0.02), (6, 0.45, -0.14), (10, 0.40, -0.05)):
            if g.random() < 0.15:
                continue
            d = line[max(k - 2, 0)] - line[k + 2]
            d = d / np.linalg.norm(d)
            o = np.cross(d, g.normal(0, 1, 3))
            n = 7
            p = self._wander(line[k], d + o / np.linalg.norm(o) * (0.25 if k < 3 else 0.9), ln * g.uniform(0.6, 1.2), n, 0.38, up)
            q = np.linspace(0, 1, n + 1)
            p = np.stack([np.interp(np.linspace(0, 1, 9), q, p[:, c]) for c in range(3)], -1)
            p[1:-1] = (p[:-2] + 2 * p[1:-1] + p[2:]) / 4
            self.tubes.append((p, max(min(rad[k] * 0.6, 0.030), 0.012) * (1 - 0.9 * np.linspace(0, 1, 9) ** 0.8) + 0.003))
        self.g = mine

    def shoot(self, line, a0, reach, s, thick, up, plate):
        """a fork off a root's side, out over the ground (or the air)"""
        g = self.g
        k = int(28 * g.uniform(0.34, 0.60))
        b, o = np.array(line[k]), self.out(a0 + s * g.uniform(0.55, 0.95))
        ln = reach * g.uniform(0.34, 0.5)
        ph = g.uniform(0, 6.28)
        t = np.linspace(0, 1, 14)
        th = thick * 0.42 * (1 - t) ** 0.8 + (0.004 if plate else 0.018)
        m = b + o * (t * ln)[:, None] + self.out(a0) * (t * t * ln * 0.35)[:, None] + np.cross(o, up) * (0.05 * np.sin(t * 6 + ph) * t)[:, None]
        h = (b - self.line[0]) @ up
        if plate:
            m = m - up * (g.uniform(-0.1, 0.25) * t ** 1.5)[:, None]
            self.grow(m, th, front=up)
        else:
            m = m + up * ((0.05 - 0.17 * np.array([ease(0.5, 1.0, q) for q in t]) - th + 0.02) - h)[:, None] * (np.minimum(t * 2.5, 1.0) ** 0.8)[:, None]
            self.add(m, th, [True] * 14, up)

    def at(self, f):
        k = f * 59
        j = min(int(k), 58)
        return self.line[j] + (self.line[j + 1] - self.line[j]) * (k - j), np.interp(k, range(60), self.rad_), j

    def _wander(self, p, d, length, n, bend, up=0.05):
        out = [np.array(p, dtype=np.float64)]
        d = np.asarray(d, dtype=np.float64) / np.linalg.norm(d)
        for _ in range(n):
            e = self.g.normal(0, 1, 3)
            d = d + e / np.linalg.norm(e) * bend + np.array([0, up, 0])
            d /= np.linalg.norm(d)
            q = out[-1] + d * length / n * self.g.uniform(0.85, 1.15)
            for c in range(3):
                lo, hi = self.lo[c] + 0.12, self.hi[c] - 0.12
                if c == 1:
                    lo = max(lo, self.twig_low)
                if not lo < q[c] < hi:
                    d[c] = -d[c]
                    q[c] = min(max(q[c], lo), hi)
            out.append(q)
        return np.array(out)

    twig_low = 0.15
    ease = 6

    def grow(self, line, rad, broken_off=False, front=None):
        rad = np.asarray(rad)
        thick = np.nonzero(rad > self.thin)[0]
        k = thick[-1] + 1 if len(thick) else 0
        if k >= 2 or (k and len(rad) > 1):
            self.add(line[:k + 1], np.maximum(rad[:k + 1], self.thin * 0.5), None, front)
        if not broken_off and k < len(line) - 1:
            a = max(k - 1, 0)
            # (it comes out of the sculpted part as thick as that is with its bark on)
            self.tubes.append((line[a:], rad[a:] + 0.010 * np.exp(-np.arange(len(line) - a) / 2.5) * (1.0 if k else 0.0)))

    def limb(self, pts, r0, r1=0.012, snap=None, sprays=0, wiggle=0.05, solid=True):
        """a limb along these points. snap: broken off there, its splinters so tall; sprays: twigs on twigs"""
        # (old wood goes from knee to elbow, not in waves)
        g = self.g
        c = [np.asarray(q, dtype=np.float64) for q in pts]
        c = [q for a, b in zip(c[:-1], c[1:]) for q in (a, (a + b) * 0.5 + g.normal(0, 1, 3) * wiggle * 0.5)] + [c[-1]]
        l = np.concatenate([[0], np.cumsum([np.linalg.norm(b - a) for a, b in zip(c[:-1], c[1:])])])
        t = np.linspace(0, 1, 34)
        p = np.stack([gaussian_filter(np.interp(t * l[-1], l, [q[k] for q in c]), 1.3, mode="nearest") for k in range(3)], -1)
        ph = g.uniform(0, 6.28, 3)
        rad = r0 + (r1 - r0) * t ** 0.72
        rad = rad * (1 + 0.09 * np.sin(t * 17 + ph[0])) * (1 + 0.55 * np.exp(-t * 7.0))
        ln = float(np.linalg.norm(np.diff(p, axis=0), axis=1).sum())
        if snap:
            d = p[-1] - p[-4]
            self.cuts.append(Cut(p[-1] - d / np.linalg.norm(d) * snap * 0.3, d, float(rad[-1]), snap, max(float(rad[-1]) * 0.36, 0.022), (g.uniform(0, 360), 0.6), 100 + len(self.cuts) * 7))
            self.grow(p, rad, True)
        else:
            self.grow(p, rad)
        if solid:
            self.stiff.append((p, rad))
        if sprays:
            self._sprays(p, rad, ln, sprays)
        return p, rad

    def twigs(self, p, rad, at, length, lift=0.25, sprays=1):
        """a branch off a limb's side, tapering to nothing, with twigs of its own"""
        g = self.g
        for n, t in enumerate(at):
            k = int(t * (len(p) - 1))
            d = p[min(k + 1, len(p) - 1)] - p[max(k - 1, 0)]
            d /= np.linalg.norm(d)
            s = np.cross(d, [0.1, 1, 0.05])
            s /= np.linalg.norm(s)
            a = n * 2.4 + g.uniform(-0.5, 0.5)
            o = s * math.cos(a) + np.cross(s, d) * math.sin(a) + np.array([0, lift, 0])
            ln = length * g.uniform(0.7, 1.15)
            line = self._wander(p[k], d * g.uniform(0.6, 0.9) + o * g.uniform(0.8, 1.1), ln, 8, 0.30)
            q = np.linspace(0, 1, 9)
            line = np.stack([np.interp(np.linspace(0, 1, 20), q, line[:, c]) for c in range(3)], -1)
            line[1:-1] = (line[:-2] + 2 * line[1:-1] + line[2:]) / 4
            r = max(min(rad[k] * g.uniform(0.45, 0.62), 0.07), 0.016) * (1 - 0.9 * np.linspace(0, 1, 20) ** 0.8) + 0.004
            self.grow(line, r)
            if sprays:
                self._sprays(line, r, ln, sprays)

    # ------------------------------------------------------------ its surface
    def where(self, P, who=None, N=None, how=None):
        """the nearest strand: metres from the four nearest, and where on the nearest one (or on strand `who`) a place lies:
        cos and sin round it, tiles round and along it, how thick it is, its number, tiles all the way round, which way it runs.
        N: which way the surface faces, for where it broke into a strand; how: the way found before (it is given back last)"""
        Q = P + torch.stack([noise(P * 1.3, 21), noise(P * 1.3 + 9, 22), noise(P * 1.3 + 19, 23)], -1) * self.warp
        i = ((Q - self.tlo) / self.cell).floor().long()
        i = torch.minimum(i.clamp(min=0), T(self.tn).long() - 1)
        I = self.table[(i[:, 0] * int(self.tn[1]) + i[:, 1]) * int(self.tn[2]) + i[:, 2]].long()
        d, f, r = self._segd(Q, I)
        ids = self.id[I]
        top = None
        if who is None:
            o = d.argsort(dim=1)
            ds, ws = d.gather(1, o), ids.gather(1, o)
            same = (ws[:, :, None] == ws[:, None, :]).tril(-1).any(-1)
            top = torch.where(same, torch.full_like(ds, BIG), ds).topk(4, dim=1, largest=False).values
            best = o[:, :1]
        else:
            best = torch.where(ids == who[:, None], d, d + 50).argmin(dim=1, keepdim=True)
        b0 = I.gather(1, best)[:, 0]
        # (under a root's back: the place on the root it is really nearest to, so the grain runs on down its sides evenly)
        q = Q[:, None] - self.A[I]
        dr, ln = self.dir[I], self.len[I]
        t = (q * dr).sum(-1).clamp(min=0).minimum(ln)
        far = (q - dr * t[..., None]).norm(dim=-1)
        far = torch.where((ids == self.id[b0][:, None]) & self.root[I], far, far + 99)
        low = d.gather(1, best)[:, 0] * 0 + (Q[:, 1] < (self.A[b0] + self.dir[b0] * (f.gather(1, best)[:, 0] * self.len[b0])[:, None])[:, 1])
        under = self.root[b0] & (low > 0.5)
        pick = torch.where(under[:, None], far.argmin(dim=1, keepdim=True), best)
        b = I.gather(1, pick)[:, 0]
        r = r.gather(1, best)[:, 0]
        # how far along: where the way the strand runs, turning evenly from one end to the other, is square on (so what is drawn
        # on it neither jumps nor folds where it bends)
        A, B = self.A[b], self.B[b]
        ga, gb = ((Q - A) * self.ta[b]).sum(-1), ((Q - B) * self.tb[b]).sum(-1)
        f = (ga / torch.where((ga - gb).abs() < 1e-5, torch.full_like(ga, 1e-5), ga - gb)).clamp(-0.6, 1.6)
        dr = torch.nn.functional.normalize(self.ta[b] + (self.tb[b] - self.ta[b]) * f[:, None], dim=-1)
        S = self.sa[b] + (self.sb[b] - self.sa[b]) * f[:, None]
        S = torch.nn.functional.normalize(S - dr * (S * dr).sum(-1, keepdim=True), dim=-1)
        U = torch.cross(dr, S, dim=-1)
        off = Q - A - (B - A) * f[:, None]
        level = torch.nn.functional.normalize(torch.stack([-dr[:, 2], dr[:, 0] * 0, dr[:, 0]], -1), dim=-1)
        lat = (off * level).sum(-1)
        deep = (off - level * lat[:, None]).norm(dim=-1) * under
        off = torch.where(under[:, None], level * lat[:, None], off)
        x, y = (off * S).sum(-1), (off * U).sum(-1)
        cs = torch.stack([x, y], -1)
        rad = cs.norm(dim=-1).clamp(min=1e-6)
        cs = cs / rad[:, None]
        a = torch.atan2(cs[:, 1], cs[:, 0])
        a = a + torch.sign(a) * deep / r.clamp(min=0.02)
        K = self.round[b]
        a = torch.where(K > 0, a * K / (2 * math.pi), a * r / (TILE_W * self.big[b]))
        # how the picture lies on it: 0 round it; where something cut or broke into the strand, straight across it (1, 2, whichever
        # way that face looks less); 3 the ends of the grain; 4, 5 carved out of the trunk (parts() says where): straight up it
        v = self.va[b] + (self.vb[b] - self.va[b]) * f
        across = None
        if how is None:
            how = ((rad < r * 0.72) & ~under).long()
            if N is not None:
                nx, ny, nd = (N * S).sum(-1).abs(), (N * U).sum(-1).abs(), (N * dr).sum(-1).abs()
                cut = ((rad < r * 0.72) | ((N * (S * cs[:, :1] + U * cs[:, 1:])).sum(-1).abs() < 0.5)) & ~under
                how = torch.where(cut, torch.where(nx > ny, 2, 1), 0)
                how = torch.where((nd > 0.62) & (nd > nx) & (nd > ny), 3, how)
                across = torch.where((nd > nx) & (nd > ny), 3, torch.where(nx > ny, 2, 1))
        m = TILE_W * self.big[b]
        a = torch.where(how == 1, x / m, torch.where(how == 2, y / m, torch.where(how == 3, x / 0.36, a)))
        a = torch.where(how == 4, P[:, 2] / TILE_W, torch.where(how == 5, P[:, 0] / TILE_W, a))
        v = torch.where(how == 3, y / 0.36, torch.where(how > 3, P[:, 1] / TILE_L, v))
        dr = torch.where((how > 3)[:, None], T([[0.0, 1.0, 0.0]]), dr)
        uv = torch.stack([a, v], -1)
        return top, cs, uv, r, self.id[b], K, dr, how, across

    def stripped(self, P, y=0.0):
        """how sure the bark is gone here, about -1..1"""
        return fbm(P * T([1.0, 0.42, 1.0]) + self.seed, self.seed + 35, 3) * 1.7 - self.bark

    def hot(self, P):
        best = torch.zeros_like(P[:, 0])
        for c, size in self.embers:
            m = (P - T(c)).norm(dim=-1) / size + 0.35 * noise(P * 2.6, 88)
            best = torch.maximum(best, 1 - sm(0.45, 1.1, m))
        return best

    def carve(self, P, d):
        """what else is cut out of it: the new distance, and how far each place lies on such a cut (0..1)"""
        return d, torch.zeros_like(d)

    def wood(self, P):
        top, cs, uv, r, who, K, dr = self.where(P)[:7]
        v = uv[:, 1]
        k = self.blend * (r / 0.22).clamp(0.25, 1.0)
        d = top[:, 0]
        for j in (1, 2, 3):
            h = (k - (d - top[:, j]).abs()).clamp(min=0) / k
            d = torch.minimum(d, top[:, j]) - h * h * h * k / 6
        gap = top[:, 1] - top[:, 0]
        t = tile(uv)
        char, fibre = t[:, 0], t[:, 1]
        bare = sm(-0.05, 0.05, self.stripped(P) + 0.30 * (char - 0.65)) * sm(0.05, 0.09, r)
        thick = (r * 0.15).clamp(0.004, 0.042)
        calm = sm(0.0, 0.03, gap)
        lump = noise(P * 1.9, 39) + 0.45 * noise(P * 4.7, 40)
        d = d + self.lumps * (r * 2.4).clamp(max=1.0) * lump
        d = d + thick * bare + thick * calm * ((1 - bare) * (1 - char) * 0.85 + bare * (1 - fibre) * 0.45)
        # long splits the heat opened, running with the grain
        n = noise(torch.stack([cs[:, 0] * 2.6, cs[:, 1] * 2.6, v * 0.75], -1) + who[:, None] * 13.7, 31).abs()
        split = (1 - sm(0.0, 0.07, n)) * sm(0.08, 0.16, r) * calm * (0.35 + 0.65 * bare)
        d = d + split * (r * 0.2).clamp(max=0.055)
        return d, gap, bare, char, fibre, split, r

    def body(self, P):
        d, gap, bare, char, fibre, split, r = self.wood(P)
        for c, out, size in self.knots:            # where branches were: a ring grown round a hole
            q = P - T(c)
            o = T(out)
            deep = (q * o).sum(-1)
            wide = torch.sqrt(((q - o * deep[:, None]) ** 2 * T([1.0, 0.5, 1.0])).sum(-1) + 1e-6) * (1 + 0.3 * noise(P * 5.0, 47))
            ring = torch.sqrt((wide - size) ** 2 + (deep * 0.8) ** 2) - size * 0.36
            d = smin(d, ring, size * 0.8)
            d = smax(d, size * 0.74 - torch.sqrt(wide ** 2 + (deep * 0.55) ** 2), size * 0.25)
        whole = d
        fresh = torch.zeros_like(d)
        for cut in self.cuts:
            c, crack = cut(P)
            d = d + min(0.045, cut.r * 0.12) * crack
            fresh = torch.maximum(fresh, sm(-0.02, 0.012, c - d) * sm(0.0, -min(0.03, cut.r * 0.25), whole))
            d = smax(d, c, 0.012)
        d, more = self.carve(P, d)
        d = torch.maximum(d, torch.maximum(torch.maximum(P[:, 0] - self.hi[0], self.lo[0] - P[:, 0]), torch.maximum(P[:, 2] - self.hi[2], self.lo[2] - P[:, 2])) + 0.08)
        return d, gap, bare, char, fibre, split, r, fresh, more

    def field(self, P):
        return self.body(P)[0]

    def grid(self):
        """only the air within reach of it"""
        lo = np.array(self.lo)
        n = np.ceil((np.array(self.hi) - lo) / self.h).astype(int) + 1
        D = np.ones(n, dtype=np.float32)
        ax = [torch.arange(int(n[k]), device=DEV, dtype=torch.float32) * self.h + float(lo[k]) for k in range(3)]
        step = max(1, int(1.2e6 // (n[1] * n[2])))
        for i in range(0, n[0], step):
            X, Y, Z = torch.meshgrid(ax[0][i:i + step], ax[1], ax[2], indexing="ij")
            P = torch.stack([X.ravel(), Y.ravel(), Z.ravel()], -1)
            j = ((P - self.tlo) / self.cell).floor().long()
            j = torch.minimum(j.clamp(min=0), T(self.tn).long() - 1)
            I = self.table[(j[:, 0] * int(self.tn[1]) + j[:, 1]) * int(self.tn[2]) + j[:, 2]][:, :2].long()
            near = self._segd(P, I)[0].min(dim=1).values
            out = near.clamp(max=1.0)
            m = torch.nonzero(near < 0.3)[:, 0]
            for c in m.split(200000):
                out[c] = self.field(P[c])
            D[i:i + step] = out.reshape(X.shape).cpu().numpy()
        # (slits between splinters too thin for the mesh to be anything but a row of little windows are filled)
        return np.minimum(D, closed(D, self.h, self.h * 1.5))

    # ------------------------------------------------------------ what you bump into
    def solid_field(self, D, h):
        E = D.copy()
        X, Y, Z = np.meshgrid(*[np.array(self.lo[k]) + h * np.arange(D.shape[k]) for k in range(3)], indexing="ij", sparse=True)
        E = np.where((np.hypot(X - self.solid_at[0], Z - self.solid_at[1]) > self.solid_r) | (Y > self.solid_top), 1.0, E)
        return closed(E, h, 0.23)

    solid_at = (0.0, 0.0)

    def hulls(self):
        out = []
        for p, rad in self.stiff:
            k = [i for i in range(0, len(p), 4) if rad[i] > 0.075]
            for a, b in zip(k[:-1], k[1:]):
                d = p[b] - p[a]
                d /= np.linalg.norm(d)
                s = np.cross(d, [0.05, 1, 0.1] if abs(d[1]) < 0.9 else [1, 0, 0])
                s /= np.linalg.norm(s)
                u = np.cross(s, d)
                out.append([tuple(p[e] + (s * math.cos(q) + u * math.sin(q)) * rad[e]) for e in (a, b) for q in np.arange(6) * math.pi / 3])
        return out

    def extras(self, raw):
        with open(os.path.join(raw, self.name + "_tubes.json"), "w") as fh:
            json.dump([[[round(float(c), 4) for c in p] + [round(float(r), 4)] for p, r in zip(l, q)] for l, q in self.tubes], fh)
        print("%s: %d pieces in %d strands, %d thin tubes" % (self.name, len(self.segs), self.n, len(self.tubes)))

    # ------------------------------------------------------------ its colours
    def grained(self, P, N):
        z = torch.zeros_like(P[:, 0])         # (the shared picture has the grain)
        return z, z

    def colours(self, P, n1, N, fine, light, bulge, ao):
        """r how light, g ash lying on it, b gray heartwood (0: char), a where the bottoms of the shared
        picture's cracks still glow"""
        d, gap, bare, char, fibre, split, r, fresh, more = self.body(P)
        broad, mid = fbm(P * 0.9, 91, 3), fbm(P * 3.1, 94, 3)
        v = 0.44 + 0.10 * broad + 0.08 * mid
        v = v + 0.20 * sm(0.08, 0.5, bulge) - 0.24 * sm(0.05, 0.6, -bulge) - 0.12 * split
        ash = sm(0.58, 1.05, n1[:, 1] + 0.42 * mid + 0.2 * broad) * (0.15 + 0.70 * sm(-0.4, 0.35, broad)) * sm(0.25, 0.65, ao)
        smoke = sm(-0.45, 0.5, fbm(P * T([1.6, 0.6, 1.6]) + 5.0, 97, 3))          # (soot over the bare wood)
        heart = torch.maximum(bare * (0.30 + 0.50 * smoke), fresh * (0.72 + 0.28 * smoke)) * (1 - 0.75 * more)
        hot = self.hot(P)
        alive = sm(-0.10, 0.45, 0.8 * noise(P * 3.6, 99) + 0.6 * noise(P * 9.0, 98) + 0.5 * noise(P * 17.0, 96) + hot * 0.7 - 0.45)     # (here and there it went out)
        fire = hot * alive * (1 - fresh) * (1 - 0.8 * bare)
        return torch.stack([v, ash * (1 - fire), heart, fire], -1)

    # ------------------------------------------------------------ where on its strand each corner lies
    def parts(self, p, f):
        """for the corners of each triangle: how many tiles of the shared picture round and along their strand they lie, and which
        way it runs. All three of a triangle go by one strand (and by the same turn of the picture)."""
        n = torch.nn.functional.normalize(T(np.cross(p[f[:, 2]] - p[f[:, 0]], p[f[:, 1]] - p[f[:, 0]])), dim=-1)
        mid = [self.where(c, None, q) for c, q in zip(T(p[f].mean(1)).split(200000), n.split(200000))]
        who, how, out = [m[4] for m in mid], [m[7] for m in mid], []
        for i, (c, q) in enumerate(zip(T(p[f].mean(1)).split(200000), n.split(200000))):
            how[i] = torch.where(self.body(c)[8] > 0.5, torch.where(q[:, 0].abs() > q[:, 2].abs(), 4, 5), how[i])
        across = [m[8] for m in mid]
        e, g = p[f[:, 1]] - p[f[:, 0]], p[f[:, 2]] - p[f[:, 0]]
        big = np.maximum(np.linalg.norm(np.cross(e, g), axis=1), 1e-12)
        for again in range(2):
            out = []
            for k in range(3):
                a = [self.where(c, w, None, h) for c, w, h in zip(T(p[f[:, k]]).split(200000), who, how)]
                out.append(torch.cat([torch.cat([q[2], q[5][:, None] * (q[7] == 0)[:, None], q[6]], -1) for q in a]))
            out = torch.stack(out, 1).cpu().numpy()                    # triangle, corner, [round, along, K, dx, dy, dz]
            K = out[:, :1, 2]
            out[:, 1:, 0] -= np.where(K > 0, np.round((out[:, 1:, 0] - out[:, :1, 0]) / np.maximum(K, 1)) * K, 0)
            # (how much of the picture each covers for its size: one that would show it smeared or squeezed takes it straight across)
            e, g = (out[:, 1, :2] - out[:, 0, :2]) * [TILE_W, TILE_L], (out[:, 2, :2] - out[:, 0, :2]) * [TILE_W, TILE_L]
            far = np.linalg.norm(np.stack([e, g, e - g]), axis=2).max(0) / np.sqrt(big)
            much = np.abs(e[:, 0] * g[:, 1] - e[:, 1] * g[:, 0]) / big
            bad = (much < 0.35) | (much > 5.0) | (far > 9.0)
            if again == 0:
                how = [torch.where(b, x, h) for b, x, h in zip(torch.as_tensor(bad, device=DEV).split(200000), across, how)]
                print("   %d of %d triangles take the picture straight across" % (bad.sum(), len(bad)))
        out[:, :, :2] -= np.floor(out[:, :, :2].min(axis=1, keepdims=True))
        return out[:, :, [0, 1, 3, 4, 5]]


def ray(deg, r=1.0, y=0.0):
    a = math.radians(deg)
    return np.array([math.cos(a) * r, y, math.sin(a) * r])


class Snag(Burnt):
    """a tall trunk that snapped high up: a long splinter on one side, broken limbs, one bare one left"""
    name, seed = "charred_snag", 11
    lo, hi, h = (-2.0, -0.14, -2.0), (2.0, 8.3, 2.0), 0.024
    tris, solid_tris, bark, solid_r = 17000, 1500, 0.30, 1.75

    def sculpt(self):
        L = self.trunk([(0, 0, 0), (0.16, 1.5, -0.08), (-0.10, 3.1, 0.12), (0.06, 4.8, 0.02), (0.30, 6.55, -0.14)], [0.47, 0.41, 0.36, 0.30, 0.22], 6,
                       [1.65, 1.0, 1.8, 1.2, 1.55, 1.35], twist=30, turn=0.3, over=1.3, out=0.20, fat=0.55, core=0.74)
        self.stiff.append((L, self.rad_ * 0.72))
        self.cuts.append(Cut(L[-1], (0.14, 1, -0.08), 0.32, 0.85, 0.075, (205, 2.3), 5))
        c, r, _ = self.at(0.47)
        self.limb([c, c + ray(200, 0.42, 0.10), c + ray(212, 0.85, 0.60), c + ray(196, 1.05, 1.15), c + ray(204, 1.42, 1.50)], 0.17, 0.060, snap=0.24, wiggle=0.10)
        c, r, _ = self.at(0.64)
        p, q = self.limb([c, c + ray(28, 0.45, 0.16), c + ray(12, 0.95, 0.70), c + ray(36, 1.25, 0.98), c + ray(20, 1.68, 1.85)], 0.135, 0.008, wiggle=0.12)
        self.twigs(p, q, (0.30, 0.44, 0.57, 0.70, 0.84), 0.85)
        c, r, _ = self.at(0.80)
        self.limb([c, c + ray(118, 0.32, 0.06), c + ray(130, 0.66, 0.42)], 0.115, 0.055, snap=0.17)
        c, r, _ = self.at(0.35)
        self.limb([c, c + ray(300, 0.42, -0.02), c + ray(308, 0.80, 0.20)], 0.13, 0.065, snap=0.17)
        c, r, _ = self.at(0.72)
        p, q = self.limb([c, c + ray(262, 0.4, 0.22), c + ray(246, 0.85, 0.40), c + ray(272, 1.25, 1.10)], 0.095, 0.007, wiggle=0.12)
        self.twigs(p, q, (0.38, 0.55, 0.72), 0.6)
        self.knots = [(self.at(0.27)[0] + ray(80, 0.36), ray(80), 0.095), (self.at(0.56)[0] + ray(330, 0.31), ray(330), 0.07)]
        self.embers = [((0.36, 0.95, 0.28), 0.5), ((-0.38, 2.35, 0.12), 0.42), ((0.12, 3.9, -0.32), 0.40)]

    def stripped(self, P):
        return super().stripped(P) + 1.3 * sm(3.2, 6.4, P[:, 1]) - 0.35 * (1 - sm(0.2, 1.4, P[:, 1]))


class Leaning(Burnt):
    """a thin tree going over: its roots half out of the ground behind it, a few bare limbs still on it"""
    name, seed = "charred_leaning", 23
    lo, hi, h = (-1.75, -0.14, -1.8), (3.2, 7.0, 1.8), 0.024
    tris, solid_tris, bark, solid_r, thin = 15000, 1300, 0.55, 2.6, 0.042
    blend = 0.09

    def sculpt(self):
        L = self.trunk([(-0.25, 0, 0), (-0.12, 1.0, 0.03), (0.22, 2.2, -0.02), (0.70, 3.5, -0.10), (1.12, 4.6, 0.0), (1.36, 5.5, 0.06)], [0.31, 0.265, 0.235, 0.185, 0.115, 0.03], 5,
                       [1.35, 0.0, 0.0, 0.0, 1.2], twist=26, turn=0.45, over=0.0, fat=0.52)
        self.stiff.append((L, self.rad_ * 0.75))
        p, q = self.limb([self.at(0.72)[0], self.at(0.85)[0], self.at(0.97)[0], (1.36, 6.0, -0.08), (1.80, 6.75, 0.08)], 0.10, 0.008, wiggle=0.04)
        self.twigs(p, q, (0.30, 0.46, 0.62, 0.78), 0.85, sprays=1)
        c = self.at(0.62)[0]
        p, q = self.limb([c, c + (0.62, 0.34, 0.45), c + (1.25, 0.52, 0.95), c + (1.75, 1.15, 1.18), c + (2.25, 1.32, 1.5)], 0.115, 0.010, wiggle=0.09)
        self.twigs(p, q, (0.33, 0.5, 0.66, 0.82), 0.9, sprays=1)
        c = self.at(0.48)[0]
        p, q = self.limb([c, c + (-0.45, 0.62, -0.35), c + (-0.72, 1.35, -0.75), c + (-1.15, 1.95, -0.85), c + (-1.3, 2.75, -1.25)], 0.10, 0.009, wiggle=0.09)
        self.twigs(p, q, (0.40, 0.58, 0.76), 0.8, sprays=1)
        c = self.at(0.73)[0]
        p, q = self.limb([c, c + (0.35, 0.45, -0.5), c + (0.55, 1.05, -0.95), c + (1.0, 1.45, -1.3)], 0.075, 0.008, wiggle=0.07)
        self.twigs(p, q, (0.45, 0.7), 0.65, sprays=1)
        c = self.at(0.35)[0]
        self.limb([c, c + (0.05, 0.10, 0.36), c + (0.14, 0.30, 0.66)], 0.095, 0.062, snap=0.15)
        g = self.g        # (behind it the roots came up as it went over)
        for a, far, high, r in ((150, 1.25, 0.34, 0.105), (186, 1.4, 0.50, 0.12), (222, 1.15, 0.36, 0.095), (118, 1.0, 0.20, 0.09), (262, 1.05, 0.18, 0.09)):
            f = np.array([-0.25, 0, 0])
            line = spline([f + ray(a, 0.02, 0.62), f + ray(a, 0.24, 0.40 + high * 0.3), f + ray(a - 4, far * 0.50, high), f + ray(a + 7, far * 0.78, high * 0.55), f + ray(a + 3, far, -0.08), f + ray(a, far + 0.12, -0.25)], 26)
            q = np.linspace(0, 1, 26)
            self.add(line, r * (1.15 - 0.72 * q), None, (0, 1, 0))
            for k, s in ((12, 1), (16, -1)):
                b = line[k]
                side = ray(a + s * 70)
                n = 7
                t = np.linspace(0, 1, n)[:, None]
                w = b + side * t * 0.42 * g.uniform(0.7, 1.2) + ray(a) * t * 0.22 + np.array([0, -1.0, 0]) * (t ** 1.6) * (b[1] + 0.10)
                self.add(w, r * 0.42 * (1.05 - 0.75 * t[:, 0]), None, (0, 1, 0))
        self.embers = [((-0.05, 0.75, 0.22), 0.45), ((0.32, 2.55, -0.20), 0.42)]
        self.knots = [(self.at(0.30)[0] + (-0.20, 0.08, 0.10), (-0.85, 0.3, 0.4), 0.06)]

    def stripped(self, P):
        return super().stripped(P) + 0.55 * sm(2.2, 4.2, P[:, 1])


class Hollow(Burnt):
    """a thick trunk the fire ate out: split down the front, room for a small demon inside, open wood at the top"""
    name, seed = "charred_hollow", 37
    lo, hi, h = (-1.95, -0.14, -1.95), (1.95, 5.5, 1.95), 0.026
    tris, solid_tris, bark, solid_r = 20000, 2600, 0.42, 1.85
    ease = 14
    ROOM, DOOR, TALL = 0.55, 0.62, 2.15          # inside: from the middle to the wall; the split: how wide, how high the room

    def sculpt(self):
        L = self.trunk([(0, 0, 0), (0.04, 1.5, 0.0), (-0.06, 3.0, 0.05), (-0.02, 4.3, 0.0)], [0.93, 0.85, 0.74, 0.64], 11,
                       [1.45, 1.75, 1.25, 1.6, 1.4, 1.8, 1.3, 1.55, 1.7, 1.35, 1.6], twist=9, turn=0.12, over=0.8, fat=0.38, core=None, foot=0.72, out=0.06)
        self.add([(-0.01, 2.0, 0.02), (-0.05, 3.0, 0.05), (-0.02, 4.9, 0.0)], [0.50, 0.50, 0.45])
        self.cuts.append(Cut((-0.02, 3.95, 0), (0.0, 1, 0.0), 0.72, 0.85, 0.15, (215, 0.95), 9))
        c = self.at(0.62)[0]
        self.limb([c, c + ray(160, 0.75, 0.25), c + ray(152, 1.15, 0.62), c + ray(158, 1.42, 1.05)], 0.20, 0.10, snap=0.26)
        c = self.at(0.50)[0]
        self.limb([c, c + ray(12, 0.75, 0.12), c + ray(18, 1.12, 0.30)], 0.17, 0.12, snap=0.2)
        self.knots = [(self.at(0.40)[0] + ray(205, 0.78), ray(205), 0.12), (self.at(0.56)[0] + ray(300, 0.74), ray(300), 0.10)]
        self.embers = [((0.62, 1.35, 0.55), 0.6), ((-0.75, 0.75, 0.35), 0.55), ((0.0, 2.95, 0.72), 0.55), ((0.1, 1.5, -0.55), 0.6)]

    def carve(self, P, d):
        x, y, z = P[:, 0], P[:, 1], P[:, 2]
        n = noise(P * T([2.2, 1.0, 2.2]), 71)
        x = x - 0.03 * torch.sin(y * 2.3)
        rr = torch.sqrt(x * x + z * z + 1e-6)
        room = smax(rr - self.ROOM - 0.05 * n + 0.05 * y, y - self.TALL - 0.12 * n + 0.6 * rr * rr, 0.25)
        lean = 0.05 * torch.sin(y * 1.9 + 0.5) + 0.035 * noise(P * T([0, 3.0, 0]) + 3, 72)
        half = self.DOOR / 2 + 0.03 - (self.DOOR / 2 - 0.05) * sm(0.85, 2.35, y) - 0.015 * sm(2.3, 4.0, y)
        ragged = 0.03 * noise(P * T([1.0, 7.0, 7.0]), 73)
        slit = smax((x - lean * sm(0.6, 2.0, y)).abs() - half + ragged, 0.10 - z, 0.05)
        slit = smax(slit, (0.40 - z) * sm(2.1, 2.5, y) - 0.02, 0.04)        # (above the room only a crack in the front)
        gone = smin(room, slit, 0.10)
        # the wood rolled back a little round the split
        lip = smax(slit.abs() - 0.07, d - 0.035, 0.06)
        d = smin(d, lip, 0.07)
        inner = sm(-0.02, 0.03, -gone - d)
        return smax(d, -gone + 0.015 * noise(P * T([9.0, 2.5, 9.0]), 74), 0.05), inner

    def hulls(self):
        # (none in the room: the side limb starts in the middle of the trunk, and a small demon hopping in there hung itself on it)
        return [h for h in super().hulls() if min(q[1] for q in h) > 2.3 or min(math.hypot(q[0], q[2]) for q in h) > 0.5]

    def stripped(self, P):
        return super().stripped(P) + 0.8 * sm(2.8, 4.3, P[:, 1]) - 0.3 * (1 - sm(0.2, 1.2, P[:, 1]))


class Stump(Burnt):
    """what is left where one snapped low: a bowl of splinters on great roots"""
    name, seed = "charred_stump", 53
    lo, hi, h = (-2.15, -0.14, -2.15), (2.15, 1.9, 2.15), 0.022
    tris, solid_tris, bark, solid_r = 13000, 1500, 0.50, 1.9

    def sculpt(self):
        L = self.trunk([(0, 0, 0), (0.02, 0.6, 0.01), (0.05, 1.2, -0.02)], [0.66, 0.56, 0.54], 9, [1.55, 1.95, 1.3, 1.85, 1.6, 2.0, 1.4, 1.75, 1.9],
                       twist=14, turn=0.2, over=0.5, fat=0.46, foot=0.62, core=1.02)
        self.stiff.append((L[:44], self.rad_[:44] * 0.7))
        self.cuts.append(Cut((0.03, 0.98, 0), (0.05, 1, 0.02), 0.62, 0.40, 0.17, (130, 0.55), 14))
        self.embers = [((0.45, 0.45, 0.38), 0.42), ((-0.40, 0.6, -0.35), 0.4)]
        self.knots = [(ray(20, 0.60, 0.62), ray(20), 0.075)]

    def carve(self, P, d):
        q = P - T([0.04, 1.24, -0.02])
        bowl = torch.sqrt((q[:, 0] / 0.22) ** 2 + (q[:, 1] / 0.30) ** 2 + (q[:, 2] / 0.20) ** 2 + 1e-6) - 1.0 + 0.22 * noise(P * T([7.0, 1.6, 7.0]), 77)
        return smax(d, -bowl * 0.3, 0.05), 0.9 * sm(0.0, 0.05, 0.03 - bowl * 0.3 - d)

    def stripped(self, P):
        return super().stripped(P) + 0.5 * sm(0.5, 1.1, P[:, 1])


class Fallen(Burnt):
    """a trunk that came down with its roots: the plate of them standing up at one end, splinters at the other"""
    name, seed = "charred_fallen", 71
    lo, hi, h = (-3.15, -0.14, -1.75), (3.45, 2.25, 1.95), 0.025
    tris, solid_tris, bark, solid_r = 18000, 2200, 0.45, 9.0

    def sculpt(self):
        line = [(-2.55, 0.62, 0.0), (-1.2, 0.46, 0.09), (0.5, 0.37, -0.07), (1.9, 0.31, 0.04), (2.75, 0.27, 0.12)]
        L = self.trunk(line, [0.45, 0.385, 0.345, 0.31, 0.27], 11, [1.05, 0.80, 1.25, 0.95, 1.30, 0.75, 1.2, 0.9, 1.1, 1.3, 0.85], twist=15, turn=0.4, over=0.7, out=0.16, fat=0.40,
                       core=0.78, foot=0.62, plate=True)
        self.stiff.append((L, self.rad_ * 0.75))
        self.cuts.append(Cut((2.72, 0.27, 0.10), (1, -0.04, 0.05), 0.33, 0.60, 0.10, (250, 0.9), 21))
        self.limb([(0.35, 0.40, 0), (0.42, 0.78, 0.10), (0.36, 1.12, 0.22)], 0.125, 0.082, snap=0.17)
        self.limb([(-0.9, 0.45, 0), (-0.72, 0.62, -0.42), (-0.58, 0.88, -0.75)], 0.115, 0.075, snap=0.15)
        p, q = self.limb([(1.25, 0.36, 0), (1.55, 0.58, 0.48), (1.85, 0.52, 0.95), (2.25, 0.24, 1.32), (2.75, 0.05, 1.62)], 0.12, 0.012, wiggle=0.05)
        self.twigs(p, q, (0.40, 0.55, 0.70, 0.84), 0.6, lift=0.35)
        p, q = self.limb([(1.75, 0.38, 0), (1.95, 0.66, -0.30), (2.35, 1.05, -0.52), (2.55, 1.5, -0.85)], 0.085, 0.009, wiggle=0.07)
        self.twigs(p, q, (0.42, 0.62, 0.8), 0.5)
        self.embers = [((-1.35, 0.72, 0.22), 0.5), ((0.95, 0.55, 0.18), 0.42)]
        self.knots = [((-0.15, 0.66, 0.24), (0.05, 0.72, 0.6), 0.075)]

    def stripped(self, P):
        return super().stripped(P) + 0.5 * sm(1.0, 2.7, P[:, 0]) + 0.35 * sm(0.45, 0.8, P[:, 1]) - 0.5 * (1 - sm(-2.6, -1.9, P[:, 0]))


PIECES = {k.name: k for k in (Snag, Leaning, Hollow, Fallen, Stump)}
