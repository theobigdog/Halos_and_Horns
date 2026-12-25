"""Measuring and building blocks for the game's sounds. Files only: nothing here plays anything.
Needs numpy, scipy and soundfile (on Ted's PC: C:\\devtools\\voicegen\\venv\\Scripts\\python.exe)."""
import numpy as np, soundfile as sf
from scipy import signal as S

def read(p):
    x, sr = sf.read(p, dtype='float64', always_2d=True)
    return x, sr

def mono(x): return x if x.ndim == 1 else x.mean(1)
def db(v): return 10 ** (v / 20)
def to_db(v): return 20 * np.log10(np.maximum(v, 1e-9))

def k_weight(x, sr):
    """ITU-R BS.1770's ear curve, for any sample rate"""
    def shelf():
        f0, G, Q = 1681.974450955533, 3.999843853973347, 0.7071752369554196
        K = np.tan(np.pi * f0 / sr); Vh = 10 ** (G / 20); Vb = Vh ** 0.4996667741545416; a0 = 1 + K / Q + K * K
        return [(Vh + Vb * K / Q + K * K) / a0, 2 * (K * K - Vh) / a0, (Vh - Vb * K / Q + K * K) / a0], [1, 2 * (K * K - 1) / a0, (1 - K / Q + K * K) / a0]
    def high():
        f0, Q = 38.13547087602444, 0.5003270373238773
        K = np.tan(np.pi * f0 / sr); a0 = 1 + K / Q + K * K
        return [1, -2, 1], [1, 2 * (K * K - 1) / a0, (1 - K / Q + K * K) / a0]
    for b, a in (shelf(), high()): x = S.lfilter(b, a, x, axis=0)
    return x

def loud(x, sr, win=0.2):
    """how loud it is heard at its loudest: the K-weighted level of its loudest `win` seconds, both sides together (LUFS)"""
    y = k_weight(x, sr); p = (y ** 2).sum(1) if y.ndim == 2 else 2 * y ** 2          # (one channel plays on both sides)
    n = int(win * sr); c = np.concatenate([[0], np.cumsum(np.concatenate([p, np.zeros(n)]))])
    return -0.691 + 10 * np.log10(np.max(c[n:] - c[:-n]) / n + 1e-12)

def whole(x, sr):
    """the same for all of it together: its K-weighted energy as if spread over one second (so that length counts)"""
    y = k_weight(x, sr); p = (y ** 2).sum(1) if y.ndim == 2 else 2 * y ** 2
    return -0.691 + 10 * np.log10(p.sum() / sr + 1e-12)

EDGES = 40 * 2 ** (np.arange(0, 28) / 3)                                            # third octaves, 40 Hz to 20 kHz
def bands(x, sr, hop=0.0125, size=0.05):
    """power in third octaves over time: (frames, bands)"""
    n = int(size * sr); h = int(hop * sr); x = np.concatenate([np.zeros(n // 2), mono(x), np.zeros(n)])
    fr = np.lib.stride_tricks.sliding_window_view(x, n)[::h] * np.hanning(n)
    nf = max(8192, n); P = np.abs(np.fft.rfft(fr, nf)) ** 2; f = np.fft.rfftfreq(nf, 1 / sr)
    return np.stack([P[:, (f >= a) & (f < b)].sum(1) if b <= sr / 2 else P[:, (f >= a) & (f <= sr / 2)].sum(1) for a, b in zip(EDGES, EDGES[1:])], 1) + 1e-14

def look(x, sr):
    """the numbers the review goes by"""
    m = mono(x); y = k_weight(m, sr); pk = np.max(np.abs(x)) + 1e-12
    e = np.sqrt(S.fftconvolve(m ** 2, np.ones(int(.004 * sr)) / int(.004 * sr), 'full')[:len(m)].clip(0)); top = e.max() + 1e-12
    on = np.argmax(e > 0.1 * top); at = np.argmax(e > 0.9 * top)
    live = np.nonzero(e > 0.01 * top)[0]
    B = bands(m, sr); tot = B.sum(1); keep = tot > tot.max() * 1e-3; B = B[keep]; tot = tot[keep]
    mean = B.mean(0); lv = 10 * np.log10(mean / mean.max())
    over = np.nonzero(lv > -45)[0]
    c = np.cumsum(mean) / mean.sum()
    rel = 10 * np.log10(B / B.max(1, keepdims=True))                                  # each moment against its own strongest band
    full = (rel > -30).sum(1)
    w = tot / tot.sum()
    q = np.clip(rel, -40, 0); d = 4                                                   # how much its color changes in a twentieth of a second (dB per band)
    move = np.mean(np.abs(q[d:] - q[:-d])) if len(q) > d + 1 else 0.0
    run = np.max(np.diff(np.flatnonzero(np.concatenate([[True], np.abs(m) < 0.997 * np.abs(m).max(), [True]])))) - 1
    return dict(seconds=round(len(m) / sr, 3), peak=round(float(to_db(pk)), 1), loud=round(float(loud(x, sr)), 1), whole=round(float(whole(x, sr)), 1),
                top_khz=round(float(EDGES[min(over[-1] + 1, len(EDGES) - 1)]) / 1000, 1), top99_khz=round(float(EDGES[np.argmax(c > .99) + 1]) / 1000, 1),
                full=round(float((full * w).sum()), 1), moves=round(float(move), 2), attack_ms=round((at - on) / sr * 1000, 1), lasts=round((live[-1] - live[0]) / sr, 2),
                flat_tops=int(run) if pk > 0.98 else 0)
