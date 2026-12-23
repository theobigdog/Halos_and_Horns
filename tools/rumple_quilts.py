# The unmade beds' bedding: really throws a quilt (and the sheet under it) toward the foot of the bed as a little cloth
# made of points and threads, lets it fall in folds, and writes where every corner of it came to rest into
# scripts/quilt_rumples.gd, which finish_home.gd `rumpled` lays the bed's own patchwork over.
#
#   python tools/rumple_quilts.py        (needs numpy and scipy; both beds at once, about 20 s)
#
# Only needed again if the beds' sizes or the quilt's patches change (Bed below must say the same as `_quilt`).
import base64, os, sys
from concurrent.futures import ProcessPoolExecutor
os.environ.setdefault("OPENBLAS_NUM_THREADS", "1")
import numpy as np
from scipy.interpolate import RectBivariateSpline
from scipy.spatial import cKDTree

LONG = 2.25                              # the bed, head to foot (z)
CUTS_S = [0.0, 0.19, 0.5, 0.81]          # a patch's corners across the bed and along it (finish_home.gd QUILT_S, QUILT_Z)
CUTS_Z = [0.0, 0.15, 0.38, 0.62, 0.85]
SHEET = [0.0, 0.055, 0.115, 0.18, 0.26, 0.345, 0.44, 0.56, 0.76, 1.1]   # metres from the sheet's fold (SHEET_Z)
HEAD = -LONG / 2 + 0.62                  # the quilt's head end
FOLD = HEAD - 0.043                      # where the sheet is turned down over it

# How each is thrown: takes hold of the cloth round (s across, z along) within r, and carries it through
# [seconds, across, up, along] steps, held as firmly as k.
def hold(s, z, r, *path, k=0.15, layer=0):
    return dict(s=s, z=z, r=r, path=list(path), k=k, layer=layer)

THROWS = {
    "furniture/bed_double_B": (2.33, [
        hold(-0.65, HEAD, 0.2, (0.1, 0, 0, 0), (0.6, 0.1, 0.4, 0.5), (1.2, 0.35, 0.25, 1.15)),
        hold(0.75, HEAD, 0.2, (0.1, 0, 0, 0), (1.2, -0.12, 0.09, 0.62)),
        hold(0.5, 0.2, 0.2, (0.1, 0, 0, 0), (1.1, -0.05, 0.1, 0.42), k=0.1),
        hold(-0.4, 0.35, 0.2, (0.1, 0, 0, 0), (1.1, 0, 0.08, 0.3), k=0.1)]),
    "furniture/bed_single_B": (1.2, [
        hold(-0.25, HEAD, 0.25, (0.1, 0, 0, 0), (0.6, 0.05, 0.42, 0.5), (1.2, 0.15, 0.24, 1.1)),
        hold(0.5, HEAD, 0.2, (0.1, 0, 0, 0), (1.2, -0.05, 0.12, 0.65)),
        hold(-0.1, 0.3, 0.2, (0.1, 0, 0, 0), (1.1, 0, 0.1, 0.38), k=0.1)]),
}
SHEET_PULLS = [(-0.6, 0.02, 0.10), (0.35, -0.03, 0.22), (1.0, 0.0, 0.14), (-1.1, 0.0, 0.17)]   # (on the double: s, across, along)


class Bed:   # (the same sums as finish_home.gd `_quilt`)
    def __init__(b, wide):
        b.wide = wide
        b.top, b.rr, b.low = 0.5035, 0.032, 0.327
        b.flat = wide * 0.5 - 0.0385 - b.rr
        b.arc = b.rr * np.pi * 0.5
        b.half = b.flat + b.arc + (b.top - b.rr - b.low)
        b.z1 = LONG / 2 - 0.074
        b.nc, b.nr = round(b.half * 2 / 0.235), round((b.z1 - HEAD) / 0.225)

    def lie(b, s, z):
        sg, a = np.sign(s), np.abs(s)
        t = np.clip((a - b.flat) / b.rr, 0, np.pi / 2)
        x = np.where(a <= b.flat, a, b.flat + np.sin(t) * b.rr)
        y = np.where(a <= b.flat, b.top, b.top - b.rr + np.cos(t) * b.rr) - np.maximum(a - b.flat - b.arc, 0)
        return np.stack([sg * x, y, z], -1)


# The threads between a grid's points, in groups where no point comes twice: (a, b, length, kind). Kinds 2 and 3 only
# keep it from folding too sharply.
def threads(nu, nv, su, sv, off):
    at = off + np.arange(nu * nv).reshape(nu, nv)
    i, j = np.meshgrid(np.arange(nu), np.arange(nv), indexing="ij")
    out = []

    def add(a, b, length, kind, odd):
        for c in range(2):
            m = odd.ravel() == c
            if m.any():
                out.append((a.ravel()[m], b.ravel()[m], length, kind))
    add(at[:-1], at[1:], su, 0, i[:-1] % 2)
    add(at[:, :-1], at[:, 1:], sv, 0, j[:, :-1] % 2)
    add(at[:-1, :-1], at[1:, 1:], np.hypot(su, sv), 1, i[:-1, :-1] % 2)
    add(at[1:, :-1], at[:-1, 1:], np.hypot(su, sv), 1, i[1:, :-1] % 2)
    for k, kind in ((2, 2), (4, 3)):
        add(at[:-k], at[k:], su * k, kind, i[:-k] % (2 * k) // k)
        add(at[:, :-k], at[:, k:], sv * k, kind, j[:, :-k] % (2 * k) // k)
    return out


class Cloth:
    def __init__(c, bed):
        c.bed = bed
        c.grids, xs, uvs = [], [], []
        c.threads = []
        c.layer = np.zeros(0, int)
        rng = np.random.default_rng(3)
        for layer, (half, z0, z1, nu, nv, soft) in enumerate([
                (bed.half, HEAD, bed.z1, bed.nc * 5 + 1, bed.nr * 5 + 1, {0: 0.0, 1: 2e-4, 2: 7e-4, 3: 2.2e-3}),
                (bed.half * 0.995, FOLD, 0.95, round(bed.half * 2 / 0.055) + 1, 28, {0: 0.0, 1: 3e-4, 2: 8e-3, 3: 4e-2})]):
            s, z = np.linspace(-half, half, nu), np.linspace(z0, z1, nv)
            S, Z = np.meshgrid(s, z, indexing="ij")
            p = bed.lie(S, Z).reshape(-1, 3)
            if layer:   # (the sheet lies under the quilt)
                side = np.abs(S.ravel()) > bed.flat + bed.arc
                p[:, 1] -= 0.012 * ~side
                p[:, 0] -= np.sign(p[:, 0]) * 0.01 * side
            else:
                p += rng.normal(0, 0.0015, p.shape)
            off = len(c.layer)
            c.grids.append((off, nu, nv, s, z))
            c.threads += [(a, b, l, soft[kind], kind) for a, b, l, kind in threads(nu, nv, s[1] - s[0], z[1] - z[0], off)]
            xs.append(p)
            uvs.append(np.stack([S.ravel(), Z.ravel()], -1))
            c.layer = np.concatenate([c.layer, np.full(len(p), layer)])
        c.x, c.uv = np.vstack(xs), np.vstack(uvs)
        c.v = np.zeros_like(c.x)
        c.thick = np.where(c.layer == 0, 0.0172, 0.004)   # (half of it)
        c.light = np.where(c.layer == 0, 1.0, 3.0)
        # tucked in at the foot, both of them
        c.tucked = np.where(((c.layer == 0) & (c.uv[:, 1] > bed.z1 - 1e-6) & (np.abs(c.uv[:, 0]) < bed.flat + 0.01)) | ((c.layer == 1) & (c.uv[:, 1] > 0.95 - 1e-6)))[0]
        c.tuck = c.x[c.tucked].copy()

    # Out of a box with rounded edges, rubbing on it.
    def off_box(c, x, was, mid, half, r, rub):
        th = c.thick + 0.002
        q = x - mid
        a = np.abs(q) - (np.asarray(half) - r)
        o = np.maximum(a, 0)
        d = np.linalg.norm(o, axis=1)
        deep = th - np.where(d > 0, d - r, a.max(axis=1) - r)
        hit = deep > 0
        if not hit.any():
            return
        n = o / np.maximum(d, 1e-9)[:, None] * np.sign(q)
        inside = d <= 1e-9
        ax = a.argmax(axis=1)
        n[inside] = 0
        n[inside, ax[inside]] = np.sign(q[inside, ax[inside]])
        x[hit] += n[hit] * deep[hit][:, None]
        moved = x[hit] - was[hit]
        slid = moved - n[hit] * np.sum(moved * n[hit], 1)[:, None]
        x[hit] -= slid * np.minimum(1.0, rub * deep[hit] / np.maximum(np.linalg.norm(slid, axis=1), 1e-9))[:, None]

    def off_bed(c, x, was):
        w = c.bed.wide / 2
        c.off_box(x, was, [0, 0.24, 0], [w - 0.052, 0.24, 1.05], 0.045, 0.35)       # the mattress
        for sx in (-1, 1):
            c.off_box(x, was, [sx * (w - 0.05), 0.24, 0], [0.024, 0.082, 1.036], 0.006, 0.5)      # rails
            c.off_box(x, was, [sx * (w - 0.05), 0.24, 1.075], [0.05, 0.24, 0.05], 0.006, 0.5)     # posts
        c.off_box(x, was, [0, 0.24, 1.075], [w - 0.05, 0.2275, 0.03], 0.01, 0.5)    # the footboard
        x[:, 0] = np.clip(x[:, 0], c.thick + 0.004 - w, w - 0.004 - c.thick)        # and never out past the bed
        x[:, 2] = np.minimum(x[:, 2], LONG / 2 - 0.004 - c.thick)

    def off_itself(c, x, was):
        p = cKDTree(x).query_pairs(0.038, output_type="ndarray")
        a, b = p[:, 0], p[:, 1]
        ok = (c.layer[a] != c.layer[b]) | ((c.layer[a] == 0) & (np.linalg.norm(c.uv[a] - c.uv[b], axis=1) > 0.075))
        a, b = a[ok], b[ok]
        d = x[a] - x[b]
        far = np.linalg.norm(d, axis=1)
        want = c.thick[a] + c.thick[b]
        m = far < want
        a, b, d, far, want = a[m], b[m], d[m], far[m], want[m]
        push = d / np.maximum(far, 1e-6)[:, None] * ((want - far) * 0.5)[:, None] - ((x[a] - was[a]) - (x[b] - was[b])) * 0.12
        both = c.light[a] + c.light[b]
        np.add.at(x, a, push * (c.light[a] / both)[:, None])
        np.add.at(x, b, -push * (c.light[b] / both)[:, None])

    def step(c, dt, held, damp):
        c.v[:, 1] -= 9.8 * dt
        c.v *= 1 - damp * dt
        c.v *= np.minimum(1, 4.0 / np.maximum(np.linalg.norm(c.v, axis=1), 1e-9))[:, None]
        was = c.x.copy()
        x = c.x + c.v * dt
        for i, to, k in held:
            x[i] += (to - x[i]) * k
        for a, b, length, soft, kind in c.threads:
            d = x[a] - x[b]
            far = np.linalg.norm(d, axis=1)
            over = far - length
            if kind >= 2:
                over = np.minimum(over, 0)
            q = d * (-over / (c.light[a] + c.light[b] + soft / (dt * dt)) / np.maximum(far, 1e-9))[:, None]
            x[a] += q * c.light[a][:, None]
            x[b] -= q * c.light[b][:, None]
        c.off_itself(x, was)
        c.off_bed(x, was)
        x[c.tucked] = c.tuck
        c.v = (x - was) / dt
        c.x = x

    def throw(c, plan, secs, dt=1 / 600):
        grips = []
        for p in plan:
            i = np.where((np.hypot(c.uv[:, 0] - p["s"], c.uv[:, 1] - p["z"]) < p["r"]) & (c.layer == p["layer"]))[0]
            grips.append((i, c.x[i].copy(), p))
        end = max(p["path"][-1][0] for p in plan) + 0.6
        for n in range(int(secs / dt)):
            t = n * dt
            held = []
            for i, home, p in grips:
                for a, b in zip(p["path"][:-1], p["path"][1:]):
                    if a[0] <= t < b[0]:
                        f = (t - a[0]) / (b[0] - a[0])
                        f = f * f * (3 - 2 * f)
                        held.append((i, home + np.array(a[1:]) * (1 - f) + np.array(b[1:]) * f, p["k"]))
            c.step(dt, held, 1.0 if t < end else 4.0)

    # Rubs the grid's own jaggedness out without shrinking it, and sets it back on the bed.
    def smooth(c):
        for off, nu, nv, _s, _z in c.grids:
            X = c.x[off:off + nu * nv].reshape(nu, nv, 3).copy()
            for lam in (0.5, -0.52) * 10:
                P = np.pad(X, ((1, 1), (1, 1), (0, 0)), mode="reflect", reflect_type="odd")
                X += lam * ((P[:-2, 1:-1] + P[2:, 1:-1] + P[1:-1, :-2] + P[1:-1, 2:]) * 0.25 - X)
            c.x[off:off + nu * nv] = X.reshape(-1, 3)
        c.x[c.tucked] = c.tuck
        for _ in range(12):
            c.off_itself(c.x, c.x.copy())
            c.off_bed(c.x, c.x.copy())
            c.x[c.tucked] = c.tuck

    # The places of the corners at (s, z).
    def at(c, layer, s, z):
        off, nu, nv, gs, gz = c.grids[layer]
        X = c.x[off:off + nu * nv].reshape(nu, nv, 3)
        return np.stack([RectBivariateSpline(gs, gz, X[..., k], kx=3, ky=3)(s, z) for k in range(3)], -1)


# Steps from corner to corner in signed bytes of `unit` metres (down each column, and from column to column at its
# top), after the first corner's whole place in three shorts.
def packed(X, unit):
    q = np.round(X / unit).astype(int)
    first = q[0, 0].astype("<i2").tobytes()
    d = np.empty_like(q)
    d[:, 1:] = np.diff(q, axis=1)
    d[1:, 0] = np.diff(q[:, 0], axis=0)
    d[0, 0] = 0
    assert np.abs(d).max() < 128, "a step of %d" % np.abs(d).max()
    return base64.b64encode(first + d.astype(np.int8).tobytes()).decode()


def rumple(name):
    wide, plan = THROWS[name]
    bed = Bed(wide)
    c = Cloth(bed)
    a = wide / 2.33
    c.throw(plan + [hold(s * a, FOLD, 0.12, (0.1, 0, 0, 0), (1.0, dx, 0.012, dz), k=0.1, layer=1) for s, dx, dz in SHEET_PULLS], 3.3)
    c.smooth()
    s = np.array([i + f for i in range(bed.nc) for f in CUTS_S] + [bed.nc]) / bed.nc * bed.half * 2 - bed.half
    z = np.array([j + f for j in range(bed.nr) for f in CUTS_Z] + [bed.nr]) / bed.nr * (bed.z1 - HEAD) + HEAD
    quilt = c.at(0, s, z)
    cols = min(round(bed.half * 2 / 0.086), 24)
    # (its corners across: two on each bend over the mattress's edge, the rest even: finish_home.gd `_sheet_s`)
    side = np.array([bed.half * 0.995, bed.flat + bed.arc, bed.flat - 0.015])
    sheet = c.at(1, np.concatenate([-side[:2], np.linspace(-side[2], side[2], cols - 3), side[1::-1]]), FOLD + np.array(SHEET))
    # slept in: soft creases, finer than the threads could make
    S, Z = sheet[..., 0], sheet[..., 2]
    crease = 0.5 + 0.5 * np.sin(S * 11 + Z * 15 + 1.6 * np.sin(S * 4.0 + 1) + 1.2 * np.sin(Z * 7))
    sheet[..., 1] += 0.013 * crease ** 2 * np.clip((wide / 2 - 0.1 - np.abs(S)) / 0.1, 0, 1)
    # where the quilt lies over it the sheet is flat on the mattress
    Q, Y = quilt.reshape(-1, 3), sheet.reshape(-1, 3)
    for i, near in enumerate(cKDTree(Q).query_ball_point(Y, 0.075)):
        if near:
            bend = np.array([wide / 2 - 0.052 - 0.045, 0.48 - 0.045])
            q = np.array([abs(Y[i, 0]), Y[i, 1]]) - bend
            if q[0] <= 0:
                q[1] = 0.0475
            elif q[1] <= 0:
                q[0] = 0.0475
            else:
                q *= 0.0475 / np.linalg.norm(q)
            Y[i, :2] = np.sign(Y[i, 0]) * (q[0] + bend[0]), q[1] + bend[1]
    print("%s: quilt %s to %s, sheet %s to %s" % (name, Q.min(0).round(3), Q.max(0).round(3), Y.min(0).round(3), Y.max(0).round(3)), flush=True)
    return name, packed(quilt, 0.0007), packed(sheet, 0.0028), quilt, sheet


if __name__ == "__main__":
    with ProcessPoolExecutor(2) as pool:
        done = list(pool.map(rumple, THROWS))
    out = ["# Where the unmade beds' quilt and sheet came to rest, corner by corner: written by tools/rumple_quilts.py, read by",
           "# finish_home.gd `rumpled`. Don't edit it by hand.", "extends RefCounted", "", "const AT := {"]
    for name, quilt, sheet, _q, _s in done:
        out += ['\t"%s": {' % name, '\t\t"quilt": "%s",' % quilt, '\t\t"sheet": "%s",' % sheet, "\t},"]
    path = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "scripts", "quilt_rumples.gd")
    with open(path, "w", newline="\n") as f:
        f.write("\n".join(out + ["}", ""]))
    print("wrote %s, %d bytes" % (os.path.normpath(path), os.path.getsize(path)))
