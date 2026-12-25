"""Measures every sound (dump_sounds.gd, through_bus.gd) as made and as heard, against the blessings (which Ted likes as they are).
review.py <old folder> <old_bus folder> <out.json>"""
import sys, json, os
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import lab
OLD, BUS, OUT = sys.argv[1:4]
L = json.load(open(OLD + '/sounds.json'))
for s in L:
    x, sr = lab.read(f"{OLD}/{s['id']}.wav"); s['raw'] = lab.look(x, sr)
    x, sr = lab.read(f"{BUS}/{s['id']}.wav"); s['heard'] = lab.look(x[:int((s['seconds'] + 1.0) * sr)] if not s['loop'] else x[:int(6 * sr)], sr)
json.dump(L, open(OUT, 'w'), indent=1)
bl = [s for s in L if s['group'] == 'blessing']
for k in ('top_khz', 'full', 'moves', 'attack_ms', 'loud', 'lasts'):
    v = [s['raw'][k] for s in bl]; print('blessings', k, 'raw 10/50/90 %:', np.round(np.percentile(v, [10, 50, 90]), 2), ' heard:', np.round(np.percentile([s['heard'][k] for s in bl], [10, 50, 90]), 2))
print('%-34s %5s | %5s %5s %5s %5s %6s | heard: %5s %5s %5s %6s clip' % ('', 's', 'topkH', 'full', 'moves', 'att', 'loud', 'topkH', 'full', 'moves', 'loud'))
for s in L:
    if s['group'] in ('blessing', 'prop') and '-a' not in sys.argv: continue
    r, h = s['raw'], s['heard']
    print('%-34s %5.2f | %5.1f %5.1f %5.2f %5.0f %6.1f | %12.1f %5.1f %5.2f %6.1f %d' % (s['id'], s['seconds'], r['top_khz'], r['full'], r['moves'], r['attack_ms'], r['loud'], h['top_khz'], h['full'], h['moves'], h['loud'], r['flat_tops']))
