"""Fear: "Let out a hellish shriek." Three different takes on it. The shriek itself is as long as today's (0.87 s) and strikes at the same moment;
what is new is that it dies away in a room until 1.9 s, inside the two seconds the angels panic."""
import numpy as np, librosa
from kit import *
from new_skills import sound, BOOK as _B, boomer, embers
BOOK = {}
TAKES = PREV + 'night_dec24/sound_work/takes/'
def fear(id, ver, note):
    def put(f): sound(id, 'round__fear', note, ver, 1.9, 'SFX bright', 2, False, 6.0)(f); BOOK[id] = _B.pop(id); return f
    return put

_t = {}
def take(name, a=0.0, b=None, i=.006, o=.04):
    """a stretch of a take by the voice model (a voice made up from a description, nobody's own), 44.1 kHz"""
    if name not in _t:
        import soxr; x, sr = sf.read(TAKES + name + '.wav'); _t[name] = soxr.resample(x, sr, SR) / np.abs(x).max()
    return cut(_t[name], a, b if b else len(_t[name]) / SR, i, o)

def beat_of(x, lo=60, hi=1500):
    """the phase of the vocal cords, sample by sample (for effects that have to go along with them)"""
    y = librosa.resample(x, orig_sr=SR, target_sr=SR // 2); f, v, p = librosa.pyin(y, fmin=lo, fmax=hi, sr=SR // 2, frame_length=2048, hop_length=128)
    ok = v & np.isfinite(f)
    if not ok.any(): return np.cumsum(np.full(len(x), 200.0)) / SR, np.zeros(len(x))
    at = np.arange(len(f)) * 256; return np.cumsum(np.interp(np.arange(len(x)), at[ok], f[ok])) / SR, np.interp(np.arange(len(x)), at, ok.astype(float))

def torn(x, rng, deep=.6, rasp=60, rasp_deep=.5, drive=2.0, lo=60, hi=1500):
    """a throat that tears: every second and third beat of the vocal cords stronger (what a real scream does when it breaks), a flutter of 40 to
    110 a second over it (the roughness that makes a scream alarming), a little overdrive"""
    ph, v = beat_of(x, lo, hi); n = len(x); s = slow(rng, n, 5); w = np.clip(.5 + .5 * s, 0, 1)
    sub = 1 + deep * v * (np.cos(np.pi * ph) * w + .6 * np.cos(TAU * ph / 3) * (1 - w))
    fl = np.cumsum(rasp * 2 ** (.45 * slow(rng, n, 7))) / SR; r = 1 - rasp_deep * (.5 + .5 * np.sin(TAU * fl)) ** 1.5
    y = x * sub * r; return warm(y / (np.abs(y).max() + 1e-9), drive)

def shake(y, rng, sec, hz, deep):
    """everything trembles together `hz` times a second for the first `sec` seconds: roughness, the thing that makes a scream a scream"""
    n = len(y); fl = np.cumsum(hz * 2 ** (.35 * slow(rng, n, 6))) / SR; d = deep * np.clip((sec - np.arange(n) / SR) / .25, 0, 1)
    return y * (1 - d * (.5 + .5 * np.sin(TAU * fl)) ** 1.2)[:, None]

def tail_of(y, sec, size, damp, seed, wet, low=120):
    r = room(y, sec, size, damp, .012, seed, low); return r[:len(y)] * wet

@fear('fear_1', 'A', 'THE DAMNED. Three people scream at once, their throats tearing, and under them the same scream two octaves down, out of something huge. A drum hits you in the chest, then the crypt keeps ringing.')
def _():
    rng = np.random.default_rng(666); s = 1.9; m = Mix(s); d = .90
    one = take('scream_b_t7', .05, .05 + d, .004, .12); two = take('scream_a_t3', .08, .08 + d, .004, .15); three = take('scream_b_t1', .03, .03 + d, .004, .15)
    bend = lambda pts, x: speed(np.pad(x, (0, SR // 3)), curve(pts, int(d * SR), 'pitch'))
    one = bend([(0, .8), (.10, 1.12), (.45, 1.08), (d, .8)], one); two = bend([(0, .72), (.13, 1.22), (.4, 1.15), (d, .62)], two); three = bend([(0, .9), (.2, 1.31), (.5, 1.26), (d, .9)], three)
    e = curve([(0, .5), (.03, 1), (.5, .95), (d, 0)], int(d * SR))
    for x, lv, pan, at, r in ((one, -15, -.35, 0, 75), (two, -16.5, .4, .012, 58), (three, -19, .05, .03, 92)):
        k = min(len(x), len(e)); m.layer(torn(x[:k] * e[:k], rng, .55, r, .5, 2.2), lv, at, pan)
    low = rubber(two, -24, 1.0); k = min(len(low), len(e)); m.layer(torn(low[:k] * e[:k], rng, .7, 38, .6, 3.0, 50, 500), -17, 0, -.1)
    mid = rubber(one, -11.5, 1.0); k = min(len(mid), len(e)); m.layer(torn(mid[:k] * e[:k], rng, .6, 47, .6, 2.6, 60, 800), -19, .006, .25)
    m.layer(hiss(rng, d, [(2700, .5, e[:int(d * SR)]), (6200, .5, .35 * e[:int(d * SR)])]) * (1 - .6 * (.5 + .5 * np.sin(TAU * 66 * T(d)))), -27)
    m.layer(boomer(1.2, 130, 31, .09, .3, 1.6, at=.72), -17)
    dry = shake(m.y, rng, .9, 64, .78); y = dry + tail_of(dry, 2.4, 15, 3300, 13, .55)
    return fades(warm(norm(y, 1), 1.35), .002, .55)

@fear('fear_2', 'B', 'THE BEAST. Not a scream but a roar: something the size of a barn opens its mouth right behind you. Wet, deep, with the chest rattling in it, and a hoarse shriek that breaks out on top.')
def _():
    rng = np.random.default_rng(667); s = 1.9; m = Mix(s); d = .93; n = int(d * SR); e = curve([(0, .5), (.028, 1), (.2, .92), (.5, .8), (d, 0)], n)
    mouth = [(0, 'AH'), (.06, 'AE'), (.4, 'AH'), (d, 'OO')]
    for size, p, lv, pan, ro in ((.56, [(0, 62), (.1, 104), (.45, 84), (d, 41)], -15.5, -.3, .95), (.70, [(0, 92), (.12, 158), (.5, 126), (d, 60)], -17, .35, .9), (.86, [(0, 150), (.14, 260), (.45, 205), (d, 95)], -20, 0, .9)):
        x = throat(rng, curve(p, n, 'pitch') * 2 ** (.10 * slow(rng, n, 9)), mouth, d, size, e, .16, ro, .85, .5, 5200, width=.9)
        fl = np.cumsum(27 * 2 ** (.4 * slow(rng, n, 6))) / SR; m.layer(warm(norm(x * (1 - .55 * (.5 + .5 * np.sin(TAU * fl)) ** 1.3), 1), 3.0), lv, 0, pan)
    beast = rubber(take('scream_d_t1', .3, 1.35, .004, .1), -15, 1.12)[:n]; m.layer(torn(beast * e[:len(beast)], rng, .7, 33, .55, 2.6, 50, 500), -16.5, 0, .1)
    top = speed(np.pad(take('scream_c_t6', .12, 1.1, .004, .1), (0, SR // 3)), curve([(0, .6), (.16, 1.25), (.5, 1.1), (d, .5)], n, 'pitch')); q = curve([(0, 0), (.09, .4), (.2, 1), (.5, .8), (d, 0)], n)[:len(top)]
    m.layer(torn(top[:n] * q, rng, .8, 82, .7, 3.0), -20, 0, -.15)
    m.layer(hiss(rng, d, [(420 * 2 ** (.4 * slow(rng, n, 7)), .7, e), (1900, .6, .5 * e), (5200, .6, .16 * e)]) * (1 + .5 * slow(rng, n, 28)), -23)
    m.layer(boomer(1.3, 105, 27, .12, .4, 1.6, at=.6), -17)
    b = speed(rec('**/Solo Contrabass/Pizz/*_E0_v3_rr1.wav'), curve([(0, .95), (.9, .62)], int(1.2 * SR))); m.layer(warm(b[:int(1.2 * SR)] * np.exp(-T(1.2)[:len(b[:int(1.2 * SR)])] / .5), 3), -25)
    dry = shake(m.y, rng, .93, 41, .62); y = dry + tail_of(dry, 2.0, 19, 1900, 17, .5, 60)
    return fades(warm(norm(y, 1), 1.4), .002, .55)

@fear('fear_3', 'C', 'THE STRINGS. Every nerve at once: a dozen violins scrape a cluster of wrong notes upward, a bagpipe squeals, an organ leans on the lowest keys and a cymbal is torn open. No voice at all. All real instruments.')
def _():
    rng = np.random.default_rng(668); s = 1.9; m = Mix(s); d = .95; n = int(d * SR); e = curve([(0, .55), (.02, 1), (.5, .95), (d, 0)], n)
    base = {'C6': 84, 'A5': 81, 'E5': 76, 'G5': 79}
    for k in range(12):
        nm = ['C6', 'A5', 'G5', 'E5'][k % 4]; x = rec(f'**/Arco Vib/*_{nm}_f.wav')[int(rng.uniform(.25, .9) * SR):]; goal = 85.5 + k * .93 + rng.uniform(-.2, .2)
        c = curve([(0, goal - base[nm] - rng.uniform(5, 9)), (rng.uniform(.10, .2), goal - base[nm]), (.5, goal - base[nm] + .8), (d, goal - base[nm] - rng.uniform(9, 16))], n); x = speed(x, 2 ** (c / 12))[:n]
        tr = np.cumsum(rng.uniform(11, 15) * np.ones(len(x))) / SR; x = x * (1 - .75 * np.abs(np.sin(np.pi * tr)) ** 6) * e[:len(x)]; m.layer(warm(norm(x, 1), 1.8), -25, rng.uniform(0, .012), rng.uniform(-.9, .9))
    for nm, semis, pan in (('A#4_31', 13, -.5), ('D5_31', 10, .5)):
        x = rec(f'**/bagpipe/**/{nm}.wav')[int(.2 * SR):]; c = curve([(0, semis - 5), (.12, semis), (.55, semis + 1), (d, semis - 12)], n); x = speed(x, 2 ** (c / 12))[:n]; fl = np.cumsum(70 * 2 ** (.3 * slow(rng, len(x), 6))) / SR
        m.layer(warm(norm(x * (1 - .6 * (.5 + .5 * np.sin(TAU * fl))) * e[:len(x)], 1), 2.0), -22, .01, pan)
    for g, f in ((36, 1), (37, 1), (42, 1), (43, 1)):
        q = {36: 'C2', 37: 'C2', 42: 'F#2', 43: 'F#2'}[g]; x = speed(rec(f'**/Pipe Organ/Loud/*_{q}.wav')[int(.3 * SR):], 2 ** ((g - (36 if q == 'C2' else 42)) / 12) * curve([(0, 1), (.6, 1), (1.5, .84)], int(1.5 * SR)))
        m.layer(x[:int(1.5 * SR)] * curve([(0, 0), (.03, 1), (.8, .8), (1.5, 0)], int(1.5 * SR))[:len(x[:int(1.5 * SR)])], -25, 0, (g % 3 - 1) * .4)
    cy = rec('**/Clash Cymbals 1/cymbal_crash1_ff2.wav'); m.layer(speed(cy, .62)[:int(1.6 * SR)] * np.exp(-T(1.6) / .45), -24)
    back = speed(cy, .9)[:int(.5 * SR)][::-1]; m.layer(back * np.linspace(0, 1, len(back)) ** 2, -25, .42)
    m.layer(boomer(1.4, 120, 29, .1, .4, 1.8, at=.7), -16); m.layer(boomer(.9, 90, 30, .07, .25, 1.0, at=.65), -21, .92)
    dry = shake(m.y, rng, .95, 52, .75); y = dry + tail_of(dry, 2.6, 17, 4200, 19, .5)
    return fades(warm(norm(y, 1), 1.35), .002, .55)
