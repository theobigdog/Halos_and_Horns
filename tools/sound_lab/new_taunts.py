"""New versions of the taunts: the same tunes, words and lengths as today's (scripts/angel_taunts.gd, demon_taunts.gd).
A: built (a modeled throat, real instruments).  B: performed by the voice model already on the PC (voices made up from a description, nobody's own),
then fitted to today's tune and length."""
import numpy as np, librosa
from kit import *
from new_skills import sound, BOOK as _B, bell, glint, singers, organ
from new_fear import take, torn
BOOK = {}
def taunt(side, name, ver, note, sec):
    def put(f): id = f'{side}_{name}_{ver}'.lower(); sound(id, f'taunt_{side}__{name}', note, ver, sec, 'SFX bright', 1)(f); BOOK[id] = _B.pop(id); return f
    return put

def pitch_of(x, lo=60, hi=1400):
    y = librosa.resample(x, orig_sr=SR, target_sr=SR // 2); f, v, _ = librosa.pyin(y, fmin=lo, fmax=hi, sr=SR // 2, frame_length=2048, hop_length=256)
    f = f[v & np.isfinite(f)]; return float(np.median(f)) if len(f) else 300.0
def fit(x, semis, mouth, sec):
    """`semis` higher or lower, the mouth (formants) by `mouth` semitones, `sec` long"""
    y = speed(x, 2 ** (mouth / 12)) if mouth else x; return rubber(y, semis - mouth, len(y) / SR / sec, 'preserved')
def rooms(y, sec, size, damp, wet, seed, n=None):
    n = n or len(y); return (y + mono(room(y, sec, size, damp, .008, seed))[:len(y)] * wet)[:n]
def place(m, x, level, at): m.layer(fades(x, .004, .03), level, at)

def lady(rng, *a, **k):
    """an angel's throat: nothing under her own voice, and air on top"""
    a = list(a); return air(highpass(throat(rng, *a, **k), 330, 3), rng, -21)

def pluck(sec, f, rng, bright=.5):
    """a harp string: every partial a hair sharp, the high ones die first, a soft fingertip on it"""
    ks = np.arange(1, 13); B = 3e-4; w = np.abs(np.sin(np.pi * ks * .28)) / ks ** (1.6 - bright)
    y = modes(sec, [(f * k * np.sqrt(1 + B * k * k) * (1 + s * .0004), a, .9 * (262 / f) ** .5 / (1 + .35 * k)) for k, a in zip(ks, w) for s in (-1, 1)], rng); n = len(y)
    return (y + bandpass(rng.standard_normal(n), f, f * 5) * np.exp(-T(sec)[:n] / .004) * .25) * np.clip(np.arange(n) / 30, 0, 1) * np.clip((sec - T(sec)[:n]) / .3, 0, 1)

def whistle(rng, sec, path, air=.10, wob=.004):
    """lips: a nearly pure tone that wavers a little, the breath around it, a chirp where the tongue lets go. path: [(s, Hz)...]"""
    n = int(sec * SR); t = T(sec); f = curve(path, n, 'pitch') * 2 ** (wob * slow(rng, n, 9)) * (1 + .006 * np.sin(TAU * 5.8 * t) * np.clip((t - .12) / .15, 0, 1)); ph = TAU * np.cumsum(f) / SR
    a = np.clip(t / .022, 0, 1) ** .7 * np.clip((sec - t) / .05, 0, 1) * (1 + .08 * slow(rng, n, 14))
    y = (np.sin(ph) + .055 * np.sin(2 * ph + .4) + .018 * np.sin(3 * ph + 1)) * a
    return y + hiss(rng, sec, [(f, .09, 1.6 * a), (f * 1.9, .5, .55 * a), (5200, .6, .22 * a + .8 * np.exp(-t / .012))]) * air

# ---------------------------------------------------------------- angels

@taunt('angel', 'trumpet', 'A', 'The same fanfare played by real trumpets (free recordings), a second and a third player under the long note, in a stone church.', 2.2)
def _():
    rng = np.random.default_rng(1101); s = 2.2; m = Mix(s)
    H = [(55, 'G3'), (60, 'C4'), (65, 'F4'), (68, 'A4'), (69, 'A4'), (72, 'C5')]
    def note(mi, sec, kind):
        have = [x for x in ('F2', 'A2', 'C3', 'D#3', 'F3', 'G3', 'A#3', 'D4', 'F4', 'A4', 'C5')]; best = None
        for off in (0, 12):                                                       # (the sustained set is named an octave lower than it sounds)
            for h in have:
                if (off == 12) == (kind != 'stac'):
                    d = abs(midi(h) + off - mi); best = min(best, (d, h, off)) if best else (d, h, off)
        x = rec(f'**/Trumpet/{kind}/*_{best[1]}_v*.wav'); return speed(x, 2 ** ((mi - midi(best[1]) - best[2]) / 12))[:int(sec * SR)]
    for at, mi in ((0, 67), (.14, 72), (.28, 76)):
        x = note(mi, .16, 'stac'); place(m, x * np.exp(-np.maximum(T(.16)[:len(x)] - .11, 0) / .02), -17, at)
    for mi, lv, pan in ((79, -16, 0), (76, -21, 0), (72, -22, 0)):
        x = note(mi, 1.0, 'susvib'); t = np.arange(len(x)) / SR; place(m, x * curve([(0, .85), (.06, 1), (.2, .8), (.8, 1), (1.0, 0)], len(x)), lv, .42 + rng.uniform(0, .012))
    for k in range(6): m.layer(glint(.9, [1568, 2093, 2349, 2637, 3136][rng.integers(5)], rng, .3), -38, .55 + .13 * k)
    return fades(rooms(mono(m.y), 1.6, 14, 4500, .5, 21), .002, .3)

@taunt('angel', 'laugh', 'A', 'The same falling "ha-ha-ha-ha-haaa", from a modeled throat with breath, a quiver and a smile in it, light bells round it.', 2.4)
def _():
    rng = np.random.default_rng(2202); s = 2.4; m = Mix(s)
    def ha(at, sec, a, b, lv, last=False):
        n = int(sec * SR); t = T(sec); hb = .045
        am = np.clip((t - hb * .7) / .02, 0, 1) * np.clip((sec - t) / (.2 if last else .045), 0, 1); p = curve([(0, a * .93), (hb + .03, a), (sec, b)], n, 'pitch') * (1 + (.018 if last else .006) * np.sin(TAU * 6.2 * t) * np.clip((t - .1) / .15, 0, 1)) * 2 ** (.01 * slow(rng, n, 8))
        v = lady(rng, p, [(0, 'AH'), (sec * .6, 'AH'), (sec, 'EH')], sec, 1.22, am, .07 + .12 * np.exp(-t / .06), .05, 0, .72, 8000)
        h = hiss(rng, sec, [(1350, .4, np.exp(-((t - hb * .6) / .022) ** 2)), (3300, .4, .5 * np.exp(-((t - hb * .6) / .022) ** 2))]); m.layer(v, lv, at); m.layer(h, lv - 13, at)
    for k, (f, lv) in enumerate(((900, -18), (850, -16.5), (810, -17), (770, -18))): ha(k * .18, .155, f * 1.05, f * .88, lv)
    ha(.74, .5, 800, 555, -17.5, True)
    for k in range(9): m.layer(glint(.9, [1047, 1319, 1568, 2093, 2349][rng.integers(5)] * 2, rng, .22), -39, .1 + .13 * k + rng.uniform(0, .05))
    y = mono(m.y); e = np.zeros_like(y); d = int(.21 * SR); e[d:] = lowpass(y[:-d], 3500) * .28
    return fades(rooms(y + e, 1.5, 12, 5200, .42, 22), .002, .3)

@taunt('angel', 'laugh', 'B', 'A real-sounding young woman laughing, performed by the voice model: seven ha\'s that tumble down into a long one.', 2.4)
def _():
    rng = np.random.default_rng(2203); s = 2.4; m = Mix(s); x = take('alaugh_a_t8', .08, 2.42, .01, .06); place(m, fit(x, 2.0, 1.2, 1.82), -16, 0)
    for k in range(9): m.layer(glint(.9, [1047, 1319, 1568, 2093, 2349][rng.integers(5)] * 2, rng, .22), -39, .1 + .15 * k + rng.uniform(0, .05))
    return fades(rooms(mono(m.y), 1.5, 12, 5200, .40, 22), .002, .3)

@taunt('angel', 'choir', 'A', 'Twelve modeled singers instead of eight copies: each with her own throat, her own vibrato, coming in on her own time.', 2.5)
def _():
    rng = np.random.default_rng(3303); s = 2.5; n = int(s * SR); a = curve([(0, 0), (.5, .9), (.9, 1), (1.2, .95), (1.85, 0)], n)
    y = mono(singers(rng, s, [392.0, 523.25, 659.26, 783.99], a, (('OO', 0), ('AH', .2), ('AH', .55), ('OH', .75)), 1.17, 3, .07)); y = y * db(-17 - lab.loud(y, SR)); m = Mix(s); m.add(y); m.layer(glint(1.5, 2093, rng, .5), -34, .62)
    return fades(rooms(mono(m.y), 2.2, 18, 4200, .55, 23), .01, .4)

@taunt('angel', 'choir', 'B', 'Fourteen voices performed by the voice model, women and men, tuned into the same chord.', 2.5)
def _():
    rng = np.random.default_rng(3304); s = 2.5; n = int(s * SR); a = curve([(0, 0), (.45, .9), (.9, 1), (1.2, .95), (1.85, 0)], n); m = Mix(s); src = [('aah_a_t4', .5, 2.7), ('aah_a_t5', .35, 1.5), ('aah_a_t6', .35, 1.4), ('aah_a_t3', .4, 1.5), ('aah_b_t8', 1.5, 3.3), ('aah_b_t5', 1.4, 3.4)]; P = {}
    for k in range(14):
        nm, p, q = src[k % 6]; low = nm == 'aah_b_t5'; f = (196.0, 261.63, 329.63)[k // 6] if low else (392.0, 523.25, 659.26, 783.99)[(k + k // 6) % 4]
        x = take(nm, p, q, .05, .08); P[nm] = P.get(nm) or pitch_of(x); st = 12 * np.log2(f / P[nm]) + rng.normal(0, .06)
        y = fit(x, st, float(np.clip(st * .25, -2.5, 2.5)) + rng.uniform(-.6, .6), 1.9)
        d = int(rng.uniform(0, .05) * SR); y = np.concatenate([np.zeros(d), y])[:n]; m.layer(y * a[:len(y)], -27 if low else -25)
    m.layer(glint(1.5, 2093, rng, .5), -36, .62); return fades(rooms(mono(m.y), 2.2, 18, 4200, .5, 23), .01, .4)

@taunt('angel', 'whistle', 'A', 'The same two notes, but whistled by lips: breath around the tone, a little waver, a chirp as each note starts, in a real room.', 1.5)
def _():
    rng = np.random.default_rng(4404); s = 1.5; m = Mix(s)
    m.layer(whistle(rng, .28, [(0, 1190), (.07, 1330), (.2, 1740), (.28, 1770)]), -17, 0); m.layer(whistle(rng, .52, [(0, 1690), (.05, 1775), (.2, 1740), (.42, 1400), (.52, 1270)]), -16, .34)
    return fades(rooms(mono(m.y), .9, 8, 6500, .4, 24), .002, .25)

@taunt('angel', 'giggle', 'A', 'The same "hee-hee-hee-hee": a small bright throat, each hee starting on breath.', 1.4)
def _():
    rng = np.random.default_rng(5505); s = 1.4; m = Mix(s)
    for k, (f, lv) in enumerate(((1060, -18), (1010, -17), (970, -17.5), (920, -18), (950, -17.5))):
        last = k == 4; sec = .25 if last else .118; n = int(sec * SR); t = T(sec); am = np.clip((t - .018) / .012, 0, 1) * np.clip((sec - t) / (.1 if last else .035), 0, 1)
        v = lady(rng, curve([(0, f * .96), (.045, f * 1.05), (sec, f * (.8 if last else .92))], n, 'pitch') * 2 ** (.012 * slow(rng, n, 9)), [(0, 'EE'), (sec, 'IH')], sec, 1.25, am, .03 + .05 * np.exp(-t / .04), .06, 0, .7, 9000)
        m.layer(highpass(v, 700, 3), lv, k * .14); m.layer(hiss(rng, sec, [(2700, .35, np.exp(-((t - .015) / .014) ** 2)), (5200, .5, .4 * np.exp(-((t - .015) / .014) ** 2))]), lv - 11, k * .14)
    for k in range(5): m.layer(glint(.7, [2093, 2637, 3136, 4186][rng.integers(4)], rng, .16), -40, .15 + .13 * k)
    return fades(rooms(mono(m.y), .9, 8, 6500, .3, 25), .002, .22)

@taunt('angel', 'giggle', 'B', 'A real-sounding giggle, performed by the voice model: five quick, breathy hee\'s.', 1.4)
def _():
    rng = np.random.default_rng(5506); s = 1.4; m = Mix(s); x = take('agig_b_t1', .0, .78, .004, .06); place(m, fit(x, 6.5, 2.0, .98), -16.5, 0)
    for k in range(5): m.layer(glint(.7, [2093, 2637, 3136, 4186][rng.integers(4)], rng, .16), -40, .15 + .13 * k)
    return fades(rooms(mono(m.y), .9, 8, 6500, .3, 25), .002, .22)

SONG = list(zip((0, .24, .48, .66, .88), (.24, .24, .18, .22, .56), (783.99, 659.26, 880.0, 783.99, 659.26)))
def harp(m, rng):
    for (at, _, f) in SONG: m.layer(pluck(1.3, f / 2, rng, .7), -30, at); m.layer(pluck(1.2, f / 4, rng, .3), -38, at)
def flat(x, most=.8):
    """the slides inside a sung piece ironed out (most of them), so it can be put on a note"""
    y = librosa.resample(x, orig_sr=SR, target_sr=SR // 2); f, v, _ = librosa.pyin(y, fmin=60, fmax=1400, sr=SR // 2, frame_length=2048, hop_length=128); ok = v & np.isfinite(f)
    if ok.sum() < 5: return x
    c = np.interp(np.arange(len(x)), np.arange(len(f))[ok] * 256, f[ok]); c = np.clip(gaussian_filter1d(np.log2(np.median(f[ok]) / c), 400) * most, -.3, .3); return speed(x, 2 ** c)
def syllables(name, cuts, most=.8):
    """the pieces of a take between the times in `cuts`, with the pitch of each"""
    x = take(name); P = [flat(x[int(a * SR):int(b * SR)], most) for a, b in zip(cuts, cuts[1:])]; return [(p, pitch_of(p)) for p in P]

@taunt('angel', 'sing_song', 'A', 'The same tune, "la-la-la-la-laaa", with a tongue on every l, the notes sliding into each other like a real singer\'s, and a proper harp.', 2.3)
def _():
    rng = np.random.default_rng(6606); s = 2.3; m = Mix(s); sec = 1.45; n = int(sec * SR); t = T(sec)
    pts = []; mouth = []; am = np.ones(n)
    for k, (at, d, f) in enumerate(SONG):
        pts += [(at + (.035 if k else 0), f * (1 if k else .94)), (at + d - .03, f * (.985 if k == 4 else 1))]; mouth += [(max(at - .012, 0), 'N'), (at + .035, 'N'), (at + .085, 'AH'), (at + d - .05, 'AH')]
        am *= 1 - .62 * np.exp(-((t - at - .012) / .022) ** 2)
    v = lady(rng, curve(pts, n, 'pitch') * (1 + .016 * np.sin(TAU * 5.7 * t) * np.clip((t - 1.0) / .2, 0, 1)) * 2 ** (.008 * slow(rng, n, 7)), mouth, sec, 1.2, am * np.clip(t / .03, 0, 1) * np.clip((sec - t) / .2, 0, 1), .07, .04, 0, .68, 8500)
    m.layer(v, -16); harp(m, rng); return fades(rooms(mono(m.y), 1.2, 10, 5500, .36, 26), .002, .3)

@taunt('angel', 'sing_song', 'B', 'The same tune sung by the voice model, note by note, with the harp.', 2.3)
def _():
    rng = np.random.default_rng(6607); s = 2.3; m = Mix(s); S_ = syllables('ala_a_t7', (.0, .31, .58, .98, 1.22, 1.95)); order = (0, 1, 3, 2, 4)
    for (at, d, f), k in zip(SONG, order):
        x, p = S_[k]; st = 12 * np.log2(f / p); y = fit(x, st, float(np.clip(st * .3, -2, 3)), d + .035); m.layer(fades(y, .012, .05 if k != 4 else .18), -16.5, at)
    harp(m, rng); return fades(rooms(mono(m.y), 1.2, 10, 5500, .36, 26), .002, .3)

def gliss(m, rng):
    for k, f in enumerate((523.25, 587.33, 659.26, 783.99, 880.0, 1046.5, 1174.7, 1318.5)): m.layer(pluck(1.1, f, rng, .6), -26, .5 + k * .045)
    m.layer(glint(1.1, 2093, rng, .4), -28, .86)
    for k in range(4): m.layer(glint(.7, [2093, 2637, 3136, 4186][rng.integers(4)], rng, .2), -37, .9 + .09 * k)

@taunt('angel', 'signature', 'A', '"Ha-HA!" from a modeled throat with a real push of breath, then a proper harp running up to a bell.', 2.0)
def _():
    rng = np.random.default_rng(7707); s = 2.0; m = Mix(s)
    for at, sec, p, lv in ((0, .18, [(0, 600), (.06, 640), (.18, 690)], -18.5), (.235, .37, [(0, 860), (.07, 985), (.2, 940), (.37, 780)], -15)):
        n = int(sec * SR); t = T(sec); am = np.clip((t - .03) / .015, 0, 1) * np.clip((sec - t) / (.05 if at == 0 else .13), 0, 1)
        m.layer(lady(rng, curve(p, n, 'pitch') * 2 ** (.01 * slow(rng, n, 8)) * (1 + .012 * np.sin(TAU * 6 * t) * np.clip((t - .15) / .1, 0, 1)), [(0, 'AH'), (sec, 'AH')], sec, 1.2, am, .06 + .13 * np.exp(-t / .05), .08, 0, .62, 9000), lv, at)
        m.layer(hiss(rng, sec, [(1300, .4, np.exp(-((t - .025) / .018) ** 2)), (3400, .4, .6 * np.exp(-((t - .025) / .018) ** 2))]), lv - 11, at)
    gliss(m, rng); return fades(rooms(mono(m.y), 1.2, 10, 5500, .34, 27), .002, .3)

@taunt('angel', 'signature', 'B', '"Ah-HA!" shouted in triumph by the voice model, then the harp and the bell.', 2.0)
def _():
    rng = np.random.default_rng(7708); s = 2.0; m = Mix(s); place(m, fit(take('asig_b_t8', .03, .86, .004, .05), 0, 0, .70), -15, 0)
    gliss(m, rng); return fades(rooms(mono(m.y), 1.2, 10, 5500, .34, 27), .002, .3)

# ---------------------------------------------------------------- demons

def cave(y, wet=.34, seed=31):
    """where every demon taunt is: a slap off the far wall and a small stone room"""
    e = np.zeros_like(y); d = int(.13 * SR); e[d:] = lowpass(y[:-d], 2600) * .22; return rooms(y + e, .9, 9, 3200, wet, seed)

def demon(rng, sec, p, mouth, am, rough=.38, sub=.3, size=.80, breath=.05, bright=5200, vib=0.0):
    """a big throat, with a smaller false one rattling along an octave below"""
    n = int(sec * SR); t = T(sec); f = curve(p, n, 'pitch') * 2 ** (.02 * slow(rng, n, 7)) * (1 + vib * np.sin(TAU * 5.4 * t) * np.clip((t - .15) / .2, 0, 1)); a = np.asarray(am)
    y = norm(throat(rng, f, mouth, sec, size, a, breath, rough, sub, .56, bright), 1) + .4 * norm(throat(rng, f / 2, mouth, sec, size * .8, a, .02, min(rough * 1.5, 1), .5, .5, 2400), 1)
    return air(warm(norm(y, 1), 1.7), rng, -22)
def huff(rng, sec, at, lv, m, hz=900):
    t = T(.09); m.layer(hiss(rng, .09, [(hz, .5, np.exp(-((t - .035) / .02) ** 2)), (2600, .5, .5 * np.exp(-((t - .035) / .02) ** 2))]), lv, at)
def edge(rng, y, *a): return air(torn(y, rng, *a), rng, -23)
def shape(sec, a, r): t = T(sec); return np.clip(t / a, 0, 1) ** .8 * np.clip((sec - t) / r, 0, 1)

@taunt('demon', 'laugh', 'A', 'The same "Mwahahahahaaa!", from a throat the size of a barrel with a second, false one rattling under it. Every ha a little different.', 3.03)
def _():
    rng = np.random.default_rng(6815); s = 3.03; m = Mix(s); g = .44
    m.layer(demon(rng, g, [(0, 82), (.15, 98), (g, 114)], [(0, 'M'), (.12, 'M'), (.19, 'OO'), (.27, 'AH'), (g, 'AH')], shape(g, .04, .07) * curve([(0, .5), (.14, .6), (.25, 1), (g, 1)], int(g * SR))), -18); t = .5
    for k in range(7):
        x = k / 6; f = (100 + 58 * x) * rng.uniform(.97, 1.03); d = .165 - .022 * x
        huff(rng, .09, t - .02, -30 + 3 * x, m); m.layer(demon(rng, d, [(0, f * .98), (.035, f * 1.08), (d, f * .86)], [(0, 'AH'), (d * .7, 'AH'), (d, 'UH')], shape(d, .014, .045), .35 + .15 * rng.random()), -20 + 4 * x, t + .02); t += .2 - .05 * x
    d = .92; huff(rng, .09, t - .01, -25, m)
    m.layer(demon(rng, d, [(0, 160), (.11, 196), (.42, 178), (d, 86)], [(0, 'AH'), (.62, 'AH'), (d, 'OH')], shape(d, .02, .3), .55, .5, vib=.045), -15, t + .03)
    return fades(cave(mono(m.y)), .002, .3)

@taunt('demon', 'laugh', 'B', 'A real-sounding villain\'s laugh performed by the voice model, dropped to the depths, with a growl torn into it.', 3.03)
def _():
    rng = np.random.default_rng(6816); s = 3.03; m = Mix(s)
    a = fit(take('dlaugh_a_t7', .06, 1.28, .01, .1), -17.5, -6.5, .52); b = fit(take('dlaugh_a_t7', 1.64, 4.76, .01, .15), -15.5, -6.5, 2.12)
    y = np.zeros(int(s * SR)); y[:len(a)] += a / np.abs(a).max() * .8; i = int(.54 * SR); y[i:i + len(b)] += b / np.abs(b).max() * curve([(0, .7), (1.2, 1), (2.1, 1)], len(b))
    m.layer(edge(rng, y, .45, 31, .22, 1.8, 50, 400), -16); return fades(cave(mono(m.y)), .002, .3)

@taunt('demon', 'whistle', 'A', 'The same "hey, over here!" on two fingers: sharp, breathy, with a real wall to bounce off.', 1.17)
def _():
    rng = np.random.default_rng(6877); s = 1.17; m = Mix(s)
    m.layer(whistle(rng, .19, [(0, 860), (.09, 1310), (.19, 1370)], .2, .008), -17, .015); m.layer(whistle(rng, .46, [(0, 950), (.10, 1400), (.32, 1360), (.46, 1120)], .2, .008), -15.5, .265); return fades(cave(warm(norm(mono(m.y), 1), 1.4), .4), .002, .22)

@taunt('demon', 'wolf_whistle', 'A', 'The same low "wheet-wheeooo": whistled through big wet lips, breath and all.', 1.64)
def _():
    rng = np.random.default_rng(7032); s = 1.64; m = Mix(s)
    m.layer(whistle(rng, .40, [(0, 430), (.06, 412), (.40, 1060)], .24, .01), -17, .015); m.layer(whistle(rng, .75, [(0, 540), (.12, 1090), (.24, 1065), (.75, 325)], .24, .01), -15.5, .465); return fades(cave(warm(norm(mono(m.y), 1), 1.4), .4), .002, .25)

CHANT = [(123.5, .17, -20), (123.5, .23, -18.5), (103.8, .30, -19), (138.6, .18, -18.5), (123.5, .23, -19), (103.8, .50, -16.5)]
@taunt('demon', 'nyah', 'A', 'The same playground chant. The sneer is in the nose now: a real n that opens into "yah", squeezed and rattling.', 2.08)
def _():
    rng = np.random.default_rng(6784); s = 2.08; m = Mix(s); t = .02
    for k, (f, L, lv) in enumerate(CHANT):
        d = L * .93; last = k == 5; m.layer(demon(rng, d, [(0, f * .9), (.06, f * 1.02), (d, f * (.86 if last else .98))], [(0, 'N'), (.045, 'N'), (.075, 'EE'), (.125, 'AE'), (d, 'AE' if not last else 'AH')], shape(d, .015, .14 if last else .035) * curve([(0, .55), (.045, .6), (.09, 1), (d, 1)], int(d * SR)), .34, .28, .86, .04, 6500, .035 if last else 0), lv, t); t += L
    return fades(cave(mono(m.y), .3), .002, .25)

@taunt('demon', 'nyah', 'B', 'The chant sneered by the voice model, then tuned and dropped to today\'s notes.', 2.08)
def _():
    rng = np.random.default_rng(6785); s = 2.08; m = Mix(s); S_ = syllables('dnyah_a_t7', (.06, .52, .83, 1.17, 1.46, 1.90, 2.5), .4); t = .02; y = np.zeros(int(s * SR))
    for (f, L, lv), (x, p) in zip(CHANT, S_):
        q = fades(fit(x, 12 * np.log2(f / p), -5, L + .02), .008, .03); q = q / np.abs(q).max() * db(lv + 17); i = int(t * SR); y[i:i + len(q)] += q[:len(y) - i]; t += L
    m.layer(edge(rng, y, .35, 34, .18, 1.6, 50, 300), -16); return fades(cave(mono(m.y), .3), .002, .25)

@taunt('demon', 'over_here', 'A', 'The same teasing "Ooover heeere!", words in one breath from the big throat, luring at the end.', 2.05)
def _():
    rng = np.random.default_rng(6939); s = 2.05; m = Mix(s); d = 1.62; n = int(d * SR); t = T(d)
    am = curve([(0, 0), (.06, .9), (.36, 1), (.42, .45), (.47, .5), (.52, .85), (.66, .8), (.71, 0), (.77, 0), (.80, 1), (1.3, 1), (d, 0)], n)
    m.layer(demon(rng, d, [(0, 108), (.15, 142), (.40, 152), (.47, 126), (.68, 117), (.78, 130), (.97, 180), (1.25, 168), (d, 112)], [(0, 'OO'), (.1, 'OH'), (.36, 'OH'), (.43, 'M'), (.5, 'UH'), (.6, 'ER'), (.72, 'ER'), (.75, 'EE'), (1.2, 'EE'), (1.42, 'ER'), (d, 'ER')], am, .34, .26, .82, .05, 5600, .045), -15.5)
    m.layer(hiss(rng, .1, [(2100, .5, np.exp(-((T(.1) - .05) / .022) ** 2)), (3400, .4, .5 * np.exp(-((T(.1) - .05) / .022) ** 2))]), -27, .705); return fades(cave(mono(m.y)), .002, .28)

@taunt('demon', 'over_here', 'B', '"Over here!" called by the voice model and dropped deep.', 2.05)
def _():
    rng = np.random.default_rng(6940); s = 2.05; m = Mix(s); y = fit(take('dover_a_t7', .02, 2.66, .01, .15), -14, -5.5, 1.62); m.layer(edge(rng, y, .35, 33, .2, 1.7, 50, 400), -15.5); return fades(cave(mono(m.y)), .002, .28)

def growl(rng, d, lv, m, at):
    n = int(d * SR); fl = np.cumsum(24 * 2 ** (.35 * slow(rng, n, 5))) / SR; y = demon(rng, d, [(0, 74), (d / 2, 80), (d, 58)], [(0, 'UH'), (d * .4, 'ER'), (d, 'OO')], shape(d, .05, .28), .95, .8, .72, .10, 3800)
    m.layer(y * (1 - .7 * (.5 + .5 * np.sin(TAU * fl)) ** 1.2) + .25 * hiss(rng, d, [(420, .6, shape(d, .05, .28)), (1700, .5, .3 * shape(d, .05, .28))]), lv, at)

@taunt('demon', 'signature', 'A', 'The same "MWA-HA! Grrrr...": punchier, and the growl is a wet rattle in a very big chest.', 1.79)
def _():
    rng = np.random.default_rng(6939); s = 1.79; m = Mix(s)
    m.layer(demon(rng, .31, [(0, 94), (.13, 130), (.31, 140)], [(0, 'M'), (.09, 'M'), (.15, 'OO'), (.21, 'AH'), (.31, 'AH')], shape(.31, .03, .05) * curve([(0, .5), (.1, .6), (.18, 1), (.31, 1)], int(.31 * SR)), .4), -17.5); huff(rng, .09, .335, -25, m)
    m.layer(demon(rng, .35, [(0, 168), (.07, 188), (.35, 136)], [(0, 'AH'), (.35, 'AH')], shape(.35, .012, .09), .5, .4), -14.5, .375); growl(rng, .66, -17, m, .72); return fades(cave(mono(m.y)), .002, .25)

@taunt('demon', 'signature', 'B', '"MWA-HA!" barked by the voice model and dropped deep, into the same rattling growl.', 1.79)
def _():
    rng = np.random.default_rng(6941); s = 1.79; m = Mix(s); y = np.zeros(int(s * SR)); a = fit(take('dsig_a_t8', .06, .62, .01, .12), -14, -5, .31); b = fit(take('dsig_a_t8', 1.27, 2.0, .01, .2), -11.5, -5, .36)
    y[:len(a)] += a / np.abs(a).max() * .7; i = int(.36 * SR); y[i:i + len(b)] += b / np.abs(b).max(); m.layer(edge(rng, y, .45, 36, .22, 1.9, 50, 400), -14.5); growl(rng, .66, -17, m, .72); return fades(cave(mono(m.y)), .002, .25)
