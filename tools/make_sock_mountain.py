# Makes Mount Sock, the mountain of single lost socks of the map Lost & Found: its two pairs of textures and its meshes.
#   python tools/make_sock_mountain.py paint     the textures (about 8 minutes): assets/lost_found/sock_heap*.*, socks*.*
#   python tools/make_sock_mountain.py build     the meshes (half a minute): tools/previews/sock_mountain/*.bin
#   then  godot --headless --path . -s res://tools/bake_sock_mountain.gd     makes assets/lost_found/*.res of them
# Needs numpy, scipy and PIL. Everything is drawn and worked out here: no pictures from elsewhere.
# In the mountain's own space y is up, north is -z and the floor under its middle is the origin; meters.
import math
import os
import sys
import time

import numpy as np
from PIL import Image
from scipy import ndimage as nd

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "lost_found")
WORK = os.path.join(ROOT, "tools", "previews", "sock_mountain")

# ---------------------------------------------------------------- the socks

PAL = {
    "W": "ece4d5", "C": "f3e7c9", "G": "a5a6ac", "D": "50545e", "N": "2d3c68", "R": "d6452f", "O": "ee8030", "M": "e2a42b",
    "Y": "f5cf4b", "L": "55a24c", "T": "20998f", "S": "76b9e4", "P": "f297b6", "F": "cc4084", "V": "a68bd6", "B": "8d5d40",
    "I": "a9ddc0", "K": "5d3659",
}
PAL = {k: np.array([int(v[i:i + 2], 16) / 255.0 for i in (0, 2, 4)], np.float32) for k, v in PAL.items()}

# a sort of sock: how long for its width, where its heel is (0 the cuff, 1 the toes), how far its foot is turned (degrees), cuff
SORTS = {"baby": (3.0, 0.46, 78, 0.17), "ankle": (3.5, 0.40, 84, 0.14), "crew": (4.7, 0.57, 88, 0.15), "knee": (6.5, 0.69, 84, 0.10)}

# sort, main color, cuff, heel, toe, pattern, its colors, wales across (few = thick wool), a hole?
SOCKS = [
    ("crew", "W", "W", "W", "W", "cuffs", "RR", 20, 0), ("knee", "W", "W", "W", "W", "cuffs", "NN", 20, 0),
    ("knee", "W", "W", "G", "G", "cuffs", "LM", 20, 0), ("ankle", "W", "W", "G", "G", "plain", "", 22, 1),
    ("crew", "C", "C", "C", "C", "ribbed", "", 14, 0), ("crew", "G", "R", "R", "R", "marl", "W", 15, 0),
    ("crew", "G", "G", "D", "D", "marl", "D", 18, 0), ("ankle", "G", "M", "M", "M", "marl", "W", 18, 0),
    ("crew", "N", "S", "S", "S", "plain", "", 20, 0), ("crew", "N", "N", "R", "R", "dots", "W", 22, 0),
    ("crew", "N", "N", "M", "M", "argyle", "GM", 22, 0), ("crew", "D", "D", "D", "D", "ribbed", "", 16, 0),
    ("crew", "D", "O", "O", "O", "plain", "", 16, 2), ("ankle", "G", "W", "W", "W", "stripes", "W", 20, 0),
    ("knee", "W", "N", "N", "N", "stripes", "N", 20, 0), ("knee", "R", "R", "R", "R", "stripes", "C", 20, 0),
    ("knee", "R", "V", "V", "V", "rainbow", "ROYLSV", 18, 0), ("ankle", "Y", "Y", "P", "P", "plain", "", 20, 0),
    ("crew", "Y", "T", "T", "T", "dots", "T", 20, 0), ("baby", "P", "W", "W", "W", "dots", "W", 16, 0),
    ("crew", "P", "F", "F", "F", "stripes", "F", 20, 0), ("crew", "T", "T", "O", "O", "argyle", "CO", 22, 0),
    ("knee", "T", "M", "M", "M", "plain", "", 14, 0), ("crew", "O", "O", "N", "N", "cuffs", "NN", 18, 0),
    ("knee", "L", "D", "D", "D", "stripes", "D", 18, 0), ("crew", "L", "C", "C", "C", "zigzag", "C", 18, 0),
    ("ankle", "V", "Y", "Y", "Y", "dots", "Y", 20, 0), ("baby", "V", "I", "I", "I", "stripes", "I", 16, 0),
    ("knee", "B", "C", "R", "R", "bands", "CR", 14, 0), ("baby", "S", "W", "W", "W", "plain", "", 14, 0),
    ("knee", "M", "M", "M", "M", "ribbed", "", 12, 0), ("crew", "F", "Y", "Y", "Y", "zigzag", "Y", 18, 0),
]
PLAIN = 15                       # the first ones are the everyday white, gray and navy: most of the heap
STRIP = (2048, 256)              # one sock, cuff to toes and edge to edge, as it is drawn


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


# One sock pulled straight. u 0..1 from the cuff to the toes, v -1..1 from the shin's side to the heel's. Gives its color and the
# height of its stitches and wrinkles (in widths of the sock).
def strip(i):
    sort, main, cuff, heel, toe, pat, cols, nw, hole = SOCKS[i]
    rng = np.random.default_rng(100 + i)
    long, uh, _bend, uc = SORTS[sort]
    w, h = STRIP
    u = ((np.arange(w, dtype=np.float32) + 0.5) / w)[None, :].repeat(h, 0)
    v = np.clip(((np.arange(h, dtype=np.float32) + 0.5) / h * 2.0 - 1.0) * 1.05, -1.0, 1.0)[:, None].repeat(w, 1)
    nr = round(long * nw / 0.84)
    # stitches: columns of small V's; every color changes at a stitch, as in real knitting
    col = np.floor((v * 0.5 + 0.5) * nw * 0.9999)
    cx = (v * 0.5 + 0.5) * nw - col
    ry = u * nr + np.abs(cx - 0.5) * 1.15
    row = np.floor(ry)
    ph = ry - row
    st = np.sin(np.pi * ph) ** 0.6 * (1.0 - 0.72 * (np.abs(cx - 0.5) * 4.0 - 1.0) ** 2)
    uq = (row + 0.5) / nr
    vq = (col + 0.5) / nw * 2.0 - 1.0
    s = uq * long                 # along it, in widths
    c = np.broadcast_to(PAL[main], (h, w, 3)).copy()

    def put(mask, name):
        c[mask] = PAL[name]

    rib = np.zeros((h, w), np.float32)
    if pat == "cuffs":
        a = uc * long
        for n, name in enumerate(cols):
            put((s > a + 0.16 + n * 0.34) & (s < a + 0.36 + n * 0.34), name)
    elif pat == "stripes":
        put(np.mod(s, 0.62) < 0.31, cols[0])
    elif pat == "rainbow":
        for n, name in enumerate(cols):
            put(np.floor(np.mod(s / 0.34, len(cols))) == n, name)
    elif pat == "dots":
        a = np.mod(s / 0.62, 1.0) - 0.5
        odd = np.mod(np.floor(s / 0.62), 2.0)
        b = np.mod(vq * 1.25 + 0.5 * odd, 1.0) - 0.5
        put((a * 0.62) ** 2 + (b * 0.4) ** 2 < 0.105 ** 2, cols[0])
    elif pat == "argyle":
        a = np.abs(np.mod(s / 1.0, 1.0) - 0.5) * 2.0
        b = np.abs(np.mod(vq * 1.0 + 0.5, 1.0) - 0.5) * 2.0
        put(a + b < 1.0, cols[0])
        put(np.abs(np.abs(np.mod(s + 0.5, 1.0) - 0.5) * 2.0 + np.abs(np.mod(vq, 1.0) - 0.5) * 2.0 - 1.0) < 0.085, cols[1])
    elif pat == "zigzag":
        put(np.mod(s + 0.22 * np.abs(np.mod(vq * 2.0, 1.0) - 0.5) * 2.0, 0.6) < 0.27, cols[0])
    elif pat == "bands":
        a = np.mod(s, 1.3)
        put((a > 0.1) & (a < 0.2), cols[0])
        b = np.abs(np.mod(vq * 2.0, 1.0) - 0.5) * 2.0
        put((a > 0.3) & (a < 0.72) & (np.abs(a - 0.51) / 0.21 + b < 1.0), cols[1])
        put((a > 0.82) & (a < 0.92), cols[0])
    elif pat == "marl":
        speck = rng.random((nr + 3, nw + 1))[np.clip(row, 0, nr + 2).astype(int), np.clip(col, 0, nw).astype(int)]
        k = (0.27 * (speck > 0.6))[..., None].astype(np.float32)
        c = c * (1 - k) + PAL[cols[0]] * k
    if pat == "ribbed":
        rib = 0.5 + 0.5 * np.cos(2 * np.pi * (v * 0.5 + 0.5) * nw / 3.0)
    # heel, toes, cuff
    put((np.abs(uq - uh) < (0.42 / long) * np.clip((vq + 0.12) / 1.12, 0.0, 1.0)) & (vq > -0.12), heel)
    ut = 1.0 - 0.80 / long
    put(uq > ut + 0.05 * vq * vq, toe)
    put(uq < uc, cuff)
    band = smooth(uc + 0.004, uc - 0.004, u)
    rib = np.where(u < uc, 0.5 + 0.5 * np.cos(2 * np.pi * (v * 0.5 + 0.5) * nw / 2.0), rib)
    # each stitch a little different, the thread's own light and shade
    speck = rng.random((nr + 3, nw + 1)).astype(np.float32)[np.clip(row, 0, nr + 2).astype(int), np.clip(col, 0, nw).astype(int)]
    c *= (0.94 + 0.10 * speck)[..., None]
    ribbed = (rib > 0).astype(np.float32) if pat == "ribbed" else band
    lit = (0.80 + 0.28 * st) * (1.0 - ribbed * (0.34 * (1.0 - rib)))
    d = 0.020 * st + ribbed * 0.045 * (rib - 0.5) + 0.03 * band
    # wrinkles: a few soft folds across it, most of them at the ankle
    folds = np.zeros((h, w), np.float32)
    for n in range(int(3 + long * 1.3)):
        at = np.clip(rng.normal(uh - 0.05, 0.17), 0.12, 0.93)
        side = rng.choice([-1.0, 1.0]) if abs(at - uh) > 0.1 else -1.0
        wide = rng.uniform(0.05, 0.10) / long
        a = (u - at - rng.uniform(-0.11, 0.11) / long * 4.0 * v) / wide
        reach = smooth(-0.5, 1.0, side * v + rng.uniform(-0.1, 0.4))
        folds = np.maximum(folds, np.exp(-a * a) * reach * rng.uniform(0.5, 1.0))
    d -= 0.055 * folds
    lit *= 1.0 - 0.30 * folds
    # the seam over the toes
    a = np.exp(-((u - ut - 0.05 * v * v) * long / 0.035) ** 2)
    d += 0.02 * a
    lit *= 1.0 - 0.12 * np.exp(-((u - ut - 0.05 * v * v + 0.012) * long / 0.03) ** 2)
    if hole:                      # worn through at the big toe, or at the heel
        hu, hv, size = (0.93, 0.25, 0.17) if hole == 1 else (uh, 0.52, 0.20)
        ang = np.arctan2(v - hv, (u - hu) * long * 2)
        rag = 1.0 + 0.16 * np.sin(ang * 5 + 1) + 0.10 * np.sin(ang * 11)
        q = np.hypot((u - hu) * long * 2, v - hv) / (size * 2 * rag)
        rim = np.exp(-((q - 1.12) / 0.14) ** 2)
        c = c * (1 - 0.35 * rim[..., None]) + 0.35 * rim[..., None]
        inside = smooth(1.04, 0.92, q)
        c = c * (1 - inside[..., None]) + np.array([0.17, 0.13, 0.15], np.float32) * inside[..., None]
        lit = lit * (1 - inside) + inside
        d = d + 0.03 * rim - 0.07 * inside
    return np.clip(c * lit[..., None], 0, 1).astype(np.float32), d.astype(np.float32)


# The line down a sock's middle as it lies on its side: points, in widths, from the cuff to where the toes' round end starts.
def line(sort, bend, wander, rng, n=48):
    long, uh, _b, _c = SORTS[sort]
    s = np.linspace(0.0, long - 0.40, n)
    a = math.radians(bend) * smooth(uh * long - 0.42, uh * long + 0.42, s)
    p = rng.uniform(0, 6.28, 2)
    a = a + wander * (np.sin(s * 1.1 + p[0]) - math.sin(p[0])) + 0.5 * wander * np.sin(s * 2.3 + p[1])
    ds = s[1] - s[0]
    x = np.concatenate([[0], np.cumsum(np.cos((a[1:] + a[:-1]) / 2) * ds)])
    y = np.concatenate([[0], np.cumsum(np.sin((a[1:] + a[:-1]) / 2) * ds)])
    return np.stack([x, y], 1), a, s


# Half its width there, in widths; side +1 is the heel's.
def half(sort, u, side):
    _l, uh, _b, uc = SORTS[sort]
    long = SORTS[sort][0]
    w = 0.5 - 0.055 * smooth(uh - 0.20, uh - 0.03, u) + 0.02 * smooth(uh, uh + 0.12, u) + 0.02 * smooth(uc, uc - 0.02, u)
    return w + np.where(side > 0, 0.15, -0.03) * np.exp(-((u - uh) * long / 0.42) ** 2)


# ---------------------------------------------------------------- the heap's texture: hundreds of them lying every way

TILE = 4.0                       # meters across, as it is drawn...
SPREAD = 5.2                     # ...and as it lies on the heap
N = 4096                         # drawn at, saved at half


def paint_heap(strips):
    rng = np.random.default_rng(7)
    ppm = N / TILE
    C = np.zeros((N, N, 3), np.float32) + 0.2
    H = np.zeros((N, N), np.float32)
    S = np.ones((N, N), np.float32)
    many, last = 900, 130
    seen = []                     # (the last ones keep apart, so that many can be seen whole)
    t0 = time.time()
    for k in range(many):
        top = k >= many - last
        i = int(rng.integers(0, PLAIN)) if rng.random() < 0.60 else int(rng.integers(PLAIN, len(SOCKS)))
        if SOCKS[i][8] and rng.random() < 0.5:      # (not too many with a hole)
            i = int(rng.integers(0, 3))
        sort = SOCKS[i][0]
        w = {"baby": 0.15, "ankle": 0.19, "crew": 0.20, "knee": 0.20}[sort] * rng.uniform(0.86, 1.16)
        pts, _a, s = line(sort, SORTS[sort][2] + rng.uniform(-38, 14), rng.uniform(0.05, 0.28), rng)
        mir = rng.choice([-1.0, 1.0])
        pts = pts * [1.0, mir]
        turn = rng.uniform(0, 2 * math.pi)
        cs, sn = math.cos(turn), math.sin(turn)
        pts = pts @ np.array([[cs, sn], [-sn, cs]])
        mid = (pts.min(0) + pts.max(0)) / 2
        if top:
            best = None
            for _t in range(24):
                q = rng.uniform(0, TILE, 2)
                gap = min([np.hypot(*(np.mod(q - o + TILE / 2, TILE) - TILE / 2)) for o in seen] or [9.0])
                if best is None or gap > best[0]:
                    best = (gap, q)
            at = best[1]
            seen.append(at)
        else:
            at = rng.uniform(0, TILE, 2)
        p = (pts - mid) * w + at
        lo = np.floor((p.min(0) - w * 0.95) * ppm / 4).astype(int) * 4
        hi = np.ceil((p.max(0) + w * 0.95) * ppm / 4).astype(int) * 4
        # the nearest point of its middle line, at a quarter of the size, then smoothed up
        nx, ny = (hi - lo) // 4 + 1
        gx = (lo[0] + np.arange(nx) * 4) / ppm
        gy = (lo[1] + np.arange(ny) * 4) / ppm
        G = np.stack(np.meshgrid(gx, gy), -1).astype(np.float32).reshape(-1, 2)
        A, B = p[:-1].astype(np.float32), p[1:].astype(np.float32)
        D = B - A
        L2 = (D * D).sum(1)
        t = np.clip(((G[:, None] - A) * D).sum(2) / L2, 0, 1)
        far = G[:, None] - (A + t[..., None] * D)
        dist = np.hypot(far[..., 0], far[..., 1])
        j = dist.argmin(1)
        r = np.arange(len(j))
        d = dist[r, j] / w
        sd = np.sign(D[j, 0] * far[r, j, 1] - D[j, 1] * far[r, j, 0]) * -mir
        along = s[j] + t[r, j] * (s[1] - s[0])
        end = (G - p[-1]) @ (D[-1] / math.sqrt(L2[-1])) / w
        start = (G - p[0]) @ (D[0] / math.sqrt(L2[0])) / w
        long = SORTS[sort][0]
        u = (along + np.where(j == len(A) - 1, np.clip(end, 0, 0.5), 0.0)) / long
        hw = half(sort, u, sd)
        v = d / hw                # 1 at its edge
        v = np.where((start < 0), np.maximum(v, 1.0 - start / 0.5 * 1.0), v)
        size = (hi - lo)[::-1]
        up = lambda f: nd.zoom(f.reshape(ny, nx).astype(np.float32), 4, order=1, grid_mode=False)[:size[0], :size[1]]
        U, V, SV = up(u), up(v), up(v * sd)
        if U.shape != tuple(size):
            size = U.shape
        ix = np.mod(lo[0] + np.arange(size[1]), N)
        iy = np.mod(lo[1] + np.arange(size[0]), N)
        at2 = np.ix_(iy, ix)
        cover = np.clip((1.0 - V) * 0.5 * w * ppm + 0.5, 0, 1)
        # what lies under it gets its shadow
        out = np.clip(V - 1.0, 0, None) * 0.5 * w
        under = H[at2]
        S[at2] *= 1.0 - 0.62 * np.exp(-out / 0.016) - 0.22 * np.exp(-out / 0.055)
        su = np.clip(U * STRIP[0] - 0.5, 0, STRIP[0] - 1)
        sv = np.clip((np.clip(SV, -1, 1) / 1.05 * 0.5 + 0.5) * STRIP[1] - 0.5, 0, STRIP[1] - 1)
        col, det = strips[i]
        co = np.stack([nd.map_coordinates(col[..., n], [sv, su], order=1) for n in range(3)], -1)
        de = nd.map_coordinates(det, [sv, su], order=1)
        soft = nd.zoom(nd.gaussian_filter(under[::8, ::8], 0.45 * w * ppm / 8), 8, order=1)
        soft = soft[:size[0], :size[1]] if soft.shape[0] >= size[0] and soft.shape[1] >= size[1] else np.pad(soft, ((0, max(0, size[0] - soft.shape[0])), (0, max(0, size[1] - soft.shape[1]))), mode="edge")[:size[0], :size[1]]
        puff = (1.0 - np.clip(V, 0, 1) ** 3.2) ** 0.55
        new = soft + w * (0.17 * puff + 0.9 * de)
        H[at2] = under * (1 - cover) + new * cover
        own = 1.0 - 0.42 * np.clip(V, 0, 1) ** 5
        S[at2] = S[at2] * (1 - cover) + own * cover
        cv = cover[..., None]
        tint = 1.0 + rng.uniform(-0.07, 0.05)
        C[at2] = C[at2] * (1 - cv) + np.clip(co * tint, 0, 1) * cv
        if k % 150 == 149:
            print("  sock %d of %d, %.0f s" % (k + 1, many, time.time() - t0), flush=True)
    # hollows are darker, humps lighter
    wrap = lambda f, sig: nd.gaussian_filter(f, sig, mode="wrap")
    small = H.reshape(N // 4, 4, N // 4, 4).mean((1, 3))
    grow = lambda f: nd.zoom(np.pad(f, 1, mode="wrap"), 4, order=1, grid_mode=True, mode="nearest")[4:-4, 4:-4]
    ao = np.zeros((N // 4, N // 4), np.float32)
    for sig, k in ((0.015, 7.0), (0.04, 4.0), (0.10, 2.0)):
        ao += k * np.clip(wrap(small, sig * ppm / 4) - small, -0.01, None)
    shade = S * np.clip(1.0 - grow(ao), 0.35, 1.08)
    dark = np.array([0.38, 0.30, 0.34], np.float32)   # (shadows in cloth are warm, not black)
    C *= dark + (1 - dark) * np.clip(shade, 0, 1.08)[..., None]
    H -= grow(wrap(small, 0.30 * ppm / 4))
    gy = (np.roll(H, -1, 0) - np.roll(H, 1, 0)) * ppm / 2
    gx = (np.roll(H, -1, 1) - np.roll(H, 1, 1)) * ppm / 2
    lim = 1.7
    g = np.hypot(gx, gy)
    k = np.minimum(1.0, lim / np.maximum(g, 1e-6))
    nx, ny = -gx * k, -gy * k
    z = 1.0 / np.sqrt(1 + nx * nx + ny * ny)
    nrm = np.stack([nx * z, ny * z, z], -1)
    halve = lambda f: f.reshape(N // 2, 2, N // 2, 2, -1).mean((1, 3))
    C2, N2, H2 = halve(C), halve(nrm), halve(H[..., None])[..., 0]
    N2 /= np.linalg.norm(N2, axis=-1, keepdims=True)
    a, b = np.percentile(H2, [1.0, 99.5])
    return C2, N2, np.clip((H2 - a) / (b - a), 0, 1)


# ---------------------------------------------------------------- the real socks' texture: two columns of sixteen

def paint_atlas(strips):
    A = np.zeros((2048, 2048, 3), np.float32)
    M = np.zeros((2048, 2048, 3), np.float32)
    for i, (c, d) in enumerate(strips):
        x, y = (i % 2) * 1024, (i // 2) * 128
        w = STRIP[0] / SORTS[SOCKS[i][0]][0]          # points for one width of the sock, along it
        gx = (np.roll(d, -1, 1) - np.roll(d, 1, 1)) / 2 * w
        gx[:, [0, -1]] = 0
        gy = np.gradient(d, axis=0) * STRIP[1] / 1.0
        z = 1.0 / np.sqrt(1 + gx * gx + gy * gy)
        n = np.stack([-gx * z, -gy * z, z], -1)
        q = lambda f: f.reshape(128, 2, 1024, 2, 3).mean((1, 3))
        A[y:y + 128, x:x + 1024] = q(c)
        n = q(n)
        M[y:y + 128, x:x + 1024] = n / np.linalg.norm(n, axis=-1, keepdims=True)
    return A, M


def save(rgb, path, **how):
    Image.fromarray((np.clip(rgb, 0, 1) * 255 + 0.5).astype(np.uint8)).save(path, **how)
    print("  %s %.2f MB" % (os.path.basename(path), os.path.getsize(path) / 1e6), flush=True)


def paint():
    t0 = time.time()
    os.makedirs(OUT, exist_ok=True)
    os.makedirs(WORK, exist_ok=True)
    strips = [strip(i) for i in range(len(SOCKS))]
    print("strips %.0f s" % (time.time() - t0), flush=True)
    a, m = paint_atlas(strips)
    save(a, os.path.join(OUT, "socks.webp"), quality=92, method=6)
    save(m * 0.5 + 0.5, os.path.join(OUT, "socks_n.webp"), quality=92, method=6)
    if "--strips" in sys.argv:
        return
    c, n, h = paint_heap(strips)
    save(c, os.path.join(OUT, "sock_heap.webp"), quality=90, method=6)
    # (red and green the normal, blue the height: the shader works out the normal's third number)
    save(np.stack([n[..., 0] * 0.5 + 0.5, n[..., 1] * 0.5 + 0.5, h], -1), os.path.join(OUT, "sock_heap_n.webp"), quality=92, method=6)
    print("painted in %.0f s" % (time.time() - t0))


# ---------------------------------------------------------------- the mountain's shape
# a = the angle seen from above: 0 south, 90 east, 180 north. SE, SW and NW are ridges to walk up; the scarf goes up the south.

TOP = 8.0
FOOT = np.array([9.4, 11.0, 9.0, 9.2, 8.4, 11.0, 9.0, 11.0])      # how far out its foot is: S SE E NE N NW W SW
RIDGES = (45.0, 225.0, 315.0)
TUNNEL = (0.72, 1.52, 0.45, 7.8)                                  # half as wide, high, its corners' radius, mouths at x = +-
CHAMBER = (1.85, 2.45, 1.05)                                      # radius, height, its edge's radius
BURROW = (0.30, 0.87, 0.24)                                       # demons only
BURROW_N = [(-0.15, -1.3), (-0.05, -3.0), (-0.75, -4.8), (-0.95, -6.2), (-0.95, -7.35)]
BURROW_S = [(0.80, 0.98), (1.75, 2.6), (2.35, 4.2), (2.85, 5.9), (3.2, 7.5)]
SLIDE = 0.75                                                      # half its width
END = 9.85                                                        # how far out it ends, on the floor
SCARF = 0.07                                                      # the scarf's thickness
# humps that break its outline: x, z, radius, how high. The paths, the slide and the ways in stay as they are.
HUMPS = [(3.05, 0.75, 1.35, 1.25), (5.0, 1.55, 1.15, 0.55), (6.75, 3.25, 1.45, 1.45), (-4.75, 2.5, 1.25, 1.55), (-7.1, 3.7, 1.35, 1.25),
         (-2.1, -0.3, 0.9, 0.35), (4.6, -2.9, 1.5, 0.80), (1.9, -2.6, 1.2, 0.60), (-2.2, -4.9, 1.5, 1.20), (-6.8, -4.5, 1.35, 1.15)]
# little shelves on the steep faces, where somebody can sit: x, z, radius
BENCHES = [(3.3, -3.0, 1.15), (3.75, 0.95, 0.95), (-4.1, -0.6, 1.1), (0.9, -4.3, 1.0), (-1.9, 4.2, 0.95)]


COVER = [([(-1.0, 0.0), (-7.8, 0.0)], 1.95, 0.95, 1.05), ([(1.0, 0.0), (7.8, 0.0)], 2.35, 1.35, 1.35), (BURROW_N, 1.22, 0.62, 0.30), (BURROW_S, 1.22, 0.62, 0.30)]


def toes(back):                  # how much fatter than its passage the tunnel's east end is, this far behind its edge
    return 0.06 + 0.46 * np.sqrt(np.clip(1 - (1 - np.clip(back / 0.95, 0, 1)) ** 2, 0, 1))


def ramp(r, a, b):               # the integral of a slope that grows from 0 to 1 between a and b
    t = np.clip((r - a) / (b - a), 0, 1)
    return (b - a) * t * t * 0.5 + np.maximum(r - b, 0)


def slide_y(z):                  # 45.8 degrees, then a run-out (Dec 28: 54, and nobody could walk up it: 50 is the steepest one stands on)
    return TOP - 1.027 * (ramp(z, 0.9, 1.5) - 0.985 * ramp(z, 8.3, 9.5))


def spline(p, n=60):
    p = np.array(p, float)
    q = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]])
    out = []
    for i in range(len(p) - 1):
        a, b, c, d = q[i:i + 4]
        t = np.linspace(0, 1, n, endpoint=i == len(p) - 2)[:, None]
        out.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return np.vstack(out)


def soft_noise(x, z, size, seed):
    rng = np.random.default_rng(seed)
    g = nd.zoom(rng.normal(size=(24, 24)).astype(np.float32), 8, order=3, mode="wrap")
    g /= g.std()
    return nd.map_coordinates(g, [np.mod(z / size * 8 + 90, 180), np.mod(x / size * 8 + 90, 180)], order=1, mode="wrap")


# How high the heap is over (x, z), without its folds; how much of a trail is there; where nothing may bulge (the slide).
def height(x, z):
    r = np.hypot(x, z)
    a = np.mod(np.degrees(np.arctan2(x, z)), 360.0)
    e = a / 45.0
    i = np.floor(e).astype(int) % 8
    f = e - np.floor(e)
    f = f * f * (3 - 2 * f)
    R = FOOT[i] * (1 - f) + FOOT[(i + 1) % 8] * f
    k = np.zeros_like(r)
    path = np.zeros_like(r)
    trail = smooth(1.75, 1.35, r)
    for g in RIDGES:
        off = np.abs(np.mod(a - g + 180, 360) - 180)
        k = np.maximum(k, smooth(34, 9, off))
        gx, gz = math.sin(math.radians(g)), math.cos(math.radians(g))
        along = x * gx + z * gz
        side = np.abs(x * gz - z * gx)
        trail = np.maximum(trail, smooth(1.75, 1.0, side) * smooth(0.0, 0.8, along))
        path = np.maximum(path, smooth(1.55, 0.95, side) * smooth(0.0, 0.8, along))
    walk = TOP - 8.0 / (R - 1.7875) * (ramp(r, 1.0, 1.9) - 0.75 * ramp(r, R - 0.9, R))
    steep = TOP - 8.0 / (R - 3.04) * (ramp(r, 1.1, 1.7) - 0.82 * ramp(r, R - 2.6, R - 1.4))
    h = steep * (1 - k) + walk * k
    free = (1 - np.maximum(k * 0.8, trail)) * smooth(1.6, 2.6, r) * smooth(0.2, 1.2, h)
    h = h + free * (0.24 * soft_noise(x, z, 3.2, 3) + 0.10 * soft_noise(x, z, 1.5, 4))
    beside = np.zeros_like(r)
    for g in RIDGES:
        gx, gz = math.sin(math.radians(g)), math.cos(math.radians(g))
        side = np.abs(x * gz - z * gx)
        beside = np.maximum(beside, smooth(1.15, 1.7, side) * smooth(2.9, 1.9, side) * smooth(1.6, 2.4, x * gx + z * gz))
    h = h + beside * smooth(0.1, 1.0, h) * (0.16 + 0.14 * soft_noise(x, z, 1.9, 6))
    # (drifts beside the paths and shoulders on the faces: seen from the hall its outline must not be a straight line)
    for hx, hz, hr, up in HUMPS:
        h = h + up * smooth(hr, hr * 0.25, np.hypot(x - hx, z - hz)) * (1 - path) * smooth(1.35, 2.2, r)
    # the heap lies over the socks around the ways in, all but their ends
    for line2, high, wide, keep in COVER:
        q = spline(line2)
        dx, dz = x[..., None] - q[None, None, :, 0], z[..., None] - q[None, None, :, 1]
        dist = np.hypot(dx, dz)
        j = dist.argmin(-1)
        s = np.r_[0, np.cumsum(np.hypot(*np.diff(q, axis=0).T))]
        side = dist.min(-1)
        top = high * smooth(0.0, 0.55, s[-1] - keep - s[j]) * (1 - 0.92 * smooth(wide * 0.7, wide * 2.6, side))
        h = np.maximum(h, np.where(side < wide * 2.6, top, -9)) + 0.0
    for bx, bz, br in BENCHES:
        d = np.hypot(x - bx, z - bz)
        j = np.argmin(d)
        h = h * (1 - smooth(br * 1.25, br * 0.45, d) * 0.9) + h.flat[j] * smooth(br * 1.25, br * 0.45, d) * 0.9
    # the slide, a trough between two banks of socks
    ys = slide_y(z)
    ax = np.abs(x)
    on = smooth(0.7, 1.2, z)
    bank = smooth(0.82, 1.12, ax) * smooth(2.3, 1.45, ax) * smooth(1.3, 2.3, z) * smooth(9.6, 8.3, z)
    h = h * (1 - bank) + (ys + 0.24) * bank
    # the path up each ridge, trodden even: 41 degrees all the way
    even = TOP - 8.0 / (11.0 - 1.7875) * (ramp(r, 1.0, 1.9) - 0.75 * ramp(r, 10.1, 11.0))
    h = h * (1 - path) + even * path
    lane = smooth(1.12 - 0.12 * smooth(2.6, 1.8, z), 0.80, ax) * on
    h = h * (1 - lane) + (ys - 0.4 * smooth(END + 0.1, END + 0.35, z)) * lane
    # nothing lies in front of a way in
    for (mx, mz), (dx, dz), w in mouths():
        out = (x - mx) * dx + (z - mz) * dz
        side = np.abs((x - mx) * dz - (z - mz) * dx)
        h = h - (h + 0.35) * smooth(w + 0.75, w + 0.12, side) * smooth(-0.55 if w > 0.6 else -0.28, -0.03, out)
    calm = np.maximum(smooth(1.3, 0.85, ax) * on, 0)
    return h, trail, calm


def mouths():                    # where, which way it looks, half its width outside
    out = [((s * TUNNEL[3], 0.0), (float(s), 0.0), TUNNEL[0] + (0.16 if s < 0 else 0.50)) for s in (-1, 1)]
    for p in (BURROW_N, BURROW_S):
        d = np.subtract(p[-1], p[-2])
        d = d / np.hypot(*d)
        out.append((p[-1], (float(d[0]), float(d[1])), BURROW[0] + 0.11))
    return out


def loaf(side, y, half_w, high, r):     # a passage's cross-section: upright walls, a round top
    q0, q1 = side - (half_w - r), y - (high - r)
    return np.hypot(np.maximum(q0, 0), np.maximum(q1, 0)) + np.minimum(np.maximum(q0, q1), 0) - r


class Grid:                      # a field over the whole mountain
    def __init__(self, step):
        self.s = step
        self.lo = np.array([-10.2, -0.45, -10.2])
        self.n = (np.array([20.4, 9.4, 20.4]) / step).astype(int) + 1
        ax = [self.lo[k] + np.arange(self.n[k]) * step for k in range(3)]
        self.x, self.y, self.z = np.meshgrid(*ax, indexing="ij")

    def at(self, f, p):
        q = (np.asarray(p) - self.lo) / self.s
        return nd.map_coordinates(f, q.T, order=1, mode="nearest")

    def slope(self, f, p, e=None):
        e = e or self.s
        g = np.stack([self.at(f, p + d) - self.at(f, p - d) for d in np.eye(3) * e], -1)
        return g / np.maximum(np.linalg.norm(g, axis=1, keepdims=True), 1e-9)


# Everything about the shape on one grid: negative inside the heap.
def fields(g):
    x0, z0 = g.x[:, 0, :], g.z[:, 0, :]
    h, trail, calm = height(x0, z0)
    gx, gz = np.gradient(h, g.s)
    lean = 1.0 / np.sqrt(1 + np.minimum(gx * gx + gz * gz, 6.0))
    heap = (g.y - h[:, None, :]) * nd.gaussian_filter(lean, 1.0)[:, None, :]
    # the folds: soft bulges, a crease where two meet
    rng = np.random.default_rng(11)
    near = np.abs(heap) < 0.8
    P = np.stack([g.x[near], g.y[near], g.z[near]], -1)
    pil = np.zeros(g.x.shape, np.float32) + 0.6
    pil[near] = pillows(P, 1.35, rng)
    fine = np.zeros(g.x.shape, np.float32) + 0.6
    fine[near] = pillows(P, 0.62, rng)
    big = 0.50 * (1 - trail) * (1 - calm) * smooth(-0.2, 0.7, h) + 0.05 * smooth(0.7, -0.2, h)
    small = 0.10 * (1 - trail * 0.62) * (1 - calm)
    bulk = heap - big[:, None, :] * (pil - 0.6)
    seen = bulk - small[:, None, :] * (fine - 0.6)
    firm = bulk - (small * (1 - trail))[:, None, :] * (fine - 0.6)
    # the ways through it
    ax = np.abs(g.x)
    tun = loaf(np.abs(g.z), g.y, *TUNNEL[:3])
    tun = np.maximum(tun, -(ax - 1.0))
    rho = np.hypot(g.x, g.z)
    cham = loaf(rho, g.y, *CHAMBER)
    near = np.abs(cham) < 0.7
    P = np.stack([g.x[near], g.y[near], g.z[near]], -1)
    pc = np.zeros(g.x.shape, np.float32) + 0.6
    pc[near] = pillows(P, 0.8, rng)
    cham_seen = cham + 0.16 * (pc - 0.35)
    bur = np.full(g.x.shape, 9.0, np.float32)
    from scipy.spatial import cKDTree
    for p in (BURROW_N, BURROW_S):
        line3 = longer(p)
        d, _i = cKDTree(line3).query(np.stack([x0.ravel(), z0.ravel()], -1))
        bur = np.minimum(bur, loaf(d.reshape(x0.shape)[:, None, :], g.y, *BURROW))
    # the socks that line them, where they stick out of the heap
    shell = np.maximum(tun - np.where(g.x > 0, toes(TUNNEL[3] - g.x), 0.16), ax - TUNNEL[3])
    out = np.full(x0.shape, 1.0)
    for p in (BURROW_N, BURROW_S):
        q = spline(p)
        d, _i = cKDTree(q).query(np.stack([x0.ravel(), z0.ravel()], -1))
        e = q[-1] - q[-2]
        e = e / np.hypot(*e)
        past = (x0 - q[-1][0]) * e[0] + (z0 - q[-1][1]) * e[1]
        shell = np.minimum(shell, np.maximum(loaf(d.reshape(x0.shape)[:, None, :], g.y, *BURROW) - 0.11, past[:, None, :]))
    return dict(heap=seen, firm=firm, tun=tun, cham=cham_seen, bur=bur, shell=shell, pil=pil, fine=fine, trail=trail, h=h)


def longer(p):                   # a burrow's line, on into the open in front of it
    q = spline(p)
    e = q[-1] - q[-2]
    e = e / np.hypot(*e)
    return np.vstack([q, q[-1] + e * np.linspace(0.03, 1.6, 40)[:, None]])


def pillows(P, size, rng):
    from scipy.spatial import cKDTree
    n = [int(math.ceil(v / size)) + 2 for v in (20.6, 9.8, 20.6)]
    c = np.stack(np.meshgrid(*[np.arange(k) for k in n], indexing="ij"), -1).reshape(-1, 3).astype(float)
    c = (c + rng.uniform(-0.42, 0.42, c.shape)) * size + [-10.4, -0.9, -10.4]
    d, _i = cKDTree(c).query(P, k=2)
    t = np.clip((d[:, 1] - d[:, 0]) / (size * 0.62), 0, 1)
    return (1 - (1 - t) ** 2.2).astype(np.float32)


def nets(f, g):                  # surface nets: a point in each cell the surface goes through, a face across each edge
    s = f < 0
    n = f.shape
    acc = np.zeros([k - 1 for k in n] + [3], np.float32)
    cnt = np.zeros([k - 1 for k in n], np.int16)
    corner = [(i, j, k) for i in (0, 1) for j in (0, 1) for k in (0, 1)]
    cut = lambda a, o: a[o[0]:n[0] - 1 + o[0], o[1]:n[1] - 1 + o[1], o[2]:n[2] - 1 + o[2]]
    for a in corner:
        for ax in range(3):
            if a[ax]:
                continue
            b = list(a)
            b[ax] = 1
            fa, fb = cut(f, a), cut(f, b)
            m = cut(s, a) != cut(s, b)
            t = np.where(m, fa / np.where(m, fa - fb, 1), 0)
            for k in range(3):
                acc[..., k] += np.where(m, a[k] + (t if k == ax else 0), 0)
            cnt += m
    has = cnt > 0
    idx = np.full(has.shape, -1, np.int64)
    idx[has] = np.arange(has.sum())
    base = np.stack(np.nonzero(has), -1)
    V = (base + acc[has] / cnt[has][:, None]) * g.s + g.lo
    F = []
    for ax in range(3):
        o = [0, 0, 0]
        o[ax] = 1
        a = s[tuple(slice(0, n[k] - o[k]) for k in range(3))]
        b = s[tuple(slice(o[k], n[k]) for k in range(3))]
        m = a != b
        u, w = (ax + 1) % 3, (ax + 2) % 3
        q = np.stack(np.nonzero(m), -1)
        ok = (q[:, u] > 0) & (q[:, w] > 0) & (q[:, u] < n[u] - 1) & (q[:, w] < n[w] - 1)
        q = q[ok]
        inside = a[tuple(q.T)]
        c = []
        for du, dw in ((0, 0), (-1, 0), (-1, -1), (0, -1)):
            t = q.copy()
            t[:, u] += du
            t[:, w] += dw
            c.append(idx[tuple(t.T)])
        c = np.stack(c, -1)
        c[~inside] = c[~inside][:, ::-1]
        # (the shorter diagonal)
        d0 = np.linalg.norm(V[c[:, 0]] - V[c[:, 2]], axis=1)
        d1 = np.linalg.norm(V[c[:, 1]] - V[c[:, 3]], axis=1)
        k = (d0 <= d1)[:, None]
        F.append(np.where(k, c[:, [0, 1, 2]], c[:, [1, 2, 3]]))
        F.append(np.where(k, c[:, [0, 2, 3]], c[:, [1, 3, 0]]))
    return V, np.vstack(F)


def tidy(V, F):                  # only the points in use; no face without an area
    F = F[(F[:, 0] != F[:, 1]) & (F[:, 1] != F[:, 2]) & (F[:, 2] != F[:, 0])]
    used, inv = np.unique(F, return_inverse=True)
    return V[used], inv.reshape(-1, 3), used


def floor_cut(V, F, y):          # cut off flat at this height, the lower part dropped
    d = V[:, 1] - y
    keep = (d[F] > 0).all(1)
    part = (d[F] > 0).any(1) & ~keep
    V = list(map(tuple, V))
    made = {}
    out = []

    def mid(a, b):
        k = (min(a, b), max(a, b))
        if k not in made:
            t = d[a] / (d[a] - d[b])
            made[k] = len(V)
            V.append(tuple(V[a][i] + (V[b][i] - V[a][i]) * t for i in range(3)))
        return made[k]
    for t in F[part]:
        up = [d[i] > 0 for i in t]
        while not (up[0] and not up[2]):
            t = np.roll(t, -1)
            up = up[1:] + up[:1]
        if up[1]:
            a, b = mid(t[1], t[2]), mid(t[0], t[2])
            out += [(t[0], t[1], a), (t[0], a, b)]
        else:
            out.append((t[0], mid(t[0], t[1]), mid(t[0], t[2])))
    F = np.vstack([F[keep], np.array(out, np.int64).reshape(-1, 3)])
    return tidy(np.array(V), F)[:2]


# Fewer faces, the shape kept (edges collapsed by their quadric error). weight: how much a face's shape matters.
def fewer(V, F, target, weight=None, longest=0.8):
    import heapq
    V = [list(map(float, p)) for p in V]
    nv = len(V)
    A = np.array(V)
    fn = np.cross(A[F[:, 1]] - A[F[:, 0]], A[F[:, 2]] - A[F[:, 0]])
    ar = np.linalg.norm(fn, axis=1)
    fn = fn / np.maximum(ar, 1e-12)[:, None]
    ar = ar * 0.5 * (1 if weight is None else weight)
    pl = np.column_stack([fn, -(fn * A[F[:, 0]]).sum(1)])
    iu = [(0, 0), (0, 1), (0, 2), (0, 3), (1, 1), (1, 2), (1, 3), (2, 2), (2, 3), (3, 3)]
    K = np.stack([pl[:, a] * pl[:, b] for a, b in iu], -1) * ar[:, None]
    Q = np.zeros((nv, 10))
    for k in range(3):
        np.add.at(Q, F[:, k], K)
    # an open edge stays where it is
    E = np.vstack([F[:, [0, 1]], F[:, [1, 2]], F[:, [2, 0]]])
    own = np.tile(np.arange(len(F)), 3)
    key = np.sort(E, 1)
    _u, first, cnt = np.unique(key, axis=0, return_index=True, return_counts=True)
    for e in first[cnt == 1]:
        a, b = E[e]
        d = A[b] - A[a]
        m = np.cross(d, fn[own[e]])
        l = np.linalg.norm(m)
        if l < 1e-9:
            continue
        m /= l
        p = np.append(m, -m @ A[a])
        k = np.array([p[i] * p[j] for i, j in iu]) * (d @ d) * 12.0
        Q[a] += k
        Q[b] += k
    Q = [list(q) for q in Q]
    faces = [list(map(int, f)) for f in F]
    of = [set() for _ in range(nv)]
    for i, f in enumerate(faces):
        for v in f:
            of[v].add(i)
    stamp = [0] * nv
    alive = len(faces)
    long2 = longest * longest

    def cost(a, b):
        q = [i + j for i, j in zip(Q[a], Q[b])]
        pa, pb = V[a], V[b]
        l2 = (pa[0] - pb[0]) ** 2 + (pa[1] - pb[1]) ** 2 + (pa[2] - pb[2]) ** 2
        a00, a01, a02, a03, a11, a12, a13, a22, a23, a33 = q
        e = 1e-7
        b00, b11, b22 = a00 + e, a11 + e, a22 + e
        mx = [(pa[i] + pb[i]) * 0.5 for i in range(3)]
        r0, r1, r2 = -a03 + e * mx[0], -a13 + e * mx[1], -a23 + e * mx[2]
        c00, c01, c02 = b11 * b22 - a12 * a12, a02 * a12 - a01 * b22, a01 * a12 - a02 * b11
        det = b00 * c00 + a01 * c01 + a02 * c02
        best = None
        tries = [mx, pa, pb]
        if det > 1e-16:
            c11, c12, c22 = b00 * b22 - a02 * a02, a01 * a02 - b00 * a12, b00 * b11 - a01 * a01
            p = [(c00 * r0 + c01 * r1 + c02 * r2) / det, (c01 * r0 + c11 * r1 + c12 * r2) / det, (c02 * r0 + c12 * r1 + c22 * r2) / det]
            if (p[0] - mx[0]) ** 2 + (p[1] - mx[1]) ** 2 + (p[2] - mx[2]) ** 2 < l2:
                tries = [p]
        for p in tries:
            x, y, z = p
            c = x * (a00 * x + 2 * (a01 * y + a02 * z + a03)) + y * (a11 * y + 2 * (a12 * z + a13)) + z * (a22 * z + 2 * a23) + a33
            if best is None or c < best[0]:
                best = (c, p)
        return max(best[0], 0) + 2e-6 * l2 + (1.0 if l2 > long2 else 0.0), best[1]

    heap = []

    def push(a, b):
        c, p = cost(a, b)
        heapq.heappush(heap, (c, a, b, stamp[a], stamp[b], p))
    for a, b in _u:
        push(int(a), int(b))
    while alive > target and heap:
        c, a, b, sa, sb, p = heapq.heappop(heap)
        if stamp[a] != sa or stamp[b] != sb or c >= 1.0:
            continue
        na = {v for f in of[a] for v in faces[f]}
        nb = {v for f in of[b] for v in faces[f]}
        both = of[a] & of[b]
        if len((na & nb) - {a, b}) != len(both):
            continue
        bad = False
        for v, other in ((a, b), (b, a)):
            for f in of[v]:
                if f in both:
                    continue
                t = faces[f]
                k = t.index(v)
                q, r = V[t[(k + 1) % 3]], V[t[(k + 2) % 3]]
                o = V[v]
                e1 = (q[0] - o[0], q[1] - o[1], q[2] - o[2])
                e2 = (r[0] - o[0], r[1] - o[1], r[2] - o[2])
                g1 = (q[0] - p[0], q[1] - p[1], q[2] - p[2])
                g2 = (r[0] - p[0], r[1] - p[1], r[2] - p[2])
                n0 = (e1[1] * e2[2] - e1[2] * e2[1], e1[2] * e2[0] - e1[0] * e2[2], e1[0] * e2[1] - e1[1] * e2[0])
                n1 = (g1[1] * g2[2] - g1[2] * g2[1], g1[2] * g2[0] - g1[0] * g2[2], g1[0] * g2[1] - g1[1] * g2[0])
                l0 = math.sqrt(n0[0] ** 2 + n0[1] ** 2 + n0[2] ** 2)
                l1 = math.sqrt(n1[0] ** 2 + n1[1] ** 2 + n1[2] ** 2)
                far = max(g1[0] ** 2 + g1[1] ** 2 + g1[2] ** 2, g2[0] ** 2 + g2[1] ** 2 + g2[2] ** 2)
                if n0[0] * n1[0] + n0[1] * n1[1] + n0[2] * n1[2] < 0.35 * l0 * l1 or l1 < 0.09 * far:
                    bad = True
                    break
            if bad:
                break
        if bad:
            continue
        V[a] = list(p)
        Q[a] = [i + j for i, j in zip(Q[a], Q[b])]
        for f in both:
            for v in faces[f]:
                of[v].discard(f)
            faces[f] = None
            alive -= 1
        for f in of[b]:
            t = faces[f]
            t[t.index(b)] = a
            of[a].add(f)
        of[b] = set()
        stamp[a] += 1
        stamp[b] += 1
        for v in {v for f in of[a] for v in faces[f]} - {a}:
            push(a, v)
    F = np.array([f for f in faces if f], np.int64)
    return tidy(np.array(V), F)[:2]


# ---------------------------------------------------------------- what is seen

class Part:                      # points and faces of one surface as they go to the game
    def __init__(self):
        self.p, self.n, self.c, self.u, self.w, self.f, self.many = [], [], [], [], [], [], 0

    def add(self, p, n, c, u, w, f):
        p = np.asarray(p, np.float32).reshape(-1, 3)
        k = len(p)
        for own, v, m in ((self.p, p, 3), (self.n, n, 3), (self.c, c, 4), (self.u, u, 2), (self.w, w, 2)):
            own.append(np.broadcast_to(np.asarray(v, np.float32), (k, m)))
        self.f.append(np.asarray(f, np.int32).reshape(-1, 3) + self.many)
        self.many += k

    def faces(self):
        return sum(len(f) for f in self.f)

    def write(self, name):
        import json
        a = [np.vstack(v) for v in (self.p, self.n, self.c, self.u, self.w)]
        f = np.vstack(self.f)[:, [0, 2, 1]]       # (the engine's front is clockwise)
        with open(os.path.join(WORK, name + ".bin"), "wb") as o:
            head = json.dumps({"points": len(a[0]), "faces": len(f)}).encode()
            o.write(np.int32(len(head)).tobytes() + head)
            for v in a:
                o.write(v.astype("<f4").tobytes())
            o.write(f.astype("<i4").tobytes())
        print("  %s: %d points, %d faces" % (name, len(a[0]), len(f)), flush=True)


def normals(p, f):
    n = np.zeros((len(p), 3))
    c = np.cross(p[f[:, 1]] - p[f[:, 0]], p[f[:, 2]] - p[f[:, 0]])
    for k in range(3):
        np.add.at(n, f[:, k], c)
    return n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-12)


def sheet(rows, cols, loop=False):      # faces of a grid of points, row by row
    i, j = np.meshgrid(np.arange(rows - 1), np.arange(cols if loop else cols - 1), indexing="ij")
    k = (j + 1) % cols
    a, b, c, d = i * cols + j, i * cols + k, (i + 1) * cols + k, (i + 1) * cols + j
    return np.vstack([np.stack([a, b, c], -1).reshape(-1, 3), np.stack([a, c, d], -1).reshape(-1, 3)])


# How open to the light a point is: the room left around it at four distances.
def openness(g, f, p, n):
    dark = np.zeros(len(p))
    for d, k in ((0.10, 0.9), (0.25, 0.8), (0.55, 0.6), (1.1, 0.5)):
        dark += k * np.clip((d - g.at(f, p + n * d)) / d, 0, 1.2)
    return np.clip(1.08 - 0.42 * dark, 0.30, 1.0)


# The heap itself: every face lies in one or two flat maps of the texture, each turned its own way, so that nothing is stretched and
# no repeat shows; where two meet, the higher sock lies on top (the shader does that).
def heap_part(g, d, whole):
    from scipy.sparse import coo_matrix
    from scipy.sparse.csgraph import connected_components
    from scipy.spatial import cKDTree
    hole = np.minimum(np.minimum(d["tun"] - 0.065, d["bur"] - 0.045), d["cham"])
    V, F = nets(np.maximum(d["heap"], -hole), g)
    m = V[F].mean(1)
    lined = (np.minimum(g.at(d["tun"], m) - 0.065, g.at(d["bur"], m) - 0.045) < 0.05) & (g.at(d["cham"], m) > -0.06) & (g.at(d["heap"], m) < -0.06)
    V, F, _ = tidy(V, F[~lined])
    V, F = floor_cut(V, F, -0.04)
    _n, lab = connected_components(coo_matrix((np.ones(len(F) * 2), (np.r_[F[:, 0], F[:, 1]], np.r_[F[:, 1], F[:, 2]])), shape=(len(V), len(V))))
    F = F[np.bincount(lab[F[:, 0]])[lab[F[:, 0]]] > 1000]       # (no crumbs on the floor)
    V, F, _ = tidy(V, F)
    print("  heap: %d faces before" % len(F), flush=True)
    V, F = fewer(V, F, 11500, longest=0.75)
    n = normals(V, F)
    n2 = g.slope(np.maximum(d["heap"], -hole), V, 0.13)
    n = n * 0.6 + n2 * 0.4
    n /= np.linalg.norm(n, axis=1, keepdims=True)
    inside = np.hypot(V[:, 0], V[:, 2]) < 2.6
    inside &= V[:, 1] < 3.2
    lit = openness(g, whole, V, n)
    fold = np.minimum(g.at(d["pil"], V) * 0.75 + 0.42, g.at(d["fine"], V) * 0.4 + 0.72)
    lit = np.where(inside, 0.52 + 0.45 * lit, lit * np.clip(fold, 0.55, 1.0))
    # the maps' middles, spread evenly
    rng = np.random.default_rng(5)
    mids = [int(np.argmax(V[:, 1]))]
    far = np.full(len(V), 1e9)
    while True:
        far = np.minimum(far, np.linalg.norm(V - V[mids[-1]], axis=1))
        k = int(np.argmax(far))
        if far[k] < 2.1:
            break
        mids.append(k)
    C = V[mids]
    print("  %d maps" % len(C))
    tree = cKDTree(V)
    ux, uy = [], []
    for c in C:
        w = n[tree.query_ball_point(c, 1.3)].sum(0)
        w /= np.linalg.norm(w)
        a = np.cross(w, [0.31, 0.2, 0.93])
        a /= np.linalg.norm(a)
        b = np.cross(w, a)
        t = rng.uniform(0, 2 * math.pi)
        ux.append((a * math.cos(t) + b * math.sin(t)) / SPREAD)
        uy.append((b * math.cos(t) - a * math.sin(t)) / SPREAD)
    ux, uy, off = np.array(ux), np.array(uy), rng.uniform(0, 1, (len(C), 2))
    D = np.linalg.norm(V[:, None] - C[None], axis=2)
    # (a face takes the two nearest of its three corners together)
    S = D[F].sum(1) + 1.5 * D[F].max(1)
    o = np.argsort(S, 1)[:, :2]
    o = np.sort(o, 1)
    A, B = o[:, 0], o[:, 1]
    band = 0.55
    T = np.clip(0.5 + (D[F, B[:, None]] - D[F, A[:, None]]) / (2 * band), 0, 1)
    allA, allB = (T >= 1).all(1), (T <= 0).all(1)
    A, B = np.where(allB, B, A), np.where(allA, A, B)
    T = np.where((allA | allB)[:, None], 1.0, T)
    key = np.stack([F.ravel(), np.repeat(A, 3), np.repeat(B, 3)], 1)
    uq, inv = np.unique(key, axis=0, return_inverse=True)
    inv = inv.reshape(-1)
    t = np.zeros(len(uq))
    t[inv] = T.ravel()
    v, a, b = uq.T
    calm = smooth(-0.5, 0.9, soft_noise(V[:, 0] + V[:, 1], V[:, 2] - V[:, 1], 3.0, 8)) * (1 - inside * 0.7)
    uv = lambda k: np.stack([((V[v] - C[k]) * ux[k]).sum(1), ((V[v] - C[k]) * uy[k]).sum(1)], 1) + off[k]
    p = Part()
    p.add(V[v], n[v], np.stack([lit[v], t, calm[v], np.ones(len(v))], 1), uv(a), uv(b), inv.reshape(-1, 3))
    return p, V, F, n


# A curve's frame for things swept along a passage: middle line in the plan, a unit step along it and to its side.
def along(line, step):
    d = np.r_[0, np.cumsum(np.hypot(*np.diff(line, axis=0).T))]
    k = max(2, int(round(d[-1] / step)) + 1)
    s = np.linspace(0, d[-1], k)
    p = np.stack([np.interp(s, d, line[:, i]) for i in (0, 1)], 1)
    t = np.gradient(p, axis=0)
    t /= np.linalg.norm(t, axis=1, keepdims=True)
    return p, t, s


def arch(n, half_w, high, r, off):      # a passage's outline from the floor up and over to the floor: side, height, how far round
    w, h, q = half_w + off, high + off, r + off
    c = [(-w, -0.045), (-w, h - q)]
    c += [(-(w - q) - q * math.cos(a), h - q + q * math.sin(a)) for a in np.linspace(0, math.pi / 2, 12)[1:]]
    c += [(-x, y) for x, y in c[::-1]]
    c = np.array(c)
    s = np.r_[0, np.cumsum(np.hypot(*np.diff(c, axis=0).T))]
    t = np.linspace(0, s[-1], n)
    return np.stack([np.interp(t, s, c[:, 0]), np.interp(t, s, c[:, 1])], 1), t


# A giant sock around a passage: its inside from `start` meters along the line to its mouth, over its rolled edge, and its outside a
# little way back into the heap. look: 1 the tunnel's cuff, 2 its worn-through toes, 3 the burrow's.
def tube(part, line, size, wall, start, back, look, n, step, folds, g, whole, seed):
    rng = np.random.default_rng(seed)
    p, t, s = along(line, step)
    keep = s >= start
    p, t, s = p[keep], t[keep], s[keep]
    end = s[-1]
    inner = 3
    rows = []                    # middle, direction, offset from the passage's own outline, meters from the mouth, shade
    for off, out in ((0.38, 0.30), (0.29, 0.07), (0.11, -0.03)):      # a rolled edge in the chamber
        rows.append((p[0] + t[0] * out, t[0], off * (1 if look < 3 else 0.9), s[0] - end, 0.8))
    for i in range(len(s)):
        rows.append((p[i], t[i], (folds if i % 2 else 0.0) * smooth(0.3, 0.7, end - s[i]) + 0.004, s[i] - end, 0.72 if i % 2 else 0.95))
    e = t[-1]
    r = wall / 2
    for a in (45, 90, 135):
        rows.append((p[-1] + e * r * 0.9 * math.sin(math.radians(a)), e, r - r * math.cos(math.radians(a)), r * a / 57.3, 1.0))
    q, tq, sq = along(line, 0.01)
    at = np.r_[0.04, 0.12, 0.25, 0.42, 0.65, 0.95, np.arange(1.2, back, 0.24)] if look == 2 else np.arange(0.0, back, 0.155)
    for i, b in enumerate(at):
        j = max(len(sq) - 1 - int(round(b / 0.01)), 0)
        puff = 0.035 * math.sin(i * 1.9 + seed) if look == 1 else 0.02 * math.sin(i * 1.7)
        if look == 1:
            puff += 0.05 * smooth(3.4, 4.2, i)       # (the leg is a little fuller than the cuff)
        if look == 2:
            puff = toes(b) - wall + (0.02 * math.sin(b * 9) if b > 1 else 0)
        rows.append((q[j], tq[j], wall + puff, 0.12 + b, 0.95 - 0.12 * (math.sin(i * 1.9 + seed) < -0.4)))
    P, U, C = [], [], []
    first = len(s) + inner
    for k, (c, d, off, m, lit) in enumerate(rows):
        a, w = arch(n, *size, off)
        rag = 0.0
        if look == 2 and k >= first - 1 and k <= first + 3:      # (a hole's edge is never even)
            rag = 0.055 * np.sin(np.arange(n) * 2.1 + 0.5) + rng.uniform(-0.03, 0.03, n)
        side = np.array([d[1], -d[0]])
        x = c[0] + side[0] * a[:, 0] + d[0] * rag
        z = c[1] + side[1] * a[:, 0] + d[1] * rag
        P.append(np.stack([x, a[:, 1], z], 1))
        U.append(np.stack([w - w[-1] / 2, np.full(n, m)], 1))
        C.append(np.full(n, lit))
    P, U, C = np.vstack(P), np.vstack(U), np.concatenate(C)
    f = sheet(len(rows), n)
    nn = normals(P, f)
    if nn[(inner + len(s) // 2) * n + n // 2][1] > 0:                      # the inside looks inward
        f = f[:, [0, 2, 1]]
        nn = -nn
    outer = np.repeat(np.arange(len(rows)) >= first + 2, n)
    lit = C * np.where(outer, openness(g, whole, P + nn * 0.05, nn), 0.92)
    deep = np.repeat(np.array([r[3] for r in rows]), n)
    part.add(P, nn, np.stack([lit, np.where(outer, 1.0, 0.0), np.zeros(len(P)), np.ones(len(P))], 1), U, np.stack([np.full(len(P), look), deep], 1), f)
    if look == 2:                # a few threads hang out of the hole
        for k in range(9):
            j = int(rng.integers(1, n - 1))
            a = P[(first + 1) * n + j]
            d3 = np.array([e[0], 0, e[1]])
            inward = np.array([0, 0.75, 0]) + p[-1][0] * np.array([1, 0, 0]) + p[-1][1] * np.array([0, 0, 1]) - a
            inward[0] = 0 if abs(e[0]) > 0.9 else inward[0]
            inward /= np.linalg.norm(inward)
            long = rng.uniform(0.14, 0.34)
            pts = [a + inward * long * q * 0.55 + d3 * 0.05 * math.sin(q * 3) - np.array([0, 1, 0]) * long * 0.7 * q * q for q in np.linspace(0, 1, 5)]
            rope(part, pts, 0.016, 0.009, 3, (2, 0.1), 0.95)


def rope(part, pts, r0, r1, sides, look, lit):      # a thread or a tassel: thin, round, closed at its end
    pts = np.array(pts)
    t = np.gradient(pts, axis=0)
    t /= np.maximum(np.linalg.norm(t, axis=1, keepdims=True), 1e-9)
    ref = np.array([0.0, 1, 0]) if abs(t[0][1]) < 0.8 else np.array([1.0, 0, 0])
    P, N, U = [], [], []
    s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(pts, axis=0), axis=1))]
    for i, p in enumerate(pts):
        a = np.cross(t[i], ref)
        a /= np.linalg.norm(a)
        b = np.cross(t[i], a)
        r = r0 + (r1 - r0) * i / (len(pts) - 1)
        for k in range(sides):
            q = 2 * math.pi * k / sides
            v = a * math.cos(q) + b * math.sin(q)
            P.append(p + v * r)
            N.append(v)
            U.append((k * 0.05, s[i]))
    f = sheet(len(pts), sides, True)
    k = (len(pts) - 1) * sides
    f = np.vstack([f, [[k, k + i, k + i + 1] for i in range(1, sides - 1)], [[0, i + 1, i] for i in range(1, sides - 1)]])
    P, N = np.array(P), np.array(N)
    c = np.cross(P[f[0][1]] - P[f[0][0]], P[f[0][2]] - P[f[0][0]])
    if c @ N[f[0][0]] < 0:
        f = f[:, [0, 2, 1]]
    part.add(P, N, [lit, 1, 0, 1], np.array(U), look, f)


# The slide: one giant scarf from the top down the south face, fringe at both its ends.
def scarf(part, g, whole):
    z = np.linspace(-0.62, END, 450)
    y = slide_y(z) + 0.0
    s = np.r_[0, np.cumsum(np.hypot(np.diff(z), np.diff(y)))]
    rows = 62
    # (closer together where it bends)
    bend = np.abs(np.gradient(np.arctan2(np.gradient(y), np.gradient(z)), s))
    w = np.cumsum(0.55 + np.minimum(bend, 1.2))
    at = np.interp(np.linspace(w[0], w[-1], rows), w, s)
    zs, ys = np.interp(at, s, z), np.interp(at, s, y)
    x = np.array([-1.0, -0.985, -0.9, -0.6, -0.2, 0.2, 0.6, 0.9, 0.985, 1.0])
    hi = np.array([-0.04, 0.055, 0.092, SCARF, SCARF, SCARF, SCARF, 0.092, 0.055, -0.04])
    P, U, L = [], [], []
    for i in range(rows):
        a, b = max(i - 1, 0), min(i + 1, rows - 1)
        t = np.array([zs[b] - zs[a], ys[b] - ys[a]])
        t /= np.hypot(*t)
        wide = 0.79 + 0.030 * math.sin(at[i] * 1.7) + 0.018 * math.sin(at[i] * 4.1 + 1)
        shift = 0.045 * math.sin(at[i] * 0.9 + 2)
        lift = hi + np.where(np.abs(x) < 0.95, 0.016 * np.sin(x * 3 + at[i] * 3.7) + 0.012 * np.sin(x * 7 - at[i] * 2.1) + 0.014 * x * x, 0.022 * np.sin(at[i] * 3.1 + x * 2))
        P.append(np.stack([x * wide + shift, ys[i] + lift * t[0], zs[i] - lift * t[1]], 1))
        U.append(np.stack([x * 0.78, np.full(len(x), at[i])], 1))
        L.append(np.where(np.abs(x) > 0.99, 0.45, 0.97))
    k = len(x)
    # its two cut ends go down to the floor
    for i in (0, -1):
        q = P[i].copy()
        q[:, 1] = np.minimum(q[:, 1] - 0.09, q[:, 1])
        if i == 0:
            P.insert(0, q); U.insert(0, U[0].copy()); L.insert(0, np.full(k, 0.5))
        else:
            P.append(q); U.append(U[-1].copy()); L.append(np.full(k, 0.5))
    P, U, L = np.vstack(P), np.vstack(U), np.concatenate(L)
    f = sheet(rows + 2, k)
    n = normals(P, f)
    if n[k * 20 + 4][1] < 0:
        f = f[:, [0, 2, 1]]
        n = -n
    part.add(P, n, np.stack([L, np.ones(len(P)), np.zeros(len(P)), np.ones(len(P))], 1), U, np.stack([np.zeros(len(P)), U[:, 1]], 1), f)
    rng = np.random.default_rng(21)
    for end, sgn, i in ((END, 1, -1), (-0.62, -1, 0)):
        for j in range(13):
            q = (j + 0.5) / 13 * 2 - 1
            a = np.array([q * 0.75, (ys[i] if i else 8.0) + 0.045, end - sgn * 0.02])
            long = rng.uniform(0.30, 0.40)
            sway = rng.uniform(-0.10, 0.10)
            pts = [a + np.array([sway * v * v, -0.018 * v, sgn * long * v]) for v in np.linspace(0, 1, 4)]
            for v in pts:
                v[1] = max(v[1], 0.024) if i else v[1]
            rope(part, pts, 0.028, 0.040, 4, (0, 100.0 if j % 2 else 101.0), 0.9)


LOUD = [0, 1, 14, 15, 16, 18, 20, 22, 24, 28, 30, 31]      # stripes and clear colors: readable from across the hall
BRIGHT = [5, 7, 8, 9, 10, 12, 14, 15, 16, 17, 18, 20, 21, 22, 23, 24, 25, 26, 28, 31, 0, 1, 2]


def atlas_uv(i, u, v):
    return np.stack([((i % 2) + np.clip(u, 0.002, 0.998)) * 0.5, ((i // 2) + np.clip(v / 1.05 * 0.5 + 0.5, 0.02, 0.98)) / 16.0], -1)


# A sock lying on the heap, over its folds. False if it would hang into a way through or over the slide.
def lay(part, g, f, soft, d, i, mid, turn, w, thick, rng, cols, rows, ways, off_paths=False):
    sort = SOCKS[i][0]
    long = SORTS[sort][0]
    pts, a, s = line(sort, SORTS[sort][2] + rng.uniform(-40, 10), rng.uniform(0.05, 0.25), rng)
    mir = rng.choice([-1.0, 1.0])
    at = np.unique(np.r_[np.linspace(0, s[-1], rows), np.clip((SORTS[sort][1] * long + np.array([-0.2, 0.2])), 0, s[-1])])
    cx, cy, ca = np.interp(at, s, pts[:, 0]), np.interp(at, s, pts[:, 1]), np.interp(at, s, a)
    t = np.array([-1, -0.72, 0, 0.72, 1.0]) if cols == 5 else np.array([-1, -0.86, -0.45, 0, 0.45, 0.86, 1.0])
    prof = np.array([0, 0.80, 1, 0.80, 0]) if cols == 5 else np.array([0, 0.70, 0.97, 1, 0.97, 0.70, 0])
    X, Y, H, UU, VV = [], [], [], [], []
    for k in range(len(at)):
        u = at[k] / long
        hw = np.where(t > 0, half(sort, np.array(u), 1.0), half(sort, np.array(u), -1.0))
        X.append(cx[k] + t * hw * math.sin(ca[k]))
        Y.append(cy[k] - t * hw * math.cos(ca[k]))
        H.append(prof * (0.85 if k == 0 else 1.0))
        UU.append(np.full(cols, u))
        VV.append(t)
    for ang in ((30, 54, 74, 88) if cols == 7 else (35, 64, 86)):       # the round toes
        q = math.radians(ang)
        o = 0.40 * math.sin(q)
        hw = half(sort, np.array(0.98), 1.0) * math.cos(q)
        X.append(cx[-1] + o * math.cos(ca[-1]) + t * hw * math.sin(ca[-1]))
        Y.append(cy[-1] + o * math.sin(ca[-1]) - t * hw * math.cos(ca[-1]))
        H.append(prof * math.cos(q) ** 0.5)
        UU.append(np.full(cols, (at[-1] + o) / long))
        VV.append(t * math.cos(q))
    X, Y, H = np.array(X), np.array(Y) * mir, np.array(H)
    X, Y = X - (cx.min() + cx.max()) / 2, Y - mir * (cy.min() + cy.max()) / 2
    n = g.slope(soft, mid[None], 0.3)[0]
    e = np.cross(n, [math.cos(turn), 0.0, math.sin(turn)])
    e /= np.linalg.norm(e)
    b = np.cross(n, e)
    P0 = mid + w * (X[..., None] * e + Y[..., None] * b)
    # down on it from above
    h = np.arange(0.75, -1.15, -0.045)
    q = P0[:, :, None] + h[:, None] * n
    val = g.at(f, q.reshape(-1, 3)).reshape(q.shape[:3])
    val = np.minimum(val, q[..., 1])                  # (the floor is there as well)
    hit = val < 0
    k = np.where(hit.any(2), hit.argmax(2), len(h) - 1)
    k = np.maximum(k, 1)
    r, c = np.indices(k.shape)
    v0, v1 = val[r, c, k - 1], val[r, c, k]
    y = h[k - 1] - 0.045 * np.clip(v0 / np.maximum(v0 - v1, 1e-6), 0, 1)
    y = np.where(hit.any(2), y, -1.2)
    if hit[..., 0].any():
        return False
    for _r in range(14):                               # it bridges the creases, as cloth does
        m = y.copy()
        m[1:-1] = (y[2:] + y[:-2]) / 2
        m2 = y.copy()
        m2[:, 1:-1] = (y[:, 2:] + y[:, :-2]) / 2
        y = np.maximum(y, np.maximum(m, m2) - 0.012)
    base = P0 + y[..., None] * n
    if y.max() - y.min() > 1.3 * w * long * 0.5:
        return False
    p2 = base.reshape(-1, 3)
    if g.at(ways, p2).min() < 0.16:
        return False
    if ((np.abs(p2[:, 0]) < 0.86) & (p2[:, 2] > -0.75)).any():
        return False
    if off_paths and nd.map_coordinates(d["trail"], [(p2[:, 0] - g.lo[0]) / g.s, (p2[:, 2] - g.lo[2]) / g.s], order=1).max() > 0.45:
        return False                                   # (a big one across a path: feet would sink into it)
    fa = sheet(len(base), cols)
    nn = normals(p2, fa)
    if (nn @ n).sum() < 0:
        fa = fa[:, [0, 2, 1]]
        nn = -nn
    HH = H.reshape(-1)
    pos = p2 + nn * (thick * HH - 0.022 * (HH < 0.01))[:, None]
    nn2 = normals(pos, fa)
    lit = np.where(HH < 0.01, 0.42, 1.0) * np.clip(openness(g, f, pos + n * 0.05, nn2) * 1.05, 0.45, 1.0)
    uv = atlas_uv(i, np.concatenate(UU), np.concatenate(VV))
    part.add(pos, nn2, np.stack([lit, np.ones(len(lit)), np.zeros(len(lit)), np.ones(len(lit))], 1), uv, [0, 0], fa)
    # its cuff's opening: a dark slit, a lip above it
    top = pos[:cols]
    deep = (pos[cols:2 * cols] - top)
    deep /= np.maximum(np.linalg.norm(deep, axis=1, keepdims=True), 1e-9)
    q = np.vstack([top, top - nn[:cols] * (thick * H[0] * 0.45)[:, None] + deep * 0.03, p2[:cols] - nn[:cols] * 0.02 - deep * 0.015])
    fb = sheet(3, cols)
    nb = np.repeat((-deep.mean(0))[None], len(q), 0)
    if np.cross(q[fb[2][1]] - q[fb[2][0]], q[fb[2][2]] - q[fb[2][0]]) @ nb[0] < 0:
        fb = fb[:, [0, 2, 1]]
    lit = np.repeat([0.75, 0.20, 0.42], cols)
    part.add(q, nb, np.stack([lit, np.ones(len(lit)), np.zeros(len(lit)), np.ones(len(lit))], 1), np.tile(atlas_uv(i, np.full(cols, 0.01), t), (3, 1)), [0, 0], fb)
    return True


# A sock that sticks out of the heap: its foot in the air ("foot"), or its open cuff.
def stand(part, i, root, out, lean, w, rng, how):
    sort = SOCKS[i][0]
    long, uh, bend, _c = SORTS[sort]
    pts, a, s = line(sort, bend + rng.uniform(-18, 8), rng.uniform(0.04, 0.16), rng)
    out = out / np.linalg.norm(out)
    side = np.cross(out, lean)
    side /= np.linalg.norm(side)
    third = np.cross(side, out)
    sides = 8
    if how == "foot":
        first = uh * long - rng.uniform(0.75, 1.15)
        at = np.unique(np.r_[np.linspace(first, s[-1], 8), uh * long - 0.2, uh * long + 0.2])
    else:
        at = np.linspace(0, 1.75, 6)
    cx, cy, ca = np.interp(at, s, pts[:, 0]), np.interp(at, s, pts[:, 1]), np.interp(at, s, a)
    rows = [(cx[k], cy[k], ca[k], 1.0, at[k] / long, 1.0) for k in range(len(at))]
    if how == "foot":
        for ang in (35, 62, 86):
            q = math.radians(ang)
            o = 0.40 * math.sin(q)
            rows.append((cx[-1] + o * math.cos(ca[-1]), cy[-1] + o * math.sin(ca[-1]), ca[-1], math.cos(q), (at[-1] + o) / long, 1.0))
        ox, oy = cx[0], cy[0]
        sgn = 1.0
    else:                         # the cuff is up: run it backwards, its inside dark
        rows = [(cx[0] + 0.42, cy[0], ca[0], 0.62, 0.02, 0.16), (cx[0] + 0.10, cy[0], ca[0], 0.84, 0.02, 0.40), (cx[0], cy[0], ca[0], 0.93, 0.004, 0.85)] + rows
        ox, oy = cx[-1], cy[-1]
        sgn = -1.0
    P, U, L = [], [], []
    ph = np.arange(sides) / sides * 2 * math.pi
    for (x, y, an, k, u, lit) in rows:
        hw = np.where(np.cos(ph) > 0, half(sort, np.array(min(u, 1.0)), 1.0), half(sort, np.array(min(u, 1.0)), -1.0)) * k
        if how != "foot" and u < 0.05:
            hw = hw * 1.08
        px = x + np.cos(ph) * hw * math.sin(an) - ox
        py = y - np.cos(ph) * hw * math.cos(an) - oy
        pz = np.sin(ph) * 0.34 * k * (1.25 if how != "foot" and u < 0.05 else 1.0)
        P.append(root + w * (px[:, None] * out * sgn + py[:, None] * third + pz[:, None] * side))
        U.append(atlas_uv(i, np.full(sides, u), np.cos(ph)))
        L.append(np.full(sides, lit))
    P, U, L = np.vstack(P), np.vstack(U), np.concatenate(L)
    far = np.linalg.norm(P - root, axis=1)
    P[:, 1] -= (0.32 if how == "foot" else 0.75) * far * far / (w * 3.2) * (0.5 if how == "foot" else 1.0)
    f = sheet(len(rows), sides, True)
    n = normals(P, f)
    k = (len(rows) - 3) * sides
    c = P[k:k + sides].mean(0)
    if ((P[k:k + sides] - c) * n[k:k + sides]).sum() < 0:
        f = f[:, [0, 2, 1]]
        n = -n
    if how == "foot":
        e = (len(rows) - 1) * sides
    else:
        e = 0
    cap = [[e, e + j, e + j + 1] for j in range(1, sides - 1)]
    want = (P[e] - root) if how == "foot" else out
    if np.cross(P[cap[0][1]] - P[cap[0][0]], P[cap[0][2]] - P[cap[0][0]]) @ want < 0:
        cap = [[a, c, b] for a, b, c in cap]
    f = np.vstack([f, cap])
    low = (P - root) @ out / w
    L = L * (0.55 + 0.45 * smooth(0.0, 0.7, low))
    part.add(P, n, np.stack([L, np.ones(len(L)), np.zeros(len(L)), np.ones(len(L))], 1), U, [0, 0], f)


def socks_part(g, d, whole, V, F, n):
    rng = np.random.default_rng(31)
    part = Part()
    ways = np.minimum(np.minimum(d["tun"], d["bur"]), d["cham"])
    soft = nd.gaussian_filter(np.minimum(whole, g.y), 0.35 / g.s)
    seen = np.minimum(whole, g.y)
    m = V[F].mean(1)
    area = np.linalg.norm(np.cross(V[F[:, 1]] - V[F[:, 0]], V[F[:, 2]] - V[F[:, 0]]), axis=1)
    outside = (np.hypot(m[:, 0], m[:, 2]) > 2.6) | (m[:, 1] > 4)
    tr = lambda p: float(nd.map_coordinates(d["trail"], [[(p[0] - g.lo[0]) / g.s], [(p[2] - g.lo[2]) / g.s]], order=1)[0])
    had = []
    count = {}

    def spots(n, ok):
        q = m[rng.choice(len(m), n, p=area * outside / (area * outside).sum())]
        return [p for p in q if ok(p)]

    def many(name, number, w0, w1, thick, cols, rows, apart, pick, where):
        done = 0
        for p in where:
            if done >= number:
                break
            w = rng.uniform(w0, w1)
            i = int(rng.choice(pick))
            long = SORTS[SOCKS[i][0]][0]
            if long > 6:
                w *= 0.85
            r = w * long * 0.5
            if any(np.linalg.norm(p - q) < (r + o) * (apart if i != j else apart + 0.7) for q, o, j in had):
                continue
            t = tr(p)
            if t > 0.05 and (w > 0.30 or p[1] < 0.3 or any(np.linalg.norm(p - q) < (r + o) * 0.95 for q, o, _j in had)):
                continue                       # (on a path they lie singly: nobody's feet sink in)
            th = w * thick * (1 - 0.45 * t)
            if t > 0.05:
                th = min(th, 0.024)
            if lay(part, g, seen, soft, d, i, p, rng.uniform(0, 2 * math.pi), w, th, rng, cols, rows, ways, w > 0.30):
                had.append((p, r, i))
                done += 1
        count[name] = done
    high = spots(5000, lambda p: 3.0 < p[1] < 7.2 and tr(p) < 0.02)
    south = [p for p in high if p[2] > 0.3] + high     # (the side everybody comes in from first)
    many("huge", 11, 0.62, 0.80, 0.24, 7, 13, 0.80, LOUD, south)
    many("giants", 12, 0.42, 0.50, 0.25, 7, 11, 0.90, BRIGHT, spots(600, lambda p: 1.0 < p[1] < 6.9 and tr(p) < 0.02))
    many("large", 44, 0.25, 0.32, 0.25, 5, 9, 0.62, BRIGHT, spots(2500, lambda p: p[1] > 0.25))
    every = list(range(len(SOCKS)))
    many("small", 44, 0.17, 0.225, 0.26, 5, 7, 0.55, every, spots(4000, lambda p: p[1] > 0.1))
    # those that rolled down lie round its foot
    foot = []
    for _k in range(1500):
        a = rng.uniform(0, 2 * math.pi)
        r = np.interp(np.mod(np.degrees(a), 360) / 45, np.arange(9), np.r_[FOOT, FOOT[0]]) + abs(rng.normal(0, 0.55)) - 0.25
        q = np.array([math.sin(a) * r, 0.02, math.cos(a) * r])
        if max(abs(q[0]), abs(q[2])) < 9.75 and not (abs(q[2]) < 1.5 and abs(q[0]) > 6) and np.hypot(q[0] - 3.2, q[2] - 7.8) > 1.1 and np.hypot(q[0] + 0.95, q[2] + 7.6) > 1.1:
            foot.append(q)
    many("foot", 30, 0.17, 0.25, 0.26, 5, 7, 0.75, every, foot)
    # socks that stick out
    done = 0
    for p in spots(3000, lambda p: p[1] > 0.7 and tr(p) < 0.02 and abs(p[0]) > (2.0 if p[2] > 0 else 0)):
        if done >= 20:
            break
        if any(np.linalg.norm(p - q) < 1.5 for q in [h[0] for h in had if h[2] < 0]) or g.at(ways, p[None])[0] < 0.7:
            continue
        nn = g.slope(soft, p[None], 0.3)[0]
        out = nn * 0.75 + np.array([rng.uniform(-0.3, 0.3), rng.uniform(0.35, 0.9), rng.uniform(-0.3, 0.3)])
        how = "foot" if done % 4 < 3 else "cuff"
        w = rng.uniform(0.24, 0.36)
        lean = rng.normal(size=3)
        stand(part, int(rng.choice(BRIGHT)), p - out / np.linalg.norm(out) * 0.10, out, lean, w, rng, how)
        had.append((p, 0.2, -1))
        done += 1
    count["standing"] = done
    print("  socks:", count)
    return part


def build():
    t0 = time.time()
    os.makedirs(WORK, exist_ok=True)
    say = lambda w: print("%.0f s: %s" % (time.time() - t0, w), flush=True)
    g = Grid(0.15)
    d = fields(g)
    say("shape")
    ways = np.minimum(np.minimum(d["tun"], d["bur"]), d["cham"])
    whole = np.maximum(np.minimum(d["heap"], d["shell"]), -ways)
    heap, V, F, n = heap_part(g, d, whole)
    say("heap")
    knit = Part()
    scarf(knit, g, whole)
    a, b = knit.faces(), 0
    for sgn, look in ((-1, 1), (1, 2)):
        x = np.linspace(1.0, TUNNEL[3], 100) * sgn
        tube(knit, np.stack([x, np.zeros(100)], 1), TUNNEL[:3], 0.16 if look == 1 else 0.06, 0.40, 2.1 if look == 1 else 2.5, look, 13, 0.29, 0.045, g, whole, 3 + look)
    for p, s0 in ((BURROW_N, 0.10), (BURROW_S, 0.14)):
        tube(knit, spline(p), BURROW, 0.11, s0, 1.4, 3, 9, 0.33, 0.02, g, whole, 9)
    say("scarf and tubes (%d and %d)" % (a, knit.faces() - a))
    socks = socks_part(g, d, whole, V, F, n)
    say("socks")
    for p, name in ((heap, "heap"), (knit, "knit"), (socks, "socks")):
        p.write(name)
    print("  seen in all: %d faces" % (heap.faces() + knit.faces() + socks.faces()))
    # the solid
    x0, z0 = g.x[:, 0, :], g.z[:, 0, :]
    lane = smooth(0.95, 0.80, np.abs(x0)) * smooth(-0.75, -0.55, z0) * smooth(END + 0.15, END - 0.05, z0)
    firm = d["firm"] - ((SCARF - 0.005) * 0.85 * lane + 0.012 * d["trail"] * (1 - lane))[:, None, :]
    ways = np.minimum(ways, d["bur"] - 0.022)         # (a little room to spare: thinning the faces out costs a centimeter or two)
    solid = np.maximum(np.maximum(np.minimum(firm, d["shell"]), -ways), -0.2 - g.y)      # (closed below the hall's floor: nobody gets into it)
    SV, SF = nets(solid, g)
    from scipy.sparse import coo_matrix
    from scipy.sparse.csgraph import connected_components
    _n, lab = connected_components(coo_matrix((np.ones(len(SF) * 2), (np.r_[SF[:, 0], SF[:, 1]], np.r_[SF[:, 1], SF[:, 2]])), shape=(len(SV), len(SV))))
    SF = SF[np.bincount(lab[SF[:, 0]])[lab[SF[:, 0]]] > 1000]
    SV, SF, _ = tidy(SV, SF)
    m = SV[SF].mean(1)
    tr = nd.map_coordinates(np.maximum(d["trail"], lane), [(m[:, 0] - g.lo[0]) / g.s, (m[:, 2] - g.lo[2]) / g.s], order=1)
    slope = nd.map_coordinates(lane, [(m[:, 0] - g.lo[0]) / g.s, (m[:, 2] - g.lo[2]) / g.s], order=1)
    say("solid, %d faces before" % len(SF))
    SV, SF = fewer(SV, SF, 6000, weight=1 + 3 * tr + 12 * slope + 9 * (g.at(ways, m) < 0.1), longest=1.1)
    p = Part()
    p.add(SV, normals(SV, SF), [1, 1, 1, 1], [0, 0], [0, 0], SF)
    p.write("solid")
    say("done")


if __name__ == "__main__":
    what = sys.argv[1] if len(sys.argv) > 1 else ""
    if what == "paint":
        paint()
    elif what == "build":
        build()
    else:
        print("paint or build?")
