"""The kitchen train's rattle, the privacy gate's hinge and latch, and the devil ducky's two laughs, cut from CC0 recordings on freesound.org (Dec 29;
assets/sfx/README.txt).
    python train_gate_duck.py <folder(s) with the recordings, <sound id>.ogg, split by ;> <folder for the wavs>
Every option that was tried is made. SHIP: the ones that were picked by ear, as [their file in assets/sfx, its loudest sample]: those peaks make
the options of a kind equally loud as the game plays them, and are how they were heard when they were picked. Copy the .ogg files over."""
import os, sys, subprocess
import numpy as np, soundfile as sf, imageio_ffmpeg
from scipy import signal as S
SR = 44100
SHIP = {'train_a': ('train_rattle', 0.2928), 'gate_c_open': ('gate_open', 0.4619), 'gate_c_back': ('gate_back', 0.2667), 'gate_c_shut': ('gate_shut', 0.7757),
        'laugh_b': ('ducky_laugh_b', 0.8449), 'laugh_c': ('ducky_laugh_c', 0.8199)}


def cut(src, i, a, b, low, high=None, speed=1.0):
    """[a, b] s of the recording, at 44.1 kHz, `speed` times as fast (and as high)."""
    path = next(p for p in (os.path.join(d, '%d.ogg' % i) for d in src.split(';')) if os.path.exists(p))
    x, sr = sf.read(path, always_2d=True)
    x = x.mean(1)[max(0, int((a - 0.2) * sr)):int((b + 0.1) * sr)]
    x = S.sosfiltfilt(S.butter(2, low, 'high', fs=sr, output='sos'), x)
    if high:
        x = S.sosfiltfilt(S.butter(2, high, 'low', fs=sr, output='sos'), x)
    g = np.gcd(sr, SR)
    x = S.resample_poly(x, SR // g, sr // g)
    x = x[int(min(a, 0.2) * SR):][:int((b - a) * SR)]
    return x if speed == 1.0 else S.resample(x, int(len(x) / speed))


def fades(y, fin, fout):
    y = y.copy()
    n, m = int(fin * SR), int(fout * SR)
    y[:n] *= np.linspace(0, 1, n)
    y[-m:] *= np.cos(np.linspace(0, np.pi / 2, m)) ** 2
    return y


def rms(y):
    return np.sqrt((y ** 2).mean())


def even(y, secs=0.35):
    """Its slow swells taken out (somebody's hand pushed it): what is left is as loud all along, its ticks and grains untouched."""
    n = int(secs * SR)
    slow = np.sqrt(np.maximum(S.fftconvolve(np.pad(y ** 2, n, mode='reflect'), np.hanning(n) / np.hanning(n).sum(), 'same')[n:-n], 0))
    return y / np.maximum(slow, slow.max() * 0.05)


def tame(y, over=5.0):
    """Clicks that stand far over the rest turned down to `over` times its usual loudness, smoothly, so the creak behind them is heard."""
    usual = np.sqrt(np.median(np.convolve(y ** 2, np.ones(882) / 882, 'same')))
    top = np.abs(y); n = 220
    top = np.array([top[max(0, i - n):i + n].max() for i in range(0, len(y), 40)])
    gain = np.minimum(1.0, over * usual / np.maximum(top, 1e-9))
    return y * np.interp(np.arange(len(y)), np.arange(0, len(y), 40), np.convolve(np.pad(gain, 5, mode='edge'), np.ones(11) / 11, 'valid'))


def ring(parts, secs, fade):
    """Parts one after the other, round and round till there is enough, each fading into the next, and the last into the first: no seam."""
    f, total = int(fade * SR), int(secs * SR)
    use, got = [], 0
    while got < total:
        use.append(parts[len(use) % len(parts)]); got += len(use[-1]) - f
    left = len(use[-1]) - (got - total)
    if left < 3 * f and len(use) > 1:               # (too little of the last one, it would be all fade: the one before it stops earlier)
        use[-2] = use[-2][:left - 3 * f]
        left = 3 * f
    use[-1] = use[-1][:left]
    out, at = np.zeros(total), 0
    up = np.sin(np.linspace(0, np.pi / 2, f))
    for y in use:
        y = y.copy(); y[:f] *= up; y[-f:] *= up[::-1]
        np.add.at(out, (at + np.arange(len(y))) % total, y)
        at += len(y) - f
    return out


def knocks(out, hits, times, loud):
    """Small knocks where the wheels meet something: never even, never twice the same, round the seam as well."""
    top = np.abs(out).max()
    for (t, big), y in zip(times, (hits[k % len(hits)] for k in range(len(times)))):
        idx = (int(t * SR) + np.arange(len(y))) % len(out)
        np.add.at(out, idx, y / np.abs(y).max() * top * loud * big)
    return out


def uneven(secs, gap, wander, rng):
    """[when, how hard]: about every `gap` s, off by up to `wander` of it."""
    n = round(secs / gap)
    return [[(k + rng.uniform(-wander, wander)) * secs / n % secs, rng.uniform(0.35, 1.0)] for k in range(n)]


def trains(src):
    out = {}
    rng = np.random.default_rng(29)
    # A: a real toy train on its track, let roll; the clicks are its own cars coupling and its last bumps as it stops
    roll = [even(cut(src, 850301, a, b, 170, 9000)) for a, b in [(4.25, 6.95), (20.85, 23.0), (10.25, 12.2), (1.25, 2.7)]]
    hits = [fades(cut(src, 850301, a, b, 260), 0.002, 0.03) for a, b in [(7.03, 7.13), (7.17, 7.27), (13.66, 13.74), (12.83, 12.92)]]
    out['train_a'] = knocks(ring([r / rms(r) for r in roll], 7.6, 0.3), hits, uneven(7.6, 0.42, 0.3, rng), 0.55)
    # B: little plastic wheels on their axles, ticking, over the wooden truck rolling softly
    tick = even(cut(src, 884965, 4.25, 6.55, 500, 11000), 0.5)
    tick2 = even(cut(src, 884965, 2.35, 3.8, 500, 11000), 0.5)
    under = [even(cut(src, 557272, a, b, 90, 2600), 0.25) for a, b in [(1.28, 2.55), (9.6, 10.25)]]
    t = ring([tick / rms(tick), tick2 / rms(tick2)], 7.0, 0.2)
    u = ring([y / rms(y) for y in under], 7.0, 0.18)
    out['train_b'] = t + 0.8 * u
    # C: a tin train pushed over a table in little shoves, one running into the next, so that it chugs
    x = cut(src, 335376, 0.0, 31.0, 200, 9000)
    slow = np.sqrt(np.maximum(S.fftconvolve(x ** 2, np.ones(2205) / 2205, 'same'), 0))
    on = np.flatnonzero(np.diff((slow > 0.1 * slow.max()).astype(int)))
    tins = [x[a:b] for a, b in zip(on[::2], on[1::2]) if 0.17 * SR < b - a < 0.45 * SR]
    out['train_c'] = ring([S.resample(y / rms(y), int(len(y) / 0.8)) for y in tins], 6.4, 0.08)
    return out


def gates(src):
    """The push gate swings open in 0.5 s and comes back in 1.3 s (swing_gate.gd OPENING, CLOSING): a short creak, a long one, and the leaf falling to."""
    out = {}
    # A: one door for all three: its latch clicks and the hinge squeals; it groans back; two knocks
    out['gate_a_open'] = fades(tame(cut(src, 478600, 0.555, 1.33, 120)), 0.003, 0.16)
    out['gate_a_back'] = fades(even(cut(src, 478600, 3.42, 4.76, 110), 0.5), 0.03, 0.12)
    out['gate_a_shut'] = fades(cut(src, 478600, 5.08, 5.62, 60), 0.004, 0.15)
    # B: a drier door that rattles on its hinge, and a cupboard clapping shut
    out['gate_b_open'] = fades(tame(cut(src, 696462, 6.33, 7.12, 180)), 0.004, 0.16)
    out['gate_b_back'] = fades(cut(src, 696462, 4.2, 5.56, 180), 0.03, 0.08)
    out['gate_b_shut'] = fades(cut(src, 402143, 2.855, 3.3, 60), 0.003, 0.14)
    # C: garden gates: a latch lifted and a dry hinge, the same hinge all the way back, wood on wood and the latch dropping in
    hinge = cut(src, 456763, 0.62, 1.52, 170, 9000, 1.15)
    latch = fades(cut(src, 546160, 1.13, 1.30, 200), 0.002, 0.06)
    y = np.zeros(int(0.06 * SR) + len(hinge)); y[-len(hinge):] = fades(hinge, 0.03, 0.16) / np.abs(hinge).max(); y[:len(latch)] += 0.7 * latch / np.abs(latch).max()
    out['gate_c_open'] = y
    out['gate_c_back'] = fades(cut(src, 456763, 3.09, 4.76, 170, 9000, 1.24), 0.02, 0.1)
    wood, drop = cut(src, 788015, 2.2, 2.62, 60), cut(src, 546160, 4.2, 4.38, 300)
    y = np.zeros(int(0.52 * SR)); y[:len(wood)] = wood / np.abs(wood).max(); k = int(0.2 * SR); y[k:k + len(drop)] += 0.4 * fades(drop, 0.002, 0.05) / np.abs(drop).max()
    out['gate_c_shut'] = fades(y, 0.003, 0.12)
    return out


def row(parts, secs):
    """[when, sound, how loud] put one after the other"""
    y = np.zeros(int(secs * SR))
    for t, x, v in parts:
        k = int(t * SR); x = x[:len(y) - k]
        y[k:k + len(x)] += v * x / np.abs(x).max()
    return y


def ducks(src):
    """The devil ducky laughs, wickedly, and a real quack for the big float."""
    out = {}
    # A: a duck call blown so that it laughs, just as it was recorded
    out['laugh_a'] = fades(cut(src, 788306, 0.19, 1.62, 220), 0.008, 0.1)
    # B: a real duck working itself up, slower and so lower
    out['laugh_b'] = fades(cut(src, 517791, 3.90, 5.82, 180, None, 0.82), 0.008, 0.08)
    # C: the duck call's three quacks laid out as a villain laughs: a long one, short ones tumbling down, a last long one
    one, two, three = (0.205, 0.59), (0.755, 1.075), (1.325, 1.50)
    q = lambda w, v, most=9.0: fades(cut(src, 788306, w[0], min(w[1], w[0] + most), 220, None, v), 0.006, 0.05)
    out['laugh_c'] = row([(0.0, q(one, 0.80), 1.0), (0.53, q(two, 0.90, 0.17), 0.75), (0.75, q(three, 0.86, 0.17), 0.8), (0.98, q(two, 0.80, 0.17), 0.8), (1.21, q(three, 0.75, 0.17), 0.8), (1.46, q(two, 0.64), 0.95)], 2.0)
    d = lambda a, b, v: fades(cut(src, 517791, a, b, 180, None, v), 0.004, 0.04)
    out['quack'] = row([(0.0, d(0.86, 1.03, 0.74), 0.8), (0.27, d(1.055, 1.26, 0.74), 1.0), (0.86, d(0.30, 0.48, 0.70), 0.9)], 1.14)
    return out


PEAKS = {'open': 0.45, 'back': 0.35, 'shut': 0.6}      # (of those that weren't picked)


def main(src, dst):
    os.makedirs(dst, exist_ok=True)
    made = {**trains(src), **gates(src), **ducks(src)}
    for n, y in made.items():
        file, peak = SHIP.get(n, ('', PEAKS.get(n.split('_')[-1], 0.7)))
        y = y * peak / np.abs(y).max()
        wav = os.path.join(dst, n + '.wav'); sf.write(wav, y, SR)
        print('%-9s %.2f s, peak at %.2f s, %.1f dB on average' % (n, len(y) / SR, np.abs(y).argmax() / SR, 20 * np.log10(rms(y))), file)
        if file:
            subprocess.run([imageio_ffmpeg.get_ffmpeg_exe(), '-y', '-loglevel', 'error', '-i', wav, '-map_metadata', '-1', '-c:a', 'libvorbis', '-q:a', '6', os.path.join(dst, file + '.ogg')], check=True)


if __name__ == '__main__':
    main(sys.argv[1], sys.argv[2])
