"""Every finished recording on one page, each over its own clip as on the card (the voice starts half a second in, the clip's sounds step back
while it speaks, the sentence being said is lit): voice_films.py <folder with <id>.mp4 and <id>.jpg> <out.html>
Everything is inside the one file (the app's preview can't load what lies beside a page), so the clips are made small. Nothing is played."""
import sys, os, re, json, html, base64, subprocess, tempfile
from concurrent.futures import ThreadPoolExecutor
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import voice_ship as V
FILMS, PAGE = os.path.abspath(sys.argv[1]), os.path.abspath(sys.argv[2])
read = lambda f: open(f'{V.REPO}/scripts/{f}.gd', encoding='utf-8').read()
names = dict(re.findall(r'"(\w+)": \{"team": "\w+", "label": "([^"]+)"', read('skills')))
pu = read('powerups'); names.update(re.findall(r'"(\w+)": "([^"]+)"', pu[pu.index('const LABELS'):pu.index('}', pu.index('const LABELS'))]))
names.update(round_angel='How to Hunt', round_demon='How to Hide', rest_angel='The last card', rest_demon='The last card')
SETS = [('First round', ['round_%s']), ('Skills', None), ('Power-ups', None), ('', ['rest_%s'])]
IDS = {'angel': ['dash cherub vacuum leap scripture word kick neutralize', 'sense quick_throw quick_skills quick_run'],
       'demon': ['fly minion teleport fire fear pour powder possess', 'fast_hatred fire_burst heal vanish']}
at, words = json.load(open(V.OUT + '/lines.json')), V.words()
TMP = tempfile.mkdtemp()
inside = lambda p, kind: f'data:{kind};base64,' + base64.b64encode(open(p, 'rb').read()).decode()
def small(i):
    if not os.path.exists(f'{FILMS}/{i}.mp4'): return
    run = lambda *a: subprocess.run([V.F.T.FF, '-y', '-loglevel', 'error', *a], check=True)
    run('-i', f'{FILMS}/{i}.mp4', '-vf', 'scale=560:-2', '-c:v', 'libx264', '-crf', '29', '-pix_fmt', 'yuv420p', '-c:a', 'aac', '-b:a', '64k', '-movflags', '+faststart', '-threads', '2', f'{TMP}/{i}.mp4')
    run('-i', f'{FILMS}/{i}.jpg', '-vf', 'scale=560:-2', '-q:v', '5', f'{TMP}/{i}.jpg')
def card(i):
    said = ' '.join(f'<span data-at="{s}">{html.escape(t)}</span>' for s, t in zip(at[i], words[i]))
    pic = f'<video src="{inside(f"{TMP}/{i}.mp4", "video/mp4")}" poster="{inside(f"{TMP}/{i}.jpg", "image/jpeg")}" loop playsinline preload="none"></video>' if os.path.exists(f'{TMP}/{i}.mp4') else '<i class="none">?</i>'
    return f'<article id="{i}"><button aria-label="Play {html.escape(names[i])}">{pic}<b></b></button><h3>{html.escape(names[i])}</h3><p>{said}</p><audio src="{inside(f"{V.OUT}/{i}.ogg", "audio/ogg")}" preload="none"></audio></article>'
with ThreadPoolExecutor(5) as ex: list(ex.map(small, at))
body = ''
for team, title in (('demon', 'Demon: the dark old king (D4.8)'), ('angel', 'Angel: A4')):
    a, b = IDS[team]
    body += f'<section class="{team}"><header><h2>{title}</h2><button class="all">Play all</button></header>'
    for t, ids in (('First round', [f'round_{team}']), ('Skills', a.split()), ('Power-ups', b.split()), ('Last card', [f'rest_{team}'])):
        have = [i for i in ids if i in at]
        if have: body += f'<h4>{t}</h4><div class="g">' + ''.join(map(card, have)) + '</div>'
    body += '</section>'
CSS = '''body{margin:0;padding:28px clamp(16px,4vw,48px) 60px;background:#12131c;color:#ece8df;font:17px/1.5 "Segoe UI",system-ui,sans-serif}h1{margin:0;font-size:32px}.top{margin:4px 0 0;color:#c9c4ba;max-width:72ch}
section{--c:#ffd166}.demon{--c:#ff7a4d}header{display:flex;gap:18px;align-items:center;flex-wrap:wrap;margin:40px 0 0}h2{margin:0;font-size:26px;color:var(--c)}h4{margin:18px 0 8px;font-size:18px;color:#c9c4ba;font-weight:600}
.all{font:inherit;padding:7px 18px;border-radius:9px;border:1px solid var(--c);background:none;color:var(--c);cursor:pointer}.all:hover,.all.on{background:var(--c);color:#12131c}
.g{display:grid;gap:18px;grid-template-columns:repeat(auto-fill,minmax(min(100%,340px),1fr))}article{background:#1b1d2a;border-radius:12px;overflow:hidden;outline:2px solid transparent}article.on{outline-color:var(--c)}
article button{display:block;position:relative;width:100%;padding:0;border:0;background:#000;cursor:pointer;aspect-ratio:16/9}video,.none{display:block;width:100%;height:100%;object-fit:cover}.none{display:grid;place-items:center;font:700 64px/1 "Segoe UI";color:#454964;background:#1f2233}
article button b{position:absolute;inset:0;margin:auto;width:62px;height:62px;border-radius:50%;background:#12131cc9}article button b:after{content:"";position:absolute;left:24px;top:18px;border:13px solid transparent;border-left:20px solid var(--c);border-right:0}
article.on button b{opacity:0}article button:focus-visible,.all:focus-visible{outline:3px solid #fff;outline-offset:-3px}h3{margin:12px 16px 0;font-size:20px}article p{margin:2px 16px 16px;color:#c9c4ba}article.on p span{color:#8d8a90}article.on p span.now{color:#fff}'''
JS = '''let now=null,queue=[];const $=(e,s)=>e.querySelector(s);
function stop(){if(!now)return;const a=now;now=null;clearTimeout(a.t);const v=$(a,'video'),s=$(a,'audio');s.pause();if(v){v.pause();v.load()}a.classList.remove('on');a.querySelectorAll('span').forEach(x=>x.classList.remove('now'))}
function play(a){stop();now=a;a.classList.add('on');const v=$(a,'video'),s=$(a,'audio');if(v){v.currentTime=0;v.volume=1;v.play()}s.currentTime=0;
 a.t=setTimeout(()=>{if(now!==a)return;if(v)v.volume=.35;s.play()},500);
 s.ontimeupdate=()=>{const l=[...a.querySelectorAll('span')];let k=-1;l.forEach((x,i)=>{if(s.currentTime>=+x.dataset.at-.05)k=i});l.forEach((x,i)=>x.classList.toggle('now',i===k&&now===a))};
 s.onended=()=>{if(now!==a)return;if(v)v.volume=1;if(queue.length){a.t=setTimeout(()=>{const n=queue.shift();n.scrollIntoView({block:'center',behavior:'smooth'});play(n)},700)}else{if(!v)stop();else a.querySelectorAll('span').forEach(x=>x.classList.remove('now'));clear()}}}
function clear(){queue=[];document.querySelectorAll('.all').forEach(b=>{b.classList.remove('on');b.textContent='Play all'})}
document.querySelectorAll('article button').forEach(b=>b.onclick=()=>{const a=b.parentElement,same=a===now;clear();same?stop():play(a)});
document.querySelectorAll('.all').forEach(b=>b.onclick=()=>{const on=b.classList.contains('on');clear();stop();if(on)return;b.classList.add('on');b.textContent='Stop';queue=[...b.closest('section').querySelectorAll('article')];play(queue.shift())});'''
open(PAGE, 'w', encoding='utf-8').write(f'<!doctype html><html lang="en"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Tutorial: the finished voices</title><style>{CSS}</style>'
    '<h1>The finished voices</h1><p class="top">Click a picture to hear its card. The voice starts half a second in and the clip gets quieter while it speaks, as in the game. The sentence being said lights up.</p>' + body + f'<script>{JS}</script></html>')
print(PAGE, len(at), 'recordings, %.1f MB' % (os.path.getsize(PAGE) / 1e6))
