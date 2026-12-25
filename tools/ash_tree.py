# The great petrified tree of Ash Island, for tools/ash_sculpt.py: twelve strands of wood turned to stone, each running from the
# tip of a root, up over the buttress, twisting round the trunk and out along a limb until it thins away, so nothing in it is
# joined on. Between the roots four alcoves open under arched wood. The numbers it has to keep (alcoves, how high a root's
# back stands, where the limbs go) are the ones the first tree had. Every other number is a first guess.
import json
import math
import os

import numpy as np
import torch

from ash_sculpt import BIG, DEV, Piece, T, boxes, broken, closed, fbm, hsh, noise, sm, smax, smin, stones, look
from swamp_sculpt import spline

HOLLOW_AT = [48.0, 140.0, 230.0, 318.0]    # degrees from +x towards +z
HOLLOW_W, HOLLOW_IN, HOLLOW_H = 1.28, 1.12, 2.04
RIDGE = np.array([[1.2, 3.3], [1.7, 2.9], [2.1, 2.4], [2.5, 1.85], [2.95, 1.25], [3.4, 0.78], [3.9, 0.42], [4.3, 0.10]])
RUBBLE = np.array([[1.2, 3.0], [1.4, 2.5], [1.8, 1.9], [2.2, 1.4], [2.65, 0.95], [3.1, 0.58], [3.6, 0.34], [4.2, 0.05]])
TRUNK = np.array([[0.0, 1.85], [1.6, 1.85], [2.4, 1.82], [3.2, 1.66], [4.2, 1.56], [5.2, 1.6], [5.9, 1.68], [6.5, 1.5], [7.0, 1.2], [7.4, 0.9]])
SEAMS = [(172.0, 5.1, 1.05), (10.0, 5.2, 0.95), (146.0, 3.8, 0.6), (68.0, 6.6, 0.4), (250.0, 4.2, 0.8), (112.0, 3.1, 0.45)]
LIMBS = [
    ([(-0.7, 5.5, 0.1), (-2.5, 6.6, 0.3), (-4.3, 6.7, 0.7), (-6.1, 7.35, 0.3), (-7.9, 7.1, 0.9), (-9.6, 8.0, 0.5)], 0.92),
    ([(0.7, 5.6, 0.2), (2.2, 6.9, 0.4), (3.9, 7.9, 0.6), (5.9, 8.2, 0.1), (7.6, 9.1, 0.6), (9.6, 9.3, 0.3)], 0.96),
    ([(-0.4, 6.2, 0.0), (-1.4, 8.2, 0.1), (-2.7, 9.6, -0.4), (-3.7, 11.1, 0.1), (-5.4, 12.1, -0.2)], 0.8),
    ([(0.45, 6.2, -0.1), (1.2, 8.3, -0.5), (1.8, 10.0, -0.2), (3.3, 11.3, -0.6), (4.0, 12.8, -0.3)], 0.82),
    ([(0.1, 5.7, -0.7), (-0.6, 6.9, -2.4), (-1.3, 7.7, -4.1), (-0.7, 8.8, -5.9), (-1.6, 9.4, -7.8)], 0.76),
    ([(0.1, 5.9, 0.7), (0.9, 7.2, 2.2), (1.8, 8.5, 3.9), (1.2, 9.4, 5.7), (2.3, 10.2, 7.6)], 0.66),
]
KNOTS = [((1.28, 3.75, 0.95), 0.20), ((-0.85, 4.35, 1.38), 0.15), ((0.35, 4.6, -1.55), 0.19), ((-1.55, 3.55, -0.55), 0.16)]
BOX = (9.7, 12.95, 7.95)
#            where a strand's root lies, a ridge (1) or a low one between two (0), and which limb it runs out along
STRANDS = [(15.0, 1, 1), (81.0, 1, 5), (94.0, 0, 5), (107.0, 1, 2), (173.0, 1, 0), (185.0, 0, 0),
           (197.0, 1, 0), (263.0, 1, 4), (274.0, 0, 4), (285.0, 1, 3), (351.0, 1, 1), (3.0, 0, 1)]
TWIST = 38.0          # degrees round the trunk on the way up


def axis(y):
    return np.array([0.13 * math.sin(y * 0.7), y, 0.09 * math.sin(y * 0.9 + 1.0)])


def tab(t, x):
    return np.interp(x, t[:, 0], t[:, 1])


def ease(a, b, x):
    t = min(max((x - a) / (b - a), 0.0), 1.0)
    return t * t * (3 - 2 * t)


def limb_r(i, t):
    return LIMBS[i][1] * (1 - 0.93 * t ** 0.62)


class Tree(Piece):
    name = "stone_tree"
    lo, hi, h = (-9.8, -0.14, -8.05), (9.8, 13.05, 8.05), 0.05
    tris, solid_tris, tex, ao = 26000, 3000, 2048, 2.2
    core, core_top = 0.45, 5.2
    coarser = (2, 3, 5)
    KEEP = 14            # so many nearest pieces are looked at from any one place

    def __init__(self):
        self.g = np.random.default_rng(4242)
        self.segs = []       # A, B, ra, rb, strand, metres along at A, root?
        self.tubes = []      # what is too thin to sculpt: lines and thicknesses
        self.n = 0
        self._limbs()
        self._strands()
        self._arches()
        self._branches()
        S = self.segs
        self.A, self.B = T([s[0] for s in S]), T([s[1] for s in S])
        self.ra, self.rb = T([s[2] for s in S]), T([s[3] for s in S])
        self.id = torch.tensor([s[4] for s in S], device=DEV, dtype=torch.int32)
        self.l0, self.root = T([s[5] for s in S]), torch.tensor([bool(s[6]) for s in S], device=DEV)
        d = self.B - self.A
        self.len = d.norm(dim=-1).clamp(min=1e-5)
        self.dir = d / self.len[:, None]
        self.side = T([s[7] for s in S])
        self._table()
        g = np.random.default_rng(12)
        self.fallen = []
        for i in range(30):
            a = g.uniform(0, 2 * math.pi)
            if min(abs((math.degrees(a) - q + 180) % 360 - 180) for q in HOLLOW_AT) < 24:
                continue
            s = 0.09 + 0.18 * g.random() ** 1.6
            h = (s * g.uniform(1.0, 2.0), s * g.uniform(0.5, 0.8), s * g.uniform(0.8, 1.2))
            r = g.uniform(3.2, 4.25)
            self.fallen.append(((math.cos(a) * r, h[1] * 0.5, math.sin(a) * r), h, (g.uniform(-0.3, 0.3), g.uniform(0, 6.28), g.uniform(-0.3, 0.3)), i))

    # ------------------------------------------------------------ its skeleton
    def add(self, pts, rad, root=None, name=None):
        """a strand: points along it and how thick it is at each"""
        i = self.n if name is None else name
        if name is None:
            self.n += 1
        pts = np.asarray(pts, dtype=np.float64)
        side, l = None, 0.0
        for k in range(len(pts) - 1):
            d = pts[k + 1] - pts[k]
            ln = np.linalg.norm(d)
            if ln < 1e-5:
                continue
            d = d / ln
            if side is None:
                side = np.cross(d, [0, 1, 0.1])
            side = side - d * (side @ d)
            side /= max(np.linalg.norm(side), 1e-9)
            self.segs.append((pts[k], pts[k + 1], rad[k], rad[k + 1], i, l, bool(root is not None and root[k]), side.copy()))
            l += ln
        return i

    def _limbs(self):
        self.limb = []
        for pts, r in LIMBS:
            p = spline(pts, 40)
            t = np.linspace(0, 1, 40)
            # (knees and elbows: old wood never runs straight)
            j = np.stack([np.sin(t * 9.0 + r * 40), np.sin(t * 12.0 + r * 71), np.sin(t * 10.0 + r * 23)], -1) * 0.16 * (t * (1 - t) * 4)[:, None]
            self.limb.append(p + j)

    def _strands(self):
        n = len(STRANDS)
        # even round the trunk above the alcoves: in the same order as they stand at the ground, turned the least
        order = sorted(range(n), key=lambda i: STRANDS[i][0])
        off = np.mean([math.radians(STRANDS[i][0]) - k * 2 * math.pi / n for k, i in enumerate(order)])
        even = {i: off + k * 2 * math.pi / n for k, i in enumerate(order)}
        for i, (deg, ridge, lb) in enumerate(STRANDS):
            a0 = math.radians(deg)
            table = RIDGE if ridge else RUBBLE
            pts, rad, root = [], [], []
            sway, ph = self.g.uniform(0.10, 0.2), self.g.uniform(0, 6.28)
            for r in np.linspace(4.30 if ridge else 4.0, 1.35, 22):
                rr = float(np.interp(r, [1.3, 2.0, 2.8, 3.6, 4.3], [0.42, 0.34, 0.25, 0.16, 0.06])) * (1.0 if ridge else 0.85)
                a = a0 + sway * ease(2.4, 4.2, r) * math.sin(r * 2.4 + ph)
                y = tab(table, r) - rr
                y += 0.05 * math.sin(r * 5.1 + ph) * ease(4.2, 3.4, r)
                pts.append((math.cos(a) * r, y, math.sin(a) * r))
                rad.append(rr)
                root.append(True)
            y0 = pts[-1][1]
            turn = math.radians(TWIST)
            up = []
            for y in np.linspace(y0 + 0.45, 5.0, 14):
                k = ease(2.3, 4.0, y)
                a = a0 * (1 - k) + even[i] * k + turn * (y - 2.5) / 2.5 * ease(1.8, 3.4, y)
                rs = 0.39 + 0.10 * math.sin(i * 2.3) + 0.04 * math.sin(y * 2.2 + i)
                R = tab(TRUNK, y) - rs + 0.08 + 0.07 * math.sin(i * 5.7 + y * 1.3)
                c = axis(y)
                up.append((c[0] + math.cos(a) * R, y, c[2] + math.sin(a) * R, rs, a))
            pts += [u[:3] for u in up]
            rad += [u[3] for u in up]
            root += [False] * len(up)
            # out along its limb, wound round it
            L = self.limb[lb]
            mates = [j for j in range(n) if STRANDS[j][2] == lb]
            m, of = mates.index(i), len(mates)
            wind = self.g.choice([-1, 1]) * 0.0 + (1 if lb % 2 else -1) * 3.4
            out = []
            for t in np.linspace(0.13, 1.0 if m == 0 else 0.93 - 0.17 * m, 34):
                q = t * (len(L) - 1)
                k = min(int(q), len(L) - 2)
                c = L[k] + (L[k + 1] - L[k]) * (q - k)
                d = L[k + 1] - L[k]
                d /= np.linalg.norm(d)
                s = np.cross(d, [0, 1, 0])
                s /= np.linalg.norm(s)
                u = np.cross(s, d)
                R = limb_r(lb, t)
                a = m * 2 * math.pi / of + t * wind + lb
                w = 0.44 * R * (1 - ease(0.8, 1.0, t))
                out.append((*(c + (s * math.cos(a) + u * math.sin(a)) * w), max(R * (0.74 if of > 2 else 0.8) * (1 - 0.5 * ease(0.75, 1.0, t if m == 0 else t + 0.15 * m)), 0.02)))
            # (the bend from trunk to limb)
            bend = spline([pts[-3], pts[-1], out[0][:3], out[3][:3]], 31)[10:21]
            rb = np.interp(np.linspace(0, 1, 11), [0, 1], [rad[-1], out[0][3]])
            pts += [tuple(b) for b in bend[1:-1]]
            rad += list(rb[1:-1])
            root += [False] * 9
            pts += [o[:3] for o in out]
            rad += [o[3] for o in out]
            root += [False] * len(out)
            p = np.array(pts)
            q = p.copy()      # (its joints eased)
            q[23:-1] = 0.25 * p[22:-2] + 0.5 * p[23:-1] + 0.25 * p[24:]
            self.add(q, rad, root)
        # what fills the middle
        core = [(0, 1.02), (2.2, 1.06), (2.9, 1.3), (4.2, 1.2), (5.4, 1.2), (6.2, 0.98), (6.9, 0.55)]
        ys = np.linspace(0, 6.9, 16)
        self.add([axis(y) for y in ys], [np.interp(y, [c[0] for c in core], [c[1] for c in core]) for y in ys])
        for lb, L in enumerate(self.limb):
            k = np.arange(0, 37, 2)
            self.add(L[k], [limb_r(lb, max(j / 39, 0.1)) * 0.62 for j in k])
        # a root's side shoots, out over the ground
        for i, (deg, ridge, lb) in enumerate(STRANDS):
            if not ridge:
                continue
            for s in (-1, 1):
                a0, r0, bend = math.radians(deg), self.g.uniform(2.5, 3.1), s * self.g.uniform(0.22, 0.42)
                pts, rad = [], []
                for t in np.linspace(0, 1, 11):
                    r = r0 + (4.22 - r0) * t
                    a = a0 + bend * t ** 1.3 + 0.05 * math.sin(t * 7 + i)
                    rr = 0.22 * (1 - t) ** 0.8 + 0.05
                    pts.append((math.cos(a) * r, max(tab(RIDGE, r) * (1 - 0.62 * ease(0, 0.5, t)) - rr, 0.0) - 0.08 * t, math.sin(a) * r))
                    rad.append(rr)
                near = min(abs((math.degrees(a) - q + 180) % 360 - 180) for q in HOLLOW_AT)
                if near > 13:        # (never across the way in)
                    self.add(pts, rad, [True] * 11)

    def _arches(self):
        """wood arched over each alcove, from the root on one side to the root on the other"""
        for k, h in enumerate(HOLLOW_AT):
            for r0, up, thick in ((1.62, 0.0, 0.33), (1.30, 0.10, 0.36)):
                pts, rad = [], []
                for t in np.linspace(-1, 1, 17):
                    a = math.radians(h + t * 35 + 2 * math.sin(t * 5 + k))
                    y = 1.0 + (HOLLOW_H + thick + 0.05 + up - 1.0) * (1 - abs(t) ** 3.2) + 0.05 * math.sin(t * 6 + k * 2)
                    pts.append((math.cos(a) * r0, y, math.sin(a) * r0))
                    rad.append(thick * (1.08 - 0.14 * abs(t)))
                self.add(pts, rad)

    def _wander(self, p, d, length, n, bend, up=0.05):
        out = [np.array(p)]
        d = d / np.linalg.norm(d)
        for _ in range(n):
            e = self.g.normal(0, 1, 3)
            d = d + e / np.linalg.norm(e) * bend + np.array([0, up, 0])
            d /= np.linalg.norm(d)
            q = out[-1] + d * length / n * self.g.uniform(0.85, 1.15)
            for c, (lo, hi) in enumerate(((-BOX[0], BOX[0]), (3.5, BOX[1]), (-BOX[2], BOX[2]))):
                if not lo < q[c] < hi:
                    d[c] = -d[c]
                    q[c] = min(max(q[c], lo), hi)
            out.append(q)
        return np.array(out)

    def grow(self, line, rad, broken_off=False):
        """a branch: sculpted while it is thick, a tube once it is thin"""
        rad = np.asarray(rad)
        thick = np.nonzero(rad > 0.085)[0]
        k = thick[-1] + 1 if len(thick) else 0
        if k >= 2 or (k and len(rad) > 1):
            self.add(line[:k + 1], np.maximum(rad[:k + 1], 0.05))
        if not broken_off and k < len(line) - 1:
            a = max(k - 1, 0)
            self.tubes.append((line[a:], rad[a:]))

    def _branches(self):
        g = self.g
        turn = 0.0
        for lb, L in enumerate(self.limb):
            tl = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(L, axis=0), axis=1))])
            self.tubes.append((L[-4:], np.linspace(limb_r(lb, 36 / 39) * 0.4, 0.012, 4)))
            ts = {0: (0.3, 0.46, 0.6, 0.74, 0.88), 1: (0.28, 0.44, 0.58, 0.72, 0.87), 2: (0.36, 0.55, 0.7, 0.86), 3: (0.34, 0.52, 0.68, 0.85), 4: (0.36, 0.54, 0.7, 0.86), 5: (0.35, 0.53, 0.7, 0.86)}[lb]
            for n, t in enumerate(ts):
                k = int(t * 39)
                d = L[min(k + 1, 39)] - L[k]
                d /= np.linalg.norm(d)
                s = np.cross(d, [0, 1, 0])
                s /= np.linalg.norm(s)
                turn += 2.4 + g.uniform(-0.4, 0.4)
                o = s * math.cos(turn) + np.cross(s, d) * math.sin(turn) + np.array([0, 0.25, 0])
                stub = (lb + n) % 5 == 3
                r0 = limb_r(lb, t) * g.uniform(0.55, 0.72)
                far = np.array([L[k][0], 0, L[k][2]])
                go = d * g.uniform(0.5, 0.8) + o * g.uniform(0.8, 1.0) + far / max(np.linalg.norm(far), 0.1) * 0.3
                ln = 0.55 + r0 if stub else min(max(tl[-1] * (1 - t) * g.uniform(0.5, 0.75) + 1.1, 1.3), 3.9)
                line = self._wander(L[k], go, ln, 9 if not stub else 3, 0.30 if not stub else 0.1)
                m = len(line)
                q = np.linspace(0, 1, m)
                if stub:            # (broken off short)
                    self.grow(line, r0 * (1 - 0.35 * q), True)
                    continue
                rad = r0 * (1 - 0.94 * q ** 0.75) + 0.008
                line = np.stack([np.interp(np.linspace(0, 1, 28), q, line[:, c]) for c in range(3)], -1)
                line[1:-1] = (line[:-2] + 2 * line[1:-1] + line[2:]) / 4
                rad = np.interp(np.linspace(0, 1, 28), q, rad)
                self.grow(line, rad)
                self._sprays(line, rad, ln, 2)

    def _sprays(self, line, rad, ln, deep):
        g = self.g
        n = len(line)
        ts = (0.32, 0.55, 0.76, 0.9) if deep == 2 else (0.35, 0.62, 0.85)
        turn = g.uniform(0, 6.28)
        for t in ts:
            if g.random() < (0.12 if deep == 2 else 0.22):
                continue
            k = min(int(t * (n - 1)), n - 2)
            d = line[k + 1] - line[k]
            d /= max(np.linalg.norm(d), 1e-6)
            s = np.cross(d, [0.1, 1, 0])
            s /= np.linalg.norm(s)
            turn += 2.4 + g.uniform(-0.4, 0.4)
            o = s * math.cos(turn) + np.cross(s, d) * math.sin(turn) + np.array([0, 0.2, 0])
            l2 = min(max(ln * (1 - t) * g.uniform(0.6, 0.9) + (0.5 if deep == 2 else 0.25), 0.3), 1.9 if deep == 2 else 0.8)
            m = 6 if deep == 2 else 3
            p = self._wander(line[k], d * g.uniform(0.6, 0.9) + o * g.uniform(0.7, 1.0), l2, m, 0.34)
            q = np.linspace(0, 1, m + 1)
            r = max(rad[k] * g.uniform(0.5, 0.68), 0.014) * (1 - q ** 0.8) + 0.006
            self.grow(p, r)
            if deep == 2:
                self._sprays(p, r, l2, 1)

    # ------------------------------------------------------------ its surface
    def _table(self):
        """for each quarter metre of the air round it, the nearest pieces of the skeleton"""
        self.cell = 0.25
        lo, hi = np.array(self.lo) - 0.3, np.array(self.hi) + 0.3
        self.tlo = T(lo)
        self.tn = np.ceil((hi - lo) / self.cell).astype(int) + 1
        ax = [torch.arange(int(n), device=DEV) * self.cell + float(l) + self.cell / 2 for n, l in zip(self.tn, lo)]
        P = torch.stack([a.ravel() for a in torch.meshgrid(*ax, indexing="ij")], -1)
        out = []
        for c in P.split(20000):
            d, _, _ = self._segd(c, None)
            out.append(d.topk(self.KEEP, dim=1, largest=False).indices.to(torch.int32))
        self.table = torch.cat(out)

    def _segd(self, P, I):
        """to each piece: metres from its skin, how far along it (0..1), how thick there. I: which ones per point (None: all)"""
        if I is None:
            A, dr, ln, ra, rb, root = self.A[None], self.dir[None], self.len[None], self.ra[None], self.rb[None], self.root[None]
        else:
            A, dr, ln, ra, rb, root = self.A[I], self.dir[I], self.len[I], self.ra[I], self.rb[I], self.root[I]
        q = P[:, None] - A
        t = (q * dr).sum(-1)
        # a root stands on the ground: under its back it is solid, a little wider the lower down
        hx, hz = dr[..., 0], dr[..., 2]
        hh = (hx * hx + hz * hz).clamp(min=1e-6)
        tg = (q[..., 0] * hx + q[..., 2] * hz) / hh
        tg = tg.clamp(min=0).minimum(ln)
        under = root & (q[..., 1] < tg * dr[..., 1])          # (above its back it is as round as any other)
        t = torch.where(under, tg, t.clamp(min=0).minimum(ln))
        f = t / ln
        r = ra + (rb - ra) * f
        o = q - dr * t[..., None]
        deep = (-o[..., 1]).clamp(min=0) * under
        y = torch.where(under, torch.zeros_like(deep), o[..., 1])
        d = torch.sqrt(o[..., 0] ** 2 + y ** 2 + o[..., 2] ** 2 + 1e-9) - r - 0.16 * deep.clamp(max=1.6)
        return d, f, r

    def near(self, P, more=False):
        i = ((P - self.tlo) / self.cell).floor().long()
        i = torch.minimum(i.clamp(min=0), T(self.tn).long() - 1)
        I = self.table[(i[:, 0] * int(self.tn[1]) + i[:, 1]) * int(self.tn[2]) + i[:, 2]].long()
        d, f, r = self._segd(P, I)
        who = self.id[I]
        best = d.argmin(dim=1, keepdim=True)
        # one number per strand: its own nearest piece
        o = d.argsort(dim=1)
        ds, ws = d.gather(1, o), who.gather(1, o)
        same = (ws[:, :, None] == ws[:, None, :]).tril(-1).any(-1)
        ds = torch.where(same, torch.full_like(ds, BIG), ds)
        top = ds.topk(4, dim=1, largest=False).values
        if not more:
            return top, best, I, f, r
        b = I.gather(1, best)[:, 0]
        fb, rb = f.gather(1, best)[:, 0], r.gather(1, best)[:, 0]
        off = P - self.A[b] - self.dir[b] * (fb * self.len[b])[:, None]
        S = self.side[b]
        U = torch.cross(self.dir[b], S, dim=-1)
        # (roots: sideways, and up)
        return top, off, (off * S).sum(-1), (off * U).sum(-1), self.l0[b] + fb * self.len[b], rb, self.id[b], S, U

    def hollow(self, P):
        """the four alcoves: metres outside them (inside: less than 0)"""
        best = torch.full_like(P[:, 0], BIG)
        for k, h in enumerate(HOLLOW_AT):
            a = math.radians(h)
            along = P[:, 0] * math.cos(a) + P[:, 2] * math.sin(a)
            across = P[:, 2] * math.cos(a) - P[:, 0] * math.sin(a)
            m = along > 0
            w = HOLLOW_W / 2 + 0.10 + 0.13 * noise(P * T([0.9, 0.75, 0.9]) + 3.1 * k, 70 + k)
            up = HOLLOW_H + 0.12 + 0.10 * noise(P[:, [0, 0, 2]] * 1.3, 60 + k)
            # (an arch, drawn up to a blunt point, a person's height across most of it)
            q = (((across + 0.07 * torch.sin(P[:, 1] * 2.1 + k)).abs() / w) ** 2.7 + (P[:, 1].clamp(min=0) / up) ** 5 + 1e-6) ** (1 / 3.2)
            d = smax((q - 1) * 0.62, HOLLOW_IN + 0.10 * noise(P * 1.5, 75 + k) - 0.06 - along, 0.30)
            best = torch.where(m, torch.minimum(best, d), best)
        return best

    def hot(self, P):
        """how near a place is to where the embers show, 0..1"""
        a = torch.atan2(P[:, 2], P[:, 0])
        R = torch.sqrt(P[:, 0] ** 2 + P[:, 2] ** 2)
        best = torch.zeros_like(a)
        for deg, y, size in SEAMS:
            da = torch.remainder(a - math.radians(deg) + math.pi, 2 * math.pi) - math.pi
            d = torch.sqrt((da * 1.6) ** 2 + (P[:, 1] - y) ** 2) / size
            best = torch.maximum(best, 1 - sm(0.45, 1.15, d))
        return best * (R < 2.6)

    def wood(self, P):
        w = torch.stack([noise(P * 1.1, 21), noise(P * 1.1 + 9, 22), noise(P * 1.1 + 19, 23)], -1)
        Q = P + w * 0.07
        top, off, s, u, l, r, who, S, U = self.near(Q, True)
        k = 0.13
        d = smin(smin(smin(top[:, 0], top[:, 1], k), top[:, 2], k), top[:, 3], k)
        gap = top[:, 1] - top[:, 0]                        # 0 where two strands meet
        # the grain: long ridges and splits running the way the strand does
        q = torch.stack([s, u, l * 0.16], -1)
        size = (r * 0.42).clamp(0.05, 0.15)
        n1 = noise(q / size[:, None] + who[:, None] * 17.3, 31)
        n2 = noise(q * 2.3 / size[:, None] + who[:, None] * 9.1, 32)
        ridge = sm(0.0, 0.34, n1.abs()) * 0.72 + sm(0.0, 0.4, n2.abs()) * 0.28
        amp = (r * 0.14).clamp(0.007, 0.055) * sm(0.0, 0.03, gap)
        # where the outside has come away the stone under it is smooth and broken across
        bare = sm(0.10, 0.34, fbm(P * T([0.8, 0.45, 0.8]), 35, 2) + 0.0)
        d = d + amp * (1 - ridge) * (1 - 0.8 * bare) + 0.02 * bare * (r > 0.2)
        d = d + broken(P, 37, 0.42, 0.05) * bare * (r * 2.2).clamp(max=1.0)
        # stone cracks straight across where wood never would
        c = l / 0.85 + 0.35 * noise(P * 1.4, 38) + who * 0.37
        i = torch.floor(c + 0.5)
        cut = (1 - sm(0.004, 0.035, (c - i).abs())) * (hsh(i.int(), who) < 0.55)
        d = d + (0.12 * r).clamp(max=0.045) * cut
        d = d + 0.05 * (r * 2).clamp(max=1.0) * noise(P * 1.9, 39)
        return d, gap, n1, bare, cut, r

    def field(self, P):
        d, gap, n1, bare, cut, r = self.wood(P)
        hot = self.hot(P)
        d = d + 0.10 * hot * (1 - sm(0.0, 0.10, gap)) + 0.05 * hot * (1 - sm(0.0, 0.10, n1.abs()))
        h = self.hollow(P)
        lip = smax(h.abs() - 0.12 - 0.05 * noise(P * 1.3, 45), d - 0.10, 0.16)          # (the wood rolled back round the way in)
        d = smin(d, lip, 0.14)
        for (x, y, z), r in KNOTS:                          # where branches were once: a ring grown round a hole
            q = P - T([x, y, z])
            m = q.norm(dim=-1)
            a = math.atan2(z, x)
            flat = (q[:, 0] * math.cos(a) + q[:, 2] * math.sin(a)).abs()
            wide = torch.sqrt((q[:, 2] * math.cos(a) - q[:, 0] * math.sin(a)) ** 2 + (q[:, 1] / 1.5) ** 2 + 1e-6)
            wide = wide * (1 + 0.35 * noise(P * 3.1, 47))
            ring = torch.sqrt((wide - r) ** 2 + (flat * 0.8) ** 2) - r * 0.34 - 0.05 * noise(P * 3.7, 46)
            d = smin(d, ring, 0.20)
            d = smax(d, r * 0.78 - torch.sqrt(wide ** 2 + (flat * 0.6) ** 2), 0.06)
        d = smax(d, -h - 0.02 * noise(P * 5.0, 44), 0.10)
        # what has blown up against its foot
        rr = torch.sqrt(P[:, 0] ** 2 + P[:, 2] ** 2)
        d = smin(d, stones(P, self.fallen, 55), 0.02)
        return torch.maximum(d, rr * 0 + torch.maximum(torch.maximum(P[:, 0].abs() - 9.75, P[:, 2].abs() - 8.0), P[:, 1] - 13.0))

    def grid(self):
        """only the air within reach of it"""
        lo = np.array(self.lo)
        n = np.ceil((np.array(self.hi) - lo) / self.h).astype(int) + 1
        D = np.ones(n, dtype=np.float32)
        ax = [torch.arange(int(n[k]), device=DEV, dtype=torch.float32) * self.h + float(lo[k]) for k in range(3)]
        for i in range(0, n[0], 4):
            X, Y, Z = torch.meshgrid(ax[0][i:i + 4], ax[1], ax[2], indexing="ij")
            P = torch.stack([X.ravel(), Y.ravel(), Z.ravel()], -1)
            out = torch.ones(len(P), device=DEV)
            near = []
            for c in P.split(200000):
                j = ((c - self.tlo) / self.cell).floor().long()
                j = torch.minimum(j.clamp(min=0), T(self.tn).long() - 1)
                I = self.table[(j[:, 0] * int(self.tn[1]) + j[:, 1]) * int(self.tn[2]) + j[:, 2]][:, :1].long()
                near.append(self._segd(c, I)[0][:, 0])
            d = torch.cat(near)
            m = torch.nonzero((d < 0.5) | (P[:, 1] < 0.6) & (P[:, 0] ** 2 + P[:, 2] ** 2 < 23))[:, 0]
            for c in m.split(200000):
                out[c] = self.field(P[c])
            D[i:i + 4] = out.reshape(X.shape).cpu().numpy()
        return D

    def solid_field(self, D, h):
        j = int((7.0 - self.lo[1]) / h)
        E = D.copy()
        E[:, j:] = 1.0
        r = int(4.6 / h)                                     # (the trunk and its roots; limbs are blocks of their own)
        x, z = D.shape[0] // 2, D.shape[2] // 2
        E[:x - r], E[x + r:], E[:, :, :z - r], E[:, :, z + r:] = 1.0, 1.0, 1.0, 1.0
        F = np.ones_like(E)
        s = (slice(x - r - 4, x + r + 5), slice(0, j + 4), slice(z - r - 4, z + r + 5))
        F[s] = closed(E[s], h, 0.24)
        return F

    def hulls(self):
        out = []
        for lb, L in enumerate(self.limb):                    # (thicker than 0.2)
            k = [i for i in range(3, 40, 4) if limb_r(lb, i / 39) > 0.17]
            for a, b in zip(k[:-1], k[1:]):
                d = L[b] - L[a]
                d /= np.linalg.norm(d)
                s = np.cross(d, [0, 1, 0])
                s /= np.linalg.norm(s)
                u = np.cross(s, d)
                out.append([tuple(L[e] + (s * math.cos(q) + u * math.sin(q)) * limb_r(lb, e / 39) * 1.04) for e in (a, b) for q in np.arange(6) * math.pi / 3])
        return out

    def extras(self, raw):
        with open(os.path.join(raw, "stone_tree_tubes.json"), "w") as fh:
            json.dump([[[round(float(c), 4) for c in p] + [round(float(r), 4)] for p, r in zip(l, q)] for l, q in self.tubes], fh)
        print("tree: %d pieces in %d strands, %d thin tubes" % (len(self.segs), self.n, len(self.tubes)))

    # ------------------------------------------------------------ its colours
    def grained(self, P, N):
        top, off, s, u, l, r, who, S, U = self.near(P, True)
        a, b = (N * S).sum(-1).abs() ** 4, (N * U).sum(-1).abs() ** 4
        t = 1.15
        x = look("bark", torch.stack([u / t + who * 0.31, l / t], -1))
        y = look("bark", torch.stack([s / t + who * 0.31, l / t], -1))
        w = (a / (a + b + 1e-6))[:, None]
        q = x * w + y * (1 - w)
        return q[:, 0] * 0.0075 * (r * 3).clamp(0.35, 1.0), q[:, 1]

    def colours(self, P, n1, N, fine, light, bulge, ao):
        d, gap, g1, bare, cut, r = self.wood(P)
        broad, mid = fbm(P * 0.8, 91, 3), fbm(P * 2.7, 94, 3)
        v = 0.42 + 0.09 * broad + 0.06 * mid + 0.17 * light + 0.05 * bare
        v = v + 0.22 * sm(0.08, 0.5, bulge) - 0.26 * sm(0.05, 0.6, -bulge)
        ash = sm(0.35, 0.9, n1[:, 1] + 0.2 * mid + 0.1 * light) * (0.55 + 0.45 * sm(-0.5, 0.3, broad)) * sm(0.2, 0.6, ao)
        rust = sm(0.0, 0.5, fbm(P * T([1.1, 0.5, 1.1]), 98, 3)) * 0.55 + 0.3 * (1 - sm(0.0, 0.9, P[:, 1])) + 0.25 * bare
        hot = self.hot(P)
        fire = hot * torch.maximum(1 - sm(0.0, 0.085, gap), (1 - sm(0.0, 0.10, g1.abs())) * 0.85)
        fire = fire * sm(-0.35, 0.25, noise(P * 2.4, 99) + hot - 0.3)
        return torch.stack([v, ash * (1 - fire), rust.clamp(0, 1), fire], -1)
