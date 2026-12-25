"""Puts every new sound at today's loudness as it is heard in the game (after the effects channel), never above it; Fear `more` dB above.
  level.py jobs   -> <work>/jobs_new.json: every new sound through both channels (run through_bus.gd on it)
  level.py set    -> <work>/final/<id>.wav (what the game would play, 16 bit), <work>/levels.json (all numbers)"""
import sys, os, json
import numpy as np, soundfile as sf
from scipy.ndimage import minimum_filter1d, gaussian_filter1d
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import lab
W = 'E:/PersonalProjects/v015_previews/night_dec24/sound_work'
SILENT = -20.0                                                             # (moments with no sound today: heard at this level, a first guess)
def limit(x, top=.93):
    """nothing above `top`, turned down for a few milliseconds instead of cut off"""
    p = np.abs(x).max(1); g = np.minimum(1, top / np.maximum(p, 1e-9)); g = gaussian_filter1d(minimum_filter1d(g, 265), 44); return x * g[:, None]
if __name__ == '__main__':
    new = json.load(open(W + '/new/new.json'))
    if sys.argv[1] == 'jobs':
        J = []
        for ch, d in (('SFX', 'new_dull'), ('SFX bright', 'new_bright')):
            os.makedirs(f'{W}/{d}', exist_ok=True)
            for n in new: J.append(dict(**{'in': f'{W}/new/{n["id"]}.wav'}, out=f'{W}/{d}/{n["id"]}.wav', bus=ch, seconds=6.0 if n['loop'] else n['seconds'] + 1.2, loop=n['loop']))
        os.makedirs(W + '/old_bright', exist_ok=True)
        for of in sorted({n['of'] for n in new if n['of']}):
            o = json.load(open(W + '/jobs_old.json')); o = next(x for x in o if x['out'].endswith('/' + of + '.wav')); J.append(dict(o, bus='SFX bright', out=f'{W}/old_bright/{of}.wav'))
        json.dump(J, open(W + '/jobs_new.json', 'w'), indent=1); print(len(J))
    else:
        os.makedirs(W + '/final', exist_ok=True); out = []
        for n in new:
            x, sr = lab.read(f'{W}/new/{n["id"]}.wav'); b, r = lab.read(f'{W}/new_bright/{n["id"]}.wav'); nl, nw = lab.loud(b, r), lab.whole(b, r)
            if n['of']:
                o, ro = lab.read(f'{W}/old_bus/{n["of"]}.wav'); ol, ow = lab.loud(o, ro), lab.whole(o, ro); oraw, rr = lab.read(f'{W}/old/{n["of"]}.wav')
                want = ol - nl if n['more'] else min(ol - nl, ow - nw)
            else: ol = ow = SILENT; want = SILENT - nl
            want += n['more']; y = x * lab.db(want); pk = np.abs(y).max(); down = lab.to_db(pk / .93)
            if down > 3: y = y * lab.db(3 - down)                                                       # (at most 3 dB for the limiter, the rest stays quieter than today)
            y = limit(y) if np.abs(y).max() > .93 else y
            sf.write(f'{W}/final/{n["id"]}.wav', y, sr, subtype='PCM_16'); got = lab.loud(y, sr) - lab.loud(x, sr)
            out.append(dict(n, gain=round(float(got), 2), old_heard=round(float(ol), 1), new_heard=round(float(nl + got), 1), limited=round(float(max(0, min(down, 3))), 1), new=lab.look(y, sr), heard=lab.look(b * lab.db(got), r), old=lab.look(oraw, rr) if n['of'] else None, old_bus=lab.look(o, ro) if n['of'] else None))
            q = out[-1]; print('%-20s heard %6.1f -> %6.1f  full %4.1f -> %4.1f  moves %4.1f -> %4.1f  attack %4.0f -> %4.0f  limiter %.1f' % (n['id'], q['old_heard'], q['new_heard'], (q['old_bus'] or q['heard'])['full'], q['heard']['full'], (q['old_bus'] or q['heard'])['moves'], q['heard']['moves'], (q['old'] or q['new'])['attack_ms'], q['new']['attack_ms'], q['limited']))
        json.dump(out, open(W + '/levels.json', 'w'), indent=1)
