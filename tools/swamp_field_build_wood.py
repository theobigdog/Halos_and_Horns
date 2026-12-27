# The bone pickers' three shacks out of the wood kit (loaded by swamp_field_build.py, which has how it goes): swamp_field_wood.py shack() lays
# every board, post and bone; here they become one mesh a shack, and what one bumps into: the plain blocks its ways were worked out on, each as it
# stood, but for the gables (drawn as whole triangles, so solid as whole triangles) and the stepping stone (six-sided, as it is drawn).
#   python tools/swamp_field_build.py picker_shack_0 picker_shack_1 picker_shack_2       (north, east, west: the looks of one kind)
# Looks only, nothing solid of their own: ribs, lashings, rafters, tie beams, hooks, bones, skulls, mending boards, battens, brackets' arms.
import math

import numpy as np
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components

import swamp_field_build as B
import swamp_field_wood as W
from swamp_field_build import BONE, STONE, WOOD, quat, qmul, turned

KIND = "picker_shack"
LOOKS = "new"
STUFF = {"stone": STONE, "bone": BONE}
GLOW = {"post": 0.5, "stone": 1.0}      # (the posts stand in the lava, so does the stone: their cracks glow, and the posts are sooty; on the rest lies only the lava's light)
GABLES = (25, 26, 27, 28)
STONE_BLOCK = 11


def of_turn(R):
    """a pure turn as x, y, z, w"""
    t = np.array([[1 + R[0, 0] - R[1, 1] - R[2, 2], 1 - R[0, 0] + R[1, 1] - R[2, 2], 1 - R[0, 0] - R[1, 1] + R[2, 2], 1 + R[0, 0] + R[1, 1] + R[2, 2]]])[0]
    q = np.sqrt(np.maximum(t, 0)) / 2
    k = int(q.argmax())
    a, b, c = R[2, 1] - R[1, 2], R[0, 2] - R[2, 0], R[1, 0] - R[0, 1]
    d, e, f = R[1, 0] + R[0, 1], R[0, 2] + R[2, 0], R[2, 1] + R[1, 2]
    v = ([q[0] * q[0] * 4, d, e, a], [d, q[1] * q[1] * 4, f, b], [e, f, q[2] * q[2] * 4, c], [a, b, c, q[3] * q[3] * 4])[k]
    v = np.array(v) / (4 * q[k])
    return v / np.linalg.norm(v)


class Shack(B.Structure):
    cell = 0.045              # (boards two fingers thick: a coarser grid looks right through them)
    margin = 0.5
    even = True

    def __init__(self, look):
        super().__init__("%s_%d" % (KIND, look))
        group = "shack_" + LOOKS[look]
        self.blocks = B.LAYOUT[group]
        (x, _, z), _, (_, yaw, _) = self.blocks[0]
        self.pos, self.yaw = np.array([x, 0.0, z]), yaw
        B.place(group, KIND, self.pos, yaw, look)
        self.ground = self.firm

    def shell(self, plan):
        """the middle of its walls' and its roof's thickness: [a place in it, the way out]"""
        out = [plan.wall(i, o, k) for i, o, k in ((5, (0, 0, 1), 0), (8, (0, 0, -1), 0), (12, (-1, 0, 0), 2), (16, (1, 0, 0), 2))]
        self.planes = [(c, n) for c, _, _, n, _ in out] + [(r[0], r[2]) for r in (plan.roof(0), plan.roof(1))]

    def marked(self, u, w, n, f):
        """wood that looks into the room: whole faces (a board's have corners of their own), on the room's side of the middle of the walls and not looking
        out, and the insides of the boards beyond, which show between those. Those boards' sides show from the room too, as lines, and from outside"""
        if u["colour"][2] != WOOD or u["part"].startswith("post") or not len(f):
            return None
        m = coo_matrix((np.ones(len(f) * 2), (f[:, [0, 1]].reshape(-1), f[:, [1, 2]].reshape(-1))), shape=(len(w), len(w)))
        many, of = connected_components(m, directed=False)
        mean = lambda v: np.stack([np.bincount(of, v[:, k], many) for k in range(3)], 1) / np.bincount(of, minlength=many)[:, None]
        p, d = mean(w), mean(n)
        deep = np.stack([(p - c) @ o for c, o in self.planes], 1)
        k = deep.argmax(1)
        out = (d * np.stack([o for _, o in self.planes])[k]).sum(1)
        inside = (deep.max(1) < 0) & ~((out > 0.5) & (deep.max(1) > -0.09)) | (deep.max(1) < 0.16) & (out < -0.5)
        sides = (np.abs(deep.max(1) - 0.07) < 0.08) & (np.abs(out) <= 0.5)
        yes = np.where(inside, 1, np.where(sides, 2, 0)) * ((p[:, 1] > 0.80) & ((d[:, 1] > -0.5) | (p[:, 1] > 0.9)))
        return yes[of]

    def firm(self, x, z):
        """the ground under it, where that is no lava"""
        a = math.radians(self.yaw)
        y = B.land(self.pos[0] + x * math.cos(a) + z * math.sin(a), self.pos[2] - x * math.sin(a) + z * math.cos(a))
        return np.where(y > B.LAVA + 0.02, y, -9.0)

    def rough(self, i):
        """what one bumps into: a plain block as it stood"""
        at, size, rot = self.blocks[i]
        back = quat(-self.yaw)
        q = qmul(back, quat(rot[1], rot[0], rot[2]))
        at = turned(back, np.array(at) - self.pos)
        self.hull([at + turned(q, np.array([a, b, c]) * np.array(size) / 2) for a in (-1, 1) for b in (-1, 1) for c in (-1, 1)])


def gable(s, plan, i, out):
    """...a whole gable: as wide as the walls, up to the underside of the roof, as thick as the wall"""
    c = plan.b[i][0]
    top = plan.under(0.0, c[2], -0.07)
    xs = np.linspace(-1.9, 1.9, 39)
    ys = np.array([plan.under(x, c[2], -0.07) for x in xs])
    k = int(ys.argmax())
    low = 3.03                                            # (over the door and the gap in the back)
    line = [(-1.9, low), (-1.9, max(ys[0], low + 0.02)), (xs[k], ys[k]), (1.9, max(ys[-1], low + 0.02)), (1.9, low)]
    s.hull([(x, y, c[2] + d) for x, y in line for d in (-0.06, 0.06)])
    return top


def shack(look):
    which = LOOKS[look]
    s = Shack(look)
    plan = W._Shack(which)
    s.shell(plan)
    for part, R, at, scale, tint in W.shack(which):
        kind = part.split("_")[0]
        if part == "stone":                               # (its place: the middle of its top. The block was 0.95 x 0.90, six-sided it is 1.0 across)
            q = of_turn(R)
            u = s.put("wood", "stone", at - turned(q, np.array([0, W.Wood.PARTS["stone"][4] - 0.006, 0])), turn=q, tint=0.5, glow=GLOW["stone"], stuff=STONE)
            c = u["kit"].parts["stone"][0][0]
            wide = float(np.median(np.abs(c[(np.abs(c[:, 2]) < 0.2) & (c[:, 1] > 0.3) & (c[:, 1] < 0.7), 0])))
            r = wide * 2 / math.sqrt(3.0)
            s.hull([at + turned(q, np.array([r * math.cos(math.radians(60 * k + 30)), y, r * math.sin(math.radians(60 * k + 30))])) for k in range(6) for y in (B.FOOT - at[1], 0.0)])
            continue
        s.put("wood", part, at, turn=of_turn(R), scale=scale, tint=tint, glow=GLOW.get(kind, 0.02), stuff=STUFF.get(W.Wood.STUFF.get(part), WOOD))
    for i in range(len(s.blocks)):
        if i not in GABLES and i != STONE_BLOCK:
            s.rough(i)
    for i, out in ((27, 1.0), (25, -1.0)):
        gable(s, plan, i, out)
    s.finish()


for _i in range(3):
    B.STRUCTURES["%s_%d" % (KIND, _i)] = lambda i=_i: shack(i)
