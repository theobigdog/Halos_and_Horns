"""The Great Press of Halo Works, one stroke of it (scripts/halo_works_press_works.gd plays it from the moment the stroke begins, so its times are
that script's FALL, RISE and LONG): a valve clacks, air hisses and old iron groans on the way down; a thump, and on top of it the ring of a
halo freshly struck; then the machine breathes out, and goes up again grumbling to itself. All of it reckoned here, no recordings.
Its own dice, so making it again gives the same file. Writes assets/sfx/great_press.ogg and a wav to look at.
    python great_press.py <folder for the wav>"""
import os, sys, subprocess
import numpy as np, soundfile as sf, imageio_ffmpeg
from scipy import signal as S
SR = 44100
REPO = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..'))
START, HIT, LIFT, UP, LONG = 0.15, 1.25, 1.85, 4.55, 5.2      # s: as in the script
# how a thin ring of metal 72 cm across sings: [Hz, level, how long (s to 1/e)]; its overtones lie as a free ring's do (1 : 2.83 : 5.42),
# each a pair a hair apart, which is the shimmer
RING = [(1046, 1.0, 1.15), (2960, 0.62, 0.7), (5670, 0.24, 0.3)]
# the frame it stands in: what the iron answers with
IRON = [(118, 1.0), (187, 0.8), (263, 0.6), (412, 0.45), (655, 0.3), (980, 0.16)]


def smooth(a, b, t):
    u = np.clip((t - a) / (b - a), 0, 1)
    return u * u * (3 - 2 * u)


def band(x, lo, hi, order=2):
    return S.sosfilt(S.butter(order, [lo, hi], 'band', fs=SR, output='sos'), x)


def low(x, hz, order=2):
    return S.sosfilt(S.butter(order, hz, 'low', fs=SR, output='sos'), x)


def slow(rng, n, hz):
    """A wander between about -1 and 1, some hz turns a second."""
    k = int(n / SR * hz) + 4
    return np.interp(np.arange(n) / SR * hz, np.arange(k), rng.uniform(-1, 1, k))


def knock(n, at, modes, rng, click=0.25):
    """A blow on iron: [Hz, level, s to 1/e]."""
    t = np.arange(n) / SR - at
    on = t >= 0
    y = np.zeros(n)
    u = t[on]
    for hz, a, long in modes:
        y[on] += a * np.sin(2 * np.pi * hz * u + rng.uniform(0, 0.5)) * np.exp(-u / long)
    y[on] *= 1 - np.exp(-u / 0.0008)
    k = np.zeros(n)
    k[on] = rng.standard_normal(on.sum()) * np.exp(-u / 0.004)
    return y + click * band(k, 900, 5000)


def groan(rng, n, hz, loud):
    """Iron that slides, catches and slides: a train of little slips, some hz a second, that the frame answers."""
    phase = np.cumsum(hz * (1 + 0.05 * slow(rng, n, 11) + 0.03 * slow(rng, n, 47))) / SR
    slip = np.diff(np.floor(phase), prepend=0.0) * (0.75 + 0.25 * slow(rng, n, 30))
    y = np.zeros(n)
    for f, a in IRON:
        b, c = S.iirpeak(f, 9.0, fs=SR)
        y += a * S.lfilter(b, c, slip)
    return y / np.abs(y).max() * loud


def main():
    rng = np.random.default_rng(1226)
    n = int(LONG * SR)
    t = np.arange(n) / SR
    down = np.clip((t - START) / (HIT - START), 0, 1)
    speed = np.where((t > START) & (t < HIT), 0.64 * down + 3.4 * down ** 4, 0.0) / 4.04      # (the script's down(), differentiated)
    out = np.zeros(n)

    # the valve, and the way down
    out += 0.3 * knock(n, 0.03, [(310, 0.6, 0.03), (720, 0.5, 0.022), (1650, 0.35, 0.014)], rng, 0.5)
    air = rng.standard_normal(n)
    going = smooth(0.05, 0.3, t) * (1 - smooth(HIT - 0.03, HIT + 0.01, t))
    out += 0.34 * band(air, 1300, 6200) * going * (0.35 + 0.65 * down)
    out += 0.9 * band(air, 250, 900) * low(speed, 60, 1) * going
    out += groan(rng, n, 46 + 30 * down ** 2, 0.62) * smooth(START, 0.5, t) * (1 - smooth(HIT - 0.02, HIT, t)) * (0.55 + 0.45 * down)

    # the thump: a deep one that falls, the frame, and the floor under it
    u = np.clip(t - HIT, 0, None)
    on = (t >= HIT) * (1 - np.exp(-u / 0.0012))
    fall = 2 * np.pi * (47 * u + (112 - 47) * 0.055 * (1 - np.exp(-u / 0.055)))
    out += 0.8 * np.sin(fall) * np.exp(-u / 0.2) * on
    out += 0.6 * np.sin(2 * fall + 0.4) * np.exp(-u / 0.1) * on
    out += 0.75 * knock(n, HIT, [(128, 0.8, 0.12), (203, 0.7, 0.08), (331, 0.5, 0.05), (540, 0.3, 0.03)], rng, 0.55)
    out += 1.6 * low(rng.standard_normal(n) * np.exp(-u / 0.07) * (t >= HIT), 260) * on

    # the halo: held for as long as the ram rests on it, then it sings by itself
    held = 0.62 + 0.38 * smooth(LIFT - 0.05, LIFT + 0.15, t)
    for hz, a, long in RING:
        for off in (-0.0009, 0.0009):
            out += 0.25 * a * held * np.sin(2 * np.pi * hz * (1 + off) * u) * np.exp(-u / long) * on

    # it breathes out: bright at first, then lower and lower
    puff = (1 - np.exp(-np.clip(t - HIT - 0.05, 0, None) / 0.05)) * (np.exp(-np.clip(t - HIT - 0.05, 0, None) / 0.62))
    sigh = smooth(LIFT, LIFT + 0.25, t) * np.exp(-np.clip(t - LIFT - 0.25, 0, None) / 0.75) * 0.5
    steam = rng.standard_normal(n)
    bright = np.exp(-np.clip(t - HIT, 0, None) / 0.8)
    out += 0.62 * (puff + sigh) * (bright * band(steam, 1800, 7500) + (1 - bright) * 1.3 * band(steam, 500, 2400)) * (1 + 0.12 * slow(rng, n, 17))

    # up again, and home
    rise = smooth(LIFT, LIFT + 0.5, t) * (1 - smooth(UP - 0.4, UP, t))
    out += groan(rng, n, 34 + 9 * np.sin(np.pi * np.clip((t - LIFT) / (UP - LIFT), 0, 1)), 0.24) * rise
    out += 0.24 * knock(n, UP - 0.02, [(96, 0.9, 0.09), (240, 0.6, 0.05), (610, 0.3, 0.025)], rng, 0.3)

    out = S.sosfilt(S.butter(2, 34, 'high', fs=SR, output='sos'), out)
    out = S.sosfilt(S.butter(1, 6500, 'low', fs=SR, output='sos'), out)      # (across a hall, not at the ear)
    out = np.tanh(out * 1.5)                                                 # (the thump leans on the rest a little, and the peak stays low)
    out[-int(0.3 * SR):] *= np.linspace(1, 0, int(0.3 * SR)) ** 2
    out *= 0.7 / np.abs(out).max()
    wav = os.path.join(sys.argv[1], 'great_press.wav')
    sf.write(wav, out, SR, subtype='PCM_16')
    ogg = REPO + '/assets/sfx/great_press.ogg'
    subprocess.run([imageio_ffmpeg.get_ffmpeg_exe(), '-y', '-loglevel', 'error', '-i', wav, '-map_metadata', '-1', '-c:a', 'libvorbis', '-q:a', '6', ogg], check=True)
    env = [np.sqrt(np.mean(out[i:i + SR // 5] ** 2)) for i in range(0, len(out) - SR // 5, SR // 5)]
    print('%.2f s, %d bytes, loudness every 0.2 s (dB): %s' % (len(out) / SR, os.path.getsize(ogg), ' '.join('%.0f' % (20 * np.log10(e + 1e-9)) for e in env)))


main()
