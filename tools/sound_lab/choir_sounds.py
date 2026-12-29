"""The sounds of "Choir Practice": what each instrument says when somebody bumps into it (three takes each), the Great Organ's five
chords, and the stage curtain running on its rail.

    python choir_sounds.py [<work folder>] [<recordings>[;<recordings>...]] [--only=violin,organ_chord] [--ship] [--sndfile=<dll>]

writes <work>/<name>.wav (44.1 kHz, mono, 16 bit) and <work>/measured.json; with --ship also assets/sfx/<name>.ogg. The recordings are the
band's own (tools/band_stems.py says what lies where), and for the organ, the bagpipes, the harp and the curtain a third folder: harp/KSHarp_*.wav (VCSL's
Concert Harp) and made/*.wav (the others, turned into plain .wav). Credits and links in assets/sfx/README.txt. Every take has its own dice, so making
it again gives the same .wav, whatever else is made with it. Needs numpy and scipy, and libsndfile the way band_stems.py finds it.

How a knock is built: layers put on a short timeline (Buf). A layer is first brought to one loudness, then turned up or down in dB, so the
numbers in the recipes are what the ear gets, not what the microphone gave. Most have a soft thump under them (wood, brass): that is the
bump; the rest is the accident."""
import json, os, re, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
import band_stems as B                                          # (first: it keeps numpy to one thread, so sums repeat to the last bit)
import numpy as np
from scipy import signal as S
from scipy.ndimage import gaussian_filter1d, minimum_filter1d

SR = 44100
TAU = 2 * np.pi
WORK = 'E:/PersonalProjects/v015_previews/choir_practice/sound/work'
RECORDINGS = 'E:/PersonalProjects/v015_previews/band_dec21/src;E:/PersonalProjects/v015_previews/band_rest_dec21/src;E:/PersonalProjects/v015_previews/choir_practice/sound/src2'
REPO = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..'))
KNOCK, CHORD, CURTAIN, THROW, LAND = -16., -13., -18., -29.5, -28.      # how loud each kind is heard (LUFS, its loudest fifth of a second)
TOP = .84                                                       # no peak over this (-1.5 dBFS: Vorbis may add a little)


# ---------------------------------------------------------------- measuring, and small tools

def loud(x, win=.2):        # the K-weighted level of the loudest `win` seconds (LUFS)
    y = B.kw(x, SR)
    n = int(win * SR)
    c = np.cumsum(np.r_[0, np.r_[y, np.zeros(n)] ** 2])
    return -.691 + 10 * np.log10((c[n:] - c[:-n]).max() / n + 1e-12)


def db(v):
    return 10 ** (v / 20)


def line(pts, n):           # through [(seconds, value), ...], eased
    t = np.arange(n) / SR
    p, v = np.array(pts, float).T
    if len(p) < 2:
        return np.full(n, v[0])
    k = np.clip(np.searchsorted(p, t, 'right') - 1, 0, len(p) - 2)
    u = np.clip((t - p[k]) / np.maximum(p[k + 1] - p[k], 1e-6), 0, 1)
    return v[k] + (v[k + 1] - v[k]) * (.5 - .5 * np.cos(np.pi * u))


def band(x, lo, hi, order=2):
    if lo:
        x = S.sosfilt(S.butter(order, lo, 'hp', fs=SR, output='sos'), x)
    return S.sosfilt(S.butter(order, hi, 'lp', fs=SR, output='sos'), x) if hi else x


def die(x, start, tau):     # damped by a hand from second `start` on
    t = np.arange(len(x)) / SR
    return x * np.exp(-np.maximum(t - start, 0) / tau)


def wander(rng, n, hz):     # a slow random drift, about -1 to 1
    x = np.interp(np.arange(n) / SR * hz, np.arange(int(n / SR * hz) + 3), rng.normal(size=int(n / SR * hz) + 3))
    return gaussian_filter1d(x, SR / hz / 4) * .9


_kept = {}


def rec(pat, thr=.1, pre=.002, at=0.):      # a recording by its path pattern: 44.1 kHz, one side, silence in front cut
    if pat not in _kept:
        x, r = B.sound(sorted(B.found(pat))[0])
        x = x.mean(1)
        if r != SR:
            x = S.resample_poly(x, SR // 100, r // 100)
        _kept[pat] = x / abs(x).max()
    x = _kept[pat]
    return B.cut(x[int(at * SR):], SR, pre, thr)


def bent(x, sec, cents, frm=0.):            # `sec` seconds of x with its pitch pulled about: cents, or [(seconds, cents), ...]
    n = int(sec * SR)
    c = line(cents, n) if isinstance(cents, list) else np.full(n, float(cents))
    return B.read(B.quad(x), frm * SR + np.r_[0, np.cumsum(2 ** (c[:-1] / 1200))])


def flap(rng, n, hz, depth, sharp=2.):      # lips or a reed that flutter instead of singing: uneven gulps, `hz` a second
    h = hz if np.ndim(hz) else np.full(n, float(hz))
    ph = np.cumsum(h * (1 + .35 * wander(rng, n, 30))) / SR
    return 1 - depth * (.5 + .5 * np.cos(TAU * ph)) ** sharp


def shape(x, pts):          # its loudness over time, [(seconds, 0..1), ...]
    return x * line(pts, len(x))


def modes(rng, sec, parts, soft=.0008):     # a struck thing: [(Hz, level, seconds to 1/e), ...]
    t = np.arange(int(sec * SR)) / SR
    y = sum(a * np.sin(TAU * f * t + rng.uniform(0, .6)) * np.exp(-t / d) for f, a, d in parts if f < 19000)
    return y * (1 - np.exp(-t / soft))


def puff(rng, sec, lo, hi, tau, up=.001):   # a burst of noise
    n = int(sec * SR)
    t = np.arange(n) / SR
    return band(rng.normal(size=n + 500), lo, hi)[500:] * np.exp(-t / tau) * (1 - np.exp(-t / up))


def wood(rng, f, ring=.06, hard=.5):        # a wooden body bumped: its air, its plates, the tick of what hit it
    parts = [(f * q * rng.uniform(.98, 1.02), a, ring / q ** .55) for q, a in
             ((1, 1.), (1.58, .7), (2.13, .5), (2.9, .32), (3.8, .22), (5.3, .12), (7.1, .06))]
    y = modes(rng, .5, parts, .0016)
    return y / abs(y).max() + hard * .5 * puff(rng, .5, 250, 900 + 2600 * hard, .009)


def brass(rng, f, ring=.05):                # a tube of thin brass knocked: a dull tonk with a little ring
    parts = [(f * q * rng.uniform(.99, 1.01), a, ring / q ** .4) for q, a in ((1, 1.), (1.51, .8), (2.27, .7), (3.42, .45), (4.9, .3), (6.8, .16))]
    y = modes(rng, .4, parts, .0008)
    return y / abs(y).max() + .22 * puff(rng, .4, 600, 5000, .004)


def tail(x, rng, rt, wet, dark=5000):       # the hint of a room: its first echoes, then a tail that darkens. `wet` in dB against the sound
    n = int(1.3 * rt * SR)
    t = np.arange(n) / SR
    ir = np.zeros(n)
    for q in np.sort(rng.uniform(.006, .05, 10)):
        ir[int(q * SR)] += rng.choice([-1, 1]) * (1 - q / .07)
    z = rng.normal(size=n) * (1 - np.exp(-np.maximum(t - .01, 0) / .02))
    late = sum(band(z, lo, hi) * 10 ** (-3 * t / (rt * k)) for lo, hi, k in ((130, 500, 1.), (500, 2000, .9), (2000, dark, .55)))
    ir = band(ir, 0, dark, 1)
    ir = .6 * ir / np.sqrt((ir ** 2).sum()) + .8 * late / np.sqrt((late ** 2).sum())
    w = S.fftconvolve(np.r_[x, np.zeros(n)], ir)[:len(x) + n]
    return np.r_[x, np.zeros(n)] + w * db(wet) * np.sqrt((x ** 2).sum() / (w ** 2).sum())


class Buf:                  # a short timeline
    def __init__(b, sec):
        b.y = np.zeros(int(sec * SR))

    def put(b, x, t=0., gain=0.):
        """x at second t, `gain` dB above the common loudness"""
        i = int(t * SR)
        x = x[:len(b.y) - i] * db(gain - 20 - loud(x))
        k = min(len(x), int(.004 * SR))
        x[-k:] = x[-k:] * np.linspace(1, 0, k)
        b.y[i:i + len(x)] += x
        return b


def finish(x, want, sec, floor=45, out=.12):    # to its length and loudness, the hardest strokes held back a few ms ahead of them
    x = band(x, floor, 0)
    e = np.sqrt(S.fftconvolve(x ** 2, np.ones(882) / 882, 'same').clip(0))
    n = min(int(sec * SR), np.nonzero(e > .0025 * e.max())[0][-1] + int(.03 * SR), len(x))     # (no silence shipped behind it)
    x = x[:n].copy()
    k = int(out * SR)
    x[-k:] *= B.fall(k)
    x[:44] *= np.linspace(0, 1, 44)
    for _ in range(4):
        x = x * db(want - loud(x))
        g = np.minimum(1, TOP / np.maximum(abs(x), 1e-9))
        x = x * gaussian_filter1d(minimum_filter1d(g, 265), 44)
    x[:8] *= np.linspace(0, 1, 8)
    x[-1] = 0
    return x


_banks = {}


def bank(name):             # the band's own tuned recordings, read once
    if name not in _banks:
        _banks[name] = {'strings': B.guitars, 'keys': B.harpsichords,
                        'open': lambda: B.takes('organ', r'Man3Open_(.*?)[_.]', 2, (36, 96), True).even(.3, 3., colour=.6).ready(),
                        'quiet': lambda: B.takes('organ', r'Man3Quiet_(.*?)_', 2, (36, 96), True).even(.3, 3., colour=.6).ready(),
                        'full': lambda: B.takes('organ_b', r'Full_Room_(.*?)_', 2, (36, 88), True).even(.2, 2.5, colour=.6).ready()}[name]()
    return _banks[name]


def string(m, sec, lean=0, n=0, cents=0.):      # a gut string: note m, played by the string `lean` half tones away (so it has a smaller or bigger body)
    return bank('strings').note(m, sec, n=n, lean=lean, cents=cents)


# ---------------------------------------------------------------- the knocks: each gives take 0, 1 or 2

def violin(rng, k):
    """an elbow in the open strings (gut strings an octave lower, sped up: that makes the body violin-sized), and the bow skids"""
    y = Buf(1.3)

    def pluck(m, t, g):
        y.put(B.curve(die(string(m, .7, -12, cents=rng.normal(0, 9)), .03, .075), {180: -5, 350: 1, 900: 0, 2800: 5, 7000: 2}, SR), t, g - 2)

    def skid(pat, t, sec, cents, g, rasp):
        x = bent(rec('violin/**/' + pat), sec, cents)
        n = len(x)
        x = shape(x, [(0, 1), (sec * .6, .8), (sec, 0)]) * flap(rng, n, line([(0, 75), (sec, 38)], n), rasp)
        hair = band(rng.normal(size=n), 2200, 7000) * abs(x) ** .5 * .12      # (the hair of the bow, scraping)
        y.put(x + hair * abs(x).max(), t, g)
    if k == 0:
        y.put(wood(rng, 285, .04, .6), 0, -2)
        for m, t, g in ((55, .008, 0), (62, .045, 0), (69, .1, -1.5), (76, .15, -3)):
            pluck(m, t, g)
        skid('LLVln_spic_G4_v2_rr1*', .25, .30, [(0, -120), (.1, 40), (.3, 420)], 2, .5)
    elif k == 1:
        skid('LLVln_spic_A4_v2_rr2*', 0, .24, [(0, 260), (.08, -60), (.24, -420)], 1.5, .6)
        y.put(wood(rng, 300, .035, .4), .16, -5)
        for m, t, g in ((69, .20, -1), (62, .26, 0), (55, .335, .5)):
            pluck(m, t, g)
    else:
        y.put(wood(rng, 270, .05, .7), 0, 0)
        pluck(62, .01, .5)
        pluck(69, .018, -1)
        skid('LLVln_spic_E5_v2_rr1*', .13, .15, [(0, 0), (.15, 300)], 0, .55)
        skid('LLVln_spic_C5_v2_rr1*', .33, .30, [(0, -200), (.1, -40), (.3, -520)], 2, .65)
        pluck(55, .56, -2.5)
    return tail(y.y, rng, .45, -15), [1.1, 1.0, 1.25][k]


def trumpet(rng, k):
    """knocked over with somebody's breath still in it: a cracked note that gives up, air in the tube, brass on the floor"""
    y = Buf(1.2)
    T = 'trumpet/**/Sum_SHTrumpet_stac_%s_v%d_rr%d*'

    def breath(t, sec, g):
        n = int(sec * SR)
        x = rng.normal(size=n + 500)
        x = (band(x, 500, 1500) + .8 * band(x, 1900, 3600) + .25 * band(x, 5000, 9000))[500:]
        y.put(shape(x, [(0, 0), (sec * .3, 1), (sec, 0)]), t, g)
    if k == 0:
        y.put(brass(rng, 690), 0, -4)
        breath(0, .12, -11)
        x = bent(rec(T % ('D#3', 3, 1), pre=.001), .42, [(0, -120), (.05, 30), (.2, 0), (.42, -600)])
        y.put(shape(x, [(0, 1), (.2, .9), (.42, 0)]) * flap(rng, len(x), 34, .35), .035, 2)
        breath(.36, .28, -11)
        y.put(brass(rng, 1050, .03), .6, -10)
    elif k == 1:
        a = shape(bent(rec(T % ('F4', 3, 1)), .11, [(0, 0), (.11, 90)]), [(0, 1), (.08, 1), (.11, 0)])      # it cracks, and falls to the note under it
        b = shape(bent(rec(T % ('A#3', 3, 2), pre=.001), .36, [(0, 60), (.1, -20), (.36, -380)]), [(0, .2), (.02, 1), (.2, .85), (.36, 0)])
        breath(0, .06, -12)
        y.put(a, .004, 1)
        y.put(b, .1, 2)
        y.put(brass(rng, 780), .4, -5)
        y.put(brass(rng, 930, .035), .49, -9)
    else:
        y.put(brass(rng, 610, .06), 0, -2)
        y.put(brass(rng, 820, .04), .07, -7)
        for t, sec, c, g in ((.16, .13, 0, 0), (.30, .34, -250, 1.5)):          # "pa-paaa", the second one flat
            x = bent(rec(T % ('G3', 3, 1 if t < .2 else 2), pre=.001), sec, [(0, c - 80), (.04, c), (sec, c - (60 if t < .2 else 500))])
            y.put(shape(x, [(0, 1), (sec * .6, .9), (sec, 0)]) * flap(rng, len(x), 41, .3), t, g)
        breath(.56, .3, -10)
    return tail(y.y, rng, .5, -14), [1.0, .85, 1.0][k]


def guitar(rng, k):
    """a sleeve across the open strings"""
    y = Buf(1.8)
    E = [40, 45, 50, 55, 59, 64]
    if k == 0:                  # all six, top to bottom, not one of them on time
        y.put(wood(rng, 104, .07, .45), 0, -3)
        t = .006
        for i, m in enumerate(E):
            y.put(die(string(m, 1.7, n=i % 2, cents=rng.normal(0, 6)), .7, .28), t, -1.5 + rng.normal(0, .8) - (1.5 if i == 5 else 0))
            t += rng.uniform(.022, .042)
    elif k == 1:                # the thin ones, from below, and a flat hand to make it stop
        t = .0
        for i, m in enumerate(E[:1:-1]):
            y.put(die(string(m, 1.2, n=1, cents=rng.normal(0, 6)), .36, .03), t, rng.normal(0, .8))
            t += rng.uniform(.016, .03)
        y.put(wood(rng, 112, .06, .7), .36, -4)
        for i, m in enumerate((40, 45)):                                        # (the hand lets go: the low ones hum on)
            y.put(string(m, 1.2, cents=rng.normal(0, 4)) * line([(0, 0), (.05, 1), (1., .4)], int(1.2 * SR)), .38 + .01 * i, -8)
    else:                       # a thumb falls off the low strings one by one
        y.put(wood(rng, 98, .08, .3), 0, -5)
        for i, (m, t) in enumerate(((40, .0), (45, .14), (50, .245), (55, .46))):
            y.put(die(string(m, 1.5, n=2 if i == 1 else 0, cents=-10 * i), .75 - t, .25), t, [1, 0, -1, .5][i])
        y.put(wood(rng, 190, .03, .8), .475, -6)
    return tail(y.y, rng, .5, -16), [1.6, 1.3, 1.55][k]


def bass(rng, k):
    """one deep pluck, and the big box it lives in"""
    y = Buf(1.8)
    P = 'bass_b/**/BKCtbss_Pizz_%s_v%d_rr%d*'
    if k == 0:
        y.put(wood(rng, 68, .11, .35), 0, -1)
        y.put(die(bent(rec(P % ('E0', 3, 1)), 1.6, [(0, 25), (.2, 0)]), .7, .3), .02, 2)
    elif k == 1:                # the string slaps the fingerboard
        x = bent(rec(P % ('A#0', 3, 1)), 1.4, [(0, -40), (.12, -100)])
        y.put(die(x, .5, .25), 0, 2)
        n = int(.35 * SR)
        slap = band(rng.normal(size=n), 700, 3200) * np.maximum(0, np.sin(TAU * 55 * np.arange(n) / SR)) ** 6 * np.exp(-np.arange(n) / SR / .07)
        y.put(slap, .012, -8)
        y.put(wood(rng, 82, .08, .8), .006, -5)
        y.put(wood(rng, 74, .1, .3), .33, -6)
    else:                       # it tips: a thump, then the string, going flat
        y.put(wood(rng, 61, .12, .5), 0, 1)
        y.put(die(bent(rec(P % ('G0', 3, 2)), 1.4, [(0, 0), (.25, 0), (.8, -170)]), .55, .25), .17, 1.5)
        y.put(wood(rng, 71, .08, .2), .52, -8)
    return B.curve(tail(y.y, rng, .5, -17), {60: -4, 120: 0, 300: 4, 800: 5, 2500: 3, 8000: 0}, SR), [1.5, 1.35, 1.5][k]


def tuba(rng, k):
    """rude"""
    y = Buf(1.3)

    def blat(pat, t, sec, cents, hz, depth, g):
        x = bent(rec('tuba/**/Tuba3_stac_%s_v2_rr%d*' % pat, pre=.001), sec, cents)
        n = len(x)
        x = shape(x, [(0, 1), (sec * .65, .85), (sec, 0)]) * flap(rng, n, line([(0, hz[0]), (sec, hz[1])], n), depth, 1.6)
        x /= abs(x).max()
        y.put(np.tanh(2.6 * x) + .10 * band(rng.normal(size=n), 300, 1800) * abs(x), t, g)
    if k == 0:
        y.put(brass(rng, 240, .07), 0, -8)
        blat(('A#0', 1), .012, .42, [(0, -150), (.06, 40), (.25, 0), (.42, -420)], (27, 17), .75, 1)
    elif k == 1:                # "bup... braaap"
        blat(('F1', 1), 0, .13, [(0, 0), (.13, -120)], (31, 28), .5, -1)
        blat(('D#1', 2), .2, .5, [(0, -260), (.07, -80), (.5, -560)], (25, 13), .85, 1)
        y.put(brass(rng, 265, .06), .19, -11)
    else:                       # sat on
        blat(('D#1', 3), 0, .62, [(0, 120), (.12, 0), (.62, -900)], (34, 11), .9, 1)
        y.put(brass(rng, 210, .09), .5, -7)
        y.put(brass(rng, 330, .05), .6, -12)
    return tail(y.y, rng, .45, -16), [.75, .95, .95][k]


def accordion(rng, k):
    """the bellows sag open, and two reeds that never liked each other get the wind"""
    y = Buf(1.6)

    def reeds(ns, t, sec, cents, env, g):
        z = np.zeros(int(sec * SR))
        for i, (n, off) in enumerate(ns):
            c = [(a, b * (1 + .15 * i) + off) for a, b in cents]
            x = bent(rec('accordion/**/Button Accordion HN %s.flac' % n, thr=.25, at=.08), sec, c, .02 + .01 * i)
            z += x * db(-20 - loud(x))
        y.put(shape(z, env), t, g)

    def wheeze(t, sec, env, g):
        n = int(sec * SR)
        x = rng.normal(size=n + 500)
        x = (band(x, 350, 1100) + .7 * band(x, 1500, 3800))[500:] * (1 + .5 * wander(rng, n, 18))
        y.put(shape(x, env), t, g)
    if k == 0:
        wheeze(0, .95, [(0, .55), (.12, 1), (.6, .7), (.95, 0)], -7)
        reeds([('A4', 0), ('A4', 100)], .03, .8, [(0, -110), (.1, 0), (.45, -15), (.8, -190)], [(0, 0), (.07, 1), (.45, .8), (.8, 0)], 1)
        y.put(wood(rng, 170, .05, .7), 0, -6)
    elif k == 1:                # squeezed: in, and out again on the wrong ones
        reeds([('D5', 0), ('C5', 95)], 0, .24, [(0, -60), (.05, 10), (.24, 0)], [(0, .1), (.02, 1), (.18, .9), (.24, 0)], 0)
        reeds([('F#4', 0), ('G4', 15)], .29, .55, [(0, -130), (.08, 0), (.55, -260)], [(0, 0), (.05, 1), (.3, .85), (.55, 0)], 1)
        wheeze(.18, .8, [(0, 0), (.08, 1), (.4, .6), (.8, 0)], -8)
        for t in (.004, .285):
            y.put(rec('accordion/**/Button Accordion HN D5_rel.flac')[:int(.15 * SR)], t, -9)
    else:                       # it lies down slowly: "eeeooouh"
        reeds([('E5', 0), ('D5', 105)], .0, 1.15, [(0, 0), (.3, -20), (.7, -170), (1.15, -520)], [(0, .1), (.03, 1), (.5, .75), (1.15, 0)], 1)
        wheeze(.02, 1.3, [(0, .3), (.5, .7), (.95, 1), (1.3, 0)], -8)
        y.put(wood(rng, 150, .06, .5), 1.0, -9)
    return tail(y.y, rng, .5, -15), [1.15, 1.1, 1.5][k]


def organ(rng, k):
    """the little pipe organ, with the very pipes it plays its part in the band with (band_stems.py organ): somebody lands on its keys with a hip (a), an elbow
    slides up them (b), it is shoved, honks, and its wind runs out (c)"""
    y = Buf(2.2)
    y.put(wood(rng, [104, 118, 96][k], .07, .45), 0, [-4, -8, -2][k])
    z = np.zeros(len(y.y))
    blown = np.zeros(len(z))    # how many pipes have wind just now
    # the wind: a small bellows that is bumped shakes every pipe at once, and sinks when too many of them open together
    t = np.arange(len(z)) / SR
    shake, sink = [(30., 14.), (12., 9.), (55., 26.)][k]
    wind = -shake * np.exp(-t / .19) * np.cos(TAU * 6.3 * t) - sink * (1 - np.exp(-t / .16)) + 2.5 * wander(rng, len(z), 7)
    if k == 2:                  # (nobody pumps any more)
        wind += line([(0, 0), (.62, 0), (1.12, -260), (2.2, -420)], len(z))

    def key(m, at, held, g):
        i, off = int(at * SR), rng.uniform(.045, .075)
        n = int((held + off) * SR)
        c = wind[i:i + n] + line([(0, 0), (held, 0), (held + off, -45)], n)     # (a pipe goes flat as its wind is shut off)
        x = np.zeros(n)
        for b, up, h in (('open', 0, 0.), ('quiet', 0, -7.), ('open', 12, -7.)):     # (its two stops as in the band, and some of the octave. The open pipes
            pipe = bank(b)                                                          #  lead: the quiet ones are flutes, nearly a pure tone, and sound electric)
            if m + up <= max(pipe.t) + 3:
                j, take = pipe.pick(m + up, rng, [], 1.6)
                o = B.grab(j, take, m + up, n, 0., rng.normal(0, 4.), c + 3. * wander(rng, n, 9)) * db(h)
                x += o * db(line([(0, 0), (.62, 0), (1.12, -5), (2.2, -14)], len(z))[i:i + n]) if k == 2 and b == 'open' else o     # (little wind: the overtones go first)
        r = int(off * SR)
        x[-r:] *= B.fall(r)
        z[i:i + n] += x * db(g) * db(line([(0, 0), (.62, 0), (1.12, -7), (2.2, -20)], len(z))[i:i + n] if k == 2 else 0)
        blown[i:i + n] += 1
        y.put(wood(rng, rng.uniform(330, 560), .012, .8), max(0, at - .006), rng.normal(-16.5, 1.5))     # (the key's own clack, down and up again)
        y.put(wood(rng, rng.uniform(260, 420), .012, .5), at + held + rng.uniform(0, .02), rng.normal(-20, 1.5))
    if k == 0:                  # a handful of neighbors, none of them quite together; the last one sticks
        for m, at, held, g in ((62, .004, .37, 0), (64, .013, .29, -1), (65, .021, .41, 0), (67, .038, .26, -2), (69, .071, .34, -1), (60, .050, .53, -3)):
            key(m, at, held, g)
        y.put(wood(rng, 122, .06, .4), .40, -10)                                    # (and it rocks back)
    elif k == 1:
        whites = [m for m in range(55, 80) if m % 12 in (0, 2, 4, 5, 7, 9, 11)]
        at = .004
        for i, m in enumerate(whites[:-2]):
            key(m, at, rng.uniform(.085, .125), rng.normal(-1, 1.2))
            at += .043 * (1 - .35 * i / len(whites)) * rng.lognormal(0, .22)
        key(whites[-2], at, .34, 0)
        key(whites[-1], at + .021, .27, 0)
    else:
        for m, at, held, g in ((48, .004, .19, 2), (55, .016, .15, 0), (56, .030, .12, -2), (60, .285, .72, 1), (64, .300, .78, 0), (66, .322, .60, -1), (72, .41, .74, -1)):
            key(m, at, held, g)
    y.put(B.curve(z, {120: 0, 400: 0, 1500: 1, 4000: 0, 9000: -3}, SR), 0, 1)
    air = rng.normal(size=len(z) + 500)                                             # the wind itself: it leaks and hisses around the pipes that are open
    air = (band(air, 300, 1200) + .8 * band(air, 1800, 5200))[500:] * (1 + .45 * wander(rng, len(z), 22))
    much = gaussian_filter1d(np.minimum(blown, 5.) / 5, .012 * SR)
    y.put(air * much * (line([(0, .7), (.62, .8), (1.0, 1.), (2.2, 0)], len(z)) if k == 2 else 1), 0, [-13, -13, -11][k])
    return tail(y.y, rng, .8, -14, 5000), [1.25, 1.2, 1.55][k]


def xylophone(rng, k):
    """three bars tumble"""
    y = Buf(1.3)
    X = 'xylophone/**/Xylo_Hard_%s_%s_01*'
    clack = lambda t, g: y.put(wood(rng, 780, .012, 1.), t, g)

    def bar(n, how, t, cents, g):
        y.put(bent(rec(X % (n, how), pre=.001), .7, cents), t, g)
    if k == 0:                  # down
        for (n, c, g), t in zip((('G5', 80, 0), ('G5', -330, 0), ('C5', -60, .5)), (.0, .105, .235)):
            bar(n, 'ff', t, c, g)
            clack(t + .012, -12)
        bar('C5', 'pp', .30, -60, -8)
        clack(.38, -11)
    elif k == 1:                # up, and one more bounce
        for (n, c, g), t in zip((('G4', 150, 0), ('C5', 220, 0), ('G5', 190, 0)), (.0, .13, .215)):
            bar(n, 'ff', t, c, g)
            clack(t + .015, -12)
        for t, g in ((.33, -7), (.40, -11), (.45, -15)):
            bar('G5', 'pp', t, 190, g)
    else:                       # all over the place
        for (n, c, g), t in zip((('C5', 320, 0), ('G4', -120, .5), ('C6', -140, -1.5)), (.0, .075, .24)):
            bar(n, 'ff', t, c, g)
            clack(t + .01, -11)
        clack(.33, -8)
        clack(.40, -13)
    return tail(y.y, rng, .45, -16, 8000), [1.0, 1.05, .95][k]


def snare(rng, k):
    """the drum hardly minds; the wires under it won't shut up"""
    y = Buf(1.2)

    def drum(mic, v, r, t, g, hi=0):
        x = rec('snare_b/14p_basic/%s/sn_vl%d_rr%d.flac' % (mic, v, r), pre=.001)[:int(.45 * SR)]
        y.put(band(x, 0, hi) if hi else x, t, g)

    def wires(t, sec, g):       # they buzz against the skin at its own pitch, less and less
        n = int(sec * SR)
        u = np.arange(n) / SR
        x = band(rng.normal(size=n), 1800, 9500) * np.maximum(0, np.sin(TAU * 92 * u + 2.5 * wander(rng, n, 9))) ** 1.5
        y.put(x * np.exp(-u / (sec * .3)) * (1 - np.exp(-u / .004)) * (1 + .35 * wander(rng, n, 12)), t, g)
    if k == 0:
        drum('top', 5, 1, 0, 0, 2500)
        drum('btm', 3, 1, .001, -3)
        wires(.01, .85, -1)
        for i, t in enumerate((.12, .2, .265, .315, .355)):
            drum('btm', 2, 1 + i % 4, t, -8 - 2 * i)
    elif k == 1:                # it wobbles on its stand
        for i, (t, g) in enumerate(((0, 0), (.15, -2), (.27, -5), (.36, -8), (.43, -11), (.485, -14))):
            drum('btm', 3 - i // 2, 1 + i % 4, t, g - 1)
            drum('top', 2, 1 + i % 4, t, g - 4, 1800)
        wires(.02, .95, -2.5)
    else:                       # the rim first, then the skin
        y.put(wood(rng, 520, .018, 1.), 0, -2)
        y.put(modes(rng, .3, [(1630, .5, .03), (2740, 1, .035), (4120, .5, .02)]), 0, -9)
        drum('btm', 4, 2, .085, 0)
        drum('oh', 4, 2, .085, -4)
        wires(.09, .85, -1)
    return tail(y.y, rng, .4, -17, 8000), [.85, .95, .9][k]


def bassdrum(rng, k):
    """a soft boom, and the cymbal on top of it ticks"""
    y = Buf(1.7)
    D = 'bassdrum/**/BDrumNew_hit_v%d_rr%d_Sum.wav'

    def tick(t, g, loose=False, ring=.12):
        x = rec('bassdrum/**/HiHat_%s_Mid.wav' % ('HitLoose_rr1' if loose else 'HitC_v3_rr%d' % (1 if t < .1 else 2)), pre=.001)[:int(.6 * SR)]
        y.put(band(die(x, .03, ring), 1500, 0), t, g)
    if k == 0:
        y.put(die(rec(D % (3, 1), pre=.001), .5, .2), 0, 3)
        tick(.13, -4)
    elif k == 1:                # it bounces
        for t, g, v, r in ((0, 3, 5, 1), (.26, -1, 3, 2), (.42, -6, 2, 1)):
            y.put(die(rec(D % (v, r), pre=.001), .35, .15), t, g)
        tick(.05, -7, True, .1)
        tick(.31, -8)
    else:                       # the cymbal gets it first
        tick(0, -3, True, .16)
        y.put(die(rec(D % (5, 2), pre=.001), .5, .2), .14, 3)
        tick(.40, -9)
        tick(.47, -13)
    return tail(y.y, rng, .55, -17, 7000), [1.2, 1.25, 1.3][k]


def tambourine(rng, k):
    """jingles, jingles, jingles"""
    y = Buf(1.3)
    T = 'tambourine/**/'
    if k == 0:                  # tapped, and it settles
        y.put(rec(T + 'tamb3_rr1.wav', pre=.001), 0, 0)
        for t, n, g in ((.11, 'Tamb1_Hit_v1_rr1_Mid', -5), (.24, 'tambourine_up_rr1', -9), (.36, 'tambourine_up_rr2', -13)):
            y.put(rec(T + n + '.wav')[:int(.5 * SR)], t, g)
    elif k == 1:                # it rolls a little way
        x = rec(T + 'tamb2_rollSlow.wav', at=.2)[:int(.85 * SR)]
        y.put(shape(x, [(0, .75), (.1, 1), (.4, .6), (.85, 0)]), 0, 0)
        y.put(rec(T + 'tamb3_rr5.wav', pre=.001), .5, -4)
        y.put(rec(T + 'tamb2_rr3.wav'), .66, -9)
    else:                       # dropped: down, up, down, down
        for t, n, g in ((0, 'tamb2_rr1', 0), (.17, 'tamb3_rr3', -3), (.285, 'tamb3_rr6', -6), (.36, 'tamb3_rr7', -9), (.41, 'Tamb2_Shake_rr3_Mid', -10)):
            y.put(rec(T + n + '.wav', pre=.001)[:int(.45 * SR)], t, g)
    return band(tail(y.y, rng, .4, -18, 9000), 260, 0), [.9, 1.05, .9][k]


def highland():             # the three drones (the bass drone's own overtones, and the two tenors with the rest), and the chanter on its low G
    if 'highland' not in _banks:
        d, c = rec('made/highland_drones.wav'), rec('made/highland_chanter_low_g.wav')
        late = B.read(B.quad(d), np.arange(len(d)) - SR / 118.9 / 2)            # (half a turn of the bass drone later: its odd overtones are upside down)
        _banks['highland'] = (d - late) / 2, (d + late) / 2, c
    return _banks['highland']


def bagpipes(rng, k):
    """Highland pipes, somebody's elbow in the bag. The reeds don't slide: they growl until there is wind enough, and stop one after the other when it goes"""
    y = Buf(2.2)
    bass, tenors, chant = highland()

    def reeds(x, frm, t, sec, cents, env, g, growl):    # growl: [(seconds, 0..1), ...], how badly the reed speaks
        n = int(sec * SR)
        z = bent(x, sec, [(a, c * rng.uniform(.9, 1.1)) for a, c in cents], frm) * (1 + .05 * wander(rng, n, 7))
        w = line(growl, n)
        half = flap(rng, n, line([(0, 34), (sec, 27)], n), 1., 1.2)
        z = z * (1 - w + w * 1.5 * half) + w * .35 * abs(z).max() * band(rng.normal(size=n), 300, 2500) * half * abs(z) / abs(z).max()
        y.put(shape(z, env), t, g)

    def drones(t, off, g, sag=-90, up=.17):             # they start flat and rough, sag at the end, and quit one by one
        for x, stop, lv, frm in ((tenors, off, 0, .05), (bass, off - rng.uniform(.10, .16), -4, .2)):
            d = stop - t
            reeds(x, frm, t, d + .05, [(0, -330), (up * .6, -120), (up, 0), (d - .32, -8), (d, sag), (d + .05, sag * 1.6)],
                  [(0, .25), (.02, .9), (d - .1, 1), (d, .7), (d + .05, 0)], g + lv, [(0, 1), (up * 1.1, .05), (d - .3, .02), (d - .06, .75), (d + .05, 1)])

    def chanter(t, notes, g, squeal=70, choke=-130):    # notes: [(seconds, cents over low G), ...]; the fingers are quick, there is never a gap
        pts, a = [(0, notes[0][1] + squeal)], 0.
        for i, (d, c) in enumerate(notes):
            pts += [(a + (.035 if i == 0 else .003), c), (a + d, c)]
            a += d
        pts += [(a + .045, notes[-1][1] + choke)]
        reeds(chant, .3 + .4 * k, t, a + .045, pts, [(0, 0), (.007, 1), (a - .004, 1), (a + .045, 0)], g, [(0, .5), (.04, 0), (a - .03, 0), (a + .045, 1)])

    def bag(t, sec, g, lo=350, hi=3200):
        n = int(sec * SR)
        y.put(shape(band(rng.normal(size=n), lo, hi) * (1 + .3 * wander(rng, n, 16)), [(0, 0), (sec * .25, 1), (sec, 0)]), t, g)

    def slap(t, g):                                     # leather with air behind it
        y.put(modes(rng, .3, [(82, 1, .05), (131, .7, .04), (207, .4, .025)], .004) + .8 * puff(rng, .3, 120, 1300, .02, .003), t, g)
    slap(0, -9)
    if k == 0:                  # an elbow: they strike in, the chanter comes a moment late, and it all runs out
        drones(.01, 1.36, -4)
        chanter(.12, [(.05, 1404), (.44, 204), (.03, 1200), (.26, 0)], 2.5)
        bag(1.05, .6, -13)
    elif k == 1:                # half a tune by accident
        drones(.0, 1.12, -4.5, -120, .11)
        chanter(.05, [(.03, 1200), (.11, 204), (.045, 0), (.05, 204), (.045, 0), (.17, 204), (.028, 1200), (.27, 590)], 2.5, 40, -220)
        bag(.85, .55, -13)
    else:                       # sat on: too much wind (the chanter jumps up a register and falls back), then far too little
        drones(.0, 1.62, -2.5, -170, .09)
        chanter(.03, [(.09, 1290), (.03, 700), (.24, 40), (.12, -45)], 2, 160, -260)
        slap(.60, -14)
        bag(.55, 1.15, -11, 300, 2400)
    return tail(y.y, rng, .6, -14, 6000), [1.6, 1.35, 1.8][k]


def lute(rng, k):
    """its strings go in pairs, never quite in tune with each other, on a body like half a pear (strings 4 frets lower, moved up)"""
    y = Buf(1.6)

    def pair(m, t, g, stop=.45, tau=.2):
        a, b = string(m, 1.4, -5, 0, rng.normal(0, 4)), string(m + (12 if m < 58 else 0), 1.4, -5, 1, rng.choice([-1, 1]) * rng.uniform(7, 13))
        d = int(rng.uniform(.006, .012) * SR)
        a[d:] += b[:-d] * .75
        y.put(B.curve(die(a, stop, tau), {200: -5, 500: 0, 1500: 2.5, 4000: 4, 9000: 2}, SR), t, g)
    if k == 0:                  # rolled off by a sleeve
        y.put(wood(rng, 235, .035, .5), 0, -5)
        for m, t in ((55, .005), (60, .06), (65, .105), (69, .16), (74, .235)):
            pair(m, t, rng.normal(0, .6))
    elif k == 1:                # the high ones, and a knuckle on the shell
        for m, t in ((74, .0), (69, .05), (65, .115)):
            pair(m, t, rng.normal(0, .5), .3, .13)
        y.put(wood(rng, 250, .04, .9), .3, 0)
        y.put(wood(rng, 265, .03, .7), .4, -5)
        pair(60, .41, -4, .25, .15)
    else:                       # two, a rest, and one that twangs flat
        y.put(wood(rng, 225, .045, .6), 0, -3)
        pair(65, .004, 0, .2, .1)
        pair(74, .03, 0, .2, .1)
        pair(72, .30, 1, .5, .2)
        pair(73, .335, -2, .45, .2)
    return tail(y.y, rng, .45, -15, 7000), [1.3, 1.1, 1.3][k]


def harpsichord(rng, k):
    """an armful of keys, and every one of them lets go with a click"""
    y = Buf(1.4)
    keys, lets = bank('keys')

    def slap(ns, t, held, g):
        z = np.zeros(int(1.2 * SR))
        for m in ns:
            i = int(rng.uniform(0, .026) * SR) if m != ns[0] else 0
            h = held * rng.uniform(.8, 1.15)
            a = np.r_[B.release(keys.note(m, h + .1, cents=rng.normal(0, 3)), h, .035) * db(rng.normal(0, 1.2)), np.zeros(len(z))]
            a[int(h * SR):][:int(.4 * SR)] += lets.note(m, .4)[:int(.4 * SR)] * 4.5
            z[i:] += a[:len(z) - i]
        y.put(z, t, g)
    if k == 0:                  # an elbow
        y.put(wood(rng, 145, .05, .4), 0, -7)
        slap([60, 62, 63, 65, 66], .0, .26, 0)
    elif k == 1:                # a hand, and the other hand
        slap([72, 74, 75, 77], .0, .13, 0)
        slap([53, 55, 56, 59, 60], .24, .3, .5)
        y.put(wood(rng, 130, .05, .4), .24, -9)
    else:                       # sat on, from the low end to the middle
        y.put(wood(rng, 118, .07, .5), 0, -5)
        slap([48, 50, 52, 53, 56, 58, 61], .0, .42, .5)
        slap([79], .5, .1, -4)
    return band(tail(y.y, rng, .6, -13, 7000), 75, 0), [.95, 1.1, 1.15][k]


def harps():                # a concert harp, string by string (two strokes each)
    b = B.Bank()
    for f in sorted(B.found('harp/KSHarp_*.wav')):
        n, how = os.path.basename(f)[7:-4].split('_')
        if how == 'mf3':    # (hisses)
            continue
        x, r = B.rd(f)
        y = B.cut(x.mean(1)[:int(5 * r)], r, .002, .1)
        b.add(B.midi(n), y, r, B.f0(y[int(.05 * r):], r, B.hz(B.midi(n))))
    b.match(.4, .5)
    b.ready()
    return b


def harp(rng, k):
    """a harp that is bumped, not played: the box booms, every string it has shivers along, a few are caught, no two alike"""
    y = Buf(2.6)
    H = harp_strings()
    white = [m for m in range(43, 94) if m % 12 in (0, 2, 4, 5, 7, 9, 11)]

    def pull(m, t, g, held=None, buzz=0., snag=0., n=0):        # held: a hand is on it after so long; buzz: it rattles on something; snag: it was pulled aside
        s = 2.2
        c = rng.normal(0, 7)
        x = H.note(m, s, n=n, cents=c, bend=line([(0, snag), (.07, 0)], int(s * SR)) if snag else None)
        if held is not None:
            x = die(x, held, .022)
        if buzz:            # wherever the string swings far enough it touches: a spray of highs, once a turn, until it swings less
            e = np.sqrt(S.fftconvolve(x ** 2, np.ones(1323) / 1323, 'same').clip(1e-9))
            hit = np.maximum(0, x / (1.41 * e) - .45) * e * line([(0, 1), (.10, .8), (.45, 0)], len(x))
            hit = band(hit * (1 + .5 * wander(rng, len(x), 90)), 1200, 6000)
            x = x + buzz * hit * 3.5
        y.put(x, t, g)

    def box(t, g, f=98):    # the sound box and the pillar: a hollow boom, and a knock on lacquered wood
        y.put(modes(rng, .6, [(f, 1, .06), (f * 1.74, .9, .055), (f * 2.6, .7, .04), (f * 4.1, .45, .026), (f * 6.3, .25, .016)], .0018) + .25 * puff(rng, .6, 300, 2600, .009), t, g)

    def shiver(t, g):       # all of them, a little, not at once
        z = np.zeros(int(2.0 * SR))
        for m in white[2::2] if g < -9 else white[2:]:
            i = int(rng.uniform(0, .03) * SR)
            x = H.note(m, 1.9, n=1, cents=rng.normal(0, 6)) * db(rng.normal(-.12 * abs(m - 60), 2.5))
            z[i:i + len(x)] += x[:len(z) - i]
        y.put(band(z, 0, 1500, 1) * line([(0, 0), (.02, 1), (.25, .75), (2., .2)], len(z)), t, g)

    def cloth(t, sec, g):
        n = int(sec * SR)
        y.put(shape(band(rng.normal(size=n), 900, 5200) * (1 + .5 * wander(rng, n, 25)), [(0, 0), (sec * .3, 1), (sec, 0)]), t, g)
    if k == 0:                  # a shoulder: boom, two neighbors that hate each other, a dead one, one that buzzes, and it rocks back
        box(0, .5)
        shiver(.006, -5)
        for m, t, g, o in ((57, .018, -1, {}), (59, .031, 0, {}), (67, .075, -4, dict(held=.012)), (64, .172, -.5, dict(buzz=1.)), (52, .236, -3, dict(n=1))):
            pull(m, t, g, **o)
        box(.47, -7, 112)
        shiver(.475, -13)
        pull(72, .50, -8, n=1)
    elif k == 1:                # a sleeve caught in it: some ring, some don't, one is taken along and lets go late
        box(0, -5, 121)
        cloth(0, .5, -15)
        t = .012
        for i, m in enumerate((60, 62, 65, 67, 69, 71, 72, 76, 77, 81)):
            if i in (2, 5):
                pull(m, t, -4 + rng.normal(0, 1), held=.008)
            elif i == 6:
                t += .085
                pull(m, t, 2.5, snag=55., buzz=.5)
                t += .03
            else:
                pull(m, t, rng.normal(-2.5, 2.2), n=i % 2)
            t += .042 * rng.lognormal(0, .5)
        shiver(.05, -11)
        pull(79, t + .11, -7)
    else:                       # it tips, and is caught: a low one growls, two high ones clash, a hand shuts most of them up
        box(0, 0, 90)
        shiver(.004, -8)
        pull(45, .008, 1, held=.66, buzz=1.5)
        pull(50, .052, -2.5, held=.63)
        pull(76, .13, -4, held=.52)
        pull(77, .151, -3.5, held=.50)
        pull(74, .29, -5, n=1)                                                  # (missed by the hand)
        box(.65, -6, 131)
        cloth(.60, .14, -13)
    return band(die(tail(y.y, rng, .8, -14, 6000), [1.3, 1.45, 1.05][k], .3), 70, 0), [2.0, 2.2, 1.75][k]


def harp_strings():
    if 'harp' not in _banks:
        _banks['harp'] = harps()
    return _banks['harp']


def hand(rng, y, notes, t, gap, held, sec=1.8, dead=-1):        # fingers over the strings, [(note, dB), ...] from second t on: never quite even or quite in tune. A
    H = harp_strings()                                          # hand shuts them up one by one around `held`; string number `dead` is touched and hardly sounds
    for i, (m, g) in enumerate(notes):
        x = H.note(m, sec, n=i % 2, cents=rng.normal(0, 7))
        x = die(x, .014, .03) if i == dead else die(x, held - t + rng.uniform(-.09, .05), .07)
        y.put(x, t, g + rng.normal(0, 1.2))
        y.put(puff(rng, .06, 900, 4200, .007), max(0., t - .004), g - 21 + rng.normal(0, 2))    # (the fingertip)
        t += gap * rng.lognormal(0, .32)
    return t


def harp_throw(rng, k):
    """the Harpist's blessing leaves her hand: a quick run up five strings that wants to resolve (G7), one of them hardly caught"""
    y = Buf(1.6)
    hand(rng, y, [[(67, -1), (71, 0), (74, -7), (77, -1), (79, 1)],
                  [(62, 0), (67, -1), (71, 0), (74, 0), (77, -5.5)],
                  [(71, 0), (74, -1), (77, 0), (79, -6), (83, 0)]][k], .003, .044, .46, dead=[2, 4, 3][k])
    n = int(.42 * SR)           # (a sleeve and some air: it is thrown, not played)
    y.put(shape(band(rng.normal(size=n), 500, 2600) * (1 + .4 * wander(rng, n, 20)), [(0, .1), (.13, 1), (.42, 0)]), 0, -13)
    return band(tail(y.y, rng, .5, -18, 6000), 90, 0), .78


def harp_land(rng, k):
    """...and lands, its strings going: one snaps aside and rattles, the frame thuds, and the rest fall into the chord the run was asking for (C)"""
    y = Buf(2.4)
    H = harp_strings()
    s = 1.0
    m, late = [(57, .0), (62, .004), (55, .0)][k]
    x = H.note(m, s, n=1, cents=rng.normal(0, 8), bend=line([(0, 85.), (.06, 12.), (.2, -25.)], int(s * SR)))
    e = np.sqrt(S.fftconvolve(x ** 2, np.ones(1323) / 1323, 'same').clip(1e-9))
    buzz = band(np.maximum(0, x / (1.41 * e) - .45) * e * line([(0, 1), (.1, .7), (.3, 0)], len(x)), 1200, 6000)
    y.put(die(x + 2.6 * buzz, .16, .05), late, -3)
    y.put(modes(rng, .5, [(104, 1, .05), (181, .8, .045), (270, .6, .03), (430, .35, .02)], .0018) + .2 * puff(rng, .5, 300, 2400, .008), 0, -4)
    hand(rng, y, [[(48, 0), (60, -1), (64, 0), (67, -2), (72, 0), (76, -4)],
                  [(55, -1), (60, 0), (64, -5), (67, 0), (72, -1), (79, -3)],
                  [(48, -1), (55, -2), (64, 0), (67, 0), (72, -6), (76, 0)]][k], .022, .034, .66, 1.9, [3, 2, 4][k])
    y.put(modes(rng, .3, [(148, 1, .03), (262, .7, .025), (505, .3, .015)], .0015) + .3 * puff(rng, .3, 400, 3000, .006), [.31, .27, .36][k], -14)     # (the frame, once more)
    return band(tail(y.y, rng, .6, -17, 6000), 70, 0), 1.2


def case(rng, k):
    """a big wooden case: hollow, and whatever is strung inside hums along (every string a little, nobody plucked it)"""
    y = Buf(1.8)

    def box(t, f, g, hard=.3):
        parts = [(f, 1., .10), (f * 1.52, .8, .085), (f * 2.17, .7, .06), (f * 3.05, .5, .045), (f * 4.3, .3, .03), (f * 6.1, .14, .02)]
        y.put(modes(rng, .6, parts, .002) + .5 * hard * puff(rng, .6, 200, 1700, .012), t, g)

    def hum(ns, t, g):
        z = np.zeros(int(1.5 * SR))
        for m in ns:
            x = string(m, 1.5, cents=rng.normal(0, 8))
            z += x * line([(0, 0), (.05, 1), (.6, .7), (1.5, .15)], len(x)) * db(rng.normal(0, 2))
        y.put(band(z, 150, 1700), t, g)
    if k == 0:
        box(0, 131, 2, .6)
        hum((52, 55, 57, 62, 64, 69, 71), .02, -12)
    elif k == 1:                # knock-knock
        box(0, 148, 1, .8)
        box(.19, 137, 1.5, .7)
        hum((50, 54, 57, 61, 66, 69, 73), .03, -13)
        hum((48, 53, 58, 62, 65, 72), .2, -12)
    else:                       # it rocks, and a latch flaps
        box(0, 122, 2, .5)
        box(.31, 143, -2, .6)
        box(.47, 139, -7, .6)
        for t, g in ((.05, -11), (.1, -14), (.33, -15)):
            y.put(modes(rng, .15, [(1450, 1, .014), (2380, .8, .012), (3900, .5, .008)]), t, g)
        hum((51, 55, 58, 63, 67, 70, 74), .02, -13)
    return tail(y.y, rng, .5, -15, 3500), [1.4, 1.5, 1.5][k]


def stand(rng, k):
    """a music stand: a thin steel desk on a thin steel pipe, made of rattles"""
    y = Buf(1.2)
    # a folded sheet has tones everywhere and no tune: thirty of them, soon over, never quite the same twice; the pipe adds one thin ring
    desk = [(f * rng.uniform(.95, 1.05), rng.uniform(.4, 1) * (.55 if f < 900 else 1), .05 * (900 / f) ** .4) for f in np.geomspace(520, 12500, 30)]
    pipe = [([1870, 1690, 2040][k], .22, .11), ([4730, 4410, 5120][k], .16, .07)]

    def clank(t, g, bright=1.):
        p = [(f * rng.uniform(.988, 1.012), a * rng.uniform(.15, 1) * bright ** (f / 2500), d * rng.uniform(.6, 1.2)) for f, a, d in desk + pipe]
        x = modes(rng, .5, p, .0003)
        y.put(x / abs(x).max() + .55 * puff(rng, .5, 1800, 11000, .007), t, g)
    if k == 0:                  # hit, then it shivers itself quiet
        t, d = 0., .105
        for i in range(11):
            clank(t, -1.9 * i, .93 ** i)
            t += d * rng.uniform(.9, 1.1)
            d *= .80
    elif k == 1:                # to and fro on its feet
        for i, t in enumerate((0, .052, .19, .232, .355, .39, .49, .52, .60)):
            clank(t, -1.7 * i + (0 if i % 2 == 0 else -2.5), .92 ** i)
    else:                       # a tap, a pause, the desk drops a notch
        clank(0, -5, .7)
        clank(.045, -10, .7)
        for i, t in enumerate((.23, .255, .285, .32, .345, .40, .47)):
            clank(t, [-7, -5, -2, 1, -5, -9, -14][i], .9)
    return tail(y.y, rng, .4, -17, 8000), [.85, .95, .85][k]


KNOCKS = dict(violin=violin, trumpet=trumpet, guitar=guitar, bass=bass, tuba=tuba, accordion=accordion, organ=organ, xylophone=xylophone,
              snare=snare, bassdrum=bassdrum, tambourine=tambourine, bagpipes=bagpipes, lute=lute, harpsichord=harpsichord, harp=harp,
              case=case, stand=stand)
DEEP = ('bass', 'tuba', 'bassdrum')                     # these keep what lies between 30 and 60 Hz


# ---------------------------------------------------------------- the Great Organ

def hall(x, sec, rt, wet, seed=26):     # an opera house: its walls answer after 20 ms, then everything does. x and its hall, `sec` long
    rng = np.random.default_rng(seed)       # (the same hall for all five)
    n = int(rt * 1.25 * SR)
    t = np.arange(n) / SR
    ir = np.zeros(n)
    for q in np.sort(rng.uniform(.019, .11, 26)):
        ir[int(q * SR)] += rng.choice([-1, 1]) * np.exp(-q / .05)
    z = rng.normal(size=n) * (1 - np.exp(-np.maximum(t - .022, 0) / .07))
    late = np.zeros(n)
    for lo, hi, k, g in ((45, 160, 1.1, .5), (160, 500, 1.08, 1.), (500, 1500, 1., 1.), (1500, 4000, .72, .8), (4000, 9000, .42, .55)):
        b = band(z, lo, hi)
        late += g * b / np.sqrt((b ** 2).mean()) * 10 ** (-3 * t / (rt * k))
    ir = band(ir, 0, 6500, 1)
    ir = .5 * ir / np.sqrt((ir ** 2).sum()) + .87 * late / np.sqrt((late ** 2).sum())
    N = int(sec * SR)
    x = np.r_[x, np.zeros(max(0, N - len(x)))][:N]
    w = S.fftconvolve(x, ir)[:N]
    return x + w * db(wet) * np.sqrt((x ** 2).sum() / (w ** 2).sum())


# 8', 4', 2' of the loud pipes, and a fifth among them; the quiet ones under them, 16' too; the second organ's whole chorus for the bite and the glitter
STOPS = [('quiet', -12, -4., 0), ('open', 0, 0., 0), ('open', 12, -4.5, 0), ('open', 19, -13., 0), ('open', 24, -8., 0), ('quiet', 0, -3., 5), ('full', 0, -1.5, 0),
         ('full', 12, -5., -2), ('full', 24, -10., 3)]


def pipes(rng, m, sec, stops):              # one key, every stop pulled
    n = int((sec + .08) * SR)
    z = np.zeros(n)
    for b, up, g, c in stops:
        p = bank(b)
        if not min(p.t) - 13 <= m + up <= max(p.t) + 3:
            continue
        k, tk = p.pick(m + up, rng, [], 1.6)
        z += B.grab(k, tk, m + up, n, 0., c + rng.normal(0, 1.2)) * db(g)
    z[-int(.08 * SR):] *= B.fall(int(.08 * SR))
    return z


# the pedal, the keys (the tune on top), how long they are held, how long it all lasts; a slip: the key that isn't in the chord, how late, how loud
CHORDS = [
    dict(pedal=38, foot=-11, keys=[50, 57, 62, 64, 66, 69, 74], held=1.5, sec=4.3),                          # D with a ninth
    dict(pedal=38, foot=-11, keys=[53, 58, 62, 65, 70, 74, 77], held=1.5, sec=4.3),                          # B flat over D
    dict(pedal=43, keys=[55, 62, 67, 72, 74, 79], held=1.5, sec=4.3),                              # G, its third held back by the fourth
    dict(pedal=45, keys=[57, 61, 64, 69, 73, 76], held=1.5, sec=4.3, slip=(82, .07, 6.)),           # A, and a pinky a half tone too high
    dict(pedal=38, keys=[50, 57, 62, 66, 69, 74, 78, 81, 86], held=1.8, sec=4.5, foot=-8)]         # D, all of it


def chord(rng, c):
    n = int((c['held'] + .3) * SR)
    x = np.zeros(n)

    def key(m, late, g, stops=STOPS):
        z = pipes(rng, m, c['held'] - late + rng.uniform(0, .02), stops)
        i = int(late * SR)
        x[i:i + len(z)] += z[:n - i] * db(g)
    for i, m in enumerate(c['keys']):
        key(m, 0 if i == 0 else rng.uniform(0, .012), 1.5 if i == len(c['keys']) - 1 else -.35 * abs(i - len(c['keys']) / 2))
    foot = pipes(rng, c['pedal'], c['held'], [('open', -12, 1., 0), ('open', 0, 0., 0), ('quiet', 0, 0., 0)])
    foot = band(foot, 0, 1.7 * B.hz(c['pedal']), 3)     # (wide round pipes: with all its overtones the pedal would sing a third into every chord)
    x[:len(foot)] += foot[:n] * db(-20 + c.get('foot', -9) - loud(foot)) * db(loud(x) + 20)
    if 'slip' in c:
        key(*c['slip'])
    y = hall(B.curve(x, {90: 1, 400: 0, 1500: .5, 4000: 3.5, 9000: 5}, SR), c['sec'], 4.2, 2.)
    return y, c['sec']


# ---------------------------------------------------------------- the curtain

MEET = 2.70                 # s: when the two halves arrive (choir_works.gd RUN is 3.0, and slows down toward its end)


def velvet():               # somebody's heavy curtains, pulled and shaken for a quarter of a minute: the room's hiss taken out, and where in it there is cloth
    if 'velvet' not in _banks:
        x = rec('made/curtains_heavy.wav', thr=.001)
        f, t, z = S.stft(x, SR, nperseg=1024, noverlap=768)
        a = abs(z)
        hiss = np.percentile(a, 12, axis=1)[:, None] * 1.7
        z *= np.maximum(.06, 1 - (hiss / np.maximum(a, 1e-9)) ** 1.4)
        x = S.istft(z, SR, nperseg=1024, noverlap=768)[1]
        x = band(x, 45, 9000)
        e = np.sqrt(S.fftconvolve(x ** 2, np.ones(4410) / 4410, 'same').clip(1e-12))
        _banks['velvet'] = x / abs(x).max(), e / e.max()
    return _banks['velvet']


def curtain(rng, sec=3.6):
    """two big halves of heavy velvet: they gather speed, fold after fold swings past and slaps the next one, and then all that cloth arrives: whump. It
    swings to and fro a little before it hangs"""
    n = int(sec * SR)
    x, e = velvet()
    u = np.clip(np.arange(n) / SR / 3.0, 0, 1)
    v = np.maximum((4 * u * (1 - u)) ** .7, .42 * (u < .5))                         # how fast it runs (1 half way), as choir_works.gd moves it
    v[int(MEET * SR):] *= np.exp(-np.arange(n - int(MEET * SR)) / SR / .05)
    when = np.arange(len(e)) / SR
    soft = np.nonzero((e > .16) & (e < .5) & (((when > .3) & (when < 4.6)) | ((when > 13.3) & (when < 16.1))))[0]    # where on the recording it rustles...
    hard = [13.39, 13.49, 13.555, 14.47, 14.57, 14.72, 15.59, 15.95, 16.0]      # ...and where a fold slaps
    y = Buf(sec)

    def piece(at, d, down, up=.35):                     # `d` seconds of it, `down` half tones deeper (more cloth), swelling and dying
        z = B.read(B.quad(x[max(0, int(at * SR)):][:int((d + .1) * SR)]), np.arange(int(d * SR)) * 2 ** (-down / 12))
        z = z * np.sin(np.pi * np.linspace(0, 1, len(z)) ** (np.log(.5) / np.log(up))) ** 1.3
        return z / np.sqrt((z ** 2).mean() + 1e-12)

    def lay(z, t, g):
        i = int(t * SR)
        out[i:i + len(z)] += (z * g)[:max(0, n - i)]
    # the cloth on its way: one long rustle under everything
    out = np.zeros(n)
    for t0 in (0., .55, 1.1, 1.65):
        lay(piece(rng.uniform(3.0, 3.3), 1.3, 2.5, .5), t0, 1)
    y.put(out * v, 0, -9)
    # the folds, one after the other: each swings past with a rustle of its own and slaps the one before it
    out = np.zeros(n)
    t, i = .0, 0
    while t < MEET - .10:
        w = v[int(t * SR)]
        g = (.5 + .5 * w) * rng.lognormal(0, .16)
        d = rng.uniform(.13, .19) * (1.35 - .45 * w)
        lay(piece(rng.choice(soft) / SR, d * 1.25, rng.uniform(.5, 3), .45), t, .55 * g)
        lay(piece(rng.choice(hard) - .02, d, rng.uniform(1, 5) + 2 * (i % 2), .16), t + d * .35, g * (1.25 if i % 2 else .9))
        t += rng.uniform(.8, 1.2) / (3.6 + 4.2 * w)
        i += 1
    y.put(out, 0, 0)
    # the air it pushes along
    air = band(rng.normal(size=n + 4000), 45, 170)[4000:]
    y.put(air * v * (1 + .45 * wander(rng, n, 5)), 0, -14)
    # the rail, far up
    y.put(band(rng.normal(size=n), 160, 520) * v * (.5 + .5 * np.sin(TAU * np.cumsum(9 * v) / SR)) ** 2, 0, -19)
    # WHUMP: a weight that is soft all over. Air squeezed out between the halves, the cloth's own thud, folds slapping shut on each other
    m = int(.8 * SR)
    a = np.arange(m) / SR
    fall = np.cumsum(58 + 52 * np.exp(-a / .045)) / SR
    thud = np.sin(TAU * fall) * (1 - np.exp(-a / .010)) * np.exp(-a / .11)
    puffy = band(rng.normal(size=m + 4000), 70, 380)[4000:] * (1 - np.exp(-a / .014)) * np.exp(-a / .10)
    y.put(thud / abs(thud).max() + 1.1 * puffy / abs(puffy).max(), MEET, 3)
    out = np.zeros(n)
    for late, d, down, g in ((-.10, .26, 5, .7), (-.035, .30, 9, 1.), (.0, .34, 12, 1.2), (.05, .26, 7, .7)):
        lay(piece(rng.choice(hard) - .02, d, down, .25), MEET + late, g)
    y.put(out, 0, 1.5)
    # and it hangs, nearly
    out = np.zeros(n)
    for late, d, down, g in ((.20, .34, 6, 1.), (.40, .32, 5, .55), (.60, .28, 6, .28)):
        lay(piece(rng.choice(soft) / SR, d, down, .45), MEET + late, g)
    y.put(out, 0, -5)
    return tail(y.y, rng, .9, -14, 3500), sec


# ---------------------------------------------------------------- making them

def every():                # name -> (what makes it, how loud, its floor in Hz, seconds of fade at the end)
    out = {}
    for w, f in KNOCKS.items():
        for k, a in enumerate('abc'):
            out['knock_%s_%s' % (w, a)] = (lambda rng, f=f, k=k: f(rng, k), KNOCK, 30 if w in DEEP else 60, .18)
    for c, a in zip(CHORDS, 'abcde'):
        out['organ_chord_' + a] = (lambda rng, c=c: chord(rng, c), CHORD, 26, .9)
    out['curtain_run'] = (curtain, CURTAIN, 40, .12)
    for k, a in enumerate('abc'):
        out['throw_harp_' + a] = (lambda rng, k=k: harp_throw(rng, k), THROW, 80, .25)
        out['impact_harp_' + a] = (lambda rng, k=k: harp_land(rng, k), LAND, 60, .4)
    return out


def look(x):                # the numbers it is judged by
    e = abs(x)
    s = abs(np.fft.rfft(x)) ** 2
    f = np.fft.rfftfreq(len(x), 1 / SR)
    r = np.sqrt(S.fftconvolve(x ** 2, np.ones(441) / 441, 'same').clip(0))
    return dict(seconds=round(len(x) / SR, 2), peak=round(float(20 * np.log10(e.max())), 1), loud=round(float(loud(x)), 1),
                starts_ms=round(float(np.argmax(e > .03 * e.max()) / SR * 1000), 1), ends_db=round(float(20 * np.log10(e[-SR // 100:].max() / e.max() + 1e-9)), 0),
                heard_s=round(float(np.nonzero(r > .01 * r.max())[0][-1] / SR), 2), center_hz=int((s * f).sum() / s.sum()))


def main():
    names = [a for a in sys.argv[1:] if not a.startswith('--')]
    opts = dict((a[2:] + '=').split('=')[:2] for a in sys.argv[1:] if a.startswith('--'))
    if len(names) > 2 or set(opts) - {'only', 'ship', 'sndfile'}:
        sys.exit(__doc__)
    work = names[0] if names else WORK
    B.SOURCES = [s.replace('\\', '/').rstrip('/') + '/' for s in (names[1] if len(names) > 1 else RECORDINGS).split(';')]
    B.SNDFILE = opts.get('sndfile', '')
    B.QUALITY = .7
    os.makedirs(work, exist_ok=True)
    note = os.path.join(work, 'measured.json')
    made = {}
    for name, (make, want, floor, out) in every().items():
        if opts.get('only') and not any(re.search(r'(^|_)%s(_|$)' % o, name) for o in opts['only'].split(',')):
            continue
        rng = np.random.default_rng([1226] + [ord(c) for c in name])
        x, sec = make(rng)
        x = finish(x, want, sec, floor, out)
        assert np.isfinite(x).all(), name
        wav = os.path.join(work, name + '.wav')
        B.save(wav, x)
        made[name] = look(x)
        if 'ship' in opts:
            dst = os.path.join(REPO, 'assets', 'sfx', name + '.ogg')
            B.ogg(B.sndfile(), wav, dst)
            made[name]['bytes'] = os.path.getsize(dst)
        print('%-22s' % name + '  '.join('%s %s' % q for q in made[name].items()), flush=True)
    seen = json.load(open(note)) if os.path.exists(note) else {}        # (read only now: another part may have been at work meanwhile)
    json.dump(dict(seen, **made), open(note, 'w', newline='\n'), indent=1)


if __name__ == '__main__':
    main()
