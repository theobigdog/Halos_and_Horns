"""The chosen takes, finished and put where the Tutorial's cards look for them: assets/tutorial/voice/<id>.ogg and lines.json there
(when each line of a card starts, in seconds). voice_ship.py angel|demon <pieces folder for the word check> [only these cards, with commas]
Lines and takes: PICKS below; the words are read from scripts/tutorial_clips.gd. Files only: nothing is played."""
import sys, os, re, json, subprocess
from concurrent.futures import ProcessPoolExecutor
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import voice_finish as F
SR = F.SR
REPO = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', '..'))
OUT = REPO + '/assets/tutorial/voice'
MADE = 'C:/devtools/voicegen/out/'
GAP = 0.55                                     # between a card's lines (a pause much longer or shorter is brought to it)
# card -> its take, or one take for each line; (file, from, to): a stretch of one, in seconds
PICKS = {'angel': {
    'scripture': ('tries/A4_s2', 0, 6.4), 'word': ('tries/A4_s2', 6.5, 99),
    'dash': 'angel/dash_t1', 'cherub': 'angel/cherub_t4', 'vacuum': 'angel/vacuum_t3', 'leap': 'angel/leap_t3', 'kick': 'angel/kick_t1',
    'neutralize': 'angel/neutralize_t1', 'sense': 'angel/sense_t3', 'quick_throw': 'angel/quick_throw_t3', 'quick_skills': 'angel/quick_skills_t3',
    'hover': 'jan1_angel/hover_t1', 'chains': 'jan1_angel/chains_t3',
    'quick_run': 'angel/quick_run_t2', 'rest_angel': 'angel/rest_angel_t1',
    'round_angel': ['angel/round_angel1_t3', 'angel/round_angel2_t2', 'angel/round_angel3_t2', 'angel/round_angel4_t4']},
    # (D4.8, "the dark old king" = demon_deep/D4n3_t1, says fear itself; its possess and fire are harder to understand than these)
    'demon': {
    'fear': ('demon_deep/D4n3_t1', 8.6, 14.65), 'possess': 'demon/possess_t3', 'fire': 'demon/fire_t4', 'fly': 'demon/fly_t8', 'minion': 'demon/minion_t5', 'teleport': 'demon/teleport_t7', 'pour': 'demon/pour_t2', 'powder': 'demon/powder_t1',
    'hound': 'jan1_demon2/hound_t5', 'guise': 'jan1_demon2/guise_t5',
    'fast_hatred': 'demon/fast_hatred_t3', 'fire_burst': 'demon/fire_burst_t4', 'heal': 'demon/heal_t4', 'vanish': 'demon/vanish_t1', 'rest_demon': 'demon/rest_demon_t4',
    'round_demon': ['demon/round_demon1_t4', 'demon/round_demon2_t3', 'demon/round_demon3_t4', 'demon/round_demon4_t3']}}
CUT = {'neutralize': 5.5, 'fast_hatred': 3.77}                      # where the second line starts, when the longest pause isn't it (seconds into the take)
# D4.8 is its take lowered from 103 to 66 Hz (7.7 semitones). Takes that came out higher or lower are brought most of the way to the same
# depth. The throat stays as it is: D4.8 had 0.12 of the way there too, and that alone cost 15 to 20 of 100 words in the word check
# (59 with it, 79 without, 84 before any of this); the depth costs none.
DEEP, FROM, SAME = 66.0, 103.0, 0.7
DEMON = dict(throat=0.0, clear=2.0)

def deeper(x):
    f = F.pitch(x); s = 12 * np.log2(DEEP / FROM) - SAME * 12 * np.log2(f / FROM)
    return F.T.norm(F.trim(F.lower(F.even(x), float(np.clip(s, -10, -5.5)), DEMON['throat'])))

def words():
    s = open(REPO + '/scripts/tutorial_clips.gd', encoding='utf-8').read(); s = s[s.index('const CLIPS'):s.index('# Every skill and power-up of one team')]
    return {m[1]: re.findall(r'"((?:[^"\\]|\\.)*)"', m[2][m[2].index('"lines"') + 7:]) for m in re.finditer(r'\n\t"(\w+)": \{(.*?)\]\},?(?=\n)', s, re.S)}

def take(p):
    if isinstance(p, tuple):
        x = F.load(MADE + p[0] + '.wav'); return F.T.norm(F.trim(x[int(p[1] * SR):int(p[2] * SR)]))
    return F.T.norm(F.trim(F.load(MADE + p + '.wav')))

def split(x, lines):
    """one take that holds several lines -> a piece for each, cut in the pause that fits the words best"""
    out = []
    while len(lines) > 1:
        ps = F.phrases(x, 0.07); share = len(lines[0]) / sum(map(len, lines))
        gaps = [(b, c) for (_, b), (c, _) in zip(ps, ps[1:])]
        b, c = max(gaps, key=lambda g: min(g[1] - g[0], 0.6 * SR) / SR - 5.0 * abs((g[0] + g[1]) / 2 / len(x) - share))
        out.append(F.trim(x[:(b + c) // 2])); x = F.trim(x[(b + c) // 2:]); lines = lines[1:]
    return out + [x]

def one(a):
    who, id, pick, lines, pieces = a
    ready = lambda p: deeper(take(p)) if who == 'demon' else take(p)      # (the whole take at once: a word like "Poof." alone has no pitch to find)
    parts = [ready(p) for p in pick] if isinstance(pick, list) else [F.trim(q) for q in np.split(ready(pick), [int(CUT[id] * SR)])] if id in CUT else split(ready(pick), lines)
    starts, x = [], np.zeros(0)
    for p in parts:
        starts.append(len(x) / SR); x = np.concatenate([x, p, np.zeros(int(GAP * SR))])
    x = x[:-int(GAP * SR)]
    if who == 'demon': y = F.demon(x, clear=DEMON['clear'])
    else: y = F.angel(x)
    starts = [round(s + F.LEAD_IN, 2) for s in starts]
    F.T.save(f'{pieces}/{id}_all.wav', y)
    subprocess.run([F.T.FF, '-y', '-loglevel', 'error', '-i', f'{pieces}/{id}_all.wav', '-map_metadata', '-1', '-c:a', 'libvorbis', '-q:a', '5', f'{OUT}/{id}.ogg'], check=True)
    back = F.load(f'{OUT}/{id}.ogg'); ends = starts[1:] + [len(back) / SR]
    for i, (s, e) in enumerate(zip(starts, ends)):                       # (each line on its own, cut where the card lights it)
        F.T.save(f'{pieces}/{id}-{i + 1}.wav', back[int(max(s - 0.05, 0) * SR):int(e * SR)])
    os.remove(f'{pieces}/{id}_all.wav')
    return id, starts, len(back) / SR, len(x) / SR

if __name__ == '__main__':
    who, pieces = sys.argv[1], sys.argv[2]
    os.makedirs(OUT, exist_ok=True); os.makedirs(pieces, exist_ok=True); L = words()
    if len(sys.argv) > 3: PICKS[who] = {k: p for k, p in PICKS[who].items() if k in sys.argv[3].split(',')}
    f = OUT + '/lines.json'; at = json.load(open(f)) if os.path.exists(f) else {}
    with ProcessPoolExecutor(8) as ex: R = list(ex.map(one, [(who, k, p, L[k], pieces) for k, p in PICKS[who].items()]))
    for id, s, whole, said in R: at[id] = s; print('%-13s lines at %-26s spoken %5.2f s, file %5.2f s' % (id, s, said, whole))
    json.dump(dict(sorted(at.items())), open(f, 'w', newline='\n'), indent='\t'); open(f, 'a', newline='\n').write('\n')
    open(pieces + '/words.txt', 'w').write(''.join(f'{id}-{i + 1}\t{t}\n' for id in PICKS[who] for i, t in enumerate(L[id])))
