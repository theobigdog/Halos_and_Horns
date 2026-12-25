# Sculpts the lava swamp's bones, burnt trees and great stump (scripts/swamp_pieces.gd) as volumes: every part is a
# signed distance (metres to its surface), blended into its neighbours the way bone and wood grow, then skinned with
# triangles. Needs numpy and scipy. Two steps, from the project folder:
#   python tools/swamp_sculpt.py [piece ...]         writes tools/previews/swamp_raw/<piece>.bin (git-ignored)
#   godot --headless -s res://tools/swamp_bake.gd    thins them out and writes assets/swamp/<piece>.res
# Every size here is a first guess. +y up, the origin on the ground in the middle, the front toward +z.
#
# What each corner carries: its normal, a colour (sRGB, shaded darker in the hollows; alpha = how open it is), UV and
# UV2 = where it is in its own part's space (bones: across, across, along in metres; wood: cos and sin round the trunk,
# metres along) and UV2.y (wood: how deep in a glowing crack, 0..1; bones: 0 bone, 1 horn, 2 tooth).
import json
import math
import os
import sys

import numpy as np
from scipy.ndimage import gaussian_filter, label, map_coordinates

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "previews", "swamp_raw")
BIG = 9.0


def V(*a):
    return np.array(a, dtype=np.float64)


def unit(v):
    return v / max(np.linalg.norm(v), 1e-9)


def step01(a, b, x):
    t = np.clip((x - a) / (b - a), 0.0, 1.0)
    return t * t * (3 - 2 * t)


# ---------------------------------------------------------------- noise

def _h(*ii):
    h = np.zeros(np.broadcast(*ii).shape, dtype=np.uint32)
    for k, i in enumerate(ii):
        h ^= i.astype(np.int64).astype(np.uint32) * np.uint32([1597334677, 3812015801, 2798796415, 1103515245][k])
    h = (h ^ (h >> np.uint32(15))) * np.uint32(2246822519)
    h ^= h >> np.uint32(13)
    h = h * np.uint32(3266489917)
    h ^= h >> np.uint32(16)
    return (h & np.uint32(0xFFFFFF)).astype(np.float32) / 16777215.0


def noise3(x, y, z):
    """value noise, 0..1"""
    ix, iy, iz = np.floor(x), np.floor(y), np.floor(z)
    fx, fy, fz = x - ix, y - iy, z - iz
    fx, fy, fz = (f * f * (3 - 2 * f) for f in (fx, fy, fz))
    r = 0.0
    for a in (0, 1):
        for b in (0, 1):
            for c in (0, 1):
                r = r + _h(ix + a, iy + b, iz + c) * (fx if a else 1 - fx) * (fy if b else 1 - fy) * (fz if c else 1 - fz)
    return r


def noise1(x, seed=0.0):
    return noise3(np.asarray(x, dtype=np.float64), np.full_like(np.asarray(x, dtype=np.float64), 0.5), np.full_like(np.asarray(x, dtype=np.float64), seed + 0.5))


# ---------------------------------------------------------------- the clay

class Clay:
    def __init__(self, lo, hi, h):
        self.lo, self.h = np.array(lo, dtype=np.float64), h
        self.n = np.ceil((np.array(hi) - self.lo) / h).astype(int) + 1
        self.D = np.full(self.n, BIG, dtype=np.float32)
        self.Q = np.zeros((*self.n, 4), dtype=np.float32)
        self.hulls = []

    def coarser(self, k):
        """the same clay on a grid k times as wide (the far-off versions: little holes and splinters close up)"""
        c = Clay.__new__(Clay)
        c.lo, c.h, c.hulls = self.lo, self.h * k, []
        c.D = gaussian_filter(np.clip(self.D, -1.5, 1.5), k * 0.45)[::k, ::k, ::k]
        c.Q = self.Q[::k, ::k, ::k].copy()
        c.Q[..., 3] = np.maximum(c.Q[..., 3], gaussian_filter(self.Q[..., 3], k * 0.4)[::k, ::k, ::k] * 1.6)
        c.n = np.array(c.D.shape)
        return c

    def _box(self, lo, hi):
        a = np.clip(np.floor((np.array(lo) - self.lo) / self.h).astype(int), 0, self.n)
        b = np.clip(np.ceil((np.array(hi) - self.lo) / self.h).astype(int) + 1, 0, self.n)
        s = tuple(slice(i, j) for i, j in zip(a, b))
        ax = [self.lo[k] + self.h * np.arange(a[k], b[k]) for k in range(3)]
        return s, np.meshgrid(*ax, indexing="ij")

    def all(self):
        return self._box(self.lo, self.lo + self.h * (self.n - 1))

    def add(self, d, q, s, k=0.0):
        """union (blended over k metres) of distance d with part space q, over the block s"""
        D = self.D[s]
        d = d.astype(np.float32)
        near = d < D
        for c in range(4):
            if q[c] is not None:
                self.Q[(*s, c)] = np.where(near, q[c], self.Q[(*s, c)])
        if k > 0:
            hh = np.maximum(k - np.abs(D - d), 0.0) / k
            self.D[s] = np.minimum(D, d) - hh * hh * hh * k / 6.0
        else:
            self.D[s] = np.minimum(D, d)

    def cut(self, d, s, k=0.0):
        D = self.D[s]
        d = -d.astype(np.float32)
        if k > 0:
            hh = np.maximum(k - np.abs(D - d), 0.0) / k
            self.D[s] = np.maximum(D, d) + hh * hh * hh * k / 6.0
        else:
            self.D[s] = np.maximum(D, d)

    # A bar swept along pts (n x 3): half sizes wa along `wide` (a direction, or one a point) and wb across it at each
    # point; `pw` > 2 squares the section off. mat: UV2.y. ribs(s): a factor on the size along it (rings on a horn).
    def sweep(self, pts, wa, wb, wide=(0, 0, 1), k=0.05, mat=0.0, pw=2.0, ribs=None, s0=0.0, solid=0, cutit=False):
        pts = np.asarray(pts, dtype=np.float64)
        n = len(pts)
        wa = np.broadcast_to(np.asarray(wa, dtype=np.float64), n)
        wb = np.broadcast_to(np.asarray(wb, dtype=np.float64), n)
        wide = np.broadcast_to(np.asarray(wide, dtype=np.float64), (n, 3))
        m = max(wa.max(), wb.max()) + max(k, self.h * 3) + 0.05
        s, (X, Y, Z) = self._box(pts.min(0) - m, pts.max(0) + m)
        if min(X.shape) == 0:
            return
        P = np.stack([X, Y, Z], -1)
        best = np.full(X.shape, BIG)
        qa, qb, qs = np.zeros(X.shape), np.zeros(X.shape), np.zeros(X.shape)
        at = s0
        for i in range(n - 1):
            a, b = pts[i], pts[i + 1]
            L = np.linalg.norm(b - a)
            if L < 1e-6:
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
            ra = wa[i] * (1 - u) + wa[i + 1] * u
            rb = wb[i] * (1 - u) + wb[i + 1] * u
            if ribs is not None:
                f = ribs(at + u * L)
                ra, rb = ra * f, rb * f
            e = (np.abs(ca / ra) ** pw + np.abs(cb / rb) ** pw) ** (1.0 / pw)
            lat = np.sqrt(ca * ca + cb * cb)
            # (an ellipse's distance, near enough: how far past it along the way out from its middle)
            d = np.where(e > 1e-6, lat * (1 - 1 / np.maximum(e, 1e-6)), -np.minimum(ra, rb))
            d = np.maximum(d, -np.minimum(ra, rb))
            d = np.where(np.abs(over) > 1e-6, np.sqrt(np.maximum(d, 0) ** 2 + over ** 2) + np.minimum(d, 0) * 0.0, d)
            nearer = d < best
            best = np.where(nearer, d, best)
            qa, qb, qs = np.where(nearer, ca, qa), np.where(nearer, cb, qb), np.where(nearer, at + u * L, qs)
            at += L
        if cutit:
            self.cut(best, s, k)
        else:
            self.add(best, [qa, qb, qs, np.full(X.shape, mat)], s, k)
        for g in range(solid):   # what you bump into: a hull per stretch of it
            i0, i1 = round(g * (n - 1) / solid), round((g + 1) * (n - 1) / solid)
            hull = []
            for i in {i0, (i0 + i1) // 2, i1}:
                t = unit(pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)])
                w = unit(wide[i] - t * (wide[i] @ t))
                nn = np.cross(t, w)
                for an in range(8):
                    hull.append(pts[i] + w * wa[i] * math.cos(an * math.pi / 4) * 0.97 + nn * wb[i] * math.sin(an * math.pi / 4) * 0.97)
            self.hulls.append(hull)

    # An egg: middle c, half sizes r, turned by the 3 x 3 matrix B (its columns the egg's own axes).
    def egg(self, c, r, B=None, k=0.05, mat=0.0, cutit=False, pw=2.0, solid=False, flat=False):
        c, r = np.asarray(c, dtype=np.float64), np.asarray(r, dtype=np.float64)
        B = np.eye(3) if B is None else np.asarray(B)
        reach = np.abs(B) @ r + max(k, self.h * 3) + 0.05
        s, (X, Y, Z) = self._box(c - reach, c + reach)
        if min(X.shape) == 0:
            return
        L = (np.stack([X, Y, Z], -1) - c) @ B
        e = (np.abs(L / r) ** pw).sum(-1) ** (1.0 / pw)
        lat = np.linalg.norm(L, axis=-1)
        d = np.where(e > 1e-6, lat * (1 - 1 / np.maximum(e, 1e-6)), -r.min())
        d = np.maximum(d, -r.min())
        if cutit:
            self.cut(d, s, k)
        else:
            z0 = np.zeros(X.shape)   # (flat: wood with no trunk to run round)
            self.add(d, [z0, z0, L[..., 1], z0] if flat else [L[..., 0], L[..., 2], L[..., 1], np.full(X.shape, mat)], s, k)
        if solid:
            hull = []
            for la in (-0.8, 0.0, 0.8):
                for an in range(8):
                    d3 = V(math.cos(la) * math.cos(an * math.pi / 4), math.sin(la), math.cos(la) * math.sin(an * math.pi / 4))
                    hull.append(c + B @ (d3 * r) * 0.97)
            hull += [c + B @ V(0, r[1], 0) * 0.97, c - B @ V(0, r[1], 0) * 0.97]
            self.hulls.append(hull)


# ---------------------------------------------------------------- the skin (surface nets)

def skin(clay, floor=None, smooth=0.0, crumbs=400):
    """triangles over the clay's surface: vertices, normals, how open each is (0 a deep hollow .. 1), part space, faces"""
    D, h, lo = clay.D, clay.h, clay.lo
    if smooth > 0:   # (the seams between a bar's straight stretches rubbed out)
        D = gaussian_filter(np.clip(D, -0.6, 0.6), smooth)
    lab, n = label(D < 0)   # (no crumbs left hanging in the air)
    if n > 1:
        big = np.bincount(lab.ravel())
        D = np.where((lab > 0) & (big[lab] < crumbs), h * 0.5, D)
    if floor is not None:   # (nothing of it under the ground is ever seen)
        ys = lo[1] + h * np.arange(clay.n[1])
        D = np.maximum(D, (floor - ys)[None, :, None].astype(np.float32))
    I = D < 0
    nx, ny, nz = D.shape
    cs = [I[a:nx - 1 + a, b:ny - 1 + b, c:nz - 1 + c] for a in (0, 1) for b in (0, 1) for c in (0, 1)]
    cnt = sum(c.astype(np.int8) for c in cs)
    act = (cnt > 0) & (cnt < 8)
    idx = np.full(act.shape, -1, dtype=np.int64)
    cells = np.argwhere(act)
    idx[act] = np.arange(len(cells))
    acc = np.zeros((len(cells), 3))
    num = np.zeros(len(cells))
    corners = [(a, b, c) for a in (0, 1) for b in (0, 1) for c in (0, 1)]
    vals = {c: D[cells[:, 0] + c[0], cells[:, 1] + c[1], cells[:, 2] + c[2]].astype(np.float64) for c in corners}
    for a in corners:
        for ax in range(3):
            if a[ax] == 1:
                continue
            b = list(a)
            b[ax] = 1
            va, vb = vals[a], vals[tuple(b)]
            x = (va < 0) != (vb < 0)
            t = np.where(x, va / np.where(x, va - vb, 1.0), 0.0)
            p = np.array(a, dtype=np.float64)[None, :].repeat(len(cells), 0)
            p[:, ax] = t
            acc += p * x[:, None]
            num += x
    v = cells + acc / num[:, None]
    faces = []
    for ax in range(3):
        u, w = (ax + 1) % 3, (ax + 2) % 3
        lo_s = [slice(None)] * 3
        hi_s = [slice(None)] * 3
        lo_s[ax], hi_s[ax] = slice(0, -1), slice(1, None)
        x = I[tuple(lo_s)] != I[tuple(hi_s)]
        e = np.argwhere(x)
        ok = (e[:, u] > 0) & (e[:, w] > 0) & (e[:, u] < D.shape[u] - 1) & (e[:, w] < D.shape[w] - 1)
        e = e[ok]
        inside_lo = I[tuple(lo_s)][e[:, 0], e[:, 1], e[:, 2]]
        q = []
        for du, dw in ((0, 0), (1, 0), (1, 1), (0, 1)):
            c = e.copy()
            c[:, u] -= du
            c[:, w] -= dw
            q.append(idx[c[:, 0], c[:, 1], c[:, 2]])
        q = np.stack(q, -1)
        q = np.where(inside_lo[:, None], q[:, ::-1], q)
        # (split along the shorter way across)
        d0 = np.linalg.norm(v[q[:, 0]] - v[q[:, 2]], axis=1)
        d1 = np.linalg.norm(v[q[:, 1]] - v[q[:, 3]], axis=1)
        a = np.concatenate([q[:, [0, 1, 2]], q[:, [0, 2, 3]]], 1)
        b = np.concatenate([q[:, [1, 2, 3]], q[:, [1, 3, 0]]], 1)
        faces.append(np.where((d0 <= d1)[:, None], a, b).reshape(-1, 3))
    f = np.concatenate(faces)

    def at(p, A=D):
        return map_coordinates(A, p.T, order=1, mode="nearest")

    def grad(p, e=0.75):
        g = np.stack([at(p + V(e, 0, 0)) - at(p - V(e, 0, 0)), at(p + V(0, e, 0)) - at(p - V(0, e, 0)), at(p + V(0, 0, e)) - at(p - V(0, 0, e))], -1)
        return g / np.maximum(np.linalg.norm(g, axis=1, keepdims=True), 1e-9)

    for _ in range(2):   # (settled back onto the surface)
        d = at(v)
        v = v - grad(v) * np.clip(d / h, -0.5, 0.5)[:, None] * 0.8
    nrm = grad(v)
    return v, nrm, f, at


def openness(v, nrm, at, h, reaches):
    """how much open air there is over each corner, 0..1 (the shade in the hollows)"""
    o = np.zeros(len(v))
    tot = 0.0
    for r, w in reaches:
        o += w * np.clip(at(v + nrm * r / h) / r, 0.0, 1.0)
        tot += w
    return o / tot


def save(name, clay, v, nrm, f, col, q, extra=None):
    os.makedirs(OUT, exist_ok=True)
    p = (clay.lo + v * clay.h).astype("<f4")
    # (faces wound clockwise seen from outside, as Godot draws them)
    a, b, c = p[f[:, 0]], p[f[:, 1]], p[f[:, 2]]
    fn = np.cross(b - a, c - a)
    keep = np.linalg.norm(fn, axis=1) > 1e-9
    f, fn = f[keep], fn[keep]
    flip = (fn * nrm[f].mean(1)).sum(1) > 0
    f = np.where(flip[:, None], f[:, ::-1], f)
    info = {"verts": len(p), "tris": len(f), "hulls": [[[round(float(x), 4) for x in pt] for pt in hu] for hu in clay.hulls]}
    info.update(extra or {})
    with open(os.path.join(OUT, name + ".bin"), "wb") as fh:
        fh.write(p.tobytes())
        fh.write(nrm.astype("<f4").tobytes())
        fh.write(np.clip(col, 0, 1).astype("<f4").tobytes())
        fh.write(q.astype("<f4").tobytes())
        fh.write(f.astype("<i4").tobytes())
    with open(os.path.join(OUT, name + ".json"), "w") as fh:
        json.dump(info, fh)
    print("%s: %d corners, %d triangles, box %s .. %s" % (name, len(p), len(f), np.round(p.min(0), 2), np.round(p.max(0), 2)))


# ---------------------------------------------------------------- bone

# Aged bone (sRGB), as Ted has it in the Demon Den: OLD in the body of it, PALE where it's worn, dark in the hollows.
PALE = V(0.80, 0.73, 0.565)
OLD = V(0.625, 0.515, 0.345)
HOLLOW = V(0.215, 0.14, 0.085)
STAIN = V(0.46, 0.33, 0.185)     # ochre, where the damp of the mud got into it
SOOT = V(0.20, 0.165, 0.14)
HORN = V(0.155, 0.122, 0.102)
HORN_TIP = V(0.055, 0.045, 0.045)
TOOTH = V(0.83, 0.75, 0.55)
DIRT = V(0.20, 0.18, 0.168)      # ash and black mud packed between the bones of the heap


def bone(name, clay, size=1.0, soot=0.7, floor=-0.35, extra=None, far=0, smooth=0.75):
    """skins and colours a bone piece. size: how big its details are (m); soot: how far up from the ground it's sooty"""
    if far:
        bone(name + "_far", clay.coarser(far), size, soot, floor)
    v, nrm, f, at = skin(clay, floor, smooth, 400 if clay.h < 0.1 else 20)
    q = np.stack([map_coordinates(clay.Q[..., c], np.round(v).T, order=0, mode="nearest") for c in range(4)], -1)
    o = openness(v, nrm, at, clay.h, [(0.06 * size, 0.8), (0.16 * size, 1.0), (0.4 * size, 1.0), (0.9 * size, 0.7)])
    p = clay.lo + v * clay.h
    big = noise3(p[:, 0] * 1.1 / size + 3, p[:, 1] * 1.1 / size, p[:, 2] * 1.1 / size)
    mid = noise3(p[:, 0] * 4 / size, p[:, 1] * 4 / size + 9, p[:, 2] * 4 / size)
    # worn pale on what stands out, tan in the body, brown to dark in the hollows
    c = OLD + (PALE - OLD) * (step01(0.62, 0.98, o) * (0.55 + 0.45 * big))[:, None]
    c = c + (HOLLOW - c) * (1 - step01(0.18, 0.72, o))[:, None]
    c = c + (STAIN - c) * (step01(0.55, 0.8, 0.65 * big + 0.35 * mid) * 0.6)[:, None]
    c = c * (0.88 + 0.24 * mid)[:, None]
    horn = q[:, 3] > 0.5
    tooth = (q[:, 3] > 1.5) & (q[:, 3] < 2.5)
    if horn.any():
        L = max(q[horn & ~tooth, 2].max(), 0.1) if (horn & ~tooth).any() else 1.0
        u = np.clip(q[:, 2] / L, 0, 1)
        hc = HORN * 1.5 + (HORN - HORN * 1.5) * step01(0.0, 0.35, u)[:, None]
        hc = hc + (HORN_TIP - hc) * step01(0.45, 0.95, u)[:, None]
        hc = hc * (0.45 + 0.75 * o)[:, None]
        c = np.where((horn & ~tooth)[:, None], hc, c)
        c = np.where(tooth[:, None], (OLD * 0.75 + (TOOTH - OLD * 0.75) * step01(0.3, 0.9, o)[:, None]), c)
    dirt = q[:, 3] > 2.5
    c = np.where(dirt[:, None], DIRT * (0.4 + 0.75 * o)[:, None] * (0.75 + 0.5 * mid)[:, None], c)
    tooth, horn = tooth & ~dirt, horn & ~dirt
    low = (1 - step01(0.0, soot, p[:, 1] + (big - 0.5) * soot * 0.9)) * 0.78
    c = c + (SOOT - c) * low[:, None]
    save(name, clay, v, nrm, f, np.concatenate([c, o[:, None]], 1), q, extra)


def basis(z, up=(0, 1, 0)):
    """columns x, y, z: z along the bone, y toward `up`"""
    z = unit(np.asarray(z, dtype=np.float64))
    x = unit(np.cross(np.asarray(up, dtype=np.float64), z))
    return np.stack([x, np.cross(z, x), z], -1)


# One vertebra at c. B: columns = across, dorsal (the spine's back), along (toward the head). s = the body's radius over
# 0.42 m. The body waisted, its end plates flared and dished; the arch over the hole the cord ran through; one tall
# spine leaning tailward with a knobbed top; a wing each side ending in the pad a rib's tubercle rests on; four small
# joint faces. spine, wing: how long those are. broken: that part snapped off short.
def vertebra(cl, c, B, s=1.0, spine=1.0, wing=1.0, broken="", solid=True, lean=0.42):
    c = np.asarray(c, dtype=np.float64)

    def P(x, y, z):
        return c + B @ (V(x, y, z) * s)

    X, Y, Z = B[:, 0], B[:, 1], B[:, 2]
    thin = cl.h * 1.15
    zz = [-0.365, -0.32, -0.24, -0.10, 0.0, 0.10, 0.24, 0.32, 0.365]   # (well short of the next one's: smoothing closes small gaps)
    rr = [0.41, 0.475, 0.43, 0.325, 0.30, 0.325, 0.43, 0.475, 0.41]
    cl.sweep([P(0, 0, z) for z in zz], [r * 1.12 * s for r in rr], [r * s for r in rr], X, k=0.03 * s, solid=1 if solid else 0)
    for e in (-1, 1):   # the dished end plates
        cl.egg(P(0, 0, e * 0.50), V(0.34, 0.32, 0.18) * s, B, k=0.05 * s, cutit=True)
    for sx in (-1, 1):
        # pedicle, then the lamina leaning in to the spine
        cl.sweep([P(sx * 0.27, 0.26, 0.05), P(sx * 0.31, 0.52, 0.03), P(sx * 0.27, 0.74, -0.02), P(sx * 0.08, 0.94, -0.10)],
                 [0.20 * s, 0.17 * s, 0.20 * s, 0.22 * s], [0.095 * s, 0.085 * s, 0.09 * s, 0.10 * s], Z, k=0.10 * s)
        if broken != "wing%d" % sx:
            w = wing
            cl.sweep([P(sx * 0.28, 0.62, 0.0), P(sx * (0.28 + 0.28 * w), 0.72, -0.04), P(sx * (0.28 + 0.56 * w), 0.80, -0.10), P(sx * (0.28 + 0.74 * w), 0.84, -0.13)],
                     [0.17 * s, 0.12 * s, 0.115 * s, 0.15 * s], [max(0.12 * s, thin), max(0.095 * s, thin), max(0.095 * s, thin), max(0.13 * s, thin)], Z, k=0.12 * s, solid=1 if solid else 0)
        for e in (-1, 1):   # the joint faces, growing out of the arch to over and under the next one's
            cl.sweep([P(sx * 0.25, 0.70, e * 0.02), P(sx * 0.25, 0.76 + 0.02 * e, e * 0.24), P(sx * 0.24, 0.80 + 0.05 * e, e * 0.46)],
                     [0.13 * s, 0.12 * s, 0.125 * s], [max(0.10 * s, thin), max(0.085 * s, thin), max(0.06 * s, thin)], X, k=0.10 * s)
    n = 7
    h = 1.15 * spine * (0.35 if broken == "spine" else 1.0)
    us = np.linspace(0, 1, n)
    pts = [P(0, 0.86 + h * u, -0.10 - lean * h * u - 0.10 * u * u) for u in us]
    wa = (0.24 - 0.10 * step01(0, 0.6, us) + 0.075 * step01(0.75, 1.0, us)) * s
    wb = np.maximum((0.10 - 0.035 * step01(0, 0.5, us) + 0.055 * step01(0.78, 1.0, us)) * s, thin)
    cl.sweep(pts, wa, wb, Z, k=0.10 * s, solid=1 if solid else 0)


def rot_x(a):
    c, s = math.cos(a), math.sin(a)
    return np.array([[1, 0, 0], [0, c, -s], [0, s, c]])


def rot_y(a):
    c, s = math.cos(a), math.sin(a)
    return np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]])


def rot_z(a):
    c, s = math.cos(a), math.sin(a)
    return np.array([[c, -s, 0], [s, c, 0], [0, 0, 1]])


def spline(ctrl, n):
    """a smooth line (Catmull-Rom) through the control points, n points evenly along it"""
    c = np.asarray(ctrl, dtype=np.float64)
    c = np.vstack([2 * c[0] - c[1], c, 2 * c[-1] - c[-2]])
    out = []
    for i in range(1, len(c) - 2):
        for t in np.linspace(0, 1, 24, endpoint=False):
            a, b, d, e = c[i - 1], c[i], c[i + 1], c[i + 2]
            out.append(0.5 * (2 * b + (d - a) * t + (2 * a - 5 * b + 4 * d - e) * t * t + (3 * b - a - 3 * d + e) * t ** 3))
    out.append(c[-2])
    out = np.array(out)
    L = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(out, axis=0), axis=1))])
    want = np.linspace(0, L[-1], n)
    return np.stack([np.interp(want, L, out[:, k]) for k in range(out.shape[1])], -1)


# A rib along `line` (its head first): a rounded head with a ridge across it, a narrow neck, the tubercle (the knob that
# rests on the vertebra's wing), then the shaft: a flat blade, broad the way the spine runs (`broad`), deepest a third
# of the way along, a groove along the inside of its lower edge, narrowing to the end. w: its breadth (m). `inside`: which
# way the chest is at each point (for the groove and the tubercle). end: "cup" (the pitted end the cartilage grew
# from) or "snap" (broken off, a splintered slope).
def rib(cl, line, w, broad=(0, 0, 1), end="cup", solid=8, neck=0.13, thick=0.36, seed=0.0):
    pts = np.asarray(line, dtype=np.float64)
    n = len(pts)
    u = np.linspace(0, 1, n)
    broad = np.asarray(broad, dtype=np.float64)
    nk = neck
    wide = np.interp(u, [0, nk * 0.35, nk * 0.7, nk, nk * 1.6, 0.35, 0.6, 0.85, 1.0], [0.34, 0.29, 0.26, 0.36, 0.43, 0.54, 0.50, 0.35, 0.21])
    thk = np.interp(u, [0, nk * 0.35, nk * 0.7, nk, nk * 1.6, 0.35, 0.6, 0.85, 1.0], [0.34, 0.26, 0.23, 0.27, 0.25, 0.20, 0.17, 0.145, 0.12]) * thick / 0.36
    wide = wide * w * (1 + 0.05 * (noise1(u * 9, seed) - 0.5))
    thk = thk * w
    # (it twists a little on its way round)
    tg = np.gradient(pts, axis=0)
    tg /= np.linalg.norm(tg, axis=1, keepdims=True)
    side = np.cross(tg, broad)
    side /= np.maximum(np.linalg.norm(side, axis=1, keepdims=True), 1e-9)
    tw = np.interp(u, [0, 0.15, 1], [0.0, 0.10, -0.22])
    wd = broad * np.cos(tw)[:, None] + side * np.sin(tw)[:, None]
    cl.sweep(pts, wide, thk, wd, k=0.10 * w, pw=2.5, solid=solid)
    # the head: a knuckle with two faces and the ridge between
    B0 = basis(pts[1] - pts[0], broad)
    cl.egg(pts[0], V(0.40, 0.44, 0.34) * w, B0, k=0.14 * w)
    cl.egg(pts[0] - (pts[1] - pts[0]) / np.linalg.norm(pts[1] - pts[0]) * 0.26 * w, V(0.36, 0.10, 0.12) * w, B0, k=0.08 * w)
    # which way is out (away from the middle of the curve)
    mid = pts.mean(0)
    i = int(round(nk * 1.05 * (n - 1)))
    t = tg[i]
    out = pts[i] - mid
    out = unit(out - t * (out @ t))
    cl.egg(pts[i] + out * 0.20 * w, V(0.30, 0.27, 0.36) * w, basis(t, out), k=0.16 * w)   # the tubercle...
    cl.egg(pts[i] + out * 0.50 * w - t * 0.04 * w, V(0.21, 0.09, 0.22) * w, basis(t, out), k=0.05 * w, cutit=True)   # ...and its dished face
    # the groove along the inside of the lower edge
    a, b = int(0.2 * n), int(0.78 * n)
    gin = []
    for j in range(a, b):
        o = pts[j] - mid
        o = unit(o - tg[j] * (o @ tg[j]))
        gin.append(pts[j] - o * thk[j] * 1.02 - wd[j] * wide[j] * 0.52)
    fade = np.sin(np.linspace(0, math.pi, len(gin))) ** 0.5
    cl.sweep(gin, 0.13 * w * fade + 0.004, 0.10 * w * fade + 0.004, wd[a:b], k=0.09 * w, cutit=True)
    t1 = tg[-1]
    if end == "cup":
        cl.egg(pts[-1], V(0.17, 0.30, 0.16) * w, basis(t1, broad), k=0.10 * w)
        cl.egg(pts[-1] + t1 * 0.17 * w, V(0.09, 0.19, 0.12) * w, basis(t1, broad), k=0.05 * w, cutit=True)
    else:
        for q, (dx, dy) in enumerate([(0.25, 0.1), (-0.2, 0.35), (0.05, -0.3)]):
            cl.egg(pts[-1] + t1 * (0.05 + 0.12 * q) * w + wd[-1] * dx * w + unit(np.cross(t1, wd[-1])) * dy * 0.3 * w, V(0.12, 0.2, 0.3) * w, basis(unit(t1 + wd[-1] * dx), broad), k=0.02 * w, cutit=True)


# The rib's own curve: a "C" whose bend is tightest at its angle (a fifth of the way along) and eases to the end, the
# neck bending on in the same way. Returns points in the plane (x, y), head first, its arc `L` metres long.
def rib_curve(L, start, turn, n=60, angle=0.2, neck=0.13):
    u = np.linspace(0, 1, n)
    kap = 0.55 + 1.9 * np.exp(-((u - angle) / 0.085) ** 2) + 0.55 * np.exp(-((u - 0.5) / 0.3) ** 2) + 1.1 * np.exp(-((u - neck * 0.6) / 0.05) ** 2) - 0.25 * u
    kap = kap / np.trapezoid(kap, u) * turn
    a = start + np.concatenate([[0], np.cumsum((kap[1:] + kap[:-1]) * 0.5 * np.diff(u))])
    ds = L / (n - 1)
    x = np.concatenate([[0], np.cumsum(np.cos((a[1:] + a[:-1]) / 2) * ds)])
    y = np.concatenate([[0], np.cumsum(np.sin((a[1:] + a[:-1]) / 2) * ds)])
    return np.stack([x, y], -1)


def make_rib():
    """One rib standing out of the mud on the bend of its angle, its neck and head lying clear at the foot, its end high up."""
    c = rib_curve(9.0, math.radians(202), math.radians(-196), 64)
    # (x: the way it curls over; brought down so its bend is sunk 0.3 m)
    pts = np.stack([c[:, 0], c[:, 1], np.zeros(len(c))], -1)
    pts[:, 1] -= pts[:, 1].min() + 0.02
    low = pts[int(np.argmin(pts[:, 1])), 0]
    pts[:, 0] -= low
    pts[:, 2] = 0.35 * np.clip(pts[:, 1] / pts[:, 1].max(), 0, 1) ** 1.5 - 0.1
    mid = (pts[:, 0].max() + pts[:, 0].min()) * 0.5
    pts[:, 0] -= mid
    cl = Clay(pts.min(0) - 0.9, pts.max(0) + 0.9, 0.05)
    rib(cl, pts, 0.92, solid=10)
    bone("bone_rib", cl, size=1.0, soot=1.1, floor=-0.4, far=2)


def make_ribcage():
    """The chest of something that died on its belly: seven vertebrae overhead, ribs coming down each side into the mud."""
    cl = Clay((-4.2, -0.6, -6.0), (4.2, 7.9, 5.6), 0.06)
    pitch = 1.42
    sy = 4.75
    n = 7
    rng = np.random.default_rng(11)
    for i in range(n):
        z = (3 - i) * pitch   # (i = 0 at the head end, +z)
        sag = -0.055 * (z / pitch) ** 2 + (0.12 if i == 2 else 0)
        c = V(0.05 * math.sin(i * 1.3), sy + sag, z)
        B = basis(V(0.02 * math.sin(i * 2.1), 0.075 * (3 - i) * -1.0, 1))
        vertebra(cl, c, B, s=1.32, spine=1.0 - 0.05 * i, wing=0.95, broken="spine" if i == 4 else "")
        if i == n - 1:
            continue
        for sx in (-1, 1):
            if (i, sx) == (4, 1):   # (gone altogether: a wider way out)
                continue
            L = [7.1, 7.7, 8.0, 7.9, 7.5, 6.9][i]
            cv = rib_curve(L, math.radians(18), math.radians(-128 - 3 * i), 56, neck=0.12)
            broken = (i, sx) in ((2, -1), (5, 1))
            pts = np.stack([sx * (0.50 + cv[:, 0]), c[1] + 0.16 + cv[:, 1], np.full(len(cv), z - 0.62)], -1)
            uu = np.linspace(0, 1, len(pts))
            pts[:, 2] += -0.55 * uu ** 1.4 + 0.12 * (rng.random() - 0.5) * uu * 3
            pts[:, 0] += sx * 0.14 * (rng.random() - 0.5) * uu
            if broken:
                pts = pts[:int(len(pts) * (0.55 if sx < 0 else 0.42))]
            below = pts[:, 1] < -0.55
            if below.any():
                pts = pts[:int(np.argmax(below)) + 1]
            rib(cl, spline(pts[::6], 48), 0.66, broad=(0, 0.12, 1), end="snap" if broken else "cup", solid=7, neck=0.12 if not broken else 0.12 / (0.55 if sx < 0 else 0.42) * 0.9, seed=i * 2 + sx)
    # what broke off, lying where it fell
    c = rib_curve(3.4, math.radians(20), math.radians(-52), 40, angle=0.4)
    pts = np.stack([-3.35 + 0.35 * c[:, 1], np.full(len(c), 0.10), 1.6 - c[:, 0]], -1)
    cl.sweep(pts, np.interp(np.linspace(0, 1, 40), [0, 0.5, 1], [0.31, 0.27, 0.17]), np.interp(np.linspace(0, 1, 40), [0, 1], [0.13, 0.09]), (1, 0.45, 0), k=0.05, pw=2.5, solid=3)
    bone("bone_ribcage", cl, size=0.9, soot=1.0, floor=-0.35, far=2)


def make_spine():
    """A length of backbone rearing out of the mud and curling over, each vertebra a little smaller than the last."""
    n = 15
    line = spline([(-1.9, -0.7, 0), (-2.1, 0.6, 0.0), (-2.05, 2.2, 0.05), (-1.45, 3.9, 0.12), (-0.2, 5.15, 0.2), (1.35, 5.35, 0.28), (2.45, 4.5, 0.34), (2.75, 3.4, 0.36)], 400)
    L = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(line, axis=0), axis=1))])
    # sizes shrink steadily; each stands its own length on from the last
    s = 1.30 * np.power(0.93, np.arange(n))
    gap = 1.085
    at = np.concatenate([[0], np.cumsum((s[1:] + s[:-1]) * 0.5 * gap)])
    at = at * (L[-1] / at[-1]) if at[-1] > L[-1] else at
    cl = Clay((-5.0, -0.7, -1.9), (4.9, 7.9, 2.3), 0.05)
    for i in range(n):
        c = np.array([np.interp(at[i], L, line[:, k]) for k in range(3)])
        d = np.array([np.interp(min(at[i] + 0.15, L[-1]), L, line[:, k]) - np.interp(max(at[i] - 0.15, 0), L, line[:, k]) for k in range(3)])
        t = unit(d)
        out = unit(V(-t[1], t[0], 0))   # (the spines on the outside of the curl)
        tw = 0.05 * math.sin(i * 1.7)
        B = basis(-t, out)
        B = B @ rot_z(tw)
        vertebra(cl, c, B, s=s[i], spine=1.0 if i < 11 else 0.8, wing=0.85, broken={3: "spine", 6: "wing1", 9: "wing-1"}.get(i, ""))
    # one that fell off the end, on its side
    vertebra(cl, V(3.35, 0.24, 0.75), basis(V(0.5, 0.12, 0.8), V(-0.75, 0.62, 0.3)), s=0.55, spine=0.9, wing=0.8)
    bone("bone_spine", cl, size=0.8, soot=1.2, floor=-0.4, far=2)


# The horned demon skull (no lower jaw), in metres at scale 1: 3 m wide, its teeth on the ground, hollow, broken open at
# the back so you can crawl in and look out of its eyes. Not a man's: a long heavy muzzle, a brow that comes down in the middle,
# slanted sockets, tusks, ridged horns sweeping out, up and in.
def skull_into(cl, M, T, s=1.0, hollow=True, horns=True, solid=False):
    M, T = np.asarray(M, dtype=np.float64), np.asarray(T, dtype=np.float64)

    def P(x, y, z):
        return T + M @ (V(x, y, z) * s)

    def E(c, r, B=np.eye(3), k=0.12, mat=0.0, cutit=False, pw=2.0):
        cl.egg(P(*c), V(*r) * s, M @ B, k=k * s, mat=mat, cutit=cutit, pw=pw)

    def S(pts, wa, wb, wide=(0, 1, 0), k=0.12, mat=0.0, cutit=False, pw=2.0, ribs=None):
        cl.sweep([P(*p) for p in pts], np.asarray(wa) * s, np.asarray(wb) * s, M @ V(*wide), k=k * s, mat=mat, cutit=cutit, pw=pw, ribs=ribs)

    # the braincase, its crest, the bulge behind the ear
    E((0, 1.95, -0.85), (1.32, 1.12, 1.55), pw=2.3)
    E((0, 1.15, -1.0), (1.18, 1.1, 1.25), k=0.3, pw=2.4)
    S([(0, 3.02, 0.25), (0, 3.13, -0.7), (0, 2.9, -1.7), (0, 2.3, -2.3)], [0.16, 0.17, 0.15, 0.1], [0.12, 0.12, 0.11, 0.09], k=0.35)
    # the forehead down into the bridge of the nose, the muzzle
    S([(0, 2.55, 0.35), (0, 2.1, 0.85), (0, 1.72, 1.35), (0, 1.42, 1.95), (0, 1.22, 2.3)], [0.55, 0.42, 0.33, 0.28, 0.2], [0.85, 0.52, 0.36, 0.33, 0.27], (0, 0.6, 1), k=0.35)
    S([(0, 1.0, 0.6), (0, 0.9, 1.3), (0, 0.82, 1.95), (0, 0.78, 2.3)], [0.62, 0.55, 0.46, 0.34], [0.98, 0.84, 0.66, 0.5], k=0.3, pw=2.6)
    for x in (-1, 1):
        # the brow: heavy, low in the middle and rising outward
        S([(x * 0.02, 1.98, 0.95), (x * 0.45, 2.17, 0.98), (x * 0.92, 2.42, 0.66), (x * 1.22, 2.44, 0.2), (x * 1.18, 2.3, -0.3)], [0.10, 0.23, 0.24, 0.18, 0.08], [0.22, 0.31, 0.30, 0.22, 0.12], k=0.42)
        # the cheekbone: from the muzzle, under the eye, back to the ear, standing clear of the skull
        S([(x * 0.45, 1.02, 1.62), (x * 0.78, 1.12, 1.30), (x * 1.10, 1.18, 0.95), (x * 1.42, 1.34, 0.35), (x * 1.50, 1.45, -0.35), (x * 1.32, 1.5, -0.95), (x * 1.05, 1.5, -1.4)], [0.15, 0.27, 0.27, 0.2, 0.17, 0.17, 0.08], [0.12, 0.2, 0.17, 0.13, 0.12, 0.13, 0.07], k=0.32)
        # the pillar between the brow's outer end and the cheekbone
        S([(x * 1.2, 2.35, 0.55), (x * 1.3, 1.85, 0.58), (x * 1.22, 1.3, 0.72)], [0.2, 0.13, 0.17], [0.16, 0.12, 0.15], (0, 0, 1), k=0.18)
        # the temple's hollow behind that pillar
        E((x * 1.5, 1.98, -0.12), (0.34, 0.42, 0.5), rot_y(-x * 0.2), k=0.16, cutit=True)
        # the sockets, slanted
        E((x * 0.66, 1.72, 1.1), (0.40, 0.31, 0.62), rot_y(x * 0.35) @ rot_z(x * 0.36), k=0.07, cutit=True)
        E((x * 0.62, 1.70, 0.62), (0.26, 0.21, 0.6), rot_y(x * 0.25), k=0.05, cutit=True)
        # the nose: two slits running up and in, a spur of bone between
        S([(x * 0.10, 0.98, 2.5), (x * 0.135, 1.16, 2.42), (x * 0.11, 1.42, 2.22), (x * 0.06, 1.6, 1.98)], [0.13, 0.15, 0.12, 0.05], [0.085, 0.105, 0.075, 0.03], (0, 0, 1), k=0.04, cutit=True)
        E((x * 0.13, 1.18, 2.15), (0.11, 0.19, 0.3), k=0.04, cutit=True)
        # the hollow of the cheek beside the muzzle
        E((x * 1.0, 0.72, 1.45), (0.24, 0.3, 0.55), rot_y(-x * 0.2), k=0.2, cutit=True)
        # the gum's bony ridge and the teeth in it: cutters in front, a tusk, then the grinders
        arc = [(0.13, 2.36), (0.36, 2.27), (0.62, 2.0), (0.80, 1.62), (0.90, 1.25), (0.94, 0.88), (0.94, 0.5)]
        S([(x * a, 0.50, z - 0.05) for a, z in arc], [0.19] * 7, [0.14] * 7, k=0.16)
        teeth = [(0.14, 2.40, 0.105, 0.40, 0), (0.37, 2.31, 0.11, 0.42, 0), (0.62, 2.07, 0.175, 0.80, 1), (0.79, 1.70, 0.13, 0.36, 2), (0.885, 1.36, 0.145, 0.34, 2), (0.935, 1.02, 0.15, 0.32, 2), (0.945, 0.68, 0.15, 0.30, 2)]
        for j, (tx, tz, r, h, kind) in enumerate(teeth):
            if (x, j) in ((1, 3), (-1, 5), (-1, 1)):   # (knocked out: an empty socket)
                E((x * tx, 0.33, tz), (r * 0.7, 0.16, r * 0.7), k=0.03, cutit=True)
                continue
            y0 = 0.42
            if kind == 1:   # a tusk, curving out and back
                pts = [(x * tx, y0 + 0.1, tz), (x * (tx + 0.05), y0 - 0.15, tz + 0.07), (x * (tx + 0.10), y0 - 0.42, tz + 0.06), (x * (tx + 0.10), y0 - 0.66, tz - 0.03)]
                S(pts, [r, r * 0.92, r * 0.62, r * 0.12], [r * 0.85, r * 0.8, r * 0.52, r * 0.1], (0, 0, 1), k=0.02, mat=2.0)
            elif kind == 0:
                S([(x * tx, y0 + 0.08, tz), (x * tx, y0 - 0.12, tz + 0.04), (x * tx, y0 - h + 0.08, tz + 0.03)], [r * 0.85, r * 1.05, r * 0.8], [r * 0.8, r * 0.7, r * 0.25], (1, 0, 0), k=0.02, mat=2.0, pw=2.8)
            else:
                S([(x * tx, y0 + 0.08, tz), (x * tx, y0 - 0.12, tz), (x * tx, y0 - h + 0.06, tz)], [r * 0.9, r * 1.08, r * 0.86], [r * 0.85, r * 1.0, r * 0.75], (0, 0, 1), k=0.02, mat=2.0, pw=3.0)
        if horns:
            hp = spline([(x * 0.86, 2.62, 0.02), (x * 1.38, 2.98, -0.12), (x * 2.05, 3.22, -0.42), (x * 2.62, 3.62, -0.72), (x * 2.9, 4.22, -0.78), (x * 2.78, 4.86, -0.52), (x * 2.42, 5.32, -0.12)], 60)
            u = np.linspace(0, 1, 60)
            r = 0.43 * np.power(1 - u, 0.72) + 0.022

            def ribs(at, s=s):
                w = np.mod(at / (0.215 * s), 1.0)
                fade = np.clip(1 - at / (4.6 * s), 0, 1)
                return 1 + (0.085 * (1 - np.abs(2 * w - 1) ** 1.5) - 0.04) * fade ** 0.5

            # the boss of bone it grows from, then the horn
            S([(x * 0.7, 2.5, 0.05), (x * 1.12, 2.80, -0.03)], [0.5, 0.50], [0.5, 0.46], (0, 0, 1), k=0.22)
            cl.sweep([P(*p) for p in hp], r * 1.0 * s, r * 0.86 * s, M @ V(0, 0, 1), k=0.03 * s, mat=1.0, ribs=ribs, pw=2.3)
    if hollow:
        E((0, 1.42, -0.72), (1.02, 1.3, 1.28), k=0.08, cutit=True, pw=2.4)
        E((0, 0.45, -0.55), (0.80, 1.0, 1.35), k=0.08, cutit=True, pw=2.6)
        # the back of it broken in: a ragged way in at the ground
        E((0.22, 0.75, -2.35), (0.72, 0.98, 0.9), rot_z(0.12), k=0.05, cutit=True)
        E((-0.35, 1.45, -2.4), (0.4, 0.42, 0.7), rot_z(0.7), k=0.04, cutit=True)
        E((0.75, 1.75, -2.1), (0.2, 0.45, 0.6), rot_z(-0.5), k=0.03, cutit=True)
    # cracks running from the break, and one down the brow
    S([(-0.45, 1.95, -2.35), (-0.62, 2.45, -2.0), (-0.48, 2.85, -1.45), (-0.62, 3.0, -0.9)], [0.05, 0.04, 0.032, 0.01], [0.13, 0.12, 0.09, 0.04], (1, 0, 0), k=0.03, cutit=True)
    S([(0.42, 2.12, 1.45), (0.36, 2.45, 1.0), (0.48, 2.78, 0.6), (0.4, 2.98, 0.2)], [0.03, 0.038, 0.03, 0.01], [0.12, 0.12, 0.09, 0.04], (1, 0, 0), k=0.03, cutit=True)


def make_skull():
    s = 1.12
    cl = Clay((-3.9, -0.5, -3.3), (3.9, 6.4, 3.3), 0.038)
    M, T = rot_x(-0.07) @ rot_z(0.035), V(0, 0.02, 0.0)
    skull_into(cl, M, T, s)

    # what you see from inside it (Dec 23)
    def P(x, y, z):
        return T + M @ (V(x, y, z) * s)

    def E(c, r, B=np.eye(3), k=0.05, cutit=False, pw=2.0):
        cl.egg(P(*c), V(*r) * s, M @ B, k=k * s, cutit=cutit, pw=pw)

    def S(pts, wa, wb, wide=(0, 1, 0), k=0.05, cutit=False, pw=2.0):
        cl.sweep([P(*p) for p in pts], np.asarray(wa) * s, np.asarray(wb) * s, M @ V(*wide), k=k * s, cutit=cutit, pw=pw)

    for x in (-1, 1):
        # the back end of the row of teeth: it was a ball. A joint now: two knuckles, a groove between, a waist behind them,
        # and a buttress running up from it into the wall
        E((x * 0.89, 0.44, 0.37), (0.115, 0.135, 0.13), k=0.05)
        E((x * 1.03, 0.52, 0.40), (0.085, 0.12, 0.115), k=0.05)
        S([(x * 0.985, 0.70, 0.40), (x * 0.965, 0.55, 0.27), (x * 0.95, 0.38, 0.27), (x * 0.95, 0.30, 0.42)], [0.030, 0.036, 0.034, 0.02], [0.05, 0.06, 0.055, 0.03], (1, 0, 0), k=0.035, cutit=True)
        S([(x * 0.80, 0.36, 0.60), (x * 0.94, 0.33, 0.60), (x * 1.08, 0.42, 0.60)], [0.05, 0.05, 0.04], [0.045, 0.04, 0.03], (0, 0, 1), k=0.06, cutit=True)
        S([(x * 0.95, 0.60, 0.50), (x * 0.97, 0.84, 0.56), (x * 0.99, 1.08, 0.63)], [0.085, 0.06, 0.03], [0.085, 0.06, 0.03], (0, 0, 1), k=0.10)
        # the socket's rim, seen from behind: a lip of bone round the hole
        ring = [(x * (0.62 + math.cos(a) * 0.318), 1.70 + math.sin(a) * 0.268, 0.44 - 0.12 * math.cos(a) - 0.13 * math.sin(a)) for a in np.linspace(0, 2 * math.pi, 33)]
        S(ring, [0.05] * 33, [0.05] * 33, (0, 0, 1), k=0.09)
        E((x * 0.62, 1.70, 0.62), (0.262, 0.212, 0.6), rot_y(x * 0.25), k=0.05, cutit=True)
        # little holes where the nerves ran, and the groove that leads to one
        for hx, hy, hz, r in [(0.30, 1.36, 0.62, 0.050), (0.43, 1.25, 0.62, 0.034), (0.22, 2.05, 0.46, 0.036)]:
            E((x * hx, hy, hz), (r, r * 1.25, 0.13), k=0.025, cutit=True)
        S([(x * 0.30, 1.32, 0.605), (x * 0.36, 1.05, 0.598), (x * 0.52, 0.82, 0.61)], [0.036, 0.034, 0.01], [0.034, 0.032, 0.01], (1, 0, 0), k=0.03, cutit=True)
        # shallow troughs the blood vessels left, forking up the inside of the side wall
        S([(x * 0.985, 1.14, -0.25), (x * 0.99, 1.35, -0.32), (x * 0.98, 1.78, -0.42), (x * 0.86, 2.24, -0.55)], [0.042, 0.040, 0.034, 0.008], [0.042, 0.040, 0.034, 0.008], (0, 0, 1), k=0.03, cutit=True)
        S([(x * 0.99, 1.35, -0.32), (x * 1.0, 1.64, -0.75), (x * 0.95, 1.98, -1.10)], [0.036, 0.032, 0.008], [0.036, 0.032, 0.008], (0, 0, 1), k=0.03, cutit=True)
        S([(x * 0.98, 1.62, -0.38), (x * 0.90, 1.98, -0.14), (x * 0.74, 2.20, -0.02)], [0.032, 0.030, 0.008], [0.032, 0.030, 0.008], (0, 0, 1), k=0.03, cutit=True)
    bone("bone_skull", cl, size=1.0, soot=0.9, floor=-0.3, extra={"trimesh": True}, smooth=1.03)   # (as far as on the coarser grid it had: what you bump into was made from that one)


# A great long bone, a thigh: the round head on its neck, the big knob beside it, a bowed shaft with a ridge down its
# back, two rolling knuckles at the knee with the notch between.
def femur(cl, a, b, up, r, solid=True, snapped=False):
    a, b = np.asarray(a, dtype=np.float64), np.asarray(b, dtype=np.float64)
    L = np.linalg.norm(b - a)
    B = basis(b - a, up)
    X, Y, Z = B[:, 0], B[:, 1], B[:, 2]

    def P(x, y, z):
        return a + X * x + Y * y + Z * z

    u = np.linspace(0, 1, 14)
    end = 0.62 if snapped else 1.0
    pts = [P(0, 0.35 * r * math.sin(math.pi * t), L * t * end) for t in u]
    cl.sweep(pts, np.interp(u, [0, 0.12, 0.45, 0.8, 1], [1.35, 1.05, 0.86, 1.05, 1.5 if not snapped else 0.95]) * r, np.interp(u, [0, 0.12, 0.45, 0.8, 1], [1.1, 1.0, 0.86, 0.95, 1.15 if not snapped else 0.9]) * r, X, k=0.4 * r, solid=2 if solid else 0)
    cl.sweep([P(0, -0.8 * r, L * 0.2), P(0, -0.6 * r, L * 0.5 * end), P(0, -0.8 * r, L * 0.75 * end)], [0.3 * r] * 3, [0.35 * r] * 3, X, k=0.3 * r)
    cl.sweep([P(0.3 * r, 0, 0.35 * r), P(1.5 * r, 0.15 * r, -0.55 * r)], [0.95 * r, 0.78 * r], [0.8 * r, 0.7 * r], Y, k=0.5 * r)
    cl.egg(P(2.15 * r, 0.25 * r, -1.0 * r), V(1.22, 1.22, 1.22) * r, B, k=0.18 * r, solid=solid)
    cl.egg(P(-1.05 * r, 0.0, -0.45 * r), V(0.85, 0.95, 1.15) * r, B, k=0.45 * r)
    cl.egg(P(0.35 * r, -0.9 * r, 1.4 * r), V(0.5, 0.5, 0.7) * r, B, k=0.35 * r)
    if snapped:
        e = P(0, 0.2 * r, L * end)
        cl.egg(e + X * 0.5 * r, V(0.8, 1.6, 1.0) * r, B @ rot_y(0.7), k=0.05 * r, cutit=True)
        cl.egg(e - X * 0.5 * r + Z * 0.3 * r, V(0.7, 1.6, 0.8) * r, B @ rot_y(-0.5), k=0.05 * r, cutit=True)
    else:
        for x in (-1, 1):
            cl.egg(P(x * 0.95 * r, -0.35 * r, L), V(0.82, 1.35, 1.2) * r, B, k=0.3 * r, solid=solid)
        cl.egg(P(0, 1.35 * r, L + 0.3 * r), V(0.42, 0.7, 1.3) * r, B, k=0.3 * r, cutit=True)
        cl.egg(P(0, -1.6 * r, L + 0.2 * r), V(0.45, 0.9, 1.2) * r, B, k=0.3 * r, cutit=True)


HEAP_R, HEAP_H = 2.35, 1.25


def make_heap():
    """A heap of great bones: a mound of ash and splinters packed solid, thighs, ribs and vertebrae lying every way over it,
    ribs standing out of it, a smaller horned skull on the top."""
    cl = Clay((-3.9, -0.5, -3.9), (3.9, 4.1, 3.9), 0.045)
    rng = np.random.default_rng(8)

    def top(r):
        return HEAP_H * (1 - np.clip(r / HEAP_R, 0, 1) ** 1.7)

    s, (X, Y, Z) = cl.all()
    lump = (noise3(X * 1.6, Y * 1.6, Z * 1.6) - 0.5) * 0.3 + (noise3(X * 5, Y * 5, Z * 5) - 0.5) * 0.13
    cl.add((Y - top(np.hypot(X, Z)) + 0.10 - lump + 1.2 * np.maximum(np.hypot(X, Z) - HEAP_R, 0)) * 0.75, [X, Z, Y, np.full(X.shape, 3.0)], s)
    # layers of long bones from the foot up, each lying on the mound's slope
    for i, (rad, n, spin) in enumerate([(2.15, 9, 0.2), (1.62, 8, 0.75), (1.05, 6, 0.1), (0.5, 4, 0.5)]):
        for j in range(n):
            a = (j + 0.5 * i) * 2 * math.pi / n + 0.35 * (rng.random() - 0.5)
            rr = rad * (0.92 + 0.16 * rng.random())
            d = V(math.cos(a), 0, math.sin(a))
            slope = (top(rr + 0.1) - top(rr - 0.1)) / 0.2
            down = unit(d + V(0, slope, 0))
            up = unit(V(0, 1, 0) - d * slope)
            t = np.cross(up, down)
            turn = (rng.random() - 0.5) * 2 * (0.6 + spin)
            w = unit(t * math.cos(turn) + down * math.sin(turn))
            r = 0.115 + 0.045 * rng.random()
            L = 1.25 + 0.75 * rng.random()
            c = d * rr + V(0, top(rr), 0) + up * r * (0.55 + 0.9 * rng.random())
            if rng.random() < 0.3 and i < 3:   # (a loose rib lying among them)
                cv = rib_curve(L * 1.35, 0.0, math.radians(-85), 40)
                cv -= cv.mean(0)
                side = np.cross(up, w)
                rib(cl, c + np.outer(cv[:, 0], w) + np.outer(cv[:, 1], side), 0.33, broad=up, solid=0)
            else:
                femur(cl, c - w * L / 2, c + w * L / 2, up, r, snapped=rng.random() < 0.25, solid=False)
    # ribs standing out of it, curling in over the top
    for a, r0, L, w in [(0.35, 1.85, 3.2, 0.40), (3.0, 1.75, 3.5, 0.42), (3.65, 1.9, 2.4, 0.34), (5.1, 1.8, 2.7, 0.36)]:
        d = V(math.cos(a), 0, math.sin(a))
        cv = rib_curve(L, math.radians(38), math.radians(100), 48, angle=0.3)
        pts = d * r0 + np.outer(cv[:, 0], d) + np.outer(cv[:, 1], V(0, 1, 0)) + V(0, top(r0) - 0.35, 0)
        rib(cl, pts, w, broad=V(-d[2], 0, d[0]), solid=5)
    for a, rr, sz, tip in [(0.15, 2.35, 0.62, 0.5), (1.6, 2.2, 0.66, -0.4), (2.2, 1.35, 0.52, 0.9), (3.9, 2.3, 0.6, 0.2), (5.5, 2.3, 0.7, -0.6), (5.9, 1.3, 0.5, 0.4)]:
        d = V(math.cos(a), 0, math.sin(a))
        vertebra(cl, d * rr + V(0, float(top(rr)) + 0.42 * sz, 0), basis(V(-d[2], tip * 0.4, d[0]), unit(d * 0.8 + V(0, 0.75, 0))), s=sz, spine=0.8, wing=0.75, solid=False)
    at = V(0.05, HEAP_H + 0.02, 0.1)
    skull_into(cl, rot_y(0.35) @ rot_x(0.20) @ rot_z(-0.13), at, 0.44, hollow=False)
    cl.hulls.append([list(at + rot_y(0.35) @ V(x, y, z)) for x in (-0.55, 0.55) for y in (-0.1, 1.3) for z in (-1.0, 0.95)])
    # what you bump into and climb: the mound, bones and all
    ring = np.arange(10) * math.pi / 5
    cl.hulls.append([[2.5 * math.cos(a), y, 2.5 * math.sin(a)] for a in ring for y in (0.0, 0.25)] + [[1.75 * math.cos(a), 0.85, 1.75 * math.sin(a)] for a in ring] + [[0.95 * math.cos(a), HEAP_H + 0.18, 0.95 * math.sin(a)] for a in ring])
    bone("bone_heap", cl, size=0.6, soot=0.45, floor=-0.2)


# ---------------------------------------------------------------- burnt wood

CHAR = V(0.215, 0.19, 0.182)     # burnt black bark, lit
CHAR_DEEP = V(0.075, 0.06, 0.057)
ASHY = V(0.50, 0.475, 0.45)      # ash lying on what faces up
HEART = V(0.205, 0.155, 0.128)    # the wood inside, scorched brown


# Slabs of burnt bark round a trunk, N round and `tall` metres high each: [how far each stands out 0..1, how near the
# crack beside it 0..1 (1 in it)]. th: radians round; y: metres up.
def bark(th, y, N, tall, seed=0.0, warp=0.35):
    u = th / (2 * math.pi) * N
    v = y / tall
    u = u + (noise3(np.cos(th) * 2 + 5, y * 0.5, np.sin(th) * 2 + seed) - 0.5) * warp * 2
    v = v + (noise3(np.cos(th) * 5, y * 0.4 + 3, np.sin(th) * 5 + seed) - 0.5) * warp
    iu, iv = np.floor(u), np.floor(v)
    f1 = np.full(u.shape, 9.0)
    f2 = np.full(u.shape, 9.0)
    who = np.zeros(u.shape)
    sd = np.full(u.shape, float(seed))
    for a in (-1, 0, 1):
        for b in (-1, 0, 1):
            cu, cv = iu + a, iv + b
            w = np.mod(cu, N)
            ju, jv = _h(w, cv, sd) * 0.7 + 0.15, _h(w, cv, sd + 7) * 0.8 + 0.1
            # (slabs: measured as a box, so they come out squarish and tall)
            d = np.maximum(np.abs(cu + ju - u), np.abs(cv + jv - v)) * 0.75 + np.hypot(cu + ju - u, cv + jv - v) * 0.25
            r = _h(w, cv, sd + 13)
            n = d < f1
            f2 = np.where(n, f1, np.minimum(f2, d))
            who = np.where(n, r, who)
            f1 = np.where(n, d, f1)
    return who, 1 - step01(0.02, 0.2, f2 - f1)


def wood(name, clay, trunk, soot=0.5, floor=-0.3, extra=None, heart=None, ash=0.75, far=0):
    """skins and colours burnt wood. trunk: its middle line [x, y, z]; heart(p) 0..1: where bare inner wood shows"""
    if far:
        wood(name + "_far", clay.coarser(far), trunk, soot, floor, None, heart, ash)
    v, nrm, f, at = skin(clay, floor, 0.0, 400 if clay.h < 0.11 else 20)
    q = np.stack([map_coordinates(clay.Q[..., c], np.round(v).T, order=0, mode="nearest") for c in range(4)], -1)
    q[:, 3] = map_coordinates(clay.Q[..., 3], v.T, order=1, mode="nearest")
    o = openness(v, nrm, at, clay.h, [(0.12, 0.8), (0.3, 1.0), (0.7, 1.0), (1.5, 0.7)])
    p = clay.lo + v * clay.h
    big = noise3(p[:, 0] * 0.8 + 3, p[:, 1] * 0.5, p[:, 2] * 0.8)
    mid = noise3(p[:, 0] * 3, p[:, 1] * 1.2 + 9, p[:, 2] * 3)
    c = CHAR_DEEP + (CHAR - CHAR_DEEP) * step01(0.12, 0.8, o)[:, None]
    c = c * (0.78 + 0.44 * big)[:, None]
    if heart is not None:
        hh = heart(p)
        c = c + (HEART * (0.35 + 0.75 * o)[:, None] * (0.8 + 0.4 * mid)[:, None] - c) * hh[:, None]
    # ash settled on what faces up, in drifts
    up = step01(0.45, 0.85, nrm[:, 1] + (mid - 0.5) * 0.3) * step01(0.25, 0.6, o) * ash
    c = c + (ASHY - c) * (up * (0.55 + 0.45 * big))[:, None]
    save(name, clay, v, nrm, f, np.concatenate([c, o[:, None]], 1), q, extra)


# A crack with fire in it, down a trunk: a groove along pts (on the surface), `w` half as wide, going `deep` m in; marks
# how deep in it each spot is (UV2.y) for the shader to light. clear: how far each spot of the clay is from an opening; the
# groove stops 0.2 m short of it (one beside the low way in had come out the other side: you saw daylight through its fire).
def fissure(cl, pts, w, deep, inward, broken=0.0, seed=3.0, clear=None):
    pts = np.asarray(pts, dtype=np.float64)
    n = len(pts)
    u = np.linspace(0, 1, n)
    ww = w * np.sin(np.clip(u * 1.04 + 0.02, 0, 1) * math.pi) ** 0.55 * (0.75 + 0.5 * noise1(u * 7, 3.0))
    if broken:   # (pinched shut here and there)
        ww = ww * step01(broken - 0.12, broken + 0.12, noise1(u * n * 0.42 + seed, seed))
    inw = np.asarray(inward, dtype=np.float64)
    m = deep + 0.4
    s, (X, Y, Z) = cl._box(pts.min(0) - m, pts.max(0) + m)
    P = np.stack([X, Y, Z], -1)
    best = np.full(X.shape, BIG)
    glow = np.zeros(X.shape)
    for i in range(n - 1):
        a, b = pts[i], pts[i + 1]
        L2 = ((b - a) ** 2).sum()
        t = np.clip(((P - a) @ (b - a)) / L2, 0, 1)
        c = P - a - t[..., None] * (b - a)
        nd = inw[i]
        dep = c @ nd                       # metres in from the surface line
        rest = np.linalg.norm(c - dep[..., None] * nd, axis=-1)
        half = (ww[i] * (1 - t) + ww[i + 1] * t) * np.clip(1.15 - np.maximum(dep, 0) / deep, 0.0, 1.0) ** 0.8
        d = np.maximum(rest - half, -dep - 0.5)
        near = d < best
        best = np.where(near, d, best)
        g = np.clip(0.5 + dep / deep * 1.1, 0, 1) * np.clip(1.6 - rest / np.maximum(half + 0.10, 1e-3), 0, 1)
        glow = np.maximum(glow, np.where(ww[i] > 0.015, g, 0))
    if clear is not None:
        best = np.maximum(best, 0.2 - clear[s])
    cl.cut(best, s, 0.05)
    cl.Q[(*s, 3)] = np.maximum(cl.Q[(*s, 3)], glow)


def round_wood(cl, line, r, k=0.15, ridges=6, rough=0.12, solid=0, seed=0.0, sink=None):
    """a root or limb: a tapering, crooked, ridged bar along `line` (n x 3), radius r at each point"""
    line = np.asarray(line, dtype=np.float64)
    r = np.broadcast_to(np.asarray(r, dtype=np.float64), len(line))
    m = r.max() * 1.3 + max(k, cl.h * 3) + 0.05
    s, (X, Y, Z) = cl._box(line.min(0) - m, line.max(0) + m)
    if min(X.shape) == 0:
        return
    P = np.stack([X, Y, Z], -1)
    best = np.full(X.shape, BIG)
    ca, sa, qs = np.zeros(X.shape), np.zeros(X.shape), np.zeros(X.shape)
    at = 0.0
    side = V(0.3, 1, 0.2)
    for i in range(len(line) - 1):
        a, b = line[i], line[i + 1]
        L = np.linalg.norm(b - a)
        t = (b - a) / L
        side = unit(side - t * (side @ t))
        nn = np.cross(t, side)
        u = np.clip(((P - a) @ t) / L, 0, 1)
        c = P - a - (u * L)[..., None] * t
        x, y = c @ side, c @ nn
        an = np.arctan2(y, x)
        rr = r[i] * (1 - u) + r[i + 1] * u
        wob = noise3(np.cos(an) * 1.6 + 7, np.sin(an) * 1.6 + seed, (at + u * L) * 0.7) - 0.5
        rd = rr * (1 + rough * np.cos(an * ridges + wob * 5 + (at + u * L) * 0.6) + rough * 2.4 * wob)
        d = np.linalg.norm(c, axis=-1) - rd
        near = d < best
        best = np.where(near, d, best)
        ca, sa, qs = np.where(near, np.cos(an), ca), np.where(near, np.sin(an), sa), np.where(near, at + u * L, qs)
        at += L
    cl.add(best, [ca * 0.5, sa * 0.5, qs, None], s, k)   # (half as long: a limb, few slabs round it)
    n = len(line)
    for g in range(solid):
        i0, i1 = round(g * (n - 1) / solid), round((g + 1) * (n - 1) / solid)
        hull = []
        for i in {i0, (i0 + i1) // 2, i1}:
            B = basis(line[min(i + 1, n - 1)] - line[max(i - 1, 0)], (0.31, 0.9, 0.29))
            for an in range(7):
                hull.append(line[i] + (B[:, 0] * math.cos(an * 0.8976) + B[:, 1] * math.sin(an * 0.8976)) * r[i] * 0.95)
        cl.hulls.append(hull)


# The great stump's own measures (metres). Its door is toward +z; the way out at the back is low; a broken-out hole over
# the steps opens onto what is left of a limb.
ST_H = 13.2          # about how high its tallest splinters stand
ST_FLOOR = 0.17      # what you stand on inside
DOOR_W, DOOR_H = 2.5, 4.9       # the split at the front: its width at the ground, where it closes
BACK_A = math.radians(-118)     # the low way in: its direction from the middle (0 = +x, 90 = +z)
BACK_W, BACK_H = 2.1, 2.85       # (headroom to step up over the sill)
LEDGE_Y = 3.7        # the ledge at the top of the broken steps
LEDGE_A = math.radians(28)
STEPS, STEPS_FROM, STEPS_TO = 9, 268, 362      # how many steps, and round from where to where (degrees: from just past the
# low way in to the ledge's near edge. Any further and you'd climb into the ledge's underside)


def st_out(y):
    y = np.maximum(y, 0)
    return 2.75 + 1.75 * np.exp(-y / 1.35) + 2.35 * np.power(np.clip(1 - y / 14.5, 0, 1), 1.25)


def st_in(y):
    y = np.maximum(y, 0)
    return 3.42 - 0.9 * step01(1.5, 8.0, y) + 0.12 * step01(9, 12, y)


def make_stump():
    cl = Clay((-10.6, -0.55, -10.6), (10.6, 14.6, 10.6), 0.105)
    s, (X, Y, Z) = cl.all()
    th = np.arctan2(Z, X)
    rad = np.hypot(X, Z)
    cs, sn = np.cos(th), np.sin(th)
    # its roots swell out of the foot as buttresses
    roots = [(12, 10.0), (58, 9.4), (122, 9.7), (160, 10.2), (203, 9.2), (268, 10.1), (318, 9.6)]
    R = st_out(Y)
    for a, _ in roots:
        dl = np.angle(np.exp(1j * (th - math.radians(a))))
        R = R + 0.95 * np.exp(-(dl / 0.2) ** 2) * np.exp(-np.maximum(Y, 0) / 1.5)
        R = R + 0.3 * np.exp(-(dl / 0.13) ** 2) * np.exp(-np.maximum(Y - 1, 0) / 4.0)
    who, crack = bark(th, Y, 30, 2.1, 1.0)
    who2, crack2 = bark(th, Y, 58, 1.0, 4.0, 0.5)
    lump = noise3(cs * 2.2 + 4, Y * 0.35, sn * 2.2) - 0.5
    R = R + (who - 0.35) * 0.42 * (1 - 0.25 * step01(9, 12, Y)) + (who2 - 0.5) * 0.13 - crack * 0.17 - crack2 * 0.05 + lump * 0.5
    d = (rad - R) * 0.82
    # the broken crown: splinters, each its own height, in two rings, tall at the back left and broken low at the front right
    def crown(N, seed, reach):
        u = (th / (2 * math.pi)) * N + (noise3(cs * 3, sn * 3, np.full(th.shape, seed)) - 0.5) * 0.9
        i = np.mod(np.floor(u), N)
        f = u - np.floor(u)
        h1 = _h(i, np.full(i.shape, seed), np.full(i.shape, 1.0))
        lean = 0.2 + 0.6 * _h(i, np.full(i.shape, seed), np.full(i.shape, 2.0))
        tri = np.where(f < lean, f / lean, (1 - f) / (1 - lean))
        return (0.25 + 0.75 * h1 ** 1.4) * reach * np.power(tri, 0.8) + (h1 - 0.5) * 1.3
    base = 9.5 + 1.1 * np.cos(th - math.radians(-125)) + 0.7 * np.cos(2 * (th - math.radians(150))) - 2.1 * np.exp(-(np.angle(np.exp(1j * (th - math.radians(40)))) / 0.55) ** 2)
    ringw = step01(2.75, 3.05, rad + lump * 0.4)
    top = base + crown(15, 5.0, 3.9) * (1 - ringw) + (crown(21, 8.0, 3.2) - 0.8) * ringw
    d = np.maximum(d, (Y - top) * 0.45)
    inner = (rad - (st_in(Y) + 0.16 * np.cos(th * 11 + lump * 6) + 0.22 * (noise3(cs * 4, Y * 0.6 + 20, sn * 4) - 0.5) * 2)) * 0.85
    cav = np.maximum(inner, ST_FLOOR + 0.05 * (noise3(X * 1.5, Y * 0, Z * 1.5) - 0.5) - Y)
    d = np.maximum(d, -cav)
    # the doors
    zf = np.where(Z > 0, 1.0, -1.0)
    lean = 0.10 * Y + 0.18 * np.sin(Y * 1.3)
    half = DOOR_W * 0.5 * np.power(np.clip(1 - Y / DOOR_H, 0, 1), 0.62) + 0.10 * (noise3(X * 0, Y * 1.7, Z * 0.8) - 0.5) * 2 * (Y < DOOR_H)
    door = np.maximum(np.abs(X - lean) - half, np.maximum(1.0 - Z, ST_FLOOR - 0.02 - Y))
    door = np.maximum(door, Y - DOOR_H + 0.05)
    hh = np.maximum(0.22 - np.abs(d + door), 0) / 0.22
    d = np.maximum(d, -door) + hh ** 3 * 0.22 / 6
    bx = X * math.cos(BACK_A) + Z * math.sin(BACK_A)
    bz = -X * math.sin(BACK_A) + Z * math.cos(BACK_A)
    arch = np.hypot(bz / (BACK_W * 0.5), np.maximum(Y - ST_FLOOR, 0) / (BACK_H - ST_FLOOR) * 1.0)
    back = np.maximum((np.power(np.abs(bz / (BACK_W * 0.5)) ** 2.6 + (np.maximum(Y - ST_FLOOR, 0) / (BACK_H - ST_FLOOR)) ** 2.6, 1 / 2.6) - 1) * 0.8, np.maximum(1.0 - bx, ST_FLOOR - 0.02 - Y))
    hh = np.maximum(0.3 - np.abs(d + back), 0) / 0.3
    d = np.maximum(d, -back) + hh ** 3 * 0.3 / 6
    q = [cs, sn, Y, np.zeros(Y.shape)]
    cl.add(d, q, s)
    # niches in the thick of the wall, at the ground: out of sight from either door
    for a, r0, w, hgt in [(-20, 3.75, 0.85, 1.9), (178, 3.8, 0.9, 1.8), (138, 3.7, 0.75, 1.7)]:
        a = math.radians(a)
        cl.egg((math.cos(a) * r0, 0.62, math.sin(a) * r0), (1.05, hgt - 0.55, w), np.stack([V(math.cos(a), 0, math.sin(a)), V(0, 1, 0), V(-math.sin(a), 0, math.cos(a))], -1), k=0.15, cutit=True, pw=2.6)
    # (their floors, and the whole floor: level again)
    fl = np.maximum(rad - 5.0, Y - ST_FLOOR - 0.04 * (noise3(X * 1.1, Y * 0, Z * 1.1) - 0.5) * 2)
    cl.add(fl, [np.zeros(Y.shape), np.zeros(Y.shape), rad, np.zeros(Y.shape)], s, 0.0)
    # the hole over the ledge
    B = np.stack([V(math.cos(LEDGE_A), 0, math.sin(LEDGE_A)), V(0, 1, 0), V(-math.sin(LEDGE_A), 0, math.cos(LEDGE_A))], -1)
    cl.egg((math.cos(LEDGE_A) * 3.7, LEDGE_Y + 1.12, math.sin(LEDGE_A) * 3.7), (1.9, 1.35, 0.92), B, k=0.12, cutit=True, pw=2.8)
    # broken steps of heartwood up the inside wall, from just past the low way in, round to the ledge (over neither
    # doorway: a step used to cross the low one at head height)
    nst = STEPS - 1
    a0, a1 = math.radians(STEPS_FROM), math.radians(STEPS_TO)
    for i in range(nst + 1):
        a = a0 + (a1 - a0) * i / nst
        y = 0.5 + (LEDGE_Y - 0.38 - 0.5) * i / nst
        ri = float(st_in(np.array(y)))
        c = V(math.cos(a) * (ri - 0.60), y - 0.22, math.sin(a) * (ri - 0.60))   # (well out: the wall leans in over your head)
        B = np.stack([V(math.cos(a), 0, math.sin(a)), V(0, 1, 0), V(-math.sin(a), 0, math.cos(a))], -1)
        r = (1.22, 0.22, 0.44)
        cl.egg(c, r, B, k=0.05, pw=7.0, flat=True)
        # (a knee of wood under each, back to the wall: not the low ones, you hide under these)
        if i > 3 and i % 2:
            cl.egg(c + V(math.cos(a) * 0.83, -0.35, math.sin(a) * 0.83), (0.45, 0.5, 0.25), B, k=0.12, flat=True)
    c = V(math.cos(LEDGE_A) * 2.75, LEDGE_Y - 0.24, math.sin(LEDGE_A) * 2.75)
    cl.egg(c, (1.25, 0.24, 1.0), np.stack([V(math.cos(LEDGE_A), 0, math.sin(LEDGE_A)), V(0, 1, 0), V(-math.sin(LEDGE_A), 0, math.cos(LEDGE_A))], -1), k=0.05, pw=6.0, flat=True)
    # ... and what is left of the limb outside it: a stub you can stand on, broken off
    d2 = V(math.cos(LEDGE_A), 0.0, math.sin(LEDGE_A))
    n2 = V(-d2[2], 0, d2[0])
    round_wood(cl, [d2 * 3.0 + V(0, LEDGE_Y - 1.05, 0), d2 * 3.9 + V(0, LEDGE_Y - 0.78, 0), d2 * 4.6 + V(0, LEDGE_Y - 0.58, 0), d2 * 5.2 + V(0, LEDGE_Y - 0.46, 0.08)], [1.1, 0.92, 0.78, 0.7], k=0.5, ridges=9, rough=0.13)
    # (torn off: the end of it splits into long splinters, with gaps bitten between them)
    for j, (off, hi, L) in enumerate([(-0.55, -0.35, 0.9), (-0.2, -0.75, 1.35), (0.25, -0.45, 1.0), (0.55, -0.8, 1.5), (0.02, -1.05, 0.8), (-0.6, -0.95, 1.1)]):
        o = d2 * 4.5 + n2 * off + V(0, LEDGE_Y + hi, 0)
        cl.sweep([o, o + d2 * 0.7 + n2 * off * 0.1, o + d2 * (0.7 + L) + n2 * off * 0.35 + V(0, 0.12 * (j % 3) - 0.05, 0)], [0.24, 0.2, 0.02], [0.13, 0.11, 0.015], (0, 1, 0), k=0.06)
    for off, hi, r3 in [(-0.38, -0.6, 0.20), (0.05, -0.62, 0.17), (0.42, -0.62, 0.19), (0.3, -1.05, 0.2), (-0.35, -1.12, 0.2)]:
        cl.egg(d2 * 5.6 + n2 * off + V(0, LEDGE_Y + hi, 0), (0.75, r3, r3), np.stack([d2, V(0, 1, 0), n2], -1), k=0.05, cutit=True)
    s2, (X2, Y2, Z2) = cl._box((2.2, LEDGE_Y - 0.3, 0), (8.4, LEDGE_Y + 0.9, 4.4))
    al = X2 * d2[0] + Z2 * d2[2]
    ac = -X2 * d2[2] + Z2 * d2[0]
    cl.cut(np.maximum(np.maximum(LEDGE_Y - 0.02 + 0.05 * (al - 4) - Y2 + 0.05 * (noise3(X2 * 3, Y2 * 0, Z2 * 3) - 0.5), np.abs(ac) - 1.05), np.maximum(3.0 - al, al - 7.4)), s2, 0.06)
    # snapped limbs higher up
    for a, y, L, r, up in [(150, 7.4, 2.6, 0.5, 0.75), (-60, 8.3, 2.0, 0.42, 0.9), (-150, 6.2, 1.9, 0.46, 0.5), (75, 7.0, 1.3, 0.36, 0.7)]:
        a = math.radians(a)
        o = V(math.cos(a), 0, math.sin(a))
        rr = float(st_out(np.array(y)))
        line = [o * (rr - 0.6) + V(0, y - 0.3, 0), o * (rr + L * 0.35) + V(0, y + 0.05, 0), o * (rr + L * 0.72) + V(0.1, y + up * L * 0.4, 0), o * (rr + L) + V(0.15, y + up * L * 0.8, 0.1)]
        round_wood(cl, spline(line, 9), np.linspace(r * 1.35, r * 0.55, 9), k=0.35, ridges=5, rough=0.1, seed=a)
        e = np.array(line[-1])
        cl.egg(e + V(0.1, 0.12, 0), (0.3, 0.45, 0.3), rot_z(0.6), k=0.03, cutit=True)
        # a splinter left standing on its broken end
        cl.sweep([e - o * 0.2, e + o * 0.45 + V(0, 0.55, 0)], [0.13, 0.015], [0.09, 0.012], (0, 1, 0), k=0.05)
    # the roots, spreading over the rock, sinking, one arched clear of it
    for i, (a, reach) in enumerate(roots):
        a = math.radians(a)
        pts, rs = [], []
        for u in np.linspace(0, 1, 15):
            r = 4.3 + (reach - 4.3) * u
            an = a + 0.16 * math.sin(u * 5.2 + i * 1.9) * u + 0.10 * math.sin(i * 3.7) * u
            rr = 0.88 * (1 - u) ** 0.8 + 0.13
            y = 1.45 * (1 - u) ** 2.6 + rr * 0.28 - 0.05
            if i == 3:
                y += 1.05 * math.exp(-((u - 0.52) / 0.2) ** 2)
            pts.append(V(math.cos(an) * r, y, math.sin(an) * r))
            rs.append(rr)
        round_wood(cl, pts, rs, k=0.55, ridges=4, rough=0.10, seed=i * 1.3)
        # a fork
        j = 7 + i % 3
        an = a + (0.42 if i % 2 else -0.42)
        q0 = pts[j]
        fk = [q0, q0 + V(math.cos(an), -0.1, math.sin(an)) * 0.9, q0 + V(math.cos(an) * 1.9, -q0[1] + 0.02, math.sin(an) * 1.9)]
        round_wood(cl, spline(fk, 7), np.linspace(rs[j] * 0.75, 0.09, 7), k=0.25, ridges=4, seed=i)
    # fire deep in the cracks: long wandering splits down the outside, a few inside
    clear = np.minimum(np.minimum(back, door), np.maximum(rad - st_in(Y), 0.0))
    rng = np.random.default_rng(3)
    for a, y0, y1, w in [(40, 0.5, 2.5, 0.17), (104, 5.2, 10.0, 0.16), (141, 0.3, 5.6, 0.2), (185, 3.4, 9.6, 0.17), (225, 0.6, 4.6, 0.18), (247, 5.4, 10.4, 0.15), (-52, 0.4, 6.4, 0.2), (-22, 5.8, 9.4, 0.15), (68, 1.0, 5.2, 0.15), (-95, 3.6, 8.0, 0.16)]:
        ys = np.linspace(y0, y1, 16)
        an = math.radians(a) + 0.07 * np.sin(ys * 1.7 + a) + 0.05 * np.sin(ys * 3.9 + a * 2)
        an = an + np.cumsum(rng.normal(0, 0.012, 16))
        r = []
        for yy, t in zip(ys, an):   # (where the bark really is there)
            i0 = ((np.outer(np.linspace(1.8, 8.6, 160), V(math.cos(t), 0, math.sin(t))) + V(0, yy, 0)) - cl.lo) / cl.h
            dd = map_coordinates(cl.D, i0.T, order=1)
            inside = np.where(dd < 0)[0]
            r.append(np.linspace(1.8, 8.6, 160)[inside[-1]] if len(inside) else float(st_out(np.array(yy))))
        r = np.minimum(r, st_out(ys) + 1.3)
        r = np.convolve(np.pad(r, 1, mode="edge"), [0.25, 0.5, 0.25], "valid")
        inw = np.stack([-np.cos(an), np.zeros(16), -np.sin(an)], -1)
        fissure(cl, np.stack([np.cos(an) * r, ys, np.sin(an) * r], -1), w, 0.62, inw, clear=clear)

    # the heart of it still burning: cracks across the floor and up the inside of the walls (what lights it in there)
    for line, w in [([(-1.9, -0.9), (-1.0, -0.5), (-0.3, 0.15), (0.5, 0.1), (1.2, 0.7), (1.9, 0.8)], 0.15), ([(-0.35, 0.1), (-0.5, 0.9), (-0.1, 1.7)], 0.10), ([(0.4, 0.1), (0.8, -0.8), (0.6, -1.7)], 0.11)]:
        ln = spline([(x, ST_FLOOR + 0.03, z) for x, z in line], 16)
        fissure(cl, ln, w, 0.13, np.tile(V(0, -1.0, 0), (16, 1)))
    for a, y0, y1, w in [(262, 2.2, 7.2, 0.13), (80, 5.4, 9.0, 0.12), (200, 6.0, 9.4, 0.12), (330, 2.0, 5.6, 0.12), (22, 0.5, 2.3, 0.13)]:
        ys = np.linspace(y0, y1, 14)
        an = math.radians(a) + 0.10 * np.sin(ys * 1.9 + a)
        r = st_in(ys) - 0.04
        fissure(cl, np.stack([np.cos(an) * r, ys, np.sin(an) * r], -1), w, 0.4, np.stack([np.cos(an), np.zeros(14), np.sin(an)], -1))

    # (the floor is floor all the way across, whichever cut last touched it)
    on_floor = (Y < ST_FLOOR + 0.16) & (rad < st_in(np.zeros(1)) - 0.12)
    cl.Q[..., 0][on_floor] = 0.0
    cl.Q[..., 1][on_floor] = 0.0
    # (and so are the ledge, its underside, the hole over it and the top of the stub: bark runs up and down, and smeared there)
    al = X * d2[0] + Z * d2[2]
    ac = np.abs(-X * d2[2] + Z * d2[0])
    ledge = (al > 1.0) & (al < 4.5) & (ac < 1.75) & (Y > LEDGE_Y - 1.9) & (Y < LEDGE_Y + 0.25)
    ledge |= (al > 2.0) & (al < 5.6) & (ac < 1.25) & (Y > LEDGE_Y - 0.2) & (Y < LEDGE_Y + 2.7)
    ledge |= (al >= 4.4) & (al < 7.6) & (ac < 1.3) & (Y > LEDGE_Y - 0.16) & (Y < LEDGE_Y + 0.4)
    cl.Q[..., 0][ledge] = 0.0
    cl.Q[..., 1][ledge] = 0.0

    def heart(p):
        rr = np.hypot(p[:, 0], p[:, 2])
        a = np.arctan2(p[:, 2], p[:, 0])
        char = step01(0.35, 0.7, noise3(np.cos(a) * 9, p[:, 1] * 0.45, np.sin(a) * 9))   # (burnt in long streaks)
        return np.clip(1 - step01(-0.05, 0.3, rr - (st_in(p[:, 1]) + 0.25)), 0, 1) * step01(0.0, 0.2, p[:, 1]) * (0.85 - 0.6 * char)
    wood("swamp_stump", cl, None, heart=heart, extra={"trimesh": True}, ash=0.8, far=4)


# A burnt trunk: height H, radius r0 at the foot to r1 at its broken top, leaning; `N` slabs of bark round it. Returns
# the middle line as a function of y and the radius as a function of y.
def trunk(cl, H, r0, r1, lean, N, seed, flare=1.0, slab=1.0, jag=0.9, hollow=None, solid=5):
    s, (X, Y, Z) = cl.all()

    def mid(y):
        t = np.clip(y / H, 0, 1.2)
        return lean[0] * t ** 1.4 + 0.10 * np.sin(y * 0.9 + seed) * t, lean[1] * t ** 1.4 + 0.08 * np.sin(y * 1.2 + seed * 2) * t

    def rad(y):
        t = np.clip(y / H, 0, 1)
        return r1 + (r0 - r1) * (1 - t) ** 1.2 + flare * r0 * np.exp(-np.maximum(y, 0) / (0.75 * r0 + 0.15))

    mx, mz = mid(Y)
    x, z = X - mx, Z - mz
    th = np.arctan2(z, x)
    rr = np.hypot(x, z)
    cs, sn = np.cos(th), np.sin(th)
    who, crack = bark(th, Y, N, slab, seed)
    lump = noise3(cs * 1.8 + seed, Y * 0.7, sn * 1.8) - 0.5
    R = rad(Y) * (1 + 0.24 * (who - 0.4) - 0.12 * crack + 0.3 * lump + 0.12 * np.cos(th * 5 + seed) * np.exp(-np.maximum(Y, 0) / (r0 * 1.6)))
    d = (rr - R) * 0.82
    n2 = max(5, N // 2)
    u = th / (2 * math.pi) * n2 + lump
    i = np.mod(np.floor(u), n2)
    f = u - np.floor(u)
    hh = _h(i, np.full(i.shape, seed), np.full(i.shape, 1.0))
    top = H - jag * 0.9 + jag * (0.2 + hh) * np.where(f < 0.4, f / 0.4, (1 - f) / 0.6) + jag * 0.8 * (cs * math.cos(seed) + sn * math.sin(seed))
    top = top - 0.5 * jag * (1 - np.clip(rr / np.maximum(R, 0.05), 0, 1))
    d = np.maximum(d, (Y - top) * 0.5)
    if hollow is not None:
        d = np.maximum(d, -np.maximum(rr - (R - hollow), hollow * 0.4 - Y))
    cl.add(d, [cs, sn, Y, np.zeros(Y.shape)], s)
    ys = np.linspace(0, H - jag * 0.7, solid + 1)
    for g in range(solid):
        hull = []
        for y in (ys[g], ys[g + 1]):
            mx, mz = mid(np.array(y))
            for a in range(9):
                r = float(rad(np.array(y))) * 0.96
                hull.append([float(mx) + r * math.cos(a * 0.698), y, float(mz) + r * math.sin(a * 0.698)])
        cl.hulls.append(hull)
    return mid, rad


def burn(cl, mid, rad, splits, deep=0.3):
    for a, y0, y1, w in splits:
        ys = np.linspace(y0, y1, 22)
        an = math.radians(a) + 0.10 * np.sin(ys * 2.3 + a) + 0.08 * np.sin(ys * 5 + a) + 0.05 * np.sin(ys * 9 + a * 2)
        mx, mz = mid(ys)
        r = rad(ys) * 1.02
        fissure(cl, np.stack([mx + np.cos(an) * r, ys, mz + np.sin(an) * r], -1), w, deep, np.stack([-np.cos(an), np.zeros(22), -np.sin(an)], -1), 0.36, a * 0.1 + 40)


def limb(cl, mid, rad, y, a, L, r, up, seed, forks=2, solid=1):
    """a dead limb: crooked, thinning, a few shorter ones off it"""
    a = math.radians(a)
    mx, mz = mid(np.array(y))
    o = V(math.cos(a), 0, math.sin(a))
    p0 = V(float(mx), y - 0.1, float(mz)) + o * float(rad(np.array(y))) * 0.4
    rng = np.random.default_rng(int(seed * 100) + 1)
    pts = [p0]
    d = unit(o + V(0, up * 0.35, 0))
    n = 6
    for i in range(n):
        d = unit(d + V(0, up * 0.20, 0) + rng.normal(0, 0.24, 3))
        pts.append(pts[-1] + d * L / n)
    line = spline(pts, 16)
    rs = r * np.power(np.linspace(1, 0.0, 16), 0.75) + 0.014
    round_wood(cl, line, rs, k=r * 0.8, ridges=4, rough=0.10, seed=seed, solid=solid)
    for k in range(forks):
        j = 5 + 4 * k + int(rng.integers(0, 2))
        dd = unit(line[j + 1] - line[j])
        side = unit(np.cross(dd, rng.normal(0, 1, 3)))
        fl = L * (0.42 - 0.1 * k)
        fk = [line[j], line[j] + unit(dd + side * 0.8) * fl * 0.5, line[j] + unit(dd + side * 0.9 + V(0, 0.4, 0)) * fl]
        round_wood(cl, spline(fk, 7), np.linspace(rs[j] * 0.75, 0.012, 7), k=0.04, ridges=3, seed=seed + k)


def tree_roots(cl, r0, reach, seed, n=6, high=1.7):
    rng = np.random.default_rng(int(seed * 10) + 2)
    for i in range(n):
        a = i * 2 * math.pi / n + rng.normal(0, 0.2)
        L = reach * (0.75 + 0.5 * rng.random())
        pts, rs = [], []
        for u in np.linspace(0, 1, 8):
            an = a + 0.3 * math.sin(u * 4 + i) * u
            r = r0 * 0.35 + (L + r0 * 0.55) * u
            w = r0 * 0.30 * (1 - u) ** 0.9 + 0.035
            pts.append(V(math.cos(an) * r, r0 * high * (1 - u) ** 3.2 + w * 0.2 - 0.02, math.sin(an) * r))
            rs.append(w)
        round_wood(cl, pts, rs, k=r0 * 0.5, ridges=4, rough=0.14, seed=seed + i)


def make_trees():
    # a: a tall snag with dead limbs, split and burning up one side
    cl = Clay((-3.6, -0.4, -3.6), (3.8, 9.6, 3.6), 0.055)
    mid, rad = trunk(cl, 8.2, 0.56, 0.27, (0.7, 0.2), 12, 2.0, slab=1.1, jag=1.3)
    tree_roots(cl, 0.7, 1.3, 2.0)
    for y, a, L, r, up in [(3.5, 200, 2.6, 0.17, 0.7), (4.6, 40, 2.4, 0.16, 0.9), (5.5, 130, 2.2, 0.14, 0.8), (6.2, 290, 1.9, 0.12, 1.0), (6.9, 10, 1.4, 0.1, 1.2)]:
        limb(cl, mid, rad, y, a, L, r, up, y)
    burn(cl, mid, rad, [(95, 0.2, 4.3, 0.12), (250, 1.6, 5.8, 0.09), (-15, 0.3, 2.6, 0.09)])
    wood("swamp_tree_snag", cl, None, far=2)
    # b: a thick trunk snapped off, split open down the front with the fire inside showing
    cl = Clay((-3.0, -0.4, -3.0), (3.0, 6.6, 3.0), 0.055)
    mid, rad = trunk(cl, 5.2, 0.92, 0.6, (-0.35, 0.1), 15, 5.0, slab=1.25, jag=1.5, flare=0.8)
    tree_roots(cl, 1.15, 1.4, 5.0, 7)
    limb(cl, mid, rad, 3.6, 20, 1.6, 0.2, 0.9, 1.1, 1)
    limb(cl, mid, rad, 2.9, 215, 1.2, 0.17, 0.7, 2.1, 0)
    burn(cl, mid, rad, [(84, 0.1, 4.3, 0.13), (190, 0.3, 3.0, 0.10), (-40, 1.0, 4.1, 0.11), (131, 0.8, 2.6, 0.08)], 0.4)
    wood("swamp_tree_split", cl, None, far=3)
    # c: a low burnt stump, its middle rotted out: low cover, and a bowl to crouch in
    cl = Clay((-2.9, -0.4, -2.9), (2.9, 3.0, 2.9), 0.05)
    mid, rad = trunk(cl, 1.75, 1.05, 0.95, (0.05, 0.0), 18, 8.0, slab=0.7, jag=1.0, flare=0.35, hollow=0.3, solid=0)
    tree_roots(cl, 1.0, 1.35, 8.0, 7, 0.85)
    burn(cl, mid, rad, [(70, 0.1, 1.2, 0.09), (180, 0.1, 1.1, 0.08), (300, 0.15, 1.3, 0.1)], 0.3)
    wood("swamp_tree_stump", cl, None, extra={"trimesh": True})


PIECES = {"rib": make_rib, "ribcage": make_ribcage, "spine": make_spine, "skull": make_skull, "heap": make_heap, "stump": make_stump, "trees": make_trees}

if __name__ == "__main__":
    for k in (sys.argv[1:] or PIECES):
        PIECES[k]()
