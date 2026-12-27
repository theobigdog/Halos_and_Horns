# The lava tubes (loaded by swamp_field_build.py): each is one sculpt (swamp_field_tube.py) in one mesh, standing as it was made; what one
# bumps into is its own surface, thinned out, both sides of it solid, and blocks inside its piles so nobody ends up in a hollow shell.
import json
import os

import numpy as np

import swamp_field_build as B
from swamp_field_build_bone import ring
from swamp_field_tube import SITES


def tube(group):
    o = SITES[group]
    kind = "lava_" + group
    B.place(group, kind, (o["at"][0], 0, o["at"][1]), o["yaw"])
    s = B.Structure(kind)
    s.far = 0                         # (its picture has all of the shade: nothing else stands in it)

    def lava(w):
        """1 where it stands by the lava, 0 away from it and inside: only there may its cracks glow and the lava's light lie on it"""
        x, z = w[:, 0] + o["at"][0], w[:, 2] + o["at"][1]
        near = np.zeros(len(w))
        for r, much in ((0.35, 1.0), (0.8, 0.8), (1.4, 0.45), (2.0, 0.2)):
            for a in np.arange(12) * np.pi / 6:
                near = np.maximum(near, much * (B.land(x + r * np.cos(a), z + r * np.sin(a)) < B.LAVA - 0.02))
        return np.where((np.abs(w[:, 0]) < 1.3) & (np.abs(w[:, 2]) < 5.1), 0.0, near)
    whole = s.put(group, "all", (0, 0, 0), glow=lava if group == "tube_w" else 0.0)
    with open(os.path.join(B.A.RAW, group + "_solid_thin.bin"), "rb") as fh:
        n = int(np.frombuffer(fh.read(4), "<i4")[0])
        s.faces(np.frombuffer(fh.read(n * 12), "<f4").reshape(-1, 3))
    for h in json.load(open(os.path.join(B.A.RAW, group + ".json")))["hulls"]:
        s.hull(h)
    # the steps up its sides: flat on top, at the very height of the block that stood there, as wide as they are drawn (thinned, their edges sank by a hand)
    seen = s.corners(whole)
    back = B.quat(-o["yaw"])
    for b in B.LAYOUT[group]:
        if abs(b[1][0] - 1.2) < 0.02 and abs(b[1][2] - 1.2) < 0.02:
            mid = B.turned(back, np.array(b[0]) - np.array([o["at"][0], 0, o["at"][1]]))
            top = b[0][1] + b[1][1] / 2
            c = seen[(np.abs(B.turned(B.quat(o["yaw"] - b[2][1]), seen - mid)[:, [0, 2]]) < 0.64).all(1) & (np.abs(seen[:, 1] - top) < 0.12)]
            s.hull(ring(c, top - 0.5, top))
    s.finish()


for _g in SITES:
    B.STRUCTURES["lava_" + _g] = lambda g=_g: tube(g)
