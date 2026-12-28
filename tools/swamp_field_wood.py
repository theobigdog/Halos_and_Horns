# The lava swamp's wood kit (loaded by tools/swamp_field.py): what the bone pickers' three crooked shacks on stilts are nailed and
# tied together from. Driftwood boards, no two alike, posts charred where they stand in the lava, and what they mend a roof with.
#   python tools/swamp_field.py shape wood     paint wood
# shack(which) at the end lays a whole shack out: "n", "e" or "w".
# Every size here is a first guess, but for the ones people walk, squeeze and crawl by: those are the rough map's blocks (swamp_field_layout.json).
import json
import math
import os

import numpy as np
import torch
from scipy.ndimage import median_filter

import ash_sculpt as A
from ash_sculpt import BIG, T, fbm, sm, smax, smin
from swamp_field import Kit, noise, scallop
from swamp_field_bone import curve, egg, oval, splits


def chain(P, pts, r):
    """how far to a rope or a horn laid along these points, as thick at each as r says"""
    p, r = T(pts), T(r)
    a, b = p[:-1], p[1:]
    ab = b - a
    q = P[:, None] - a[None]
    t = ((q * ab[None]).sum(-1) / (ab * ab).sum(-1)[None]).clamp(0, 1)
    return ((q - t[..., None] * ab[None]).norm(dim=-1) - (r[:-1][None] + (r[1:] - r[:-1])[None] * t)).min(1).values


def bend(pts, n=14):
    """a smooth line of n + 1 points through these"""
    pts = np.array(pts, dtype=float)
    u = np.linspace(0, len(pts) - 1, n + 1)
    m = np.gradient(pts, axis=0)
    i = np.clip(u.astype(int), 0, len(pts) - 2)
    t = (u - i)[:, None]
    return (2 * t ** 3 - 3 * t ** 2 + 1) * pts[i] + (t ** 3 - 2 * t ** 2 + t) * m[i] + (3 * t ** 2 - 2 * t ** 3) * pts[i + 1] + (t ** 3 - t ** 2) * m[i + 1]


def _rows(columns):
    """columns of rows of parts [(name, half x, half z, height)] -> PARTS"""
    out, x = {}, 0.0
    for col in columns:
        wide = max(sum(2 * c[1] for c in row) for row in col)
        z = 0.0
        for row in col:
            deep, at = max(c[2] for c in row), x
            for name, hx, hz, high in row:
                out[name] = (round(at + hx, 4), round(z + deep, 4), hx, hz, high)
                at += 2 * hx
            z += 2 * deep
        x += wide
    return out


class Wood(Kit):
    """WHERE EACH PART IS HELD. Everything made of wood lies along its cell's z, its good side up (+y). `mark` is the point of the part, from the
    middle of its cell, that shack() goes by; the list it returns has the mark taken off already: world = turn @ (part's own place * scale) + place,
    as Structure.put() in swamp_field_build.py wants it.

      part                                          mark                how it is laid
      board_40a..d, 35a..c, 28a..d, 20a..d, 12a..d  (0, MID, 0)         its middle; the name is its length in dm. +y the side with the nails, -z the sooty end (28: down)
      batten_a, b      1.3 x 0.07 x 0.035           (0, MID, 0)         the same
      beam             4.0 x 0.14 x 0.14            (0, BEAM_Y, 0)      its middle
      pole             3.5 x 0.09                   (0, POLE_Y, 0)      its middle, +z the thin end
      post_a, b, c     4.25 x 0.24                  (0, POST_Y, 2.125)  the middle of its top; -z the charred foot (what glows there is the picture's alpha)
      shake_a..d       0.27 x 0.80, wedges          (0, 0.02, 0)        the middle of its underside; -z the thick end, that is seen
      bracket          0.44 x 0.24 x 0.07           (-0.22, 0.05, 0.12) where the shelf's underside meets the wall; +z up, +x away from the wall
      rib              2.95 long                    (RIB_X, 0.07, -1.45) its foot; +z up, +x the side it bends over to
      skull            0.76 across its horns        (0, 0.02, 0)        the middle of its back; +y its face, +z up
      blade            0.50 x 0.76                  (0, 0.03, 0)        its underside; -z the socket
      hide             1.0 x 1.1                    (0, 0.03, 0)        its underside; +z up the roof
      hook             0.10 x 0.20                  (0, 0.03, 0.11)     where its spike goes in; -z down
      hang_a, b, c     0.6 to 0.7 long              (0, y, top)         HANG[name]: the end of its cord; -z down
      stone            1.0 across, 0.80 high        (0, 0.80, 0)        the middle of its top: the foot of a basalt column, to step on
      lash             round a post, 0.12 high      (0, LASH_Y, 0)      its middle, the post runs along z; scale it to what it holds"""
    MID = 0.062
    BEAM_Y, POLE_Y, POST_Y, LASH_Y, RIB_X = 0.105, 0.085, 0.185, 0.19, -0.185
    HANG = {"hang_a": (0.0, 0.065, 0.32), "hang_b": (0.0, 0.065, 0.33), "hang_c": (0.0, 0.065, 0.34)}
    # what the shader is to take each for (swamp_field_build.py: STONE, BONE, WOOD), where it is not wood
    STUFF = {"stone": "stone", "rib": "bone", "skull": "bone", "blade": "bone", "hide": "bone", "hang_a": "bone", "hang_b": "bone", "hang_c": "bone", "lash": "bone", "hook": "stone"}

    # length, width, thickness; bow, twist, cup, sweep; how ragged each end is (-z, +z) and how much askew; what splits run in: (end, where across, how
    # long, how open); how much of each edge is bark-side round (-x, +x); knots (x, z, r, 1 a hole); gnawed (side, from, to); where its heart was (x, y, slope)
    BOARDS = {
        "board_40a": dict(size=(4.0, 0.262, 0.042), bend=(0.004, 0.008, 0.0015, 0.004), ends=((0.035, 0.02), (0.045, -0.03)), split=[(1, 0.04, 0.62, 0.016)], live=(0.0, 0.004), knots=[(-0.05, -0.9, 0.024, 0), (0.06, 0.62, 0.017, 0)], heart=(0.03, -0.055, 0.040)),
        "board_40b": dict(size=(4.0, 0.284, 0.038), bend=(-0.003, -0.006, 0.002, -0.005), ends=((0.055, -0.02), (0.020, 0.01)), split=[(-1, -0.05, 0.85, 0.018), (1, 0.07, 0.4, 0.010)], live=(0.005, 0.0), knots=[(0.07, 0.15, 0.028, 0)], heart=(-0.04, -0.075, -0.035)),
        "board_40c": dict(size=(4.0, 0.236, 0.045), bend=(0.005, 0.010, 0.001, 0.006), ends=((0.020, 0.02), (0.060, 0.02)), split=[(1, -0.04, 0.5, 0.020)], live=(0.0, 0.0), knots=[(0.02, -1.25, 0.020, 0), (-0.05, 1.05, 0.026, 0), (0.05, 0.05, 0.012, 0)], heart=(0.06, -0.10, 0.05)),
        "board_40d": dict(size=(4.0, 0.272, 0.040), bend=(-0.004, 0.005, 0.002, 0.004), ends=((0.045, 0.03), (0.040, -0.02)), split=[(-1, 0.06, 0.55, 0.014)], live=(0.004, 0.004), knots=[(-0.04, 0.8, 0.018, 0)], heart=(0.0, -0.04, -0.030)),
        "board_35a": dict(size=(3.5, 0.252, 0.040), bend=(0.009, 0.022, 0.003, 0.008), ends=((0.085, 0.03), (0.050, 0.02)), split=[(1, 0.03, 0.9, 0.022)], live=(0.0, 0.012), knots=[(-0.04, 0.35, 0.026, 1), (0.05, -1.0, 0.018, 0)], heart=(0.05, -0.06, 0.06)),
        "board_35b": dict(size=(3.5, 0.282, 0.036), bend=(-0.010, -0.018, 0.003, -0.006), ends=((0.040, -0.05), (0.095, 0.02)), split=[(-1, -0.02, 0.7, 0.018), (1, -0.08, 0.45, 0.018)], live=(0.006, 0.0), knots=[(0.06, -0.45, 0.022, 0)], heart=(-0.06, -0.09, -0.045)),
        "board_35c": dict(size=(3.5, 0.232, 0.043), bend=(0.007, 0.015, 0.002, 0.010), ends=((0.060, 0.02), (0.060, -0.04)), split=[(1, 0.05, 0.5, 0.016)], live=(0.0, 0.020), knots=[(-0.03, 1.1, 0.024, 0), (0.03, -0.15, 0.028, 0)], gnaw=(1, -1.3, -0.7), heart=(0.02, -0.05, 0.03)),
        "board_28a": dict(size=(2.8, 0.262, 0.041), bend=(0.010, 0.020, 0.003, 0.006), ends=((0.040, 0.02), (0.080, 0.03)), split=[(1, 0.02, 0.8, 0.024)], live=(0.0, 0.006), knots=[(-0.05, 0.3, 0.030, 0)], heart=(0.04, -0.05, 0.06)),
        "board_28b": dict(size=(2.8, 0.232, 0.037), bend=(-0.008, -0.025, 0.002, -0.008), ends=((0.055, -0.03), (0.060, -0.05)), split=[(-1, 0.03, 0.45, 0.016), (1, -0.05, 0.6, 0.018)], live=(0.022, 0.0), knots=[(0.04, -0.6, 0.020, 1), (-0.04, 0.75, 0.016, 0)], gnaw=(1, 0.1, 0.8), heart=(-0.05, -0.08, -0.05)),
        "board_28c": dict(size=(2.8, 0.288, 0.044), bend=(0.007, 0.016, 0.003, 0.007), ends=((0.035, 0.01), (0.100, 0.02)), split=[(1, 0.07, 0.5, 0.020), (-1, -0.06, 0.35, 0.012)], live=(0.0, 0.0), knots=[(0.0, -0.1, 0.034, 0), (0.09, 0.8, 0.018, 0)], heart=(0.0, -0.07, 0.045)),
        "board_28d": dict(size=(2.8, 0.250, 0.038), bend=(-0.011, 0.018, 0.002, 0.005), ends=((0.050, 0.03), (0.045, -0.02)), split=[(1, -0.02, 0.55, 0.018)], live=(0.012, 0.006), knots=[(0.05, 0.05, 0.022, 0)], heart=(0.07, -0.06, -0.055)),
        "board_20a": dict(size=(2.0, 0.242, 0.040), bend=(0.008, 0.026, 0.003, 0.004), ends=((0.060, 0.03), (0.035, 0.02)), split=[(-1, 0.04, 0.5, 0.020)], live=(0.0, 0.006), knots=[(-0.04, 0.2, 0.026, 0)], heart=(0.03, -0.05, 0.08)),
        "board_20b": dict(size=(2.0, 0.280, 0.043), bend=(-0.007, -0.020, 0.003, -0.005), ends=((0.030, -0.02), (0.090, -0.03)), split=[(1, 0.0, 0.7, 0.026)], live=(0.006, 0.0), knots=[(0.07, -0.35, 0.020, 0), (-0.06, 0.45, 0.024, 1)], heart=(-0.04, -0.08, -0.07)),
        "board_20c": dict(size=(2.0, 0.215, 0.036), bend=(0.010, 0.030, 0.002, 0.007), ends=((0.080, 0.02), (0.055, 0.04)), split=[(1, 0.05, 0.4, 0.016)], live=(0.016, 0.0), knots=[(0.02, -0.1, 0.018, 0)], gnaw=(1, -0.2, 0.5), heart=(0.05, -0.04, 0.05)),
        "board_20d": dict(size=(2.0, 0.262, 0.041), bend=(-0.009, 0.015, 0.003, 0.004), ends=((0.045, -0.04), (0.045, 0.02)), split=[(-1, -0.05, 0.6, 0.018)], live=(0.006, 0.012), knots=[(0.03, 0.5, 0.028, 0)], heart=(0.0, -0.06, -0.06)),
        "board_12a": dict(size=(1.2, 0.250, 0.040), bend=(0.005, 0.030, 0.003, 0.003), ends=((0.040, 0.02), (0.060, 0.02)), split=[(1, 0.03, 0.4, 0.018)], live=(0.0, 0.006), knots=[(-0.04, -0.15, 0.024, 0)], heart=(0.03, -0.05, 0.10)),
        "board_12b": dict(size=(1.2, 0.224, 0.037), bend=(-0.006, -0.030, 0.002, -0.003), ends=((0.070, -0.03), (0.030, 0.02)), split=[(-1, 0.0, 0.5, 0.020)], live=(0.006, 0.0), knots=[(0.04, 0.2, 0.018, 0)], heart=(-0.05, -0.07, -0.09)),
        "board_12c": dict(size=(1.2, 0.288, 0.043), bend=(0.006, 0.020, 0.003, 0.004), ends=((0.045, 0.02), (0.045, -0.03)), split=[(1, -0.07, 0.35, 0.016)], live=(0.0, 0.0), knots=[(0.02, 0.1, 0.032, 0)], heart=(0.02, -0.06, 0.07)),
        "board_12d": dict(size=(1.2, 0.240, 0.039), bend=(-0.005, 0.034, 0.002, 0.003), ends=((0.055, 0.03), (0.075, -0.02)), split=[(-1, 0.05, 0.3, 0.014)], live=(0.018, 0.0), knots=[(-0.05, 0.25, 0.020, 1)], gnaw=(1, -0.3, 0.2), heart=(0.06, -0.05, -0.08)),
        "batten_a": dict(size=(1.3, 0.074, 0.036), bend=(0.006, 0.040, 0.0, 0.007), ends=((0.040, 0.01), (0.020, 0.01)), split=[(1, 0.004, 0.25, 0.010)], live=(0.0, 0.006), knots=[(0.01, 0.2, 0.012, 0)], heart=(0.02, -0.04, 0.05)),
        "batten_b": dict(size=(1.3, 0.066, 0.034), bend=(-0.008, -0.040, 0.0, -0.009), ends=((0.020, 0.01), (0.050, 0.0)), split=[], live=(0.006, 0.0), knots=[(-0.01, -0.3, 0.011, 0)], heart=(-0.02, -0.05, -0.05)),
    }
    # round ones: length, half thickness, how square (2 round), how crooked, stubs (where along, which way round (degrees), how thick, how far out); how much its foot is burnt
    LOGS = {
        "post_a": dict(size=(4.25, 0.112), square=2.7, crook=0.022, stubs=[(1.05, 40, 0.036, 0.042), (-0.35, 200, 0.042, 0.036), (0.35, 300, 0.024, 0.045)], y=0.185, top=(0.18, -0.10), char=1.0),
        "post_b": dict(size=(4.25, 0.115), square=2.4, crook=0.026, stubs=[(0.62, 130, 0.044, 0.034), (1.62, 320, 0.028, 0.048)], y=0.185, top=(-0.22, 0.14), char=1.0),
        "post_c": dict(size=(4.25, 0.110), square=3.2, crook=0.018, stubs=[(-0.10, 75, 0.034, 0.045), (1.30, 255, 0.038, 0.034), (0.8, 170, 0.022, 0.05)], y=0.185, top=(0.10, 0.26), char=1.0),
        "beam": dict(size=(4.0, 0.066), square=5.0, crook=0.007, stubs=[], y=0.105, top=(0.05, 0.1), char=0.0),
        "pole": dict(size=(3.5, 0.043), square=2.0, crook=0.016, stubs=[(-1.2, 60, 0.016, 0.034), (-0.3, 230, 0.014, 0.036), (0.7, 100, 0.012, 0.03), (1.3, 330, 0.011, 0.03)], y=0.085, top=(0.1, 0.3), char=0.0),
    }
    SHAKES = {"shake_a": dict(size=(0.27, 0.80, 0.038), ragged=0.050), "shake_b": dict(size=(0.31, 0.80, 0.034), ragged=0.030), "shake_c": dict(size=(0.24, 0.80, 0.042), ragged=0.075), "shake_d": dict(size=(0.29, 0.80, 0.036), ragged=0.055)}

    @staticmethod
    def _b(name):
        L, W = Wood_BOARDS[name]["size"][:2]
        return name, round(W / 2 + 0.05, 3), round(L / 2 + 0.05, 3), 0.11

    h = 0.010
    shut = 0.009
    STEP = 1.70 / 1.00        # (the stepping stone is the foot of a basalt column of swamp_field.py, this much smaller: 1 m across the flats)
    coarser = ()              # (thin boards: skinned any coarser they are gone. Every version is thinned out of the full one, part by part)
    tris = 0
    tex = 2048
    ao = 0.25
    # how many triangles each version of a part gets, thinned out of the sculpt: High, Low, from about 20 m, from about 50 m. (0: none; -1: none thinned out,
    # it is built: built() below. A thin board thinned to 150 triangles lost a fifth of itself and let light through: its outline is what counts)
    GOALS = {"board": (-1, -1, -1, -1), "batten": (-1, -1, -1, -1), "shake": (-1, -1, -1, -1), "beam": (140, 56, -1, -1), "pole": (120, 48, -1, -1), "post": (640, 220, 70, -1),
             "bracket": (170, 70, 28, 28), "rib": (280, 120, 48, 48), "skull": (760, 280, 100, 100), "blade": (300, 120, 48, 48), "hide": (520, 200, 80, 80), "hook": (56, 24, 0, 0),
             "hang": (220, 80, 24, 0), "lash": (300, 120, 48, 48), "stone": (420, 160, 60, 30)}
    # how a built board is cut: [points of each ragged end, points along both its sides together], a version each
    CUTS = {"board_40": ((10, 14), (5, 4), (2, 2), (2, 0)), "board_35": ((10, 12), (5, 4), (2, 2), (2, 0)), "board_28": ((10, 10), (5, 3), (2, 2), (2, 0)), "board_20": ((9, 8), (4, 2), (2, 1), (2, 0)),
            "board_12": ((9, 5), (4, 2), (2, 0), (2, 0)), "batten": ((4, 4), (2, 2), (2, 0), (2, 0)), "shake": ((7, 2), (4, 0), (2, 0), (2, 0))}

    def goals(self):
        return {k: [*c[:4], list(next(g for n, g in self.GOALS.items() if k.startswith(n)))] for k, c in self.PARTS.items()}

    # ------------------------------------------------ built, not thinned out

    def bent(self, name, Q):
        """straight() the other way round: where a place on the unwarped board really is"""
        o = self.of[name]
        L, W, H = o["size"]
        x, y, z = Q[:, 0], Q[:, 1], Q[:, 2]
        u, o_ = z / (L / 2), torch.zeros_like(z)
        bow, twist, cup, sweep = o["bend"]
        y = y + bow * (u * u - 0.33) + twist * u * x + cup * ((x / (W / 2)) ** 2 - 0.33) + 0.0025 * noise(torch.stack([x * 3, o_, z * 1.6], -1), o["seed"] + 1)
        return torch.stack([x + sweep * (u * u - 0.33) + 0.004 * noise(torch.stack([o_, o_, z * 1.3], -1), o["seed"]), y + self.MID, z], -1)

    def outline(self, name):
        """how a board or a shake is cut, looked at from its good side: [z, where its left and its right edge are there], and [x, where it ends there] for its -z and its +z end"""
        shake = name in self.SHAKES
        o = self.of[name]
        if shake:
            W, L, H = self.of[name]["size"]
        else:
            L, W, H = self.of[name]["size"]
        x, z = torch.arange(-W / 2 - 0.012, W / 2 + 0.012, 0.003, device=A.DEV), torch.arange(-L / 2 - 0.012, L / 2 + 0.012, 0.004, device=A.DEV)
        X, Z = torch.meshgrid(x, z, indexing="ij")
        X, Z = X.reshape(-1), Z.reshape(-1)
        if shake:
            P = torch.stack([X, 0.02 + 0.5 * (H + (0.019 - H) * (Z / L + 0.5)), Z], -1)
        else:
            P = self.bent(name, torch.stack([X, 0 * X, Z], -1))
        D = torch.cat([self.part(name, P[c]) for c in A.chunks(len(P), A.AT_ONCE)]).reshape(len(x), len(z)).cpu().numpy() < 0
        x, z = x.cpu().numpy(), z.cpu().numpy()
        c = D.any(0)
        first = lambda m, ax: (np.argmax(m, ax), m.shape[ax] - 1 - np.argmax(np.flip(m, ax), ax))
        (l, h), ends = first(D, 0), first(D, 1)
        z_, left, right = z[c], x[l[c]], x[h[c]]
        tips = []
        for i, sg in enumerate((-1, 1)):                 # (from corner to corner, and not on down its sides)
            reach = (o["ragged"] if shake else sum(abs(v) for v in o["ends"][i])) + 0.02
            j = int(np.abs(z_ - sg * (L / 2 - reach)).argmin())
            r = (x > left[j] + 0.005) & (x < right[j] - 0.005)
            t, v = x[r].copy(), z[ends[i][r]].copy()
            t[0], t[-1] = left[j], right[j]
            tips.append((t, v))
        return (z_, left, right), tips

    def widths(self, name, z, y):
        """where a board's left and right edge are at these z, so far above or below its middle (where the tree's own outside is left, it is wider underneath: that reaches under the next)"""
        L, W, H = self.of[name]["size"]
        x = torch.arange(-W / 2 - 0.012, W / 2 + 0.012, 0.002, device=A.DEV)
        Z = T(z)
        X = x[:, None].expand(len(x), len(Z)).reshape(-1)
        P = self.bent(name, torch.stack([X, 0 * X + y, Z[None].expand(len(x), len(Z)).reshape(-1)], -1))
        D = (torch.cat([self.part(name, P[c]) for c in A.chunks(len(P), A.AT_ONCE)]).reshape(len(x), len(Z)) < 0).cpu().numpy()
        x = x.cpu().numpy()
        some = D.any(0)                                 # (a chip can go right through a batten there)
        return np.where(some, x[np.argmax(D, 0)], np.nan), np.where(some, x[len(x) - 1 - np.argmax(D[::-1], 0)], np.nan)

    @staticmethod
    def cut(t, v, n, keep=()):
        """the n points of a line v(t) that hold it best (its ends always, and those of `keep`): always the one that is most missed next"""
        k = sorted({0, len(t) - 1, *keep})
        while len(k) < min(n, len(t)):
            off = np.abs(v - np.interp(t, t[k], v[k]))
            k = sorted({*k, int(off.argmax())})
            if off.max() < 0.0012:
                break
        return k

    @staticmethod
    def ears(p, ring):
        """an outline cut into triangles: always the best shaped of those that can be cut off next (as if boards were six times shorter: they should reach across it)"""
        q = p * [1.0, 1 / 6.0]
        area = lambda i, j, k: (q[j, 0] - q[i, 0]) * (q[k, 1] - q[i, 1]) - (q[j, 1] - q[i, 1]) * (q[k, 0] - q[i, 0])
        r = list(ring)
        way = np.sign(sum(q[a, 0] * q[b, 1] - q[b, 0] * q[a, 1] for a, b in zip(r, r[1:] + r[:1])))
        out = []
        while len(r) > 3:
            best, good = None, -1.0
            for m in range(len(r)):
                i, j, k = r[m - 1], r[m], r[(m + 1) % len(r)]
                s = area(i, j, k) * way
                if s <= 1e-9 or any(area(i, j, o) * way >= 0 and area(j, k, o) * way >= 0 and area(k, i, o) * way >= 0 for o in r if o not in (i, j, k)):
                    continue
                e = sum(((q[u] - q[v]) ** 2).sum() for u, v in ((i, j), (j, k), (k, i)))
                if s / e > good:
                    best, good = m, s / e
            if best is None:                               # (three of them in one line: nothing lost by taking it off)
                best = int(np.argmin([abs(area(r[m - 1], r[m], r[(m + 1) % len(r)])) for m in range(len(r))]))
            out.append((r[best - 1], r[best], r[(best + 1) % len(r)]))
            del r[best]
        return out + [tuple(r)]

    def built(self, name, ends, sides):
        """a board or a shake as an outline with a thickness: corners, normals, triangles (clockwise from outside, as Godot has them)"""
        shake = name in self.SHAKES
        (z, left, right), tips = self.outline(name)
        if ends < 9:                                       # (from farther off: no chip in an edge may pull the whole edge in)
            left, right = [median_filter(e, 45 if not shake else 15, mode="nearest") for e in (left, right)]
        o = self.of[name]
        L, H = (o["size"][1], o["size"][2]) if shake else (o["size"][0], o["size"][2])
        # the two ends, as they broke
        tip = []
        for (x, v), sg in zip(tips, (-1, 1)):
            k = self.cut(x, v, 2 if shake and sg > 0 else ends)
            p = np.stack([x[k], v[k]], -1)
            if ends == 2:                                  # (from far off: straight, where it is on average)
                p[:, 1] = v.mean()
            tip.append(p)
        # between them two lines that no tooth reaches, and what the sides need there
        deep = [tip[0][:, 1].max() + 0.035, tip[1][:, 1].min() - 0.035]
        if shake:
            deep = [max(deep[0], -0.25), None]
        a = [i for i, d in enumerate(deep) if d is not None] if ends > 2 else []
        lo, hi = (deep[0] if 0 in a else tip[0][:, 1].max()), (deep[1] if 1 in a else tip[1][:, 1].min())
        m = np.flatnonzero((z >= lo) & (z <= hi))
        chain, need = [[], []], []
        t = z[m]
        ks = [{0, len(m) - 1}, {0, len(m) - 1}]
        for _ in range(sides):
            off = [np.abs(e[m] - np.interp(t, t[sorted(k)], e[m][sorted(k)])) for e, k in zip((left, right), ks)]
            s = int(off[1].max() > off[0].max())
            if off[s].max() < 0.0025:                      # (straight enough: shorter pieces of it, for the shade between it and the others)
                gap = [np.diff(sorted(k)).max() for k in ks]
                s = int(gap[1] > gap[0])
                k = sorted(ks[s])
                i = int(np.diff(k).argmax())
                ks[s].add((k[i] + k[i + 1]) // 2)
            else:
                ks[s].add(int(off[s].argmax()))
        for s, e in enumerate((left, right)):
            k = sorted(ks[s])
            if 0 not in a:
                k = k[1:]
            if 1 not in a:
                k = k[:-1]
            chain[s] = np.stack([e[m][k], t[k]], -1)
        ring = np.concatenate([tip[0], chain[1], tip[1][::-1], chain[0][::-1]])        # (round it, from its -z left corner by the right side)
        n0, nr, n1, nl = len(tip[0]), len(chain[1]), len(tip[1]), len(chain[0])
        T0 = list(range(n0))
        R = list(range(n0, n0 + nr))
        T1 = list(range(n0 + nr, n0 + nr + n1))[::-1]      # (from left to right)
        Lf = list(range(n0 + nr + n1, len(ring)))[::-1]
        if not (0 in a) and len(T0) > 2 or not (1 in a) and len(T1) > 2:
            raise ValueError(name)
        flat = self.ears(ring, list(range(len(ring))))
        under = flat if not shake else self.ears(ring, T0 + [R[0], Lf[0]]) if 0 in a else []
        n = len(ring)
        wall = [(i, (i + 1) % n) for i in range(n)]
        if shake:
            wall = [w for w in wall if not (w[0] in T1 and w[1] in T1)]
        # its good side, its other side, its rim
        if shake:
            u = ring[:, 1] / L + 0.5
            hi_ = 0.02 + H + (0.019 - H) * u - 0.002
            top, bot = [np.stack([ring[:, 0], y, ring[:, 1]], -1) for y in (hi_, 0 * hi_ + 0.0205)]
        else:
            # (each side as wide as it is: its corners keep their share of the way across)
            c = np.clip(ring[:, 1], *[sg * (L / 2 - sum(abs(v) for v in o["ends"][i]) - 0.02) for i, sg in enumerate((-1, 1))])
            l, r = np.interp(c, z, left), np.interp(c, z, right)
            sides_ = []
            for sg in (1, -1):
                l2, r2 = self.widths(name, c, sg * H * 0.28)
                l2, r2 = np.where(np.isnan(l2), l, l2), np.where(np.isnan(r2), r, r2)
                x2 = l2 + (ring[:, 0] - l) / (r - l) * (r2 - l2)
                sides_.append(self.bent(name, T(np.stack([x2, 0 * x2 + sg * (H / 2 - 0.0024), ring[:, 1]], -1))).cpu().numpy())
            top, bot = sides_
        V, N, F = [], [], []

        def face(p, f, way):
            """triangles over the same corners p, looking `way`"""
            f = np.array(f)
            used, f = np.unique(f, return_inverse=True)
            f = f.reshape(-1, 3)
            q = p[used]
            g = np.cross(q[f[:, 1]] - q[f[:, 0]], q[f[:, 2]] - q[f[:, 0]])
            wrong = np.full(len(f), (g * way).sum() > 0)      # (all of them or none: the outline was cut up one way round)
            f = np.where(wrong[:, None], f[:, ::-1], f)
            g = np.where(wrong[:, None], g, -g)
            nr_ = np.zeros_like(q)
            for c in range(3):
                np.add.at(nr_, f[:, c], g)
            at = sum(len(v) for v in V)
            V.append(q)
            N.append(nr_ / np.maximum(np.linalg.norm(nr_, axis=1, keepdims=True), 1e-9))
            F.append(f + at)
        face(top, flat, np.array([0, 1.0, 0]))
        if under:
            face(bot, under, np.array([0, -1.0, 0]))
        mid = ring.mean(0)
        for i, j in wall:
            d = ring[j] - ring[i]
            face(np.stack([top[i], top[j], bot[j], bot[i]]), [(0, 1, 2), (0, 2, 3)], np.array([d[1], 0.0, -d[0]]))
        return np.concatenate(V), np.concatenate(N), np.concatenate(F)

    def tube(self, name, around, along, caps=True):
        """a log from far off: so many corners round it, so many pieces long"""
        o = self.of[name]
        L, R0 = o["size"][0], o["size"][1]
        z = np.linspace(-L / 2 + 0.06, L / 2 - 0.06, along + 1)          # (measured a little way in from its rough ends)
        many = 36                                 # (all round, for how thick it really is: a square in a circle would come out thin)
        th = np.arange(many) * 2 * math.pi / many + 0.3 + (math.pi / 4 if around == 4 else 0.0)
        r = np.linspace(0.3 * R0, 1.9 * R0, 60)
        V = []
        for c in z:
            G = np.stack([np.outer(np.cos(th), r), np.outer(np.sin(th), r), np.full((many, len(r)), c)], -1).reshape(-1, 3)
            mid = -self.upright(name, T([[0.0, 0.0, c]]))[0].cpu().numpy()           # (upright() the other way round)
            G[:, :2] += mid[:2]
            d = self.part(name, T(G)).cpu().numpy().reshape(many, -1)
            R = r[np.argmax(d > 0, axis=1)]
            own = R[::many // around]
            area = lambda q: 0.5 * math.sin(2 * math.pi / len(q)) * (q * np.roll(q, 1)).sum()
            own = own * math.sqrt(area(R) / area(own))
            V.append(np.stack([np.cos(th[::many // around]) * own + mid[0], np.sin(th[::many // around]) * own + mid[1], np.full(around, c + 0.04 * (-1 if c == z[0] else c == z[-1]))], -1))
        V = np.concatenate(V)
        F = []
        for k in range(along):
            for i in range(around):
                a, b = k * around + i, k * around + (i + 1) % around
                F += [(a, b, a + around), (b, b + around, a + around)]
        if caps:
            F += [(0, i + 1, i) for i in range(1, around - 1)] + [(along * around, along * around + i, along * around + i + 1) for i in range(1, around - 1)]
        F = np.array(F)
        mid = V.reshape(along + 1, around, 3).mean(1).repeat(around, 0)
        N = V - mid
        g = np.cross(V[F[:, 1]] - V[F[:, 0]], V[F[:, 2]] - V[F[:, 0]])
        out = V[F].mean(1) - V.mean(0) * [1, 1, 0] - np.stack([0 * F[:, 0], 0 * F[:, 0], V[F].mean(1)[:, 2] * (np.ptp(V[F][:, :, 2], axis=1) > 0.05)], -1)
        F = np.where(((g * out).sum(1) > 0)[:, None], F[:, ::-1], F)
        return V, N / np.linalg.norm(N, axis=1, keepdims=True), F

    FAR = {"beam": {2: (4, 1), 3: (4, 1)}, "pole": {2: (4, 1), 3: (3, 1)}, "post": {3: (4, 2)}}

    def extras(self, raw):
        """every version that is built, in the kit's own places: wood_built.json, part -> version -> [corners, normals, triangles], for swamp_field_bake.gd"""
        out = {}
        for name, c in self.PARTS.items():
            cuts = next((v for k, v in self.CUTS.items() if name.startswith(k)), None)
            far = next((v for k, v in self.FAR.items() if name.startswith(k)), {})
            for k in range(4):
                if cuts is not None:
                    V, N, F = self.built(name, *cuts[k])
                elif k in far:
                    V, N, F = self.tube(name, *far[k], caps=k < 3)
                else:
                    continue
                V = V + np.array([c[0], 0.0, c[1]])
                out.setdefault(name, {})[str(k)] = [np.round(V.reshape(-1), 5).tolist(), np.round(N.reshape(-1), 4).tolist(), F.reshape(-1).tolist()]
        with open(os.path.join(raw, "wood_built.json"), "w") as fh:
            json.dump(out, fh)
        for k in range(4):
            print("   built, version %d: %s" % (k, "  ".join("%s %d" % (n, len(v[str(k)][2]) // 3) for n, v in out.items() if str(k) in v)), flush=True)

    def __init__(self):
        super().__init__()
        self.of = {}
        for i, (k, o) in enumerate(self.BOARDS.items()):
            g = np.random.default_rng(4100 + i * 13)
            L, W, H = o["size"]
            nails = []                           # (x, z, 0 a head, 1 a hole, 2 bent over; which way)
            for z in ([-L / 2 + g.uniform(0.10, 0.17), L / 2 - g.uniform(0.12, 0.19)] + ([g.uniform(-0.2, 0.2)] if L > 2.5 else [])) if W > 0.1 else [-L / 2 + 0.12, L / 2 - 0.12]:
                for sx in ((-1, 1) if W > 0.1 else (0,)):
                    nails.append((sx * W * g.uniform(0.22, 0.32), z + g.uniform(-0.02, 0.02), int(g.choice([0, 0, 0, 1])), g.uniform(0, 6.28)))
            if k[-1] in "bd" and L < 3 and W > 0.1:
                nails[int(g.integers(len(nails)))] = (g.uniform(-0.2, 0.2) * W, g.uniform(0.25, 0.32) * L, 2, g.uniform(0, 6.28))
            self.of[k] = dict(o, seed=4000 + i * 37, nails=nails, pitch=g.uniform(0.017, 0.023), tone=g.uniform(-1, 1))
        for i, (k, o) in enumerate(list(self.LOGS.items()) + list(self.SHAKES.items())):
            self.of[k] = dict(o, seed=5200 + i * 41, tone=np.random.default_rng(77 + i).uniform(-1, 1))
        at = 0.24
        self.horn = [T(bend([(s * 0.062, 0.115, 0.075), (s * 0.150, 0.130, 0.105), (s * 0.255, 0.150, 0.135), (s * 0.325, 0.185, 0.215), (s * 0.318, 0.225, 0.330)], 12)) for s in (-1, 1)]
        self.horn_r = np.interp(np.linspace(0, 1, 13), [0, 0.12, 0.5, 0.8, 1], [0.047, 0.043, 0.032, 0.021, 0.012])

    # ------------------------------------------------ boards

    def straight(self, name, P):
        """a place on a board as if it had never warped"""
        o = self.of[name]
        L, W, H = o["size"]
        x, y, z = P[:, 0], P[:, 1] - self.MID, P[:, 2]
        u = z / (L / 2)
        o_ = torch.zeros_like(z)
        bow, twist, cup, sweep = o["bend"]
        x = x - sweep * (u * u - 0.33) - 0.004 * noise(torch.stack([o_, o_, z * 1.3], -1), o["seed"])
        y = y - bow * (u * u - 0.33) - twist * u * x - cup * ((x / (W / 2)) ** 2 - 0.33) - 0.0025 * noise(torch.stack([x * 3, o_, z * 1.6], -1), o["seed"] + 1)
        return torch.stack([x, y, z], -1)

    def checked(self, name, Q, wide=1.0):
        """the long cracks that open along the grain as wood dries: [how far (m) to the nearest, how open they are here]"""
        s = self.of[name]["seed"]
        k = T([13.0 / wide, 13.0 / wide, 0.75])
        n = noise(Q * k, s + 5) + 0.34 * noise(Q * k * 2.6, s + 6)
        m = noise(Q * T([5.0 / wide, 5.0 / wide, 0.9]), s + 7)
        return n.abs() / (15.0 / wide), sm(0.0, 0.55, m)

    def knots(self, name, Q):
        """[how far from the nearest knot, in its own radii; its radius; is it a hole]"""
        k = T(self.of[name]["knots"])
        if not len(k):
            f = torch.full_like(Q[:, 0], 9.0)
            return f, 0 * f + 0.01, 0 * f
        rho = torch.hypot(Q[:, :1] - k[None, :, 0], (Q[:, 2:3] - k[None, :, 1]) * 0.72) / k[None, :, 2]
        r, i = rho.min(1)
        return r, k[i, 2], k[i, 3]

    def nailed(self, name, Q):
        """[how far from the nearest nail; what kind it is]"""
        k = T(self.of[name]["nails"])
        r, i = torch.hypot(Q[:, :1] - k[None, :, 0], Q[:, 2:3] - k[None, :, 1]).min(1)
        return r, k[i, 2]

    def bitten(self, name, Q):
        """1 where something has been at its edge"""
        g = self.of[name].get("gnaw")
        if not g:
            return torch.zeros_like(Q[:, 0])
        side, a, b = g
        W = self.of[name]["size"][1] / 2
        return torch.exp(-((side * Q[:, 0] - W).clamp(max=0) / 0.034) ** 2) * sm(a - 0.12, a + 0.05, Q[:, 2]) * (1 - sm(b - 0.05, b + 0.12, Q[:, 2]))

    def board(self, name, P):
        o = self.of[name]
        s = o["seed"]
        L, W, H = [v / 2 for v in o["size"]]
        Q = self.straight(name, P)
        x, y, z = Q[:, 0], Q[:, 1], Q[:, 2]
        O = torch.zeros_like(z)
        thin = W < 0.05
        # its edges: never quite straight; where the tree's own outside is left it slopes away
        d = None
        for k, side in enumerate((-1.0, 1.0)):
            wander = (0.0035 if thin else 0.007) * (1 + noise(torch.stack([O + 4 * k, O, z * 2.1], -1), s + 10)) + 0.0025 * noise(torch.stack([O + 4 * k, O, z * 8.0], -1), s + 11)
            live = o["live"][k]
            round_ = live * (1.0 + y / H + 0.8 * noise(torch.stack([O + 4 * k, O, z * 3.4], -1), s + 12)) if live else 0.0
            e = side * x - W + wander + round_
            d = e if d is None else torch.maximum(d, e)
        edge = d
        face = y.abs() - H + 0.0022 * (1 + noise(Q * T([9.0, 0, 1.7]) + T([0, 3, 0]) * torch.sign(y)[:, None], s + 13))
        chip = (0.52 - scallop(Q / T([0.075, 0.05, 0.17]) + 0.3 * noise(Q * T([9, 9, 3]), s + 14)[:, None], s + 15)).clamp(min=0)
        near = torch.exp(-((edge - face) / 0.013) ** 2)
        d = smax(edge, face, 0.010 + 0.010 * sm(-0.3, 0.5, noise(Q * T([4, 4, 2.2]), s + 16))) + near * (0.010 if thin else 0.026) * chip
        # its ends, broken along the fibres
        for k, side in enumerate((-1.0, 1.0)):
            deep, askew = o["ends"][k]
            t = L - side * z
            f = noise(torch.stack([x * 27.0, y * 19.0, O + 3.7 * side], -1), s + 17)
            g = noise(torch.stack([x * 64.0, y * 42.0, O + 5.1 * side], -1), s + 18)
            ragged = deep * (0.5 + 0.62 * f + 0.22 * g).clamp(0, 1.1) ** 1.25 + askew * 0.5 * (1 + (x / W) * math.copysign(1.0, askew)) * math.copysign(1.0, askew)
            d = smax(d, (ragged - t) * 0.42, 0.007)
        for side, xs, long, open_ in o["split"]:
            t = L - side * z
            a = (x - xs - 0.012 * noise(torch.stack([O, O, z * 2.6], -1), s + 19) - 0.004 * noise(torch.stack([O, y * 20, z * 11.0], -1), s + 20)).abs() - open_ * 0.5 * (1 - t / long)
            web = 0.0085 * sm(0.035, 0.080, t) - y.abs()                     # (never right through but at the very end: no light through a floor)
            d = smax(d, -torch.maximum(a, web), 0.004)
        # knots: a hard ring standing up; or fallen out
        rho, r, hole = self.knots(name, Q)
        d = d - 0.0045 * torch.exp(-(rho / 0.8) ** 2) * (1 - hole) + 0.0045 * torch.exp(-((rho - 1.05) / 0.22) ** 2)
        d = torch.where(hole > 0.5, smax(d, -torch.maximum((rho - 0.85) * r, H - 0.019 - y), 0.005), d)
        # cracks along the grain, the soft wood between the rings worn away
        e, much = self.checked(name, Q)
        d = d + (0.002 + 0.007 * much) * (1 - sm(0.0012, 0.0035 + 0.0035 * much, e)) * sm(0.05, 0.3, much)
        f, _ = self.ringed(name, Q)
        d = d + 0.0014 * (0.5 - f)
        bite = self.bitten(name, Q)
        if o.get("gnaw"):
            d = d + bite * (0.066 * (0.66 - scallop(Q / T([0.052, 0.060, 0.046]), s + 21)).clamp(min=0) + 0.010)
        # nails: heads driven home, holes where one was, some bent over
        k = o["nails"]
        rn, kind = self.nailed(name, Q)
        d = d + 0.0035 * torch.exp(-(rn / 0.017) ** 2) * (y > 0).float()
        d = torch.where((kind == 1) & (y > 0), smax(d, -torch.maximum(rn - 0.0075, H - 0.018 - y), 0.003), d)
        head = smax(rn - 0.0125, (y - H + 0.001).abs() - 0.0065, 0.005)
        d = torch.where(kind == 0, torch.minimum(d, head), d)
        for xn, zn, kd, a in k:
            if kd == 2:
                c, q = math.cos(a), math.sin(a)
                d = torch.minimum(d, chain(Q, [(xn, H - 0.012, zn), (xn, H + 0.012, zn), (xn + 0.012 * c, H + 0.026, zn + 0.012 * q), (xn + 0.044 * c, H + 0.024, zn + 0.044 * q)], [0.0115, 0.0110, 0.0110, 0.0125]))
        return d

    def ringed(self, name, Q):
        """the tree's rings where the saw met them: [how high the wood stands 0..1 between one and the next, how strongly they show]"""
        o = self.of[name]
        s = o["seed"]
        z = Q[:, 2]
        O = torch.zeros_like(z)
        if name in self.BOARDS:
            px, py, slope = o["heart"]
            a = Q[:, 0] - px - 0.018 * noise(torch.stack([O, O, z * 0.9], -1), s + 30)
            b = Q[:, 1] - py + slope * z + 0.030 * noise(torch.stack([O + 5, O, z * 0.75], -1), s + 31)
            R = torch.hypot(a, b) / o["pitch"] + 0.35 * noise(Q * T([7, 7, 1.3]), s + 32)
            rho, r, _ = self.knots(name, Q)
            w = torch.exp(-(rho / 2.3) ** 2)
            R = R * (1 - w) + w * (rho * r / (o["pitch"] * 0.5) + 2.0)
        elif name in self.SHAKES:
            R = (Q[:, 0] * 0.5 + Q[:, 1] * 0.9 + 0.02 * noise(torch.stack([O, O, z * 2.0], -1), s + 30)) / 0.017 + 0.5 * noise(Q * T([9, 9, 2.0]), s + 32)
        else:
            R = torch.hypot(Q[:, 0] + 0.012, Q[:, 1] - 0.008) / 0.017 + 0.9 * noise(Q * T([8, 8, 1.1]), s + 32)
        f = R - torch.floor(R)
        return sm(0.0, 0.70, f) * (1 - sm(0.80, 1.0, f)), 0.35 + 0.65 * sm(-0.3, 0.4, noise(Q * T([4, 4, 1.2]), s + 33))

    # ------------------------------------------------ posts, beams, poles

    def upright(self, name, P):
        """a place on a log as if it had grown straight"""
        o = self.of[name]
        c, s = o["crook"], o["seed"]
        z = P[:, 2]
        O = torch.zeros_like(z)
        cx = c * (noise(torch.stack([O, O, z * 0.62], -1), s) + 0.4 * noise(torch.stack([O, O, z * 1.9], -1), s + 1))
        cy = c * (noise(torch.stack([O + 7, O, z * 0.62], -1), s) + 0.4 * noise(torch.stack([O + 7, O, z * 1.9], -1), s + 1))
        return torch.stack([P[:, 0] - cx, P[:, 1] - o["y"] - cy, z], -1)

    def burnt(self, name, Q):
        """how charred a post is here: its foot stands in the lava (that is 3.6 to 4.0 m down from its top)"""
        if not self.of[name]["char"]:
            return torch.zeros_like(Q[:, 0])
        s = self.of[name]["seed"]
        return 1 - sm(-1.15, -0.55, Q[:, 2] + 0.30 * noise(Q * T([5, 5, 1.6]), s + 40) + 0.12 * noise(Q * T([14, 14, 5]), s + 41))

    def scales(self, name, Q):
        """the square blisters char breaks up into: [how far (m) from the nearest crack, that blister's number]"""
        s = self.of[name]["seed"]
        r = torch.hypot(Q[:, 0], Q[:, 1]).clamp(min=0.03)
        O = torch.stack([Q[:, 0] / r * 0.115, Q[:, 1] / r * 0.115, Q[:, 2]], -1)
        O = O + torch.stack([0.020 * noise(O * 7.0 + 3 * k, s + 42 + k) + 0.006 * noise(O * 26.0 + 3 * k, s + 45 + k) for k in range(3)], -1)
        e, n, _ = splits(O, T([0.095, 0.095, 0.135]), s + 43, 2, 1.0)
        e2, n2, _ = splits(O, T([0.042, 0.042, 0.052]), s + 44, 2, 1.0)
        fine = n > 0.45                                 # (some of them broken up once more)
        return torch.where(fine, torch.minimum(e, e2 + 0.0015), e), torch.where(fine, 0.5 * n + 0.5 * n2, n)

    def log(self, name, P):
        o = self.of[name]
        s = o["seed"]
        L, R0 = o["size"][0] / 2, o["size"][1]
        Q = self.upright(name, P)
        x, y, z = Q[:, 0], Q[:, 1], Q[:, 2]
        r = torch.hypot(x, y).clamp(min=0.004)
        c, q = x / r, y / r
        turn = 0.25 * z / L * (1 if s % 2 else -1) + 0.3
        a, b = c * torch.cos(turn) + q * torch.sin(turn), q * torch.cos(turn) - c * torch.sin(turn)
        p = o["square"]
        big = R0 / 0.115
        R = R0 * (a.abs() ** p + b.abs() ** p) ** (-1 / p) * (1 + (0.05 if big > 0.5 else -0.16) * (-z / L if big > 0.5 else z / L))
        U = torch.stack([c * 1.5, q * 1.5, z * 1.1], -1)
        R = R + big * (0.009 * noise(U, s + 2) + 0.005 * noise(U * T([2.7, 2.7, 1.6]), s + 3))
        d = (r - R) * 0.92
        if p > 2.5:                                    # (hewn: the bites of the adze)
            d = d + 0.006 * (0.5 - scallop(Q / T([0.11, 0.11, 0.23]) + 0.2 * noise(Q * 4.0, s + 4)[:, None], s + 5))
        for zs, way, rs, out in o["stubs"]:            # where branches were lopped off
            w = math.radians(way)
            n = np.array([math.cos(w), math.sin(w), 0.45])
            n /= np.linalg.norm(n)
            at = np.array([math.cos(w) * R0 * 0.6, math.sin(w) * R0 * 0.6, zs])
            v = Q - T(at)
            t = v @ T(n)
            g = (v - t[:, None] * T(n)).norm(dim=-1)
            stub = smax(g - rs * (1.12 - 0.9 * t) - 0.004 * noise(Q * 30.0, s + 6), t - R0 * 0.45 - out + 0.12 * (Q[:, 2] - zs), 0.007)
            d = smin(d, torch.maximum(stub, -t - 0.02), 0.030 * big ** 0.5)
        e, much = self.checked(name, Q, 1.5 if big > 0.8 else 1.0)
        d = d + (0.003 + 0.014 * much * big) * (1 - sm(0.0015, 0.004 + 0.007 * much * big, e)) * sm(0.05, 0.3, much)
        d = d - big ** 0.5 * (0.0030 * noise(Q * T([26, 26, 1.0]), s + 9) + 0.0024 * noise(Q * T([50, 50, 2.4]), s + 10)) + 0.0045 * big * sm(0.05, 0.5, noise(Q * T([9, 9, 2.0]), s + 11))
        ch = self.burnt(name, Q)
        if o["char"]:
            e, n = self.scales(name, Q)
            d = d + ch * (0.006 + 0.013 * (n - 0.4) + 0.015 * (1 - sm(0.001, 0.0085, e)) + 0.004 * noise(Q * T([30, 30, 12]), s + 8))
        cx, cy = o["top"]
        rag = 0.012 * noise(Q * T([30, 30, 0]), s + 7)
        d = smax(d, (z - L + 0.018 + rag + cx * x + cy * y) * 0.9, 0.012)
        return smax(d, (-z - L + 0.015 + rag - cy * x + cx * y) * 0.9, 0.012)

    # ------------------------------------------------ the roof

    def shake(self, name, P):
        """split, not sawn: a wedge with its fibres standing out, the thick end ragged"""
        o = self.of[name]
        s = o["seed"]
        W, L, H = o["size"]
        x, y, z = P[:, 0], P[:, 1] - 0.02, P[:, 2]
        O = torch.zeros_like(z)
        u = z / L + 0.5
        thick = H + (0.019 - H) * u
        fib = 0.0042 * noise(torch.stack([x * 24.0, O, z * 1.4], -1), s + 1) + 0.0026 * noise(torch.stack([x * 55.0, O, z * 2.2], -1), s + 2) + 0.005 * noise(torch.stack([x * 5.0, O, z * 2.6], -1), s + 3)
        d = smax(y - thick + 0.003 - fib, -y + 0.6 * fib, 0.006)
        side = torch.maximum(x - W / 2 + 0.006 * (1 + noise(torch.stack([O, O, z * 4.0], -1), s + 4)) + 0.02 * W * u, -x - W / 2 + 0.006 * (1 + noise(torch.stack([O + 9, O, z * 4.0], -1), s + 4)))
        d = smax(d, side, 0.010)
        f = noise(torch.stack([x * 25.0, y * 14.0, O], -1), s + 5) + 0.4 * noise(torch.stack([x * 60.0, y * 30.0, O], -1), s + 6)
        d = smax(d, (o["ragged"] * (0.5 + 0.6 * f).clamp(0, 1.1) - z - L / 2) * 0.45, 0.006)
        a = (x - (0.22 if s % 3 else -0.18) * W - 0.008 * noise(torch.stack([O, O, z * 5.0], -1), s + 7)).abs() - 0.008 * (1 - (u / 0.55))
        d = smax(d, -torch.maximum(a, 0.007 - y), 0.004)
        return smax(d, z - L / 2 + 0.01 + 0.01 * noise(torch.stack([x * 18, O, O], -1), s + 8), 0.006)

    def hide(self, name, P):
        """a stiff old hide, pegged out at its corners: where the legs and the neck were it reaches out"""
        s = 6100
        x, y, z = P[:, 0], P[:, 1], P[:, 2]
        O = torch.zeros_like(x)
        X = torch.stack([x, O, z], -1)
        th = torch.atan2(z / 0.52, x / 0.46)
        r = torch.hypot(x / 0.46, z / 0.52)
        lobes = [(0.62, 0.98, 0.30), (2.45, 1.02, 0.28), (-0.80, 0.96, 0.27), (-2.30, 1.00, 0.30), (1.62, 0.90, 0.24)]
        R = torch.full_like(x, 0.70)
        for a, big, wide in lobes:
            w = torch.remainder(th - a + math.pi, 2 * math.pi) - math.pi
            R = R + (big - 0.70) * torch.exp(-(w / wide) ** 2)
        R = R + 0.035 * noise(torch.stack([torch.cos(th) * 3.2, O, torch.sin(th) * 3.2], -1), s) + 0.018 * noise(torch.stack([torch.cos(th) * 9, O, torch.sin(th) * 9], -1), s + 1)
        out = (r - R) * 0.44
        # it dried in folds that run to where it is pegged; its rim has curled up
        lift = 0.045 + 0.012 * noise(X * 3.4, s + 2) + 0.010 * noise(X * 8.0, s + 3) + 0.040 * sm(-0.11, 0.0, out) * (0.35 + 0.65 * sm(-0.3, 0.4, noise(X * 2.6, s + 4)))
        for a, big, _ in lobes[:4]:
            px, pz = 0.46 * big * math.cos(a) * 0.86, 0.52 * big * math.sin(a) * 0.86
            q = torch.hypot(x - px, z - pz)
            w = torch.atan2(z - pz, x - px)
            lift = lift + (0.030 - lift) * torch.exp(-(q / 0.06) ** 2) + 0.010 * torch.cos(w * 7.0) * torch.exp(-((q - 0.14) / 0.09) ** 2)
        d = smax((y - lift).abs() * 0.9 - 0.0125 + 0.002 * noise(P * 14.0, s + 5), out + 0.010 * noise(X * 22.0, s + 6), 0.009)
        # the slit it was opened by, sewn up again with a thong
        zz = z + 0.06
        seam = (x - 0.03 - 0.03 * noise(torch.stack([O, O, z * 4.0], -1), s + 7))
        d = d + 0.007 * torch.exp(-(seam / 0.010) ** 2) * sm(0.36, 0.30, zz.abs())
        k = torch.round(zz / 0.085).clamp(-3, 3) * 0.085
        st = torch.maximum((zz - k - 0.35 * seam).abs() * 0.94 - 0.011, seam.abs() - 0.038)
        d = torch.minimum(d, smax(st, (y - lift - 0.012).abs() - 0.009, 0.008))
        for a, big, _ in lobes[:4]:                    # bone pegs
            px, pz = 0.46 * big * math.cos(a) * 0.86, 0.52 * big * math.sin(a) * 0.86
            d = torch.minimum(d, chain(P, [(px, 0.035, pz), (px + 0.004, 0.066, pz + 0.006)], [0.017, 0.021]))
        return d

    def pegs(self, Q):
        """how near one of the hide's pegs"""
        p = T([(0.46 * b * math.cos(a) * 0.86, 0.52 * b * math.sin(a) * 0.86) for a, b in ((0.62, 0.98), (2.45, 1.02), (-0.80, 0.96), (-2.30, 1.00))])
        return torch.cdist(Q[:, 0::2], p).min(1).values

    def blade(self, name, P):
        """a shoulder blade: a thin fan, thick along its rims, a crest down its back, the cup of the joint at the narrow end"""
        s = 6200
        x, y, z = P[:, 0], P[:, 1] - 0.045, P[:, 2]
        O = torch.zeros_like(x)
        r = curve(z, [-0.38, -0.30, -0.21, 0.0, 0.22, 0.38], [0.060, 0.062, 0.050, 0.120, 0.215, 0.235])
        l = curve(z, [-0.38, -0.30, -0.21, 0.0, 0.22, 0.38], [0.055, 0.056, 0.050, 0.085, 0.160, 0.205])
        side = torch.maximum(x - r, -x - l) * 0.9
        far = z - 0.345 + 0.45 * ((x - 0.02) / 0.4) ** 2 * 0.9 + 0.022 * noise(torch.stack([x * 14.0, O, O], -1), s) + 0.012 * noise(torch.stack([x * 34.0, O, O], -1), s + 1)
        out = smax(side, far, 0.03)
        flat = 0.020 * ((x / 0.22) ** 2) - 0.012 * sm(-0.2, 0.3, z)
        thick = 0.0115 + 0.010 * torch.exp(-((side + 0.014) / 0.020) ** 2) + 0.026 * sm(-0.16, -0.30, z)
        d = smax((y - flat).abs() - thick, out, 0.010)
        crest = smax((x - 0.012 - 0.05 * z + 0.006 * noise(P * T([0, 0, 9]), s + 2)).abs() - 0.0125, y - 0.012 - 0.062 * sm(0.34, 0.05, z) * sm(-0.30, -0.18, z), 0.010)
        d = smin(d, torch.maximum(torch.maximum(crest, -y - 0.005), torch.maximum(-z - 0.27, z - 0.33)), 0.018)
        d = smin(d, egg(P, (0.0, 0.05, -0.335), (0.070, 0.040, 0.050)), 0.03)
        d = smax(d, -egg(P, (0.0, 0.055, -0.415), (0.050, 0.030, 0.052)), 0.010)
        d = smin(d, egg(P, (0.055, 0.075, -0.285), (0.024, 0.022, 0.040)), 0.025)
        d = d + 0.003 * noise(P * 11.0, s + 3)
        hole = torch.hypot((x - 0.105) * 1.0, (z - 0.17) * 0.75) - 0.026 - 0.010 * noise(P * 16.0, s + 4)
        d = smax(d, -hole, 0.006)
        e, q, _ = splits(P * T([1, 0, 1]) + 0.012 * noise(P * 7.0, s + 5)[:, None], T([0.20, 1.0, 0.26]), s + 6, 2)
        return d + 0.006 * (1 - sm(0.0012, 0.0045, e)) * sm(0.35, 0.6, q)

    # ------------------------------------------------ bones

    def rib(self, name, P):
        """one long rib, for the side of a doorway: it stands out, then bends over the lintel"""
        s = 6300
        x, y, z = P[:, 0], P[:, 1] - 0.07, P[:, 2]
        c = self.rib_line(z)
        dc = (self.rib_line(z + 0.02) - self.rib_line(z - 0.02)) / 0.04
        u = ((x - c) / (1 + dc * dc).sqrt())
        rx = curve(z, [-1.5, -1.38, -1.2, -0.6, 0.4, 1.0, 1.48], [0.062, 0.066, 0.045, 0.047, 0.050, 0.043, 0.022])
        ry = curve(z, [-1.5, -1.38, -1.2, -0.6, 0.4, 1.0, 1.48], [0.052, 0.055, 0.036, 0.034, 0.033, 0.030, 0.017])
        d = oval(u, y - 0.006 * noise(torch.stack([0 * z, 0 * z, z * 1.2], -1), s), rx, ry, 2.2)
        d = smin(d, egg(P, (self_x(self, -1.10) - 0.035, 0.075, -1.10), (0.036, 0.034, 0.070)), 0.03)
        d = d + 0.006 * torch.exp(-((u - 0.3 * rx) / 0.010) ** 2) * sm(0.0, 0.01, y) * sm(-1.0, -0.6, z) * (1 - sm(0.6, 1.1, z))      # the groove along it
        d = d + 0.004 * noise(P * T([11, 11, 4]), s + 1) + 0.010 * (0.5 - scallop(P / T([0.10, 0.10, 0.20]), s + 2)).clamp(min=0) * 2 * sm(0.1, 0.5, noise(P * 2.4, s + 3))
        d = smax(d, (z - 1.45 + 0.02 * noise(P * 40.0, s + 4)) * 0.8, 0.012)
        d = smax(d, -z - 1.47 + 0.008 * noise(P * 26.0, s + 5), 0.02)
        n = noise(torch.stack([u * 17.0, y * 17.0, z * 1.1], -1), s + 6) + 0.25 * noise(torch.stack([u * 40.0, y * 40.0, z * 5.0], -1), s + 7)
        return d + 0.0075 * (1 - sm(0.0010, 0.0045, n.abs() / 20.0)) * sm(0.10, 0.45, noise(P * T([7, 7, 1.5]), s + 8))

    def rib_line(self, z):
        return curve(z, [-1.5, -0.9, -0.2, 0.40, 0.85, 1.2, 1.5], [-0.02, -0.085, -0.115, -0.060, 0.080, 0.250, 0.430]) - 0.16

    def skull(self, name, P):
        """something small with horns. It lies on its back: +y its face, +z up"""
        s = 6400
        X = torch.stack([P[:, 0].abs(), P[:, 1], P[:, 2]], -1)
        n = 0.004 * noise(P * 13.0, s)
        d = egg(P, (0.0, 0.080, 0.050), (0.104, 0.082, 0.112))
        d = smin(d, egg(P, (0.0, 0.070, -0.105), (0.060, 0.056, 0.150)), 0.040)                    # the muzzle
        d = smin(d, egg(P, (0.0, 0.058, -0.235), (0.054, 0.040, 0.050)), 0.030)
        d = smin(d, egg(X, (0.082, 0.062, -0.040), (0.032, 0.034, 0.082)), 0.028)                  # cheekbones
        d = smin(d, egg(X, (0.060, 0.137, 0.018), (0.052, 0.026, 0.026)), 0.020)                   # brows
        d = smin(d, egg(P, (0.0, 0.138, 0.050), (0.030, 0.020, 0.080)), 0.030)
        eye = (X - T([0.064, 0.122, -0.026])) @ T(np.array([[1, 0, 0.25], [0, 1, 0], [-0.25, 0, 1]]))
        d = smax(d, -(egg(eye, (0, 0, 0), (0.036, 0.060, 0.031)) + n), 0.010)
        nose = X[:, 0] - 0.011 - 0.10 * (P[:, 2] + 0.165)
        d = smax(d, -(egg(X, (0.017, 0.112, -0.188), (0.0145, 0.050, 0.046)) + 0.4 * n), 0.007)
        d = smax(d, -egg(X, (0.092, 0.040, 0.010), (0.022, 0.030, 0.045)), 0.012)                  # its temples
        for i, (tx, tz, tr) in enumerate(((0.012, -0.283, 0.0125), (0.034, -0.272, 0.0135), (0.054, -0.240, 0.012), (0.058, -0.205, 0.012))):
            d = smin(d, egg(X, (tx, 0.040, tz), (tr, 0.020, 0.022 if i < 2 else tr)), 0.006)
        d = d + n + 0.006 * (0.5 - scallop(P / 0.055, s + 1)).clamp(min=0)
        suture = (P[:, 0] - 0.010 * noise(P * 26.0, s + 2)).abs()
        d = d + 0.0045 * (1 - sm(0.001, 0.0045, suture)) * sm(0.035, 0.06, P[:, 2]) * sm(0.09, 0.12, P[:, 1])
        e, q, _ = splits(P + 0.012 * noise(P * 14.0, s + 3)[:, None], T([0.085, 0.085, 0.085]), s + 4, 2)
        d = d + 0.005 * (1 - sm(0.001, 0.004, e)) * sm(0.55, 0.7, q)
        h, u = self.horned(P)
        ring = torch.sin(u * 95.0 + 3 * noise(P * 9.0, s + 5))
        d = smin(d, h - 0.0020 * ring * sm(0.02, 0.10, u) * (1 - sm(0.5, 0.75, u)), 0.010)
        return torch.maximum(d, 0.022 - P[:, 1])

    def horned(self, P):
        """[how far from the horns, how far out along one]"""
        best, along = torch.full_like(P[:, 0], BIG), torch.zeros_like(P[:, 0])
        r = T(self.horn_r)
        for p in self.horn:
            a, ab = p[:-1], p[1:] - p[:-1]
            q = P[:, None] - a[None]
            t = ((q * ab[None]).sum(-1) / (ab * ab).sum(-1)[None]).clamp(0, 1)
            v, i = ((q - t[..., None] * ab[None]).norm(dim=-1) - (r[:-1][None] + (r[1:] - r[:-1])[None] * t)).min(1)
            m = v < best
            best = torch.where(m, v, best)
            along = torch.where(m, (i + t.gather(1, i[:, None])[:, 0]) / 12.0, along)
        return best, along

    def long_bone(self, P, a, b, r, s, knob=1.7):
        """a limb bone from a to b"""
        a, b = np.array(a, float), np.array(b, float)
        L = np.linalg.norm(b - a)
        n = (b - a) / L
        q = P - T(a)
        t = q @ T(n)
        g = (q - t[:, None] * T(n)).norm(dim=-1)
        w = r * (0.86 + 0.5 * ((t / L - 0.5) * 2) ** 2)
        d = smax(g - w, (t - L / 2).abs() - L / 2, 0.01)
        side = np.cross(n, [0.0, 1.0, 0.0])
        side = side / np.linalg.norm(side)
        k = r * knob
        for e, big in ((a, 1.0), (b, 0.92)):
            for sg in (-1, 1):
                d = smin(d, (P - T(e + side * sg * k * 0.55)).norm(dim=-1) - k * 0.80 * big, r * 0.8)
        return d + 0.0025 * noise(P * 24.0, s)

    CORD = 0.0118

    def hang(self, name, P):
        s = 6500 + "abc".index(name[-1]) * 20
        y0 = 0.065
        c = self.CORD
        if name == "hang_a":                        # one thigh bone, tied by its neck
            d = self.long_bone(P, (0.004, y0, 0.095), (-0.010, y0, -0.285), 0.019, s, 1.75)
            cord = chain(P, [(0, y0, 0.32), (0.004, y0 + 0.004, 0.22), (-0.004, y0 + 0.024, 0.13), (0.006, y0 + 0.026, 0.05)], [c, c, c, c])
            z = P[:, 2] - 0.045 - 0.2 * P[:, 0]
            loop = smax(torch.hypot(P[:, 0] - 0.002, P[:, 1] - y0) - 0.034 - 0.003 * torch.cos(z * 260), z.abs() - 0.027, 0.012)
        elif name == "hang_b":                      # a rib across, and a small bone under it
            pts = bend([(-0.135, y0, -0.02), (-0.085, y0 + 0.006, 0.055), (0.0, y0, 0.085), (0.090, y0 - 0.004, 0.045), (0.140, y0, -0.05)], 10)
            d = chain(P, pts, np.interp(np.linspace(0, 1, 11), [0, 0.1, 0.5, 1], [0.021, 0.016, 0.018, 0.012])) + 0.002 * noise(P * 24.0, s)
            d = torch.minimum(d, self.long_bone(P, (0.012, y0, -0.085), (0.026, y0, -0.29), 0.0135, s + 1, 1.7))
            cord = chain(P, [(0, y0, 0.33), (0.003, y0 + 0.004, 0.2), (0.0, y0 + 0.018, 0.09), (0.004, y0 + 0.012, 0.0), (0.012, y0 + 0.014, -0.10)], [c] * 5)
            loop = smax((P - T([0.0, y0, 0.083])).norm(dim=-1) - 0.032, P[:, 0].abs() - 0.022, 0.01)
            loop = torch.minimum(loop, smax(torch.hypot(P[:, 0] - 0.014, P[:, 1] - y0) - 0.026, (P[:, 2] + 0.115).abs() - 0.018, 0.01))
        else:                                       # a string of tail bones, a claw at the end
            d, cord = None, chain(P, [(0, y0, 0.34), (0.002, y0, -0.18)], [c, c])
            for i, z in enumerate((0.13, 0.055, -0.022, -0.095)):
                q = P - T([0.004 * (-1) ** i, y0, z])
                w = 0.6 * i + 0.4
                u, v = q[:, 0] * math.cos(w) + q[:, 1] * math.sin(w), q[:, 1] * math.cos(w) - q[:, 0] * math.sin(w)
                g = torch.hypot(u, v)
                k = 1 - 0.10 * i
                b = smax(g - (0.036 + 6.0 * q[:, 2] ** 2) * k, q[:, 2].abs() - 0.025 * k, 0.010)
                for sg in (-1, 1):
                    b = smin(b, chain(torch.stack([u, v, q[:, 2]], -1), [(sg * 0.02, 0, 0), (sg * 0.058 * k, 0.0, 0.012)], [0.014, 0.010]), 0.012)
                d = b if d is None else torch.minimum(d, b)
            d = d + 0.0025 * noise(P * 30.0, s)
            d = torch.minimum(d, chain(P, bend([(0.0, y0, -0.165), (0.010, y0, -0.22), (0.004, y0, -0.27), (-0.022, y0, -0.31)], 8), np.linspace(0.022, 0.009, 9)))
            loop = smax(torch.hypot(P[:, 0], P[:, 1] - y0) - 0.026, (P[:, 2] + 0.165).abs() - 0.016, 0.01)
        knot = (P - T([0.0, y0, self.HANG[name][2] - 0.075])).norm(dim=-1) - 0.021
        return smin(torch.minimum(d, loop), smin(cord, knot, 0.012), 0.004)

    # ------------------------------------------------ iron, rope, the shelves' brackets

    def hook(self, name, P):
        q = P - T([0.0, 0.03, 0.0])
        pts = [(0.0, 0.0, 0.110), (0.0, 0.0, 0.0)] + [(0.038 - 0.038 * math.cos(a), 0.0, -0.030 - 0.040 * math.sin(a)) for a in np.linspace(0, math.pi * 1.15, 7)]
        d = chain(q, pts, [0.0145, 0.0135] + list(np.linspace(0.0140, 0.0095, 7)))
        eye = smax(torch.hypot(q[:, 0], q[:, 2] - 0.085) - 0.028, q[:, 1].abs() - 0.013, 0.006)
        return smin(d, eye, 0.010) + 0.0018 * (0.5 - scallop(P / 0.022, 6601))

    def lash(self, name, P):
        """turns of rope round a post (the post is not in it: a plain core stands in for that)"""
        s = 6700
        x, y, z = P[:, 0], P[:, 1] - self.LASH_Y, P[:, 2]
        r = torch.hypot(x, y).clamp(min=0.02)
        th = torch.atan2(y, x)
        U = torch.stack([x / r, y / r, 0 * z], -1)
        w = z - 0.010 * noise(U * 1.7, s) - 0.004 * noise(U * 4.0, s + 1)
        k = torch.round(w / 0.0245).clamp(-2, 2)
        out = 0.135 + 0.004 * noise(U * 2.5 + torch.stack([k, k, k], -1) * 3.1, s + 2)
        d = torch.hypot(r - out, w - k * 0.0245) - 0.0130
        d = torch.minimum(d, smax(r - 0.133, z.abs() - 0.048, 0.006))
        # one turn crosswise over the others, and the knot
        a = th - 0.6
        cross = torch.hypot(r - 0.154, z - 0.055 * torch.sin(a * 2.0)) - 0.0125
        cross = torch.maximum(cross, 0.10 * (0.35 - torch.cos(a)))
        d = smin(d, cross, 0.005)
        c = T([0.153 * math.cos(0.6), 0.153 * math.sin(0.6), 0.0])
        q = torch.stack([x, y, z], -1) - c
        d = smin(d, smax(q.norm(dim=-1) - 0.027, 0.137 - r, 0.004), 0.005)
        tail = chain(torch.stack([x, y, z], -1), [(0.150, 0.092, -0.010), (0.156, 0.100, -0.045), (0.152, 0.092, -0.085)], [0.011, 0.0115, 0.0125])
        return torch.minimum(d, tail)

    def turns(self, Q):
        """0 on the middle of a turn of rope, 1 between two"""
        x, y, z = Q[:, 0], Q[:, 1] - self.LASH_Y, Q[:, 2]
        r = torch.hypot(x, y).clamp(min=0.02)
        U = torch.stack([x / r, y / r, 0 * z], -1)
        w = (z - 0.010 * noise(U * 1.7, 6700) - 0.004 * noise(U * 4.0, 6701)) / 0.0245
        over = (r > 0.1505).float()                       # (the knot and the turn that lies across)
        return (w - torch.round(w)).abs() * 2 * (1 - over)

    def bracket(self, name, P):
        """a fork cut from a tree: one arm along the wall, one reaching up under the shelf"""
        s = 6800
        y0 = 0.05
        x, y, z = P[:, 0], P[:, 1] - y0, P[:, 2]
        w = 0.005 * noise(P * T([5, 5, 5]), s)
        wall = chain(P, [(-0.186, y0, 0.125), (-0.180, y0, 0.0), (-0.184, y0, -0.135)], [0.030, 0.034, 0.027])
        arm = chain(P, bend([(-0.180, y0, -0.085), (-0.090, y0, -0.020), (0.030, y0, 0.055), (0.205, y0, 0.098)], 10), np.interp(np.linspace(0, 1, 11), [0, 0.3, 1], [0.034, 0.031, 0.021]))
        top = chain(P, [(-0.18, y0, 0.098), (0.205, y0, 0.098)], [0.022, 0.020])
        d = smin(smin(wall, arm, 0.045), top, 0.020)
        d = smin(d, chain(P, [(-0.045, y0, 0.015), (-0.020, y0 + 0.006, -0.040)], [0.016, 0.013]), 0.02) + w
        d = smax(d, y.abs() - 0.034, 0.012)
        d = smax(d, z - 0.12, 0.006)
        d = smax(d, -x - 0.215, 0.006)
        return d + 0.007 * (0.5 - scallop(P / T([0.05, 0.05, 0.08]), s + 1)) + 0.003 * noise(P * T([26, 26, 26]), s + 2) + 0.003 * noise(P * T([60, 60, 9]), s + 3)

    # ------------------------------------------------

    def basalt(self):
        if self._basalt is None:
            self._basalt = A.PIECES["basalt"]()
        return self._basalt

    _basalt = None

    def as_column(self, P):
        """a place on the stepping stone, in the basalt kit"""
        c = self.basalt().PARTS["col_e"]
        return torch.stack([P[:, 0] * self.STEP + c[0], (P[:, 1] - self.PARTS["stone"][4]) * self.STEP + c[4], P[:, 2] * self.STEP + c[1]], -1)

    def stone(self, name, P):
        return smax(self.basalt().field(self.as_column(P)) / self.STEP, -P[:, 1], 0.01)

    def part(self, name, P):
        if name in self.BOARDS:
            return self.board(name, P)
        if name in self.LOGS:
            return self.log(name, P)
        if name in self.SHAKES:
            return self.shake(name, P)
        return getattr(self, name.split("_")[0])(name, P)

    # ------------------------------------------------ paint

    def own(self, name, P):
        """a place on a wooden part, straightened"""
        return self.straight(name, P) if name in self.BOARDS else self.upright(name, P) if name in self.LOGS else P

    def is_wood(self, name):
        return name not in self.STUFF

    def grained(self, P, N):
        """rings, fibres and pores; the strands of a rope, the creases of a hide"""
        def one(name, Q, m):
            if self.is_wood(name):
                s = self.of[name]["seed"] if name in self.of else 6800
                Q = self.own(name, Q)
                if name in self.of:
                    f, much = self.ringed(name, Q)
                else:
                    f, much = torch.full_like(Q[:, 0], 0.5), torch.zeros_like(Q[:, 0])
                end = N[m, 2].abs() ** 3
                fib = (0.6 * noise(Q * T([46, 46, 2.4]), s + 50) + 0.4 * noise(Q * T([88, 88, 4.5]), s + 51)) * (1 - end)
                pore = (1 - sm(0.10, 0.30, scallop(Q / T([0.020, 0.020, 0.110]), s + 52))) * (1 - end)
                h = 0.0011 * fib - 0.0016 * pore + 0.0009 * (f - 0.5) * much * (1 + 1.5 * end)
                return torch.stack([h, 0.42 * fib - 0.50 * pore + 0.75 * (f - 0.55) * much], -1)
            if name == "stone":
                h, l = self.basalt().grained(self.as_column(Q), N[m])
                return torch.stack([h / self.STEP, l], -1)
            if name in ("lash",) or name.startswith("hang"):
                x, y = Q[:, 0], Q[:, 1] - self.LASH_Y
                th = torch.atan2(y, x)
                tw = torch.sin(th * 34.0 + Q[:, 2] * 210.0) if name == "lash" else torch.sin(Q[:, 2] * 330.0 + Q[:, 0] * 260.0)
                rope = 1.0 if name == "lash" else self.corded(name, Q)
                fine = noise(Q * T([40, 40, 14]), 6900)
                gap = sm(0.60, 1.0, self.turns(Q)) if name == "lash" else 0.0
                h = rope * (0.0020 * tw - 0.0030 * gap) + (1 - rope) * 0.0010 * fine
                return torch.stack([h + 0.0004 * fine, rope * (0.32 * tw - 1.1 * gap) + 0.25 * fine], -1)
            if name == "hide":
                e, q, _ = splits(Q * T([1, 0, 1]) + 0.010 * noise(Q * 14.0, 6901)[:, None], T([0.034, 1.0, 0.034]), 6902, 2)
                hair = noise(Q * T([80, 20, 14]), 6903)
                worn = 0.25 + 0.75 * sm(-0.25, 0.35, noise(Q * 5.0, 6910))
                return torch.stack([(-0.0016 * (1 - sm(0.0, 0.004, e))) * worn + 0.0006 * hair, -0.45 * (1 - sm(0.0, 0.005, e)) * worn + 0.22 * hair + 0.2 * (q - 0.5) * worn], -1)
            if name == "hook":
                n = noise(Q * 60.0, 6904)
                return torch.stack([0.0012 * n, 0.4 * n], -1)
            along = T([44, 44, 6]) if name != "skull" else T([40, 40, 16])
            fib = noise(Q * along, 6905)
            pore = 1 - sm(0.12, 0.32, scallop(Q / T([0.022, 0.022, 0.036]), 6906))
            pore = pore * sm(0.0, 0.5, noise(Q * 7.0, 6907))
            return torch.stack([0.0009 * fib - 0.0030 * pore, 0.28 * fib - 0.6 * pore], -1)
        a = self.each(P, one, 0.0)
        return a[:, 0], a[:, 1].clamp(-1.6, 1.2)

    def corded(self, name, Q):
        """1 on the cord a bone hangs by"""
        top, y0 = self.HANG[name][2], 0.065
        up = {"hang_a": 0.120, "hang_b": 0.115, "hang_c": 0.160}[name]
        a = sm(up - 0.01, up + 0.01, Q[:, 2])
        if name == "hang_a":
            a = torch.maximum(a, (torch.hypot(Q[:, 0] - 0.002, Q[:, 1] - y0) > 0.024).float() * ((Q[:, 2] - 0.045 - 0.2 * Q[:, 0]).abs() < 0.030).float())
        elif name == "hang_b":
            a = torch.maximum(a, ((Q[:, 0].abs() < 0.024) & (Q[:, 2] > -0.06)).float())
            a = torch.maximum(a, ((Q[:, 2] + 0.115).abs() < 0.021).float())
        else:
            a = torch.maximum(a, ((Q[:, 2] + 0.165).abs() < 0.018).float())
        return a

    def colours(self, P, n1, N, fine, light, bulge, ao):
        shade = 1 - sm(0.25, 0.85, ao)
        rim, deep = sm(0.06, 0.55, bulge), sm(0.05, 0.60, -bulge)

        def one(name, Q, m):
            li, ri, de, sh = light[m], rim[m], deep[m], shade[m]
            O = torch.zeros_like(li)
            if self.is_wood(name):
                o = self.of.get(name, dict(seed=6800, tone=0.0))
                s = o["seed"]
                Q = self.own(name, Q)
                broad, mid = fbm(Q * T([3.0, 3.0, 0.8]), s + 60, 2), fbm(Q * T([9.0, 9.0, 1.8]), s + 63, 2)
                streak = noise(Q * T([24, 24, 0.9]), s + 66)
                e, much = self.checked(name, Q, 1.5 if name.startswith("post") else 1.0) if name in self.of and name not in self.SHAKES else (O + 1, O)
                crack = (1 - sm(0.001, 0.0065 + 0.006 * much, e)) * sm(0.05, 0.3, much)
                r = 0.36 + 0.07 * o["tone"] + 0.10 * broad + 0.09 * mid + 0.10 * streak + 0.24 * li + 0.36 * ri - 0.28 * de - 0.20 * sh - 0.34 * crack
                gray = 0.24 + 0.58 * sm(-0.40, 0.45, broad + 0.35 * mid + 0.35 * li + 0.25 * o["tone"]) * (1 - 0.5 * de)
                soot = 0.24 + 0.60 * sm(-0.05, 0.50, fbm(Q * T([4.0, 4.0, 1.1]) + 5, s + 68, 2) + 0.25 * streak) + 0.55 * de + 0.35 * sh + 0.65 * crack - 0.40 * ri
                if name in self.BOARDS:
                    L, W, H = [v / 2 for v in o["size"]]
                    low = sm(-L + 0.95, -L + 0.05, Q[:, 2] + 0.22 * mid + 0.12 * streak)          # (the end that stands on the floor)
                    r, soot, gray = r - 0.12 * low, soot + 0.45 * low, gray * (1 - 0.5 * low)
                    fresh = torch.maximum(self.bitten(name, Q) * sm(-0.004, 0.012, H - Q[:, 1].abs()), O)
                    t = L - Q[:, 2].abs()
                    fresh = torch.maximum(fresh, 0.7 * sm(0.075, 0.02, t) * sm(-0.2, 0.5, streak + 0.5 * mid))      # (where it broke the wood is paler)
                    r, gray, soot = r + 0.22 * fresh, gray * (1 - 0.7 * fresh), soot * (1 - 0.6 * fresh)
                    rho, rk, hole = self.knots(name, Q)
                    k = torch.exp(-(rho / 1.05) ** 4)
                    r, soot = r - 0.26 * k - 0.12 * torch.exp(-((rho - 1.1) / 0.3) ** 2), soot + 0.55 * k
                    rn, kind = self.nailed(name, Q)
                    up = (Q[:, 1] > 0).float()
                    run = torch.exp(-(rn / 0.030) ** 2) * up                   # rust soaked into the wood round a nail
                    iron = ((rn < 0.0150) & (kind == 0) & (Q[:, 1] > H - 0.006)).float()
                    iron = torch.maximum(iron, (Q[:, 1] > H + 0.0065).float())
                    r, soot, gray = r - 0.10 * run - 0.18 * iron, soot + 0.50 * run + 0.6 * iron, gray * (1 - 0.8 * torch.maximum(run, iron))
                elif name in self.SHAKES:
                    butt = sm(-0.10, -0.36, Q[:, 2])                         # (the part that is out in the weather)
                    r, gray = r - 0.10 * (1 - butt) + 0.05, gray + 0.22 * butt * sm(0.3, 0.9, n1[m, 1])
                elif name.startswith("post"):
                    c = self.burnt(name, Q)
                    e, n = self.scales(name, Q)
                    gap = 1 - sm(0.001, 0.0110, e)
                    burnt = 0.045 + 0.07 * (n - 0.5) + 0.07 * li + 0.16 * ri - 0.10 * gap
                    r = r + (burnt - r) * c
                    gray = gray * (1 - c) + c * (0.30 * sm(0.55, 0.9, n) * sm(-0.3, 0.5, li + mid) + 0.10 * ri)
                    soot = soot * (1 - c) + c * (1.0 - 0.25 * ri)
                    singe = c * (1 - c) * 4
                    soot = soot + 0.35 * singe
                    glow = 0.9 * (1 - sm(0.0005, 0.0048, e)) * sm(0.55, 1.0, c) * sm(-0.35, 0.35, noise(Q * T([6, 6, 4]), s + 70))
                    return torch.stack([r, gray, soot, glow], -1)
                return torch.stack([r, gray, soot, O], -1)
            if name == "stone":
                return self.basalt().colours(self.as_column(Q), n1[m], N[m], fine[m], li, bulge[m], ao[m])
            broad, mid = fbm(Q * 5.0, 7000, 2), fbm(Q * 16.0, 7003, 2)
            if name == "hook":
                return torch.stack([0.24 + 0.2 * li + 0.5 * ri - 0.2 * de + 0.1 * mid, O, 0.45 + 0.8 * mid + 0.3 * de, O], -1)
            if name == "hide":
                rim_ = 1 - sm(0.02, 0.16, torch.hypot(Q[:, 0] / 0.46, Q[:, 2] / 0.52).neg() + 1.0)
                peg = (self.pegs(Q) < 0.024).float()
                r = 0.30 + 0.18 * broad + 0.12 * mid + 0.20 * li + 0.30 * ri - 0.26 * de - 0.10 * rim_
                b = 0.95 + 0.25 * mid - 0.35 * sm(0.1, 0.6, broad) - 0.25 * ri + 0.2 * de
                return torch.stack([r + 0.25 * peg, 0.12 + 0.20 * sm(0.0, 0.5, mid), b * (1 - 0.8 * peg), O], -1)
            r = 0.45 + 0.14 * broad + 0.10 * mid + 0.16 * li + 0.28 * ri - 0.30 * de - 0.28 * sh
            b = 0.24 + 0.50 * sm(-0.2, 0.5, broad + 0.3 * mid) + 0.65 * de + 0.7 * sh - 0.4 * ri
            g = 0.10 + 0.20 * sm(0.0, 0.5, mid)
            if name == "lash" or name.startswith("hang"):
                c = O + 1 if name == "lash" else self.corded(name, Q)
                r = r + (0.33 + 0.24 * li + 0.20 * ri - 0.28 * de + 0.12 * broad - r) * c
                b, g = b + (0.78 + 0.3 * de - 0.3 * ri - 0.2 * li - b) * c, g + (0.34 - g) * c
            if name == "skull":
                d, u = self.horned(Q)
                h = sm(0.012, 0.002, d) * sm(0.02, 0.10, u)
                r = r + (0.16 + 0.14 * li + 0.25 * ri + 0.18 * u - r) * h
                b, g = b + (1.0 - b) * h, g * (1 - 0.7 * h)
                r = r - 0.35 * sm(0.5, 0.0, ao[m]) * (1 - h)
            if name == "rib":
                foot = sm(-0.9, -1.45, Q[:, 2] + 0.2 * mid)
                r, b = r - 0.14 * foot, b + 0.35 * foot
            return torch.stack([r, g, b, O], -1)
        k = self.each(P, one, 0.0)
        return torch.stack([k[:, 0], k[:, 1].clamp(0, 1), k[:, 2].clamp(0, 1), k[:, 3]], -1)


def close_up(n=1024):
    """weathered wood from close by, one tile: rg which way it faces, b how light. It is as if cut across: spots, no streaks. The shader (swamp_field.gd
    GRAIN) draws it out along the board, thirty times as long as wide, and so they become fibres, and on the end of a board they stay pores."""
    g = np.random.default_rng(8)
    y, x = np.mgrid[0:n, 0:n] / n

    def soft(f, seed):
        v = np.random.default_rng(seed).uniform(-1, 1, (f, f))
        a, b = x * f, y * f
        i, j = a.astype(int), b.astype(int)
        u, w = a - i, b - j
        u, w = u * u * (3 - 2 * u), w * w * (3 - 2 * w)
        q = lambda p, r: v[r % f, p % f]
        return (q(i, j) * (1 - u) + q(i + 1, j) * u) * (1 - w) + (q(i, j + 1) * (1 - u) + q(i + 1, j + 1) * u) * w
    step = lambda a, b, v: np.clip((v - a) / (b - a), 0, 1) ** 2 * (3 - 2 * np.clip((v - a) / (b - a), 0, 1))
    h = 0.05 * soft(19, 1) + 0.11 * soft(61, 2) + 0.15 * soft(127, 3) + 0.15 * soft(241, 4) + 0.08 * soft(397, 7)
    # the soft wood between the fibres worn out: sharp on one side, sloping on the other
    e = 0.45 * soft(53, 5) + 0.45 * soft(113, 6) + 0.25 * soft(229, 8)
    h -= 0.30 * step(0.16, 0.24, e) * (1 - 0.6 * step(0.24, 0.65, e))
    for many, lo, hi, deep in ((260, 3.0, 5.0, 0.45), (2200, 1.8, 3.0, 0.40), (5200, 1.2, 1.8, 0.30)):      # pores and hairline checks
        for px, py, r, k in zip(g.uniform(0, n, many), g.uniform(0, n, many), g.uniform(lo, hi, many), g.uniform(0.4, 1, many)):
            m = int(r * 2) + 2
            j, i = np.mgrid[int(py) - m:int(py) + m + 1, int(px) - m:int(px) + m + 1]
            h[j % n, i % n] -= deep * k * (1 - step(0.35, 1.15, np.hypot(i - px, j - py) / r))
    s = A.gaussian_filter(h, 0.6, mode="wrap")
    gx, gy = (np.roll(s, -1, 1) - np.roll(s, 1, 1)) / 2, (np.roll(s, -1, 0) - np.roll(s, 1, 0)) / 2
    k = 2.4
    im = np.stack([0.5 - gx * k, 0.5 - gy * k, 0.5 + (s - s.mean()) * 0.62, np.ones_like(s)], -1).clip(0, 1)
    A.Image.fromarray((im * 255 + 0.5).astype(np.uint8), "RGBA").save(os.path.join(A.RAW, "wood_close.png"))


Wood.close_up = staticmethod(close_up)
_write = A.write


def _small_too(name, D, lo, h, floor, crumbs=300):
    """(hooks and small bones are no crumbs)"""
    return _write(name, D, lo, h, floor, crumbs // 10 if name.startswith("wood") else crumbs)


A.write = _small_too


def self_x(kit, z):
    return float(kit.rib_line(T([z]))[0])


Wood_BOARDS = Wood.BOARDS
_b = Wood._b
_shake = lambda n: (n, round(Wood.SHAKES[n]["size"][0] / 2 + 0.05, 3), 0.45, 0.10)
Wood.PARTS = _rows([
    [[("post_a", 0.225, 2.175, 0.38)]], [[("post_b", 0.225, 2.175, 0.38)]], [[("post_c", 0.225, 2.175, 0.38)]],
    [[_b("board_40a")]], [[_b("board_40b")]], [[_b("board_40c")]], [[_b("board_40d")]],
    [[_b("board_35a")], [_shake("shake_a")]], [[_b("board_35b")], [_shake("shake_b")]], [[_b("board_35c")], [_shake("shake_c")]],
    [[_b("board_28a")], [_b("board_12a")]], [[_b("board_28b")], [_b("board_12b")]], [[_b("board_28c")], [_b("board_12c")]], [[_b("board_28d")], [_b("board_12d")]],
    [[_b("board_20a")], [_b("board_20b")]], [[_b("board_20c")], [_b("board_20d")]],
    [[("beam", 0.125, 2.05, 0.20)]], [[("pole", 0.125, 1.80, 0.16)], [_shake("shake_d")]],
    [[("hide", 0.55, 0.60, 0.13)], [("rib", 0.42, 1.53, 0.14)]],
    [[("skull", 0.40, 0.40, 0.27)], [("blade", 0.29, 0.43, 0.13), ("hook", 0.10, 0.16, 0.06)], [("bracket", 0.27, 0.20, 0.10), ("lash", 0.20, 0.14, 0.38)],
     [("hang_a", 0.10, 0.40, 0.12), ("hang_b", 0.20, 0.40, 0.12), ("hang_c", 0.12, 0.40, 0.14)], [_b("batten_a"), _b("batten_b")]],
    [[("stone", 0.64, 0.64, 0.80)]],
])
A.PIECES["wood"] = Wood


# ---------------------------------------------------------------- the shacks

def _turn(rot):
    """a rough block's rot, as Godot has it: round y, then x, then z"""
    a, b, c = [math.radians(v) for v in rot]
    ca, sa, cb, sb, cc, sc = math.cos(a), math.sin(a), math.cos(b), math.sin(b), math.cos(c), math.sin(c)
    return np.array([[cb, 0, sb], [0, 1, 0], [-sb, 0, cb]]) @ np.array([[1, 0, 0], [0, ca, -sa], [0, sa, ca]]) @ np.array([[cc, -sc, 0], [sc, cc, 0], [0, 0, 1]])


def _unit(v):
    v = np.asarray(v, float)
    return v / np.linalg.norm(v)


UP = np.array([0.0, 1.0, 0.0])
# what makes each of the three its own: how each wall and gable is boarded (which way its boards run), what lies on each side of the roof, what it is
# mended with, what the door is framed with, where the bones hang
SHACKS = {
    "n": dict(seed=31, right="up", left="along", flank="along", gable=("along", "up"), roof=("shake", "shake"), door="bone", horns=True),
    "e": dict(seed=52, right="along", left="along", flank="up", gable=("up", "along"), roof=("board", "board"), door="wood", horns=False),
    "w": dict(seed=77, right="up", left="along", flank="up", gable=("along", "along"), roof=("shake", "board"), door="mixed", horns=False),
}


class _Shack:
    FLOOR = 0.85

    def __init__(self, which):
        self.o = SHACKS[which]
        self.which = which
        self.g = np.random.default_rng(self.o["seed"])
        blocks = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "swamp_field_layout.json")))["shack_" + which]
        (x, _, z), _, (_, yaw, _) = blocks[0]
        back = _turn((0, -yaw, 0))
        self.b = [(back @ (np.array(p) - [x, 0, z]), np.array(s, float), back @ _turn(r)) for p, s, r in blocks]
        self.out, self.last = [], []

    _kit = None

    def kit(self):
        if _Shack._kit is None:
            _Shack._kit = Wood()
        return _Shack._kit

    # ------------------------------------------------ laying one thing

    def put(self, part, turn, at, mark=(0, 0, 0), scale=1.0, tint=0.5):
        s = np.broadcast_to(np.asarray(scale, float), (3,))
        z = _unit(np.asarray(turn, float)[:, 2])                   # (a pure turn, whatever comes in: the build step makes a quaternion of it)
        y = turn[:, 1] - z * (turn[:, 1] @ z)
        turn = np.stack([np.cross(_unit(y), z), _unit(y), z], 1)
        self.out.append([part, turn, np.asarray(at, float) - turn @ (np.asarray(mark) * s), s.copy(), round(float(np.clip(tint, 0.05, 0.95)), 3)])
        return self.out[-1]

    def pick(self, long, wide=None, whole=0.0):
        """the board that has to be stretched least, never one of the last few. whole: none that was gnawed at, or has more of its bark side than this"""
        g = self.g
        best = None
        for n, o in Wood.BOARDS.items():
            if n.startswith("batten"):
                continue
            L, W, _ = o["size"]
            bad = 6.0 * abs(math.log(long / L)) + (1.6 * abs(math.log(wide / W)) if wide else 0) + g.uniform(0, 0.55)
            bad += 9.0 * (whole and ("gnaw" in o or max(o["live"]) > whole)) + 1.6 * (n in self.last[-2:]) + 0.7 * (n in self.last[-4:-2])
            if best is None or bad < best[0]:
                best = (bad, n)
        self.last.append(best[1])
        return best[1]

    def board(self, a, b, out, wide=None, tint=0.5, flip=None, swap=None, name=None, tilt=0.0, whole=0.0):
        """a board from a to b (points on its middle line), its good side to `out`. flip: that side in; swap: end for end; tilt: degrees, askew"""
        a, b, out = np.asarray(a, float), np.asarray(b, float), _unit(out)
        g = self.g
        long = np.linalg.norm(b - a)
        name = name or self.pick(long, wide, whole)
        L, W, _ = Wood.BOARDS[name]["size"]
        z = _unit(b - a)
        if swap if swap is not None else g.random() < 0.5:
            z = -z
        y = _unit(out - z * (out @ z))
        x = np.cross(y, z)
        if flip if flip is not None else g.random() < 0.25:
            x, y = -x, -y
        if tilt:
            t = math.radians(tilt)
            x, z = x * math.cos(t) - z * math.sin(t), z * math.cos(t) + x * math.sin(t)
        return self.put(name, np.stack([x, y, z], 1), (a + b) / 2, (0, Wood.MID, 0), ((wide or W) / W, 1.0, long / L), tint + g.uniform(-0.17, 0.17))

    def cover(self, at, u, v, out, u0, u1, v0, v1, deep=0.0, style="over", tint=0.5, exact=(0, 0), ragged=0.05, swap=None, wide=0.262, tilt=1.0):
        """boards side by side from u0 to u1, each running along v from v0(u) to v1(u). "over": a row with gaps, a second row over the gaps (two boards deep:
        its middle line `deep` out from `at`); "tight": one row, each a little into the next. exact: which of its two outer edges run true"""
        g = self.g
        fn = [f if callable(f) else (lambda q, k=f: k) for f in (v0, v1)]
        total = u1 - u0
        rows = []
        if style == "tight":
            lap = 0.046
            n = max(1, round((total - lap) / (wide - lap)))
            w = g.uniform(0.86, 1.14, n)
            w = w / w.sum() * (total + lap * (n - 1))
            p = u0
            k = -1
            for i in range(n):
                k = int(g.choice([j for j in range(3) if j != k]))
                rows.append((p + w[i] / 2, w[i], deep - 0.0030 * k, 0.0))
                p += w[i] - lap
        else:
            gap = 0.125
            n = max(1, round((total + gap) / (wide + gap)))
            w = g.uniform(0.90, 1.10, n)
            w = w / w.sum() * (total - gap * (n - 1)) if n > 1 else np.array([total])
            p = u0
            for i in range(n):
                t = g.uniform(-0.35, 0.35) * tilt if not (i == 0 and exact[0]) and not (i == n - 1 and exact[1]) else 0.0
                rows.append((p + w[i] / 2, w[i], deep - 0.0155 + g.uniform(-0.002, 0.002), t))
                if i < n - 1:
                    rows.append((p + w[i] + gap / 2 + g.uniform(-0.008, 0.008), g.uniform(0.276, 0.302), deep + 0.0150 + g.uniform(-0.002, 0.003), g.uniform(-1.1, 1.1) * tilt))
                p += w[i] + gap
        for c, w, d, t in rows:
            a, b = fn[0](c) - g.uniform(0, ragged), fn[1](c) + g.uniform(-0.4, 0.6) * ragged
            if b - a < 0.28:
                continue
            t = float(np.clip(t, -0.8 / (b - a), 0.8 / (b - a)))                 # (askew by a finger's breadth at its ends, no more: they have to cover)
            self.board(at + u * c + v * a + out * d, at + u * c + v * b + out * d, out, w, tint, swap=swap, tilt=t, whole=0.0125 if d > deep else 0.0061)

    # ------------------------------------------------ what lies where

    def roof(self, side):
        """[the block's middle, up the slope, out through it, along the ridge (+z), half as long as the slope, half as wide]"""
        c, s, R = self.b[23 + side]
        return c, R[:, 0] * (1 if side == 0 else -1), R[:, 1], R[:, 2], s[0] / 2, s[2] / 2

    def under(self, x, z, deep=-0.07):
        """how high the roof's underside is there (deep: another height in its thickness)"""
        y = []
        for side in (0, 1):
            c, _, n, _, _, _ = self.roof(side)
            p = c + n * deep
            y.append(p[1] - ((x - p[0]) * n[0] + (z - p[2]) * n[2]) / n[1])
        return min(y)

    def edge(self, y, z, side, deep=-0.07):
        """how far out the roof's underside is at that height"""
        c, _, n, _, _, _ = self.roof(side)
        p = c + n * deep
        return p[0] - ((y - p[1]) * n[1] + (z - p[2]) * n[2]) / n[0]

    def on(self, side, s, t, d):
        """a place on the roof: s up the slope from the eave, t along the ridge, d out from the middle of its thickness"""
        c, a, n, l, h, _ = self.roof(side)
        return c + a * (s - h) + l * t + n * d

    def ridge(self, side):
        """how far up the slope the two sides meet"""
        c, a, n, l, h, _ = self.roof(side)
        c2, _, n2, _, _, _ = self.roof(1 - side)
        return h + ((c2 - c) @ n2) / (a @ n2)

    def wall(self, i, out, axis):
        """a wall's block: [its middle, along it, up it, out of it, half its size along]"""
        c, s, R = self.b[i]
        n = R[:, 2 if axis == 0 else 0]
        n = n * np.sign(n @ np.asarray(out, float))
        return c, R[:, axis], R[:, 1], n, s[axis] / 2

    # ------------------------------------------------ the parts of a shack

    def frame(self):
        g = self.g
        y0 = self.FLOOR
        # posts, a little proud of the walls inside and out
        self.posts = len(self.out)
        for k, i in enumerate((1, 2, 3, 4)):
            c, s, R = self.b[i]
            top = c + R[:, 1] * s[1] / 2
            t = math.radians([0, 90, 180, 270][int(g.integers(4))])
            x = R[:, 0] * math.cos(t) + R[:, 2] * math.sin(t)
            z = R[:, 1]
            self.put(["post_a", "post_b", "post_c"][(k + self.o["seed"]) % 3], np.stack([x, np.cross(z, x), z], 1), top, (0, Wood.POST_Y, 2.125), 1.0, 0.45 + g.uniform(-0.1, 0.1))
        # the floor lies level: boards from front to back, joists under them, all within the block
        self.cover(np.array([0, y0 - 0.0165, 0.0]), np.array([1.0, 0, 0]), np.array([0, 0, 1.0]), UP, -2.0, 2.0, -1.985, 1.99, style="tight", tint=0.44, ragged=0.02)
        for z in (-1.60, -0.52, 0.50, 1.58):
            x = np.array([1.0, 0, 0]) * (1 if g.random() < 0.5 else -1)
            self.put("beam", np.stack([np.cross(UP, x), UP, x], 1), (0, y0 - 0.114, z + g.uniform(-0.04, 0.04)), (0, Wood.BEAM_Y, 0), (1, 1, 0.97), 0.40)
        for i in (1, 2, 3, 4):
            c, s, R = self.b[i]
            _, turn, foot, _, _ = self.out[self.posts + i - 1]
            z0 = 2.125 - (c[1] + s[1] / 2 - y0 + 0.115)
            q = self.kit().upright(self.out[self.posts + i - 1][0], T([[0.0, Wood.POST_Y, z0]]))[0].cpu().numpy()
            at = turn @ np.array([-q[0], Wood.POST_Y - q[1], z0]) + foot
            t = g.uniform(0, 6.28)
            x = np.array([math.cos(t), 0, math.sin(t)])
            z = UP if g.random() < 0.5 else -UP
            self.put("lash", np.stack([x, np.cross(z, x), z], 1), at, (0, Wood.LASH_Y, 0), (1.05, 1.05, 1.05), 0.45)

    def walls(self):
        g, o = self.g, self.o
        y0 = self.FLOOR - 0.095
        top = lambda c, u, z: lambda q: min(self.under(c[0] + u[0] * q, z, -0.03), 3.46) - c[1]
        side_top = lambda c, u, n, more=0.055: (lambda q: self.under(c[0] + n[0] * more, c[2] + u[2] * q, -0.040) - c[1] - 0.022)        # (their outsides end under the roof as well)

        def level(c, u, n):
            """for boards that lie level under a roof that leans: how high they go, and where a board at a height starts and ends"""
            a, b = (side_top(c, u, n)(q) for q in (-1.9, 1.9))
            if abs(b - a) < 0.04:
                return min(a, b), -1.90, 1.90
            at = lambda q: float(np.clip(-1.9 + (q + 0.03 - a) / (b - a) * 3.8, -1.9, 1.9))
            return (max(a, b) + 0.02, at, 1.90) if b > a else (max(a, b) + 0.02, -1.90, at)

        # front, either side of the door
        for i, ex in ((5, (0, 1)), (6, (1, 0))):
            c, u, v, n, h = self.wall(i, (0, 0, 1), 0)
            self.cover(c, u, v, n, *((-h - 0.09, h) if i == 5 else (-h, h + 0.09)), y0 - c[1], top(c, u, c[2]), 0.012, exact=ex, swap=False, tint=0.5)
            self.board(c + u * -h - n * 0.040 + v * (0.12 + g.uniform(-0.2, 0.2)), c + u * h * 0.985 - n * 0.040 + v * (0.12 + g.uniform(-0.2, 0.2)), -n, 0.20, 0.45, flip=False)      # (a rail inside)
        # back: a gap only a demon fits through
        c, u, v, n, h = self.wall(8, (0, 0, -1), 0)
        self.cover(c, u, v, n, -h - 0.09, h, y0 - c[1], top(c, u, c[2]), 0.012, exact=(0, 1), swap=False, tint=0.5)
        for q in (-0.45, 0.62):
            self.board(c - u * (h - 0.02) - n * 0.040 + v * (q + g.uniform(-0.06, 0.06)), c + u * (h - 0.01) - n * 0.040 + v * (q + g.uniform(-0.06, 0.06)), -n, 0.19, 0.45, flip=False)
        c, u, v, n, h = self.wall(9, (0, 0, -1), 0)
        for d in (-0.006, 0.024):
            self.board(c + v * (y0 - c[1]) + n * d + u * (0.012 if d > 0 else 0), c + v * (3.40 - c[1]) + n * d + u * (0.012 if d > 0 else 0), n, 0.33, 0.5, swap=False, whole=0.0061)
        c, u, v, n, h = self.wall(10, (0, 0, -1), 0)
        self.cover(c, v, u, n, -0.475, 0.62, -0.54, 0.55, -0.004, exact=(1, 0), tint=0.5, ragged=0.03, wide=0.25)
        # left: a band under the window, one over it, short boards either side
        c, u, v, n, h = self.wall(12, (-1, 0, 0), 2)
        self.cover(c, v, u, n, y0 - c[1], 0.54, -1.90, 1.90, 0.006, exact=(0, 1), tint=0.44, ragged=0.03)
        c, u, v, n, h = self.wall(13, (-1, 0, 0), 2)
        self.cover(c, v, u, n, -0.30, *level(c, u, n), 0.006, exact=(1, 0), tint=0.54, ragged=0.03)
        for i, ex in ((14, (0, 1)), (15, (1, 0))):
            c, u, v, n, h = self.wall(i, (-1, 0, 0), 2)
            s = 1 if u[2] > 0 else -1
            u = u * s
            if o["flank"] == "up":
                self.cover(c, u, v, n, *((-h - 0.11, h) if i == 14 else (-h, h + 0.11)), -0.60, 0.60, 0.0, exact=ex, swap=False, tint=0.5, ragged=0.03, tilt=0.6)
            else:
                e = ((-h - 0.13, h - 0.004) if i == 14 else (-h + 0.004, h + 0.13))
                self.cover(c, v, u, n, -0.47, 0.47, e[0], e[1], 0.0, tint=0.5, ragged=0.0, wide=0.24, tilt=0.4)
        # right: no way through
        c, u, v, n, h = self.wall(16, (1, 0, 0), 2)
        if o["right"] == "up":
            self.cover(c, u, v, n, -h - 0.09, h + 0.09, y0 - c[1], side_top(c, u, n), 0.012, swap=False, tint=0.5, ragged=0.03)
        else:
            self.cover(c, v, u, n, y0 - c[1], *level(c, u, n), 0.012, tint=0.5, ragged=0.03)

        # inside, a board along the top of every wall, over the joint with the gable or the roof
        for i, out, axis in ((5, (0, 0, 1), 0), (8, (0, 0, -1), 0), (13, (-1, 0, 0), 2), (16, (1, 0, 0), 2)):
            c, u, v, n, h = self.wall(i, out, axis)
            m = c * ([0, 1, 1] if axis == 0 else [1, 1, 0]) - n * 0.046
            if axis == 0:
                y = 3.215 - m[1]
                self.board(m - u * 1.86 + v * y, m + u * 1.86 + v * (y + g.uniform(-0.015, 0.015)), -n, 0.25, 0.42, flip=False, whole=0.0125)
                continue
            ends = [m + u * q + v * (side_top(m, u, n, 0.02)(q) - 0.105) for q in (-1.86, 1.86)]
            self.board(ends[0], ends[1], -n, 0.25, 0.42, flip=False, whole=0.0125)
            if i == 13 or o["right"] != "up":               # (boards that lie level leave a wedge under a roof that leans: one more along it, outside)
                m = c * [1, 1, 0] + n * 0.050
                ends = [m + u * q + v * (side_top(m, u, n, 0.025)(q) - 0.105) for q in (-1.90, 1.90)]
                self.board(ends[0], ends[1], n, 0.25, 0.56, flip=False, whole=0.0125)

    def gables(self):
        g, o = self.g, self.o
        for k, (i, out) in enumerate(((27, 1.0), (25, -1.0))):
            c, u, v, n, h = self.wall(i, (0, 0, out), 0)
            u = u * np.sign(u[0])
            z = c[2]
            y0 = 2.996 if out > 0 else 3.00
            peak = self.under(0.03, z, -0.03)
            if o["gable"][k] == "along":
                lo = lambda q: self.edge(c[1] + q, z, 0, -0.085)
                hi = lambda q: self.edge(c[1] + q, z, 1, -0.085)
                self.cover(c * [0, 1, 1], v, u, n, y0 - c[1], peak - c[1] - 0.05, lambda q: max(lo(q), -1.90), lambda q: min(hi(q), 1.90), 0.0, tint=0.55, ragged=0.02, tilt=0.8)
            else:
                self.cover(c * [0, 1, 1], u, v, n, -1.90, 1.90, y0 - c[1], lambda q: self.under(q, z, -0.055) - c[1], 0.0, tint=0.55, ragged=0.03, swap=False, tilt=0.8)
            for side in (0, 1):                 # along the roof's underside, over the boards' ends
                a, b = self.ridge(side), 0.72
                p = [self.on(side, s, 0, -0.165) for s in (b, a + 0.06)]
                p = [np.array([q[0], q[1], c[2]]) + n * (0.062 + 0.004 * side) for q in p]
                self.board(p[0], p[1], n, 0.235, 0.48, flip=False)

    def shakes(self, side):
        """split shakes on boards, every course over the joints of the last"""
        g = self.g
        c, a, n, l, h, w = self.roof(side)
        top = self.ridge(side)
        self.cover(self.on(side, 0, 0, 0), a, l, n, 0.0, top - 0.01, lambda q: -w + 0.2 * g.uniform(0.02, 0.10), lambda q: w - 0.2 * g.uniform(0.02, 0.10), -0.045, "tight", tint=0.42, ragged=0.0, wide=0.27)
        k, s = 0, -0.055
        steps = [(-0.045, 0.012)] + [(-0.055 + 0.455 * i, 0.050) for i in range(int((top + 0.02) / 0.455) + 1)]
        rows = list(Wood.SHAKES)
        for s, lift in steps:
            long = min(0.80, top + 0.015 - s) / 0.80
            if long < 0.34:
                continue
            t = -w + 0.01 + (g.uniform(-0.12, 0.0) if lift > 0.02 else 0)
            last = None
            while t < w - 0.06:
                part = str(g.choice([r for r in rows if r != last]))
                last = part
                W = Wood.SHAKES[part]["size"][0]
                fit = g.uniform(0.92, 1.08)
                mid = t + W * fit / 2
                t += W * fit - 0.006
                e = w + 0.005
                if mid - W * fit / 2 < -e:                         # (none past the edge)
                    mid = -e + W * fit / 2
                mid = min(mid, e - W * fit / 2)
                askew = g.uniform(-1.8, 1.8)
                slip = g.uniform(-0.035, 0.03)
                if lift > 0.02 and s > 0.2 and g.random() < 0.035:
                    askew, slip = g.choice([-1, 1]) * g.uniform(5, 11), g.uniform(-0.12, -0.05)
                up = lift * (0.35 + 0.65 * long) + g.uniform(-0.004, 0.006)
                z = _unit(a * 0.80 * long - n * up)
                x = _unit(np.cross(n, z))
                q = math.radians(askew)
                z, x = z * math.cos(q) + x * math.sin(q), x * math.cos(q) - z * math.sin(q)
                self.put(part, np.stack([x, np.cross(z, x), z], 1), self.on(side, s + (slip if long == 1 else 0) + 0.40 * long, mid, -0.024 + up / 2), (0, 0.02, 0), (fit, 1, long), 0.52 + g.uniform(-0.24, 0.24))

    def long_boards(self, side):
        """boards from the ridge to the eave, a second row over the gaps, on purlins"""
        g = self.g
        c, a, n, l, h, w = self.roof(side)
        top = self.ridge(side)
        self.cover(self.on(side, 0, 0, 0), l, a, n, -w + 0.005, w - 0.005, lambda q: g.uniform(-0.10, 0.02), top + 0.01, 0.012, tint=0.52, ragged=0.0, swap=g.random() < 0.5, tilt=0.9)
        for s in (0.55, 1.75, 2.95, top - 0.22):
            z = l * g.choice([-1, 1])
            self.put("beam", np.stack([np.cross(n, z), n, z], 1), self.on(side, s, 0, -0.075), (0, Wood.BEAM_Y, 0), (0.85, 0.85, 2 * (w - 0.03) / 4.0), 0.42)

    def roofs(self):
        g, o = self.g, self.o
        for side in (0, 1):
            (self.shakes if o["roof"][side] == "shake" else self.long_boards)(side)
        for side in (0, 1):
            c, a, n, l, h, w = self.roof(side)
            top = self.ridge(side)
            thick = o["roof"][side]
            # rafters, their tails out under the eave
            for t in (-1.70, -0.60, 0.62, 1.68):
                z = _unit(a)
                y = -n
                self.put("pole", np.stack([np.cross(y, z), y, z], 1), self.on(side, top / 2 - 0.06, t + g.uniform(-0.05, 0.05), -0.112 if thick == "shake" else -0.170), (0, Wood.POLE_Y, 0), (1.05, 1.05, (top + 0.02) / 3.5), 0.45 + g.uniform(-0.1, 0.1))
            # the boards along both ends of the roof, crossing over the ridge
            for e in (-1, 1):
                long = 4.0 * 1.05
                q = 0.012 if side else 0.0
                over = 0.22 if side == (e > 0) else 0.10
                p = [self.on(side, s, e * (w + 0.012 + q), -0.010) for s in (top + over - long, top + over)]
                self.board(p[0], p[1], l * e, 0.265, 0.52, flip=False)
        # the ridge: a pole under it, a board either side over it
        z = _unit(self.on(0, self.ridge(0), 1, 0) - self.on(0, self.ridge(0), -1, 0))
        x = np.array([1.0, 0, 0])
        p = self.on(0, self.ridge(0), 0.0, 0)
        self.put("beam", np.stack([x, np.cross(z, x), z], 1), [p[0], self.under(p[0], p[2], -0.075) - 0.075, p[2]], (0, Wood.BEAM_Y, 0), (1, 1, 1.13), 0.42)
        for side in (0, 1):
            c, a, n, l, h, w = self.roof(side)
            top = self.ridge(side)
            d = 0.088 if o["roof"][side] == "shake" else 0.062
            r = top + (0.035 if side == 0 else -0.005) + d * 0.70
            self.board(self.on(side, r - 0.125, -w - 0.05, d), self.on(side, r - 0.125, w + 0.03, d), n, 0.25, 0.55, tilt=g.uniform(-0.3, 0.3))
        # a beam across from wall to wall, over everybody's head
        for z in (-0.55, 0.75):
            self.put("beam", np.stack([np.array([0, 0, -1.0]), UP, np.array([1.0, 0, 0])], 1), (0.0, 3.235, z), (0, Wood.BEAM_Y, 0), (0.95, 0.95, 0.965), 0.42)

    def shelves(self):
        g = self.g
        for i in (17, 20):
            c, s, R = self.b[i]
            top = c[1] + s[1] / 2
            x0 = c[0] - s[0] / 2
            w = np.array([0.240, 0.260, 0.250]) * g.uniform(0.98, 1.02, 3)
            x = x0
            for k in range(3):
                e = g.uniform(-0.02, 0.02, 2)
                self.board([x + w[k] / 2, top - 0.0185 - 0.002 * (k % 2), c[2] - 1.385 + e[0]], [x + w[k] / 2, top - 0.0185 - 0.002 * (k % 2), c[2] + 1.385 + e[1]], UP, w[k], 0.5, flip=True)
                x += w[k] - 0.042
        for i in (18, 19, 21, 22):
            c, s, R = self.b[i]
            top = self.b[17 if i < 20 else 20]
            t = top[0][1] + top[1][1] / 2 - 0.040
            sg = g.choice([-1, 1])
            self.put("bracket", np.stack([np.array([-1.0, 0, 0]), np.cross(UP, np.array([-1.0, 0, 0])), UP], 1), (1.855, t, c[2] + 0.01 * sg), (-0.22, 0.05, 0.12), (1.05, 1, 1.0), 0.42)

    def ways(self):
        """the gangplank; the stone behind it (a basalt column's place: middle of its top, how big it is)"""
        g = self.g
        c, s, R = self.b[11]
        self.out.append(["stone", R, c + R[:, 1] * s[1] / 2, s.copy(), 0.5])
        c, s, R = self.b[29]
        x, y, z = R[:, 0], R[:, 1], R[:, 2]
        n, h = 5, s[2] / 2
        self.board((-0.62, 0.790, 2.030), (0.62, 0.786, 2.030), UP, 0.27, 0.40, flip=False, whole=0.0125)              # (under the joint of floor and plank)
        w = (s[0] + 4 * 0.020) / n
        for k in range(n):
            e = g.uniform(-0.03, 0.05, 2)
            q = c + x * (-s[0] / 2 + (k + 0.5) * w - 0.020 * k) + y * (0.05 - 0.024 - 0.003 * (k % 2))
            self.board(q - z * (h - 0.01 + 0.3 * e[0]), q + z * (h + e[1]), y, w, 0.46, flip=False)
        for q in (-0.78, 0.05, 0.80):
            self.board(c - x * 0.60 + z * h * q - y * 0.028, c + x * 0.60 + z * h * (q + 0.02) - y * 0.028, -y, 0.12, 0.4, name="batten_a", flip=True)
        for k, q in enumerate(np.linspace(-0.80, 0.86, 6)):
            self.board(c - x * 0.53 + z * h * (q + g.uniform(-0.03, 0.03)) + y * 0.047, c + x * 0.53 + z * h * (q + g.uniform(-0.03, 0.03)) + y * 0.047, y, None, 0.42, name="batten_" + "ab"[k % 2], flip=False)

    # ------------------------------------------------ doors, windows

    def lintel(self):
        c, s, R = self.b[7]
        x, y, n = R[:, 0], R[:, 1], R[:, 2]
        g = self.g
        k = {"n": 0.012, "e": -0.045, "w": 0.035}[self.which]
        self.board(c - x * 0.84 + y * (0.012 - k) + n * 0.035, c + x * 0.85 + y * (0.012 + k) + n * 0.035, n, 0.275, 0.5, flip=False)
        self.board(c - x * 0.80 - y * 0.060 - n * 0.135, c + x * 0.80 - y * 0.060 - n * 0.135, -n, 0.205, 0.45)
        t = math.radians(20)                                        # (between the two and the gable, leaning: nobody looks up through there)
        self.board(c - x * 0.79 - y * 0.012 - n * 0.040, c + x * 0.79 - y * 0.012 - n * 0.040, _unit(n * math.cos(t) + y * math.sin(t)), 0.235, 0.40, flip=False, whole=0.0061)
        # the window's sill and head, outside
        for i, v, k in ((12, 0.54 - 0.040, "a"), (13, -0.30 + 0.040, "b")):
            c, u, up, n, h = self.wall(i, (-1, 0, 0), 2)
            d = 0.075 if i == 12 else 0.082
            self.board(c + up * v - u * 0.73 + n * d, c + up * v + u * 0.70 + n * d, n, None, 0.45, name="batten_" + k, flip=False)

    def rib(self, side, foot, scale=1.0, lean=0.0, z=2.035):
        """a rib beside the door, bending in over it. side: -1 left, 1 right"""
        q = math.radians(lean)
        up = np.array([-side * math.sin(q), math.cos(q), 0.0])
        x = np.array([-side * math.cos(q), -math.sin(q), 0.0])
        self.put("rib", np.stack([x, np.cross(up, x), up], 1), (side * foot, 0.70, z), (Wood.RIB_X, 0.07, -1.45), scale, 0.5)

    def skull(self, at, scale=1.0, roll=0.0, nod=8.0):
        a, b = math.radians(roll), math.radians(nod)
        up = np.array([math.sin(a), math.cos(a), 0.0])
        z = _unit(up * math.cos(b) + np.array([0, 0, 1.0]) * math.sin(b))
        x = np.cross([0, 0, 1.0], up)
        self.put("skull", np.stack([x, np.cross(z, x), z], 1), at, (0, 0.02, 0), scale, 0.5)

    def hang(self, part, at, yaw=0.0, scale=1.0, hook=True):
        """a bone on an iron hook. `at`: where the hook goes into the wood"""
        g = self.g
        t = math.radians(yaw)
        x = np.array([math.cos(t), 0.0, math.sin(t)])
        R = np.stack([x, np.cross(UP, x), UP], 1)
        at = np.asarray(at, float)
        if hook:
            self.put("hook", R, at, (0, 0.03, 0.11), 1.0, 0.4)
            at = at + R @ np.array([0.038, 0, -0.168])
        s = math.radians(g.uniform(-4, 4))
        z = _unit(UP + x * s)
        x = np.cross(np.cross(z, x), z)
        self.put(part, np.stack([x, np.cross(z, x), z], 1), at, Wood.HANG[part], scale, 0.5)

    def eave(self, side, t, s=0.10):
        return self.on(side, s, t, -0.068)

    # ------------------------------------------------ each its own

    def mend(self, i, out, axis, *list_):
        """odd boards nailed askew over a wall: [from (along, up), to (along, up), how wide, how light]"""
        c, u, v, n, h = self.wall(i, out, axis)
        u = u * (np.sign(u[0]) if axis == 0 else np.sign(u[2]))
        for k, (a, b, w, t) in enumerate(list_):
            d = n * (0.060 + 0.005 * k)
            self.board(c + u * a[0] + v * a[1] + d, c + u * b[0] + v * b[1] + d, n, w, t, flip=False)

    def finish(self):
        g = self.g
        n = np.array([0, 0, 1.0])
        if self.which == "n":
            # the bone picker with the most to show: a doorway of two ribs, a skull where they meet, ribs crossed over the peak
            self.rib(-1, 0.700)
            self.rib(1, 0.710, 0.97)
            self.skull((0.01, 3.60, 2.05), 1.05, -4)
            top = self.on(0, self.ridge(0), 0, 0)
            for side in (-1, 1):
                up = _unit([side * 0.55, 1.0, 0.0])
                x = np.cross(UP, [0, 0, 1.0]) * -side
                x = _unit(x - up * (x @ up))
                self.put("rib", np.stack([x, np.cross(up, x), up], 1), (top[0] - side * 0.16, top[1] - 0.42, 2.44 + 0.055 * side), (Wood.RIB_X, 0.07, -1.45), 0.50, 0.5)
            self.mend(6, (0, 0, 1), 0, ((-0.42, 0.10), (0.62, 0.32), 0.23, 0.64))
            self.mend(16, (1, 0, 0), 2, ((-0.55, 0.05), (1.45, -0.42), 0.24, 0.66), ((-1.55, 0.72), (-0.45, 0.60), 0.25, 0.4))
            self.mend(8, (0, 0, -1), 0, ((-1.05, -0.35), (0.92, 0.12), 0.25, 0.62))
            self.patch_blade(1, 1.35, -0.55, 18, 1.15)
            self.patch_hide(0, 2.35, 0.75, 12, 1.0)
            for t, part in ((-1.25, "hang_b"), (1.35, "hang_c")):
                self.hang(part, self.eave(0, t), 80)
            for x, part in ((-1.45, "hang_a"), (-1.05, "hang_c"), (1.25, "hang_b")):
                self.hang(part, (x, self.under(x, 2.18, -0.066), 2.18), g.uniform(-20, 20))
        elif self.which == "e":
            # the one that keeps falling apart: every wall mended with whatever was at hand
            self.jambs(0.0)
            self.skull((0.22, 3.50, 1.985), 0.86, 17)
            c, u, v, w, h = self.wall(16, (1, 0, 0), 2)
            self.mend(16, (1, 0, 0), 2, ((-1.45, -0.75), (0.75, 0.80), 0.25, 0.66), ((0.42, -0.95), (1.55, -0.25), 0.23, 0.34), ((0.75, 0.30), (1.70, 0.55), 0.22, 0.6))
            self.mend(8, (0, 0, -1), 0, ((-1.15, 0.75), (0.60, 0.02), 0.24, 0.66), ((-1.30, -0.70), (-0.20, -0.45), 0.25, 0.36))
            self.mend(5, (0, 0, 1), 0, ((-0.60, -0.62), (0.42, -0.30), 0.22, 0.62))
            self.mend(6, (0, 0, 1), 0, ((-0.38, -1.03), (0.62, -1.00), 0.23, 0.40))
            self.mend(27, (0, 0, 1), 0, ((0.24, -0.11), (1.02, 0.15), 0.24, 0.62))
            self.mend(12, (-1, 0, 0), 2, ((-1.45, -0.28), (-0.35, 0.10), 0.22, 0.64))
            self.patch_hide(1, 1.75, 0.45, -8, 1.25)
            self.patch_hide(0, 2.9, -0.9, 170, 0.95)
            for t, part in ((-1.75, "hang_a"), (-1.1, "hang_c"), (-0.2, "hang_b"), (0.9, "hang_a"), (1.6, "hang_c")):
                self.hang(part, self.eave(1, t), 90 + g.uniform(-25, 25))
        else:
            # the lean one: a rib for a lintel, a shoulder blade over the gable's hole
            self.jambs(1.5)
            self.mend(5, (0, 0, 1), 0, ((-0.62, 0.42), (0.36, 0.12), 0.24, 0.40))
            self.mend(6, (0, 0, 1), 0, ((-0.30, -0.95), (0.60, -0.50), 0.23, 0.66))
            self.mend(16, (1, 0, 0), 2, ((-1.60, -0.55), (-0.45, -0.20), 0.25, 0.64), ((0.10, 0.62), (1.62, 0.15), 0.22, 0.42))
            self.mend(8, (0, 0, -1), 0, ((-0.20, 0.93), (1.25, 1.07), 0.24, 0.64), ((-1.25, -0.10), (0.10, -0.55), 0.22, 0.38))
            self.skull((-0.04, 4.55, 2.035), 1.12, 5, 6)
            z = np.array([-1.0, 0.06, 0.0])
            z = _unit(z)
            x = _unit(np.cross([0, 0, 1.0], z)) * -1
            self.put("rib", np.stack([x, np.cross(z, x), z], 1), (1.02, 3.33, 2.045), (Wood.RIB_X, 0.07, -1.45), (0.72, 0.72, 0.72), 0.5)
            self.patch_blade(1, 2.6, 0.95, -25, 1.25)
            self.patch_hide(1, 1.15, -0.95, 95, 1.1)
            for x, part in ((-1.5, "hang_c"), (1.15, "hang_a"), (1.55, "hang_b")):
                self.hang(part, (x, self.under(x, 2.15, -0.066), 2.15), g.uniform(-20, 20))
            for t, part in ((1.5, "hang_a"), (-0.4, "hang_b")):
                self.hang(part, self.eave(1, t), 90)

    def foot(self):
        """a batten along the front wall's foot, inside. Last of all: whatever is laid earlier changes every board after it, and the mending boards sit on
        seams that let light through"""
        for i in (5, 6):
            c, u, v, n, h = self.wall(i, (0, 0, 1), 0)
            at = c - n * 0.036 + v * (self.FLOOR + 0.028 - c[1])
            self.board(at - u * (h - 0.02), at + u * (h - 0.02), -n, None, 0.42, name="batten_" + "ab"[i - 5], flip=False)

    def jambs(self, lean):
        """a board up either side of the door, close on the wall: farther out one looks past it from the room"""
        for side, w in ((-1, 0.165), (1, 0.150)):
            i = 5 if side < 0 else 6
            c, u, v, n, h = self.wall(i, (0, 0, 1), 0)
            x = side * (0.552 + w / 2)
            a, b = [np.array([x + side * k, y, c[2] + (y - c[1]) * v[2] / v[1] + 0.036]) for y, k in ((0.86, 0.0), (3.06, 0.02 + 0.01 * lean))]
            self.board(a, b, n, w, 0.55, swap=False, flip=False, name="board_20" + ("c" if side < 0 else "a"))

    def patch_hide(self, side, s, t, turn, scale):
        c, a, n, l, h, w = self.roof(side)
        q = math.radians(turn)
        z = a * math.cos(q) + l * math.sin(q)
        self.put("hide", np.stack([np.cross(n, z), n, z], 1), self.on(side, s, t, 0.062 if self.o["roof"][side] == "shake" else 0.050), (0, 0.03, 0), scale, 0.45)

    def patch_blade(self, side, s, t, turn, scale):
        c, a, n, l, h, w = self.roof(side)
        q = math.radians(turn)
        z = a * math.cos(q) + l * math.sin(q)
        self.put("blade", np.stack([np.cross(n, z), n, z], 1), self.on(side, s, t, 0.075 if self.o["roof"][side] == "shake" else 0.060), (0, 0.03, 0), scale, 0.5)


def shack(which):
    """a whole shack, in its own frame (its front to +z, the lava's shore at y = 0, its floor at 0.85): a list of [part, 3x3 turn, place, scale, tint], where
    a point p of the part's own cell (its middle at x = z = 0) comes to turn @ (p * scale) + place. "stone": the stepping stone's own place instead, the
    middle of its top, and as scale how big it is: a basalt column goes there."""
    s = _Shack(which)
    for f in (s.frame, s.walls, s.gables, s.roofs, s.shelves, s.ways, s.lintel, s.finish, s.foot):
        f()
    return s.out
