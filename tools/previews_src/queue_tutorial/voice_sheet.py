"""The voice tries with the light treatment on, ready to choose from. voice_sheet.py <tries folder> <out folder> A1_s2 D1_s1 ...
Writes <name>_clean and <name>_effect (.mp3 to hear, .wav mono 22 kHz for the check). Nothing is played."""
import sys, subprocess, os
from concurrent.futures import ProcessPoolExecutor
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import voice_treatment as T
# (each demon was made deep already, so it is lowered far less than the placeholder was: that is what cost it its words)
DEMON = {'D1': dict(low=-1.5, grow=0.35, deep=0.35, clear=1.7, drive=1.15), 'D2': dict(low=-2.0, grow=0.4, deep=0.4, clear=1.7, drive=1.15),
         'D3': dict(low=0.0, grow=0.3, deep=0.2, clear=1.4, drive=1.15), 'D4': dict(low=0.0, grow=0.3, deep=0.3, clear=1.9, drive=1.1)}

UNDER = {'A': -13, 'D': -16}      # dB

def one(a):
    src, out, n = a
    raw = subprocess.run([T.FF, '-loglevel', 'error', '-i', f'{src}/{n}.wav', '-ar', '44100', '-ac', '1', '-f', 's16le', '-'], capture_output=True).stdout
    x = np.frombuffer(raw, np.int16).astype(float) / 32768
    k = n.split('_')[0]
    y = T.angel(x) if k[0] == 'A' else T.demon(x, **DEMON[k])
    # (the voice itself stays on top, the effect well under it: on its own it swallowed half the words)
    top = np.stack([T.fit(T.norm(x), len(y))] * 2, 1)
    y = T.peak(top + y / T.rms(y.mean(1)) * 0.12 * T.db(UNDER[k[0]]))
    for tag, z in (('clean', T.peak(T.norm(x))), ('effect', y)):
        T.save(f'{out}/{k}_{tag}_full.wav', z)
        for ext, opt in (('mp3', ['-b:a', '128k']), ('wav', ['-ac', '1', '-ar', '22050'])):
            subprocess.run([T.FF, '-y', '-loglevel', 'error', '-i', f'{out}/{k}_{tag}_full.wav', '-af', 'loudnorm=I=-17:TP=-1.5', *opt, f'{out}/{k}_{tag}.{ext}'], check=True)
        os.remove(f'{out}/{k}_{tag}_full.wav')
    return k, len(x) / 44100

if __name__ == '__main__':
    os.makedirs(sys.argv[2], exist_ok=True)
    with ProcessPoolExecutor(4) as ex:
        for r in ex.map(one, [(sys.argv[1], sys.argv[2], n) for n in sys.argv[3:]]): print(*r)
