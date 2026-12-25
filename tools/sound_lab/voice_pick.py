"""Chooses among the lines spoken again: the liveliest take (pitch moves most) that is understood at least as well as the old one, is the same speaker
(pitch and color close to the take Ted chose) and about as long.  voice_pick.py -> again.json"""
import sys, os, json, glob, subprocess
import numpy as np, soxr, soundfile as sf
from concurrent.futures import ProcessPoolExecutor
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [HERE, HERE + '/../previews_src/queue_tutorial']
import lab
from voice_look import average, tune
import voice_ship as V, voice_finish as F
W = 'E:/PersonalProjects/v015_previews/night_dec24/sound_work/'; NEW = W + 'again/'
def look(a):
    name, x = a; f, sd, span = tune(x[:, None], V.SR, 50, 500); return name, average(x[:, None], V.SR), f, sd, span, len(x) / V.SR
if __name__ == '__main__':
    jobs = json.load(open(W + 'again_jobs.json')); d = NEW + 'check/'; os.makedirs(d, exist_ok=True); J = []; words = []
    old = {}
    for j in jobs:
        n = j['name']; who = 'demon' if 'ref_demon' in j['from'] else 'angel'; p = V.PICKS[who]; q = p[n] if n in p else p[n[:-1]][int(n[-1]) - 1]; old[n] = who; J.append((n + '_t0', V.take(q))); words.append(n + '\t' + j['text'])
        for f in sorted(glob.glob(NEW + n + '_t*.wav')): J.append((os.path.basename(f)[:-4], F.T.norm(F.trim(F.load(f)))))
    J += [('angel_ref', V.take(('tries/A4_s2', 0, 99))), ('demon_ref', V.take(('demon_deep/D4n3_t1', 0, 14.65)))]
    for n, x in J[:-2]: sf.write(d + n + '.wav', soxr.resample(x * .8 / np.abs(x).max(), V.SR, 22050), 22050)
    open(W + 'again_words.txt', 'w').write('\n'.join(words) + '\n')
    with ProcessPoolExecutor(12) as ex: R = {r[0]: r[1:] for r in ex.map(look, J)}
    H = {}
    out = subprocess.run([sys.executable, 'C:/devtools/voicegen/check/hear.py', W + 'again_words.txt'] + [d + n + '.wav' for n, _ in J[:-2]], capture_output=True, text=True).stdout
    for l in out.splitlines(): a = l.split(); H[a[0]] = int(a[1].rstrip('%'))
    best = {}
    for n, who in old.items():
        ref = R[who + '_ref']; o = R[n + '_t0']; print(f'{n}: today pitch {o[1]:.0f} Hz moves {o[2]:.1f} st, {o[4]:.1f} s, words {H.get(n + "_t0", 0)}'); c = []
        for t in range(1, 9):
            k = f'{n}_t{t}'
            if k not in R: continue
            r = R[k]; far = abs(12 * np.log2(max(r[1], 1) / ref[1])); col = float(np.mean(np.abs(r[0][2:] - ref[0][2:]))); ok = far < 3 and col < 5 and .75 < r[4] / o[4] < 1.3 and H.get(k, 0) >= H.get(n + '_t0', 0) - 5
            c.append((ok, r[2], t)); print(f'   t{t} pitch {r[1]:.0f} moves {r[2]:.1f} st span {r[3]:.1f}  {r[4]:.1f} s  color off {col:.1f} dB  words {H.get(k, 0)}{"  ok" if ok else ""}')
        c = [x for x in c if x[0] and x[1] > o[2] + .3]
        if c: best[n] = f'{n}_t{max(c, key=lambda x: x[1])[2]}'
    json.dump(best, open(HERE + '/again.json', 'w'), indent=1); print(best)
