# The backbone roads out of the bone kit (loaded by swamp_field_build.py, which has how it goes): what was laid out as plain blocks,
# block for block: a vertebra a block, dried cartilage in the seams, ribs for legs, snapped ribs standing on it, the broad sacrum outside the
# great stump's window, and stacks of fallen vertebrae to climb up by.
#   python tools/swamp_field_build.py backbone_road_west_0 ...
# Each road is several stretches (looks of one kind), each a mesh of its own: from far off, or behind one's back, only those one sees cost.
# How each part is held by its block: the table at the top of class Bone (swamp_field_bone.py).
import math

import numpy as np

import swamp_field_build as B
from swamp_field_build import BONE, quat, qmul, turned

BEND = 0.6                  # how much of a bend the vertebrae take on themselves, wedge-shaped; the discs between them have the rest
ROADS = {                   # kind: [group, how many vertebrae each stretch has (0: the rest), seed]
    "backbone_road_west": ("road_w", (9, 8, 8, 0), 21),
    "backbone_road_east": ("road_e", (8, 8, 0), 22),
    "backbone_road_skull": ("road_s", (6, 0), 23),
}
ON = np.array([0.0, 1.0, 0.0])


def is_(b, *size):
    return all(s is None or abs(b[1][k] - s) < 0.02 for k, s in enumerate(size))


def q_of(b):
    return quat(b[2][1], b[2][0], b[2][2])


def read(group):
    """the blocks of a road, sorted: [vertebrae with what is theirs], the sacrum and its posts, the steps' stacks"""
    way, extra, stacks = [], [], []
    for b in B.LAYOUT[group]:
        if is_(b, 1.7, 0.6):
            q = q_of(b)
            way.append(dict(b=b, q=q, yaw=b[2][1], top=np.array(b[0]) + turned(q, ON * 0.3), long=b[1][2], wing=None, legs=[], stub=None, i=len(way)))
        elif is_(b, None, 0.24, 0.36):
            way[-1]["wing"] = b
        elif is_(b, 0.26, 1.05, 0.5):
            way[-1]["stub"] = b
        elif is_(b, 0.34, None, 0.4):
            way[-1]["legs"].append(b)
        elif is_(b, 1.25, None, 1.25):
            stacks.append(b)
        else:
            extra.append(b)
    return way, extra, stacks


# legs that come down in the great stump's roots: how high the root is, there and round it (0.38 m off, every 45 degrees from +x toward -z; None:
# no root there). They get snapped bones driven in round them as wedges: planted there, not passed through
ROOTS = {(4.46, 6.93): (0.27, None, 0.40, 0.43, 0.30, 0.26, None, None, None), (6.73, 2.67): (0.05, 0.66, 0.98, 0.93, 0.22, None, None, None, None)}


def in_lava(x, z):
    """does it stand in the lava, a hand's breadth all round"""
    return bool(max(float(B.land(x + dx, z + dz)) for dx, dz in ((0, 0), (0.12, 0), (-0.12, 0), (0, 0.12), (0, -0.12))) < B.LAVA + 0.02)


def choose(way, g):
    """which vertebra each is: no two neighbours the same, the shape with no arch where the road comes down, the ones without wings where the blocks had none"""
    last = None
    for v in way:
        x, _, z = v["top"]
        # (where the road comes down: the arch would stand on the ground, or just over it. Lower still, all of it is under the ground)
        low = 0.55 < v["top"][1] - max(float(B.land(x + dx, z + dz)) for dx in (-0.4, 0, 0.4) for dz in (-0.4, 0, 0.4)) < 1.35
        if v["wing"] is None:
            name = "road_e" if last == "road_d" else "road_d"
        elif low:
            name = "road_c"
        else:
            own = "road_a" if v["wing"][1][0] < 2.8 else "road_b"
            name = "road_c" if last != "road_c" and (own == last or g.random() < 0.34) else own
        v["part"], last = name, name
        v["turn"] = 1.0 if (v["i"] // 2 + (name == "road_c")) % 2 else -1.0        # (which end of it lies ahead)
    for a, b in zip(way, way[1:]):
        if a["part"] == b["part"]:
            b["turn"] = -a["turn"]


def bend(v, before, after):
    """a vertebra as a wedge: its ends lean toward the line halfway to its neighbours"""
    L, f = 0.635, v["turn"]

    def half(a, b):
        return math.tan(math.radians(((b["yaw"] - a["yaw"] + 180) % 360 - 180) / 2)) * BEND if a is not None and b is not None else 0.0
    ahead, back = half(v, after), half(before, v)
    s = v["long"] / 1.27

    def warp(p):
        x, z = np.clip(p[:, 0] * f, -0.95, 0.95), p[:, 2] * f
        t = np.clip(z / L * 0.5 + 0.5, 0, 1)
        out = p.copy()
        out[:, 2] += f * (-x * ahead * t + x * back * (1 - t)) / s
        return out
    return warp


def ring(c, y0, y1, n=12):
    """a many-sided block round corners c (in a frame whose y is up): as wide as they are, from y0 to y1"""
    a = np.arange(n) * 2 * math.pi / n
    mid = (c.max(0) + c.min(0)) / 2
    d = np.stack([np.cos(a), np.sin(a)], -1)
    r = ((c[:, [0, 2]] - mid[[0, 2]]) @ d.T).max(0)
    pts = []
    for k in range(n):         # (corners where the lines at those distances cross)
        p = np.linalg.solve(np.array([d[k], d[(k + 1) % n]]), np.array([r[k], r[(k + 1) % n]])) * 0.99 + mid[[0, 2]]
        pts += [(p[0], y0, p[1]), (p[0], y1, p[1])]
    return np.array(pts)


def support(c, n=26):
    """the corners farthest out in n directions"""
    i = np.arange(n) + 0.5
    z = 1 - 2 * i / n
    a = i * 2.39996323
    d = np.stack([np.cos(a) * np.sqrt(1 - z * z), z, np.sin(a) * np.sqrt(1 - z * z)], -1)
    return c[np.unique((c @ d.T).argmax(0))]


class Road(B.Structure):
    """in the frame of the piece on the map: pos, yaw"""
    def __init__(self, name, pos, yaw):
        super().__init__(name)
        self.pos, self.yaw, self.back = np.array(pos), yaw, quat(-yaw)
        self.ground = self.firm

    def firm(self, x, z):
        """the ground, where it is no lava"""
        a = math.radians(self.yaw)
        y = B.land(self.pos[0] + x * math.cos(a) + z * math.sin(a), self.pos[2] - x * math.sin(a) + z * math.cos(a))
        return np.where(y > B.LAVA, y, -9.0)

    def lay(self, part, point, q, mark, **more):
        """a part with its own point `mark` on a place of the map, turned as q"""
        q = qmul(self.back, q)
        s = np.broadcast_to(np.asarray(more.get("scale", 1.0), dtype=float), (3,))
        return self.put("bone", part, turned(self.back, np.asarray(point) - self.pos) - turned(q, np.asarray(mark, dtype=float) * s), turn=q, stuff=BONE, **more)

    def blunt(self, points):
        """what one bumps into, given on the map"""
        self.hull(turned(self.back, np.asarray(points) - self.pos))

    def rough(self, b):
        """...the plain block as it stood"""
        q = q_of(b)
        self.blunt([np.array(b[0]) + turned(q, np.array([i, j, k]) * np.array(b[1]) / 2) for i in (-1, 1) for j in (-1, 1) for k in (-1, 1)])

    def drawn(self, u, shape):
        """...or a block round a part as it is drawn: shape(its corners in its own place) -> points there"""
        v = u["kit"].parts[u["part"]][0][0]
        self.hull(turned(u["q"], shape(v) * u["s"]) + u["at"])


def wedges(s, foot, up, g):
    """...round a leg whose middle runs through foot along up"""
    for (x, z), high in ROOTS.items():
        if math.hypot(foot[0] - x, foot[2] - z) > 0.1:
            continue
        for k in range(1, 9):
            if high[k] is None or k % 2 and high[(k % 8) + 1] is not None and high[k - 1] is not None and k > 1:
                continue
            a = math.radians(45 * (k - 1)) + g.uniform(-0.15, 0.15)
            out = np.array([math.cos(a), 0.0, -math.sin(a)])
            axis = foot + up * ((high[k] - foot[1]) / up[1])
            size = g.uniform(0.36, 0.48)
            # (its foot deep in the root, whose flanks are steep; its broken end leaning in on the leg)
            at = axis + out * g.uniform(0.38, 0.43) - ON * 0.42
            s.lay("stub_" + "abc"[k % 3], at, qmul(quat(math.degrees(a)), quat(roll=g.uniform(13, 18))), (0, 0, 0), scale=(size, g.uniform(0.72, 0.92), size), tint=float(g.uniform(0.25, 0.6)), level=1)


def road(kind, look):
    group, sizes, seed = ROADS[kind]
    way, extra, stacks = read(group)
    pc = B.kit("bone").pc
    g = np.random.default_rng(seed)
    choose(way, g)
    ends = np.cumsum([n or 99 for n in sizes])
    for v in way:
        v["of"] = int(np.searchsorted(ends, v["i"], side="right"))
        v["tint"] = float(g.uniform(0.32, 0.68))
    for a, b in zip(way, way[1:]):
        if abs(a["tint"] - b["tint"]) < 0.12:
            b["tint"] = a["tint"] - 0.16 if a["tint"] > 0.5 else a["tint"] + 0.16
    g = np.random.default_rng(seed * 100 + look)
    mine = [v for v in way if v["of"] == look]
    mid = np.mean([v["top"] for v in mine], axis=0)
    yaw = round(math.degrees(math.atan2(*(mine[-1]["top"] - mine[0]["top"])[[0, 2]])), 3)
    pos = [round(float(mid[0]), 3), 0.0, round(float(mid[2]), 3)]
    B.place(group, kind, pos, yaw, look, nth=look)
    s = Road("%s_%d" % (kind, look) if len(sizes) > 1 else kind, pos, yaw)
    first, last = mine[0]["i"], mine[-1]["i"]
    legs = stubs = 0
    for v in way[max(first - 1, 0):last + 2]:
        i = v["i"]
        before, after = way[i - 1] if i else None, way[i + 1] if i + 1 < len(way) else None
        u = s.lay(v["part"], v["top"], v["q"] if v["turn"] > 0 else qmul(v["q"], quat(180)), (0, pc.TOP[v["part"]], 0), scale=(1, 1, v["long"] / 1.27), tint=v["tint"], warp=bend(v, before, after))
        if v["of"] != look:                       # (the next stretch's: it only throws its shade)
            u["ghost"] = True
            continue
        s.rough(v["b"])
        if v["wing"]:
            s.rough(v["wing"])
        if after:                                 # the seam
            e = [c["top"] + turned(c["q"], np.array([0, 0, k * c["long"] / 2])) for c, k in ((v, 1), (after, -1))]
            turn = (after["yaw"] - v["yaw"] + 180) % 360 - 180
            wide = math.tan(math.radians(turn / 2)) * (1 - BEND)
            gap = float(np.linalg.norm(e[1] - e[0]))
            f = 1.0 if i % 2 else -1.0

            def wedge(p, wide=wide, gap=gap, f=f):
                out = p.copy()
                out[:, 2] *= np.maximum((gap - 2 * np.clip(p[:, 0] * f, -0.9, 0.9) * wide + 0.10) / 0.30, 1.0)
                return out
            s.lay("disc", (e[0] + e[1]) / 2 - ON * 0.025, quat(v["yaw"] + turn / 2 + (0 if f > 0 else 180), (v["b"][2][0] + after["b"][2][0]) / 2 * f), (0, 0.575, 0), tint=float(g.uniform(0.35, 0.65)), warp=wedge)
            s.blunt([c["top"] + turned(c["q"], np.array([x, y, k * (c["long"] / 2 - 0.02)])) for c, k in ((v, 1), (after, -1)) for x in (-0.85, 0.85) for y in (-0.02, -0.55)])
        if v["stub"]:
            b, stubs = v["stub"], stubs + 1
            q = q_of(b)
            u = s.lay("stub_" + "abc"[(i // 3) % 3], np.array(b[0]) - turned(q, ON * 0.525), qmul(q, quat(180)) if b[2][2] > 0 else q, (0, 0, 0), tint=float(g.uniform(0.4, 0.75)))
            s.drawn(u, support)
        for k, b in enumerate(v["legs"]):
            q = q_of(b)
            foot = np.array(b[0]) - turned(q, ON * b[1][1] / 2)
            at = np.array(b[0]) + turned(q, ON * (b[1][1] / 2 + 0.05))
            s.lay("leg_" + "ab"[(k + i // 4) % 2], at, qmul(qmul(q, quat(180)) if b[2][2] < 0 else q, quat(roll=-90)), (-2.2, pc.LEG_Y, 0),
                  tint=float(g.uniform(0.35, 0.65)), glow=1.0 if in_lava(foot[0], foot[2]) else 0.0)
            s.rough(b)
            wedges(s, foot, turned(q, ON), g)
            legs += 1
    if look == 0:                                 # where two of them begin: the sacrum, on two posts
        hub = [b for b in extra if is_(b, 2.5, 0.7, 2.5)]
        for b in hub:
            q = q_of(b)
            u = s.lay("sacrum", np.array(b[0]) + turned(q, ON * 0.35), q, (0, 0.70, 0), tint=0.55)
            s.drawn(u, lambda c: np.concatenate([ring(c[c[:, 1] > 0.4], 0.45, 0.70), ring(c[(c[:, 1] > 0.1) & (c[:, 1] < 0.4)], 0.20, 0.45)]))
        for k, b in enumerate(b for b in extra if is_(b, 0.4, 4.4, 0.4)):
            q = q_of(b)
            side = float(np.sign(turned(B.unturn(q), np.array(b[0]) - np.array(hub[0][0]))[2]))        # (they stand side by side along its z: each turns its round side away from the other)
            s.lay("leg_" + "ab"[k], np.array(b[0]) + ON * (b[1][1] / 2 + 0.08), qmul(qmul(q, quat(-90 * side)), quat(roll=-90)), (-2.2, pc.LEG_Y, 0), scale=(1, 1.18, 1), tint=0.4 + 0.15 * k)
            s.rough(b)
            wedges(s, np.array(b[0]) - ON * b[1][1] / 2, ON, g)
            legs += 1
    n = 0
    near = min(way, key=lambda v: np.linalg.norm(v["top"] - np.mean([c[0] for c in stacks], axis=0))) if stacks else None
    for b in stacks if near and near["of"] == look else []:
        top = np.array(b[0]) + ON * b[1][1] / 2
        at, k = top.copy(), 0
        while at[1] > float(B.land(at[0], at[2])) + 0.02 and at[1] > B.LAVA:
            # (what is left of its arch: toward the side nobody climbs by, -z here. The top one just where the block was, those under it as they came down)
            turn = b[2][1] + (n % 2 * 14 - 7) + [0, 38, -34, 20][k % 4] * (1 if n % 2 else -1)
            tilt = (0.0, 0.0) if k == 0 else (g.uniform(-1.8, 1.8), g.uniform(-1.8, 1.8))
            wet = in_lava(at[0], at[2])
            u = s.lay("fall_" + "bca"[(n + k) % 3], at, quat(turn, *tilt), (0, 0.87, 0), tint=float(g.uniform(0.3, 0.7)), glow=1.0 if wet else 0.0)
            s.drawn(u, lambda c: ring(c[(c[:, 2] > -0.45) & ((c[:, 1] > 0.75) | (c[:, 1] < 0.12))], 0.0, 0.87))
            s.drawn(u, lambda c: support(c[(np.abs(c[:, 1] - 0.5) < 0.3) & ((c[:, 2] < -0.35) | (np.abs(c[:, 0]) > 0.56))], 20))
            at = at + np.array([g.uniform(-0.035, 0.035), -0.87 + 0.022, g.uniform(-0.035, 0.035)])
            k += 1
        n += 1
    s.finish()
    print("   vertebrae %d to %d: %s;  %d legs, %d stubs, %d stacks" % (first, last, " ".join(v["part"][-1] + ("+" if v["turn"] > 0 else "-") for v in mine), legs, stubs, n), flush=True)


for _k, (_g, _n, _s) in ROADS.items():
    for _i in range(len(_n)):
        B.STRUCTURES["%s_%d" % (_k, _i) if len(_n) > 1 else _k] = lambda k=_k, i=_i: road(k, i)
