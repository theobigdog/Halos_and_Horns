"""What each voice take is like, in numbers: pitch, how much voice, how rough, how loud against its own noise, its syllables.  takes_look.py <folder> [start of names]"""
import sys, os, glob
import numpy as np, librosa
from concurrent.futures import ProcessPoolExecutor
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
def one(p):
    import lab
    from scipy import signal as S
    x, sr = lab.read(p); x = x.mean(1); e = np.sqrt(np.convolve(x ** 2, np.ones(sr // 50) / (sr // 50), 'same')); on = np.nonzero(e > .05 * e.max())[0]; a, b = on[0], on[-1]; y = x[a:b]
    f, v, pr = librosa.pyin(y, fmin=50, fmax=1600, sr=sr, frame_length=1024, hop_length=256); g = f[v & (pr > .3)] if v.any() else np.array([0.])
    if not len(g): g = np.array([0.])
    E = np.abs(S.hilbert(y)); nf = len(E); F = np.abs(np.fft.rfft(E - E.mean())); q = np.fft.rfftfreq(nf, 1 / sr); rough = np.sqrt((F[(q > 30) & (q < 150)] ** 2).sum() / (F[(q > .5) & (q < 400)] ** 2).sum())
    env = np.convolve(np.abs(y), np.hanning(int(.05 * sr)), 'same'); env /= env.max(); pk, _ = S.find_peaks(env, height=.18, distance=int(.07 * sr), prominence=.1)
    P = np.abs(np.fft.rfft(y)) ** 2; fr = np.fft.rfftfreq(len(y), 1 / sr); hi = 10 * np.log10(P[fr > 2000].sum() / P.sum())
    return os.path.basename(p)[:-4], (b - a) / sr, a / sr, np.percentile(g, 10), np.median(g), np.percentile(g, 95), v.mean(), rough, len(pk), hi, np.abs(x).max(), ' '.join('%.2f' % (k / sr) for k in pk[:14])
if __name__ == '__main__':
    P = sorted(sum((glob.glob(f'{sys.argv[1]}/{s}*.wav') for s in (sys.argv[2:] or [''])), []))
    print('%-14s %5s %5s | %5s %5s %5s | voiced rough syll  hi   peak' % ('take', 'long', 'from', 'f10', 'f50', 'f95'))
    with ProcessPoolExecutor(12) as ex:
        for r in ex.map(one, P): print('%-14s %5.2f %5.2f | %5.0f %5.0f %5.0f | %4.2f  %4.2f %3d %6.1f %.2f  %s' % r)
