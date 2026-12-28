# Sculpts what stands on the lava swamp's playing field (scripts/swamp_field.gd): basalt columns, the backbone roads, the
# bone pickers' shacks and the lava tubes. Made the way Ash Island's stone is (tools/ash_sculpt.py: its header has the steps),
# with one step more: columns, bones and boards are sculpted once each, as KITS (several parts standing in a row, on one
# picture), and tools/swamp_field_build.py puts them together into whole structures, each one mesh.
#   python tools/swamp_field.py shape basalt          -> tools/previews/field_raw/basalt.bin ...
#   godot --headless -s res://tools/swamp_field_bake.gd -- --only=basalt
#   python tools/swamp_field.py paint basalt
#   godot --headless -s res://tools/swamp_field_bake.gd -- --pictures --only=basalt
#   python tools/swamp_field_build.py                 -> the structures, then swamp_field_bake.gd -- --build
# --gpu: on the graphics card (off by default: somebody may be playing). +y up, metres. Every size here is a first guess.
import math
import os
import sys

if "--gpu" not in sys.argv:
    os.environ["CUDA_VISIBLE_DEVICES"] = "-1"        # (an empty one is as good as none on Windows)
import numpy as np  # noqa: E402
import torch  # noqa: E402

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import ash_sculpt as A  # noqa: E402
from ash_sculpt import BIG, T, broken, cells2, fbm, look3, sm, smax, smin  # noqa: E402

A.RAW = os.path.join(HERE, "previews", "field_raw")
_sky = A.sky


# ash_sculpt.py's two busiest functions once more, the same numbers: all the neighbours in one go instead of one after the other
# (thousands of little jobs for the graphics card otherwise: a look at the columns took 11 s, and takes well under one like this)
_N27 = T([[x, y, z] for z in (-1, 0, 1) for y in (-1, 0, 1) for x in (-1, 0, 1)])
_N8 = T([[a, b, c] for a in (0, 1) for b in (0, 1) for c in (0, 1)])


def scallop(p, seed, jit=0.9):
    i = torch.floor(p)
    g = (i[:, None] + _N27[None]).int()
    s = torch.full_like(g[..., 0], seed)
    at = (g[..., 0], g[..., 1], g[..., 2])
    o = torch.stack([A.hsh(*at, s), A.hsh(*at, s + 1), A.hsh(*at, s + 2)], -1)
    o = _N27[None] + 0.5 + (o - 0.5) * jit - (p - i)[:, None]
    return ((o * o).sum(-1) + 0.12 * A.hsh(*at, s + 3)).min(dim=1).values.sqrt()


def noise(P, seed=0):
    i = torch.floor(P)
    f = P - i
    f = f * f * f * (f * (f * 6 - 15) + 10)
    g = (i[:, None] + _N8[None]).int()
    w = torch.where(_N8[None] > 0.5, f[:, None], 1 - f[:, None]).prod(dim=-1)
    return (w * A.hsh(g[..., 0], g[..., 1], g[..., 2], torch.full_like(g[..., 0], seed))).sum(1) * 2 - 1


_old = A.scallop, A.noise
A.scallop, A.noise = scallop, noise


def norm(v):
    return v / np.linalg.norm(v)


class Kit(A.Piece):
    """parts side by side, each in a cell of its own: PARTS = {name: (middle x, middle z, half x, half z, height)}"""
    floor = -0.02
    shut = 0.04
    ao = 0.4                  # (only its own joints and chips: the next part in the row would throw its shade on it. The rest: swamp_field_build.py)
    grounded = False          # (the shade a part gets from what it stands on is worked out when it is put in place)

    def __init__(self):
        self.lo = (min(c[0] - c[2] for c in self.PARTS.values()) - 0.06, -0.12, min(c[1] - c[3] for c in self.PARTS.values()) - 0.06)
        self.hi = (max(c[0] + c[2] for c in self.PARTS.values()) + 0.06, max(c[4] for c in self.PARTS.values()) + 0.12, max(c[1] + c[3] for c in self.PARTS.values()) + 0.06)

    def each(self, P, f, empty):
        """f(name, P in the part's own place, which points) -> values, for the points in each part's cell"""
        out = None
        for name, (x, z, hx, hz, _) in self.PARTS.items():
            m = torch.nonzero(((P[:, 0] - x).abs() < hx) & ((P[:, 2] - z).abs() < hz))[:, 0]
            if not len(m):
                continue
            v = f(name, P[m] - T([x, 0.0, z]), m)
            if out is None:
                out = torch.full((len(P),) + tuple(v.shape[1:]), empty, dtype=torch.float32, device=P.device)
            out[m] = v
        return out if out is not None else torch.full((len(P),), empty, dtype=torch.float32, device=P.device)

    def field(self, P):
        def one(name, Q, _):
            x, z, hx, hz, _h = self.PARTS[name]
            edge = torch.maximum(Q[:, 0].abs() - hx, Q[:, 2].abs() - hz) + 0.03       # (nothing reaches into the next cell)
            return torch.maximum(self.part(name, Q), edge)
        return self.each(P, one, 0.4)


# ---------------------------------------------------------------- basalt

class Basalt(Kit):
    """Six-sided columns, 1.70 m across the flats, flats facing +-x (and every 60 degrees round). Each is a stack of drums that
    settled a finger's breadth out of true, with chipped corners, a dished top and chisel bands across its faces.
    Their tops are what counts: a column is sunk until its top is as high as it should be.
    And "crust": a broken collar of cooled lava to lie round the foot of one, where it stands in the lava (looks only)."""
    PARTS = {"col_a": (0.0, 0.0, 1.06, 1.06, 5.6), "col_b": (2.2, 0.0, 1.06, 1.06, 5.6), "col_c": (4.4, 0.0, 1.06, 1.06, 4.0),
             "col_d": (6.6, 0.0, 1.06, 1.06, 4.0), "col_e": (8.8, 0.0, 1.06, 1.06, 2.1), "crust": (11.56, 0.0, 1.66, 1.66, 0.25)}
    CRUST = 0.22              # (how high it is against the column; from there it goes down into the lava)
    h = 0.03
    tris = 20000
    tex = 1536
    ACROSS = 1.70

    def __init__(self):
        super().__init__()
        self.of = {}
        for i, (k, c) in enumerate(self.PARTS.items()):
            if k == "crust":
                continue
            g = np.random.default_rng(700 + i * 17)
            y, at = c[4] - g.uniform(0.36, 0.95), []
            while y > 0.1:
                at.append(y)
                y -= g.uniform(0.26, 0.5) if g.random() < 0.3 else g.uniform(0.75, 1.5)      # (never even, or it looks laid by a mason)
            at = np.array(at[::-1])                    # the joints, from below
            n = len(at) + 1
            gone = []                                  # (corners broken off: drum, which corner, how much, how steep)
            for d in g.choice(np.arange(max(n - 1, 1)), size=min(max(2, n // 2), max(n - 1, 1)), replace=False):
                gone.append((int(d), int(g.integers(6)), g.uniform(0.07, 0.30), g.uniform(0.15, 1.1)))
            ends = np.concatenate([[0.0], at, [c[4]]])
            self.of[k] = dict(seed=900 + i * 31, H=c[4], at=at, mid=(ends[1:] + ends[:-1]) / 2, tilt=g.normal(0, 0.038, (len(at), 2)), bowl=g.uniform(-0.05, 0.085, len(at)), open=g.uniform(0.15, 1.0, len(at)),
                              turn=g.normal(0, 0.014, n), shift=g.normal(0, 0.007, (n, 2)), inn=g.uniform(0.0, 0.017, (n, 6)), lean=g.normal(0, 0.007, (n, 6)), gone=gone)

    def parts_of(self, name, P):
        """[which drum, how far from the nearest joint, that joint's openness, height in the drum]"""
        o = self.of[name]
        at = o["at"]
        X, Y, Z = P[:, 0], P[:, 1], P[:, 2]
        r2 = X * X + Z * Z
        w = 0.012 * noise(torch.stack([X * 3.0, Y * 0.0, Z * 3.0], -1), o["seed"])
        drum = torch.zeros(len(P), dtype=torch.long, device=P.device)
        near = torch.full_like(X, BIG)
        wide = torch.zeros_like(X)
        above = torch.full_like(X, BIG)
        for k in range(len(at)):
            s = Y - (float(at[k]) + X * float(o["tilt"][k, 0]) + Z * float(o["tilt"][k, 1]) + float(o["bowl"][k]) * (r2 - 0.4) + w)
            drum = drum + (s > 0).long()
            m = s.abs() < near
            near = torch.where(m, s.abs(), near)
            above = torch.where(m, s, above)
            wide = torch.where(m, torch.full_like(X, float(o["open"][k])), wide)
        return drum, near, wide, above

    def plates(self, P):
        """[how far out from the column's face, how wide the collar is there, how far from a crack (cells), the plate's numbers, the way from its middle]"""
        X, Z = P[:, 0], P[:, 2]
        a = torch.arange(6, device=P.device) * (math.pi / 3)
        d = (X[:, None] * torch.cos(a) + Z[:, None] * torch.sin(a)).max(dim=1).values - self.ACROSS / 2
        r = (X * X + Z * Z).sqrt().clamp(min=0.05)
        u = torch.stack([X / r, torch.zeros_like(X), Z / r], -1)
        wide = 0.29 + 0.17 * noise(u * 1.9, 40) + 0.09 * noise(u * 5.3, 41)
        xz = torch.stack([X, Z], -1) / 0.23
        q = xz + 0.30 * torch.stack([noise(P * T([4.0, 0, 4.0]), 42), noise(P * T([4.0, 0, 4.0]), 43)], -1)
        e, n, rel = cells2(q, torch.zeros_like(X).int(), 44)
        return d, wide, e, n, rel

    def crust(self, P):
        d, wide, e, n, rel = self.plates(P)
        t = (d / wide.clamp(min=0.06)).clamp(0, 1.4)
        high = self.CRUST - 0.052 * t ** 1.6 + 0.012 * (n[0] - 0.5) + 0.026 * (rel[:, 0] * (n[1] - 0.5) + rel[:, 1] * (n[2] - 0.5))
        high = high + 0.006 * fbm(P * T([9.0, 0, 9.0]), 46, 2) - 0.030 * (1 - sm(0.01, 0.10, e))
        out = (d - wide - 0.05 + 0.05 * (n[3] - 0.5)) * 0.8
        return smax(smax(P[:, 1] - high, out, 0.02), -0.06 - d, 0.01)

    def crack(self, P, drum, seed, a, b):
        """cracks down its faces, here and there: 1 in one, 0 from b (cells) away"""
        th = torch.atan2(P[:, 2], P[:, 0])
        e, r, _ = cells2(torch.stack([th * 1.15 + 0.06 * noise(P * 4.0, seed + 8), P[:, 1] * 0.55 + 0.05 * noise(P * 4.0, seed + 9)], -1), (drum * 3 + 1).int(), seed + 10)
        return (1 - sm(a, b, e)) * (r[0] > 0.6).float()

    def unseen(self, name, p):
        """(for swamp_field_build.py) which corners lie inside the column it goes round"""
        a = np.arange(6) * math.pi / 3
        return (name == "crust") & ((p[:, :1] * np.cos(a) + p[:, 2:3] * np.sin(a)).max(axis=1) < self.ACROSS / 2 - 0.035)

    def part(self, name, P):
        if name == "crust":
            return self.crust(P)
        o = self.of[name]
        seed = o["seed"]
        drum, near, wide, above = self.parts_of(name, P)
        X, Y, Z = P[:, 0], P[:, 1], P[:, 2]
        sh, tu = T(o["shift"])[drum], T(o["turn"])[drum]
        x, z = X - sh[:, 0], Z - sh[:, 1]
        a = torch.arange(6, device=P.device) * (math.pi / 3)
        ang = a[None] + tu[:, None]
        q = x[:, None] * torch.cos(ang) + z[:, None] * torch.sin(ang) - (self.ACROSS / 2 - T(o["inn"])[drum]) + (Y - T(o["mid"])[drum])[:, None] * T(o["lean"])[drum]
        two = q.topk(2, dim=1).values
        edge = two[:, 0] - two[:, 1]                   # 0 on a corner of the column
        d = 0.016 * torch.logsumexp(q / 0.016, dim=1)
        # its faces: a slow swell, and chips along every corner and joint
        lump = noise(P * T([2.6, 5.2, 2.6]), seed + 1)
        near_edge = torch.exp(-(edge / 0.085) ** 2)
        near_joint = torch.exp(-(near / 0.05) ** 2)
        chips = 0.5 - scallop(P / T([0.21, 0.13, 0.21]) + 0.4 * noise(P * 2.2, seed + 2)[:, None], seed + 3)
        d = d + 0.007 * fbm(P * T([1.7, 1.0, 1.7]), seed + 4, 2) + 0.004 + 0.008 * fbm(P * T([5.5, 0.55, 5.5]), seed + 6, 2)      # (faint flutes down its length)
        d = d + (near_edge * (0.030 * (chips + 0.12).clamp(min=0) * 2 + 0.040 * (lump - 0.12).clamp(min=0)) + near_joint * (0.020 * (chips + 0.05).clamp(min=0) * 2 + 0.028 * (lump - 0.2).clamp(min=0)))
        d = d + broken(P, seed + 5, 0.34, 0.012)
        for dr, corner, much, steep in o["gone"]:      # corners broken right off a drum
            c = (corner + 0.5) * math.pi / 3
            n = norm(np.array([math.cos(c), steep, math.sin(c)]))
            top = float(o["at"][dr]) if dr < len(o["at"]) else o["H"]
            far = self.ACROSS / 2 / math.cos(math.pi / 6)
            w = n[0] * math.cos(c) * far + n[1] * top + n[2] * math.sin(c) * far - much
            cut = P[:, 0] * float(n[0]) + P[:, 1] * float(n[1]) + P[:, 2] * float(n[2]) - float(w)
            cut = cut + 0.05 * chips + 0.02 * lump
            d = torch.where(drum == dr, smax(d, cut, 0.02), d)
        # the joints between drums: some hairlines, some open a finger wide
        o_ = wide * (0.55 + 0.45 * noise(P * 1.9, seed + 7))
        d = d + (0.008 + 0.030 * o_.clamp(min=0)) * (1 - sm(0.003, 0.009 + 0.012 * o_.clamp(min=0), near))
        d = d + 0.016 * self.crack(P, drum, seed, 0.002, 0.010)
        # its top: dished under 2 cm, cracked, a flake or two gone
        xz = torch.stack([X, Z], -1)
        e, r, _ = cells2(xz * 1.05 + 0.16 * torch.stack([noise(P * 3.0, seed + 11), noise(P * 3.0, seed + 12)], -1), torch.zeros_like(drum).int(), seed + 13)
        rr = (X * X + Z * Z).sqrt()
        t = Y - o["H"] + 0.017 * (1 - (rr / 0.8) ** 2).clamp(min=0) + 0.008 * (r[0] > 0.6).float() * sm(0.0, 0.02, e) + 0.018 * (1 - sm(0.003, 0.014, e)) + 0.004 * fbm(P * 2.4, seed + 14, 2)
        t = t + 0.02 * (chips + 0.1).clamp(min=0) * torch.exp(-(edge / 0.1) ** 2) * sm(-0.16, -0.02, d)
        return smax(d, t, 0.035)

    # how near a joint or a crack a place is: there it glows where the lava is close (the shader knows how high it stands)
    def seams(self, P):
        def one(name, Q, _):
            if name == "crust":
                d, _w, e, _n, _r = self.plates(Q)
                return torch.maximum(1 - sm(0.01, 0.11, e), 0.75 * (1 - sm(0.0, 0.03, d))) * (0.75 + 0.35 * noise(Q * 6.0, 47)).clamp(0, 1)
            drum, near, wide, _a = self.parts_of(name, Q)
            seed = self.of[name]["seed"]
            j = (1 - sm(0.004, 0.03 + 0.05 * wide, near)) * (0.55 + 0.45 * noise(Q * 5.0, seed + 20)).clamp(0, 1)
            return torch.maximum(j, 0.9 * self.crack(Q, drum, seed, 0.004, 0.028))
        return self.each(P, one, 0.0)

    def worn(self, P):
        """[how much a place is worn, on a corner or a drum's lip: weather and boots; its drum lighter or darker than the others; the soot along its cracks]"""
        def one(name, Q, _):
            if name == "crust":
                return torch.zeros(len(Q), 3, device=Q.device)
            o = self.of[name]
            drum, near, _w, _a = self.parts_of(name, Q)
            sh, tu = T(o["shift"])[drum], T(o["turn"])[drum]
            x, z = Q[:, 0] - sh[:, 0], Q[:, 2] - sh[:, 1]
            ang = (torch.arange(6, device=Q.device) * (math.pi / 3))[None] + tu[:, None]
            two = (x[:, None] * torch.cos(ang) + z[:, None] * torch.sin(ang)).topk(2, dim=1).values
            edge = two[:, 0] - two[:, 1]
            n = noise(Q * T([5.0, 3.2, 5.0]), o["seed"] + 30)
            corner = torch.exp(-(edge / (0.075 + 0.045 * n)) ** 2) * sm(0.68, 0.80, two[:, 0])       # (not on its top)
            lip = torch.exp(-((near - 0.035) / 0.030) ** 2) * sm(-0.25, 0.45, noise(Q * T([3.1, 0.6, 3.1]), o["seed"] + 31))
            rim = torch.exp(-((o["H"] - Q[:, 1]).clamp(min=0) / 0.05) ** 2) * sm(0.70, 0.80, two[:, 0])
            return torch.stack([torch.maximum(torch.maximum(corner, 0.75 * lip), rim) * (0.72 + 0.5 * n), A.hsh(drum.int(), drum.int() * 0 + o["seed"]) - 0.5,
                                torch.maximum(0.9 * (1 - sm(0.0, 0.08, near)), self.crack(Q, drum, o["seed"], 0.01, 0.15)) * (0.65 + 0.6 * n).clamp(0, 1)], -1)
        return self.each(P, one, 0.0)

    def grained(self, P, N):
        a = look3("basalt", P, N, 1.5)
        side = (1 - N[:, 1].abs() * 1.4).clamp(0, 1)
        # chisel bands: each step the crack took as the column cooled
        u = P[:, 1] / 0.075 + 0.55 * noise(P * T([1.4, 0.8, 1.4]), 61)
        f = u - torch.floor(u)
        band = A.hsh(torch.floor(u).int(), torch.floor(u).int() * 0 + 3)
        ridge = (1 - sm(0.0, 0.16, torch.minimum(f, 1 - f))) * (0.4 + 0.6 * sm(-0.3, 0.4, noise(P * 1.7, 62)))
        h = a[:, 0] * (0.0050 + 0.0035 * band * side) - 0.0022 * ridge * side + (band - 0.5) * 0.0018 * side + 0.0012 * noise(P * 48, 5)
        return h, a[:, 1] - 0.35 * ridge * side + (band - 0.5) * 0.35 * side

    def colours(self, P, n1, N, fine, light, bulge, ao):
        broad, mid = fbm(P * 0.9, 81, 3), fbm(P * 3.1, 84, 3)
        w = self.worn(P)
        r = 0.35 + 0.08 * broad + 0.07 * mid + 0.16 * light + 0.09 * w[:, 1] + 0.46 * sm(0.22, 0.85, w[:, 0] + 0.34 * light + 0.22 * mid)
        r = r + 0.30 * sm(0.06, 0.5, bulge) - 0.24 * sm(0.05, 0.6, -bulge)              # worn edges pale, joints dark
        r = r + 0.10 * fbm(P * T([6.0, 0.45, 6.0]), 95, 3) * (1 - n1[:, 1].abs())                # (streaks down its faces)
        r = r - 0.36 * w[:, 2]
        ash = sm(0.55, 0.95, n1[:, 1] + 0.22 * mid + 0.10 * light) * (0.45 + 0.55 * sm(-0.4, 0.4, broad + 0.6 * mid))
        # rust: thin runs of it down the faces, from the joints and the cracks
        rust = sm(0.10, 0.55, fbm(P * T([3.4, 0.75, 3.4]), 88, 3) + 0.25 * mid) * sm(-0.05, 0.4, fbm(P * T([0.7, 1.1, 0.7]), 92, 2)) * 0.75
        low = (P[:, 0] > self.PARTS["crust"][0] - self.PARTS["crust"][2]).float()       # (the crust: darker, no ash on it yet)
        r, ash = r - 0.14 * low, ash * (1 - 0.8 * low)
        return torch.stack([r, ash, rust.clamp(0, 1), self.seams(P)], -1)


A.PIECES.clear()
A.PIECES.update({"basalt": Basalt})
sys.modules.setdefault("swamp_field", sys.modules[__name__])      # (run on its own, or loaded: the others get this one, not a second copy)
for _m in ("swamp_field_bone", "swamp_field_wood", "swamp_field_tube"):
    if os.path.exists(os.path.join(HERE, _m + ".py")):
        __import__(_m)


def _sky_of(air, P, N, far, rays=48, ground=True):
    return _sky(air, P, N, far, 32 if DRAFT else rays, GROUND)


DRAFT = "--draft" in sys.argv
GROUND = True
A.sky = _sky_of

if __name__ == "__main__":
    for name in [a for a in sys.argv[2:] if not a.startswith("--")]:
        GROUND = getattr(A.PIECES[name], "grounded", True)
        {"shape": A.shape, "paint": lambda n: A.paint(n, DRAFT, 6), "grain": lambda n: None}[sys.argv[1]](name)
        if sys.argv[1] in ("paint", "grain") and hasattr(A.PIECES[name], "close_up"):
            A.PIECES[name].close_up()                    # (its own grain from close by: KIT_close.png. grain: only that)
