"""The kitchen train's rattle, the privacy gate's hinge and latch, and the evil ducky, cut from CC0 recordings on freesound.org (Dec 29; assets/sfx/README.txt).
    python train_gate_duck.py <folder(s) with the recordings, <sound id>.ogg, split by ;> <folder for the wavs>
Every option that was tried is made; SHIP says which became which file in assets/sfx."""
import os, sys, subprocess
import numpy as np, soundfile as sf, imageio_ffmpeg
from scipy import signal as S
SR = 44100
SHIP = {'train_a': 'train_rattle', 'gate_a_open': 'gate_open', 'gate_a_back': 'gate_back', 'gate_a_shut': 'gate_shut'}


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
    slow = np.sqrt(np.convolve(np.pad(y ** 2, n, mode='reflect'), np.hanning(n) / np.hanning(n).sum(), 'same')[n:-n])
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
    return out


PEAKS = {'open': 0.45, 'back': 0.35, 'shut': 0.6}


def main(src, dst):
    os.makedirs(dst, exist_ok=True)
    made = {**trains(src), **gates(src)}
    for n, y in made.items():
        y = y * PEAKS.get(n.split('_')[-1], 0.7) / np.abs(y).max()
        wav = os.path.join(dst, n + '.wav'); sf.write(wav, y, SR)
        print('%-9s %.2f s, peak at %.2f s, %.1f dB on average' % (n, len(y) / SR, np.abs(y).argmax() / SR, 20 * np.log10(rms(y))), SHIP.get(n, ''))
        if n in SHIP:
            subprocess.run([imageio_ffmpeg.get_ffmpeg_exe(), '-y', '-loglevel', 'error', '-i', wav, '-map_metadata', '-1', '-c:a', 'libvorbis', '-q:a', '6', os.path.join(dst, SHIP[n] + '.ogg')], check=True)


if __name__ == '__main__':
    main(sys.argv[1], sys.argv[2])
