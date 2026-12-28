"""The bashful closet's two sounds (household_props_closet.gd): closet_sounds.py <the gasp's take, .wav> -> assets/sfx/closet_gasp.ogg, closet_hangers.ogg. Files only: nothing is played.
The gasp: take eek_a_1_3 of closet_gasp_takes.py (a breath sucked in with a squeak in it, cut off short, and a little breath out). The hangers: the
last folds and the bunching up of curtain_run, a little quicker, over a light clatter of wooden hangers built here."""
import sys
import numpy as np, soundfile as sf
from scipy.signal import resample_poly, butter, sosfilt
R = 44100

def to_rate(x, sr, speed=1.0):
    a, b = R, int(round(sr * speed)); g = np.gcd(a, b)
    return resample_poly(x, a // g, b // g)

def fades(x, a, b):
    n, m = int(a * R), int(b * R); x = x.copy()
    x[:n] *= np.linspace(0, 1, n) ** 2; x[-m:] *= np.linspace(1, 0, m) ** 2
    return x

x, sr = sf.read(sys.argv[1])
x = to_rate(x if x.ndim == 1 else x.mean(1), sr)
loud = np.where(np.abs(x) > 0.015 * np.abs(x).max())[0]
x = x[max(loud[0] - 200, 0):loud[-1] + 800]
x = sosfilt(butter(2, 150, 'highpass', fs=R, output='sos'), x)
x = fades(x, 0.004, 0.05); x *= 0.80 / np.abs(x).max()
sf.write('assets/sfx/closet_gasp.ogg', x, R, format='OGG', subtype='VORBIS')

c, sr = sf.read('assets/sfx/curtain_run.ogg')
c = c if c.ndim == 1 else c.mean(1)
c = to_rate(c[int(2.42 * sr):int(3.45 * sr)], sr, 1.15)
rng = np.random.default_rng(27); t = np.arange(len(c)) / R; w = np.zeros(len(c))
for i in range(11):      # (wood on wood, closer and closer together)
    at = 0.30 * (1 - (1 - i / 11) ** 1.7) + 0.01 * rng.random(); f = rng.uniform(900, 1900); s = t - at
    w += np.where(s >= 0, np.sin(2 * np.pi * f * s) * np.exp(-np.maximum(s, 0) * 140) + 0.5 * np.sin(2 * np.pi * f * 2.71 * s) * np.exp(-np.maximum(s, 0) * 220), 0) * rng.uniform(0.3, 1.0)
y = c / np.abs(c).max() + 0.16 * w
y = fades(y, 0.003, 0.15); y *= 0.70 / np.abs(y).max()
sf.write('assets/sfx/closet_hangers.ogg', y, R, format='OGG', subtype='VORBIS')
for n in ('gasp', 'hangers'):
    z, _ = sf.read('assets/sfx/closet_%s.ogg' % n); print(n, '%.2f s, peak %.2f, rms %.3f' % (len(z) / R, np.abs(z).max(), np.sqrt((z ** 2).mean())))
