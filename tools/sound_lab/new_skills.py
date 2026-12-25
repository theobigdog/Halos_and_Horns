"""New versions of the skill sounds. Each function gives one sound: (samples, 1 or 2 sides) as long as today's, its big moment where it is today."""
import numpy as np
from kit import *

BOOK = {}
def sound(id, of, note, ver='A', seconds=None, bus='SFX bright', sides=1, loop_=False, more=0.0):
    """id: file name; of: the sound it would replace; note: what is different, for Ted; more: louder than today (dB)"""
    def put(f): BOOK[id] = dict(id=id, of=of, ver=ver, make=f, note=note, bus=bus, sides=sides, loop=loop_, seconds=seconds, more=more); return f
    return put

# ---------------------------------------------------------------- shared pieces

def boomer(sec, top=120, low=34, fall=.05, die=.28, hard=1.2, seed=0, real='**/bdrum_fff_rr1.wav', at=1.0):
    """a heavy hit: a real concert bass drum, a sine that falls under it"""
    n = int(sec * SR); y = np.zeros(n); r = speed(rec(real), at); r = r[:n]; y[:len(r)] += r * .9
    return y + drum(sec, top, low, fall, die, hard) * .8

def bell(sec, f, rng, bright=1.0, long=1.0):
    """a cast church bell: every partial is a pair that beats, the high ones die first"""
    P = [(.5, .55, 3.2), (1, .85, 2.0), (1.183, .75, 1.5), (1.506, .38, .95), (2, 1.0, .85), (2.514, .34, .5), (2.662, .30, .46), (3.011, .5, .42), (3.96, .26, .30), (4.166, .42, .28), (5.433, .30, .2),
         (6.796, .22, .14), (8.215, .17, .1), (9.7, .13, .075), (11.2, .1, .055), (13.1, .08, .04)]
    parts = [(f * k * (1 + s * rng.uniform(.0006, .0016)), a * (.6 if s > 0 else .5) * (bright if k > 3 else 1), d * long) for k, a, d in P for s in (-1, 1)]
    y = modes(sec, parts, rng); n = len(y); tick = bandpass(rng.standard_normal(n), 1500, 7000) * np.exp(-T(sec)[:n] / .006) * .5 * bright
    return (y + tick) * np.clip(np.arange(n) / 40, 0, 1)

def glint(sec, f, rng, die=.35):
    """a small glass or hand bell"""
    return modes(sec, [(f * k * (1 + s * .0011), a, die * d) for k, a, d in [(1, 1, 1), (2.76, .45, .5), (5.4, .25, .26), (8.93, .12, .14)] for s in (-1, 1)], rng) * np.clip(T(sec) / .0008, 0, 1)

def fire(rng, sec, body=500, level=None, lick=9, air=1.0):
    """flames: a roar that never sits still, licks of air, embers snapping"""
    n = int(sec * SR); a = lambda hz: np.clip(1 + .55 * slow(rng, n, hz), .15, 2.6)
    g = a(2.2) * (.75 + .25 * a(lick))
    y = hiss(rng, sec, [(110 * 2 ** (.3 * slow(rng, n, 1.5)), .7, 1.3 * a(1.4)), (body * 2 ** (.45 * slow(rng, n, 3)), .75, .62 * a(lick)), (body * 3.4 * 2 ** (.4 * slow(rng, n, 5)), .8, .2 * a(lick + 4) * air), (6500, .7, .05 * a(14) * air)])
    y = y * g; return warm(y * .5, 1.4) * (1 if level is None else level)

def embers(rng, sec, count, level=.5, first=0.0, lean=1.0):
    """snaps and pops: most tiny, a few that crack and set off others"""
    y = grains(rng, sec, count, lambda u: first + (sec - first) * u ** lean, lambda u: .003 + .02 * u ** 2, lambda u: 1100 * 2 ** (2.7 * u), lambda u: .1 + .9 * u ** 3)
    big = rng.uniform(first, sec * .95, max(count // 14, 1))
    for b in big:
        y += grains(rng, sec, 5, lambda u: b + .035 * u, lambda u: .004 + .012 * u, lambda u: 700 * 2 ** (2.6 * u), lambda u: .4 + .6 * u)
    return y * level

def wing(rng, sec, down=.18, top=1500, at=.0):
    """one stroke of a big leathery wing: the push of air, its flap"""
    n = int(sec * SR); t = T(sec) - at; e = np.where(t > 0, np.clip(t / down, 0, 1) ** 1.6 * np.exp(-np.maximum(t - down, 0) / (.4 * down)), 0)
    fc = 170 + top * e ** 1.2; y = hiss(rng, sec, [(fc, .55, e), (120, .8, 1.5 * e ** 2), (fc * 2.6, .5, .25 * e ** 2)])
    k = int((at + down) * SR); m = int(.05 * SR); sn = bandpass(rng.standard_normal(m), 500, 3800) * np.exp(-np.arange(m) / m * 6) * .5
    y[k:k + m] += sn[:max(0, min(m, n - k))]; return y

def organ(sec, notes, a=.05, d=.6, pat='**/Pipe Organ/Loud/'):
    """real pipe organ (CC0): each note from the nearest recording"""
    n = int(sec * SR); y = np.zeros(n); have = [(midi(m), m) for m in ['C2', 'D#2', 'F#2', 'A2', 'C3', 'D#3', 'F#3', 'A3', 'C4', 'D#4', 'F#4', 'A4']]
    for m in notes:
        q = min(have, key=lambda h: abs(h[0] - m))
        try: x = rec(pat + f'*_{q[1]}*.wav')
        except FileNotFoundError: x = rec(pat + '*_C3*.wav'); q = (midi('C3'), 0)
        x = speed(x, 2 ** ((m - q[0]) / 12)); x = x[int(.1 * SR):]; k = min(len(x), n); y[:k] += x[:k]
    t = np.arange(n) / SR; return y * np.clip(t / a, 0, 1) * np.exp(-np.maximum(t - a, 0) / d)

def singers(rng, sec, chord, amp, vowel=(('AH', 0),), size=1.15, each=3, breath=.05):
    """a small choir: every singer a throat of her own, a little off, coming in a little early or late"""
    n = int(sec * SR); y = np.zeros((n, 2))
    for f in chord:
        for k in range(each):
            sz = size * rng.uniform(.94, 1.07) * (1 if f > 200 else .87); vr = rng.uniform(4.7, 6.1); t = np.arange(n) / SR
            p = f * 2 ** ((rng.normal(0, 7) + 9 * slow(rng, n, 1.6) + 22 * np.sin(TAU * vr * t + rng.uniform(0, 6)) * np.clip((t - .15) / .5, 0, 1)) / 1200)
            v = throat(rng, p, [(b * sec, a) for a, b in vowel], sec, sz, None, breath * rng.uniform(.6, 1.6), .06, 0, .7, 3800)
            d = int(rng.uniform(0, .03) * SR); v = np.concatenate([np.zeros(d), v])[:n]; pan = rng.uniform(-.8, .8)
            y += np.stack([v * np.cos((pan + 1) * np.pi / 4), v * np.sin((pan + 1) * np.pi / 4)], 1) / np.sqrt(np.mean(v ** 2) + 1e-9)
    a = np.asarray(amp); y = np.stack([air(highpass(v, 100), rng, -25) for v in y.T], 1); return y / np.sqrt(np.mean(y ** 2)) * .1 * a[:n, None]

# ---------------------------------------------------------------- fire

@sound('fire_whoosh', 'skill__fire_whoosh', 'A ball of fire passing: it roars in front, tears past and flutters away, with embers snapping off it.', seconds=.6)
def _():
    rng = np.random.default_rng(6661); s = .6; n = int(s * SR); u = T(s) / s; e = np.sin(np.pi * u ** .72) ** 1.5
    pas = 2 ** (1.1 - 2.3 * np.clip((u - .15) / .8, 0, 1))
    m = Mix(s); fl = 1 + .5 * slow(rng, n, 24)
    m.layer(hiss(rng, s, [(620 * pas, .6, e * fl), (1900 * pas, .55, .55 * e ** 1.3 * fl), (5200 * pas ** .6, .6, .16 * e ** 2), (95, .7, 1.8 * e)]), -20)
    m.layer(warm(bandpass(fire(rng, s, 330), 60, 1200) * 3 * e, 2.2), -24)
    m.layer(throat(rng, [(0, 88), (s, 47)], [(0, 'OH'), (s, 'UH')], s, .7, e, .05, .8, .6, .5, 2200), -29)
    m.add(embers(rng, s, 30, .12) * e ** .5)
    return mono(m.y)

@sound('fire_ignite', 'skill__fire_ignite', 'FWOOMP with a real drum in its belly: air is sucked in for a blink, then it bursts, roars up and spits embers.', seconds=1.3)
def _():
    rng = np.random.default_rng(6662); s = 1.3; n = int(s * SR); t = T(s); m = Mix(s)
    m.layer(boomer(s, 125, 36, .06, .2, 1.4, at=1.1), -17)
    burst = np.clip(t / .012, 0, 1) * np.exp(-t / .055); swell = np.sin(np.clip(t / .2, 0, 1) * np.pi / 2) * np.exp(-np.maximum(t - .17, 0) / .34)
    m.layer(hiss(rng, s, [(2600 * 2 ** (-t * 3), .9, burst), (420 + 1500 * np.clip(t / .16, 0, 1) * np.exp(-t / .4), .7, 1.0 * swell * (1 + .5 * slow(rng, n, 11))), (150, .8, 1.5 * swell), (6000, .7, .12 * swell + .3 * burst)]), -17.5)
    m.layer(fire(rng, s, 520) * swell ** .7, -21)
    m.add(embers(rng, s, 85, .32, .01, 2.0) * np.exp(-t / .55))
    return mono(m.y) * np.clip((s - t) / .35, 0, 1) ** .8

@sound('fire_burn', 'skill__fire_burn', 'A real-sounding fire: a low roar that breathes, flames licking, embers cracking at odd moments. The even hiss is gone.', seconds=4.0, loop_=True)
def _():
    rng = np.random.default_rng(6663); s = 4.0; m = Mix(s + .5)
    m.layer(fire(rng, s + .5, 430), -22)
    m.layer(throat(rng, 49 * 2 ** (.12 * slow(rng, int((s + .5) * SR), 1)), [(0, 'OH'), (s + .5, 'OH')], s + .5, .6, np.clip(.5 + .5 * slow(rng, int((s + .5) * SR), .8), 0, 1), .05, .9, .7, .5, 1500), -36)
    y = loop(mono(m.y), s); e = embers(rng, s, 105, .28); return y + e * np.clip((s - T(s)) / .04, 0, 1)

# ---------------------------------------------------------------- flying

@sound('fly_burst', 'skill__fly_burst', 'Take-off: the flames catch with a thump, one huge wing beats down, embers scatter.', seconds=.95, bus='SFX bright')
def _():
    rng = np.random.default_rng(6664); s = .95; t = T(s); n = len(t); m = Mix(s)
    m.layer(boomer(s, 140, 44, .07, .13, 1.0, at=1.25), -17)
    m.layer(wing(rng, s, .14, 1900), -14)
    m.layer(wing(rng, s, .11, 900, .36), -22)
    m.layer(fire(rng, s, 480) * np.clip(t / .06, 0, 1) * np.exp(-t / .33), -18)
    m.add(embers(rng, s, 40, .22, .01, 1.7) * np.exp(-t / .4))
    return mono(m.y) * np.clip((s - t) / .2, 0, 1)

@sound('fly_loop', 'skill__fly_loop', 'Heavy leathery wings beating twice a second over a burning roar, every beat a little different, wind rushing past.', seconds=3.0, loop_=True)
def _():
    rng = np.random.default_rng(6665); s = 3.0; x = s + .4; n = int(x * SR); t = T(x); m = Mix(x)
    m.layer(fire(rng, x, 380, lick=7), -19)
    m.layer(hiss(rng, x, [(1500 * 2 ** (.5 * np.sin(TAU * t / 3)), .5, .6 + .3 * np.sin(TAU * t / 3 + .6)), (3800 * 2 ** (.4 * np.sin(TAU * t / 3)), .5, .12 + .08 * slow(rng, n, 3))]), -27)
    y = loop(m.y, s); r = np.zeros((int(s * SR) + SR, 2))
    for k in range(6):
        for at, down, top, lv in ((.0, .15, 1300, -16.5), (.27, .1, 650, -26)):
            w = wing(rng, .55, down * rng.uniform(.9, 1.12), top * rng.uniform(.85, 1.2)); w *= db(lv + rng.uniform(-1.5, 1.2) - lab.loud(w, SR, .1)); i = int((k * .5 + at + rng.uniform(0, .015)) * SR); r[i:i + len(w)] += w[:, None]
    q = int(s * SR); r[:SR] += r[q:q + SR]; y = y + r[:q]; d = throat(rng, 55 * (1 + .03 * np.sin(TAU * T(s) / 3)), [(0, 'OH'), (s, 'OH')], s, .62, .8, .03, .5, .5, .55, 1200)
    d = loop(np.concatenate([d, d[:int(.4 * SR)]]), s, .3); y = y + (d * db(-31 - lab.loud(d, SR)))[:, None]
    return mono(y) + embers(rng, s, 45, .1) * np.clip((s - T(s)) / .04, 0, 1)

# ---------------------------------------------------------------- possess

@sound('possess', 'round__possess', 'You slip inside: a soft hollow knock as you fill the prop, a low growl folding shut round you, the last breath sucked in after you.', seconds=.5, sides=2)
def _():
    rng = np.random.default_rng(98); s = .5; t = T(s); n = len(t); m = Mix(s); k = .035
    m.layer(hiss(rng, s, [(1500 * 2 ** (-2.4 * t / s), .5, np.clip(t / k, 0, 1) ** 2 * np.exp(-np.maximum(t - k, 0) / .09)), (140, .7, np.exp(-t / .12))]), -24, pan=-.25)
    m.layer(drum(.4, 185, 60, .035, .075, .7), -19, .02); m.layer(modes(.25, [(190, 1, .045), (433, .6, .028), (870, .3, .016), (1510, .15, .009)], rng), -23, .02)
    m.layer(throat(rng, [(0, 122), (.12, 98), (s, 56)], [(0, 'OH'), (.12, 'UH'), (.3, 'OO'), (s, 'OO')], s, .72, np.clip(t / .03, 0, 1) * np.exp(-t / .16), .07, .55, .55, .55, 3500), -20, pan=.1)
    back = hiss(rng, .3, [(500 * 2 ** (1.6 * T(.3) / .3), .45, (T(.3) / .3) ** 2.5)]); m.layer(fades(back, .01, .02), -31, .12, .3)
    return fades(m.y + room(m.y, .5, 5, 2500, seed=4)[:n] * .3, .002, .1)

# ---------------------------------------------------------------- the Cloud Stomp

def stomp(level):
    k = level / 3; rng = np.random.default_rng(90210 + level); pre = .07 + .08 * k; tail = .75 + k; s = pre + tail; n = int(s * SR); t = T(s); h = t - pre; m = Mix(s)
    up = np.clip(t / pre, 0, 1); a = np.where(h < 0, up ** 2.4, np.exp(-np.maximum(h, 0) / .012))
    m.layer(hiss(rng, s, [(260 * 2 ** (2.6 * up), .6, a), (3000 * 2 ** up, .6, .25 * a)]), -24 + 3 * k)
    q = tail; real = boomer(q, 135 - 25 * k, 46 - 15 * k, .055 + .04 * k, .13 + .16 * k, 1.8, real='**/bdrum_fff_rr2.wav', at=1.15 - .4 * k); m.layer(real, -13.5, pre)
    crack = bandpass(rng.standard_normal(int(.12 * SR)), 900, 9000) * np.exp(-T(.12) / (.010 + .008 * k)); m.layer(crack, -19, pre)
    m.layer(cut(speed(rec('**/snare_b/14p_basic/oh/sn_vl11_rr1.flac') if level > 1 else rec('**/snare_b/14p_basic/oh/sn_vl8_rr1.flac'), .5), 0, min(.5, q), .001, .3), -25, pre)
    g = np.clip(h, 0, None)
    m.add(grains(rng, q, int(26 + 80 * k), lambda u: .008 + q * .6 * u ** 2.1, lambda u: .008 + (.03 + .03 * k) * u ** 2, lambda u: 300 * 2 ** (4 * u), lambda u: .06 + .34 * u ** 2) * np.exp(-T(q) / (.22 + .25 * k)), pre, .5)
    m.layer(hiss(rng, s, [(75, .8, np.where(h > 0, np.exp(-g / (.2 + .4 * k)), 0)), (210, .8, .35 * np.where(h > 0, np.exp(-g / (.12 + .22 * k)), 0) * (1 + .5 * slow(rng, n, 9)))]), -20 + 2 * k)
    y = mono(m.y); y = y + mono(room(y, .7 + .9 * k, 9 + 8 * k, 2600, seed=7))[:n] * (.35 + .2 * k)
    return fades(warm(norm(y, 1.0), 1.5), .002, .25)
for _k, _w in enumerate(('a hop', 'a small drop', 'a high drop', 'the highest drop')):
    sound(f'stomp_{_k}', f'skill__stomp_{_k}', f'Landing from {_w}: a real concert drum under the thump, a crack, stones that scatter and settle, the ground still rumbling.' if _k else 'Landing from a hop: a short real thump, a crack, a few pebbles.', seconds=[.82, 1.177, 1.5367, 1.9][_k])(lambda k=_k: stomp(k))

# ---------------------------------------------------------------- Holy Scripture

def pages(rng, sec, flaps, first=0.0, last=None):
    n = int(sec * SR); y = np.zeros(n); last = last or sec
    for k in range(flaps):
        i = int((first + (last - first) * (k / flaps) ** .9 + rng.uniform(0, .008)) * SR); m = int(rng.uniform(.018, .04) * SR); u = np.arange(m) / m
        w = bandpass(rng.standard_normal(m + 400), 900 * rng.uniform(.8, 1.3), 6500)[400:] * np.sin(np.pi * u ** .5) ** 2 * rng.uniform(.4, 1); y[i:i + m] += w[:max(n - i, 0)]
    return y

@sound('throw_book', 'skill__throw_book', 'A heavy book leaving the hand, pages flapping. (Made for the game long ago, but never hooked up: today the throw is silent.)', seconds=.42)
def _():
    rng = np.random.default_rng(31); s = .42; t = T(s); e = np.sin(np.pi * (t / s) ** .7) ** 1.6; m = Mix(s)
    m.layer(hiss(rng, s, [(420 * 2 ** (1.2 * np.sin(np.pi * t / s)), .55, e), (160, .7, e), (2600, .7, .14 * e)]), -23)
    m.layer(pages(rng, s, 9, .04, .36) * e, -26)
    return mono(m.y)

@sound('impact_book', 'skill__impact_book', 'A thick leather-bound book slamming down: board, dust and pages settling.', seconds=.55)
def _():
    rng = np.random.default_rng(32); s = .55; t = T(s); m = Mix(s)
    m.layer(drum(s, 150, 72, .02, .06, 1.0), -19)
    m.layer(modes(s, [(118, 1, .05), (236, .7, .035), (411, .5, .022), (890, .3, .012), (1710, .2, .007)], rng), -21)
    m.layer(bandpass(rng.standard_normal(len(t)), 500, 7000) * (np.exp(-t / .006) + .1 * np.exp(-t / .05)), -23)
    m.layer(pages(rng, s, 7, .05, .3) * np.exp(-t / .15), -31)
    y = mono(m.y); return fades(y + mono(room(y, .4, 5, 4000, seed=3))[:len(y)] * .4, .001, .1)

@sound('smite', 'skill__smite', 'A real church bell in bronze: two dozen partials that beat against each other, the clapper on top, an organ chord swelling under it.', seconds=2.6)
def _():
    rng = np.random.default_rng(33); s = 2.6; t = T(s); m = Mix(s)
    m.layer(bell(s, 261.6, rng, 1.0, .85), -16)
    m.layer(boomer(s, 110, 46, .05, .16, .8, at=.9), -21)
    m.layer(organ(s, [36, 48, 55, 60, 64, 67], .16, .7), -25)
    m.layer(hiss(rng, s, [(3800 * 2 ** (-t * .8), .8, np.clip(t / .01, 0, 1) * np.exp(-t / .22)), (8000, .5, .3 * np.exp(-t / .1))]), -29)
    for k, f in enumerate((1046.5, 1318.5, 1568, 2093)): m.layer(glint(1.4, f, rng, .4), -35 - k, .05 + .05 * k)
    y = mono(m.y); return fades(y + mono(room(y, 2.2, 16, 4200, seed=5))[:len(y)] * .5, .001, .7)

# ---------------------------------------------------------------- the Hatred Neutralizer

@sound('neutralize_cast', 'skill__neutralize_cast', 'A splash of holy water flung out: a wet rush, droplets, and a glass harmonica chord that blooms and rings.', seconds=1.15)
def _():
    rng = np.random.default_rng(1412); s = 1.15; t = T(s); n = len(t); m = Mix(s)
    a = np.clip(t / .012, 0, 1) * np.exp(-t / .3)
    m.layer(hiss(rng, s, [(3600 * 2 ** (-2.2 * np.clip(t / .7, 0, 1)), .6, a * (1 + .4 * slow(rng, n, 30))), (230, .8, 1.3 * np.exp(-t / .08) * np.clip(t / .01, 0, 1)), (7500 * 2 ** (-t), .5, .3 * a), (1100, .7, .3 * a)]), -15)
    d = np.zeros(n)
    for _k in range(34):
        i = int((.02 + .7 * rng.random() ** 1.7) * SR); f = 700 * 2 ** (rng.random() * 1.9); q = int(.05 * SR); tt = np.arange(q) / SR
        w = np.sin(TAU * np.cumsum(f * (1 + 1.4 * tt / .05)) / SR) * np.exp(-tt / .011) * rng.uniform(.2, 1); d[i:i + q] += w[:max(n - i, 0)]
    m.layer(d, -25)
    for k, f in enumerate((329.6, 659.3, 830.6, 987.8, 1318.5)):
        vib = 1 + .0022 * np.sin(TAU * (4.6 + .3 * k) * t + k); e = np.clip((t - .015 * k) / .07, 0, 1) * np.exp(-t / .5)
        m.layer((np.sin(TAU * np.cumsum(f * vib) / SR) + .22 * np.sin(TAU * np.cumsum(2 * f * vib * 1.001) / SR) + .1 * np.sin(TAU * np.cumsum(3 * f * vib) / SR)) * e, -25 - k * .8, pan=0)
    m.layer(glint(s, 2637, rng, .25), -33)
    y = mono(m.y); return fades(y + mono(room(y, 1.3, 11, 5500, seed=6))[:n] * .45, .002, .3)

@sound('neutralize_quench', 'skill__neutralize_quench', 'Water on embers: a violent hiss of steam, spitting, and the demon fire groaning as it goes out.', seconds=1.25)
def _():
    rng = np.random.default_rng(1414); s = 1.25; t = T(s); n = len(t); m = Mix(s); a = np.clip(t / .012, 0, 1) * np.exp(-t / .3)
    m.layer(hiss(rng, s, [(3300 * 2 ** (-.7 * t), .8, a * (1 + .5 * slow(rng, n, 26))), (7600, .6, .5 * a), (900, .7, .35 * a * (1 + .6 * slow(rng, n, 12)))]), -19)
    m.add(grains(rng, s, 130, lambda u: .01 + 1.0 * u ** 1.8, lambda u: .004 + .012 * u, lambda u: 900 * 2 ** (3 * u), lambda u: .08 + .6 * u ** 3) * np.exp(-t / .5) * .35)
    m.layer(throat(rng, [(0, 165), (.3, 120), (.9, 52), (s, 46)], [(0, 'AH'), (.35, 'OH'), (.9, 'OO')], s, .72, np.clip(t / .03, 0, 1) * np.exp(-t / .4), .12, .75, .5, .55, 2400), -20)
    m.layer(fire(rng, s, 420) * np.exp(-t / .16), -22)
    y = mono(m.y); return fades(y, .002, .35)

# ---------------------------------------------------------------- the Vacuum Orb

WIND = [146.8, 220.0, 293.7, 370.0, 440.0, 587.3]

@sound('vacuum_open', 'skill__vacuum_open', 'Heaven takes a breath: a deep drum, wind tearing upward, a small choir opening its mouth, bells running up.', seconds=1.5)
def _():
    rng = np.random.default_rng(7703); s = 1.5; t = T(s); n = len(t); m = Mix(s)
    m.layer(boomer(s, 115, 36, .08, .2, 1.0, at=.85), -17)
    up = np.clip(t / .32, 0, 1); a = np.sin(up * np.pi / 2) ** 1.4 * (1 - .85 * np.clip((t - .35) / 1.1, 0, 1)); fc = 280 * 2 ** (3.1 * up ** 1.4 - 1.3 * np.clip((t - .32) / .7, 0, 1)) * 2 ** (.25 * slow(rng, n, 5))
    m.layer(hiss(rng, s, [(fc, .28, 1.0 * a), (fc * 1.9, .35, .45 * a), (130, .7, .9 * a), (7000, .5, .1 * a)]), -18)
    m.layer(singers(rng, s, WIND[:5], np.clip((t - .04) / .32, 0, 1) ** 1.3 * (1 - np.clip((t - .6) / .85, 0, 1)), (('OO', 0), ('AH', .3), ('AH', 1)), each=2), -20)
    for k, f in enumerate((587.3, 740, 880, 1174.7, 1480, 1760, 2349.3)): m.layer(glint(.9, f, rng, .3), -28 - k * .5, .02 + .045 * k)
    y = mono(m.y); return fades(y + mono(room(y, 1.4, 13, 4500, seed=8))[:n] * .4, .002, .35)

@sound('vacuum_suck', 'skill__vacuum_suck', 'A howling whirlwind: the wind turns round you once a second, whistles and tears, with a deep pull and voices lost in it.', seconds=4.0, loop_=True)
def _():
    rng = np.random.default_rng(7701); s = 4.0; x = s + .5; t = T(x); n = len(t); m = Mix(x)
    turn = np.sin(TAU * t); w = 900 * 2 ** (.55 * turn + .35 * slow(rng, n, 1.3)); g = np.clip(.8 + .3 * turn + .25 * slow(rng, n, 6), .2, 2)
    m.layer(hiss(rng, x, [(w, .16, 1.2 * g), (w * 1.52, .13, .7 * g), (w * .5, .5, .8), (3200 * 2 ** (.3 * turn), .7, .16 * g), (90, .7, 1.1), (7500, .5, .04 * g)]), -20)
    m.layer(singers(rng, x, [146.8, 220.0, 370.0], .7 + .3 * np.sin(TAU * t / 4), (('OO', 0), ('OH', .5), ('OO', 1)), each=2, breath=.12), -30)
    m.layer(np.sin(TAU * 41.25 * t) * (.6 + .4 * np.sin(TAU * t / 2)) + .4 * np.sin(TAU * 82.5 * t), -34)
    y = loop(m.y, s)
    r = np.zeros((int(s * SR) + 2 * SR, 2))
    for _k in range(6):
        b = glint(1.2, [1174.7, 1318.5, 1480, 1760, 1975.5][rng.integers(5)], rng, .4); i = int(rng.uniform(0, s) * SR); r[i:i + len(b)] += (b * db(-38 - lab.loud(b, SR, .1)))[:, None]
    q = int(s * SR); r[:2 * SR] += r[q:q + 2 * SR]; return mono(y + r[:q])

@sound('vacuum_caught', 'skill__vacuum_caught', 'Got one: the choir blazes and pulses between two chords, a hand bell rings the alarm, holy sparks crackle.', seconds=2.0, loop_=True)
def _():
    rng = np.random.default_rng(7702); s = 2.0; x = s + .2; t = T(x); n = len(t); beat = np.mod(t * 4, 1); gate = .4 + .6 * np.clip(beat / .05, 0, 1) * np.exp(-beat * 2.6); m = Mix(x)
    half = np.mod(t, 2.0); A = np.clip(np.minimum((half + .02) / .04, (1.02 - half) / .04), 0, 1) + np.clip((half - 1.98) / .04, 0, 1); A = np.clip(A, 0, 1)
    ch = singers(rng, x, [146.8, 293.7, 440, 587.3, 740], gate * np.sqrt(A), (('AH', 0), ('AH', 1)), each=2) + singers(rng, x, [116.5, 233.1, 349.2, 587.3, 698.5], gate * np.sqrt(1 - A), (('AH', 0), ('AH', 1)), each=2)
    m.layer(ch, -18); hb = np.mod(t * 2, 1)
    m.layer(np.sin(TAU * 73.4 * t) * np.clip(hb / .01, 0, 1) * np.exp(-hb * 8), -26); m.layer(hiss(rng, x, [(4200, .8, gate)]), -34)
    y = loop(m.y, s, .15); r = np.zeros((int(s * SR) + SR, 2))
    for b in range(8): g = glint(.9, 1760 if b % 2 == 0 else 2349.3, rng, .13); i = int((.25 * b + .01) * SR); r[i:i + len(g)] += (g * db(-27 - lab.loud(g, SR, .1)))[:, None]
    q = int(s * SR); r[:SR] += r[q:q + SR]; return mono(y + r[:q]) + embers(rng, s, 60, .07) * np.clip((s - T(s)) / .04, 0, 1)

@sound('vacuum_close', 'skill__vacuum_close', 'The whirlwind is swallowed: it spirals down faster and faster, shuts with a thump, and bells fall after it.', seconds=1.6)
def _():
    rng = np.random.default_rng(7704); s = 1.6; hit = .42; t = T(s); n = len(t); k = np.clip(t / hit, 0, 1); a = np.where(t < hit, k ** 1.9 * np.clip(t / .03, 0, 1), np.exp(-np.maximum(t - hit, 0) / .02)); m = Mix(s)
    spin = 1 + .55 * np.sin(TAU * np.cumsum(4 + 26 * k ** 2) / SR)
    fc = 2700 * 2 ** (-3.3 * k ** 1.4); m.layer(hiss(rng, s, [(fc, .22, a * spin), (fc * 1.7, .3, .4 * a * spin), (180, .7, .7 * a)]), -22.5)
    m.layer(boomer(s - hit, 105, 36, .06, .15, .9, at=1.0), -17, hit)
    af = np.clip(t - hit + .03, 0, None); m.layer(singers(rng, s, [293.7, 440, 587.3, 740], np.clip(af / .12, 0, 1) * np.exp(-af / .42), (('EH', 0), ('OO', 1)), each=2, breath=.1), -25)
    for b, f in enumerate((2349.3, 1975.5, 1760, 1480, 1174.7, 880)): m.layer(glint(.9, f, rng, .3), -29 - b * .4, hit + .03 + .06 * b)
    y = mono(m.y); return fades(y + mono(room(y, 1.3, 13, 4500, seed=9))[:n] * .4, .002, .4)

@sound('throw_vacuum', 'skill__throw_vacuum', 'The orb leaves the hand humming like a wet finger on a glass, air curling round it. (Also never hooked up: today the throw is silent.)', seconds=.45)
def _():
    rng = np.random.default_rng(41); s = .45; t = T(s); e = np.sin(np.pi * (t / s) ** .7) ** 1.5; m = Mix(s); f = curve([(0, 440), (.2, 660), (s, 587)], len(t), 'pitch')
    m.layer(hiss(rng, s, [(900 * 2 ** (1.1 * np.sin(np.pi * t / s)), .4, e), (200, .7, .8 * e), (5000, .6, .08 * e)]), -23)
    m.layer((np.sin(TAU * np.cumsum(f) / SR) + .3 * np.sin(TAU * np.cumsum(f * 2.003) / SR)) * e * (1 + .4 * np.sin(TAU * 17 * t)), -26); m.layer(glint(s, 1760, rng, .12), -34, .03)
    return mono(m.y)

@sound('impact_vacuum', 'skill__impact_vacuum', 'The orb touching down: a glassy tock with some weight behind it.', seconds=.2)
def _():
    rng = np.random.default_rng(42); s = .2; m = Mix(s); m.layer(glint(s, 1318.5, rng, .06), -24); m.layer(modes(s, [(420, 1, .02), (930, .6, .012), (2150, .3, .006)], rng), -23); m.layer(drum(s, 190, 95, .012, .03), -24)
    return fades(mono(m.y), .001, .05)

# ---------------------------------------------------------------- moments that are silent today (proposals)

@sound('dash', '', 'Flying Dash is silent today. A proposal: one hard beat of feathered wings and the air torn open.', seconds=.55)
def _():
    rng = np.random.default_rng(51); s = .55; t = T(s); m = Mix(s); e = np.sin(np.pi * (t / s) ** .5) ** 1.6
    m.layer(hiss(rng, s, [(700 * 2 ** (1.7 * np.sin(np.pi * t / s)), .5, e), (180, .7, 1.1 * e), (5200, .6, .14 * e)]) * (1 + .35 * slow(rng, len(t), 26)), -18)
    m.layer(wing(rng, s, .06, 2400), -18); m.layer(pages(rng, s, 12, .02, .3) * np.exp(-t / .15), -28); return fades(mono(m.y), .003, .15)

@sound('kick', '', 'Holy Kick has no sound of its own today (only the little bell when it hits a demon). A proposal: a swing of cloth and a comic, meaty thump.', seconds=.4)
def _():
    rng = np.random.default_rng(52); s = .4; t = T(s); h = .07; m = Mix(s)
    m.layer(hiss(rng, s, [(500 * 2 ** (1.5 * np.clip(t / h, 0, 1)), .6, np.where(t < h, (t / h) ** 1.5, np.exp(-np.maximum(t - h, 0) / .02)))]), -23); m.layer(boomer(s - h, 180, 62, .025, .06, 1.6, real='**/bdrum_muted_ff_rr1.wav', at=1.6), -16, h)
    m.layer(bandpass(rng.standard_normal(len(t)), 700, 6000) * np.exp(-t / .009), -21, h); m.layer(glint(.3, 1568, rng, .08), -33, h); y = mono(m.y); return fades(y + mono(room(y, .4, 6, 4500, seed=11))[:len(y)] * .3, .002, .1)
