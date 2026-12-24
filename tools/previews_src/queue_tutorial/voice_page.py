"""Ted's second voice page (the deeper demons, and A4 even from the first word): voice_page.py <folder with the mp3s> <out.html>"""
import base64, sys
I, OUT = sys.argv[1], sys.argv[2]
au = lambda n: f'<audio controls preload="none" src="data:audio/mpeg;base64,{base64.b64encode(open(f"{I}/{n}.mp3", "rb").read()).decode()}"></audio>'
ROWS = [('The voice you heard, going down', 'The same recording every time, only lower. The deeper it goes, the harder it is to understand.',
         [('D4.0', 'As you heard it', 51), ('D4.1', 'A touch deeper', 32), ('D4.2', 'Deeper', 26), ('D4.3', 'Much deeper', 16), ('D4.4', 'Cavernous', 18), ('D4.5', 'Clearly too deep', 12)]),
        ('New recordings of the ancient giant', 'New takes that speak more clearly, then lowered. They stay about as clear as D4.0 even far down.',
         [('D4.6', 'Growling giant, deeper', 42), ('D4.7', 'Growling giant, much deeper', 44), ('D4.8', 'Dark old king, deeper', 55), ('D4.9', 'Dark old king, much deeper', 42)])]
def card(n, t, w): return (f'<article><h3><b>{n}</b> {t}</h3>{au(n.replace(".", "_"))}<div class="m"><i style="width:{w}%"></i></div><small>Word check: {w} of 100 words</small></article>')
demon = ''.join(f'<h3 class="r">{t}</h3><p>{d}</p><div class="g">{"".join(card(*c) for c in cs)}</div>' for t, d, cs in ROWS)
open(OUT, 'w', encoding='utf-8').write('''<!doctype html><html lang="en"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Tutorial voices, round 2</title><style>
body{margin:0;padding:28px clamp(16px,4vw,48px);background:#12131c;color:#ece8df;font:17px/1.5 "Segoe UI",system-ui,sans-serif;max-width:1240px}h1{margin:0 0 4px;font-size:32px}
h2{margin:36px 0 4px;font-size:25px}.D h2,.D b{color:#ff7a4d}.A h2,.A b{color:#ffd166}p{margin:2px 0 12px;color:#c9c4ba;max-width:75ch}.r{margin:24px 0 0;font-size:20px}
.g{display:grid;gap:14px;grid-template-columns:repeat(auto-fit,minmax(300px,1fr))}article{background:#1b1d2a;border-radius:12px;padding:16px}article h3{margin:0 0 10px;font-size:19px}
audio{display:block;width:100%;height:38px}.m{height:5px;border-radius:3px;background:#343749;margin:12px 0 4px}.m i{display:block;height:100%;border-radius:3px;background:#ff7a4d}small{color:#b9b4aa;font-size:14px}</style>
<h1>Tutorial voices, round 2</h1><p>Pick a demon by its number. Each one says the same words: the lines you know, plus the one for Hellfire.</p>
<section class="D"><h2>Demon: how deep?</h2><p>The word check is a simple speech program. It is good for comparing two voices, but your ears decide.</p>''' + demon + '''</section>
<section class="A"><h2>Angel: A4, fixed</h2><p>"Throw the book at them" now has the same reverb as the rest.</p><div class="g">
<article><h3><b>New</b> Even from the first word</h3>''' + au('A4_new') + '''</article><article><h3><b>Before</b> As you heard it</h3>''' + au('A4_old') + '''</article></div></section></html>''')
