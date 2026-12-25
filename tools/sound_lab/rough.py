"""How rough a sound is: how much of its loudness flutters 30 to 150 times a second (what tells a scream from a song: Arnal and others, 2015), 0 to 1, over its bands."""
import numpy as np, sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import lab
from scipy import signal as S
def rough(x, sr):
    m = lab.mono(lab.k_weight(x, sr)); tot = 0; r = 0
    for a in (300, 600, 1200, 2400, 4800):
        y = S.sosfilt(S.butter(2, [a, min(a * 2, sr * .45)], 'band', fs=sr, output='sos'), m); e = np.abs(S.hilbert(y)); w = np.mean(e ** 2); f, P = S.welch(e, sr, nperseg=min(8192, len(e))); k = (f >= 30) & (f <= 150)
        r += w * np.sqrt(2 * np.trapezoid(P[k], f[k])) / (e.mean() + 1e-12); tot += w
    return r / tot
if __name__ == '__main__':
    for p in sys.argv[1:]: x, sr = lab.read(p); print('%-40s roughness %.2f' % (os.path.basename(p), rough(x[:int(.9 * sr)], sr)))
