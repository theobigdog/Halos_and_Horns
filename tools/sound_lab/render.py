"""Makes the new sounds: render.py <out folder> [only these ids...]  -> <out>/<id>.wav (44.1 kHz, 24 bit, not yet leveled) and new.json"""
import sys, os, json, time, importlib
from concurrent.futures import ProcessPoolExecutor
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
MODULES = [m for m in ('new_skills', 'new_fear', 'new_taunts', 'new_others') if os.path.exists(os.path.join(os.path.dirname(os.path.abspath(__file__)), m + '.py'))]
def one(a):
    import numpy as np, soundfile as sf
    mod, id, out = a; t = time.time(); b = importlib.import_module(mod).BOOK[id]; import kit
    y = np.asarray(b['make']()); y = y if y.ndim == 2 else y[:, None]
    n = round(b['seconds'] * kit.SR); y = np.pad(y, ((0, max(n - len(y), 0)), (0, 0)))[:n] if b['seconds'] else y
    if b['sides'] == 1 and y.shape[1] == 2: y = y.mean(1, keepdims=True)
    assert np.isfinite(y).all(), id
    y = y - y.mean(0) if not b['loop'] else y; sf.write(f'{out}/{id}.wav', kit.norm(y, .7), kit.SR, subtype='PCM_24')
    return id, round(time.time() - t, 1), len(y) / kit.SR
if __name__ == '__main__':
    out, only = sys.argv[1], sys.argv[2:]; os.makedirs(out, exist_ok=True)
    books = {m: importlib.import_module(m).BOOK for m in MODULES}
    jobs = [(m, i, out) for m, b in books.items() for i in b if not only or i in only or m in only]
    with ProcessPoolExecutor(10) as ex:
        for r in ex.map(one, jobs): print(*r)
    json.dump([{k: v for k, v in x.items() if k != 'make'} for b in books.values() for x in b.values()], open(out + '/new.json', 'w'), indent=1)
