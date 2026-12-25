# Paints assets/textures/butcher/print.png: the bloody handprint of the hellish butcher shop (scripts/butcher_blood.gd draws it).
#   C:\devtools\imagegen\venv\Scripts\python.exe tools\make_blood_print.py [--style=chosen|firm|slip|worn] [--out=x.png] [--look=sheet.png]
# (numpy, scipy, Pillow.) Built the way a real print comes about, not drawn as a shape:
#   1. a right hand's skin as a relief in millimeters: finger pads, the mounds under the fingers, the ball of the thumb, the outer
#      heel, the hollow between them, flexion creases, and papillary ridges (grown by filtering noise along a flow, as real ones
#      branch and end);
#   2. pressed against a flat wall, unevenly: only what reaches the wall touches it;
#   3. blood: thinned where the skin pressed hardest, squeezed to a rim round every pad, starved in patches down to the ridges, torn
#      into little branches where the skin lifted off, dragged a little where the hand slid.
# Channels:  R how thick the blood lies   G how hard the skin pressed there (how far down into a rough wall the blood got)
#            B how much of it is a wiped, thin film   A unused (1)
import sys
import numpy as np
from PIL import Image
from scipy import ndimage as nd
from scipy.spatial import cKDTree

N = 2048                     # worked out at this size, halved at the end
SPAN = 216.0                 # millimeters across the picture...
MID = (-13.0, 37.0)          # ...and its middle, from the middle of the palm (butcher_blood.gd: PRINT_HALF, PRINT_MID)
PX = SPAN / N
RIDGE = 1.05                 # millimeters from ridge to ridge (a real hand's are half that: too fine for any screen here)

STYLES = {
    #        load: how much blood was on the hand   uneven: how much that differs over it   slip: mm the hand slid, and which way
    "firm": dict(seed=11, load=0.66, uneven=0.55, push=0.0, tilt=(0.0, 0.0), slip=0.0, way=(1.0, 0.0), starve=0.30),
    "chosen": dict(seed=11, load=0.80, uneven=0.60, push=0.20, tilt=(-0.002, 0.0015), slip=13.0, way=(0.88, -0.47), starve=0.12),
    "slip": dict(seed=23, load=0.62, uneven=0.75, push=-0.15, tilt=(-0.010, 0.004), slip=22.0, way=(0.93, -0.36), starve=0.40),
    "worn": dict(seed=37, load=0.46, uneven=0.95, push=-0.35, tilt=(0.006, 0.006), slip=9.0, way=(0.8, -0.6), starve=0.62),
}

X, Y = np.meshgrid(MID[0] + (np.arange(N) + 0.5) * PX - SPAN / 2, MID[1] - (np.arange(N) + 0.5) * PX + SPAN / 2)


def noise(rng, size, octaves=2, stretch=(1.0, 1.0), turn=0.0):
    """Smooth noise with bumps `size` millimeters across, about -1 to 1."""
    c, s = np.cos(turn), np.sin(turn)
    out, amp, total = np.zeros((N, N)), 1.0, 0.0
    for _ in range(octaves):
        g = rng.normal(0.0, 1.0, (int(SPAN * 1.6 / size / stretch[1]) + 8, int(SPAN * 1.6 / size / stretch[0]) + 8))
        u = ((X - MID[0]) * c + (Y - MID[1]) * s) / (size * stretch[0]) + g.shape[1] / 2
        v = (-(X - MID[0]) * s + (Y - MID[1]) * c) / (size * stretch[1]) + g.shape[0] / 2
        out += amp * nd.map_coordinates(g, [v, u], order=2, mode="wrap")
        total += amp
        amp *= 0.5
        size *= 0.5
    return out / total / 0.75


def ramp(a, b, x):
    t = np.clip((x - a) / (b - a), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def smax(a, b, k):
    h = np.clip(0.5 + 0.5 * (a - b) / k, 0.0, 1.0)
    return b + (a - b) * h + k * h * (1.0 - h)


def mound(x, y, rx, ry, turn, top, flat=2.2):
    """A cushion of flesh: `top` at its middle, 0 at its edge, falling away beyond it."""
    c, s = np.cos(np.radians(turn)), np.sin(np.radians(turn))
    u, v = ((X - x) * c + (Y - y) * s) / rx, (-(X - x) * s + (Y - y) * c) / ry
    r = np.hypot(u, v)
    return top * (1.0 - r ** flat) if flat else top * (1.0 - r)


def curve(points, step=0.25):
    """A smooth line through the points."""
    p = np.array(points, float)
    t = np.linspace(0.0, 1.0, len(p))
    q = np.linspace(0.0, 1.0, 400)
    from scipy.interpolate import CubicSpline
    f = CubicSpline(t, p) if len(p) > 2 else None
    return f(q) if f is not None else p[0] + (p[1] - p[0]) * q[:, None]


def crease(rng, points, wide, deep, ends=0.12):
    """A fold in the skin: how deep it is everywhere (millimeters): narrow, wandering, its width uneven, running out at its ends."""
    c = curve(points)
    n = len(c)
    wob = nd.gaussian_filter1d(rng.normal(0, 1, (n, 2)), 9, axis=0) * 1.6 + nd.gaussian_filter1d(rng.normal(0, 1, (n, 2)), 30, axis=0) * 2.0
    c = c + wob * 0.55
    along = np.linspace(0, 1, n)
    w = wide * (1.0 + 1.6 * nd.gaussian_filter1d(rng.normal(0, 1, n), 14)) * ramp(0, ends, along) * ramp(0, ends, 1 - along)
    w = np.maximum(w, 0.05)
    lo, hi = c.min(0) - 6, c.max(0) + 6
    m = (X > lo[0]) & (X < hi[0]) & (Y > lo[1]) & (Y < hi[1])
    out = np.zeros((N, N))
    if not m.any():
        return out
    d, i = cKDTree(c).query(np.stack([X[m], Y[m]], 1), distance_upper_bound=8.0)
    i = np.minimum(i, n - 1)
    out[m] = deep * np.exp(-np.minimum(d / w[i], 6.0) ** 2) * np.minimum(w[i] / wide, 1.0)
    return out


# The fingers: root (on the palm's edge), lean from upright in degrees (minus: toward the thumb), bend along it, the three lengths, the
# half width of its print at root and tip, how high its flesh stands against the palm's.
FINGERS = [
    ((-28.5, 44.0), -13.0, 5.0, (25.0, 21.5, 24.0), 7.9, 7.6, 0.15),      # index
    ((-8.0, 49.0), -2.5, -3.0, (28.0, 25.0, 25.5), 8.2, 7.9, 0.25),       # middle
    ((13.0, 46.0), 8.5, -5.0, (25.5, 23.5, 25.0), 7.7, 7.5, 0.0),         # ring
    ((31.5, 35.5), 24.0, -8.0, (20.0, 17.0, 21.5), 6.6, 6.3, -0.1),       # little
]
THUMB = ((-45.0, 1.0), -43.0, 13.0, (28.0, 31.0), 8.6, 9.4, 0.0)


def finger_frame(f):
    """Along the finger (mm from its root) and across it."""
    (rx, ry), lean, bend, lens, *_ = f
    total = sum(lens)
    a0 = np.radians(lean)
    dx, dy = X - rx, Y - ry
    s = dx * np.sin(a0) + dy * np.cos(a0)
    t = dx * np.cos(a0) - dy * np.sin(a0)
    k = np.radians(bend) / total
    t = t - 0.5 * k * np.clip(s, 0, total) ** 2 - k * total * np.maximum(s - total, 0)
    return s, t, total


def hand(rng, st):
    """The skin's height toward the wall (mm; over 0 it touches), its creases, and the flow and region the ridges follow."""
    warp = (noise(rng, 26, 2) * 1.0, noise(rng, 26, 2) * 1.0)
    global X, Y
    X0, Y0 = X, Y
    X, Y = X + warp[0], Y + warp[1]
    z = np.full((N, N), -9.0)
    flow = np.full((N, N), np.nan)
    # the palm: its cushions, and the low middle they stand round
    pads = [
        mound(-25.5, 30.0, 13.5, 11.0, -14, 1.35), mound(-7.5, 34.0, 12.0, 10.5, 0, 1.45), mound(11.5, 31.5, 12.0, 10.5, 8, 1.35),
        mound(28.5, 21.0, 11.5, 13.0, 25, 1.25),
        mound(27.5, -14.0, 15.0, 31.0, 8, 1.55, 2.6), mound(21.0, -39.0, 17.0, 15.0, 10, 1.3),                    # the outer heel
        mound(-23.0, -15.0, 18.5, 31.0, 24, 1.9, 2.6), mound(-10.0, -40.0, 15.0, 14.0, -12, 1.2),                 # the ball of the thumb
    ]
    palm = pads[0]
    for p in pads[1:]:
        palm = smax(palm, p, 0.9)
    palm = smax(palm, mound(1.0, 2.0, 33.0, 40.0, 6, 1.0, 3.0) - 0.92, 0.5)                                               # (the hollow: hardly touching)
    z = smax(z, palm, 0.2)
    folds = np.zeros((N, N))

    def fold(p, w, d, ends=0.12):
        nonlocal folds
        folds = np.maximum(folds, crease(rng, p, w, d, ends))

    # the main lines of a palm (heart, head, life), the lesser ones, and the short fine ones
    fold([(43, 9), (28, 11), (10, 17), (-6, 25), (-14.5, 37)], 0.95, 2.6)
    fold([(-41, 17), (-24, 14), (-4, 5), (14, -4), (30, -17)], 0.90, 2.5)
    fold([(-41, 16), (-27, 12), (-13, -2), (-5.5, -22), (-7, -40), (-11, -54)], 1.0, 2.8)
    fold([(3, -46), (5, -26), (6, -6), (7, 14)], 0.55, 1.4, 0.3)
    fold([(20, -46), (16, -28), (17, -10)], 0.45, 1.1, 0.3)
    fold([(-33, 24), (-20, 21), (-6, 14)], 0.4, 1.0, 0.3)
    fold([(44, 1), (34, 0), (24, -4)], 0.42, 1.0, 0.3)
    fold([(-17, 42), (-17.5, 33), (-15, 24)], 0.45, 1.2, 0.3)
    fold([(3, 45), (2.5, 35), (4, 25)], 0.45, 1.2, 0.3)
    fold([(21, 40), (20, 31), (18, 22)], 0.42, 1.1, 0.3)
    for _ in range(120):
        x, y = rng.uniform(-44, 42), rng.uniform(-52, 40)
        a = np.radians(rng.normal(60 if x < -8 and y < 12 else (15 if y < 8 else 82), 24))
        l = rng.uniform(5, 17)
        b = rng.normal(0, 1.6)
        fold([(x, y), (x + np.cos(a) * l / 2 - np.sin(a) * b, y + np.sin(a) * l / 2 + np.cos(a) * b), (x + np.cos(a) * l, y + np.sin(a) * l)],
             rng.uniform(0.2, 0.42), rng.uniform(0.7, 1.9), 0.35)
    # the ridges run across the palm in long bows: round the ball of the thumb, down and out over the heel
    flow = np.arctan2(Y - 60.0, X + 62.0) + np.pi / 2
    flow = np.where(Y < 14, flow * 0.75 + 0.25 * np.radians(-35), flow)
    flow = nd.gaussian_filter(flow, 60)

    for i, f in enumerate(FINGERS + [THUMB]):
        (rx, ry), lean, bend, lens, w0, w1, stand = f
        s, t, total = finger_frame(f)
        thumb = i == 4
        tip = lens[-1]
        joints = np.cumsum(lens)[:-1]
        # each joint's cushion; the fingertip's is the fullest, round at its end
        half = w0 + (w1 - w0) * np.clip(s / total, 0, 1)
        f_z = np.full((N, N), -9.0)
        start = 0.0
        for j, l in enumerate(lens):
            last = j == len(lens) - 1
            mid = start + l * (0.50 if last else 0.52)
            r = l * (0.55 if last else 0.56)
            c = np.hypot(t / (half * (1.0 if last else 0.93)), 0.0)
            e = np.abs(s - mid) / r
            top = (1.75 if last else ([1.0, 1.25][j] if not thumb else 0.95)) + stand
            cushion = top * (1.0 - (c ** 2.3 + e ** (2.4 if last else 3.0)))
            f_z = np.maximum(f_z, cushion) if j == 0 else smax(f_z, cushion, 0.25)
            start += l
        z = np.maximum(z, f_z)
        ca, sa = np.cos(np.radians(lean + bend * 0.5)), np.sin(np.radians(lean + bend * 0.5))

        def at(sv, tv):
            bow = 0.5 * np.radians(bend) / total * sv * sv
            a = np.radians(lean)
            q = tv + bow
            return (rx + sv * np.sin(a) + q * np.cos(a), ry + sv * np.cos(a) - q * np.sin(a))

        # the folds: two at the root and the middle joint, one at the last; faint ones between
        for j, l in enumerate(joints):
            for off, k in ([(-0.9, 1.0), (1.3, 0.75)] if j == 0 and not thumb else [(0.0, 1.0)]):
                bowed = rng.uniform(-0.6, 0.6)
                fold([at(l + off + 0.5, -w0 - 1.5), at(l + off + bowed, 0), at(l + off + 0.5, w0 + 1.5)], 0.62 * (0.8 + 0.2 * k), 2.4 * k, 0.02)
        for _ in range(14):
            sv, tv = rng.uniform(3, joints[-1]), rng.uniform(-w0 * 0.6, w0 * 0.6)
            l = rng.uniform(4, 10)
            fold([at(sv, tv), at(sv + l / 2, tv + rng.normal(0, 0.8)), at(sv + l, tv + rng.normal(0, 1.2))], rng.uniform(0.18, 0.34), rng.uniform(0.7, 1.7), 0.35)
        # the ridges: across the finger, and on the tip a whorl or a loop
        inside = (s > -4) & (s < total + 6) & (np.abs(t) < half + 4)
        a = -np.radians(lean + bend * np.clip(s / total, 0, 1))
        across = a + 0.10 * np.sin(s * 0.3) - 0.05 * t / half
        cs = total - tip * 0.52
        ct = [1.2, -0.6, 0.9, -1.0, 0.7][i]
        # (a print's own geometry: every core turns the lines half round, every delta turns them back; one of each a loop, two a whorl)
        side = [1.0, 1.0, -1.0, -1.0, 1.0][i]
        if i in (0, 2, 3):
            cores, deltas = [(ct, cs)], [(ct + side * 6.0, cs - 8.5)]
        else:
            cores, deltas = [(ct + 0.5, cs + 1.6), (ct - 0.6, cs - 1.7)], [(ct + 7.5, cs - 8.0), (ct - 7.0, cs - 9.0)]
        local = np.zeros((N, N))
        for (cx, cy), (ex, ey) in zip(cores, deltas):
            local += 0.5 * (np.arctan2(s - cy, t - cx) - np.arctan2(s - ey, t - ex))
        lower = ramp(cs - 14.0, cs - 9.0, s)
        local = 0.5 * np.arctan2(lower * np.sin(2 * local), (1 - lower) + lower * np.cos(2 * local))
        flow = np.where(inside, a + np.where(s > cs - 14, local, across - a), flow)
    flow = flow + 0.16 * noise(rng, 13, 2)
    X, Y = X0, Y0
    return z, folds, flow


def ridges(rng, flow):
    """Papillary ridges, -1 to 1: noise filtered again and again along the flow, which leaves lines that fork and end."""
    M = N
    f = np.fft.fftfreq(M, PX)
    fx, fy = np.meshgrid(f, f)
    r, ang = np.hypot(fx, fy), np.arctan2(-fy, fx)
    img = rng.normal(0, 1, (M, M))
    K = 16
    which = (flow / np.pi * K) % K
    for step in range(6):
        F = np.fft.fft2(img)
        out = np.zeros((M, M))
        for k in range(K):
            w = np.abs((which - k + K / 2) % K - K / 2)
            w = np.clip(1.0 - w, 0, 1)
            if w.max() <= 0:
                continue
            normal = np.pi * k / K + np.pi / 2
            da = (ang - normal + np.pi / 2) % np.pi - np.pi / 2
            H = np.exp(-((r - 1 / RIDGE) / (0.20 / RIDGE)) ** 2 - (da / 0.24) ** 2)
            out += w * np.real(np.fft.ifft2(F * H))
        out /= out.std() + 1e-9
        img = np.tanh(out * 1.6)
    return img


def print_of(style):
    st = STYLES[style]
    rng = np.random.default_rng(st["seed"])
    z, folds, flow = hand(rng, st)
    rid = ridges(rng, flow)
    push = st["push"] + noise(rng, 34, 2) * 0.32 + (X - MID[0]) * st["tilt"][0] + (Y - MID[1]) * st["tilt"][1]
    grain = noise(rng, 2.2, 3)
    ragged = noise(rng, 4.5, 3)
    skin = z + push * 1.0 - folds + grain * 0.12 + ragged * 0.16
    touch = ramp(-0.06, 0.16, skin)                                 # what met the wall
    hard = np.clip(skin / 1.7, 0, 1)
    # how far inside the edge of a patch of contact: the rim
    ins = nd.distance_transform_edt(skin > 0.05) * PX
    rim = np.exp(-((ins - 0.55) / 0.55) ** 2) * (0.10 + 0.90 * ramp(-0.5, 0.9, noise(rng, 9, 2)))
    load = st["load"] * (1.0 + st["uneven"] * noise(rng, 19, 3) * 0.8)
    # torn into little branches as the skin lifted off: fine, stretched, toward the middle of each patch
    gy, gx = np.gradient(nd.gaussian_filter(np.maximum(skin, 0), 14))
    away = np.arctan2(gy, gx)
    b1 = [noise(rng, 1.5, 2, (4.5, 1.0), t) for t in np.linspace(0, np.pi, 8, endpoint=False)]
    w = [np.clip(np.cos(away * -1 - t), -1, 1) ** 8 for t in np.linspace(0, np.pi, 8, endpoint=False)]
    branch = sum(a * b for a, b in zip(b1, w)) / (sum(w) + 1e-6)
    film = load * (0.78 - 0.34 * hard) + 0.16 * branch + 0.10 * grain
    # the ridges carry the blood; the valleys between them fill only where there was plenty
    flood = ramp(0.25, 0.56, film + 0.13 * noise(rng, 7, 2))
    film = film * (1.0 + (0.72 * rid - 0.14) * (1.0 - 0.88 * flood))
    # starved patches: down to the tops of the ridges, then nothing
    dry = ramp(0.15, 1.05, noise(rng, 15, 3) * 0.9 + st["starve"] + 0.25 * hard)
    film -= dry * (0.13 + 0.24 * (0.5 - 0.5 * rid)) + dry * 0.12 * np.maximum(-grain, 0)
    film += rim * (0.27 + 0.40 * load) * (1 - 0.45 * dry)
    # clots: a few thick spots, by a pad's lower edge mostly
    clot = ramp(1.0, 1.6, noise(rng, 5, 2) + 0.5 * rim)
    film += clot * 0.30 * load
    # pinholes: air that was under the skin
    film -= ramp(1.25, 1.7, noise(rng, 1.3, 1)) * 0.5
    film = np.clip(film, 0, 1.0) * touch
    wiped = np.zeros((N, N))
    if st["slip"] > 0.0:
        # it slid before it came off: streaks that way, in the ridges' and folds' own spacing, thinning out
        wx, wy = st["way"]
        way = np.arctan2(wy, wx)
        streak = noise(rng, 0.9, 2, (60.0, 1.0), way) * 0.5 + noise(rng, 3.2, 2, (22.0, 1.0), way) * 0.6
        n = 90
        src = film * (0.35 + 0.65 * ramp(-0.2, 0.6, noise(rng, 24, 1)))
        src = nd.gaussian_filter(src, 1.5)
        far = np.clip(0.55 + 0.45 * noise(rng, 5.0, 2, (14.0, 1.0), way), 0.08, 1.0)
        for i in range(1, n + 1):
            d = st["slip"] * i / n
            sh = nd.shift(src, (-wy * d / PX, wx * d / PX), order=0, mode="constant")
            k = np.clip(1 - i / n / far, 0, 1) ** 1.2
            wiped = np.maximum(wiped, sh * 0.8 * k * ramp(0.35 - 0.9 * k, 1.0 - 0.6 * k, streak + 0.35))
        wiped = nd.gaussian_filter(wiped, 0.8) * (1 + 0.25 * grain)
        wiped = np.clip(wiped, 0, 1) * 0.62
    total = np.maximum(film, wiped)
    share = np.clip((wiped - film * 0.6) / 0.15, 0, 1) * (wiped > 0.01)
    press = np.clip(np.maximum(0.30 + 0.70 * hard, 0) * touch + 0.35 * share, 0, 1)
    press = nd.gaussian_filter(press, 3)
    print(style, "covered %.2f of the cell, mean %.2f" % ((total > 0.05).mean(), total[total > 0.05].mean()))
    return np.dstack([total, press, share, np.ones((N, N))])


def halve(a):
    return a.reshape(N // 2, 2, N // 2, 2, -1).mean((1, 3))


def look(a, wall=(205, 200, 190)):
    t = a[..., :1]
    thin, mid, deep = np.array([122, 56, 38.0]), np.array([80, 24, 17.0]), np.array([32, 12, 10.0])
    c = np.where(t < 0.4, thin + (mid - thin) * t / 0.4, mid + (deep - mid) * np.clip((t - 0.4) / 0.45, 0, 1))
    k = 1 - np.exp(-t * 7.0)
    return np.clip(np.array(wall) * (1 - k) + c * k, 0, 255).astype(np.uint8)


if __name__ == "__main__":
    o = dict(a[2:].split("=", 1) for a in sys.argv[1:])
    a = halve(print_of(o.get("style", "chosen")))
    Image.fromarray((a * 255 + 0.5).astype(np.uint8), "RGBA").save(o.get("out", "assets/textures/butcher/print.png"), optimize=True)
    if "look" in o:
        Image.fromarray(look(a)).save(o["look"])
