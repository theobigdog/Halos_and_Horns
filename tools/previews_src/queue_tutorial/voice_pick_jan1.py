"""The page where Ted picks the narrator's "exorcises" line and Skin Swap's line by ear: voice_pick_jan1.py <work folder> <out.html>
The takes come from C:/devtools/voicegen/out (jan1_exorcise, jan1_demon2); each is finished as voice_ship.py does it. Files only: nothing is played."""
import base64, glob, os, subprocess, sys
from concurrent.futures import ProcessPoolExecutor
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import voice_ship as S
F, W, OUT = S.F, sys.argv[1], sys.argv[2]
VOICE = S.OUT

def angel(n): F.write(F.angel(S.take(f'jan1_exorcise/ex_t{n}')), f'{W}/ex_t{n}'); return n
def demon(n):
    x = S.deeper(S.take(f'jan1_demon2/guise_t{n}')); F.write(F.demon(x, clear=S.DEMON['clear']), f'{W}/guise_t{n}'); return n

def today(card, out, at=0.0):
    subprocess.run([F.T.FF, '-y', '-loglevel', 'error', '-ss', str(at), '-i', f'{VOICE}/{card}.ogg', '-b:a', '128k', f'{W}/{out}.mp3'], check=True)
    subprocess.run([F.T.FF, '-y', '-loglevel', 'error', '-ss', str(at), '-i', f'{VOICE}/{card}.ogg', '-ac', '1', '-ar', '22050', f'{W}/{out}.wav'], check=True)

def card(f, name, note): 
    d = base64.b64encode(open(f'{W}/{f}.mp3', 'rb').read()).decode()
    return f'<article class="{"now" if "today" in f else ""}"><h3>{name}</h3><audio controls preload="none" src="data:audio/mpeg;base64,{d}"></audio><small>{note}</small></article>'

if __name__ == '__main__':
    import json
    os.makedirs(W, exist_ok=True)
    nums = lambda p: sorted(int(f.rsplit('_t', 1)[1][:-4]) for f in glob.glob(S.MADE + p + '_t*.wav'))
    A, D = nums('jan1_exorcise/ex'), nums('jan1_demon2/guise')
    with ProcessPoolExecutor(6) as ex: list(ex.map(angel, A)); list(ex.map(demon, D))
    today('round_angel', 'today_angel', json.load(open(VOICE + '/lines.json'))['round_angel'][3] - 0.1); today('guise', 'today_guise')
    a = card('today_angel', 'Today', '"...and hunts its old friends."') + ''.join(card(f'ex_t{n}', f'A{n}', '"...and exorcises its old friends."') for n in A)
    d = card('today_guise', 'Today (take S5)', 'In the game since January 1. I chose it, not you.') + ''.join(card(f'guise_t{n}', f'S{n}', 'Same words.') for n in D if n != 5)
    open(OUT, 'w', encoding='utf-8').write('''<!doctype html><html lang="en"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Two lines to pick by ear</title><style>
body{margin:0 auto;padding:28px clamp(16px,4vw,48px);background:#12131c;color:#ece8df;font:17px/1.5 "Segoe UI",system-ui,sans-serif;max-width:1240px}h1{margin:0 0 4px;font-size:32px}h2{margin:36px 0 4px;font-size:25px}
.A h2,.A h3{color:#ffd166}.D h2,.D h3{color:#ff7a4d}p{margin:2px 0 12px;color:#c9c4ba;max-width:75ch}.g{display:grid;gap:14px;grid-template-columns:repeat(auto-fit,minmax(290px,1fr))}
article{background:#1b1d2a;border-radius:12px;padding:16px;border:2px solid transparent}.now{border-color:#565b78}article h3{margin:0 0 10px;font-size:20px}audio{display:block;width:100%;height:38px}small{display:block;margin-top:8px;color:#b9b4aa;font-size:14px}a{color:#9ecbff}</style>
<h1>Two lines to pick by ear</h1><p>Tell me one letter and number for each, or "redo". The game keeps today's voices until you pick.</p>
<section class="A"><h2>The angel's narrator: "hunts" becomes "exorcises"</h2><p>"Keep hitting a demon until its health is gone. Then it joins us, and exorcises its old friends."</p><div class="g">''' + a + '''</div></section>
<section class="D"><h2>The demon's narrator: Skin Swap</h2><p>"Borrow an angel's face, halo and all. Your blessings look lovely. They don't hurt a fly."</p><div class="g">''' + d + '''</div></section></html>''')
