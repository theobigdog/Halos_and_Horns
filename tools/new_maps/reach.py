# Reads what reach.gd felt out and says what is wrong with a map's floor plan. python reach.py <map file without its ending>
# Draws <map>_reach.png: green = both sides walk there, blue = only a demon gets in (crouched or not), orange = up on something (jumping),
# red = closed off, white rings = a spot that is the only way into the area named beside it in the text.
import sys, json
import numpy as np
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
from scipy.spatial import cKDTree
from PIL import Image, ImageDraw

base = sys.argv[1]
CELL = 0.3
STEP = 0.5
a = np.fromfile(base + ".reach", dtype=np.float32).reshape(-1, 5)
a = a[a[:, 2] > -2.0]   # (the floor that catches falls under a terrain is nobody's)
m = json.load(open(base + ".json", encoding="utf-8"))
half = m["size"]
start = {p["type"]: p["pos"] for p in m["pieces"] if p["type"].endswith("_spawn")}
x, z, y, free, who = a.T
who = who.astype(int)
ix = np.round((x + half) / CELL - 0.5).astype(int)
iz = np.round((z + half) / CELL - 0.5).astype(int)
by = {}
for i in range(len(a)):
    by.setdefault((ix[i], iz[i]), []).append(i)

def edges(up, tall):
    r, c = [], []
    for (i, j), here in by.items():
        for d in ((1, 0), (0, 1), (1, 1), (1, -1)):
            there = by.get((i + d[0], j + d[1]))
            if not there: continue
            for p in here:
                for q in there:
                    lo, hi = (p, q) if y[p] <= y[q] else (q, p)
                    dy = y[hi] - y[lo]
                    if dy <= up and free[lo] >= dy + tall * 0.6:
                        r.append(p); c.append(q)
    return np.array(r), np.array(c)

def parts(ok, e):
    r, c = e
    k = ok[r] & ok[c]
    n, lab = connected_components(coo_matrix((np.ones(k.sum()), (r[k], c[k])), shape=(len(a), len(a))), directed=False)
    lab = np.where(ok, lab, -1)
    return lab

def nearest(p, ok):
    d = (x - p[0]) ** 2 + (z - p[2]) ** 2 + (y - p[1]) ** 2 * 4 + np.where(ok, 0, 1e9)
    return int(np.argmin(d))

def clusters(mask, e, least):
    lab = parts(mask, e)
    out = []
    for l in np.unique(lab[mask]):
        s = lab == l
        if s.sum() * CELL * CELL >= least:
            out.append((s.sum() * CELL * CELL, x[s].mean(), y[s].mean(), z[s].mean(), s))
    return sorted(out, key=lambda t: -t[0])

angel = (who & 9) > 0
demon = (who & 6) > 0
walk = edges(STEP, 1.0)
climb_a = edges(2.9, 1.7)
climb_d = edges(2.4, 1.1)
la = parts(angel, walk); A = la == la[nearest(start["angel_spawn"], angel)]
ld = parts(demon, walk); D = ld == ld[nearest(start["demon_spawn"], demon)]
lac = parts(angel, climb_a); AC = lac == lac[nearest(start["angel_spawn"], angel)]
ldc = parts(demon, climb_d); DC = ldc == ldc[nearest(start["demon_spawn"], demon)]
area = lambda s: s.sum() * CELL * CELL
print("floor: angels walk %.0f m2, demons %.0f m2; with jumping and climbing %.0f and %.0f m2" % (area(A), area(D), area(AC), area(DC)))
print("the starts %s" % ("are joined by a walk" if A[nearest(start["demon_spawn"], angel)] else "ARE NOT JOINED BY A WALK"))
low = y < float(np.percentile(y[A], 99)) + 1.0
print("closed off (nobody gets in, at floor height):")
for c in clusters(demon & ~DC & ~AC & low, walk, 0.5): print("   %.1f m2 round %.1f, %.1f, %.1f" % c[:4])
print("high places a player can climb to, over the walked floors:")
for c in clusters((DC | AC) & ~low, walk, 1.0)[:14]: print("   %.1f m2 round %.1f, %.1f, %.1f" % c[:4])
t = cKDTree(np.c_[x, y, z][AC])
d, _ = t.query(np.c_[x, y, z])
print("only a demon gets there, and no angel comes within 3 m:")
for c in clusters(DC & (d > 3.0), walk, 0.2): print("   %.1f m2 round %.1f, %.1f, %.1f" % c[:4])
print("low places for demons only:")
for c in clusters(D & ~A, walk, 0.3)[:30]: print("   %.1f m2 round %.1f, %.1f, %.1f" % c[:4])

# one way in: stop up a doorway's worth of floor and see what falls off
rings = []
def single(ok, name, least):
    lab0 = parts(ok, walk)
    idx = np.where(lab0 == lab0[nearest(start["angel_spawn"], ok)])[0]
    new = np.full(len(a), -1); new[idx] = np.arange(len(idx))
    r, c = new[walk[0]], new[walk[1]]
    k = (r >= 0) & (c >= 0); r, c = r[k], c[k]
    n = len(idx)
    g = coo_matrix((np.ones(2 * len(r), np.int8), (np.r_[r, c], np.r_[c, r])), shape=(n, n)).tocsr()
    X, Y, Z = x[idx], y[idx], z[idx]
    pts = np.c_[X, Y * 2, Z]
    tree = cKDTree(pts)
    sp = start["angel_spawn"]
    s0 = int(np.argmin((X - sp[0]) ** 2 + (Z - sp[2]) ** 2 + (Y - sp[1]) ** 2 * 4))
    seen = []
    for i in np.where((ix[idx] % 3 == 0) & (iz[idx] % 3 == 0))[0]:
        if (X[i] - X[s0]) ** 2 + (Z[i] - Z[s0]) ** 2 < 9: continue
        cut = np.array(tree.query_ball_point(pts[i], 0.95))
        near = np.setdiff1d(np.array(tree.query_ball_point(pts[i], 3.2)), cut)
        if connected_components(g[near][:, near], directed=False)[0] < 2: continue   # (what is round it still holds together)
        keep = np.ones(n, bool); keep[cut] = False
        kk = keep[r] & keep[c]
        _, lab = connected_components(coo_matrix((np.ones(kk.sum(), np.int8), (r[kk], c[kk])), shape=(n, n)), directed=False)
        off = keep & (lab != lab[s0])
        for l in np.unique(lab[off]):
            s = off & (lab == l)
            if area(s) < least: continue
            for e in seen:
                if e[1][s].mean() > 0.6:
                    if s.sum() > e[1].sum(): e[0], e[1] = i, s
                    break
            else: seen.append([i, s])
    print("one way in for %s (%.0f m2 or more):" % (name, least))
    for i, s in sorted(seen, key=lambda e: -e[1].sum()):
        print("   %.1f m2 round %.1f, %.1f, %.1f, by way of %.1f, %.1f" % (area(s), X[s].mean(), Y[s].mean(), Z[s].mean(), X[i], Z[i]))
        rings.append(idx[i])
single(angel, "angels", 4.0)
single(demon, "demons", 4.0)

S = 14
im = Image.new("RGB", (int(half * 2 * S), int(half * 2 * S)), (24, 24, 30))
dr = ImageDraw.Draw(im)
for i in np.argsort(y):
    col = (70, 160, 80) if A[i] else (70, 120, 235) if D[i] else (225, 150, 50) if (AC[i] or DC[i]) else (200, 40, 40)
    k = 0.65 + 0.35 * min(max(y[i], 0) / 4, 1)
    px, pz = (x[i] + half) * S, (z[i] + half) * S
    dr.rectangle([px - 2, pz - 2, px + 2, pz + 2], fill=tuple(int(v * k) for v in col))
for i in rings: 
    px, pz = (x[i] + half) * S, (z[i] + half) * S
    dr.ellipse([px - 9, pz - 9, px + 9, pz + 9], outline=(255, 255, 255), width=2)
im.save(base + "_reach.png")
