# Puts the parts that tools/swamp_field.py sculpted together into the structures on the lava swamp's playing field, each ONE mesh with its
# plainer versions, and what one bumps into. The layout is the rough map itself (swamp_field_layout.json: {group: [[pos, size, rot], ...]}).
#   python tools/swamp_field_build.py [NAME ...]  -> field_raw/built/NAME.bin, NAME.json and swamp_field_places.json (which group which kind
#                                                    replaces, where: tools/new_maps/swamp_field_swap.gd reads it)
#   godot --headless -s res://tools/swamp_field_bake.gd -- --build [--only=NAME,...]       -> assets/swamp/
# Wants the kits thinned out first (field_raw/KIT_uv.bin, KIT_lods.bin: swamp_field_bake.gd); not their pictures.
# A NAME is a kind of scripts/swamp_field.gd, with _0, _1 ... after it where a look is another shape and not another colour.
# One file a kit here too: swamp_field_build_bone.py and so on add their structures to STRUCTURES; this one runs them all.
#
#   s = Structure("basalt_ring")
#   s.put("basalt", "col_a", (0, -1.8, 0), yaw=60)                    one part: where its foot's middle goes, and how it is turned
#   s.put("wood", "board_20", at, turn=quat(yaw=30, pitch=-8, roll=2), scale=1.0, tint=0.4, glow=0.0, stuff=WOOD)
#         (level=1: from its plainer version on, for small ones; warp=f: bent first, f(corners in the part's own place) -> corners;
#          glow=f: f(corners on the structure) -> 0..1, where it differs from place to place)
#   s.hull(points)  s.box(at, size, rot)  s.faces(corners)            what one bumps into
#   s.ground = f                                                       f(x, z) -> how high the ground is there: it shades what stands on it
#   s.finish()
import json
import math
import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import swamp_field as S  # noqa: E402

A, T = S.A, S.T
torch = S.torch
BUILT = os.path.join(A.RAW, "built")
PLACES = os.path.join(HERE, "swamp_field_places.json")
LAVA = -0.55
FOOT = -1.2                         # how deep the rough blocks stand in it
HIDDEN = -0.62                      # triangles wholly under this are never seen
INDOORS = (2 / 255.0, 3 / 255.0)    # a colour's g for wood that looks into a room, and for wood that does so only for one who stands in it: swamp_field.gd asks for the sun a little farther in there
STONE, BONE, WOOD = 0.0, 0.5, 1.0   # what a part is made of (its colour's b: swamp_field.gd chooses its grain and its colours by it)
STRUCTURES = {}                     # NAME -> what makes it


def structure(name):
    def put(f):
        STRUCTURES[name] = f
        return f
    return put


# ---------------------------------------------------------------- turning

def quat(yaw=0.0, pitch=0.0, roll=0.0):
    """degrees, in the order Godot has them (y, x, z), as a map's "rot" is [pitch, yaw, roll] -> x, y, z, w"""
    out = np.array([0.0, 0, 0, 1])
    for ax, a in ((1, yaw), (0, pitch), (2, roll)):
        q = np.zeros(4)
        q[ax], q[3] = math.sin(math.radians(a) / 2), math.cos(math.radians(a) / 2)
        out = qmul(out, q)
    return out


def qmul(a, b):
    ax, ay, az, aw = a
    bx, by, bz, bw = b
    return np.array([aw * bx + ax * bw + ay * bz - az * by, aw * by - ax * bz + ay * bw + az * bx, aw * bz + ax * by - ay * bx + az * bw, aw * bw - ax * bx - ay * by - az * bz])


def turned(q, v):
    return v + 2.0 * np.cross(q[:3], np.cross(q[:3], v) + q[3] * v)


def unturn(q):
    return np.array([-q[0], -q[1], -q[2], q[3]])


# ---------------------------------------------------------------- the kits

_kits = {}


class Thinned:
    """a kit as swamp_field_bake.gd left it, taken apart into its parts: each version's corners and triangles, a part's foot at 0, 0, 0
    (a sculpt that is no kit: one part, "all", standing as it was sculpted)"""
    def __init__(self, name):
        self.pc = A.PIECES[name]()
        self.cells = getattr(self.pc, "PARTS", None) or {"all": (0.0, 0.0, 99.0, 99.0, self.pc.hi[1])}
        with open(os.path.join(A.RAW, name + "_uv.bin"), "rb") as fh:
            n, m, _, _ = [int(i) for i in np.frombuffer(fh.read(16), "<i4")]
            p = np.frombuffer(fh.read(n * 12), "<f4").reshape(-1, 3)
            nrm = np.frombuffer(fh.read(n * 12), "<f4").reshape(-1, 3)
            uv = np.frombuffer(fh.read(n * 8), "<f4").reshape(-1, 2)
        lists = []
        with open(os.path.join(A.RAW, name + "_lods.bin"), "rb") as fh:
            for _ in range(int(np.frombuffer(fh.read(4), "<i4")[0])):
                e = float(np.frombuffer(fh.read(4), "<f4")[0])
                lists.append((e, np.frombuffer(fh.read(4 * int(np.frombuffer(fh.read(4), "<i4")[0])), "<i4").reshape(-1, 3)))
        self.air = A.Air(np.load(os.path.join(A.RAW, name + "_grid.npy")), self.pc.lo, self.pc.h)
        self.edge = [e for e, _ in lists]
        self.parts = {}
        for part, (x, z, hx, hz, _) in self.cells.items():
            mine = (np.abs(p[:, 0] - x) < hx) & (np.abs(p[:, 2] - z) < hz)
            vers = []
            for _, f in lists:
                f = f[mine[f].all(axis=1)]
                used, f = np.unique(f, return_inverse=True)
                q = p[used] - np.array([x, 0, z], dtype="f4")
                f = f.reshape(-1, 3)
                if hasattr(self.pc, "unseen"):         # (what lies inside whatever a part goes round)
                    f = f[~self.pc.unseen(part, q)[f].all(axis=1)]
                vers.append((q, nrm[used], uv[used], f))
            self.parts[part] = vers

    def dist(self, part, Q):
        """how far points in a part's own place are from it (near its own cell of the kit; farther off about right)"""
        x, z, hx, hz, h = self.cells[part]
        lo, hi = T([-hx + 0.06, -0.1, -hz + 0.06]), T([hx - 0.06, h + 0.1, hz - 0.06])
        C = torch.minimum(torch.maximum(Q, lo), hi)
        return self.air.at(C + T([x, 0.0, z])) + (Q - C).norm(dim=-1)


def kit(name):
    if name not in _kits:
        _kits[name] = Thinned(name)
    return _kits[name]


# ---------------------------------------------------------------- a structure

class Structure:
    far = 2.4                # how far off something still takes the light away (m); 0: nothing does (its picture has all of it)
    cell = 0.07
    margin = 0.8             # how far round a part the grid knows how far off it is
    even = False             # True: a corner's shade is that of the skin round it, not of the spot it stands on (below, evened())
    ground = None

    def __init__(self, name):
        self.name, self.puts, self.hulls, self.solid = name, [], [], []

    def put(self, kit_, part, at, yaw=0.0, turn=None, scale=1.0, tint=0.5, glow=0.0, stuff=STONE, level=0, warp=None):
        """tint: 0.5 as painted, 0 darker, 1 lighter. glow: 1 its cracks and its foot glow at the lava, 0.5 only its cracks, 0 nothing"""
        q = quat(yaw) if turn is None else np.asarray(turn, dtype=float)
        s = np.broadcast_to(np.asarray(scale, dtype=float), (3,))
        self.puts.append(dict(kit=kit(kit_), part=part, at=np.asarray(at, dtype=float), q=q, s=s, colour=(tint, glow, stuff), level=level, warp=warp))
        return self.puts[-1]

    @staticmethod
    def version(u, k):
        """a part's k-th version where it stands: corners, normals, uv, triangles"""
        vers = u["kit"].parts[u["part"]]
        v, nrm, uv, f = vers[min(k + u["level"], len(vers) - 1)]
        if u["warp"] is not None:
            v = u["warp"](v)
        return turned(u["q"], v * u["s"]) + u["at"], nrm, uv, f

    def corners(self, u, pick=lambda v: v[:, 0] < 99):
        """its corners as they are drawn, of those that pick(corners in its own place) wants"""
        return self.version(u, 0)[0][pick(u["kit"].parts[u["part"]][min(u["level"], len(u["kit"].edge) - 1)][0])]

    def hull(self, pts):
        self.hulls.append([[round(float(c), 4) for c in p] for p in pts])

    def box(self, at, size, rot=(0, 0, 0)):
        """a rough block as it stands in the layout"""
        q = quat(rot[1], rot[0], rot[2])
        self.hull([np.asarray(at) + turned(q, np.array([a, b, c]) * np.asarray(size) / 2) for a in (-1, 1) for b in (-1, 1) for c in (-1, 1)])

    def faces(self, pts):
        self.solid += [[round(float(c), 4) for c in p] for p in pts]

    def grid(self, lo, hi):
        """all of it in one coarse grid of distances, for the shade between its parts"""
        h = self.cell
        n = np.ceil((hi - lo) / h).astype(int) + 1
        D = np.full(n, 0.9, np.float32)
        for u in self.puts:
            w = self.version(u, 0)[0]
            a = np.maximum(np.floor((w.min(0) - self.margin - lo) / h).astype(int), 0)
            b = np.minimum(np.ceil((w.max(0) + self.margin - lo) / h).astype(int) + 1, n)
            if (b <= a).any():
                continue
            X, Y, Z = np.meshgrid(*[lo[k] + np.arange(a[k], b[k]) * h for k in range(3)], indexing="ij")
            W = np.stack([X.ravel(), Y.ravel(), Z.ravel()], -1)
            for i in range(0, len(W), 1000000):
                Q = turned(unturn(u["q"]), W[i:i + 1000000] - u["at"]) / u["s"]
                W[i:i + 1000000, 0] = (u["kit"].dist(u["part"], T(Q)) * float(u["s"].min())).cpu().numpy()
            sub = D[a[0]:b[0], a[1]:b[1], a[2]:b[2]]
            np.minimum(sub, W[:, 0].reshape(sub.shape).astype(np.float32), out=sub)
        if self.ground is not None:
            X, Z = np.meshgrid(lo[0] + np.arange(n[0]) * h, lo[2] + np.arange(n[2]) * h, indexing="ij")
            np.minimum(D, (lo[1] + np.arange(n[1])[None, :, None] * h - self.ground(X, Z)[:, None, :]).astype(np.float32), out=D)
        return A.Air(D, lo, h)

    def seen(self, air, P, N, rays=40):
        """how open it is at these places"""
        return np.concatenate([S._sky(air, T(P[i:i + 40000]), T(N[i:i + 40000]), self.far, rays, False).cpu().numpy() for i in range(0, len(P), 40000)])

    LOOKS = [(1 / 3, 1 / 3, 1 / 3), (0.62, 0.19, 0.19), (0.19, 0.62, 0.19), (0.19, 0.19, 0.62), (0.46, 0.46, 0.08), (0.46, 0.08, 0.46), (0.08, 0.46, 0.46)]

    def evened(self, air, l):
        """A corner's shade is spread over the triangles round it. A long board has corners only at its edges, and those lie under the next board, where no
        light comes: all of it would be black. So looks are taken all over each triangle, and the corners get what comes nearest to them where
        one can look (what is covered hardly counts)."""
        from scipy.sparse import coo_matrix
        from scipy.sparse.linalg import spsolve
        P, N, F = l[0], l[1], l[5]
        w = np.array(self.LOOKS)
        Q = np.einsum("sk,fkd->fsd", w, P[F]).reshape(-1, 3)
        M = np.einsum("sk,fkd->fsd", w, N[F]).reshape(-1, 3)
        M /= np.maximum(np.linalg.norm(M, axis=1, keepdims=True), 1e-9)
        v = self.seen(air, Q, M, 32)
        size = np.linalg.norm(np.cross(P[F[:, 1]] - P[F[:, 0]], P[F[:, 2]] - P[F[:, 0]]), axis=1).repeat(len(w)) + 1e-7
        c = size * (0.03 + v)
        rows, cols = np.arange(len(Q)).repeat(3), F.repeat(len(w), axis=0).reshape(-1)
        part = np.tile(w, (len(F), 1)).reshape(-1)
        A_ = coo_matrix((part, (rows, cols)), shape=(len(Q), len(P))).tocsr()
        C = coo_matrix((c, (np.arange(len(Q)), np.arange(len(Q))))).tocsr()
        whole = np.bincount(cols, part * c[rows], len(P))
        mean = np.bincount(cols, part * c[rows] * v[rows], len(P)) / np.maximum(whole, 1e-12)
        much = whole * 0.25 + 1e-9                       # (held near the plain mean, or it overshoots)
        H = A_.T @ C @ A_ + coo_matrix((much, (np.arange(len(P)), np.arange(len(P))))).tocsr()
        out = spsolve(H.tocsc(), A_.T @ (c * v) + much * mean)
        return np.clip(out, 0.0, 1.0)

    def marked(self, u, w, n, f):
        """which corners of a part look into a room (where they are, which way they face, the triangles between them): 1 always, 2 for one who stands in it. None, none of them"""
        return None

    def finish(self):
        os.makedirs(BUILT, exist_ok=True)
        many = max(len(u["kit"].edge) for u in self.puts)
        edge = [max(u["kit"].edge[min(k, len(u["kit"].edge) - 1)] for u in self.puts) for k in range(many)]
        level = []
        for k in range(many):
            P, N, UV, Q, C, F, n = [], [], [], [], [], [], 0
            for u in self.puts:
                if u.get("ghost"):          # (only its shade)
                    continue
                w, nrm, uv, f = self.version(u, k)
                f = f[(w[:, 1][f] > HIDDEN).any(axis=1)]
                if self.ground is not None:
                    f = f[(w[:, 1] > self.ground(w[:, 0], w[:, 2]) - 0.06)[f].any(axis=1)]
                used, f = np.unique(f, return_inverse=True)
                m = nrm[used] / u["s"]
                P.append(w[used])
                N.append(turned(u["q"], m / np.maximum(np.linalg.norm(m, axis=1, keepdims=True), 1e-9)))
                UV.append(uv[used])
                Q.append(np.tile(u["q"], (len(used), 1)))
                c = np.tile([0.0 if callable(i) else i for i in u["colour"]], (len(used), 1))
                if callable(u["colour"][1]):
                    c[:, 1] = u["colour"][1](w[used])
                marked = self.marked(u, w[used], N[-1], f.reshape(-1, 3))
                if marked is not None:
                    c[marked == 1, 1], c[marked == 2, 1] = INDOORS
                C.append(c)
                F.append(f.reshape(-1, 3) + n)
                n += len(used)
            level.append([np.concatenate(x) for x in (P, N, UV, Q, C, F)])
        P0 = level[0][0]
        air = self.grid(P0.min(0) - 0.35, P0.max(0) + 0.35) if self.far > 0 else None
        for l in level:
            if air is None:
                l[4] = np.concatenate([l[4], np.ones((len(l[0]), 1))], 1)
                continue
            seen = self.evened(air, l) if self.even else self.seen(air, l[0], l[1])
            l[4] = np.concatenate([l[4], seen[:, None]], 1)
        with open(os.path.join(BUILT, self.name + ".bin"), "wb") as fh:
            for first in (0, 1):                      # High, and Low: that starts with the first plainer version
                use, off = level[first:], [0]
                for l in use:
                    off.append(off[-1] + len(l[0]))
                fh.write(np.array([off[-1], len(use)], dtype="<i4").tobytes())
                for i, kind in ((0, "<f4"), (1, "<f4"), (2, "<f4"), (3, "<f2"), (4, "<f4")):
                    fh.write(np.concatenate([l[i] for l in use]).astype(kind).tobytes())
                for k, l in enumerate(use):
                    f = (l[5] + off[k]).astype("<i4")
                    fh.write(np.array([0.0 if k == 0 else edge[first + k]], dtype="<f4").tobytes() + np.array([f.size], dtype="<i4").tobytes() + f.tobytes())
        with open(os.path.join(BUILT, self.name + ".json"), "w") as fh:
            json.dump({"hulls": self.hulls, "faces": self.solid}, fh)
        print("%s: %d parts, triangles %s, %.1f x %.1f x %.1f m, %d blocks" % (self.name, len(self.puts), [len(l[5]) for l in level],
              *(P0.max(0) - P0.min(0)), len(self.hulls)), flush=True)
        return level


# ---------------------------------------------------------------- the layout

LAYOUT = json.load(open(os.path.join(HERE, "swamp_field_layout.json")))
_places = json.load(open(PLACES)) if os.path.exists(PLACES) else {}


def place(group, kind, pos, yaw=0.0, look=0, nth=None):
    """what stands where that group of rough blocks stood (nth: one of several, counted from 0)"""
    yaw = (yaw + 180) % 360 - 180
    p = {"kind": kind, "look": look, "pos": [round(float(c), 3) for c in pos], "rot": [0.0, round(float(yaw), 3), 0.0]}
    if nth is None:
        _places[group] = p
        return
    if not isinstance(_places.get(group), list):
        _places[group] = []
    _places[group] = _places[group][:nth] + [p] + _places[group][nth + 1:]


_land = []


def land(x, z):
    """how high the map's own ground is there, as terrain.gd height_at() has it (under the lava too)"""
    if not _land:
        import base64
        t = json.load(open(os.path.join(HERE, "..", "maps", "lava_swamp.json")))["terrain"]
        n = int(t["n"])
        _land.extend([np.frombuffer(base64.b64decode(t["h"]), "<i2").reshape(n, n) / 100.0, n, float(t["step"])])
    h, n, step = _land
    fx, fz = [np.clip(np.asarray(c, dtype=float) / step + (n - 1) * 0.5, 0, n - 1.001) for c in (x, z)]
    i, j = fx.astype(int), fz.astype(int)
    u, v = fx - i, fz - j
    a, b, c, d = h[j, i], h[j, i + 1], h[j + 1, i], h[j + 1, i + 1]
    return np.where(u >= v, a + (b - a) * u + (d - b) * v, a + (d - c) * u + (c - a) * v)


# ---------------------------------------------------------------- basalt

def columns(group):
    """the rough columns of a group: [x, z, across the flats, yaw, top], three blocks each"""
    b = LAYOUT[group]
    return [(b[i][0][0], b[i][0][2], b[i][1][0], b[i][2][1], max(c[0][1] + c[1][1] / 2 for c in b[i:i + 3])) for i in range(0, len(b), 3)]


def level_of(part):
    """[how high a column's top really is where one stands on it, how far its faces really are from its middle]"""
    v, n, _, _ = kit("basalt").parts[part][0]
    H = S.Basalt.PARTS[part][4]
    a = np.arange(6) * math.pi / 3
    d = (v[:, :1] * np.cos(a) + v[:, 2:3] * np.sin(a)).max(axis=1)
    on = (n[:, 1] > 0.8) & (v[:, 1] > H - 0.15) & (d < 0.74)
    side = (np.abs(n[:, 1]) < 0.3) & (v[:, 1] < H - 0.1) & (v[:, 1] > 0.1)
    return float(np.median(v[on][:, 1])), float(np.median(d[side]))


def cluster(name, groups, middle, seed):
    """One cluster out of the rough columns of one group, or of several alike that share a mesh; middle(columns) -> x, z round which
    it is built. Which part each column is, which way it is turned and how light it is: no two neighbours alike."""
    own = []
    for g in groups:
        c = columns(g)
        x, z = middle(c)
        yaw = c[0][3]
        place(g, name, (x, 0, z), yaw)
        own.append([[*(turned(quat(-yaw), np.array([k[0] - x, 0, k[1] - z]))[[0, 2]]), k[2], k[4]] for k in c])
    own = np.array(own)
    c = own.mean(axis=0)
    off = np.abs(own - c).max(axis=(0, 1))
    print("%s: %s together, off by %.0f, %.0f mm in place, %.0f mm in half width, %.0f mm in height" % (name, groups, *(off[:2] * 1000), off[2] * 500, off[3] * 1000))
    g = np.random.default_rng(seed)
    s = Structure(name)
    done = []
    use = {}
    for x, z, across, top in c:
        best = None
        for part, spec in S.Basalt.PARTS.items():
            if part == "crust" or top - spec[4] > HIDDEN - 0.02:       # (too short: its foot would be seen)
                continue
            for turn in g.permutation(6):
                bad = use.get(part, 0) * 1.0 + g.random() * 0.4
                for x1, z1, p1, t1, _ in done:
                    if p1 == part:
                        bad += (9 if math.hypot(x - x1, z - z1) < 2.6 else 0) + (6 if t1 == turn else 0)
                if best is None or bad < best[0]:
                    best = (bad, part, int(turn))
        _, part, turn = best
        use[part] = use.get(part, 0) + 1
        tints = [t for x1, z1, _, _, t in done if math.hypot(x - x1, z - z1) < 2.6]
        tint = max((g.uniform(0.1, 0.9) for _ in range(12)), key=lambda t: min([abs(t - o) for o in tints] + [0.35]))
        done.append((x, z, part, turn, tint))
        high, wide = level_of(part)
        w = (across / 2 - 0.014) / wide          # (its bumps stand out as far as its hollows go in: about a finger either way)
        s.put("basalt", part, (x, top - 0.003 - high, z), yaw=60.0 * turn, scale=(w, 1.0, w), tint=tint, glow=1.0)
        crust(s, x, z, w, g)
        r = across / math.sqrt(3.0)
        s.hull([(x + r * math.cos(math.radians(60 * k + 30)), y, z + r * math.sin(math.radians(60 * k + 30))) for k in range(6) for y in (FOOT, top)])
    print("   " + "  ".join("%s@%d" % (p, 60 * t) for _, _, p, t, _ in done))
    s.finish()


def crust(s, x, z, w, g):
    """a collar of cooled lava round the foot of one, at most 4 cm high"""
    v = kit("basalt").parts["crust"][0][0]
    s.put("basalt", "crust", (x, LAVA + g.uniform(0.024, 0.037) - float(v[:, 1].max()), z), yaw=60.0 * g.integers(6), scale=(w, 1.0, w), tint=g.uniform(0.3, 0.7), glow=0.5)


def on_o(c):       # (the fourth column of every cluster but the ring is the one in the middle)
    return c[3][0], c[3][1]


STRUCTURES["basalt_hill"] = lambda: cluster("basalt_hill", ["pylon_sw"], on_o, 11)
STRUCTURES["basalt_ring"] = lambda: cluster("basalt_ring", ["pylon_nw"], lambda c: np.mean([k[:2] for k in c], axis=0), 12)
STRUCTURES["basalt_tall"] = lambda: cluster("basalt_tall", ["pylon_n"], on_o, 13)
STRUCTURES["basalt_road"] = lambda: cluster("basalt_road", ["pylon_e", "pylon_w", "pylon_s"], on_o, 14)

sys.modules.setdefault("swamp_field_build", sys.modules[__name__])
for _m in ("swamp_field_build_bone", "swamp_field_build_wood", "swamp_field_build_tube"):
    if os.path.exists(os.path.join(HERE, _m + ".py")):
        __import__(_m)

if __name__ == "__main__":
    for _n in [a for a in sys.argv[1:] if not a.startswith("--")] or list(STRUCTURES):
        STRUCTURES[_n]()
    with open(PLACES, "w", newline="\n") as _f:
        json.dump(dict(sorted(_places.items())), _f, indent=1)
