"""The four wooden cutouts (scripts/cutout_props.gd): draws them, traces what is sawn out, and writes
    assets/textures/cutouts/paint.png   the paint, four figures in quarters of the sheet, its colors run on past where it ends
    assets/textures/cutouts/mask.png    red: how much paint is left there (0.5: its edge), green: gold leaf, blue: what stands up off the board (an ink line, the edge of a coat)
    scripts/cutout_outlines.gd          each board's outline and its triangles, in the drawing's units
Everything here is our own drawing. Run: python tools/make_cutout_sheet.py [folder to work in]
It needs numpy, scipy, Pillow and Chrome (which draws the SVG, without a window). x runs right, y down, 0..500 by 0..590; the ground is GROUND."""
import math, os, re, subprocess, sys, tempfile
import numpy as np
from PIL import Image
from scipy import ndimage as nd

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
WORK = os.path.abspath(sys.argv[1]) if len(sys.argv) > 1 else tempfile.mkdtemp()
CHROME = "C:/Program Files/Google/Chrome/Application/chrome.exe"
W, H = 500, 590             # the drawing
CELL, K = 1024, 1.82        # a quarter of the sheet, and how many of its pixels a unit is
LEFT, TOP = 57, 4           # where the drawing's 0, 10 lies in its quarter
Y0 = 10
ORDER = ["angel_medieval", "angel_modern", "demon_medieval", "demon_modern"]
INK = "#2b160c"
GOLD = '<linearGradient id="gold" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#f7dc7a"/><stop offset=".45" stop-color="#d9a52c"/><stop offset=".6" stop-color="#f3d469"/><stop offset="1" stop-color="#b57f1a"/></linearGradient>'
WORN = '<filter id="worn" x="0" y="0" width="1" height="1"><feTurbulence type="fractalNoise" baseFrequency=".035 .012" numOctaves="4" seed="7" result="n"/><feColorMatrix in="n" type="matrix" values="0 0 0 0 0  0 0 0 0 0  0 0 0 0 0  0 0 0 -16 6.1" result="m"/><feComposite in="SourceGraphic" in2="m" operator="out"/></filter>'
OUT = {}


def mirror(s, cx=250):
    return f'<g transform="translate({2*cx} 0) scale(-1 1)">{s}</g>'


# ---------------------------------------------------------------- medieval: oak, egg paint, thick dark lines, gold leaf
def feather(l, w):
    return f'M0 -7Q{l*.5:.0f} {-w} {l-w*.8:.0f} {-w}Q{l+w*.35:.0f} {-w*.8:.0f} {l+w*.35:.0f} 0Q{l+w*.35:.0f} {w*.8:.0f} {l-w*.8:.0f} {w}Q{l*.5:.0f} {w} 0 7Z'


ROWS = [(296, 206, 9, 178, 20, -66, 14.6, '#2f6f8f'), (292, 212, 8, 128, 17, -62, 15.6, '#efe3c4'), (290, 214, 7, 86, 13, -58, 17, '#c9402f'), (288, 216, 5, 50, 10, -50, 22, '#e3b04b')]


def fan(r, look):
    x, y, n, l, w, a0, da, c = r
    return ''.join(f'<g transform="translate({x} {y+i*5}) rotate({a0+da*i:.1f})">' + look(l*(1-.018*i*i/2), w, c) + '</g>' for i in reversed(range(n)))


wing = ''.join(fan(r, lambda l, w, c: f'<path d="{feather(l,w)}" fill="{c}" stroke="{INK}" stroke-width="4.5"/><path d="M{l*.45:.0f} 0H{l*.86:.0f}" stroke="{INK}" stroke-width="2.5"/>') for r in ROWS)
board = fan(ROWS[0], lambda l, w, c: f'<path d="{feather(l,w)}" stroke-width="20" stroke-linejoin="round" stroke="#000"/>')
rays = ''.join(f'<path d="M236 118L{236+66*math.cos(k*.2618):.0f} {118+66*math.sin(k*.2618):.0f}"/>' for k in range(24))
OUT['angel_medieval'] = dict(worn=True,
    shape='''<circle cx="236" cy="118" r="76"/><path d="M190 172Q170 210 176 300L150 548Q150 566 170 566H332Q350 566 348 546L318 300Q330 220 292 172Z"/><path d="M280 190L420 150L400 330L300 360Z"/>''' + board + '''<path d="M196 124L30 62Q8 58 8 88Q8 118 34 116L200 158Z"/><path d="M204 190Q132 176 112 122" fill="none" stroke="#000" stroke-width="60" stroke-linecap="round"/>''',
    art=wing + f'''<circle cx="236" cy="118" r="70" fill="url(#gold)" stroke="{INK}" stroke-width="5"/><g stroke="#8a5d12" stroke-width="3">{rays}</g>
 <path d="M200 176Q176 220 184 300L158 556H340L310 300Q318 216 282 176Z" fill="#efe3c4" stroke="{INK}" stroke-width="6"/>
 <path d="M196 300L186 552M222 306L218 552M250 306L254 552M282 300L298 552" stroke="#a9875a" stroke-width="5" fill="none"/><path d="M160 530H338V556H158Z" fill="url(#gold)" stroke="{INK}" stroke-width="5"/>{''.join(f'<circle cx="{176+k*24}" cy="543" r="5" fill="#a3261d"/>' for k in range(7))}
 <path d="M184 290Q246 312 312 290L314 312Q246 336 181 312Z" fill="#a3261d" stroke="{INK}" stroke-width="5"/><path d="M262 316Q276 370 262 420M250 318Q250 372 238 412" stroke="#a3261d" stroke-width="9" fill="none"/>
 <path d="M200 178Q240 206 282 178L286 200Q240 228 196 200Z" fill="url(#gold)" stroke="{INK}" stroke-width="5"/>
 <path d="M206 72Q178 92 184 140Q170 160 190 172Q204 164 200 146L204 104ZM268 78Q300 96 294 140Q312 160 290 176Q276 166 280 148L272 104Z" fill="#b8752a" stroke="{INK}" stroke-width="5"/>
 <path d="M200 100Q200 62 238 62Q276 62 274 108Q274 162 232 164Q196 158 200 100Z" fill="#f0c9a0" stroke="{INK}" stroke-width="5"/><path d="M198 98Q206 56 242 58Q278 62 276 104Q258 92 250 74Q232 98 198 98Z" fill="#b8752a" stroke="{INK}" stroke-width="5"/>
 <path d="M206 112Q214 104 224 111M238 112Q250 104 260 113" fill="none" stroke="{INK}" stroke-width="4"/><ellipse cx="216" cy="117" rx="4" ry="5" fill="{INK}"/><ellipse cx="249" cy="118" rx="4" ry="5" fill="{INK}"/><path d="M228 114Q220 130 230 133" fill="none" stroke="{INK}" stroke-width="3.5"/><ellipse cx="208" cy="138" rx="13" ry="12" fill="#d9705a"/><ellipse cx="256" cy="137" rx="10" ry="9" fill="#d9705a" opacity=".8"/>
 <path d="M212 141L42 82Q20 60 12 66Q8 88 14 110Q26 116 42 100L208 154Z" fill="url(#gold)" stroke="{INK}" stroke-width="5"/><ellipse cx="17" cy="88" rx="8" ry="22" fill="#6b3f10" stroke="{INK}" stroke-width="4"/>
 <path d="M204 190Q132 176 112 122" fill="none" stroke="{INK}" stroke-width="44" stroke-linecap="round"/><path d="M204 190Q132 176 112 122" fill="none" stroke="#2f6f8f" stroke-width="34" stroke-linecap="round"/><path d="M124 142L97 153" stroke="{INK}" stroke-width="15"/><path d="M124 142L97 153" stroke="url(#gold)" stroke-width="9"/><path d="M94 96Q104 84 118 94Q132 108 124 122Q108 132 98 118Z" fill="#f0c9a0" stroke="{INK}" stroke-width="4.5"/>''')
bat = f'<path d="M286 238Q330 96 460 60Q440 108 474 138Q436 152 462 204Q418 200 424 256Q376 236 366 294Q330 270 300 306Z" fill="#6f2a1c" stroke="{INK}" stroke-width="6"/><path d="M292 246Q350 130 456 66M298 262Q370 180 468 140M304 276Q372 220 456 200M306 290Q350 256 420 250" stroke="{INK}" stroke-width="4" fill="none"/>'
batwood = '<path d="M280 238Q330 90 466 52Q446 108 482 138Q442 152 470 210Q424 206 430 264Q380 244 368 304L300 320Z"/>'
OUT['demon_medieval'] = dict(worn=True,
    shape='''<path d="M164 160Q120 60 168 16Q200 36 206 84H294Q300 36 332 16Q380 60 336 160Q390 250 380 330Q372 440 332 470L352 566H148L168 470Q128 440 120 330Q110 250 164 160Z"/>''' + batwood + mirror(batwood) + '''<path d="M62 560L52 150L18 150L22 60H40V112H52V50H70V112H82V60H100L104 150L74 150L86 560Z"/><path d="M340 470Q430 490 440 400Q400 396 446 350Q486 396 464 404Q466 530 340 510Z"/><path d="M70 330Q60 270 130 250L160 300Z"/>''',
    art=bat + mirror(bat) + f'''<path d="M58 556L56 146H66L80 556Z" fill="#7b7466" stroke="{INK}" stroke-width="5"/><path d="M22 64H38V116H52V54H68V116H82V64H98L98 144H24Z" fill="#7b7466" stroke="{INK}" stroke-width="5"/>
 <path d="M336 486Q444 506 452 392" fill="none" stroke="{INK}" stroke-width="24"/><path d="M336 486Q444 506 452 392" fill="none" stroke="#b8361f" stroke-width="14"/><path d="M420 402L448 352L480 402Q450 390 420 402Z" fill="#b8361f" stroke="{INK}" stroke-width="5"/>
 <path d="M172 430L158 548H214L226 470H274L286 548H342L328 430Z" fill="#5c4a2a" stroke="{INK}" stroke-width="6"/><path d="M176 460l10 14l8-16l10 16l9-14M292 460l10 14l8-16l8 14M172 496l10 14l8-16l10 16l9-14M292 496l10 14l8-16l12 14" fill="none" stroke="{INK}" stroke-width="4"/><path d="M154 546H216L222 562H146ZM284 546H346L354 562H278Z" fill="#231812" stroke="{INK}" stroke-width="4"/><path d="M186 548V562M314 548V562" stroke="#8d8272" stroke-width="4"/>
 <path d="M170 176Q116 250 126 334Q136 454 250 460Q364 454 374 334Q384 250 330 176Z" fill="#b8361f" stroke="{INK}" stroke-width="7"/>
 <ellipse cx="204" cy="280" rx="26" ry="22" fill="#f3e4b8" stroke="{INK}" stroke-width="5"/><ellipse cx="296" cy="280" rx="26" ry="22" fill="#f3e4b8" stroke="{INK}" stroke-width="5"/><circle cx="212" cy="284" r="9" fill="{INK}"/><circle cx="288" cy="284" r="9" fill="{INK}"/><path d="M174 250Q204 238 232 262M326 250Q296 238 268 262" stroke="{INK}" stroke-width="8" fill="none"/><path d="M250 290Q228 326 250 330Q272 326 250 290" fill="#8f2413" stroke="{INK}" stroke-width="4"/>
 <path d="M156 344Q250 384 344 344Q344 432 250 436Q156 432 156 344Z" fill="#2a0d08" stroke="{INK}" stroke-width="6"/><path d="M166 350l12 26l12-19l13 26l13-20l14 25l14-20l15 24l13-22l14 21l12-24l14 18l12-25" fill="#f3e4b8" stroke="{INK}" stroke-width="3.5"/><path d="M206 416Q250 380 294 416Q276 434 250 434Q224 434 206 416Z" fill="#d86a4a"/>
 <circle cx="152" cy="370" r="6" fill="url(#gold)" stroke="{INK}" stroke-width="3"/><circle cx="348" cy="370" r="6" fill="url(#gold)" stroke="{INK}" stroke-width="3"/>
 <path d="M172 118Q126 66 166 22Q180 72 216 92ZM328 118Q374 66 334 22Q320 72 284 92Z" fill="#d8c390" stroke="{INK}" stroke-width="6"/><path d="M148 62l22 2M154 84l28-2M352 62l-22 2M346 84l-28-2" stroke="{INK}" stroke-width="4"/>
 <path d="M168 118L128 104L166 156ZM332 118L372 104L334 156Z" fill="#b8361f" stroke="{INK}" stroke-width="5"/><path d="M170 130Q176 78 250 78Q324 78 330 130Q334 196 250 204Q166 196 170 130Z" fill="#c4442a" stroke="{INK}" stroke-width="6"/>
 <ellipse cx="216" cy="126" rx="20" ry="17" fill="#f3e4b8" stroke="{INK}" stroke-width="5"/><ellipse cx="284" cy="126" rx="20" ry="17" fill="#f3e4b8" stroke="{INK}" stroke-width="5"/><circle cx="222" cy="130" r="7" fill="{INK}"/><circle cx="290" cy="122" r="7" fill="{INK}"/><path d="M190 104Q214 92 238 112M310 104Q286 92 262 112" stroke="{INK}" stroke-width="7" fill="none"/><path d="M250 130Q240 152 250 154Q262 152 250 130" fill="#8f2413" stroke="{INK}" stroke-width="3.5"/>
 <path d="M192 158Q250 188 308 158Q296 186 250 188Q204 186 192 158Z" fill="#2a0d08" stroke="{INK}" stroke-width="5"/><path d="M232 178Q230 226 250 230Q272 226 268 178Z" fill="#d86a4a" stroke="{INK}" stroke-width="4.5"/><path d="M250 184V214" stroke="{INK}" stroke-width="3"/><path d="M200 165l7 13l8-9M300 165l-7 13l-8-9" fill="#f3e4b8" stroke="{INK}" stroke-width="3"/>
 <path d="M150 262Q76 268 72 318" fill="none" stroke="{INK}" stroke-width="36" stroke-linecap="round"/><path d="M150 262Q76 268 72 318" fill="none" stroke="#b8361f" stroke-width="25" stroke-linecap="round"/><path d="M48 310Q46 292 66 292Q92 294 94 316Q92 338 68 338Q50 336 48 310ZM60 306h30M60 318h30" fill="#b8361f" stroke="{INK}" stroke-width="4.5"/>''')
# ---------------------------------------------------------------- contemporary: jigsawn plywood, house paint, no outlines, a few brush lines
stars = ''.join(f'<path transform="translate({x} {y}) rotate({r})" d="M0 -13L4 -4L13 -4L6 2L9 12L0 6L-9 12L-6 2L-13 -4L-4 -4Z"/>' for x, y, r in ((206, 412, 8), (262, 380, -12), (320, 430, 14), (182, 446, -6), (236, 468, 18), (286, 330, 0)))
OUT['angel_modern'] = dict(worn=False, base='#f4f1ea',
    shape='''<path d="M176 196Q110 90 34 116Q4 180 36 236Q28 276 66 300Q74 340 122 336Q160 340 186 300ZM324 196Q390 90 466 116Q496 180 464 236Q472 276 434 300Q426 340 378 336Q340 340 314 300Z"/><circle cx="250" cy="160" r="98"/><path d="M184 236Q250 262 316 236L372 520Q376 566 330 566H170Q124 566 128 520Z"/><path d="M296 266Q360 250 340 206L296 200Z"/><g stroke="#000" stroke-width="13" stroke-linejoin="round"><path d="M204 262Q128 300 138 356Q150 380 178 366L214 324Z"/><path d="M296 268Q372 290 352 330Q320 330 300 310Z"/></g><path d="M340 316Q352 262 312 230" fill="none" stroke="#000" stroke-width="53"/>''',   # (both sleeves lie on the board, not past its edge)
    art='''<path d="M176 200Q112 100 40 122Q14 180 44 234Q36 274 72 294Q82 332 124 328Q158 330 184 296ZM324 200Q388 100 460 122Q486 180 456 234Q464 274 428 294Q418 332 376 328Q342 330 316 296Z" fill="#fff"/><path d="M46 232Q96 246 150 226M74 292Q118 288 162 256M454 232Q404 246 350 226M426 292Q382 288 338 256" fill="none" stroke="#a9cfe4" stroke-width="9" stroke-linecap="round"/>
 <path d="M188 240Q250 262 312 240L366 522Q368 560 330 560H170Q132 560 134 522Z" fill="#7cc4e8"/><path d="M134 522L138 502Q160 520 182 502Q204 520 228 502Q250 520 272 502Q296 520 318 502Q340 520 362 502L366 522Q368 560 330 560H170Q132 560 134 522Z" fill="#fff"/><g fill="#ffd23f">''' + stars + '''</g>
 <path d="M154 176Q146 72 250 66Q354 72 346 176Q352 214 326 232H174Q148 214 154 176Z" fill="#8a4b2a"/><circle cx="250" cy="166" r="80" fill="#e9b48a"/><path d="M170 164Q168 86 250 82Q332 86 330 164Q300 160 276 120Q236 160 170 164Z" fill="#8a4b2a"/>
 <path d="M192 172Q207 154 222 172M268 172Q283 154 298 172" fill="none" stroke="#3a2016" stroke-width="8" stroke-linecap="round"/><circle cx="188" cy="196" r="15" fill="#ee7f74"/><circle cx="310" cy="192" r="13" fill="#ee7f74"/><path d="M214 204Q248 238 280 206Q250 212 214 204Z" fill="#8c2430"/>
 <path d="M204 262Q128 300 138 356Q150 380 178 366L214 324Z" fill="#5fb0d8"/><path d="M296 268Q372 290 352 330Q320 330 300 310Z" fill="#5fb0d8"/><path d="M340 316Q352 262 312 230" fill="none" stroke="#5fb0d8" stroke-width="40"/><path d="M326 243L309 227" stroke="#fff" stroke-width="42"/><path d="M264 212Q254 200 270 194L308 190Q326 196 320 218Q306 238 284 230Q262 228 264 212Z" fill="#e9b48a"/><path d="M270 206L296 204M270 217L296 216" stroke="#c98a62" stroke-width="5" stroke-linecap="round"/>''')
hands = ''.join(f'<g transform="translate({c} 0) scale({k} 1)"><path d="M0 184L-52 118M0 184L-66 154M0 184L-62 188M0 186L-44 212" stroke="#e2372b" stroke-width="20" stroke-linecap="round"/><circle cx="4" cy="184" r="24" fill="#e2372b"/><path d="M4 182L58 168" stroke="#e2372b" stroke-width="22" stroke-linecap="round"/><path d="M-14 170L-34 145M-18 180L-46 166" stroke="#b3231c" stroke-width="5" stroke-linecap="round"/></g>' for c, k in ((98, 1), (402, -1)))
OUT['demon_modern'] = dict(worn=False, base='#e2372b',
    shape='''<path d="M156 132Q96 92 116 26Q160 40 192 80Q250 60 308 80Q340 40 384 26Q404 92 344 132Q372 190 340 246L352 520Q356 566 330 566H170Q144 566 148 520L160 246Q128 190 156 132Z"/><path d="M152 176Q112 116 60 104Q26 120 34 160Q20 176 40 196Q30 214 56 224Q70 280 160 330Z"/><path d="M348 176Q388 116 440 104Q474 120 466 160Q480 176 460 196Q470 214 444 224Q430 280 340 330Z"/><path d="M340 500Q440 520 446 430L416 428L460 370L492 434L468 432Q470 566 340 546Z"/>''',
    art='''<path d="M340 512Q452 530 456 424" fill="none" stroke="#b3231c" stroke-width="22"/><path d="M424 428L460 378L486 430Z" fill="#2b2430"/><path d="M160 134Q104 96 120 34Q160 48 190 86ZM340 134Q396 96 380 34Q340 48 310 86Z" fill="#ffd23f"/><path d="M123 60L142 52M128 84L160 68M377 60L358 52M372 84L340 68" stroke="#e79a1b" stroke-width="9"/>
 <path d="M172 250L154 522Q152 560 176 560H232L238 500H262L268 560H324Q348 560 346 522L328 250Z" fill="#e2372b"/><path d="M200 300Q250 270 300 300Q318 420 250 452Q182 420 200 300Z" fill="#ff8a3c"/><path d="M212 346Q250 330 288 346M206 384Q250 368 294 384M218 420Q250 406 282 420" stroke="#e2632b" stroke-width="8" fill="none" stroke-linecap="round"/><path d="M154 534H234L232 560H176Q152 560 154 534ZM346 534H266L268 560H324Q348 560 346 534Z" fill="#2b2430"/>
 <path d="M152 168Q148 76 250 72Q352 76 348 168Q350 262 250 266Q150 262 152 168Z" fill="#e2372b"/>
 <path d="M172 316Q74 280 92 200" fill="none" stroke="#c42a21" stroke-width="36" stroke-linecap="round"/><path d="M328 316Q426 280 408 200" fill="none" stroke="#c42a21" stroke-width="36" stroke-linecap="round"/>''' + hands + '''
 <ellipse cx="212" cy="150" rx="30" ry="34" fill="#fff"/><ellipse cx="288" cy="150" rx="30" ry="34" fill="#fff"/><circle cx="224" cy="160" r="13" fill="#2b2430"/><circle cx="276" cy="160" r="13" fill="#2b2430"/><path d="M176 122Q200 98 236 124M324 122Q300 98 264 124" stroke="#2b2430" stroke-width="13" stroke-linecap="round" fill="none"/>
 <path d="M186 200Q250 226 314 200Q306 246 250 248Q194 246 186 200Z" fill="#5a0f1c"/><path d="M218 226Q250 212 282 226Q290 300 250 306Q210 300 218 226Z" fill="#ff8fa3"/><path d="M250 228V280" stroke="#e0637c" stroke-width="7" stroke-linecap="round"/><path d="M200 206L212 226L224 211M300 206L288 226L276 211" fill="#fff"/>''')


# ---------------------------------------------------------------- drawn by Chrome
def shots(jobs, k):   # [(name, what is in the svg)] at k pixels a unit > {name: an RGBA array}
    ps, out = [], {}
    for name, inner in jobs:
        f = os.path.join(WORK, name)
        with open(f + ".html", "w") as h:
            h.write(f'<body style="margin:0;background:transparent"><svg xmlns="http://www.w3.org/2000/svg" style="display:block" viewBox="0 0 {W} {H}" width="{W*k}" height="{H*k}"><defs>{GOLD}{WORN}</defs>{inner}</svg>')
        ps.append(subprocess.Popen([CHROME, "--headless=new", "--mute-audio", "--no-first-run", f"--user-data-dir={f}_profile", "--default-background-color=00000000", "--force-device-scale-factor=1",
            f"--window-size={W*k},{H*k}", "--hide-scrollbars", f"--screenshot={f}.png", "file:///" + (f + ".html").replace("\\", "/")], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, creationflags=0x08000000))
        if len(ps) % 4 == 0:
            [p.wait(90) for p in ps]
    [p.wait(90) for p in ps]
    for name, _ in jobs:
        im = Image.open(os.path.join(WORK, name + ".png")).convert("RGBA")
        assert im.size == (W*k, H*k), (name, im.size)
        out[name] = np.asarray(im, np.float32) / 255.0
    return out


def only(art, keep):   # the drawing in black, what keep() says in white
    def one(m):
        return 'opacity="1"' if m[0].startswith("opacity") else ("#ffffff" if keep(m[0]) else "#000000")
    return re.sub(r'url\(#gold\)|#[0-9a-fA-F]{6}\b|#[0-9a-fA-F]{3}\b|opacity="[^"]*"', one, art)


# ---------------------------------------------------------------- the outline
OT = 8   # pixels a unit it is traced at


def trace(m):   # loops of the line where m crosses 0.5: [[x, y], ...] in units
    m = np.pad(m, 1)
    a, b, c, d = m[:-1, :-1] > .5, m[:-1, 1:] > .5, m[1:, 1:] > .5, m[1:, :-1] > .5
    ys, xs = np.nonzero(~((a == b) & (b == c) & (c == d)))
    nxt = {}
    def cut(p, q):
        u, v = float(m[p[1], p[0]]), float(m[q[1], q[0]])
        t = (.5 - u) / (v - u)
        return (p[0] + (q[0]-p[0])*t, p[1] + (q[1]-p[1])*t)
    for y, x in zip(ys.tolist(), xs.tolist()):
        p = [(x, y), (x+1, y), (x+1, y+1), (x, y+1)]
        v = [m[q[1], q[0]] > .5 for q in p]
        cross = [(i, v[i]) for i in range(4) if v[i] != v[(i+1) % 4]]   # (going round; v[i]: leaving the inside)
        ent = [i for i, s in cross if not s]
        for i, s in cross:   # (from where the edge of the wood comes in to where it goes out, the inside on one hand always)
            if s:
                j = min(ent, key=lambda e: (i - e) % 4)
                e = lambda n: (min(p[n], p[(n+1) % 4]), max(p[n], p[(n+1) % 4]))
                nxt[e(i)] = e(j)
    loops, left = [], set(nxt)
    while left:
        k0 = k = left.pop()
        lp = []
        while True:
            lp.append(cut(*k))
            k = nxt[k]
            if k == k0:
                break
            left.discard(k)
        loops.append((np.array(lp) - .5) / OT)
    return loops


def area(p):
    x, y = p[:, 0], p[:, 1]
    return float(np.sum(x*np.roll(y, -1) - np.roll(x, -1)*y)) / 2


def simple(p, tol):   # Douglas-Peucker on a loop, from its two points furthest apart
    def go(i, j):
        if j <= i + 1:
            return []
        a, b = p[i], p[j % len(p)]
        q = p[i+1:j]
        ab = b - a
        L = math.hypot(*ab)
        dist = np.abs((q - a) @ np.array([-ab[1], ab[0]])) / L if L > 1e-9 else np.hypot(*(q - a).T)
        k = int(np.argmax(dist))
        return [] if dist[k] <= tol else go(i, i+1+k) + [i+1+k] + go(i+1+k, j)
    s = int(np.argmin(p[:, 1]))
    p = np.roll(p, -s, 0)
    f = int(np.argmax(np.hypot(*(p - p[0]).T)))
    return p[[0] + go(0, f) + [f] + go(f, len(p))]


def ears(loops):   # triangles of an outline (loops[0]) with holes: ear clipping, the holes let in by a slit
    P = [tuple(q) for l in loops for q in l]
    at, idx = 0, []
    for l in loops:
        idx.append(list(range(at, at+len(l))))
        at += len(l)
    cr = lambda a, b, c: (b[0]-a[0])*(c[1]-a[1]) - (b[1]-a[1])*(c[0]-a[0])
    poly = idx[0] if area(np.array(loops[0])) > 0 else idx[0][::-1]
    holes = [h if area(np.array(loops[n+1])) < 0 else h[::-1] for n, h in enumerate(idx[1:])]
    def crosses(a, b, c, d):
        return cr(a, b, c)*cr(a, b, d) < 0 and cr(c, d, a)*cr(c, d, b) < 0
    for n, h in enumerate(holes):
        rest = [e for r in [poly] + holes[n:] for e in zip(r, r[1:]+r[:1])]
        best = min(((math.dist(P[i], P[j]), i, j) for i in poly for j in h if not any(crosses(P[i], P[j], P[a], P[b]) for a, b in rest)))
        i, j = poly.index(best[1]), h.index(best[2])
        poly = poly[:i+1] + h[j:] + h[:j+1] + poly[i:]
    out = []
    while len(poly) > 3:
        best = None
        for k in range(len(poly)):
            i, j, l = poly[k-1], poly[k], poly[(k+1) % len(poly)]
            A, B, C = P[i], P[j], P[l]
            if cr(A, B, C) <= 1e-9:
                continue
            if any(q not in (i, j, l) and cr(A, B, P[q]) >= 0 and cr(B, C, P[q]) >= 0 and cr(C, A, P[q]) >= 0 and P[q] not in (A, B, C) for q in poly):
                continue
            ab, bc, ca = math.dist(A, B), math.dist(B, C), math.dist(C, A)
            fat = cr(A, B, C) / max(ab, bc, ca)**2   # (the roundest first: no fans of splinters)
            if best is None or fat > best[0]:
                best = (fat, k, (i, j, l))
        assert best, "no ear left"
        out.append(best[2])
        poly.pop(best[1])
    return out + [tuple(poly)]


def main():
    os.makedirs(WORK, exist_ok=True)
    big = shots([(n + "_shape", f'<g fill="#000">{OUT[n]["shape"]}</g>') for n in ORDER], OT)
    paint, mask = np.zeros((2*CELL, 2*CELL, 3), np.float32), np.zeros((CELL, CELL, 3), np.float32)
    lines = []
    SS = 4
    jobs = []
    for n in ORDER:
        o = OUT[n]
        jobs += [(n + "_art", o["art"]), (n + "_ink", only(o["art"], lambda c: c.lower() == INK)), (n + "_gold", only(o["art"], lambda c: c == "url(#gold)"))]
        if o["worn"]:
            jobs.append((n + "_worn", f'<g filter="url(#worn)">{o["art"]}</g>'))
    pics = shots(jobs, SS)
    # where each pixel of a quarter lies in the drawing
    gx, gy = np.meshgrid((np.arange(CELL) + .5 - LEFT) / K, (np.arange(CELL) + .5 - TOP) / K + Y0)
    def take(im, blur):   # (a picture at SS pixels a unit, onto a quarter of the sheet)
        im = nd.gaussian_filter(im, blur * SS / K) if blur else im
        return nd.map_coordinates(im, [gy*SS - .5, gx*SS - .5], order=1, mode="constant")
    for i, n in enumerate(ORDER):
        o = OUT[n]
        wood = big[n + "_shape"][..., 3]
        # slivers of daylight nobody could saw are filled up, and lone chips dropped
        lab, cnt = nd.label(wood < .5)
        for h in range(1, cnt + 1):
            at = lab == h
            if at.sum() < 260 * OT * OT and not at[0].any():
                wood = np.where(nd.binary_dilation(at, iterations=2), 1.0, wood)
        lab, cnt = nd.label(wood > .5)
        sizes = nd.sum(wood > .5, lab, range(1, cnt + 1))
        wood = np.where((lab == 1 + int(np.argmax(sizes))) | (nd.binary_dilation(lab == 1 + int(np.argmax(sizes)), iterations=2)), wood, 0.0)
        soft = nd.gaussian_filter(wood, 0.9 * OT)   # (a saw turns no sharper than its blade is wide)
        loops = sorted((l for l in trace(soft) if abs(area(l)) > 60), key=lambda l: -abs(area(l)))
        loops = [simple(l, .22) for l in loops]
        assert all(area(l) * area(loops[0]) < 0 for l in loops[1:]), "a second board"
        tris = ears([l.tolist() for l in loops])
        lines.append(f'\t"{n}": {{\n\t\t"loops": [' + ", ".join("[" + ", ".join(f"{v:.1f}" for q in l for v in q) + "]" for l in loops) + "],\n\t\t\"tris\": [" + ", ".join(str(v) for t in tris for v in t) + "]},")
        print(n, [len(l) for l in loops], "points,", len(tris), "triangles")
        # the paint
        art = pics[n + "_art"]
        al = art[..., 3]
        full = np.stack([take(art[..., c] * al, .35) for c in range(3)] + [take(al, .35)], -1)
        if o["worn"]:
            left = take(pics[n + "_worn"][..., 3], .9)
            hard = full[..., 3] > .6
            col = full[..., :3] / np.maximum(full[..., 3:], 1e-3)
            _, near = nd.distance_transform_edt(~hard, return_indices=True)   # (beyond where the paint ends its color runs on)
            col = np.where(hard[..., None], col, col[near[0], near[1]])
        else:
            base = np.array([int(o["base"][k:k+2], 16) / 255 for k in (1, 3, 5)], np.float32)
            col = full[..., :3] + base * (1 - full[..., 3:])
            left = np.ones((CELL, CELL), np.float32)
        gold = take(pics[n + "_gold"][..., 0] * pics[n + "_gold"][..., 3], .5)
        if o["worn"]:
            up = take(pics[n + "_ink"][..., 0] * pics[n + "_ink"][..., 3], .5)
        else:   # (one coat over another: a low ridge where the upper ends)
            lum = nd.gaussian_filter(col, (1.0, 1.0, 0))
            up = np.clip(np.sqrt(sum(nd.sobel(lum[..., c], 0)**2 + nd.sobel(lum[..., c], 1)**2 for c in range(3))) * .9, 0, 1)
        y, x = (i // 2), (i % 2)
        paint[y*CELL:(y+1)*CELL, x*CELL:(x+1)*CELL] = col
        h2 = CELL // 2
        for c, v in enumerate((left, gold, up)):
            mask[y*h2:(y+1)*h2, x*h2:(x+1)*h2, c] = v.reshape(h2, 2, h2, 2).mean((1, 3))
    to = lambda a: Image.fromarray((np.clip(a, 0, 1) * 255 + .5).astype(np.uint8))
    d = os.path.join(HERE, "assets/textures/cutouts")
    os.makedirs(d, exist_ok=True)
    to(paint).save(os.path.join(d, "paint.png"), optimize=True)
    to(mask).save(os.path.join(d, "mask.png"), optimize=True)
    with open(os.path.join(HERE, "scripts/cutout_outlines.gd"), "w", newline="\n") as f:
        f.write("# What is sawn out for each wooden cutout (cutout_props.gd). tools/make_cutout_sheet.py writes this file: change the drawing there.\n"
            "# loops: its outline and then its holes, x and y of each corner in the drawing's units (y down); tris: three corners each, counted through all loops.\n"
            f"extends RefCounted\n\n# where the drawing's x 0, y {Y0} lies in its quarter of the sheet, its pixels a unit, and how big a quarter is\n"
            f"const SHEET := {{\"left\": {LEFT}.0, \"top\": {TOP}.0, \"y0\": {Y0}.0, \"k\": {K}, \"cell\": {CELL}.0}}\n"
            f"const ORDER := {str(ORDER).replace(chr(39), chr(34))}\n\nconst BOARDS := {{\n" + "\n".join(lines) + "\n}\n")


main()
