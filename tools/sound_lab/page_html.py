"""The look of the listening page. One file, no internet; the clips lie beside it."""
import html, json
from review_words import G
E = html.escape
CSS = '''
:root{--bg:#15131c;--card:#211d2b;--line:#393247;--text:#f1ecf7;--dim:#b3a9c4;--gold:#f3c65f;--red:#ff7a5c;--pick:#2f5b46;--pickline:#6fd3a0}
*{box-sizing:border-box}html{scroll-padding-top:150px}body{margin:0;background:var(--bg);color:var(--text);font:16px/1.5 "Segoe UI",system-ui,sans-serif;padding-bottom:110px}
main,header{max-width:1060px;margin:0 auto;padding:0 18px}h1{font-size:30px;margin:28px 0 6px;line-height:1.2}h2{font-size:23px;margin:46px 0 4px;color:var(--gold)}h3{font-size:17px;margin:0}p{margin:6px 0;max-width:75ch}.dim{color:var(--dim)}
.bar{position:sticky;top:0;z-index:5;background:var(--bg);border-bottom:1px solid var(--line);padding:10px 0}.bar>div{max-width:1060px;margin:0 auto;padding:0 18px;display:flex;flex-wrap:wrap;gap:8px 22px;align-items:center}
fieldset{border:0;margin:0;padding:0;display:flex;flex-wrap:wrap;gap:6px;align-items:center}legend{float:left;padding:0;margin-right:8px;color:var(--dim)}
.seg label{display:inline-block;cursor:pointer}.seg input{position:absolute;opacity:0}.seg span{display:block;border:1px solid var(--line);border-radius:7px;padding:5px 11px;background:var(--card)}.seg input:checked+span{background:var(--gold);color:#221a05;border-color:var(--gold)}.seg input:focus-visible+span,button:focus-visible,summary:focus-visible,a:focus-visible,textarea:focus-visible{outline:3px solid #8fc7ff;outline-offset:2px}
nav{display:flex;gap:14px;flex-wrap:wrap}a{color:#9fcbff}
.row{background:var(--card);border:1px solid var(--line);border-radius:10px;padding:13px 15px;margin:10px 0}.row header{padding:0;max-width:none;display:flex;gap:4px 12px;flex-wrap:wrap;align-items:baseline}
.ver{display:grid;grid-template-columns:104px 1fr 92px;gap:12px;align-items:center;padding:7px 0;border-top:1px solid var(--line)}.row header+.ver{margin-top:9px}
button{font:inherit;color:inherit;cursor:pointer}.play{border:1px solid var(--line);background:#2d273b;border-radius:8px;padding:8px 0;font-weight:600;width:100%}.play:hover{border-color:var(--gold)}.play.on{background:var(--red);color:#250a03;border-color:var(--red)}
.want{display:flex;gap:8px;align-items:center;justify-content:flex-end;cursor:pointer;padding:6px 0;white-space:nowrap}.want input{width:20px;height:20px;accent-color:var(--pickline);margin:0}.row.done{border-color:var(--pickline)}
.neither{display:flex;justify-content:flex-end;border-top:1px solid var(--line);padding-top:3px}
.foot{position:fixed;bottom:0;left:0;right:0;background:#0f0d15;border-top:1px solid var(--line);z-index:6}.foot>div{max-width:1060px;margin:0 auto;padding:11px 18px;display:flex;gap:14px;align-items:center;flex-wrap:wrap}.big{background:var(--gold);color:#221a05;border:0;border-radius:8px;padding:10px 18px;font-weight:700}
textarea{width:100%;background:#0f0d15;color:var(--text);border:1px solid var(--line);border-radius:8px;padding:10px;font:14px/1.45 Consolas,monospace}
details{margin:14px 0}summary{cursor:pointer;padding:8px 0;font-weight:600}.wrap{overflow-x:auto}table{border-collapse:collapse;width:100%;font-size:14px;min-width:820px}th,td{text-align:left;padding:5px 9px;border-bottom:1px solid var(--line);vertical-align:top}th{color:var(--dim);font-weight:600}td.n{text-align:right;font-variant-numeric:tabular-nums}td .play{padding:3px 0;width:62px}
.v-new{color:var(--gold)}.v-good{color:var(--pickline)}.v-plain{color:var(--red)}
.cards{display:grid;gap:8px;margin-top:10px}.card{display:grid;grid-template-columns:1fr 92px 92px 92px;gap:8px;align-items:center;border-top:1px solid var(--line);padding:8px 0}.card q{quotes:none}
@media(max-width:640px){.ver{grid-template-columns:88px 1fr}.ver .want{grid-column:1/-1;justify-content:flex-start}.card{grid-template-columns:repeat(3,1fr)}.card q{grid-column:1/-1}.bar{position:static}html{scroll-padding-top:10px}}
'''
JS = '''
const au=new Audio();let on=null;const $=(s,e=document)=>[...e.querySelectorAll(s)];const val=n=>document.querySelector(`input[name=${n}]:checked`).value;
function stop(){au.pause();if(on){on.classList.remove('on');on.textContent=on.dataset.t;on=null}}
au.onended=stop;au.onerror=()=>{if(on){const b=on;stop();b.textContent='missing'}};
document.addEventListener('click',e=>{const b=e.target.closest('.play');if(!b)return;const same=b===on;stop();if(same)return;let src=b.dataset.src,v=1;
 if(b.dataset.files){const c=val('ch'),f=JSON.parse(b.dataset.files),a=JSON.parse(b.dataset.at);src=f[c];if(val('lv')==='real')v=Math.min(1,Math.pow(10,(a[c]-TOP)/20))}
 b.dataset.t=b.dataset.t||b.textContent;on=b;b.classList.add('on');b.textContent='Stop';au.src=src;au.volume=v;au.play().catch(()=>{})});
$('input[name=ch],input[name=lv]').forEach(i=>i.addEventListener('change',stop));
const KEY='hh-sound-picks-dec24';let saved={};try{saved=JSON.parse(localStorage.getItem(KEY)||'{}')}catch(e){}
function gather(){const L=[],P={};let n=0;$('.row[data-id]').forEach(r=>{const c=$('.want input:checked',r).map(i=>i.value);r.classList.toggle('done',c.length>0);if(c.length){n++;P[r.dataset.id]=c;L.push(r.dataset.title+': '+c.join(' or ')+'   ['+r.dataset.id+']')}});
 const t=document.getElementById('note').value.trim();P._note=t;try{localStorage.setItem(KEY,JSON.stringify(P))}catch(e){}
 document.getElementById('out').value=(L.length?'My sound picks:\\n'+L.join('\\n'):'')+(t?'\\n\\nNotes: '+t:'');document.getElementById('n').textContent=n+' of '+$('.row[data-id]').length+' picked'}
$('.row[data-id]').forEach(r=>$('.want input',r).forEach(i=>{i.checked=(saved[r.dataset.id]||[]).includes(i.value);i.addEventListener('change',()=>{if(i.checked)$('.want input',r).forEach(o=>{if(o!==i&&(i.value==='neither'||o.value==='neither'))o.checked=false});gather()})}));
document.getElementById('note').value=saved._note||'';document.getElementById('note').addEventListener('input',gather);
document.getElementById('copy').addEventListener('click',async e=>{gather();const o=document.getElementById('out');let ok=false;try{await navigator.clipboard.writeText(o.value);ok=true}catch(x){o.focus();o.select();try{ok=document.execCommand('copy')}catch(y){}}e.target.textContent=ok?'Copied':'Select the text below and copy it';setTimeout(()=>e.target.textContent='Copy my picks',2500)});gather();
'''
def want(v, text=None): return f'<label class="want"><input type="checkbox" value="{E(v)}">{E(text or "I want it")}</label>'
def build(secs, voices, table):
    top = max(v['at']['game'] for s in secs for r in s['rows'] for v in r['versions']); H = []
    for s in secs:
        H.append(f'<section id="{s["key"]}"><h2>{E(s["title"])}</h2><p class="dim">{E(s["text"])}</p>')
        for r in s['rows']:
            D = [(v, b - a) for v, a, b in r['nums'] if abs(b - a) >= .75]; loud = ('' if r['silent'] else 'The new one' + ('s are' if len(r['nums']) > 1 else ' is') + ' as loud in the game.' if not D else 'In the game ' + ' and '.join(f'{v} is {abs(d):.0f} dB {"louder" if d > 0 else "softer"}' for v, d in D) + ' than this.')
            H.append(f'<div class="row" data-id="{E(r["id"])}" data-title="{E(r["title"], True)}"><header><h3>{E(r["title"])}</h3><span class="dim">{E(r["when"])}</span></header>')
            for v in r['versions']:
                t = v['label'] == 'Today'; H.append(f'<div class="ver"><button class="play" data-files=\'{E(json.dumps(v["files"]), True)}\' data-at=\'{json.dumps(v["at"])}\' aria-label="Play {E(r["title"], True)}, {v["label"]}">&#9654; {v["label"]}</button><div>{"<span class=dim>As it is in the game now." + (" " + E(loud) if loud else "") + "</span>" if t else E(v["note"])}</div>{want("old", "Keep it") if t else want(v["label"])}</div>')
            H.append(f'<div class="neither">{want("neither", "None of them" if len(r["versions"]) > 1 else "Leave it silent")}</div></div>')
        H.append('</section>')
    H.append('<section id="voices"><h2>The Tutorial\'s voices</h2><p class="dim">Same two speakers, same words, same timing. <b>A</b>: the same takes, only treated anew. <b>B</b>: A, with the flattest lines spoken again by the same voice; cards without a B are the same in both. These play without the game\'s effects, as in the game, so the two switches at the top don\'t touch them.</p><p class="dim">What the numbers said. Demon: 6 to 14 dB more at 2.5 to 10 kHz than a natural voice has (that is the tinny part), and electronic copies of the voice running 17 and 23 ms behind it, which gives every word the same hollow ring (the robotic part). Both are gone. Angel: a bump at 1 to 2 kHz, a hole at 300 Hz and a room without any low end; now evened out, in a warmer stone room.</p>')
    for who, title, cards in voices:
        H.append(f'<div class="row" data-id="voice_{who}" data-title="{E(title, True)}"><header><h3>{E(title)}</h3></header>')
        for v, t in (('old', 'Today'), ('A', 'A'), ('B', 'B')): H.append(f'<div class="ver"><b>{t}</b><div class="dim">{ {"old": "As it is in the game now.", "A": "Same takes, warmer: a new treatment.", "B": "A, plus the flat lines spoken again: " + ", ".join(c[0].replace("_", " ") for c in cards if "B" in c[2]) + "."}[v]}</div>{want(v, "Keep it" if v == "old" else None)}</div>')
        H.append(f'<div class="neither">{want("neither", "None of them")}</div><div class="cards">')
        for id, words, v in sorted(cards, key=lambda c: 'B' not in c[2]):
            H.append(f'<div class="card"><q>{E(words)}</q>' + ''.join(f'<button class="play" data-src="{v[k]}" aria-label="Play {k}: {E(words[:40], True)}">&#9654; {k}</button>' if k in v else '<span></span>' for k in ('Today', 'A', 'B')) + '</div>')
        H.append('</div></div>')
    H.append('</section><section id="review"><h2>The review: every sound in the game</h2><p class="dim">%d sounds, music left out, as they are today and as they arrive through the game\'s own effects. The yardstick is the 50 blessing sounds you like: nine in ten of them fill at least 9 of 27 pitch bands and keep changing color. Full = bands that sound at once. Moves = how much the color changes in a twentieth of a second (dB). Loud = as the ear weighs it (LUFS, higher is louder).</p>' % len(table))
    for g in ('round', 'skill', 'taunt_angel', 'taunt_demon', 'world', 'minigame', 'prop', 'blessing'):
        T = [t for t in table if t[0] == g]; weak = sum(t[5] in ('new', 'plain') and bool(t[6]) for t in T)
        H.append(f'<details{" open" if g == "round" else ""}><summary>{E(G[g])} ({len(T)})</summary><div class="wrap"><table><thead><tr><th>Play</th><th>Sound</th><th>Where</th><th>Length</th><th>Loud</th><th>Full</th><th>Moves</th><th>Starts in</th><th>Top</th><th>Verdict</th></tr></thead><tbody>')
        for _, n, wh, a, b, v, why, f in T:
            word = {'new': 'New version above', 'good': 'Good', 'fine': 'Fine', 'plain': 'Plain'}[v]
            H.append(f'<tr><td><button class="play" data-src="{f}" aria-label="Play {E(n, True)}">&#9654;</button></td><td>{E(n.replace("_", " "))}</td><td>{E(wh)}</td><td class="n">{a["seconds"]:.2f} s</td><td class="n">{b["loud"]:.0f}</td><td class="n">{a["full"]:.0f}</td><td class="n">{a["moves"]:.1f}</td><td class="n">{a["attack_ms"]:.0f} ms</td><td class="n">{b["top_khz"]:.1f} kHz</td><td><span class="v-{v}">{word}</span>{": " + E(why) if why else ""}</td></tr>')
        H.append('</tbody></table></div></details>')
    H.append('</section>')
    radio = lambda n, L: ''.join(f'<label><input type="radio" name="{n}" value="{v}"{" checked" if i == 0 else ""}><span>{t}</span></label>' for i, (v, t) in enumerate(L))
    return f'''<!DOCTYPE html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Halos &amp; Horns: sounds, old and new</title><style>{CSS}</style></head><body>
<header><h1>Sounds, old and new</h1><p>Press play, tick what you want, then copy your picks at the bottom and send them. Nothing in the game has changed yet.</p>
<p class="dim">Claude can't hear these. Every new version was built and chosen by measurement: how full it is, how it moves, how rough, how loud. Your ears decide.</p>
<p class="dim">Why so many sound low-res: the game sends nearly every sound through an effects channel that takes away everything above about 3 kHz, and the sounds are made at half the usual resolution to begin with. The blessings go through the same channel and still sound good, because they are full and never stand still. So the new ones are built that way too, at full resolution, and meant for the clear channel (the same room, nothing taken away; so far only the band's trumpet uses it).</p></header>
<div class="bar"><div><nav><a href="#fear">Fear</a><a href="#skills">Skills</a><a href="#taunts">Taunts</a><a href="#others">Others</a><a href="#voices">Voices</a><a href="#review">Review</a></nav>
<fieldset class="seg"><legend>Heard</legend>{radio('ch', [('game', 'As in the game'), ('dull', 'All muffled'), ('clear', 'All clear')])}</fieldset>
<fieldset class="seg"><legend>Loudness</legend>{radio('lv', [('same', 'Matched'), ('real', 'As in the game')])}</fieldset></div></div>
<main><p class="dim"><b>As in the game</b>: today's sound through today's muffled channel, the new one through the clear channel. <b>All muffled</b>: the new ones through today's channel as well. <b>All clear</b>: today's sound through the clear channel too, so you hear how much the channel alone does.</p>{"".join(H)}
<h2 id="picks">Your picks</h2><p><label for="note">Anything to add</label></p><textarea id="note" rows="3"></textarea><p><label for="out">The text to send</label></p><textarea id="out" rows="10" readonly></textarea></main>
<div class="foot"><div><button class="big" id="copy">Copy my picks</button><span id="n" class="dim" aria-live="polite"></span><a href="#picks">Add a note</a></div></div>
<script>const TOP={top};{JS}</script></body></html>'''
