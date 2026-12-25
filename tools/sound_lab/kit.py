"""What the new sounds are built from: noise whose color moves, struck things, a throat, real recordings (CC0), a room.
44.1 kHz floats. Every sound has its own dice, so making one again gives the same file. Nothing is played."""
import os, glob, re, subprocess
import warnings; warnings.filterwarnings("ignore", message="NOLA")
import numpy as np, soundfile as sf, numba
from scipy import signal as S
from scipy.ndimage import gaussian_filter1d
import lab
from lab import db, to_db, mono
SR = 44100
PREV = 'E:/PersonalProjects/v015_previews/'
REC = [PREV + 'band_dec21/src/', PREV + 'band_rest_dec21/src/']
TAU = 2 * np.pi

def T(sec): return np.arange(int(sec * SR)) / SR
def curve(points, n, how='smooth'):
    """a line through [(seconds, value), ...], n samples long; eased unless how='line'; values > 0 with how='pitch' move in octaves"""
    t = np.arange(n) / SR; p = np.array([a for a, _ in points], float); v = np.array([b for _, b in points], float)
    if how == 'pitch': return 2 ** curve([(a, np.log2(b)) for a, b in points], n)
    if how == 'line' or len(p) < 2: return np.interp(t, p, v)
    k = np.clip(np.searchsorted(p, t, 'right') - 1, 0, len(p) - 2)
    u = np.clip((t - p[k]) / np.maximum(p[k + 1] - p[k], 1e-6), 0, 1)
    return v[k] + (v[k + 1] - v[k]) * (0.5 - 0.5 * np.cos(np.pi * u))

def slow(rng, n, hz):
    """a slow random drift, about -1 to 1, that turns `hz` times a second"""
    m = int(n / SR * hz * 2) + 5; k = np.cumsum(rng.standard_normal(m)); k -= gaussian_filter1d(k, 3); k = k / (np.std(k) + 1e-9) * 0.6
    from scipy.interpolate import CubicSpline
    return CubicSpline(np.arange(m), k)(np.arange(n) / SR * hz * 2 + 1)

def hiss(rng, sec, ridges, low=30):
    """noise with a moving color. ridges: [(middle Hz, width in octaves, level), ...]; each number or a curve over time"""
    n = int(sec * SR); W, H = 1024, 256
    w = rng.standard_normal(n + 2 * W); f, t, Z = S.stft(w, SR, nperseg=W, noverlap=W - H, boundary=None, padded=False)
    at = np.clip((t * SR).astype(int) - W, 0, n - 1); G = np.zeros((len(f), len(t))); lf = np.log2(np.maximum(f, 20))[:, None]
    pick = lambda v: (np.full(len(at), float(v)) if np.isscalar(v) else np.asarray(v)[at])[None, :]
    for fc, wd, a in ridges: G += pick(a) * np.exp(-0.5 * ((lf - np.log2(pick(fc))) / pick(wd)) ** 2)
    G[f < low] = 0
    _, y = S.istft(Z * G, SR, nperseg=W, noverlap=W - H, boundary=False)
    y = y[W:W + n]; return np.pad(y, (0, n - len(y)))

def lowpass(x, hz, order=2): return S.sosfilt(S.butter(order, min(hz, SR * .49), 'low', fs=SR, output='sos'), x, axis=0)
def highpass(x, hz, order=2): return S.sosfilt(S.butter(order, hz, 'high', fs=SR, output='sos'), x, axis=0)
def bandpass(x, a, b, order=2): return S.sosfilt(S.butter(order, [a, min(b, SR * .49)], 'band', fs=SR, output='sos'), x, axis=0)
def tilt(x, points):
    """an equalizer: [(Hz, dB), ...], smooth between them"""
    n = len(x); f = np.fft.rfftfreq(n, 1 / SR); p = sorted(points)
    g = np.interp(np.log2(np.maximum(f, 10)), [np.log2(a) for a, _ in p], [b for _, b in p]); X = np.fft.rfft(x, axis=0)
    return np.fft.irfft(X * (db(g) if x.ndim == 1 else db(g)[:, None]), n, axis=0)

def env(n, a, d, hold=0.0, curve_=1.0):
    """up in `a` seconds, `hold` there, then dying away with time constant d"""
    t = np.arange(n) / SR
    return np.sin(np.clip(t / max(a, 1e-5), 0, 1) * np.pi / 2) ** curve_ * np.exp(-np.maximum(t - a - hold, 0) / d)

def modes(sec, parts, rng=None, bend=None):
    """a struck thing: [(Hz, level, seconds to die to a third), ...]; bend: a curve all pitches follow"""
    t = T(sec); y = np.zeros(len(t))
    for hz, a, d in parts:
        if hz > SR * .45: continue
        ph = TAU * (hz * t if bend is None else np.cumsum(hz * bend[:len(t)]) / SR) + (rng.uniform(0, TAU) if rng is not None else 0)
        y += a * np.sin(ph) * np.exp(-t / d)
    return y

def drum(sec, top, low, fall, die, hard=0.0):
    """a skin or a chest hit: a tone that drops from `top` to `low` Hz"""
    t = T(sec); f = low + (top - low) * np.exp(-t / fall); s = np.sin(TAU * np.cumsum(f) / SR)
    if hard: s = np.tanh(s * (1 + hard * np.exp(-t / (die * .5)))) / np.tanh(1 + hard)
    return s * np.exp(-t / die) * np.clip(t / 0.0015, 0, 1)

def grains(rng, sec, count, when, size, color, amp):
    """a scatter of small noises: when(u), size(u), color(u), amp(u) of a dice throw u -> seconds, seconds, Hz, level"""
    n = int(sec * SR); y = np.zeros(n)
    for _ in range(count):
        a = int(when(rng.random()) * SR); m = max(int(size(rng.random()) * SR), 24); fc = color(rng.random())
        if a >= n: continue
        g = rng.standard_normal(m + 200); g = S.sosfilt(S.butter(1, [fc * .7, min(fc * 1.45, SR * .48)], 'band', fs=SR, output='sos'), g)[200:]
        g = g / (np.abs(g).max() + 1e-9) * np.exp(-np.arange(m) / m * 4.5) * np.clip(np.arange(m) / 12, 0, 1) * amp(rng.random())
        y[a:a + m] += g[:n - a]
    return y

# ---------------------------------------------------------------- the throat

@numba.njit(cache=True)
def _throat(f0, amp, oq, breath, rough, sub, forms, bws, tiltk, noise, dice):
    """one voice, sample by sample: a pulse for every beat of the vocal cords (uneven like a real one), breath that comes through while
    they are open, then the mouth: resonances in a row, each moving on its own"""
    n = len(f0); K = forms.shape[1]; y = np.zeros(n); ph = 0.0; jit = 1.0; shm = 1.0; alt = 1.0; di = 0; last = 0.0; tl = 0.0
    y1 = np.zeros(K); y2 = np.zeros(K); A = np.zeros(K); B = np.zeros(K); C = np.zeros(K); g_prev = 0.0
    for i in range(n):
        ph += f0[i] * jit / 44100.0
        if ph >= 1.0:
            ph -= 1.0; di = (di + 1) % (len(dice) - 2); alt = -alt
            jit = 1.0 + dice[di] * (0.006 + 0.10 * rough[i]) + alt * 0.06 * sub[i]
            shm = max(0.05, 1.0 + dice[di + 1] * (0.04 + 0.35 * rough[i]) + alt * 0.65 * sub[i])
        o = oq[i]
        if ph < o:
            u = ph / o; g = 27.0 / 4.0 * (u * u - u * u * u); d = 27.0 / 4.0 * (2.0 * u - 3.0 * u * u) / o      # (the flow, and how fast it changes)
        else: g = 0.0; d = 0.0
        tl += (d - tl) * tiltk[i]
        x = tl * shm * amp[i] * 0.12 + noise[i] * breath[i] * amp[i] * (0.25 + 0.75 * g)
        if i % 32 == 0:
            for k in range(K):
                f = min(forms[i, k], 20000.0); r = np.exp(-np.pi * bws[i, k] / 44100.0)
                C[k] = -r * r; B[k] = 2 * r * np.cos(2 * np.pi * f / 44100.0); A[k] = 1 - B[k] - C[k]
        for k in range(K):
            v = A[k] * x + B[k] * y1[k] + C[k] * y2[k]; y2[k] = y1[k]; y1[k] = v; x = v
        y[i] = x
    return y

# the mouth's resonances for a grown man; times 1.17 for a woman, 0.8 for something huge
VOWEL = {'AH': [710, 1150, 2550, 3450, 4400], 'AE': [660, 1700, 2450, 3400, 4400], 'EH': [540, 1820, 2500, 3400, 4400], 'EE': [290, 2250, 2950, 3500, 4400],
         'IH': [400, 1950, 2550, 3450, 4400], 'OH': [500, 880, 2450, 3300, 4300], 'OO': [320, 850, 2250, 3250, 4300], 'UH': [620, 1180, 2450, 3400, 4400], 'ER': [470, 1330, 1700, 3300, 4300],
         'M': [260, 1000, 2200, 3200, 4300], 'N': [270, 1500, 2500, 3300, 4300]}
WIDE = [80, 95, 140, 210, 300]

def throat(rng, pitch, mouth, sec, size=1.0, amp=None, breath=0.03, rough=0.0, sub=0.0, open_=0.6, bright=6500, more=None, width=1.0):
    """a voice. pitch: Hz (a curve or points), mouth: [(seconds, vowel), ...]"""
    n = int(sec * SR); arr = lambda v: np.full(n, float(v)) if np.isscalar(v) else np.asarray(v, float)[:n]
    f0 = curve(pitch, n, 'pitch') if isinstance(pitch, list) else arr(pitch)
    F = np.stack([curve([(t, VOWEL[v][k] * size) for t, v in mouth], n) for k in range(5)], 1)
    F = np.concatenate([F, np.full((n, 1), 5400 * size), np.full((n, 1), 6900 * size), np.full((n, 1), 8600 * size)], 1)
    B = np.tile(np.array(WIDE + [420, 600, 900]) * width, (n, 1)); B[:, 0] = np.maximum(B[:, 0], f0 * .12)
    dice = np.clip(rng.standard_normal(4096), -2.5, 2.5)
    y = _throat(f0, arr(1.0 if amp is None else amp), arr(open_), arr(breath) * 6, arr(rough), arr(sub), F, B, 1 - np.exp(-TAU * arr(bright) / SR), rng.standard_normal(n), dice)
    return highpass(y, 40)

def air(y, rng, level=-23, lo=3600, hi=12000):
    """what lies above the mouth's main resonances in a real voice close by: teeth, breath, an edge. `level`: dB against the voice itself"""
    m = np.abs(y).max() + 1e-12; e = np.sqrt(np.maximum(S.fftconvolve(y ** 2, np.ones(130) / 130, 'same'), 0)) / m
    a = bandpass(np.tanh(5 * y / m) * np.abs(y / m) ** .3, lo, hi); b = bandpass(rng.standard_normal(len(y)) * e, lo, hi); r = lambda v: np.sqrt(np.mean(v ** 2)) + 1e-12
    x = a / r(a) + .8 * b / r(b); return y + x / r(x) * r(y) * db(level)

# ---------------------------------------------------------------- recordings

NOTE = {'C': 0, 'D': 2, 'E': 4, 'F': 5, 'G': 7, 'A': 9, 'B': 11}
def midi(s): m = re.match(r'([A-G])(#|s)?(-?\d)', s); return 12 * (int(m[3]) + 1) + NOTE[m[1]] + (1 if m[2] else 0)
_kept = {}
def rec(pat, start=True):
    """a recording by its path pattern in the band's folders (CC0: assets/band/README.txt), 44.1 kHz mono, silence in front cut"""
    if pat not in _kept:
        f = [p for r in REC for p in sorted(glob.glob(r + pat, recursive=True))]
        if not f: raise FileNotFoundError(pat)
        x, sr = sf.read(f[0], dtype='float64', always_2d=True); x = x.mean(1)
        if sr != SR: import soxr; x = soxr.resample(x, sr, SR)
        if start: x = x[max(int(np.argmax(np.abs(x) > 0.02 * np.abs(x).max())) - 60, 0):]
        _kept[pat] = x / np.abs(x).max()
    return _kept[pat].copy()

def speed(x, ratio):
    """played faster (> 1) or slower: a number, or a curve over the result"""
    if np.isscalar(ratio):
        t = np.arange(int(len(x) / ratio)) * ratio
    else:
        t = np.cumsum(np.asarray(ratio, float)); t = t[t < len(x) - 2]
    if np.max(ratio) > 1.02: x = lowpass(x, SR * .47 / np.max(ratio), 6)
    i = np.clip(t.astype(int), 1, len(x) - 3); u = t - i                       # (cubic: no fizz)
    a, b, c, d = x[i - 1], x[i], x[i + 1], x[i + 2]
    return b + .5 * u * (c - a + u * (2 * a - 5 * b + 4 * c - d + u * (3 * (b - c) + d - a)))

def cut(x, a, b, i=0.005, o=0.05):
    y = x[int(a * SR):int(b * SR)].copy(); n = len(y); t = np.arange(n) / SR
    return y * np.clip(t / i, 0, 1) * np.clip((n / SR - t) / o, 0, 1)

FF = None
def rubber(x, semis=0.0, tempo=1.0, formant='shifted'):
    """higher or lower, faster or slower, without one doing the other (ffmpeg's rubberband)"""
    global FF
    if FF is None: import imageio_ffmpeg; FF = imageio_ffmpeg.get_ffmpeg_exe()
    r = subprocess.run([FF, '-hide_banner', '-loglevel', 'error', '-f', 'f64le', '-ar', str(SR), '-ac', '1', '-i', '-', '-af',
                        f'rubberband=pitch={2 ** (semis / 12):.5f}:tempo={tempo:.5f}:formant={formant}:pitchq=quality:transients=crisp', '-f', 'f64le', '-'],
                       input=np.concatenate([x, np.zeros(SR // 3)]).astype('<f8').tobytes(), capture_output=True)
    y = np.frombuffer(r.stdout, '<f8').copy(); n = int(len(x) / tempo); return np.pad(y, (0, max(n - len(y), 0)))[:n]

# ---------------------------------------------------------------- the room

def room(x, sec, size=8.0, damp=5000, pre=0.0, seed=1, low=120, early=1.0, sides=2):
    """a real-sounding room: its first echoes come from the walls (a box about `size` m across), then they thicken into a tail whose highs die
    first, `sec` long. Only the room comes back, not the sound itself. (n, sides)"""
    rng = np.random.default_rng(seed); n = int((sec * 1.3 + .05) * SR); t = np.arange(n) / SR; out = []
    L = np.array([size, size * .71, size * .43]); src = L * [.31, .42, .37]; ears = [L * [.62, .55, .41] + [0, d, 0] for d in ((-.09, .09) if sides == 2 else (0,))]
    walls = [(ix, iy, iz) for ix in range(-3, 4) for iy in range(-3, 4) for iz in range(-3, 4)]
    base = None
    for e in ears:
        ir = np.zeros(n)
        for w in walls:
            p = np.array([2 * np.ceil(k / 2) * l + (s if k % 2 == 0 else -s) for k, l, s in zip(w, L, src)]); d = np.linalg.norm(p - e); b = sum(map(abs, w))
            if b == 0: d0 = d; continue
            i = int((d - np.linalg.norm(src - e)) / 343 * SR)
            if 0 < i < n: ir[i] += .82 ** b / d * (1 if (sum(w) % 2 == 0) else -1) * rng.uniform(.8, 1.1)
        ir = lowpass(ir, 7500, 1) * early
        tail = np.zeros(n); edges = [low] + [h for h in (250, 500, 1000, 2000, 4000, 8000, 16000) if h > low * 1.2]
        for lo, hi in zip(edges, edges[1:]):
            mid = np.sqrt(lo * hi); rt = sec / (1 + (mid / damp) ** 1.5) * (1.0 if mid > 200 else .8)
            tail += bandpass(rng.standard_normal(n), lo, hi, 2) * 10 ** (-3 * t / rt) * np.sqrt(1000 / (hi - lo)) * (1 if mid < 1500 else (1500 / mid) ** .35)
        tail *= 1 - np.exp(-t / (size / 343 * .9)); tail *= .30 / np.sqrt(np.sum(tail ** 2)); ir *= .30 / (np.sqrt(np.sum(ir ** 2)) + 1e-9)
        out.append(S.fftconvolve(mono(x), np.concatenate([np.zeros(int(pre * SR)), ir * .8 + tail])))
    return np.stack(out, 1)

class Mix:
    """layers put on top of each other, in stereo"""
    def __init__(m, sec): m.y = np.zeros((int(sec * SR), 2))
    def add(m, x, at=0.0, gain=1.0, pan=0.0):
        i = int(at * SR); x = x if x.ndim == 2 else np.stack([x * np.cos((pan + 1) * np.pi / 4) * 1.414, x * np.sin((pan + 1) * np.pi / 4) * 1.414], 1)
        k = min(len(x), len(m.y) - i)
        if k > 0: m.y[i:i + k] += x[:k] * gain
        return m
    def layer(m, x, level, at=0.0, pan=0.0):
        """a layer whose loudest moment is heard at `level` (LUFS): balances by ear curve, not by peak"""
        return m.add(x, at, db(level - lab.loud(x, SR, .1)), pan)

def soft(x, top=.9, knee=.6):
    a = np.abs(x); y = x.copy(); h = a > knee; y[h] = np.sign(x[h]) * (knee + (top - knee) * np.tanh((a[h] - knee) / (top - knee))); return y
def warm(x, drive): return np.tanh(x * drive) / np.tanh(drive)
def norm(x, peak=.89): return x * peak / (np.abs(x).max() + 1e-12)
def fades(x, a=.002, b=.06):
    n = len(x); t = np.arange(n) / SR; g = np.sin(np.clip(t / a, 0, 1) * np.pi / 2) * np.sin(np.clip((n / SR - t) / b, 0, 1) * np.pi / 2) ** 2
    return x * (g if x.ndim == 1 else g[:, None])
def loop(x, sec, over=.35):
    """a stretch of steady sound made to go round without a seam: its end is folded over its start"""
    n, m = int(sec * SR), int(over * SR); y = x[:n].copy(); u = np.linspace(0, np.pi / 2, m); w = np.sin(u), np.cos(u)
    if x.ndim == 2: w = [a[:, None] for a in w]
    y[:m] = x[:m] * w[0] + x[n:n + m] * w[1]; return y
