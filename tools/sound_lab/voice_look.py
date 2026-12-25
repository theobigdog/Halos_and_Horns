"""The Tutorial's voices against a natural one: the average spectrum in third octaves (against the long-term average of speech, Byrne and others 1994),
how much the pitch moves, echoes a few milliseconds behind the voice (a comb), how clean the voiced parts are.  voice_look.py [out.json]"""
import sys, os, json
import numpy as np, librosa
from concurrent.futures import ProcessPoolExecutor
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [HERE, HERE + '/../previews_src/queue_tutorial']
import lab
HZ = [100, 125, 160, 200, 250, 315, 400, 500, 630, 800, 1000, 1250, 1600, 2000, 2500, 3150, 4000, 5000, 6300, 8000, 10000]
NATURAL = np.array([54.4, 57.7, 56.8, 60.2, 60.3, 59.0, 62.1, 62.1, 60.5, 56.8, 53.7, 53.0, 52.0, 48.7, 48.1, 46.8, 45.6, 44.5, 44.3, 43.7, 43.4])
def average(x, sr):
    x = lab.mono(x); n = 4096; F = np.lib.stride_tricks.sliding_window_view(x, n)[::n // 2] * np.hanning(n); e = (F ** 2).sum(1); F = F[e > e.max() * 1e-3]; P = (np.abs(np.fft.rfft(F)) ** 2).mean(0); f = np.fft.rfftfreq(n, 1 / sr)
    lv = np.array([10 * np.log10(P[(f >= h / 1.1225) & (f < h * 1.1225)].sum() + 1e-15) for h in HZ]); k = [HZ.index(h) for h in (315, 400, 500, 630, 800, 1000)]
    return lv - lv[k].mean() - (NATURAL - NATURAL[k].mean())                    # dB above a natural voice, level set by the middle (315 to 1000 Hz)
def tune(x, sr, lo=50, hi=600):
    y = librosa.resample(lab.mono(x), orig_sr=sr, target_sr=16000); f, v, _ = librosa.pyin(y, fmin=lo, fmax=hi, sr=16000, frame_length=1024, hop_length=160); g = f[v & np.isfinite(f)]
    if len(g) < 10: return 0, 0, 0
    s = 12 * np.log2(g / np.median(g)); return float(np.median(g)), float(np.std(s)), float(np.percentile(s, 95) - np.percentile(s, 5))
def comb(x, sr):
    """the strongest echo 8 to 45 ms behind the voice, from the ripple it leaves in the spectrum (cepstrum of voice, averaged; pitch falls out over many frames)"""
    m = lab.mono(x); n = 8192; F = np.lib.stride_tricks.sliding_window_view(m, n)[::n // 4] * np.hanning(n); e = (F ** 2).sum(1); F = F[e > e.max() * 1e-2]
    C = np.fft.irfft(np.log(np.abs(np.fft.rfft(F)) + 1e-7)).mean(0); a, b = int(.016 * sr), int(.045 * sr); C = np.abs(C[a:b]); k = int(C.argmax()); return round((a + k) / sr * 1000, 1), round(float(C[k] / np.median(C)), 1)
def one(a):
    name, p, lo, hi = a; import voice_ship as V
    x, sr = (V.take(p), V.SR) if not isinstance(p, str) or not p.endswith(('.ogg', '.wav')) else lab.read(p); x = np.asarray(x); x = x if x.ndim == 2 else x[:, None]
    return name, average(x, sr), tune(x, sr, lo, hi), comb(x, sr)
if __name__ == '__main__':
    import voice_ship as V; J = []
    for who, P in V.PICKS.items():
        for id, p in P.items():
            for k, q in enumerate(p if isinstance(p, list) else [p]): J.append((f'{who} raw {id}{k if isinstance(p, list) else ""}', q, 50, 500))
            J.append((f'{who} game {id}', f'{V.OUT}/{id}.ogg', 40, 500))
    with ProcessPoolExecutor(12) as ex: R = list(ex.map(one, J))
    for who in V.PICKS:
        for kind in ('raw', 'game'):
            r = [x for x in R if x[0].startswith(f'{who} {kind}')]; print(f'{who:6s}{kind:5s}', ' '.join('%5.1f' % v for v in np.mean([x[1] for x in r], 0)))
    print('            ', ' '.join('%5d' % h for h in HZ))
    for x in R: print('%-28s pitch %5.0f Hz  sd %.1f  span %4.1f st   comb %s' % (x[0], *x[2], x[3]))
