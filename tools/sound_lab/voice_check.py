"""Compares folders of finished Tutorial voices: average color against natural speech, pitch movement, the comb behind the voice.  voice_check.py angel|demon <folder or 'game'> ..."""
import sys, os, glob, json
import numpy as np
from concurrent.futures import ProcessPoolExecutor
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import lab
from voice_look import average, comb, HZ
def one(p): x, sr = lab.read(p); return average(x, sr), comb(x, sr)
if __name__ == '__main__':
    import voice_ship as V
    print('dB over natural speech at', ' '.join('%5d' % h for h in HZ))
    for d in sys.argv[2:]:
        P = [p for p in (f'{V.OUT}/{i}.ogg' if d == 'game' else f'{d}/{i}.wav' for i in V.PICKS[sys.argv[1]]) if os.path.exists(p)]
        with ProcessPoolExecutor(8) as ex: R = list(ex.map(one, P))
        print('%-24s' % os.path.basename(d), ' '.join('%5.1f' % v for v in np.mean([r[0] for r in R], 0)), '| comb %.1f' % np.median([r[1][1] for r in R]), 'at ms', sorted({r[1][0] for r in R})[:6])
