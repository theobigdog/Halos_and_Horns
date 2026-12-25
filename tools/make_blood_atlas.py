# Paints assets/textures/butcher/blood.png: the shapes of the blood in the hellish butcher shop (scripts/butcher_blood.gd draws them).
#   C:\devtools\imagegen\venv\Scripts\python.exe tools\make_blood_atlas.py [sheet.png]     (numpy, scipy, Pillow; a sheet to look at, if named)
# 4 x 2 cells of 512. A cell holds numbers, not colors:
#   R  how far inside the blood's edge (over 0.5) or outside it (under), REACH pixels to either side: a hard, clean edge at any distance
#   G  how thick it lies (0 a smear you see the tile through, 1 a pool)
#   B, A  its surface's slope (0.5 is level): the raised lip round a pool, the ridges a rag or a boot left
# Nothing hangs or runs: these are splashes, pools, wiped and trodden smears, all seen from straight above.
import sys
import numpy as np
from PIL import Image
from scipy import ndimage as nd

N = 1024          # each cell is worked out at this size and halved
OUT = 512
REACH = 26.0      # (pixels of the finished cell)


def noise(rng, fx, fy, octaves=1):
    """Smooth noise, about fx by fy bumps across the cell, 0 to 1."""
    out = np.zeros((N, N))
    amp, total = 1.0, 0.0
    for _ in range(octaves):
        w, h = max(int(round(fx)), 1) + 4, max(int(round(fy)), 1) + 4
        g = rng.random((h, w))
        y = np.linspace(1.0, 1.0 + fy, N)
        x = np.linspace(1.0, 1.0 + fx, N)
        yy, xx = np.meshgrid(y, x, indexing="ij")
        out += amp * nd.map_coordinates(g, [yy, xx], order=3, mode="reflect")
        total += amp
        amp *= 0.5
        fx, fy = fx * 2.0, fy * 2.0
    out /= total
    return np.clip(out, 0.0, 1.0)


V, U = np.meshgrid(np.linspace(1.0, -1.0, N), np.linspace(-1.0, 1.0, N), indexing="ij")     # u to the right, v up, both -1 to 1


def warp(rng, amount, bumps):
    return (U + (noise(rng, bumps, bumps, 2) - 0.5) * amount * 2.0, V + (noise(rng, bumps, bumps, 2) - 0.5) * amount * 2.0)


def blob(u, v, x, y, r):
    """A round lobe's pull: 1 at its edge, more inside."""
    return (r * r) / np.maximum((u - x) ** 2 + (v - y) ** 2, 1e-5)


def lobes(u, v, parts):
    """Lobes that melt together where they touch, as liquid does."""
    f = np.zeros((N, N))
    for x, y, r in parts:
        f += blob(u, v, x, y, r) ** 1.7
    return f > 1.0


def drop(mask, x, y, r, a, long):
    """A drop thrown along angle a: a round head and, the faster it went, a tail that runs out ahead of it."""
    du, dv = U - x, V - y
    s = du * np.cos(a) + dv * np.sin(a)
    t = -du * np.sin(a) + dv * np.cos(a)
    k = np.clip(s / (r * max(long, 1.0)), 0.0, 1.0)
    wide = np.where(s < 0.0, np.sqrt(np.maximum(1.0 - (s / r) ** 2, 0.0)), np.sqrt(np.maximum(1.0 - k ** 2, 0.0)) * (1.0 - k) ** min((long - 1.0) * 0.55, 1.3))
    mask |= np.abs(t) < r * wide


def fling(rng, mask, x, y, a, spread, near, far, count, big, long):
    """Drops thrown one way from (x, y): the farther, the smaller, and each with its tail pointing away."""
    for _ in range(count):
        d = near + (far - near) * rng.random() ** 1.5
        b = a + rng.normal(0.0, spread)
        fall = 1.0 - 0.72 * (d - near) / max(far - near, 1e-4)
        r = big * fall * (0.28 + 0.72 * rng.random() ** 2.2)
        px, py = x + np.cos(b) * d, y + np.sin(b) * d
        if max(abs(px), abs(py)) + r * long > 0.94:
            continue
        drop(mask, px, py, r, b, 1.0 + (long - 1.0) * rng.random() * (0.4 + 0.6 * (d - near) / max(far - near, 1e-4)))
        if rng.random() < 0.3:      # (a fleck beside it)
            drop(mask, px + rng.normal(0, r * 2.2), py + rng.normal(0, r * 2.2), r * 0.26, b, 1.2)


def edge(mask):
    """Pixels to the edge, inside over 0, softened so the edge is not a staircase."""
    m = nd.gaussian_filter(mask.astype(float), 1.6) > 0.5
    d = nd.distance_transform_edt(m) - nd.distance_transform_edt(~m)
    return nd.gaussian_filter(d - np.sign(d) * 0.5, 1.2)


def depth(d, full):
    """How thick a pool lies: it climbs from the rim and levels off `full` pixels in."""
    return 1.0 - np.exp(-np.maximum(d, 0.0) / full)


def slope(h, k):
    gy, gx = np.gradient(nd.gaussian_filter(h, 2.0))
    return np.clip(-gx * k, -1.0, 1.0), np.clip(gy * k, -1.0, 1.0)       # (v runs up)


def lip(d, wide):
    """A pool's rounded edge, `wide` pixels from the rim to the level."""
    t = np.clip(d / wide, 0.0, 1.0)
    return np.sqrt(np.maximum(1.0 - (1.0 - t) ** 2, 0.0))


def pack(d, thick, h, k):
    nx, ny = slope(h, k)
    out = np.stack([0.5 + 0.5 * np.clip(d / (REACH * N / OUT), -1.0, 1.0), np.clip(thick, 0.0, 1.0), 0.5 + 0.5 * nx, 0.5 + 0.5 * ny], axis=-1)
    f = N // OUT
    return out.reshape(OUT, f, OUT, f, 4).mean(axis=(1, 3))


def pool(seed, parts, throw, wob=0.05):
    """A pool of round lobes and the drops flung out of it one way."""
    rng = np.random.default_rng(seed)
    u, v = warp(rng, wob, 5)
    u2, v2 = warp(rng, 0.014, 22)
    m = lobes(u + u2 - U, v + v2 - V, parts)
    for t in throw:
        fling(rng, m, *t)
    d = edge(m)
    t = depth(d, 44.0) * (0.8 + 0.32 * noise(rng, 4, 4, 2))
    h = lip(d, 30.0) * 11.0 + noise(rng, 5, 5, 2) * 7.0 * depth(d, 60.0)
    return d, t, h, rng


def spill(seed, r, tongues, at=(-0.2, 0.0)):
    """Lobes for a pool about r across: a broad middle and round tongues where it crept, no two the same: [angle, how far out, size]."""
    rng = np.random.default_rng(seed)
    out = [(at[0], at[1], r * 0.74), (at[0] + r * 0.34, at[1] + r * 0.12, r * 0.52), (at[0] - r * 0.3, at[1] - r * 0.2, r * 0.5)]
    for a, far, size in tongues:
        out.append((at[0] + np.cos(a) * r * far, at[1] + np.sin(a) * r * far, r * size))
        out.append((at[0] + np.cos(a + 0.12) * r * far * 0.72, at[1] + np.sin(a + 0.12) * r * far * 0.72, r * size * 1.15))
    for i in range(15):                                            # (the small unevenness of its rim)
        a = i / 15.0 * 2.0 * np.pi + rng.normal(0.0, 0.16)
        out.append((at[0] + np.cos(a) * r * 0.93, at[1] + np.sin(a) * r * 0.9, r * (0.05 + 0.09 * rng.random())))
    return out


def cell_pool():
    d, t, h, _ = pool(11, spill(5, 0.36, [(0.35, 1.0, 0.3), (2.5, 0.95, 0.24), (4.35, 1.02, 0.2), (3.5, 1.0, 0.15), (1.35, 0.92, 0.17)]),
                      [(0.05, 0.02, 0.2, 0.3, 0.33, 0.95, 34, 0.05, 2.8), (0.0, 0.02, 0.15, 0.5, 0.3, 0.5, 14, 0.026, 1.7), (-0.2, 0.0, 2.8, 0.9, 0.44, 0.62, 7, 0.024, 1.3)], 0.035)
    return pack(d, t, h, 0.62)


def cell_pool_b():
    d, t, h, _ = pool(29, spill(8, 0.32, [(5.9, 1.12, 0.34), (2.2, 0.86, 0.36), (3.7, 1.12, 0.15), (4.6, 0.8, 0.3), (0.7, 0.84, 0.3)], (-0.2, 0.05)),
                      [(0.0, -0.02, -0.3, 0.34, 0.33, 0.93, 28, 0.046, 3.2), (0.0, 0.0, -0.2, 0.6, 0.28, 0.46, 12, 0.024, 1.8), (-0.1, 0.05, 2.2, 0.7, 0.42, 0.66, 8, 0.026, 1.5)], 0.035)
    return pack(d, t, h, 0.62)


def streaks(rng, across, along, lean=0.0):
    """What a bristle, a cloth or a sole leaves: fine lines along u, no two alike."""
    base = noise(rng, along, across, 2) * 0.62 + noise(rng, along * 1.8, across * 2.7, 1) * 0.38
    if lean:
        yy, xx = np.meshgrid(np.arange(N), np.arange(N), indexing="ij")
        base = nd.map_coordinates(base, [np.clip(yy + (xx - N / 2) * lean, 0, N - 1), xx], order=1)
    lo, hi = np.percentile(base, [2, 98])
    return np.clip((base - lo) / (hi - lo), 0.0, 1.0)


def cell_drag():
    """A pool something was dragged out of: it thins into lines and stops."""
    rng = np.random.default_rng(47)
    u, v = warp(rng, 0.045, 5)
    m = lobes(u, v, spill(12, 0.24, [(2.7, 1.08, 0.22), (4.1, 0.9, 0.34), (1.3, 0.86, 0.32), (0.0, 0.7, 0.4)], (-0.56, 0.0)))
    bend = 0.1 * np.sin((U + 0.6) * 1.5)
    s = streaks(rng, 26, 2.2)
    s = nd.map_coordinates(s, [np.clip(np.arange(N)[:, None] + bend * N * 0.5, 0, N - 1), np.broadcast_to(np.arange(N)[None, :], (N, N))], order=1)
    along = np.clip((U + 0.55) / 1.42, 0.0, 1.0)
    half = 0.2 * (1.0 - 0.25 * along) + 0.022 * (noise(rng, 7, 3, 2) - 0.5)
    off = np.abs(v - 0.0 + bend) / half
    ends = 0.62 + 0.34 * noise(rng, 1.0, 14, 2)                    # (each line gives out in its own place)
    body = (off < 1.0) & (U > -0.55) & (s > 0.08 + 0.9 * np.clip(along / ends, 0.0, 1.5) ** 1.6 - 0.16 * (off > 0.8)) & (along < 0.97)
    for _ in range(9):
        a = rng.normal(0.0, 0.5)
        drop(m, -0.45 + rng.random() * 0.5, rng.choice([-1, 1]) * (0.27 + rng.random() * 0.16), 0.008 + 0.02 * rng.random() ** 2, a, 1.8)
    pd = edge(m)
    body = nd.binary_opening(body, iterations=1)
    d = edge(m | body)
    film = (0.1 + 0.42 * s * (1.0 - 0.75 * along) + 0.2 * np.clip((off - 0.72) / 0.28, 0, 1) * (1.0 - along)) * np.clip(d / 5.0, 0.0, 1.0)
    into = np.clip(pd / 40.0 + 0.25, 0.0, 1.0)
    t = np.maximum(depth(pd, 40.0) * 0.95, film * (1.0 - into) + 0.7 * into * (pd > -10))
    h = lip(pd, 30.0) * 11.0 + s * 5.0 * (1.0 - into) * (d > 0) + lip(d, 9.0) * 2.0
    return pack(d, t, h, 0.62)


def cell_trodden():
    """A splash somebody stepped in, and the half print of the boot beside it."""
    d0, t0, h0, rng = pool(83, spill(31, 0.25, [(2.3, 1.0, 0.36), (0.5, 0.82, 0.34), (4.4, 1.1, 0.2), (5.3, 0.86, 0.3)], (-0.45, 0.02)),
                           [(-0.4, 0.05, 1.9, 0.8, 0.36, 0.62, 9, 0.034, 1.8)])
    a = -0.22                                                      # (which way the boot went)
    c, s = np.cos(a), np.sin(a)
    x = (U - 0.3) * c + (V + 0.02) * s
    y = -(U - 0.3) * s + (V + 0.02) * c
    x = x + 0.012 * (noise(rng, 8, 8, 2) - 0.5)
    y = y + 0.012 * (noise(rng, 8, 8, 2) - 0.5)
    wide = 0.15 + 0.035 * np.cos((x - 0.2) * 5.0)                   # (the ball of the foot, the waist behind it)
    sole = (np.abs(y) < wide) & (x > -0.12) & (((x - 0.2) / 0.27) ** 2 + (y / 0.2) ** 2 < 1.0)
    heel = (np.abs(y) < 0.125) & (((x + 0.36) / 0.115) ** 4 + (y / 0.125) ** 4 < 1.0) & (x < -0.27)
    bars = np.abs(((x * 11.0 + np.abs(y) * 5.0) % 1.0) - 0.5) < 0.31  # (chevrons across the tread)
    rim = (np.abs(y) > wide - 0.03) | (((x - 0.2) / 0.27) ** 2 + (y / 0.2) ** 2 > 0.8)
    heelbars = np.abs(((x * 13.0) % 1.0) - 0.5) < 0.33
    print_ = (sole & (bars | rim)) | (heel & heelbars)
    worn = noise(rng, 13, 13, 3) - 0.22 * np.clip(x + 0.4, 0.0, 1.0)   # (the toe hardly touched)
    print_ &= worn > 0.31
    pd = edge(print_)
    d = np.maximum(d0, pd)
    tp = np.clip(0.16 + 0.42 * noise(rng, 14, 14, 2) - 0.1 * (pd > 14), 0.1, 0.6) * np.clip(pd / 4.0, 0.0, 1.0)
    t = np.maximum(t0, tp)
    h = h0 + lip(pd, 8.0) * 2.6 + noise(rng, 40, 40, 2) * 2.0 * (pd > 0)
    return pack(d, t, h, 0.62)


def cell_burst():
    """Struck out at a wall: a ragged middle, short thick points all round it, fine drops thrown up and to the right."""
    rng = np.random.default_rng(131)
    u, v = warp(rng, 0.05, 7)
    m = lobes(u, v, spill(23, 0.22, [(0.7, 0.95, 0.34), (3.4, 0.9, 0.3), (5.0, 0.92, 0.24)], (-0.12, -0.1)))
    for i in range(30):
        a = 0.75 + rng.normal(0.0, 1.15)
        toward = 0.5 + 0.5 * np.cos(a - 0.75)
        r0 = 0.14 + 0.07 * rng.random()
        drop(m, -0.12 + np.cos(a) * r0, -0.1 + np.sin(a) * r0, 0.022 + 0.034 * rng.random(), a, 1.4 + (0.5 + 3.6 * toward ** 3) * rng.random())
    fling(rng, m, -0.1, -0.08, 0.75, 0.34, 0.3, 1.14, 60, 0.034, 3.2)
    fling(rng, m, -0.1, -0.08, 0.75, 0.8, 0.27, 0.5, 30, 0.022, 2.4)
    fling(rng, m, -0.1, -0.08, 0.75, 2.6, 0.3, 0.55, 18, 0.016, 1.6)
    d = edge(m)
    t = depth(d, 36.0) * (0.62 + 0.45 * noise(rng, 6, 6, 2))
    h = lip(d, 24.0) * 9.0 + noise(rng, 7, 7, 2) * 6.0 * depth(d, 50.0)
    return pack(d, t, h, 0.62)


def cell_wipe():
    """On a blade: a wet film along its edge (the foot of the cell) with an uneven, rounded upper side, fine slanting lines in it, flecks over it."""
    rng = np.random.default_rng(173)
    s = streaks(rng, 3.0, 44.0, 0.0)
    s = nd.rotate(np.pad(s, N // 2, mode="reflect"), 24.0, reshape=False, order=1)[N // 2:-(N // 2), N // 2:-(N // 2)]
    high = -0.34 + 0.5 * (noise(rng, 7, 1.0, 3) - 0.5) - 0.3 * np.clip(np.abs(U + 0.1) - 0.3, 0.0, 1.0) ** 1.4
    m = (V < high) & (V > -0.86) & (np.abs(U) < 0.9 + 0.08 * (noise(rng, 1, 6, 2) - 0.5))
    m = nd.gaussian_filter(m.astype(float), 16.0) > 0.5
    holes = noise(rng, 7, 5, 2) + 0.16 * (s - 0.5) < 0.24 + 0.1 * np.clip((V + 0.5) * 2.0, 0.0, 1.0)
    m &= ~(nd.gaussian_filter(holes.astype(float), 5.0) > 0.5)
    for _ in range(26):
        q = rng.random() ** 1.5
        drop(m, rng.uniform(-0.82, 0.82), -0.05 + 0.85 * q, (0.012 + 0.04 * rng.random() ** 2.4) * (1.1 - 0.5 * q), 1.1 + rng.normal(0, 0.3), 1.0 + 1.4 * rng.random())
    d = edge(m)
    bead = np.exp(-((V + 0.8) / 0.1) ** 2)
    rim = np.exp(-((d - 9.0) / 8.0) ** 2)
    t = np.clip(0.2 + 0.26 * s + 0.24 * rim + 0.5 * bead + 0.2 * (noise(rng, 6, 6, 2) - 0.5), 0.0, 1.0) * np.clip(d / 6.0, 0.0, 1.0)
    h = lip(d, 13.0) * 4.2 + s * 2.2 + bead * 6.0
    return pack(d, t, h, 0.62)


def cell_empty():
    """The old handprint's place, left bare (a cell's place is a number in butcher_blood.gd): the prints are make_blood_print.py's."""
    return np.dstack([np.zeros((OUT, OUT)), np.zeros((OUT, OUT)), np.full((OUT, OUT), 128.0 / 255.0), np.full((OUT, OUT), 128.0 / 255.0)])


def cell_drops():
    """Sixteen drops, four by four: round where they fell straight, a crown of points or a tail where they didn't."""
    rng = np.random.default_rng(257)
    m = np.zeros((N, N), bool)
    for j in range(4):
        for i in range(4):
            x, y = -0.75 + 0.5 * i, 0.75 - 0.5 * j
            r = 0.115 + 0.02 * rng.random()
            row = j
            if row == 0:                                          # round, its rim a little scalloped
                a = np.arctan2(V - y, U - x)
                rr = r * (1.0 + 0.05 * np.sin(a * (7 + i) + i) + 0.04 * np.sin(a * 3 + i * 2.0))
                m |= np.hypot(U - x, V - y) < rr
            elif row == 1:                                        # a crown of short points
                drop(m, x, y, r * 0.8, 0.0, 1.0)
                for q in range(11):
                    b = q / 11.0 * 2 * np.pi + rng.normal(0, 0.15)
                    drop(m, x + np.cos(b) * r * 0.6, y + np.sin(b) * r * 0.6, r * 0.27, b, 1.5 + 1.5 * rng.random())
                for _ in range(3):
                    b = rng.random() * 6.28
                    drop(m, x + np.cos(b) * r * 1.6, y + np.sin(b) * r * 1.6, r * (0.06 + 0.08 * rng.random()), b, 1.4)
            elif row == 2:                                        # thrown along u: longer, a fleck ahead
                drop(m, x - 0.06, y, r * 0.7, 0.0, 1.5 + 0.35 * i)
                drop(m, x + 0.14, y + rng.normal(0, 0.012), r * 0.16, 0.0, 1.8)
            else:                                                 # two that ran into one
                drop(m, x - 0.03, y - 0.02, r * 0.75, 0.0, 1.0)
                q = rng.choice([-1, 1])
                drop(m, x + 0.035, y + 0.018 * q, r * 0.5, 0.0, 1.0)
                drop(m, x + 0.075, y + 0.05 * q, r * 0.46, 0.0, 1.0)
                drop(m, x - 0.15, y + 0.08, r * 0.1, 0.0, 1.0)
    d = edge(m)
    t = depth(d, 26.0) * (0.72 + 0.3 * noise(rng, 14, 14, 2))
    h = lip(d, 22.0) * 8.5 + noise(rng, 16, 16, 2) * 2.5
    return pack(d, t, h, 0.62)


# (butcher_blood.gd's CELLS are in this order, four to a row)
CELLS = [cell_pool, cell_pool_b, cell_drag, cell_trodden, cell_burst, cell_wipe, cell_empty, cell_drops]


def look(sheet):
    """Roughly as the shader draws it, on pale tile, to judge the shapes by."""
    d = (sheet[..., 0] - 0.5) * 2.0 * REACH
    a = np.clip(d + 0.5, 0.0, 1.0)
    t = sheet[..., 1]
    n = np.dstack([sheet[..., 2] * 2 - 1, sheet[..., 3] * 2 - 1])
    nz = np.sqrt(np.maximum(1.0 - (n ** 2).sum(-1), 0.05))
    col = np.where(t[..., None] < 0.5, np.array([150, 18, 12]) + (np.array([88, 4, 6]) - np.array([150, 18, 12])) * (t[..., None] * 2),
                   np.array([88, 4, 6]) + (np.array([38, 0, 3]) - np.array([88, 4, 6])) * (t[..., None] * 2 - 1))
    l = np.array([-0.45, 0.6, 0.66])
    hl = np.clip(n[..., 0] * l[0] + n[..., 1] * l[1] + nz * l[2], 0, 1)
    spec = np.clip(n[..., 0] * -0.3 + n[..., 1] * 0.38 + nz * 0.875, 0, 1) ** 90
    col = col * (0.5 + 0.6 * hl[..., None]) + 190 * spec[..., None]
    al = (a * np.clip(0.55 + t * 1.2, 0, 1))[..., None]
    return np.clip(np.array([214, 206, 192]) * (1 - al) + col * al, 0, 255).astype(np.uint8)


if __name__ == "__main__":
    cells = [c() for c in CELLS]
    sheet = np.vstack([np.hstack(cells[:4]), np.hstack(cells[4:])])
    Image.fromarray((sheet * 255.0 + 0.5).astype(np.uint8), "RGBA").save("assets/textures/butcher/blood.png", optimize=True)
    if len(sys.argv) > 1:
        Image.fromarray(look(sheet)).save(sys.argv[1])
