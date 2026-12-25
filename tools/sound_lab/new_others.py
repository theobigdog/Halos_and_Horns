"""New versions of what else the review calls weak, and the last three skill sounds (the cherub's horn, its alarm, the Word)."""
import numpy as np
from kit import *
from new_skills import sound, BOOK as _B, bell, glint, singers, organ, boomer, embers, wing, fire
from new_fear import take, torn
from new_taunts import fit, rooms, demon, shape, pluck, lady, pitch_of
BOOK = {}
def other(id, of, note, sec, ver='A', sides=2, bus='SFX bright'):
    def put(f): sound(id, of, note, ver, sec, bus, sides)(f); BOOK[id] = _B.pop(id); return f
    return put
def tiny(y, wet=.25, size=5, sec=.5, damp=6000, seed=41): return rooms(mono(y) if y.ndim == 2 else y, sec, size, damp, wet, seed)

# ---------------------------------------------------------------- skills

def horn(rng, mi, sec, blare):
    """the cherub's little horn: a real trumpet (free recording) at the size of a toy, puffed by small cheeks"""
    x = rec('**/Trumpet/stac/*_C5_v1_rr1*'); x = speed(x, 2 ** ((mi - 72) / 12) * curve([(0, .955), (.03, 1.004), (sec, .985)], int(sec * SR)))[:int(sec * SR)]; t = np.arange(len(x)) / SR
    x = x * np.clip((sec - t) / .035, 0, 1); x = warm(norm(x, 1), blare); return air(x + bandpass(rng.standard_normal(len(x)), 1500, 5000) * np.exp(-t / .012) * .12, rng, -24)

@other('cherub_toot', 'skill__cherub_toot', 'The same soft "doo-doot", blown on a real little brass horn by small cheeks.', .36, sides=1)
def _():
    rng = np.random.default_rng(71); m = Mix(.36); m.layer(horn(rng, 74, .11, 1.0), -20, 0); m.layer(horn(rng, 79, .19, 1.0), -18, .15); return fades(tiny(m.y, .3), .002, .05)

def alarm(sides):
    rng = np.random.default_rng(72); m = Mix(.49)
    for at, mi, d in ((0, 79, .1), (.11, 83, .1), (.22, 86, .24)): m.layer(horn(rng, mi, d, 2.2), -15, at, -.2); m.layer(horn(rng, mi - 12, d, 1.6), -23, at + .004, .3)
    return fades(m.y if sides == 2 else tiny(m.y, .22), .002, .05)
other('cherub_alarm', 'skill__cherub_alarm', 'The same three-note alarm as a real brass blast: small, shrill and out of breath.', .49, sides=1)(lambda: alarm(1))
other('sense', 'round__sense', 'The same alarm in your own ears when the cherub senses a demon near you.', .49)(lambda: alarm(2))

@other('word_a', 'skill__word', 'One syllable from a whole choir at once, "HAH!", on a low organ note, with a thump behind it.', .37, sides=1)
def _():
    rng = np.random.default_rng(73); s = .37; t = T(s); m = Mix(s); a = np.clip((t - .012) / .015, 0, 1) * np.clip((s - t) / .16, 0, 1)
    m.layer(singers(rng, s, [196, 392, 392, 587.3], a, (('AH', 0), ('AH', 1)), 1.1, 3, .1), -15); m.layer(hiss(rng, s, [(1300, .5, np.exp(-((t - .02) / .018) ** 2)), (3600, .5, .5 * np.exp(-((t - .02) / .018) ** 2))]), -23)
    m.layer(organ(s, [43, 55, 62], .012, .12), -22); m.layer(drum(s, 140, 58, .03, .07, .8), -20); return fades(tiny(m.y, .4, 14, .8, 4500), .002, .09)
@other('word_b', 'skill__word', '"HAH!" shouted by one commanding voice, performed by the voice model.', .37, 'B', 1)
def _():
    s = .37; m = Mix(s); x = take('word_b_t4', .04, .42, .003, .12); m.layer(fit(x, 12 * np.log2(392 / pitch_of(x)), -1, .34), -15); m.layer(drum(s, 140, 58, .03, .07, .8), -21); return fades(tiny(m.y, .4, 14, .8, 4500), .002, .09)

# ---------------------------------------------------------------- the round

@other('hit', 'round__hit', 'Your hit landed: the same high "tink", now a real little bell with a soft holy puff of impact under it.', .5)
def _():
    rng = np.random.default_rng(81); s = .5; t = T(s); m = Mix(s); m.layer(glint(s, 1046.5, rng, .16), -18, 0, -.1); m.layer(glint(s, 1568, rng, .12), -23, .004, .2)
    m.layer(hiss(rng, s, [(1300, .7, np.exp(-t / .03)), (4500, .6, .5 * np.exp(-t / .02))]), -27); m.layer(drum(s, 260, 130, .015, .025, .4), -31); return fades(m.y + room(m.y, .6, 7, 6000, seed=42)[:len(m.y)] * .3, .001, .15)

@other('caught', 'round__caught', 'You got them: the same warm rising chord, sung by a small choir over an organ, with bells running up.', 1.2)
def _():
    rng = np.random.default_rng(82); s = 1.2; t = T(s); m = Mix(s); a = np.clip(t / .07, 0, 1) * np.exp(-np.maximum(t - .22, 0) / .36)
    m.layer(singers(rng, s, [392, 493.9, 587.3, 784], a, (('OH', 0), ('AH', .25), ('AH', 1)), 1.16, 2, .07), -18); m.layer(organ(s, [43, 55, 59, 62], .1, .4), -24)
    for k, f in enumerate((784, 987.8, 1174.7, 1568)): m.layer(pluck(1.0, f, rng, .6), -25, .03 + .055 * k, -.4 + .25 * k); m.layer(glint(.8, f * 2, rng, .25), -33, .04 + .055 * k, .4 - .25 * k)
    return fades(m.y + room(m.y, 1.3, 12, 5000, seed=43)[:len(m.y)] * .4, .002, .35)

@other('boom', 'round__boom', 'The big blast, without the cracking distortion of today\'s: a real concert drum, a burst of fire, rubble coming down.', 1.6)
def _():
    rng = np.random.default_rng(83); s = 1.6; t = T(s); n = len(t); m = Mix(s); m.layer(boomer(s, 120, 30, .09, .42, 2.0, at=.68), -13)
    m.layer(bandpass(rng.standard_normal(n), 700, 9000) * np.exp(-t / .018), -18); sw = np.exp(-t / .3) * np.clip(t / .01, 0, 1)
    m.layer(hiss(rng, s, [(1600 * 2 ** (-2.6 * t), .8, sw), (170, .8, 1.6 * np.exp(-t / .45)), (60, .7, 1.8 * np.exp(-t / .6))]) * (1 + .4 * slow(rng, n, 14)), -16); m.layer(fire(rng, s, 420) * np.exp(-t / .35), -22)
    for p in (-.6, .6): m.add(grains(rng, s, 60, lambda u: .06 + 1.2 * u ** 1.7, lambda u: .008 + .04 * u ** 2, lambda u: 250 * 2 ** (4 * u), lambda u: .04 + .3 * u ** 2) * np.exp(-t / .6), 0, .35, p)
    return fades(warm(norm(m.y + room(m.y, 1.8, 18, 2600, seed=44)[:n] * .4, 1), 1.4), .001, .5)

@other('distress_a', 'round__distress', 'You are hit: the same yelp that shoots up, cracks and drops, now out of a throat.', .55)
def _():
    rng = np.random.default_rng(84); s = .55; n = int(s * SR); t = T(s); f = curve([(0, 480), (.17, 1150), (.2, 1190), (.215, 880), (.5, 360), (s, 330)], n, 'pitch') * (1 + .035 * np.sin(TAU * 27 * t))
    y = highpass(throat(rng, f, [(0, 'EH'), (.12, 'AE'), (.3, 'AH'), (s, 'OH')], s, .98, 1.0, .09, .5, .35, .55, 8000), 200); g = np.sqrt(S.fftconvolve(y ** 2, np.ones(2205) / 2205, 'same').clip(0)) + 1e-9
    y = air(warm(norm(y / g * np.clip(t / .012, 0, 1) * (1 - t / s) ** 1.2, 1), 1.6), rng, -20)
    return fades(y[:, None] + room(y, .5, 6, 5000, seed=45)[:n] * .35, .002, .1)
@other('distress_b', 'round__distress', 'The yelp performed by the voice model: comical, his voice cracks.', .55, 'B')
def _():
    rng = np.random.default_rng(85); y = fit(take('yelp_a_t3', .03, .95, .004, .12), 5, 1.5, .54); y = air(torn(y, rng, .25, 45, .15, 1.5, 80, 1500), rng, -22)
    return fades(y[:, None] + room(y, .5, 6, 5000, seed=45)[:len(y)] * .35, .002, .1)

@other('hurt_a', 'round__hurt', 'The gravelly grunt that goes with it, from a big chest that just had the air knocked out.', .29)
def _():
    rng = np.random.default_rng(86); s = .29; t = T(s); m = Mix(s); m.layer(demon(rng, s, [(0, 250), (.05, 235), (.17, 150), (s, 112)], [(0, 'UH'), (.12, 'UH'), (s, 'OO')], shape(s, .012, .12), .7, .45, .84, .14, 5200), -16); m.layer(drum(s, 150, 70, .02, .035, .5), -22)
    return fades(m.y + room(m.y, .4, 5, 4000, seed=46)[:len(m.y)] * .3, .002, .06)
@other('hurt_b', 'round__hurt', '"Oof!", performed by the voice model and dropped deep.', .29, 'B')
def _():
    rng = np.random.default_rng(87); s = .29; m = Mix(s); y = fit(take('hurt_b_t4', .06, .66, .004, .08), -10, -4, s); m.layer(air(torn(y, rng, .4, 40, .25, 1.8, 50, 500), rng, -22), -16); m.layer(drum(s, 150, 70, .02, .035, .5), -22)
    return fades(m.y + room(m.y, .4, 5, 4000, seed=46)[:len(m.y)] * .3, .002, .06)

def spring(sec, f0, f1, rng, wob=17, deep=.10, die=.12):
    """a coil spring let go: its pitch swings, hundreds of small reflections make it ring like metal"""
    n = int(sec * SR); t = T(sec); f = curve([(0, f0), (sec * .45, f1), (sec, f1 * .75)], n, 'pitch') * (1 + deep * np.sin(TAU * wob * t) * np.exp(-t / .2)); ph = TAU * np.cumsum(f) / SR
    y = sum(a * np.sin(ph * k + p) * np.exp(-t / (die / (1 + .25 * k))) for k, a, p in ((1, 1, 0), (2.02, .5, 1), (3.07, .32, 2), (4.9, .2, 3), (7.3, .12, 4), (10.4, .07, 5))); return y * np.clip(t / .002, 0, 1)

@other('bounce', 'round__bounce', 'A real spring under your feet: "boing" with metal in it and a rubbery thud, rising like today\'s.', .33)
def _():
    rng = np.random.default_rng(88); s = .33; m = Mix(s); m.layer(spring(s, 190, 540, rng, 19, .09, .13), -18); m.layer(drum(s, 190, 88, .02, .04, .5), -20); m.layer(bandpass(rng.standard_normal(int(s * SR)), 2500, 8000) * np.exp(-T(s) / .008), -30)
    return fades(m.y + room(m.y, .4, 6, 5000, seed=47)[:len(m.y)] * .25, .001, .08)

@other('powerup', 'round__powerup', 'Picked up: the same quick rise, played on a harp and small bells with a breath of air.', .35)
def _():
    rng = np.random.default_rng(89); s = .35; t = T(s); m = Mix(s)
    for k, (at, f) in enumerate(((0, 659.3), (.045, 784), (.09, 987.8), (.14, 1318.5))): m.layer(pluck(.35, f, rng, .8), -20 + k * .7, at, -.3 + .2 * k); m.layer(glint(.35, f * 2, rng, .1), -27 + k * .7, at, .3 - .2 * k)
    m.layer(hiss(rng, s, [(1800 * 2 ** (2 * t / s), .5, np.sin(np.pi * t / s) ** 1.5), (7000, .5, .2 * np.sin(np.pi * t / s))]), -28); return fades(m.y + room(m.y, .5, 6, 7000, seed=48)[:len(m.y)] * .3, .002, .1)

# ---------------------------------------------------------------- the maps

@other('chapel_bell', 'world__chapel_bell', 'The same bell in the same key, cast in bronze: today it ends at 1 kHz, a real one reaches past 8, beats against itself, and you hear the clapper.', 3.2, sides=1)
def _():
    rng = np.random.default_rng(91); s = 3.2; return fades(rooms(bell(s, 293.7, rng, .9, 1.15), 2.0, 16, 4000, .35, 49), .001, .8)

@other('shrine_chime', 'world__shrine_chime', 'The same two notes on hanging glass: they touch, tremble and ring apart.', 1.15, sides=1)
def _():
    rng = np.random.default_rng(92); s = 1.15; m = Mix(s)
    for at, f, lv in ((0, 1318.5, -19), (.03, 1568, -18), (.11, 1318.5, -27), (.17, 1568, -26), (.26, 2637, -31)): m.layer(glint(s - at, f * rng.uniform(.999, 1.001), rng, .33), lv, at)
    return fades(tiny(m.y, .4, 9, 1.2, 7000), .001, .3)

def door_shut(rng, s, body, rattle, deep):
    t = T(s); m = Mix(s); m.layer(boomer(s, 130, deep, .03, .09, 1.2, at=1.3), -15); m.layer(modes(s, body, rng), -17); m.layer(bandpass(rng.standard_normal(len(t)), 600, 7000) * (np.exp(-t / .005) + .12 * np.exp(-t / .04)), -20)
    for at, lv in rattle: m.layer(modes(.12, [(f * rng.uniform(.95, 1.05), a, .012) for f, a in ((1450, 1), (2730, .6), (4400, .35))], rng), lv, at)
    y = mono(m.y); return warm(norm(highpass(y, 45), 1), 2.6)
@other('door_wood_shut', 'world__door_wood_shut', 'A heavy oak door: planks, the latch dropping, the hall answering. Today\'s is overdriven (its tops are cut off flat).', .45, sides=1)
def _():
    rng = np.random.default_rng(93); y = door_shut(rng, .45, [(95, 1, .07), (142, .8, .05), (233, .6, .035), (336, .5, .028), (520, .35, .018), (890, .2, .01)], ((.045, -27), (.075, -31)), 62); return fades(tiny(y, .4, 10, .8, 3500), .001, .1)
@other('door_iron_shut', 'world__door_iron_shut', 'An iron gate slamming: the clang is a whole cluster of ringing iron instead of one note, bars rattling after it. Also overdriven today.', .9, sides=1)
def _():
    rng = np.random.default_rng(94); f0 = 262; y = door_shut(rng, .9, [(f0 * k * rng.uniform(.99, 1.01), a, d) for k, a, d in ((1, .5, .3), (1.99, 1, .28), (2.83, .8, .22), (4.1, .7, .17), (5.63, .55, .13), (7.9, .45, .09), (10.7, .35, .07), (14.6, .25, .05), (19.5, .18, .03))], ((.06, -26), (.1, -28), (.17, -31), (.26, -35)), 64); return fades(tiny(y, .4, 10, 1.0, 5000), .001, .25)

@other('switch_pull_o', 'world__switch_pull_o', 'The pull rings a proper little brass bell.', .9, sides=1)
def _():
    rng = np.random.default_rng(95); return fades(tiny(bell(.9, 760, rng, .7, .28), .3, 6, .6), .001, .3)

@other('window_breaks', 'world__window_breaks', 'The pane cracks first, then falls and shatters in shards, large ones early, splinters skipping away.', .75, sides=1)
def _():
    rng = np.random.default_rng(96); s = .75; n = int(s * SR); t = T(s); y = bandpass(rng.standard_normal(n), 1800, 14000) * (np.exp(-t / .004) + .22 * np.exp(-t / .05))
    for k in range(70):
        u = rng.random(); at = .004 + .55 * u ** 2.2; f = 1900 * 2 ** (rng.random() * 2.3); d = rng.uniform(.008, .05) * (2500 / f) ** .4; q = int(.2 * SR); tt = np.arange(q) / SR; i = int(at * SR)
        w = sum(a * np.sin(TAU * f * r * tt + rng.uniform(0, 6)) * np.exp(-tt / (d / r ** .5)) for r, a in ((1, 1), (1.51, .6), (2.27, .4), (3.1, .25))) * rng.uniform(.1, .6) * np.exp(-at / .3); y[i:i + q] += w[:max(n - i, 0)][:q]
    return fades(tiny(y, .25, 8, .6, 8000), .001, .15)

# ---------------------------------------------------------------- the waiting game and the props

@other('mini_boing', 'minigame__boing', 'A halo popping up on a real spring.', .3)
def _():
    rng = np.random.default_rng(101); return fades(tiny(spring(.3, 270, 470, rng, 21, .13, .11), .2), .001, .07)
@other('mini_shine', 'minigame__shine', 'The golden one: a run of tiny bells.', .45)
def _():
    rng = np.random.default_rng(102); m = Mix(.45)
    for k, f in enumerate((1174.7, 1480, 1975.5, 2349)): m.layer(glint(.45, f, rng, .12), -20 - .5 * k, .045 * k)
    return fades(tiny(m.y, .3), .001, .12)
@other('mini_ding', 'minigame__ding', 'The counter bell, struck for real.', .9)
def _():
    rng = np.random.default_rng(103); return fades(tiny(glint(.9, 1046.5, rng, .3) + .7 * glint(.9, 1568, rng, .25), .3), .001, .3)
@other('mini_combo', 'minigame__combo', 'The same rise on harp and bells.', .5)
def _():
    rng = np.random.default_rng(104); m = Mix(.5)
    for k, f in enumerate((784, 987.8, 1174.7, 1568)): m.layer(pluck(.5, f, rng, .8), -20 + .5 * k, .055 * k); m.layer(glint(.45, 2 * f, rng, .12), -28 + .5 * k, .055 * k)
    return fades(tiny(m.y, .3), .001, .12)
@other('mini_ouch', 'minigame__ouch', 'A small demon says "ow!".', .42)
def _():
    rng = np.random.default_rng(105); s = .42; y = fit(take('hurt_a_t2', .02, .56, .004, .08), 2, 2, .40); return fades(tiny(air(y, rng, -22), .25), .002, .08)
@other('prop_ding', 'prop__ding', 'The desk bell with a real bell\'s partials, the plunger clicking.', 1.4, sides=1)
def _():
    rng = np.random.default_rng(106); y = glint(1.4, 1320, rng, .5) + .35 * glint(1.4, 3643, rng, .2); y[:len(y)] += bandpass(rng.standard_normal(len(y)), 1200, 6000) * np.exp(-T(1.4)[:len(y)] / .004) * .3; return fades(tiny(y, .3), .001, .4)
@other('prop_clang', 'prop__t_clang', 'Struck metal with a full set of partials instead of three.', 1.6, sides=1)
def _():
    rng = np.random.default_rng(107); y = modes(1.6, [(1046 * k * rng.uniform(.995, 1.005), a, d) for k, a, d in ((.5, .3, .5), (1, 1, .45), (1.0035, .7, .4), (2.02, .6, .3), (2.74, .5, .24), (3.9, .4, .17), (5.4, .3, .12), (7.2, .22, .08), (9.6, .15, .05))], rng); y += bandpass(rng.standard_normal(len(y)), 1500, 8000) * np.exp(-T(1.6)[:len(y)] / .005) * .6; return fades(tiny(y, .3), .001, .45)
