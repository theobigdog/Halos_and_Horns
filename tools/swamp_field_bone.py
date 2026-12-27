# The lava swamp's bone kit (loaded by tools/swamp_field.py): what the backbone roads and the steps of fallen vertebrae are put
# together from. Something enormous lay down here: its backbone lies belly up, and people walk on the worn underside.
#   python tools/swamp_field.py shape bone     paint bone
# Every size here is a first guess, but for the ones people walk on: those are the rough map's blocks (swamp_field_layout.json).
import math

import numpy as np
import torch

import ash_sculpt as A
from ash_sculpt import BIG, T, broken, fbm, sm, smax, smin
from swamp_field import _N27, Kit, noise, scallop


def curve(x, xs, ys, n=2048):
    """a smooth line through (xs, ys), looked up at x (held at its ends)"""
    xs, ys = np.array(xs, dtype=np.float64), np.array(ys, dtype=np.float64)
    m = np.gradient(ys, xs)
    at = np.linspace(xs[0], xs[-1], n)
    i = np.clip(np.searchsorted(xs, at, side="right") - 1, 0, len(xs) - 2)
    w = xs[i + 1] - xs[i]
    t = (at - xs[i]) / w
    v = (2 * t ** 3 - 3 * t ** 2 + 1) * ys[i] + (t ** 3 - 2 * t ** 2 + t) * w * m[i] + (3 * t ** 2 - 2 * t ** 3) * ys[i + 1] + (t ** 3 - t ** 2) * w * m[i + 1]
    v = T(v)
    q = ((x - float(xs[0])) / float(xs[-1] - xs[0])).clamp(0, 1) * (n - 1)
    j = q.floor().clamp(max=n - 2).long()
    return v[j] + (v[j + 1] - v[j]) * (q - j)


def oval(x, y, a, b, p=2.0):
    """distance to an oval of half sizes a and b (p over 2: squarer), true near its line"""
    u, v = (x.abs() / a).clamp(min=1e-3), (y.abs() / b).clamp(min=1e-3)
    up, vp = u ** p, v ** p
    s = up + vp
    g = ((up / u / a) ** 2 + (vp / v / b) ** 2).sqrt() * s ** (1 / p - 1)
    return (s ** (1 / p) - 1) / g.clamp(min=1e-3)


def egg(P, c, r):
    q = (P - T(c)) / T(r)
    e = q.norm(dim=-1).clamp(min=1e-3)
    return (e - 1) * e / (q / T(r)).norm(dim=-1).clamp(min=1e-3)


def splits(P, S, seed, along, jit=0.85):
    """how far (m) to the nearest wall between cells S big, that cell's number 0..1, and how much the wall runs along the grain (axis
    `along`) and not across it: bone splits lengthwise, so its cells are long"""
    q = P / S
    i = torch.floor(q)
    g = (i[:, None] + _N27[None]).int()
    s = torch.full_like(g[..., 0], seed)
    at = (g[..., 0], g[..., 1], g[..., 2])
    o = _N27[None] + 0.5 + (torch.stack([A.hsh(*at, s), A.hsh(*at, s + 1), A.hsh(*at, s + 2)], -1) - 0.5) * jit - (q - i)[:, None]
    k = (o * o).sum(-1).argmin(1)
    rel = o[torch.arange(len(o), device=P.device), k][:, None]
    df = o - rel
    n = df.norm(dim=-1)
    df = df / n.clamp(min=1e-4)[..., None]
    g = df / S
    gl = g.norm(dim=-1).clamp(min=1e-3)
    e = ((o + rel) * 0.5 * df).sum(-1) / gl
    e, j = torch.where(n > 1e-3, e, torch.full_like(e, BIG)).min(1)
    i = torch.arange(len(o), device=P.device)
    return e, A.hsh(*at, s + 3)[i, k], 1 - sm(0.45, 0.80, (g[..., along].abs() / gl)[i, j])


class Bone(Kit):
    """WHERE EACH PART IS HELD. The kit's axes are those of the rough block it replaces (its `rot` in swamp_field_layout.json: turned
    round y, then x, then z), but for the legs, which lie down. `mark` is the point of the part, from the middle of its cell, that
    goes on the point `on` of its block.

      part            block (x, y, z)        mark                 on             which way it lies
      road_a, b, c    1.7 x 0.6 x step-.08   (0, TOP[name], 0)    top middle     belly up: +y the worn flat, +z along the road, either way round. Stretch it along z by
                                                                                 the block's length / 1.27. Wings 2.7 / 2.9 / 2.8 across (the 0.24 x 0.36 bars: they are in it).
                                                                                 road_c has no arch: for where the road comes down to the ground
      road_d, e       the same               (0, TOP[name], 0)    top middle     wings snapped off: where one hops on from a column. road_e has no arch either
      disc            the seam between two   (0, 0.575, 0)        0.025 under    z along the road, turned half way between the two. 0.30 thick, its ends inside the bones: in a
                                                                  the road's top  bend stretch it along z by (gap at the outer edge + 0.1) / 0.30, never under 1
      sacrum          2.5 x 0.7 x 2.5        (0, 0.70, 0)         top middle     +x (its broad end) away from the stump, as the block's own +x
      leg_a, b        0.34 x 4.3 x 0.4       (-2.2, LEG_Y, 0)     top middle,    lying: its head at x = -2.2, +y the side that faces out from the road. First -90 degrees round z
                                                                  0.05 higher    (-x becomes up, +y becomes +x); if the block's rot z < 0, 180 degrees round y; then the block's rot
      stub_a, b, c    0.26 x 1.05 x 0.5      (0, 0, 0)            bottom middle  +x faces out: if the block's rot z > 0, first 180 degrees round y
      fall_a, b, c    1.25 x 0.87 x 1.25     (0, 0.87, 0)         top middle     on end, what is left of its arch to -z (up to 0.19 past the block there, 0.05 else): turn that to
                                                                                 where nobody climbs. A stack: one every 0.87 m down, each turned another way"""
    TOP = {"road_a": 0.96, "road_b": 0.93, "road_c": 0.72, "road_d": 0.94, "road_e": 0.70}
    LEG_Y = 0.23
    PARTS = {"road_a": (0.0, 0.0, 1.6, 0.76, 0.96), "road_b": (3.2, 0.0, 1.6, 0.76, 0.93), "road_c": (6.4, 0.0, 1.6, 0.76, 0.72),
             "road_d": (-0.5, 1.6, 1.1, 0.84, 0.94), "road_e": (1.7, 1.6, 1.1, 0.84, 0.70),
             "fall_a": (3.62, 1.6, 0.82, 0.84, 0.87), "fall_b": (5.26, 1.6, 0.82, 0.84, 0.87), "fall_c": (6.9, 1.6, 0.82, 0.84, 0.87),
             "sacrum": (-0.22, 3.82, 1.38, 1.38, 0.70),
             "leg_a": (3.5, 2.8, 2.34, 0.36, 0.5), "leg_b": (3.5, 3.52, 2.34, 0.36, 0.5),
             "disc": (2.16, 4.22, 1.0, 0.34, 0.575),
             "stub_a": (3.46, 4.3, 0.3, 0.42, 1.05), "stub_b": (4.06, 4.3, 0.3, 0.42, 1.05), "stub_c": (4.66, 4.3, 0.3, 0.42, 1.05)}
    # (about how many of the triangles each kind should get: a road vertebra 900, a fallen one 1,200, the sacrum 1,500, a leg 400, a stub 200, the disc 200)
    h = 0.025
    tris = 15500
    tex = 1536

    LONG = 0.635                    # half a road vertebra
    ROAD = {  # waist: how wide and deep; where it is; the wings' reach (0: snapped off); is the arch there, how long its spine; what broke off its lower rims
        "road_a": dict(seed=1100, waist=(0.800, 0.43), mid=0.03, wings=(1.35, 1.35), swing=(0.05, -0.02), arch=1.0, spine=0.95, skew=0.05,
                       gone=[((0.80, -0.36, 0.60), (0.75, -0.45, 0.55), 0.09), ((-0.35, -0.58, -0.62), (-0.1, -0.8, -0.6), 0.07)]),
        "road_b": dict(seed=1210, waist=(0.812, 0.46), mid=-0.05, wings=(1.45, 1.45), swing=(-0.05, 0.06), arch=0.9, spine=0.86, skew=-0.07,
                       gone=[((-0.82, -0.30, 0.61), (-0.7, -0.62, 0.6), 0.12), ((0.45, -0.57, 0.62), (0.2, -0.8, 0.6), 0.10)]),
        "road_c": dict(seed=1330, waist=(0.795, 0.41), mid=0.07, wings=(1.40, 1.40), swing=(0.03, 0.05), arch=0.0, spine=0.0, skew=0.09,
                       gone=[((0.82, -0.32, -0.61), (0.7, -0.62, -0.55), 0.13), ((-0.6, -0.5, 0.62), (-0.4, -0.75, 0.55), 0.06), ((0.1, -0.6, 0.62), (0.0, -0.7, 0.7), 0.05)]),
        "road_d": dict(seed=1470, waist=(0.806, 0.44), mid=-0.02, wings=(0, 0), swing=(0.04, 0.0), arch=1.0, spine=0.93, skew=-0.04,
                       gone=[((-0.8, -0.38, -0.6), (-0.7, -0.5, -0.5), 0.08), ((0.7, -0.45, 0.62), (0.6, -0.55, 0.6), 0.11)]),
        "road_e": dict(seed=1560, waist=(0.798, 0.42), mid=0.05, wings=(0, 0), swing=(-0.03, 0.03), arch=0.0, spine=0.0, skew=0.06,
                       gone=[((0.3, -0.58, -0.62), (0.15, -0.75, -0.65), 0.12), ((0.83, -0.3, 0.6), (0.75, -0.55, 0.5), 0.08), ((-0.82, -0.3, 0.6), (-0.7, -0.62, 0.55), 0.10)])}

    def __init__(self):
        super().__init__()
        self.known = {}

    # ------------------------------------------------ what all of them share

    def frame(self, name, P):
        """[how much the grain runs across here (the wings), which way it runs else, the seed]"""
        kind = name[:4]
        along = {"road": 2, "fall": 1, "sacr": 0, "leg_": 0, "disc": 0, "stub": 1}[kind]
        across = sm(0.74, 0.92, P[:, 0].abs()) if kind == "road" else torch.zeros_like(P[:, 0])
        return across, along, 3000 + 97 * list(self.PARTS).index(name)

    def onto(self, name, P):
        """the nearest place on the part's plain outline. Cracks are laid out there, so each goes straight in from the skin: one that happens
        to run along just under it would take a whole patch of skin away"""
        x, y, z = P[:, 0], P[:, 1], P[:, 2]
        kind = name[:4]

        def round_(u, v, a, b):
            """out from the middle to an oval, and how deep under it"""
            e = ((u / a) ** 2 + (v / b) ** 2).sqrt().clamp(min=0.35)
            return u / e, v / e, (1 - e) * min(a, b)
        if kind == "road":
            top, L = self.TOP[name], self.LONG
            Y = y - top
            u, v, deep = round_(x, Y.clamp(max=0), 0.80, 0.52)
            Q = torch.stack([u, v, z], -1)
            Q = torch.where((-Y < deep)[:, None], torch.stack([x, 0 * x, z], -1), Q)
            Q = torch.where((L - z.abs() < torch.minimum(-Y, deep))[:, None], torch.stack([x, Y, torch.sign(z) * L], -1), Q)
            r = ((Y + 0.33) ** 2 + z ** 2).sqrt().clamp(min=0.02)
            return torch.where((x.abs() > 0.88)[:, None], torch.stack([x, -0.33 + (Y + 0.33) * 0.15 / r, z * 0.15 / r], -1), Q)
        if kind == "fall":
            u, v, deep = round_(x, z, 0.54, 0.51)
            ends = torch.minimum(0.87 - y, y)
            return torch.where((ends < deep)[:, None], torch.stack([x, torch.where(y > 0.43, 0.87, 0.0), z], -1), torch.stack([u, y, v], -1))
        if kind == "sacr":
            Y = y - 0.70
            side, end, flat = 1.17 + 0.07 * x - z.abs(), 1.25 - x.abs(), torch.minimum(-Y, Y + 0.48)
            Q = torch.stack([x, torch.where(Y > -0.24, 0.0, -0.48), z], -1)
            Q = torch.where((side < torch.minimum(end, flat))[:, None], torch.stack([x, Y, torch.sign(z) * 1.17], -1), Q)
            return torch.where((end < torch.minimum(side, flat))[:, None], torch.stack([torch.sign(x) * 1.25, Y, z], -1), Q)
        if kind == "leg_":
            u, v, _ = round_(y - self.LEG_Y, z, 0.15, 0.20)
            return torch.stack([x, u, v], -1)
        if kind == "stub":
            u, v, _ = round_(x, z, 0.12, 0.24)
            return torch.stack([u, y, v], -1)
        return torch.stack([x, 0 * y, z], -1)

    def cracked(self, name, P):
        """[how far to the nearest crack (m), how open it is 0..1]"""
        across, along, seed = self.frame(name, P)
        at, P = P, self.onto(name, P)
        w = torch.stack([0.045 * noise(P * 2.4 + k * 7, seed + k) + 0.016 * noise(P * 9.0 + k * 5, seed + 10 + k) for k in range(3)], -1)
        kind = name[:4]
        # (long splits in ribs; in the spongy bodies of the backbone they wander every way, as in a skull: straight ones looked like planks)
        S = np.full(3, {"road": 0.50, "sacr": 0.60, "fall": 0.46}.get(kind, 0.34))
        S[along] = {"road": 0.62, "sacr": 0.70, "fall": 0.70}.get(kind, 1.5)
        e, r, a = splits(P + w, T(S), seed + 3, along)
        if kind in ("road", "sacr", "fall"):
            a = 0.45 + 0.55 * a
        if name.startswith("road"):
            m = across > 0.5
            e2, r2, a2 = splits(P + w, T([1.1, 0.30, 0.30]), seed + 6, 0)
            e, r, a = torch.where(m, e2, e), torch.where(m, r2, r), torch.where(m, a2, a)
        much = sm(0.02, 0.70, noise(P * (2.3 if kind in ("leg_", "stub") else 1.5) + 3, seed + 9) + 0.5 * (r - 0.4)) * (1 - (4 * across * (1 - across)) ** 2) * (0.10 + 0.90 * a)
        if kind in ("road", "sacr"):                                   # (few on its ends: there it would look like dried mud)
            much = much * (1 - 0.7 * sm(0.06, 0.02, (self.LONG if kind == "road" else 1.25) - at[:, along].abs()))
        if kind == "fall":
            much = much * (1 - 0.6 * sm(0.80, 0.84, at[:, 1]))
        return e, much

    def skinned(self, name, P, d, depth=1.0, flat=0.0):
        """the bone's own surface on a shape: a slow swell, the outer layer flaked off in patches, cracks along the grain.
        flat: 1 where people walk, so all of it stays under a finger's breadth"""
        across, along, seed = self.frame(name, P)
        k = np.full(3, 5.5 if name[0] in "ls" and name != "sacrum" else 3.0)
        k[along] = 1.1 if name[0] in "ls" and name != "sacrum" else 2.2
        fl = noise(P * T(k), seed + 20) + 0.55 * noise(P * T(k) * 3.1, seed + 21)
        calm = 1 - 0.5 * flat
        d = d + 0.010 * fbm(P * 1.9, seed + 22, 2) * (1 - 0.75 * flat)
        peel = sm(0.05, 0.6, noise(P * 1.3 + 9, seed + 23))            # (a flake's edge runs out: it hasn't come off all round)
        d = d + 0.011 * depth * calm * peel * sm(0.30, 0.42, fl)
        e, much = self.cracked(name, P)
        return d + (0.004 + 0.015 * much) * depth * (1 - 0.4 * flat) * (1 - sm(0.002, 0.010 + 0.009 * much, e)) * sm(0.05, 0.3, much)

    @staticmethod
    def pits(P, seed, size, r, deep):
        """little holes strewn about, size apart, none of them round"""
        w = torch.stack([noise(P * 0.9 / size + 3 * k, seed + 70 + k) for k in range(3)], -1)
        return 1.2 * deep * (1 - sm(r * 0.05, r, scallop(P / size + 0.30 * w, seed) + 0.12 * w[:, 0]))

    def plate(self, P, inn, seed):
        """what the ends of a vertebra are like inside the rim: rough where the disc held on, riddled with pores in patches, furrows running in"""
        rough = 0.011 * (0.5 - scallop(P / 0.10, seed + 60)) + 0.007 * noise(P * 13.0, seed + 61)
        pores = self.pits(P, seed + 62, 0.075, 0.36, 0.018) * sm(-0.15, 0.40, noise(P * 2.6, seed + 63)) + self.pits(P, seed + 64, 0.042, 0.36, 0.010)
        return (rough + pores) * sm(0.03, 0.10, inn)

    @staticmethod
    def snap(d, c, P, seed, rough=0.05, size=0.17, core=1.0):
        """broken off where c > 0: a ragged break, the hard outer layer standing out round the spongy inside (core: how much. Little where
        the break runs along the skin: it would leave a shell with nothing behind it)"""
        core = core * sm(0.018, 0.05, -d)
        c = c + broken(P, seed, size, rough) + core * (0.022 + 0.030 * (0.55 - scallop(P / 0.055, seed + 9)).clamp(min=0))
        return smax(d, c, 0.012)

    def hole(self, P, at):
        """how far to the nearest of these holes, less than 0 in one"""
        c, n, r, l = T([a[0] for a in at]), T([np.array(a[1]) / np.linalg.norm(a[1]) for a in at]), T([a[2] for a in at]), T([a[3] for a in at])
        q = P[:, None] - c[None]
        t = (q * n[None]).sum(-1)
        t = torch.minimum(t.clamp(min=-0.1), l[None])
        g = (q - t[..., None] * n[None]).norm(dim=-1) - r[None] * (1 - 0.35 * (t / l[None]).clamp(0, 1))
        return g.min(1).values

    def holes(self, name, P, d, at):
        """holes where vessels ran in: [(place), (which way in), radius, how deep] (small ones shallow: the paint finds their floor)"""
        self.known[name] = at                  # (for the paint: dark inside, stained round them)
        return smax(d, -self.hole(P, at), 0.022)

    # ------------------------------------------------ the road

    def wing(self, x, Y, z, reach, swing, seed):
        """a side process, x outward from the bone's middle"""
        u = (x - 0.5) / (reach - 0.5)
        z0 = swing * curve(u, [0, 0.4, 1], [0.0, 0.3, 1.0])
        y0 = -0.33 + curve(u, [0, 0.35, 0.7, 1], [0.03, 0.020, 0.008, 0.0])
        rz = curve(u, [0, 0.2, 0.42, 0.66, 0.86, 1.0], [0.42, 0.31, 0.195, 0.145, 0.182, 0.186])
        ry = curve(u, [0, 0.2, 0.42, 0.66, 0.86, 1.0], [0.20, 0.155, 0.112, 0.090, 0.122, 0.128])
        P = torch.stack([x, Y, z], -1)
        d = oval(z - z0, Y - y0, rz, ry, 2.4)
        d = d + 0.012 * noise(P * 5.0, seed)
        # its end: a lumpy knob, with a rough hollow on one side where a rib rested
        k = 1.0 if swing > 0 else -1.0
        knob = x - reach + 0.075 * ((z - z0 + 0.03 * k) / 0.17) ** 2 + 0.040 * ((Y - y0) / 0.12) ** 2 + 0.022 * noise(P * 6.0, seed + 1)
        d = smax(d, knob, 0.08)
        rest = egg(P, (reach + 0.02, -0.28, swing + 0.10 * k), (0.085, 0.075, 0.10))
        d = smax(d, -rest, 0.03) + self.pits(P, seed + 2, 0.06, 0.40, 0.014) * sm(0.03, 0.0, rest)
        return torch.maximum(d, 0.35 - x)

    def road(self, name, P):
        o = self.ROAD[name]
        s = o["seed"]
        x, Y, z = P[:, 0], P[:, 1] - self.TOP[name], P[:, 2]
        Q = torch.stack([x, Y, z], -1)
        L = self.LONG
        low = sm(-0.03, -0.24, Y)
        xs = x + low * (0.028 * noise(Q * 1.7, s) + o["skew"] * (Y + 0.05))
        # the spool: a waist, and a lip round both ends that stands out most below
        u = torch.where(z > o["mid"], (z - o["mid"]) / (L - o["mid"]), (o["mid"] - z) / (L + o["mid"])).clamp(0, 1.1)
        th = torch.atan2(Y + 0.04, xs)
        lip = 0.03 * noise(torch.stack([th * 2.2, torch.sign(z) * 3.0, th * 0], -1), s + 2)        # (nowhere quite as broad)
        f = 0.42 * u ** 2 + 0.58 * sm(0.60 + lip, 0.90 + lip, u)
        a = o["waist"][0] + 0.030 - 0.115 * low + (0.866 - o["waist"][0] - 0.030 + 0.115 * low) * f     # (up where people walk it hardly draws in)
        b = o["waist"][1] + (0.565 - o["waist"][1]) * f
        d = oval(xs, Y + 0.04, a, b, 2.05 + 0.75 * f)
        d = d + low * 0.030 * (1 - f) * sm(0.2, 0.7, u) * (0.5 + 0.5 * noise(torch.stack([th * 5.0, th * 0, z * 1.5], -1), s + 3))    # (furrows under the lip)
        # the worn flat people walk on, dished by a finger's breadth, a shallow gutter inside each rim, a faint keel down its middle
        flat = 0.015 * (1 - f) + 0.007 * torch.exp(-((u - 0.74) / 0.07) ** 2) - 0.008 * torch.exp(-(x / 0.08) ** 2) * (1 - f)
        comb = noise(torch.stack([x * 15.0 + noise(Q * 4.0, s + 15), torch.sign(z) * 3.0, z * 2.0], -1), s + 16)
        flat = flat + 0.0075 * (comb + 0.2).clamp(min=0) * sm(0.70, 0.90, u)
        flat = flat - 0.006 + 0.020 * (1 - f) * sm(0.52, 0.80, x.abs()) + 0.010 * torch.exp(-((u - 0.74) / 0.07) ** 2) * sm(0.45, 0.75, x.abs())
        d = smax(d, Y + flat, 0.05 + 0.06 * (1 - f))
        # its ends: a rim, then a dished plate with growth rings, pitted
        inn = -d
        bowl = 0.052 * sm(0.055, 0.26, inn) + self.plate(Q, inn, s + 4)
        end = z.abs() - L + 0.022 * (x / 0.85) ** 2 + 0.013 * noise(Q * 3.4, s + 6) + bowl
        near = torch.exp(-((d - end) / 0.075) ** 2)
        chip = 0.52 - scallop(Q / 0.15 + 0.4 * noise(Q * 3.0, s + 7)[:, None], s + 8)
        worn = noise(Q * 2.4, s + 9)
        d = smax(d, end, 0.035 + 0.045 * low)
        d = d + near * (0.036 * (chip + 0.05).clamp(min=0) * 2 * (0.65 + 0.35 * low) + (0.030 + 0.020 * low) * (worn - 0.10).clamp(min=0))
        for i, (c, n, much) in enumerate(o["gone"]):      # pieces broken off its lower rims
            n = np.array(n) / np.linalg.norm(n)
            d = self.snap(d, (Q @ T(n)) - float(np.dot(c, n)) + much, Q, s + 10 + i, 0.045, 0.2, 0.3)
        # small holes round the waist, close under the lips
        d = d + low * self.pits(Q, s + 14, 0.13, 0.27, 0.030) * sm(0.35, 0.7, u) * (1 - sm(0.84, 0.92, u))
        # the wings, or what is left of them
        for k, side in enumerate((1.0, -1.0)):
            reach = o["wings"][k]
            w = self.wing(x * side, Y, z, reach or 1.35, o["swing"][k] * 1.0, s + 20 + 5 * k)
            if not reach:
                w = self.snap(w, x * side - 0.895 + 0.22 * (z if k else -z) + 0.10 * (Y + 0.33), Q, s + 23 + 5 * k, 0.05, 0.13)
            d = smin(d, w, 0.17)
        # its arch and the stump of its spine, underneath; the groove the cord lay in
        zc = 0.05
        tube = oval(x, Y + 0.655, T(0.215), T(0.105), 2.3)
        if o["arch"]:
            top = -0.96 + 0.05
            ring = oval(x, Y + 0.585, T(0.385), T(0.235) * o["arch"], 2.5).abs() - (0.062 + 0.02 * noise(Q * 3.4, s + 30))
            long = 0.285 - 0.10 * sm(0.62, 0.80, -Y) * (1 - sm(0.0, 0.3, x.abs()))
            ring = smax(ring, (z - zc).abs() - long + 0.015 * noise(Q * 5.0, s + 31), 0.07)
            ring = smax(ring, Y + 0.45, 0.03)
            for sx in (-1, 1):            # the small joints reaching to the next one's
                for e in (-1, 1):
                    ring = smin(ring, egg(Q, (sx * 0.30, -0.735 - 0.02 * e, zc + e * 0.30), (0.10, 0.078, 0.135)), 0.12)
            ring = ring + 0.016 * noise(Q * 7.5, s + 36)
            spine = oval(x - 0.02 * noise(Q * 3.0, s + 32), z - zc + 0.10 * (Y + 0.8), T(0.058), T(0.20), 2.2)
            spine = smax(spine, Y + 0.70, 0.04)
            ring = smin(ring, spine, 0.09)
            ring = self.snap(ring, -Y - o["spine"] + 0.02 + 0.10 * (z - zc), Q, s + 33, 0.045, 0.12)
            d = smin(d, ring, 0.10)
            d = smax(d, -tube, 0.05)
        else:
            legs = smin(egg(Q, (0.37, -0.56, zc), (0.11, 0.16, 0.25)), egg(Q, (-0.37, -0.56, zc - 0.02), (0.12, 0.16, 0.22)), 0.02)
            legs = self.snap(legs, -Y - 0.655 + 0.12 * (z - zc) + 0.05 * x, Q, s + 33, 0.05, 0.13)
            d = smax(smin(d, legs, 0.10), -oval(x, Y + 0.615, T(0.235), T(0.095), 2.3), 0.05)
        flat = sm(-0.07, -0.03, Y)
        d = self.skinned(name, P, d, 1.0, flat)
        g = np.random.default_rng(s)
        at = [((sx * g.uniform(0.10, 0.2), -0.005, o["mid"] + g.uniform(-0.12, 0.12)), (0.2 * sx, -1, 0.1), g.uniform(0.026, 0.04), 0.045) for sx in (-1, 1)]
        at += [((sx * 0.78, -0.13 - 0.2 * g.random(), sz * g.uniform(0.39, 0.45)), (-sx, 0.1, -0.2 * sz), g.uniform(0.020, 0.034), 0.07) for sx in (-1, 1) for sz in (-1, 1)]
        return self.holes(name, Q, d, at)

    def disc(self, name, P):
        """dried cartilage: rings of fibre round a sunken middle"""
        x, Y, z = P[:, 0], P[:, 1] - 0.575, P[:, 2]
        d = oval(x, Y + 0.02, T(0.832), T(0.545), 2.7)
        d = smax(d, Y + 0.006 + 0.008 * noise(P * T([2.5, 1, 6]), 41), 0.05)
        w = z + 0.012 * noise(P * T([3.0, 3.0, 1.0]), 42)
        d = d + 0.004 * noise(torch.stack([x * 4.0, Y * 4.0, w * 34.0], -1), 44) + 0.010 * (1 - sm(0.0, 0.06, w.abs())) + 0.016 * noise(P * T([6, 6, 9]), 43)
        d = d + 0.020 * sm(0.15, 0.6, noise(P * T([3.2, 3.2, 1.0]) + 3, 45))                 # (it shrank and tore as it dried)
        d = smax(d, z.abs() - 0.15, 0.02)
        return self.skinned(name, P, d, 0.8, 0.5)

    # ------------------------------------------------ where the roads begin

    @staticmethod
    def nerves():
        """the holes in the sacrum: two rows, drawing together toward its narrow end"""
        rows = [(-0.78, 0.070), (-0.28, 0.090), (0.24, 0.108), (0.75, 0.118)]
        return [((c, -0.03, sz * (0.565 + 0.15 * c)), (0.25, -1.0, 0.75 * sz), r * (1.0 if sz > 0 else 0.88), 0.22) for c, r in rows for sz in (-1, 1)]

    def sacrum(self, name, P):
        """five vertebrae grown into one broad plate, its smooth hollow side up: +x its broad end"""
        x, Y, z = P[:, 0], P[:, 1] - 0.70, P[:, 2]
        Q = torch.stack([x, Y, z], -1)
        s = 1700
        low = sm(-0.03, -0.2, Y)
        # its outline: broad shoulders, narrowing a little; a notch where one grew on to the next
        wide = curve(x, [-1.3, -1.0, -0.4, 0.2, 0.75, 1.3], [1.07, 1.12, 1.19, 1.24, 1.262, 1.25])
        joint = torch.stack([(x - c).abs() for c in (-0.78, -0.28, 0.24)], -1).min(1).values
        notch = 0.085 * torch.exp(-(joint / 0.095) ** 2) - 0.015
        out = z.abs() - wide + notch * (0.6 + 0.8 * low) + low * (0.025 * noise(Q * 2.0, s) + 0.20 * (-Y - 0.1).clamp(min=0) ** 1.5 * 1.6)
        ends = torch.where(x > 0, x - 1.25, -x - 1.25) + 0.018 * noise(Q * 2.2, s + 1) + low * 0.05 * (z.abs() / 0.9) ** 2
        d = smax(out, ends, 0.22)
        under = 0.50 - 0.09 * (z / 1.1) ** 2 - 0.05 * sm(0.2, 1.2, -x) + 0.03 * noise(Q * 2.4, s + 2) + 0.025 * (1 - sm(0.0, 0.10, joint))
        d = smax(d, -Y - under, 0.16)
        # its top: seams where the bodies grew together stand up a little, hollows between
        half = 0.40 + 0.10 * x + 0.035 * torch.exp(-(joint / 0.12) ** 2)         # (the row of bodies down its middle, each with its own waist)
        body = 1 - sm(-0.03, 0.05, z.abs() - half)
        flat = 0.008 - 0.015 * torch.exp(-(joint / 0.050) ** 2) * body + 0.004 * noise(Q * 2.0, s + 3)
        flat = flat + 0.011 * torch.exp(-((z.abs() - half - 0.03) / 0.035) ** 2) - 0.040 * sm(-0.30, 0.0, out) * sm(-0.6, 0.5, x)      # (its shoulders turn up a little)
        at = self.nerves()
        for (c, _, z0), _, r, _ in at:             # (a furrow runs out to the side from each of the holes: there the nerve lay)
            o = (z - z0) * math.copysign(1.0, z0)
            flat = flat + 0.024 * torch.exp(-((x - c - 0.22 * o + 0.02 * noise(Q * 4.0, s + 12)) / (r * 0.75)) ** 2) * sm(-0.09, 0.03, o) * (1 - sm(0.1, 0.55, o))
        d = smax(d, Y + flat, 0.05 + 0.10 * sm(0.02, 0.05, notch))
        near = torch.exp(-((d + 0.0) / 0.06) ** 2) * sm(0.12, 0.02, (out - Y).abs())
        chip = 0.52 - scallop(Q / 0.17 + 0.4 * noise(Q * 3.0, s + 4)[:, None], s + 5)
        d = d + near * 0.05 * (chip + 0.05).clamp(min=0)
        # the rough ear-shaped joints on its sides, the dished plate on its broad end
        d = d + low * sm(0.0, 0.5, x) * (self.pits(Q, s + 6, 0.12, 0.45, 0.028) + 0.012 * noise(Q * 8.0, s + 7)) * sm(1.0, 1.15, z.abs())
        plate = oval(z, Y + 0.25, T(0.52), T(0.215), 2.4)
        d = smin(d, smax(plate, x - 1.262, 0.03).clamp(min=-0.2) + (x < 0.9).float() * 2, 0.05)
        d = smax(d, -egg(Q, (1.40, -0.25, 0.0), (0.20, 0.165, 0.43)), 0.03)
        d = d + self.pits(Q, s + 8, 0.08, 0.40, 0.02) * sm(1.12, 1.2, x) * (1 - sm(-0.02, 0.02, plate))
        # underneath: a broken crest down the middle, a row of knobs either side
        crest = oval(z - 0.02 * noise(Q * 2.0, s + 9), Y + 0.45, T(0.085), T(0.25), 2.2)
        crest = smax(crest, x.abs() - 1.02, 0.10) + 0.09 * torch.exp(-(joint / 0.075) ** 2)
        crest = self.snap(crest, -Y - 0.675 + 0.03 * noise(Q * 3.0, s + 10), Q, s + 11, 0.05, 0.14)
        d = smin(d, crest, 0.12)
        for sz in (-1, 1):
            for c in (-0.98, -0.52, -0.02, 0.52):
                d = smin(d, egg(Q, (c, -0.46, sz * (0.62 + 0.10 * c)), (0.19, 0.075, 0.09)) + 0.022 * noise(Q * 6.5, s + 15), 0.15)
        d = self.skinned(name, P, d, 1.0, sm(-0.07, -0.03, Y))
        # the holes its nerves came out by, two rows drawing together; small ones for vessels
        at += [((c, -0.005, z0), (0.1, -1, 0.1), 0.028, 0.045) for c, z0 in ((-0.5, 0.12), (0.03, -0.16), (0.5, 0.09), (-1.0, -0.2))]
        # (longer than broad, none of them round)
        return self.holes(name, Q + 0.030 * torch.stack([noise(Q * 6.0, s + 13), 0 * x, noise(Q * 6.0, s + 14)], -1), d, at)

    # ------------------------------------------------ what it stands on, and what stands on it

    def leg(self, name, P):
        """a rib, lying: t runs down from its head, y is out from the road"""
        b = name == "leg_b"
        s = 1850 + 40 * b
        t, y, z = P[:, 0] + 2.2, P[:, 1] - self.LEG_Y, P[:, 2]
        Q = torch.stack([t, y, z], -1)
        c = curve(t, [0, 0.35, 1.0, 1.8, 2.7, 3.5, 4.4], [-0.035, -0.022, 0.006, 0.020, 0.008, -0.014, -0.028] if not b else [-0.032, -0.026, -0.006, 0.014, 0.018, -0.002, -0.022])
        side = curve(t, [0, 1.0, 2.2, 3.4, 4.4], [0.0, 0.012, -0.018, -0.010, 0.012]) * (-1 if b else 1)
        ry = curve(t, [0, 0.12, 0.30, 0.52, 0.85, 1.8, 3.0, 4.0, 4.4], [0.130, 0.168, 0.120, 0.168, 0.162, 0.160, 0.163, 0.168, 0.172])
        rz = curve(t, [0, 0.12, 0.30, 0.52, 0.85, 1.8, 3.0, 4.0, 4.4], [0.150, 0.195, 0.140, 0.185, 0.182, 0.200, 0.218, 0.212, 0.205])
        if b:                                  # (this one broke once, and healed thick)
            k = torch.exp(-((t - 2.05) / 0.20) ** 2)
            lump = 0.5 + 0.5 * noise(Q * 5.0, s + 1)
            ry, rz = ry + 0.030 * k * lump, rz + 0.030 * k * lump
        tw = curve(t, [0, 1.0, 4.4], [0.0, 0.10, -0.12]) * (-1 if b else 1)
        yy, zz = (y - c) * torch.cos(tw) + (z - side) * torch.sin(tw), (z - side) * torch.cos(tw) - (y - c) * torch.sin(tw)
        d = oval(zz, yy, rz, ry, 2.15)
        d = smax(d, -yy - 0.86 * ry, 0.06)                                                # (flat inside, round outside, drawn out to an edge below)
        d = smin(d, egg(Q, (0.09, 0.02, 0.09 if b else -0.09), (0.10, 0.13, 0.12)), 0.08) + 0.016 * noise(Q * 6.5, s + 5) * sm(0.7, 0.3, t)
        d = smin(d, egg(Q, (0.50, 0.125, 0.02), (0.17, 0.085, 0.13)), 0.10)              # the knob that leaned on the next bone's wing
        d = smax(d, -egg(Q, (0.50, 0.262, 0.02), (0.11, 0.075, 0.085)), 0.03)
        d = smax(d, -t + 0.02 + 0.03 * (z / 0.15).abs() + self.pits(Q, s + 2, 0.07, 0.4, 0.015), 0.10)
        # the groove along the inside of its edge, where the vessels lay
        fade = sm(0.6, 1.1, t) * (1 - sm(3.2, 4.0, t))
        d = smax(d, -(oval(zz - 0.075, yy + 0.86 * ry + 0.008, T(0.062), T(0.050), 2.0) + 0.05 * (1 - fade)), 0.05)
        # a ridge the muscles held on to
        d = d - 0.018 * torch.exp(-((zz + 0.09) / 0.030) ** 2) * sm(0.0, 0.05, yy) * sm(0.7, 1.2, t) * (1 - sm(2.8, 3.6, t))
        chip = 0.5 - scallop(Q / T([0.24, 0.12, 0.12]), s + 3)
        d = d + 0.022 * chip.clamp(min=0) * sm(0.15, 0.5, noise(Q * 1.6, s + 4)) * 2
        d = smax(d, t - 4.4, 0.01)
        d = self.skinned(name, P, d, 1.05)
        g = np.random.default_rng(s)
        at = [((tt, -0.12, g.uniform(-0.06, 0.02)), (0.7, 1, 0), g.uniform(0.02, 0.03), 0.06) for tt in (0.95, 1.7 + 0.2 * b, 2.75)] + [((0.33, 0.12, 0.05), (0.3, -1, 0), 0.026, 0.06)]
        return self.holes(name, Q, d, at)

    def stub(self, name, P):
        """a rib snapped off knee high: +x the outside of the curve"""
        i = "abc".index(name[-1])
        s = 1950 + 30 * i
        x, y, z = P[:, 0], P[:, 1], P[:, 2]
        v = y / 1.05
        c = curve(v, [0, 0.4, 1], [[-0.015, 0.012, -0.012], [0.0, 0.015, 0.0], [-0.02, 0.0, 0.015]][i])
        rz = curve(v, [0, 0.15, 0.45, 1.0], [[0.262, 0.250, 0.226, 0.246], [0.255, 0.240, 0.232, 0.225], [0.262, 0.255, 0.238, 0.250]][i])
        rx = curve(v, [0, 0.15, 0.45, 1.0], [[0.142, 0.130, 0.112, 0.118], [0.140, 0.128, 0.118, 0.110], [0.142, 0.134, 0.115, 0.124]][i])
        lean = [0.02, -0.025, 0.0][i] * v
        d = oval(z - lean, x - c + 0.10 * (z / 0.25) ** 2 * 0.25, rz, rx, 2.4)
        d = smax(d, -oval(z - lean - 0.10, x - c + rx + 0.012, T(0.055), T(0.05), 2.0), 0.05)          # its groove
        d = d - 0.012 * torch.exp(-((z + 0.12) / 0.03) ** 2) * sm(0.0, 0.05, x) * (1 - sm(0.5, 0.9, v))
        chip = 0.5 - scallop(P / T([0.12, 0.22, 0.12]), s + 3)
        d = d + 0.022 * chip.clamp(min=0) * sm(0.1, 0.5, noise(P * 2.0, s + 4)) * 2
        # how it broke: a long splinter; stepped; nearly square across, a corner gone
        zz = z + 0.03 * noise(P * 6.0, s + 5)
        if i == 0:
            c = y - 1.055 + 0.13 * sm(-0.02, 0.24, zz) + 0.05 * sm(0.06, -0.10, x)
        elif i == 1:
            c = y - 1.045 + 0.09 * sm(-0.005, -0.03, zz) + 0.10 * (zz - 0.05).clamp(min=0) + 0.05 * sm(-0.12, -0.14, zz)
        else:
            c = torch.maximum(y - 1.045 + 0.08 * x, 0.62 * y + 0.78 * (zz - 0.25) - 0.62 * 0.90)
        d = self.snap(d, c, P, s + 6, 0.035, 0.11)
        d = self.skinned(name, P, d, 0.95)
        return self.holes(name, P, d, [((-0.1, 0.42 + 0.1 * i, -0.05), (1, 0.6, 0), 0.024, 0.05), ((0.12, 0.3, 0.08), (-1, 0.3, 0), 0.02, 0.05)])

    # ------------------------------------------------ the steps

    FALL = {"fall_a": dict(seed=2100, waist=(0.485, 0.450), mid=0.43, back="arch", gone=[((0.5, 0.10, 0.36), (0.6, -0.4, 0.6), 0.10)]),
            "fall_b": dict(seed=2230, waist=(0.505, 0.44), mid=0.47, back="stumps", gone=[((-0.35, 0.87, -0.52), (-0.5, 0.62, -0.6), 0.10), ((-0.45, 0.05, 0.42), (-0.6, -0.5, 0.55), 0.07)]),
            "fall_c": dict(seed=2370, waist=(0.475, 0.465), mid=0.40, back="one", gone=[((0.45, 0.87, -0.46), (0.55, 0.65, -0.5), 0.07), ((0.1, 0.03, 0.58), (0.1, -0.6, 0.75), 0.09)])}

    def fallen(self, name, P):
        o = self.FALL[name]
        s, H = o["seed"], 0.87
        x, y, z = P[:, 0], P[:, 1], P[:, 2]
        u = torch.where(y > o["mid"], (y - o["mid"]) / (H - o["mid"]), (o["mid"] - y) / (o["mid"] + 0.02)).clamp(0, 1.1)
        th = torch.atan2(z, x)
        ring = torch.stack([torch.cos(th) * 1.3, torch.sign(y - o["mid"]) * 3.0, torch.sin(th) * 1.3], -1)
        lip = 0.05 * noise(ring, s + 2)
        f = 0.38 * u ** 2 + 0.62 * sm(0.56 + lip, 0.90 + lip, u)
        a = o["waist"][0] + (0.632 - o["waist"][0]) * f
        b = o["waist"][1] + (0.600 - o["waist"][1]) * f
        xs, zs = x + 0.03 * (1 - f) * noise(P * 1.8, s), z + 0.03 * (1 - f) * noise(P * 1.8 + 5, s + 1)
        d = oval(xs, zs, a, b, 2.45) + 0.012 * f * noise(ring * 2.0, s + 3)
        d = smax(d, -(oval(x, z + 0.66, T(0.20), T(0.115), 2.2)), 0.08)           # (flattened where the cord ran down its back)
        d = d + 0.030 * (1 - f) * sm(0.2, 0.7, u) * (0.5 + 0.5 * noise(torch.stack([torch.cos(th) * 3.6, y * 1.5, torch.sin(th) * 3.6], -1), s + 4))
        inn = -d
        bowl = 0.024 * sm(0.05, 0.24, inn) + 0.8 * self.plate(P, inn, s + 4) + 0.007 * sm(0.0, 0.6, noise(torch.stack([torch.cos(th) * 7.0, th * 0 + 3.5, torch.sin(th) * 7.0], -1), s + 5)) * sm(0.02, 0.06, inn) * (1 - sm(0.10, 0.17, inn))
        end = y - H - 0.008 + 0.008 * noise(P * 2.2, s + 7) + bowl
        near = torch.exp(-((d - torch.maximum(end, -y)) / 0.075) ** 2)
        chip = 0.52 - scallop(P / 0.15 + 0.4 * noise(P * 3.0, s + 8)[:, None], s + 9)
        d = smax(d, end, 0.04)
        d = d + near * (0.036 * (chip + 0.05).clamp(min=0) * 2 + 0.035 * (noise(P * 2.4, s + 10) - 0.2).clamp(min=0))
        for i, (c, n, much) in enumerate(o["gone"]):
            n = np.array(n) / np.linalg.norm(n)
            d = self.snap(d, (P @ T(n)) - float(np.dot(c, n)) + much, P, s + 11 + i, 0.045, 0.2, 0.3)
        d = d + self.pits(P, s + 14, 0.13, 0.27, 0.030) * sm(0.35, 0.7, u) * (1 - sm(0.84, 0.92, u))
        # what is left of its arch, and of the wings that grew from it
        yc = 0.50
        for k, sx in enumerate((1.0, -1.0)):
            root = egg(P, (sx * 0.33, yc, -0.50), (0.105, 0.21, 0.20))
            w = oval(y - yc - 0.02, (x * sx - 0.38) * 0.62 + (z + 0.44) * 0.78, T(0.13), T(0.085), 2.2)
            w = smax(w, (x * sx - 0.38) * 0.78 - (z + 0.44) * 0.62 - 0.33, 0.05)
            w = self.snap(torch.maximum(w, 0.30 - x * sx), x * sx - 0.655 + 0.15 * (y - yc) * sx, P, s + 20 + k, 0.04, 0.12)
            root = smin(root, w, 0.10)
            if o["back"] != "arch" and not (o["back"] == "one" and k == 0):
                root = self.snap(root, -z - 0.655 + 0.15 * (y - yc), P, s + 24 + k, 0.05, 0.13)
            d = smin(d, root, 0.12)
        if o["back"] != "stumps":
            arch = oval(x, z + 0.52, T(0.33), T(0.245), 2.4).abs() - (0.078 + 0.015 * noise(P * 3.4, s + 30))
            arch = smax(arch, (y - yc).abs() - 0.18 + 0.05 * sm(0.62, 0.80, -z) + 0.015 * noise(P * 5.0, s + 31), 0.07)
            arch = smax(arch, z + 0.40, 0.03)
            sp = smax(oval(x, y - yc + 0.02, T(0.055), T(0.135), 2.2), z + 0.68, 0.03)
            arch = self.snap(smin(arch, sp, 0.08), -z - 0.80 + 0.12 * (y - yc), P, s + 33, 0.04, 0.12)
            if o["back"] == "one":
                arch = self.snap(arch, -x + 0.02 + 0.2 * (y - yc), P, s + 35, 0.05, 0.12)
            d = smin(d, arch, 0.08)
            d = smax(d, -smax(oval(x, z + 0.625, T(0.20), T(0.105), 2.2), (y - yc).abs() - 0.5, 0.02), 0.04)
        d = self.skinned(name, P, d, 1.0, sm(0.80, 0.85, y))
        g = np.random.default_rng(s)
        at = [((0.47 * math.sin(q), g.uniform(0.32, 0.56), 0.445 * math.cos(q)), (-math.sin(q), 0.1, -math.cos(q)), g.uniform(0.022, 0.038), 0.05) for q in (g.uniform(-0.2, 0.2), g.uniform(0.7, 1.2), -g.uniform(0.7, 1.2))]
        return self.holes(name, P, d, at)

    def unseen(self, name, p):
        """(for swamp_field_build.py) which corners always lie inside something else: the disc's faces in the bones, a stub's foot in the road,
        the underside of a fallen vertebra, a leg's cut end in the ground"""
        kind = name[:4]
        if kind == "fall":
            return (p[:, 1] < 0.004) & (np.hypot(p[:, 0], p[:, 2]) < 0.52)
        return {"disc": np.abs(p[:, 2]) > 0.13, "stub": p[:, 1] < 0.03, "leg_": p[:, 0] > 2.17}.get(kind, np.zeros(len(p), bool))

    def part(self, name, P):
        return {"road": self.road, "disc": self.disc, "sacr": self.sacrum, "leg_": self.leg, "stub": self.stub, "fall": self.fallen}[name[:4]](name, P)

    # ------------------------------------------------ paint

    def grained(self, P, N):
        """the grain of the bone: fibres along it, pores drawn out the same way, hairlines"""
        def one(name, Q, m):
            across, along, seed = self.frame(name, Q)
            out = 0
            for ax, w in ((along, 1 - across), (0, across)):
                if ax != along and not name.startswith("road"):
                    continue
                k = np.full(3, 42.0)
                k[ax] = 5.0
                q = Q + 0.02 * noise(Q * 3.0, seed + 40)[:, None] + 0.006 * noise(Q * 13.0, seed + 49)[:, None]
                fib = noise(q * T(k), seed + 41) * 0.6 + noise(q * T(k) * T([1.9, 1.9, 1.9]), seed + 42) * 0.4
                spongy = name[:4] in ("road", "sacr", "fall") and ax == along
                S = np.full(3, 0.030)
                S[ax] = 0.042 if spongy else 0.075
                pore = 1 - sm(0.12, 0.34, scallop(q / T(S), seed + 43))
                pore = pore * (0.15 + 0.85 * sm(-0.1, 0.45, noise(Q * 2.2, seed + 44)))
                H = np.full(3, 0.26 if spongy else 0.13)
                H[ax] = 0.34 if spongy else 0.75
                o = self.onto(name, Q)
                e, r, a = splits(o + 0.02 * noise(o * 3.0, seed + 40)[:, None] + 0.006 * noise(o * 13.0, seed + 49)[:, None], T(H), seed + 45, ax)
                a = torch.ones_like(a) if spongy else a
                hair = (1 - sm(0.002, 0.0095, e)) * a * sm(0.45, 0.7, r) * sm(-0.1, 0.4, noise(Q * 1.9, seed + 48))
                side = 1 - 0.85 * N[m, ax] ** 2                         # (cut across, bone shows its pores and no grain)
                bare = (0.3 if spongy else 1.0) * side * (0.15 + 0.85 * sm(0.0, 0.5, noise(Q * 1.6 + 5, seed + 50)))      # (polished smooth elsewhere)
                h = 0.0016 * fib * bare - 0.0055 * pore - 0.0035 * hair * side
                out = out + torch.stack([h, 0.62 * fib * (bare if not spongy else 0.35 + bare) - 0.7 * pore - 0.8 * hair * side], -1) * w[:, None]
            return out
        a = self.each(P, one, 0.0)
        return a[:, 0], a[:, 1].clamp(-1.6, 1.2)

    def seams(self, P):
        def one(name, Q, _):
            e, much = self.cracked(name, Q)
            return (1 - sm(0.004, 0.012 + 0.022 * much, e)) * sm(0.05, 0.4, much)
        return self.each(P, one, 0.0)

    def bored(self, name, Q, _):
        """1 in a vessel's hole, fading out round it"""
        if name == "disc":
            return torch.zeros_like(Q[:, 0])
        if name not in self.known:
            self.part(name, Q[:1])
        off = {"road": (0, self.TOP.get(name, 0), 0), "sacr": (0, 0.70, 0), "leg_": (-2.2, self.LEG_Y, 0)}.get(name[:4], (0, 0, 0))
        return sm(0.035, -0.012, self.hole(Q - T(off), self.known[name]))

    def lips(self, name, Q, _):
        """how near the worn lip of a vertebra a place is"""
        if name.startswith("road"):
            return torch.exp(-((self.LONG - Q[:, 2].abs() - 0.05 + 0.03 * noise(Q * 5.0, 78)) / 0.055) ** 2) * sm(-0.55, 0.35, noise(Q * 3.3, 79)) * sm(0.93, 0.88, Q[:, 0].abs()) * sm(-0.62, -0.55, Q[:, 1] - self.TOP[name])
        if name.startswith("fall"):
            return torch.exp(-((torch.minimum(0.87 - Q[:, 1], Q[:, 1]) - 0.05) / 0.06) ** 2) * sm(0.44, 0.54, Q[:, 0::2].norm(dim=-1))
        return torch.zeros_like(Q[:, 0])

    def worn(self, name, Q, _):
        """browner in the hollows of the side people walk on, paler on what stands up between them"""
        if name == "sacrum":
            x, z = Q[:, 0], Q[:, 2]
            h = 0
            for (c, _, z0), _, r, _ in self.nerves():
                o = (z - z0) * math.copysign(1.0, z0)
                h = h + torch.exp(-((x - c - 0.22 * o) / (r * 1.1)) ** 2) * sm(-0.25, 0.0, o) * (1 - 0.7 * sm(0.1, 0.6, o))
            joint = torch.stack([(x - c).abs() for c in (-0.78, -0.28, 0.24)], -1).min(1).values
            return sm(-0.15, -0.03, Q[:, 1] - 0.70) * (h.clamp(max=1) * 0.9 + 0.35 * sm(0.05, 0.2, joint) - 0.7 * torch.exp(-(joint / 0.05) ** 2) * sm(0.55, 0.4, z.abs()))
        if not name.startswith("road"):
            return torch.zeros_like(Q[:, 0])
        x, z = Q[:, 0], Q[:, 2] - self.ROAD[name]["mid"]
        w = noise(Q * 3.0, 77) * 0.12
        gutter = torch.exp(-((self.LONG - Q[:, 2].abs() - 0.155 + 0.25 * w) / 0.035) ** 2) * sm(-0.045, 0.05, w) * 0.9
        return gutter.clamp(min=0) * sm(-0.12, -0.03, Q[:, 1] - self.TOP[name]) + sm(-0.12, -0.03, Q[:, 1] - self.TOP[name]) * (sm(1.1, 0.35, ((x.abs() - 0.36) / 0.36).abs() + (z / 0.42).abs() ** 2 + w) - 0.6 * torch.exp(-(x / 0.07) ** 2) * sm(0.5, 0.3, z.abs()))

    def colours(self, P, n1, N, fine, light, bulge, ao):
        broad, mid = fbm(P * 1.1, 181, 3), fbm(P * 3.7, 184, 3)
        seam = self.seams(P)

        def place(name, Q, m):
            """[how much what lies on it can lie there (up), how low down it is]"""
            if name.startswith("leg"):                       # (it stands: its foot is what gets dirty)
                return torch.stack([torch.zeros_like(Q[:, 0]), sm(0.3, 2.0, Q[:, 0])], -1)
            up = sm(0.45, 0.95, n1[m, 1])
            return torch.stack([up, sm(0.35, 0.0, Q[:, 1]) if name.startswith("stub") else torch.zeros_like(up)], -1)
        at = self.each(P, place, 0.0)
        shade = 1 - sm(0.25, 0.85, ao)
        rim, deep = sm(0.05, 0.50, bulge), sm(0.05, 0.60, -bulge)
        lip = self.each(P, self.lips, 0.0)
        hollow = self.each(P, self.worn, 0.0)
        gristle = self.each(P, lambda name, Q, _: torch.full_like(Q[:, 0], float(name == "disc")), 0.0)
        bored = self.each(P, self.bored, 0.0)
        r = 0.54 + 0.17 * lip - 0.13 * hollow - 0.24 * gristle + 0.16 * broad + 0.13 * mid + 0.24 * light + 0.30 * rim
        r = r - 0.28 * deep - 0.26 * shade - 0.24 * seam - 0.12 * at[:, 1] - 0.34 * bored ** 2
        dirt = (at[:, 0] * (0.10 + 0.32 * sm(-0.2, 0.7, mid + 0.6 * broad + 0.5 * light) * (1 - 0.8 * rim) * (1 - 0.6 * lip) + 0.5 * deep + 0.45 * hollow) * 0.8 + at[:, 1] * 0.45 * sm(-0.4, 0.4, mid)).clamp(0, 1)
        stain = 0.80 * shade + 0.50 * deep + 0.75 * sm(0.0, 0.50, fbm(P * 1.7 + 4, 188, 3)) + 0.25 * at[:, 1] - 0.45 * rim - 0.30 * lip + 0.35 * seam + 0.35 * hollow + 0.5 * gristle + 0.7 * bored
        return torch.stack([r, dirt, stain.clamp(0, 1), seam], -1)


def close_up(n=512):
    """old bone from close by, one tile (it fits on to itself; shown about half a metre across, and again finer): rg which way it faces, b how
    light. Pores in patches, its outer layer flaked off in steps, short scratches. Nothing in it runs one way more than another."""
    g = np.random.default_rng(5)
    y, x = np.mgrid[0:n, 0:n] / n

    def soft(f, seed):
        """noise f to a tile"""
        v = np.random.default_rng(seed).uniform(-1, 1, (f, f))
        a, b = x * f, y * f
        i, j = a.astype(int), b.astype(int)
        u, w = a - i, b - j
        u, w = u * u * (3 - 2 * u), w * w * (3 - 2 * w)
        q = lambda p, r: v[r % f, p % f]
        return (q(i, j) * (1 - u) + q(i + 1, j) * u) * (1 - w) + (q(i, j + 1) * (1 - u) + q(i + 1, j + 1) * u) * w
    step = lambda a, b, v: np.clip((v - a) / (b - a), 0, 1) ** 2 * (3 - 2 * np.clip((v - a) / (b - a), 0, 1))
    big = 0.6 * soft(4, 1) + 0.4 * soft(9, 2)
    small = 0.5 * soft(23, 3) + 0.3 * soft(47, 4) + 0.2 * soft(96, 6)
    h = 0.10 * big + 0.13 * small
    flake = 0.7 * soft(6, 7) + 0.4 * soft(15, 8) + 0.16 * soft(40, 9)
    h -= 0.13 * step(0.16, 0.22, flake) + 0.09 * step(0.46, 0.51, flake)
    where = step(-0.1, 0.45, soft(5, 10) + 0.4 * soft(13, 11))
    for many, lo, hi, deep in ((190, 2.2, 4.6, 0.34), (900, 1.2, 2.3, 0.24)):          # pores, none of them round
        for px, py, r, sq, tw, k in zip(*(g.uniform(0, n, many) for _ in range(2)), g.uniform(lo, hi, many), g.uniform(0.55, 1.0, many), g.uniform(0, math.pi, many), g.uniform(0.4, 1, many)):
            if where[int(py), int(px)] < g.random():
                continue
            m = int(r * 3) + 2
            j, i = np.mgrid[int(py) - m:int(py) + m + 1, int(px) - m:int(px) + m + 1]
            a, b = (i - px) * math.cos(tw) + (j - py) * math.sin(tw), ((j - py) * math.cos(tw) - (i - px) * math.sin(tw)) / sq
            h[j % n, i % n] -= deep * k * (1 - step(0.35, 1.15, np.hypot(a, b) / r))
    for px, py, tw, l, k in zip(*(g.uniform(0, n, 70) for _ in range(2)), g.uniform(0, 2 * math.pi, 70), g.uniform(20, 95, 70), g.uniform(0.3, 1, 70)):      # scratches
        t = np.arange(0, l, 0.5)
        a = tw + 0.35 * np.sin(t / l * 2.4 + px)
        i, j = (px + np.cumsum(np.cos(a)) * 0.5).astype(int) % n, (py + np.cumsum(np.sin(a)) * 0.5).astype(int) % n
        h[j, i] -= 0.10 * k * np.sin(t / l * math.pi) ** 0.5
    s = A.gaussian_filter(h, 0.7, mode="wrap")
    gx, gy = (np.roll(s, -1, 1) - np.roll(s, 1, 1)) / 2, (np.roll(s, -1, 0) - np.roll(s, 1, 0)) / 2
    k = 2.6
    im = np.stack([0.5 - gx * k, 0.5 - gy * k, 0.5 + (s - s.mean()) * 0.62, np.ones_like(s)], -1).clip(0, 1)
    A.Image.fromarray((im * 255 + 0.5).astype(np.uint8), "RGBA").save(A.os.path.join(A.RAW, "bone_close.png"))


Bone.close_up = staticmethod(close_up)
A.PIECES["bone"] = Bone
