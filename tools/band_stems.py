"""The band's stems, PERFORMED note by note from real recordings (Ted chose every one by ear, Dec 21); the synth is made in code.

The game ships the finished stems (assets/band/<song>_<instrument>.ogg, one per song: 32 s, looping). Run this after
changing a part, a song's chords or its tempo (test_band.gd fails until it is done):

  1. godot --headless --path . -s res://tools/band_parts.gd -- C:/work            -> C:/work/band_parts.json
  2. python tools/band_stems.py C:/work/band_parts.json C:/recordings C:/work      -> the stems as .wav, to measure and hear
  3. the same with  --ship  at the end                                             -> also assets/band/*.ogg and tests/band_stems.json
  4. godot --headless --path . --import, then tests/test_band.gd

--only=violin,lute does just those (all sixteen take a few minutes). Needs numpy and scipy, and libsndfile (1.0.18 or later
with Vorbis and FLAC; found by itself, or --sndfile=<path>).
The same parts and recordings give the same .wav files to the last bit. tools/band_stems.sha256 has those Ted heard: after a
change that is not meant to be heard, "sha256sum -c <repo>/tools/band_stems.sha256" run in C:/work must still pass.

C:/recordings holds the originals, untouched (1 GB, too big for the repository; all CC0, links in assets/band/README.txt).
It may be several folders, with ; between them. In it, a folder for each:
  guitar/<unpacked>/samples/*.wav     FreePats "Spanish classical guitar" 2019-06-18, SFZ + WAV (the guitar and the lute)
  bagpipe/<unpacked>/samples/*.wav    FreePats "Bagpipe" 2026-08-06, SFZ + WAV
  harpsichord/*.wav                   VCSL "Harpsichord, French": the folders Normal and Releases together, # written as s
  violin, trumpet, tuba, bass_b       VSCO 2 CE: solo violin (Arco Vib, spic), trumpet (susvib, stac, harmonM-sus), tuba (sus, stac), double bass (Pizz)
  organ, xylophone, bassdrum, tambourine    VCSL: pipe organ (Man3Quiet, Man3Open), Xylo_Hard, BDrumNew + HiHat + cymbal_crash2, its tambourines
  accordion                           FreePats button accordion HN
  snare_b/14p_basic/top, btm, oh      Karoryfer "Frankensnare"
  harp/*.wav                          VCSL "Concert Harp", # written as s
On Ted's PC they are in  "E:/PersonalProjects/v015_previews/band_dec21/src;E:/PersonalProjects/v015_previews/band_rest_dec21/src"
(in that order: the second one's guitar is another one, not used), and the harp in "E:/PersonalProjects/v015_previews/rl_dec27/sound/src".
"""
import ctypes, ctypes.util, glob, json, os, re, sys, wave
os.environ['OPENBLAS_NUM_THREADS'] = '1'    # (before numpy: a sum split between threads does not repeat to the last bit)
import numpy as np
from scipy import signal as S
from scipy.fft import next_fast_len
from scipy.ndimage import maximum_filter1d

SR = 44100
LEN = 32 * SR
SCALE = {'waltz': (2, [0, 2, 3, 5, 7, 8, 11]), 'march': (7, [0, 2, 3, 5, 7, 8, 11]), 'swing': (9, [0, 2, 3, 5, 7, 8, 11]),
         'polka': (0, [0, 2, 4, 5, 7, 9, 11])}                      # each song's key and scale, for the ornaments
LOUD = {'bass': -21., 'guitar': -21.5, 'violin': -20.5, 'trumpet': -20.5, 'tuba': -21., 'accordion': -21.5, 'organ': -22., 'xylophone': -21.,
        'snare': -24.5, 'bassdrum': -24.5, 'tambourine': -25., 'synth': -21.5, 'bagpipes': -20.5, 'lute': -20.5, 'harpsichord': -21.,
        'harp': -21.}  # as band_music.gd's
DEEP = ('bass', 'tuba', 'bassdrum')                                 # these keep what lies between 28 and 45 Hz
DRUMS = ('snare', 'bassdrum', 'tambourine')
TOP = .62                                                           # no pluck's peak goes over this...
TOP_DRUMS = .9                                                      # ...but a drum is all peak
# Which of two versions Ted picked (only that one is here). It still seeds the dice, so that each comes out as he heard it.
PICKED = {'violin': 'B', 'trumpet': 'B', 'guitar': 'B', 'bass': 'B', 'tuba': 'A', 'accordion': 'B', 'organ': 'A', 'xylophone': 'A',
          'snare': 'A', 'bassdrum': 'B', 'tambourine': 'A', 'synth': 'A'}
SOURCES = []                                                        # the folders of recordings
SNDFILE = ''                                                        # --sndfile=
QUALITY = .9                                                        # Vorbis: its noise stays under what the music hides


# ---------------------------------------------------------------- measuring

def rd(p):
    w = wave.open(p)
    n, b, r, k = w.getparams()[:4]
    d = np.frombuffer(w.readframes(k), np.uint8)
    if b == 3:
        a = d.reshape(-1, 3).astype(np.int32)
        x = ((a[:, 0] | (a[:, 1] << 8) | (a[:, 2] << 16)) << 8 >> 8) / 8388608.
    else:
        x = np.frombuffer(d.tobytes(), '<i2') / 32768.
    return x.reshape(-1, n).astype(float), r


_lib = None


def sndfile():
    global _lib
    if _lib:
        return _lib
    path = SNDFILE or ctypes.util.find_library('sndfile') or 'C:/Program Files/LMMS/libsndfile-1.dll'     # (LMMS brings one)
    if os.name == 'nt' and os.path.isabs(path):
        os.add_dll_directory(os.path.dirname(os.path.abspath(path)))
    L = ctypes.CDLL(path)
    L.sf_open.restype = ctypes.c_void_p
    L.sf_open.argtypes = [ctypes.c_char_p, ctypes.c_int, ctypes.c_void_p]
    L.sf_close.argtypes = [ctypes.c_void_p]
    L.sf_command.argtypes = [ctypes.c_void_p, ctypes.c_int, ctypes.c_void_p, ctypes.c_int]
    for f in (L.sf_writef_float, L.sf_readf_float):
        f.argtypes = [ctypes.c_void_p, ctypes.c_void_p, ctypes.c_int64]
        f.restype = ctypes.c_int64
    _lib = L
    return L


class Info(ctypes.Structure):
    _fields_ = [('frames', ctypes.c_int64), ('rate', ctypes.c_int), ('channels', ctypes.c_int), ('format', ctypes.c_int), ('sections', ctypes.c_int), ('seekable', ctypes.c_int)]


def sound(p):               # any recording: plain WAV by hand, the rest (FLAC, float WAV) through libsndfile
    if p.lower().endswith('.wav'):
        try:
            return rd(p)
        except wave.Error:
            pass
    L = sndfile()
    i = Info()
    h = L.sf_open(p.encode(), 0x10, ctypes.byref(i))
    if not h:
        raise IOError(p)
    x = np.zeros((i.frames, i.channels), '<f4')
    n = 0
    while n < i.frames:
        b = np.zeros((min(65536, i.frames - n), i.channels), '<f4')
        g = L.sf_readf_float(h, b.ctypes.data, len(b))
        if g <= 0:
            break
        x[n:n + g] = b[:g]
        n += g
    L.sf_close(h)
    return x[:n].astype(float), i.rate


def found(pat):             # the files of a pattern, from the first folder of recordings that has any
    for s in SOURCES:
        f = glob.glob(s + pat, recursive=True)
        if f:
            return f
    sys.exit('no recordings: ' + pat)


def files(folder, pat):     # those in `folder` whose name fits, and how it fits
    for f in sorted(found(folder + '/**/*.*')):
        z = re.search(pat, os.path.basename(f))
        if z:
            yield f.replace('\\', '/'), z


def kw(x, r):               # the ear's own curve (K-weighting, BS.1770) at any rate
    f0, G, Q = 1681.974450955533, 3.999843853973347, 0.7071752369554196
    K = np.tan(np.pi * f0 / r)
    Vh = 10 ** (G / 20)
    Vb = Vh ** 0.4996667741545416
    a0 = 1 + K / Q + K * K
    y = S.lfilter([(Vh + Vb * K / Q + K * K) / a0, 2 * (K * K - Vh) / a0, (Vh - Vb * K / Q + K * K) / a0], [1, 2 * (K * K - 1) / a0, (1 - K / Q + K * K) / a0], x)
    f0, Q = 38.13547087602444, 0.5003270373238773
    K = np.tan(np.pi * f0 / r)
    a0 = 1 + K / Q + K * K
    return S.lfilter([1, -2, 1], [1, 2 * (K * K - 1) / a0, (1 - K / Q + K * K) / a0], y)


def lufs(x, r):
    y = kw(x, r)
    n = int(.4 * r)
    h = n // 4
    c = np.cumsum(np.r_[0, y * y])
    i = np.arange(0, len(y) - n, h)
    p = (c[i + n] - c[i]) / n
    L = lambda q: -0.691 + 10 * np.log10(q + 1e-12)
    g = p[L(p) > -70]
    if len(g) == 0:
        return -99
    g = g[L(g) > L(g.mean()) - 10]
    return L(g.mean())


def f0(x, r, guess):        # how far (cents) a note is from the pitch it should have, by its first harmonics
    n = min(len(x), int(1.2 * r))
    N = 2 ** 19
    s = abs(np.fft.rfft(x[:n] * np.hanning(n), N))
    best = (0, 0)
    for c in np.arange(-150, 150, 1.):
        f = guess * 2 ** (c / 1200)
        e = 0
        for h in range(1, 9):
            if f * h < r / 2.2:
                e += np.log(s[int(round(f * h * N / r)) - 1:int(round(f * h * N / r)) + 2].max() + 1e-6)
        if best == (0, 0) or e > best[0]:
            best = (e, c)
    return best[1]


NAMES = {'C': 0, 'C#': 1, 'D': 2, 'D#': 3, 'E': 4, 'F': 5, 'F#': 6, 'G': 7, 'G#': 8, 'A': 9, 'A#': 10, 'B': 11}


def midi(s, off=1):
    return NAMES[s[:-1]] + 12 * (int(s[-1]) + off)


def hz(m):
    return 440 * 2 ** ((m - 69) / 12)


# ---------------------------------------------------------------- the recordings, as notes

def up4(x):
    return S.resample(np.r_[np.zeros(64), x, np.zeros(64)], 4 * (len(x) + 128))


def read(x4, pos):          # samples at fractional places (4x oversampled, cubic)
    p = (pos + 64) * 4
    k = np.floor(p).astype(int)
    f = p - k
    ok = (k > 0) & (k < len(x4) - 3)
    k = np.where(ok, k, 1)
    a, b, c, d = x4[k - 1], x4[k], x4[k + 1], x4[k + 2]
    return (b + .5 * f * (c - a + f * (2 * a - 5 * b + 4 * c - d + f * (3 * (b - c) + d - a)))) * ok


BANDS = np.array([90, 180, 360, 720, 1440, 2880, 5760, 11520.])


def prof(y, r):             # level in octaves of the attack and first half second, dB
    n = min(len(y), int(.6 * r))
    s = abs(np.fft.rfft(y[:n] * np.r_[np.ones(n // 2), np.hanning(2 * (n - n // 2))[n - n // 2:]], 2 ** 16)) ** 2
    f = np.fft.rfftfreq(2 ** 16, 1 / r)
    return np.array([10 * np.log10(s[(f > b / 1.414) & (f < b * 1.414)].sum() + 1e-9) for b in BANDS])


def minphase(gdb, r, n=4096):   # the gentlest filter with these gains at BANDS
    f = np.fft.rfftfreq(n, 1 / r)
    m = np.interp(np.log2(f + 1), np.log2(BANDS), gdb) * np.log(10) / 20
    c = np.fft.irfft(m)
    w = np.zeros(n)
    w[0] = 1
    w[1:n // 2] = 2
    w[n // 2] = 1
    return np.fft.irfft(np.exp(np.fft.rfft(c * w)))[:n // 2]


def curve(y, db, r):        # {hz: dB} as a smooth curve
    k = sorted(db)
    return S.fftconvolve(y, minphase(np.interp(np.log2(BANDS), np.log2(k), [db[q] for q in k]), r))[:len(y)]


def klev(y, r, s):
    return 20 * np.log10(np.sqrt((kw(y, r)[:int(s * r)] ** 2).mean()) + 1e-9)


class Bank:
    def __init__(b):
        b.t = {}            # midi -> [take]

    def add(b, m, y, r, cents):
        b.t.setdefault(m, []).append(dict(y=y, r=r, c=cents))

    def match(b, secs, colour=.7, level=.85, ref=-20.):     # each note's colour drawn towards its neighbours'
        ms = sorted(b.t)
        P = {m: prof(b.t[m][0]['y'], b.t[m][0]['r']) for m in ms}
        L = {m: klev(b.t[m][0]['y'], b.t[m][0]['r'], secs) for m in ms}
        P = {m: P[m] - L[m] for m in ms}
        lv = np.polyfit(ms, [L[m] for m in ms], 1)
        for m in ms:
            w = np.array([np.exp(-((q - m) / 4.) ** 2 / 2) for q in ms])
            t = (np.array([P[q] for q in ms]) * w[:, None]).sum(0) / w.sum()
            g = np.clip(colour * (t - P[m]), -9, 9)
            g[BANDS * 1.414 < hz(m) * .9] = 0               # (nothing to lift under the note itself)
            for k in b.t[m]:
                y = S.fftconvolve(k['y'], minphase(g, k['r']))[:len(k['y'])]
                want = ref + (1 - level) * (L[m] - np.polyval(lv, m))
                k['y'] = y * 10 ** ((want - klev(y, k['r'], secs)) / 20)

    def ready(b):
        for v in b.t.values():
            for k in v:
                k['x4'] = up4(k['y'])

    def near(b, m, n=0, lean=0):    # the n-th nearest take to m + lean
        q = sorted(((abs(k - (m + lean)) + .01 * i + (.1 if k > m else 0), k, i) for k in b.t for i in range(len(b.t[k]))))
        _, k, i = q[n % len(q)]
        return k, b.t[k][i]

    def note(b, m, secs, n=0, lean=0, cents=0., at=0., bend=None):
        k, t = b.near(m, n, lean)
        step = 2 ** ((m - k) / 12 + (cents - t['c']) / 1200) * t['r'] / SR
        N = int(secs * SR)
        pos = at * t['r'] + (np.arange(N) * step if bend is None else np.r_[0, np.cumsum(step * 2 ** (bend[:N - 1] / 1200))])
        return read(t['x4'], pos)


def cut(y, r, pre=.004, thr=.12):
    e = np.array([abs(y[i:i + r // 500]).max() for i in range(0, min(len(y), r // 2), r // 500)])
    i = max(0, int(np.argmax(e > thr * e.max())) * (r // 500) - int(pre * r))
    y = y[i:].copy()
    n = min(int(pre * r * .8), i if i else int(.0005 * r)) + 1
    y[:n] *= np.linspace(0, 1, n)
    return y


def guitars():
    b = Bank()
    for f in sorted(found('guitar/*/samples/*.wav')):
        n = os.path.basename(f)[:-4]
        m = midi(n)
        x, r = rd(f)
        if m < 36 or n == 'A1':
            continue
        y = cut(x[:, 0], r)
        b.add(m, y, r, f0(y[int(.05 * r):], r, hz(m)))
    b.match(.4)
    b.ready()
    return b


def harpsichords():         # its notes, and the sound of each key let go
    b = Bank()
    rel = Bank()
    for f in sorted(found('harpsichord/*Normal*')):
        m = midi(re.search('Normal_(.*?)_', f)[1].replace('s', '#'), 2)
        if not 34 <= m <= 84:
            continue
        x, r = rd(f)
        y = x[:, 0].copy()
        y[:24] *= np.linspace(0, 1, 24)
        b.add(m, y[:int(7 * r)], r, f0(y[int(.05 * r):], r, hz(m)))
    L = {m: klev(v[0]['y'], v[0]['r'], .5) for m, v in b.t.items()}
    for f in sorted(found('harpsichord/*Rel*')):
        m = midi(re.search('Rel_(.*?)_', f)[1].replace('s', '#'), 2)
        if m not in b.t:
            continue
        x, r = rd(f)
        y = x[:int(.6 * r), 0].copy()
        y[:24] *= np.linspace(0, 1, 24)
        y[-int(.2 * r):] *= np.linspace(1, 0, int(.2 * r)) ** 2
        y = S.sosfilt(S.butter(2, 110, 'hp', fs=r, output='sos'), y)
        rel.add(m, y * 10 ** ((-20 - L[m]) / 20), r, 0)     # (as loud against its own note as it was in the room)
    b.match(.5)
    b.ready()
    rel.ready()
    return b, rel


def harps(folder='harp', name=r'KSHarp_(.*?)_(mf|f)\d', off=1):   # its notes, each plucked gently and firmly (in that order)
    b = Bank()
    got = {}
    for f, z in files(folder, name):
        got.setdefault(midi(z[1].replace('s', '#'), off), []).append((z[2], f))
    for m in sorted(got):
        if 40 <= m <= 89:
            for _, f in sorted(got[m], key=lambda e: e[0] in ('f', 'v3')):
                x, r = rd(f)
                y = cut(x[:, 0], r, pre=.006, thr=.06)
                y = S.sosfilt(S.butter(2, hz(m) * .6, 'hp', fs=r, output='sos'), y)     # (nothing of the hall's rumble under the note)
                b.add(m, y, r, tune(y, r, m, .08))
    b.match(.6, colour=.45, level=.8)                       # (strings of gut, wire and nylon: they may differ a little)
    b.ready()
    return b


def pipes():                # the chanter's notes, and the drones
    b = Bank()
    d = Bank()
    for f in sorted(found('bagpipe/*/samples/*.wav')):
        n = os.path.basename(f)[:-4]
        dr = 'drone' in n
        m = midi(n.split('_')[1 if dr else 0])
        x, r = rd(f)
        y = x[:, 0]
        y = y[int(.15 * r):-int(.12 * r)]
        c = f0(y[int(.3 * r):], r, hz(m))
        if not dr:          # a breath that wavers less than this player's did
            e = np.sqrt(S.sosfiltfilt(S.butter(2, 2.5, 'lp', fs=r, output='sos'), kw(y, r) ** 2).clip(1e-6))
            y = y * (np.median(e) / e).clip(.5, 2) ** .75
        (d if dr else b).add(m, y, r, c)
    b.match(4, colour=.9, level=1.)
    for v in b.t.values():
        for k in v:
            k['y'] = curve(k['y'], {200: 0, 1000: 0, 3500: -3, 9000: -4.5}, k['r'])
            k['y'] *= 10 ** ((-20 - klev(k['y'], k['r'], 4)) / 20)
    for v in d.t.values():
        for k in v:
            k['y'] *= 10 ** ((-20 - klev(k['y'], k['r'], 2)) / 20)
    b.ready()
    d.ready()
    return b, d


# ---------------------------------------------------------------- playing

def add(out, x, t):         # (what runs past the end comes round to the start)
    i = int(round(t * SR)) % LEN
    n = len(x)
    while n > 0:
        k = min(n, LEN - i)
        out[i:i + k] += x[:k]
        x = x[k:]
        n -= k
        i = 0


def smooth(rng, sd, lo, hi):    # a slow wander that comes round with the loop
    f = np.zeros(LEN // 441 + 1, complex)
    k = np.arange(int(lo * 32), int(hi * 32) + 1)
    f[k] = rng.normal(size=len(k)) + 1j * rng.normal(size=len(k))
    x = np.fft.irfft(f, LEN // 441)
    return x / x.std() * sd


def at(w, t):
    return w[int(t * 100) % len(w)]


def room(out, rng, rt, wet_db, dark):   # a small stone room: a few first reflections, then a tail that darkens as it dies
    n = int(1.4 * rt * SR)
    t = np.arange(n) / SR
    ir = np.zeros(n)
    for q in np.sort(rng.uniform(.007, .045, 9)):
        ir[int(q * SR)] += rng.choice([-1, 1]) * (1 - q / .06) * .9
    z = rng.normal(size=n) * (1 - np.exp(-np.maximum(t - .012, 0) / .02))
    tail = np.zeros(n)
    for lo, hi, k in ((120, 500, 1.), (500, 2000, .9), (2000, dark, .55)):
        tail += S.sosfilt(S.butter(2, [lo, hi], 'bp', fs=SR, output='sos'), z) * 10 ** (-3 * t / (rt * k))
    tail /= np.sqrt((tail ** 2).sum())
    ir = S.sosfilt(S.butter(1, dark, 'lp', fs=SR, output='sos'), ir)
    ir /= np.sqrt((ir ** 2).sum())
    ir = .6 * ir + .8 * tail
    h = np.zeros(LEN)
    h[:n] = ir
    w = np.fft.irfft(np.fft.rfft(out) * np.fft.rfft(h), LEN)
    return out + w * 10 ** (wet_db / 20) * out.std() / w.std()


def softer(x, db):          # a string touched lightly is darker as well as quieter
    if db < -.2:
        a = min(.9, -db * .075)
        y = S.lfilter([.18], [1, -.82], x)
        x = x * (1 - a) + y * a
    return x * 10 ** (db / 20)


def release(x, held, rel):
    i = int(held * SR)
    n = int(rel * SR)
    if i + n < len(x):
        x = x[:i + n].copy()
        x[i:] *= np.cos(np.linspace(0, np.pi / 2, n)) ** 2
    else:
        k = min(len(x), int(.05 * SR))
        x = x.copy()
        x[-k:] *= np.linspace(1, 0, k)
    return x


def wrapeq(x, db):
    return curve(np.r_[x[-8192:], x], db, SR)[8192:]


class Song:
    def __init__(q, song, inst):
        q.id = song['id']
        q.beat = 60 / song['bpm']
        q.bar = q.beat * int(song['beats'])
        q.e = song['parts'][inst]
        q.chords = song['chords']       # [[start, pitch classes]]
        q.home = int(song['home'])

    def scale_up(q, m):
        r, sc = SCALE[q.id]
        m += 1
        while (m - r) % 12 not in sc:
            m += 1
        return m

    def change(q, t):       # when the harmony next moves on
        for c, p in q.chords:
            if c > t + .01:
                cur = [x for a, x in q.chords if a <= t + .01][-1]
                if sorted(p) != sorted(cur):
                    return c
        return 32. + 1e-6

    def lilt(q, t):         # the off-beats lean back a little (notes inegales); Slink is swung as written
        x = (t / q.beat) % 1
        if q.id == 'swing':
            return 0.
        if q.id == 'march':
            return .010 if abs(x * 4 % 2 - 1) < .05 else 0.
        return .022 * q.beat / .44 if abs(x - .5) < .05 else 0.

    def shape(q, t):        # loudness over a four bar phrase, dB: grows to its third bar, falls away
        p = (t / q.bar % 4) / 4
        return 1.6 * np.sin(np.pi * min(1, p / .62) / 2) - (2.4 * ((p - .62) / .38) ** 1.5 if p > .62 else 0) - .4


def lute(q, banks, rng):    # a guitar's strings of 4 frets lower, moved up: the small body of a lute; and they go in pairs
    b = banks
    out = np.zeros(LEN)
    dr = smooth(rng, .0045, .1, .9)
    E = q.e
    turn = {}
    N = len(E)
    lean = -4
    top = [max(e[2]) for e in E]
    for i, e in enumerate(E):
        t, dur, ps, v = e
        ps = sorted(ps)
        b1 = t / q.bar % 1 < .01
        t0 = t + q.lilt(t) + at(dr, t) + (.006 if b1 else 0)
        roll = 0 if len(ps) == 1 else (.016 if len(ps) == 2 else (.045 if q.id in ('waltz', 'swing') else .028))
        db = q.shape(t) + {1.: 2., .75: 0., .5: -3.}.get(v, 0) + (1.2 if b1 else -1.4 if (t / q.beat) % 1 > .05 else 0)
        up = top[i] >= top[i - 1] and top[i] >= top[(i + 1) % N]
        for k, m in enumerate(ps):
            bass = m < 56 and k == 0
            d = db + rng.normal(0, .7) + (.6 if bass else (1.0 if up and k == len(ps) - 1 else -1.2 if len(ps) < 3 else -2. + .7 * k))
            tk = t0 + roll * k + rng.normal(0, .0025) - (.008 if bass and len(ps) > 1 else 0)
            # it rings until its string is wanted again, or the hand moves to the next chord
            end = min(q.change(t) + .05, 32 + E[0][0] + .05)
            for j in range(i + 1, i + 40):
                g = E[j % N]
                gt = g[0] + (32 if j >= N else 0)
                if gt >= end:
                    break
                if bass and min(g[2]) < 56 or not bass and any(abs(p - m) <= 1 and p >= 56 for p in g[2]):
                    end = gt - .004
                    break
            held = max(.09, end - tk + (rng.uniform(0, .03)))
            turn[m] = turn.get(m, -1) + 1
            x = b.note(m, held + .25, n=turn[m] % 3, lean=lean + (-2 if bass else 0), cents=rng.normal(0, 1.2))
            # the pair's other string: an octave up in the bass, near enough a unison above
            oc = m < 53
            y = b.note(m + (12 if oc else 0), held + .25, n=(turn[m] + 1) % 3, lean=lean, cents=(3.2 if m % 2 else -2.8) + rng.normal(0, .6))
            dl = int(rng.uniform(.003, .0085) * SR)
            g = 10 ** (((-7 if oc else -3) + rng.normal(0, .8)) / 20)
            x[dl:] += g * y[:len(x) - dl]
            add(out, release(softer(x, d), held, .10 if not bass else .16), tk)
    return room(wrapeq(out, {80: -2, 200: -1.5, 700: 1.5, 2000: 3, 5000: 3.5, 10000: 2}), rng, .9, -13, 6500)


def harpsichord(q, banks, rng):     # one set of strings
    b, rel = banks
    out = np.zeros(LEN)
    dr = smooth(rng, .004, .1, .9)
    E = q.e
    N = len(E)
    turn = {}
    orn = 0
    polka = q.id == 'polka'

    def pluck(m, t, held, db=0.):
        turn[m] = turn.get(m, -1) + 1
        c = rng.normal(0, .5)
        d = db + rng.normal(0, .5)
        x = b.note(m, held + .3, n=turn[m] % 2, cents=c)
        add(out, release(x, held, .07) * 10 ** (d / 20), t)
        add(out, rel.note(m, .55) * 10 ** ((d + 4) / 20), t + held + .01)

    for i, e in enumerate(E):
        t, dur, ps, v = e
        ps = sorted(ps)
        b1 = (t / q.bar) % 1 < .01
        phrase = (t / q.bar) % 4 < .01
        t0 = t + q.lilt(t) + at(dr, t) + (.011 if phrase else .006 if b1 else 0)
        ch = q.change(t)
        up = len(ps) > 2
        roll = (.036 if q.id in ('waltz', 'swing') else .021) if up else .014
        if up and rng.random() < .3:
            roll *= 1.35
        # (the middle section on the other keyboard: a shade less of everything)
        db = -1.6 if (q.id in ('waltz', 'polka') and int(t / 32 * 3) == 1) else 0.
        for k, m in enumerate(ps):
            tk = t0 + roll * k * (1 if not up else .9 + .05 * k) + rng.normal(0, .002)
            bass = k == 0 and m < 56
            end = min(ch, 32 + E[0][0]) + .02
            cnt = 0
            most = int(rng.choice([2, 3, 4, 6], p=[.25, .3, .25, .2]))
            for j in range(i + 1, i + 40):  # fingers stay down over the next few notes while the harmony lasts; the bass till the next bass
                g = E[j % N]
                gt = g[0] + (32 if j >= N else 0)
                cnt += 1
                if gt >= end:
                    break
                if bass and min(g[2]) < 56:
                    end = gt - (.05 if not polka else .12)
                    break
                if not bass and (m in g[2] or cnt >= most):
                    end = gt + (-.035 if m in g[2] else .03)
                    break
            held = max(.07, end - tk + rng.normal(0, .008))
            if not bass and k == len(ps) - 1 and dur > q.beat * .45 and rng.random() < .3 and (t / q.beat) % 1 < .05:
                held = min(held, dur * .72)     # (now and then a lifted finger)
            if k == len(ps) - 1 and v > .9 and dur > .15:   # an accent is an ornament, and not always the same one
                orn += 1
                u = q.scale_up(m)
                g = .052 if not polka else .042
                if orn % 3 == 0 and dur > .2:
                    seq = [(u, 0, g * 1.1), (m, g * 1.1, g * .95), (u, g * 2.05, g * .9), (m, g * 2.95, None)]
                elif orn % 3 == 1:
                    seq = [(m, 0, g), (m - 1, g, g * .9), (m, g * 1.9, None)]
                else:
                    seq = [(u, 0, g * 1.5), (m, g * 1.5, None)]
                for p, a, h in seq:
                    pluck(p, tk + a, h if h else max(.08, held - a), db)
            else:
                pluck(m, tk, held, db)
    return room(wrapeq(out, {80: -1, 300: 0, 1500: 0, 4000: -1.5, 9000: -2.5}), rng, 1.15, -12, 7000)


RUN = 13                    # a run up to an accent: so many strings...
RUN_STEP = .033             # ...so long after one another (s). harp_strings.gd has the same two: it moves the strings it is played on


def harp(q, banks, rng):    # nothing damps a harp's strings but the player's hands: they ring till the harmony moves on
    b = banks
    out = np.zeros(LEN)
    dr = smooth(rng, .006, .1, .9)
    E = q.e
    N = len(E)

    def pluck(m, t, held, db, firm=False):
        x = b.note(m, held + .9, n=1 if firm else 0, cents=rng.normal(0, 1.5))
        fade = .55 if m < 55 else .38
        add(out, release(softer(x, db), held, fade), t)

    for i, e in enumerate(E):
        t, dur, ps, v = e
        ps = sorted(ps)
        b1 = t / q.bar % 1 < .01
        t0 = t + q.lilt(t) + at(dr, t) + rng.normal(0, .004)
        firm = v > .9
        db = q.shape(t) + (1.5 if firm else 0) + (.8 if b1 else 0)
        ch = min(q.change(t) + .06, 32 + E[0][0] + .06)
        if firm:            # the back of a finger drawn up over the strings below, faster and louder as it goes
            m = max(ps)
            run = []
            for k in range(RUN):
                m -= 1
                while (m - SCALE[q.id][0]) % 12 not in SCALE[q.id][1]:
                    m -= 1
                run.append(m)
            tk = t0
            for k, m in enumerate(run):
                tk -= RUN_STEP * (.86 + .28 * k / RUN) + rng.normal(0, .0035)
                if m >= 43:
                    pluck(m, tk % 32, t0 - tk + rng.uniform(.02, .1), db - 5.5 - .45 * k + rng.normal(0, 1.1))
        roll = 0. if len(ps) < 2 else (.03 if q.id == 'polka' else .046) * rng.uniform(.75, 1.35)
        for k, m in enumerate(ps):
            tk = t0 + roll * k + rng.normal(0, .005)
            end = ch
            for j in range(i + 1, i + 40):      # till its own string is wanted again
                g = E[j % N]
                gt = g[0] + (32 if j >= N else 0)
                if gt >= end:
                    break
                if m in g[2]:
                    end = gt - .012
                    break
            d = db + rng.normal(0, 1.1) + (-1. if len(ps) > 2 and k < len(ps) - 1 else .6 if k == len(ps) - 1 else 0) - (.8 if (t / q.beat) % 1 > .05 else 0)
            if rng.random() < .05:
                d -= 3.5                        # (now and then a finger only half catches one)
            pluck(m, tk, max(.12, end - tk), d, firm or m < 50)
    return room(wrapeq(out, {80: -3, 200: -1.5, 700: 0, 2000: 1.5, 5000: 2.5, 10000: 2}), rng, 1.3, -13, 7000)


def bagpipes(q, banks, rng):    # an unbroken reed with a piper's grace notes, over drones that never change
    b, d = banks
    home = q.home
    E = q.e
    N = len(E)
    dr = smooth(rng, .0035, .1, .8)
    # the tune as sounded: a bag never stops, so a rest is the last note held; short notes pushed late and short
    st = []
    for i, e in enumerate(E):
        t, dur, ps, v = e
        nx = E[(i + 1) % N][0] + (32 if i == N - 1 else 0)
        pt = 0.
        if dur < q.beat * .4 and E[i - 1][1] > dur * 1.4:
            pt = .16 * dur
        st.append((t + pt + at(dr, t) + rng.normal(0, .002), ps[0], nx - t, t))
    F = []
    for i, (t, m, dur, g) in enumerate(st):
        end = st[i + 1][0] if i + 1 < N else 32 + st[0][0]
        pm = st[i - 1][1]
        b1 = (g / q.bar) % 1 < .01
        onb = (g / q.beat) % 1 < .05
        hi = max(m, pm) + 1
        while (hi - home) % 12 not in (0, 7):
            hi += 1
        L = rng.uniform(.030, .040)
        a = []
        third = q.scale_up(q.scale_up(m))
        if (b1 or dur > q.beat * 1.6) and dur > .42:        # a doubling
            a = [(hi, L), (m, L * 1.25), (third, L * .95)]
            lead = L * .8
        elif onb or m == pm:
            a = [(hi, L)]
            lead = L * .6
        elif dur > .2 and rng.random() < .35:
            a = [(third, L * .85)]
            lead = L * .5
        else:
            lead = 0
        p = t - lead
        if F:
            F[-1][1] = p
        for n, l in a:
            F.append([p, p + l, n, 0])
            p += l
        F.append([p, end, m, 1])
    F[-1][1] = 32 + F[0][0]
    # the arm on the bag: one slow wander for chanter and drones alike
    P = smooth(rng, 2.2, .12, .9)
    A = smooth(rng, .45, .12, 1.2)
    arm = lambda t, n: np.interp((t * 100 + np.arange(n) / 441.) % len(P), np.arange(len(P) + 1), np.r_[P, P[0]])
    out = np.zeros(LEN)
    turn = {}
    X = int(.005 * SR)
    for t, end, m, main in F:
        n = int((end - t) * SR) + X
        bend = arm(t, n)
        if main and end - t > .55:      # a long note is shaken by the finger over the hole below it, once it has settled
            u = np.arange(n) / SR
            w = np.clip((u - .28) / .35, 0, 1) * np.clip((end - t - u) / .12, 0, 1)
            bend = bend - 11 * w * (.5 - .5 * np.cos(2 * np.pi * (5.1 + .3 * np.sin(u * 2)) * (u - .28)))
        turn[m] = turn.get(m, -1) + 1
        take = turn[m] % 2 if abs(b.near(m, turn[m] % 2)[0] - m) <= 1 else 0
        k, tk = b.near(m, take)
        left = max(.05, len(tk['y']) / tk['r'] - (end - t) * 2 ** ((m - k) / 12) - .15)
        x = b.note(m, n / SR, n=take, at=rng.uniform(.03, left) if left > .05 else .03, bend=bend)
        w = np.sin(np.linspace(0, np.pi / 2, X))
        x = x[:n]
        x[:X] *= w
        x[-X:] *= w[::-1]
        add(out, x * 10 ** ((-1.0 if not main else 0) / 20), t)
    # the drones: a bass and two tenors, the tenors a hair apart
    y = np.zeros(LEN)
    for src, oc, g, c in ((43, 0, .62, 0.), (55, 12, .42, -1.3), (55, 12, .36, 1.6)):
        m = 36 + home % 12 + oc
        tk = d.t[src][0]
        step = 2 ** ((m - src) / 12 + (c - tk['c']) / 1200) * tk['r'] / SR
        w = int(.5 * SR)
        z = forever(tk, LEN + w, step, arm(0., LEN + w) * .6)
        r = np.linspace(0, np.pi / 2, w)
        z[:w] = z[:w] * np.sin(r) + z[LEN:LEN + w] * np.cos(r)
        y += z[:LEN] * g
    out = out + y * .8
    out *= 10 ** (np.interp(np.arange(LEN) / 441., np.arange(len(A) + 1), np.r_[A, A[0]]) / 20)
    return room(out, rng, .8, -13, 6500)


def forever(tk, n, step, bend):     # long stretches of the recording, each melted into the next
    r = tk['r']
    secs = len(tk['y']) / r
    out = np.zeros(n)
    w = int(.35 * SR)
    L = min(int((secs - .1) * r / step), int(6 * SR))
    f = np.sin(np.linspace(0, np.pi / 2, w))
    i = 0
    while i < n:
        pos = .04 * r + np.r_[0, np.cumsum(step * 2 ** (bend[np.minimum(np.arange(i, i + L - 1), len(bend) - 1)] / 1200))]
        x = read(tk['x4'], pos)
        if i > 0:
            x[:w] *= f
        x[-w:] *= f[::-1]
        k = min(L, n - i)
        out[i:i + k] += x[:k]
        i += L - w
    return out


# ---------------------------------------------------------------- the other twelve: recordings with several takes

def quad(x):                # up4 for long notes (a length the transform likes: much quicker)
    n = next_fast_len(len(x) + 128)
    y = np.zeros(n)
    y[64:64 + len(x)] = x
    return np.fft.irfft(np.r_[np.fft.rfft(y) * 4, np.zeros(2 * n - n // 2)], 4 * n)[:4 * n]


def rms(x):
    return np.sqrt((x * x).mean() + 1e-12)


def ramp(n):
    return np.sin(np.linspace(0, np.pi / 2, n)) ** 2


def fall(n):
    return np.cos(np.linspace(0, np.pi / 2, n)) ** 2


def tune(y, r, m, when):    # cents off its pitch around second `when`
    i = int(when * r)
    sg = y[i:i + int(.45 * r)]
    if len(sg) < .08 * r:
        return 0.
    N = 2 ** 18
    s = abs(np.fft.rfft(sg * np.hanning(len(sg)), N))
    num = den = 0
    for q in (1, 2, 3, 4, 5):
        f = hz(m) * q
        if f > r * .4:
            break
        lo, hi = int(f * 2 ** (-90 / 1200) * N / r), int(f * 2 ** (90 / 1200) * N / r) + 2
        k = lo + int(s[lo:hi].argmax())
        if lo < k < hi - 1:
            num += s[k] * 1200 * np.log2(k * r / N / f)
            den += s[k]
    return num / den if den else 0.


def colours(y, r, a, b):    # level in octaves between seconds a and b, dB
    z = y[int(a * r):int(b * r)]
    s = abs(np.fft.rfft(z * np.hanning(len(z)), 2 ** 17)) ** 2
    f = np.fft.rfftfreq(2 ** 17, 1 / r)
    return np.array([10 * np.log10(s[(f > q / 1.414) & (f < q * 1.414)].sum() + 1e-9) for q in BANDS])


class Takes:                # midi -> its takes, every one tuned, and evened out (colour and level) against its neighbours
    def __init__(b):
        b.t = {}

    def add(b, m, y, r, held=False, when=.04):
        y = S.sosfiltfilt(S.butter(2, hz(m) * .72, 'hp', fs=r, output='sos'), y)    # (nothing of the room's rumble under the note)
        if held:            # a long note: cut before its dying end, its slow swells flattened, and where its pitch goes
            e = np.sqrt(S.sosfiltfilt(S.butter(2, 1.5, 'lp', fs=r, output='sos'), kw(y, r) ** 2).clip(1e-9))
            md = np.median(e)
            z = np.nonzero(e > .5 * md)[0][-1] - int(.25 * r)
            y = y[:z]
            e = np.maximum(e[:z], .15 * md)
            y = y * (np.median(e) / e).clip(.4, 2.5) ** .8
            ts = np.arange(0, max(.1, len(y) / r - .5), .4)
            c = np.array([tune(y, r, m, a) for a in ts])
        else:
            ts = np.array([0.])
            c = np.array([tune(y, r, m, when)])
        b.t.setdefault(m, []).append(dict(y=y, r=r, ts=ts, c=c))

    def bar(b, m, y, r):    # a bar of wood: its own tone alone says how it is tuned
        i = int(.02 * r)
        sg = y[i:i + int(.4 * r)]
        s = abs(np.fft.rfft(sg * np.hanning(len(sg)), 2 ** 18))
        lo, hi = int(hz(m - 1) * 2 ** 18 / r), int(hz(m + 1) * 2 ** 18 / r)
        c = 1200 * np.log2((lo + s[lo:hi].argmax()) * r / 2 ** 18 / hz(m))
        b.t.setdefault(m, []).append(dict(y=y, r=r, ts=np.array([0.]), c=np.array([c])))

    def even(b, a, z, colour=.7, wide=4.):      # judged between seconds a and z
        every = [(m, k) for m in sorted(b.t) for k in b.t[m]]
        lv = lambda k: 20 * np.log10(np.sqrt((kw(k['y'], k['r'])[int(a * k['r']):int(z * k['r'])] ** 2).mean()) + 1e-9)
        L = [lv(k) for m, k in every]
        P = np.array([colours(k['y'], k['r'], a, z) - l for (m, k), l in zip(every, L)])
        ms = np.array([m for m, _ in every])
        fit = np.polyfit(ms, L, 1) if len(set(ms)) > 2 else [0, np.mean(L)]
        for i, (m, k) in enumerate(every):
            w = np.exp(-((ms - m) / wide) ** 2 / 2)
            g = np.clip(colour * ((P * w[:, None]).sum(0) / w.sum() - P[i]), -9, 9)
            g[BANDS * 1.414 < hz(m) * .9] = 0
            k['y'] = S.fftconvolve(k['y'], minphase(g, k['r']))[:len(k['y'])]
            k['y'] *= 10 ** ((-20. + (1 - .9) * (L[i] - np.polyval(fit, m)) - lv(k)) / 20)
        return b

    def eq(b, db):
        for v in b.t.values():
            for k in v:
                k['y'] = curve(k['y'], db, k['r'])
        return b

    def ready(b):
        for v in b.t.values():
            for k in v:
                k['x4'] = quad(k['y'])
                k['len'] = len(k['y']) / k['r']
                del k['y']
        return b

    def pick(b, m, rng, used, reach=2.3):       # a near take, not one of the last few heard
        q = [(abs(k - m), k, i) for k in b.t for i in range(len(b.t[k]))]
        q.sort()
        c = [x for x in q if x[0] <= reach] or q[:2]
        w = np.array([np.exp(-x[0] * .55) * (.02 if (x[1], x[2]) in used[-2:] else 1) for x in c])
        _, k, i = c[rng.choice(len(c), p=w / w.sum())]
        used.append((k, i))
        return k, b.t[k][i]


def takes(folder, pat, off, want, held=False, thr=.08, pre=.004, wood=False, when=.04):  # the files `pat` finds; its group is the note's name
    b = Takes()
    for f, z in files(folder, pat):
        n = z[1][0].upper() + z[1][1:]
        m = midi(n[0] + n[2:], off) - 1 if len(n) > 2 and n[1] == 'b' else midi(n, off)
        if not want[0] <= m <= want[1]:
            continue
        x, r = sound(f)
        y = cut(x[:, 0], r, pre, thr)
        if wood:
            b.bar(m, y, r)
        else:
            b.add(m, y, r, held, when)
    return b


def grab(k, t, m, n, start=0., cents=0., bend=None):    # n samples of take t (of note k) as note m
    step = 2 ** ((m - k + (cents - np.interp(start, t['ts'], t['c'])) / 100) / 12) * t['r'] / SR
    pos = start * t['r'] + (np.arange(n) * step if bend is None else np.r_[0, np.cumsum(step * 2 ** (bend[:n - 1] / 1200))])
    return read(t['x4'], pos)


def level(x):               # one held note drawn to the common loudness
    return x * np.clip((.1 / (rms(kw(x, SR)) + 1e-9)) ** .8, .5, 2.)


def tops(x):                # its loudest 20 ms
    n = int(.02 * SR)
    k = kw(x, SR) ** 2
    c = np.cumsum(np.r_[0, k])
    return np.sqrt((c[n::n // 4] - c[:-n:n // 4][:len(c[n::n // 4])]).max() / n + 1e-12) if len(x) > n else rms(x)


def tame(x, over=1.45, p=.65):      # the odd note that jumps out is held back
    k = np.r_[x[-SR:], x, x[:SR]]
    e = np.sqrt(S.sosfiltfilt(S.butter(1, 14, 'lp', fs=SR, output='sos'), kw(k, SR) ** 2).clip(1e-12))[SR:-SR]
    t = over * np.sqrt((e[e > .2 * e.max()] ** 2).mean())
    return x * np.minimum(1, t / np.maximum(e, 1e-9)) ** p


def onbeat(q, t):
    x = (t / q.beat) % 1
    return x < .05 or x > .97


def accent(v):
    return {1.: 2., .75: 0., .5: -3.}.get(v, 20 * np.log10(v / .75))


# ---------------------------------------------------------------- one line at a time: violin, trumpet, tuba
# A note is a real attack melted into a real held note, or a slur from the last one, or struck again on the same bow or breath.

def line(q, att, sus, rng, P):
    out = np.zeros(LEN)
    E = q.e
    N = len(E)
    dr = smooth(rng, .005, .1, .9)
    reach = P.get('reach', 2.3)
    notes = []
    for i, (t, dur, ps, v) in enumerate(E):
        nx = E[(i + 1) % N][0] + (32 if i == N - 1 else 0)
        pv = E[i - 1]
        join = i > 0 and abs(pv[0] + pv[1] - t) < 2e-3
        beat = onbeat(q, t)
        b1 = (t / q.bar) % 1 < .01
        phrase = (t / q.bar) % 4 < .01 or not join
        db = 20 * np.log10(v / .75) * P['dyn'] + q.shape(t) + (.9 if b1 else 0) + rng.normal(0, .5)
        kind = 'new'
        if join and not phrase:
            if ps[0] == pv[2][0]:
                kind = 'again' if rng.random() < P['again'] else 'new'
            elif not beat and rng.random() < P['slur']:
                kind = 'slur'
            elif beat and not b1 and rng.random() < P['slur_beat']:
                kind = 'slur'
        notes.append(dict(t=t + q.lilt(t) + at(dr, t) + (.006 if b1 else 0) + rng.normal(0, .0025) - P['lead'], m=ps[0], dur=dur, db=db,
                          kind=kind, phrase=phrase, rest=nx - t - dur > .02, last=(nx / q.bar) % 4 < .01 or (nx / q.bar) % 4 > 3.999))
    G = []                  # ('again': the same bow or breath goes on, with a dip)
    for x in notes:
        if x['kind'] == 'again' and G:
            G[-1]['dips'].append((x['t'], x['db']))
            G[-1]['end'] = x
        else:
            G.append(dict(x, dips=[], end=x))
    heard_a, heard_s = [], []
    bow = 0
    for i, g in enumerate(G):
        # how long it lasts, and how it ends
        nxt = G[(i + 1) % len(G)]
        nt = nxt['t'] + (32 if i == len(G) - 1 else 0)
        z = g['end']
        slurout = nxt['kind'] == 'slur' and i < len(G) - 1
        if slurout:
            end = nt
            rel = P['sl']
        elif z['rest']:
            end = min(nt - P['gap'], z['t'] + z['dur'] + .02 + (.055 if z['dur'] < .3 else 0))
            rel = P['rel'] * 1.6
        else:
            end = nt - (P['gap_s'] if z['dur'] < .3 else P['gap'])
            rel = P['rel']
        if z['last'] and not slurout and z['dur'] >= .3:
            end -= P['breath']
            rel *= 1.4
        n = int((end - g['t']) * SR)
        nr = int(rel * SR)
        T = n + nr
        u = np.arange(T) / SR
        bend = np.zeros(T)
        if g['kind'] == 'slur':
            d = np.clip(G[i - 1]['m'] - g['m'], -3, 3) * 100 * P['glide']
            bend += d * np.clip(1 - u / P['glide_s'], 0, 1) ** 2
        elif q.id == 'swing' and (g['phrase'] or (g['dur'] > .4 and rng.random() < .35)):
            bend -= P['scoop'] * np.clip(1 - u / .085, 0, 1) ** 1.5
        # the held note, and the attack before it
        k, tk = sus.pick(g['m'], rng, heard_s, reach)
        spare = tk['len'] - T / SR * 2 ** ((g['m'] - k) / 12) - .6
        start = rng.uniform(P['from'], max(P['from'] + .05, spare))
        cents = rng.normal(0, P['tune'])
        if g['kind'] == 'slur':
            x = level(grab(k, tk, g['m'], T, start, cents, bend))
            f = int(P['sl'] * SR)
            x[:f] *= np.sin(np.linspace(0, np.pi / 2, f))
        else:
            ka, ta = att.pick(g['m'], rng, heard_a, reach)
            xa = int(P['xa'] * SR)
            xl = int(P['xl'] * SR)
            per = int(SR / hz(g['m'])) + 2
            if xa + xl > T:
                xa = max(0, T - xl)
            a = grab(ka, ta, g['m'], min(T, xa + xl), 0., cents, bend)
            s = level(grab(k, tk, g['m'], T - xa + per, start, cents, np.r_[bend[xa:], np.zeros(per) + bend[-1]]))
            o = a[xa:xa + xl]
            j = int(np.argmax([float(o @ s[j:j + len(o)]) for j in range(per)]))    # (where the two waves agree)
            s = s[j:j + T - xa]
            a = a * min(np.clip(rms(s[:xl]) / rms(o), .45, 2.2) * P['bite'] ** (1 if g['db'] >= -1.5 else .5), 1.45 * rms(kw(s, SR)) / tops(a))
            h = np.linspace(0, 1, len(o))
            x = np.zeros(T)
            a[xa:xa + xl] *= 1 - h
            s[:len(o)] *= h
            x[:len(a)] += a
            x[xa:] += s
            f = int(.003 * SR)
            x[:f] *= ramp(f)
        # the stroke: how its strength goes, and each re-stroke's dip...
        L = max(.05, end - g['t'])
        amp = np.interp(u / L, [0, .12, .45, 1.], P['arc_s'] if L < .34 else P['arc'])
        lev = np.zeros(T) + g['db']
        for td, db in g['dips']:
            c = td - g['t']
            lev = np.where(u > c, db + P['accent'] * np.exp(-np.maximum(u - c, 0) / .06), lev)
            deep, dn, up = P['dip']
            lev = lev - deep * np.where(u < c, np.clip(1 - (c - u) / dn, 0, 1) ** 1.5, np.clip(1 - (u - c) / up, 0, 1) ** 1.5)
        if g['dips']:
            lev = S.sosfiltfilt(S.butter(1, 60, 'lp', fs=SR, output='sos'), lev)
        x = x * amp * 10 ** (lev / 20)
        for td, db in g['dips']:    # ...and the bite of bow or tongue in it
            if P.get('rebite'):
                ka, ta = att.pick(g['m'], rng, heard_a, reach)
                i0 = int((td - g['t'] - .008) * SR)
                la = int((P['xa'] + P['xl']) * SR)
                per = int(SR / hz(g['m'])) + 2
                if i0 < 0 or i0 + la + per >= T:
                    continue
                a = grab(ka, ta, g['m'], la, 0., cents)
                j = int(np.argmax([float(a @ x[i0 + j:i0 + j + la]) for j in range(per)]))
                w = np.ones(la)
                f = int(P['xl'] * SR)
                w[-f:] = ramp(f)[::-1]
                w[:60] *= np.linspace(0, 1, 60)
                x[i0 + j:i0 + j + la] += a * w * P['rebite'] * 10 ** (db / 20) * np.clip(rms(x[i0 + j + la:i0 + j + 2 * la]) / rms(a[la // 2:]), .4, 2.)
        if g['db'] < -.5:
            x = softer(x, max(-6., g['db'] * 1.)) * 10 ** (-max(-6., g['db']) / 20)
        r = np.cos(np.linspace(0, np.pi / 2, nr))
        x[n:] *= r if slurout else r ** 2
        if g['kind'] == 'new' and not g['phrase']:
            bow ^= 1
        if P['updown'] and bow and g['kind'] == 'new':
            x *= 10 ** (-P['updown'] / 20)
        add(out, x, g['t'])
    return tame(out)


# What a player does: dyn (accents), again (a repeated note on one bow or breath), slur, slur_beat (over a beat), lead (s it starts ahead),
# gap, gap_s (s between notes, short ones), rel, sl, glide, glide_s (release; a slur's melt and slide), breath (s taken at a phrase's end),
# xa, xl (attack, and its melt into the held note), bite, rebite (how strong), arc, arc_s (a note's loudness, a short one's),
# dip (dB, s before, s after a re-stroke), accent (dB on one), updown (dB an up-bow is softer), tune, scoop (cents), from (s into the recording).

def violin():
    sus = takes('violin', r'ArcoVib_(.*?)_f\.', 1, (62, 90), True).even(.8, 6.)
    att = takes('violin', r'spic_(.*?)_v[12]', 2, (62, 88), thr=.15).even(0., .18)
    for b in (sus, att):
        b.eq({200: 1.5, 700: .5, 2000: -1, 4000: -2, 9000: -5}).ready()
    P = {'dyn': 1.2, 'again': .8, 'slur': .85, 'slur_beat': .35, 'lead': .024, 'gap': .0, 'gap_s': .004, 'rel': .085, 'sl': .032, 'glide': .7,
         'glide_s': .045, 'breath': .03, 'xa': .045, 'xl': .05, 'bite': .72, 'arc': [.8, .95, 1.06, .9], 'arc_s': [.92, 1., 1., .88],
         'dip': (11, .04, .02), 'rebite': .55, 'accent': 1.6, 'updown': .4, 'tune': 2.5, 'scoop': 90, 'from': 1.}
    return lambda q, rng: room(line(q, att, sus, rng, P), rng, 1.5, -10, 5500)


def trumpet():              # (through a harmon mute in "Slink")
    sus = takes('trumpet', r'susvib_(.*?)_v2', 2, (55, 86), True).even(.4, 3.)
    att = takes('trumpet', r'stac_(.*?)_v2', 2, (55, 86), thr=.25).even(0., .2)
    muted = takes('trumpet', r'harmonM-sus_(.*?)_v3', 2, (55, 86), True).even(.4, 3.)
    muted_att = takes('trumpet', r'harmonM-sus_(.*?)_v3', 2, (55, 86)).even(0.03, .25)
    for b in (sus, att):
        b.eq({200: 1.5, 900: 1, 2500: -1, 5000: -3, 10000: -5}).ready()
    for b in (muted, muted_att):
        b.eq({200: 4, 900: 3, 1800: 0, 2900: -6, 5000: -7, 10000: -12}).ready()
    P = {'dyn': 1.2, 'again': .75, 'slur': .7, 'slur_beat': .2, 'lead': .016, 'gap': .004, 'gap_s': .010, 'rel': .06, 'sl': .016, 'glide': .3,
         'glide_s': .022, 'breath': .06, 'xa': .07, 'xl': .045, 'bite': .85, 'arc': [.9, 1., 1.03, .92], 'arc_s': [.98, 1.02, 1., .9],
         'dip': (13, .028, .014), 'rebite': .7, 'accent': 1.5, 'updown': 0, 'tune': 2.5, 'scoop': 110, 'from': .35}

    def go(q, rng):
        a, s = (muted_att, muted) if q.id == 'swing' else (att, sus)
        return room(line(q, a, s, rng, P), rng, 1.4, -10.5, 6000)
    return go


def tuba():
    sus = takes('tuba', r'sus_(.*?)_v3', 2, (28, 52), True).even(.4, 2.)
    att = takes('tuba', r'stac_(.*?)_v2', 2, (28, 52), thr=.2).even(0., .25)
    for b in (sus, att):
        b.eq({60: 0, 120: 1, 250: 2, 500: 3, 1000: 2, 3000: 0}).ready()
    P = {'dyn': 1., 'again': 0, 'slur': 0, 'slur_beat': 0, 'lead': .028, 'gap': .03, 'gap_s': .05, 'rel': .06, 'sl': .02, 'glide': .2,
         'glide_s': .02, 'breath': .03, 'xa': .10, 'xl': .05, 'bite': 1.2, 'arc': [1.12, 1.02, .9, .8], 'arc_s': [1.12, 1., .88, .72],
         'dip': (12, .03, .02), 'accent': 1, 'updown': 0, 'tune': 3, 'scoop': 50, 'reach': 3.6, 'from': .35}
    return lambda q, rng: room(line(q, att, sus, rng, P), rng, .9, -15, 5000)


# ---------------------------------------------------------------- plucked, squeezed, struck

def guitar():               # the Spanish guitar the lute is made from, as itself: soft, ringing on
    b = Takes()
    for f in sorted(found('guitar/*/samples/*.wav')):
        n = os.path.basename(f)[:-4]
        m = midi(n)
        x, r = rd(f)
        if m < 36 or n == 'A1':
            continue
        b.add(m, cut(x[:, 0], r), r)
    b.even(0., .5).eq({80: -3, 250: 0, 700: 3, 1500: 5, 3000: 7, 8000: 5}).ready()

    def go(q, rng):
        out = np.zeros(LEN)
        dr = smooth(rng, .0045, .1, .9)
        E = q.e
        N = len(E)
        used = {}

        def string(m, t, held, db, rel):
            k, tk = b.pick(m, rng, used.setdefault(m, []), 2.6)
            x = softer(grab(k, tk, m, int((held + rel) * SR) + 8, 0., rng.normal(0, 1.5)), db)
            add(out, release(x, held, rel), t)

        chord = [len(e[2]) > 1 for e in E]
        for i, (t, dur, ps, v) in enumerate(E):
            ps = sorted(ps)
            b1 = (t / q.bar) % 1 < .01
            down = onbeat(q, t)
            beatno = int(round(t / q.beat, 3)) % int(round(q.bar / q.beat))
            t0 = t + q.lilt(t) * .6 + at(dr, t) + (.004 if b1 else 0)
            ch = q.change(t)
            db = q.shape(t) * .8 + {1.: 2., .75: 0., .5: -2.2}.get(v, 0) + rng.normal(0, .5)
            nb = next((E[j % N][0] + (32 if j >= N else 0) for j in range(i + 1, i + 30) if chord[j % N] == chord[i]), 32.)
            if not chord[i]:            # the thumb on a low string, ringing under the chords
                end = min(nb - .01, ch + .02)
                string(ps[0], t0 - .004, max(.1, end - t0), db + 1.8 + (.6 if b1 else 0), .12)
                continue
            full = ps + [p + 12 for p in ps if p + 12 <= 69]    # (the whole hand, not three notes)
            order = full[:4] if down else full[1:4][::-1]
            gap = (.011 if q.id in ('waltz', 'swing') else .007) if down else .006
            back = down and (beatno % 2 == 1 if q.id != 'waltz' else beatno > 0)
            db += (.8 if back else 0) if down else -1.7
            held = max(.075, (min(nb, ch + .03) - t0) * (1. if q.id in ('waltz', 'swing') else .9))
            sp = gap * rng.uniform(.8, 1.3)
            for j, m in enumerate(order):
                d = db - 1.2 * (j if down else j * .8) * .5 + rng.normal(0, .6) - (1.5 if m >= ps[0] + 12 and not down else 0)
                string(m, t0 + sp * j + rng.normal(0, .0009) - sp, held - sp * j * .5, d, .10)
        return room(out, rng, 1.2, -11.5, 5500)
    return go


def bass():
    b = takes('bass_b', r'Pizz_(.*?)_v', 2, (26, 56), thr=.12, when=.1).even(0., .5, colour=.6, wide=5)
    b.eq({50: 1, 110: 2, 300: 2, 800: 1, 2000: -1, 6000: -6}).ready()

    def go(q, rng):
        out = np.zeros(LEN)
        dr = smooth(rng, .005, .1, .9)
        E = q.e
        N = len(E)
        used = {}
        for i, (t, dur, ps, v) in enumerate(E):
            m = ps[0]
            b1 = (t / q.bar) % 1 < .01
            nt = E[(i + 1) % N][0] + (32 if i == N - 1 else 0)
            db = q.shape(t) * .8 + accent(v) * .8 + (1. if b1 else 0 if onbeat(q, t) else -1.3) + rng.normal(0, .5)
            t0 = t + q.lilt(t) * .7 + at(dr, t) + rng.normal(0, .003) - .004
            held = min(nt - t - .02, dur * (1.3 if q.id == 'swing' else .95) + .03)     # one string at a time
            k, tk = b.pick(m, rng, used.setdefault(0 if db < -2 else 1 if db < .9 else 2, []), 2.6)
            n = int((held + .075) * SR) + 8
            slinky = q.id == 'swing' and dur > .4
            bend = -60 * np.clip(1 - np.arange(n) / SR / .09, 0, 1) if slinky and rng.random() < .2 else None    # (a slide up into the note)
            x = softer(grab(k, tk, m, n, 0., rng.normal(-4, 2), bend), db * .5) * 10 ** (db * .5 / 20)
            add(out, release(x, held, .075), t0)
            if slinky and rng.random() < .22:       # a dead note on the way to the next beat
                k, tk = b.pick(m, rng, used.setdefault('dead', []), 3)
                n = int(.09 * SR)
                add(out, grab(k, tk, m, n) * np.exp(-np.arange(n) / SR / .022) * .4, t0 + q.beat * 2 / 3 + .004)
        return room(tame(out, 1.6, .6), rng, 1.1, -12, 4000)
    return go


def accordion():            # three reeds a note, a few cents apart, and one an octave up
    b = takes('accordion', r'HN (.[#]?\d)\.', 1, (55, 95), True, thr=.2).even(.2, 1.)
    b.eq({150: 2, 500: 1, 1500: -1, 3500: -5, 8000: -7}).ready()
    keys = []               # (the button let go)
    for f, z in files('accordion', '_rel'):
        x, r = sound(f)
        y = x[:int(.2 * r), 0] * np.linspace(1, 0, len(x[:int(.2 * r)])) ** 1.5
        y = S.sosfilt(S.butter(2, [300, 5000], 'bp', fs=r, output='sos'), y)
        keys.append(y / abs(y).max())

    def go(q, rng):
        out = np.zeros(LEN)
        clicks = np.zeros(LEN)
        dr = smooth(rng, .005, .1, .9)
        E = q.e
        N = len(E)
        used = {}
        for i, (t, dur, ps, v) in enumerate(E):
            b1 = (t / q.bar) % 1 < .01
            nt = E[(i + 1) % N][0] + (32 if i == N - 1 else 0)
            db = q.shape(t) + (1.2 if b1 else .3 if onbeat(q, t) else -1.2) + rng.normal(0, .4)
            t0 = t + q.lilt(t) + at(dr, t) + rng.normal(0, .003) - .012
            held = (dur - .055 if nt - t - dur < .02 else dur * .98) + .012
            T = int((held + .09) * SR)
            u = np.arange(T) / SR
            env = np.clip(u / .016, 0, 1) ** .7 * np.interp(u / held, [0, .25, 1], [.94, 1.05, .9] if dur <= .35 else [.8, .95, 1.1])
            nr = T - int(held * SR)
            env[-nr:] *= fall(nr)
            z = np.zeros(T)
            for j, m in enumerate(sorted(ps)):
                for c, g, o in ((0, .8, 0), (8.5, .62, 0), (-7.5, .55, 0), (2, .22, 12)):
                    k, tk = b.pick(m + o, rng, used.setdefault((m, o, c), []), 2.4)
                    x = grab(k, tk, m + o, T, rng.uniform(.0, .05), c + rng.normal(0, .8))
                    d = int(rng.uniform(0, .006) * SR)
                    z[d:] += x[:T - d] * g * (1. if j else .9)
            add(out, z * env * 10 ** (db / 20), t0)
            y = keys[rng.integers(len(keys))]
            add(clicks, y * 10 ** ((-34 + rng.normal(0, 2) - 3) / 20) * 3, t0 + held)
        return room(out + clicks, rng, 1.1, -12, 5000)
    return go


def organ():                # a pipe organ's quiet and open stops, mixed for each song
    quiet = takes('organ', r'Man3Quiet_(.*?)_', 2, (44, 84), True)
    full = takes('organ', r'Man3Open_(.*?)[_.]', 2, (44, 84), True)
    for b in (quiet, full):
        b.even(.3, 3., colour=.6).eq({120: 0, 400: 0, 1500: 1, 4000: 0, 9000: -3}).ready()
    mix = {'waltz': (1., .35), 'march': (.6, .9), 'swing': (1., .15), 'polka': (.7, .7)}

    def go(q, rng):
        out = np.zeros(LEN)
        dr = smooth(rng, .004, .1, .9)
        E = q.e
        N = len(E)
        used = {}
        for i, (t, dur, ps, v) in enumerate(E):
            b1 = (t / q.bar) % 1 < .01
            nt = E[(i + 1) % N][0] + (32 if i == N - 1 else 0)
            nx = E[(i + 1) % N][2]
            t0 = t + q.lilt(t) * .6 + at(dr, t) + rng.normal(0, .002) - .02 + (.006 if b1 else 0)
            for j, m in enumerate(sorted(ps)):
                # fingers: a note that comes again is lifted for, others lean over into the next
                again = m in nx
                held = max(.07, dur - (.05 if again else -.02))
                if len(ps) > 1 and not again and nt - t - dur < .02:    # a chord's upper notes wait while the tune moves on
                    till = min(q.change(t), t + q.beat * (1.5 if q.id != 'polka' else 1.))
                    back = next((E[y % N][0] + (32 if y >= N else 0) for y in range(i + 1, i + 12) if m in E[y % N][2]), 99)
                    held = max(held, min(till, back - .05) - t)
                T = int((held + .08) * SR)
                env = np.clip(np.arange(T) / SR / .008, 0, 1)
                nr = T - int(held * SR)
                env[-nr:] *= fall(nr)
                z = np.zeros(T)
                for stop, (b, g) in enumerate(zip((quiet, full), mix[q.id])):
                    k, tk = b.pick(m, rng, used.setdefault((stop, m), []), 1.6)
                    z += grab(k, tk, m, T, .0, rng.normal(0, .6)) * g
                lead = len(ps) == 1
                add(out, z * env * 10 ** ((q.shape(t) * .35 + (1.5 if lead else -1.5 + .5 * j) + (.6 if b1 else 0)) / 20), t0 + j * .003 * rng.random())
        return room(tame(out, 1.35, .7), rng, 2.4, -8, 5000)
    return go


def xylophone():
    soft, hard = [takes('xylophone', r'Xylo_Hard_(.*?)_' + l, 2, (66, 97), thr=.1, pre=.002, wood=True).even(0., .25, colour=.35, wide=6)
                  .eq({400: 2, 1000: 1.5, 2500: -2.5, 5000: -4.5, 10000: -6}).ready() for l in ('pp', 'ff')]

    def go(q, rng):
        out = np.zeros(LEN)
        dr = smooth(rng, .004, .1, .9)
        used = []

        def hit(m, t, db, hand):
            f = np.clip((db + 3.5) / 5, 0, 1)
            dice = np.random.default_rng(rng.integers(1 << 30))
            c = rng.normal(0, 1.5)
            k, tk = (hard if f > rng.uniform(.25, .6) else soft).pick(m, dice, used[-1:], 5.1)
            used.append((k, 0))
            x = softer(grab(k, tk, m, int(.9 * SR), 0., c), -.6 - 1.2 * hand - abs(rng.normal(0, .8)))
            x = x * 10 ** ((db + rng.normal(0, .5)) / 20)
            x[-2000:] *= np.linspace(1, 0, 2000)
            add(out, x, t)

        E = q.e
        N = len(E)
        for i, (t, dur, ps, v) in enumerate(E):
            b1 = (t / q.bar) % 1 < .01
            nt = E[(i + 1) % N][0] + (32 if i == N - 1 else 0)
            t0 = t + q.lilt(t) * .7 + at(dr, t) + rng.normal(0, .0035) - .002
            db = q.shape(t) + (1.8 if b1 else .4 if onbeat(q, t) else -1.6)
            hand = i % 2
            hit(ps[0], t0, db, hand)
            if q.id in ('march', 'polka') and b1 and int(round(t / q.bar)) % 4 == 0:        # a grace note
                hit(q.scale_up(ps[0]), t0 - .055, db - 7, 1 - hand)
            if nt - t > dur + .02 and nt - t > .4 and dur < .3 and rng.random() < .5 and q.id == 'swing':
                hit(ps[0], t0 + q.beat / 3, db - 5, 1 - hand)
        return room(out, rng, .8, -15, 8000)
    return go


# ---------------------------------------------------------------- drums: strokes by strength, never the same one twice running

class Kit:
    def __init__(k):
        k.b = {}            # name -> strength -> [(sound, rate, s)]

    def put(k, name, lay, x, r, secs=.12, thr=.12, pre=.002, tail=.5, fade=.03):    # (secs: how much of it says how loud it is)
        y = cut(x, r, pre, thr)
        n = min(len(y), int(tail * r))
        y = y[:n].copy()
        f = min(n, int(fade * r))
        y[-f:] *= fall(f)
        y = y * 10 ** ((-20 - klev(y, r, secs)) / 20)
        k.b.setdefault(name, {}).setdefault(lay, []).append((quad(y), r, len(y) / r))

    def hit(k, out, name, lay, db, t, rng, used, cents=25, dark=0.):
        L = k.b[name]
        ls = sorted(L, key=lambda a: abs(a - lay))
        c = [(l, i) for l in ls[:2] for i in range(len(L[l]))]
        w = np.array([(1. if l == ls[0] else .45) * (.01 if (l, i) in used[-3:] else 1) for l, i in c])
        l, i = c[rng.choice(len(c), p=w / w.sum())]
        used.append((l, i))
        x4, r, sec = L[l][i]
        st = 2 ** (rng.normal(0, cents) / 1200) * r / SR
        x = read(x4, np.arange(int(sec * r / st) - 2) * st)
        if dark:
            x = softer(x, -dark) * 10 ** (dark / 20)
        add(out, x * 10 ** ((db + rng.normal(0, .5)) / 20), t)


def snare():                # three microphones on one drum, mixed
    kit = Kit()
    for f, z in files('snare_b/14p_basic/top', r'^sn_vl(\d+)_rr'):
        mics = [sound(f.replace('/top/', '/%s/' % m)) for m in ('top', 'btm', 'oh')]
        n = min(len(x) for x, _ in mics)
        kit.put('s', int(z[1]), sum(x[:n].mean(1) * g for (x, _), g in zip(mics, (.8, .55, .6))), mics[0][1], tail=1.)
    stroke = {'g': (2.8, -10.8), 's': (8, 0.), 'a': (10.7, 2.6)}    # ghost, plain, accented: which strength, dB

    def go(q, rng):
        out = np.zeros(LEN)
        dr = smooth(rng, .004, .1, .9)
        used = []
        for i, (t, dur, ps, v) in enumerate(q.e):
            t0 = t + q.lilt(t) * .5 + at(dr, t) + rng.normal(0, .0025)
            sh = q.shape(t) * .6
            on = onbeat(q, t)
            if ps[0] == 'r':        # a roll, growing
                end = t + dur - .02
                n = max(3, int(round((end - t) / .041)))
                step = (end - t) / n
                for j in range(n):
                    f = j / max(1, n - 1)
                    db = -9.5 + 6.5 * f ** 1.2 + (-1.2 if j % 2 else 0) + sh + (3 if j == 0 else 0)
                    kit.hit(out, 's', 3 + 3 * f, db, t0 + j * step + rng.normal(0, .0022), rng, used, 40)
                continue
            lay, db = stroke['a' if v > .9 else ps[0]]
            if ps[0] == 'g':
                db += (1.2 if on else -1.) + rng.normal(0, .9)
            elif not on:
                db -= .8
            if ps[0] == 's' and v > .9 and q.id != 'polka' and rng.random() < .6:       # a flam
                kit.hit(out, 's', lay * .35, db - 14, t0 - .029, rng, used)
            elif ps[0] == 's' and v < .9 and q.id == 'waltz' and rng.random() < .25:    # a drag
                for a in (.062, .031):
                    kit.hit(out, 's', lay * .3, db - 13, t0 - a, rng, used)
            kit.hit(out, 's', lay + rng.normal(0, .3), db + sh, t0, rng, used, dark=1.2 if i % 2 else 0)
        return room(wrapeq(out, {120: 1, 250: 1.5, 1000: 0, 4000: -1, 9000: -1}), rng, .7, -15, 8000)
    return go


def bassdrum():             # with a hi-hat for the choked cymbal and a clash for the crash
    kit = Kit()
    for f, z in files('bassdrum', r'^BDrumNew_hit_v(\d)'):
        x, r = sound(f)
        kit.put('open', int(z[1]), x.mean(1), r, secs=.2, thr=.06, tail=.7, fade=.3)
        kit.put('shut', int(z[1]), x.mean(1), r, secs=.2, thr=.06, tail=.4, fade=.2)
    for f, z in files('bassdrum', r'^HiHat_(HitC_v[234]|HitLoose)'):
        x, r = sound(f)
        l = 5 if 'L' in z[1] else int(z[1][-1])
        kit.put('h', l, x.mean(1), r, secs=.08, thr=.1, tail=.35 if l < 5 else .22, fade=.15)
    for f, z in files('bassdrum', r'cymbal_crash2_(f|mp)\d'):
        x, r = sound(f)
        kit.put('c', 4, x.mean(1), r, secs=.3, thr=.1, tail=2.6, fade=1.8)

    def go(q, rng):
        out = np.zeros(LEN)
        dr = smooth(rng, .004, .1, .9)
        used = {'k': [], 'h': [], 'c': []}
        for t, dur, ps, v in q.e:
            b1 = (t / q.bar) % 1 < .01
            t0 = t + q.lilt(t) * .5 + at(dr, t) + rng.normal(0, .003)
            for p in ps:
                db = {'k': 0, 'h': -5.5, 'c': -5.}[p] + accent(v) * (1. if p == 'k' else .7) + (1. if b1 and p == 'k' else 0) + q.shape(t) * .4
                if p == 'k':
                    kit.hit(out, 'open' if b1 and q.id in ('waltz', 'swing') else 'shut', 6 if v > .6 else 3, db, t0 - .004, rng, used['k'], 20)
                elif p == 'h':
                    kit.hit(out, 'h', 4.4 if v > .6 else 2.8, db - (0 if onbeat(q, t) else 1.), t0, rng, used['h'], 45, dark=0 if v > .6 else 1.5)
                else:
                    kit.hit(out, 'c', 4, db, t0, rng, used['c'], 30)
        return room(wrapeq(out, {45: 0, 90: 0, 400: 0, 3000: 0, 9000: -1.5}), rng, .6, -18, 7000)
    return go


def tambourine():
    kit = Kit()
    for f, z in files('tambourine', r'^(tamb3_rr|tamb2_rr|Tamb\d_Hit_v2)'):
        x, r = sound(f)
        kit.put('t', 3 if z[1] == 'tamb3_rr' else 2, x.mean(1), r, secs=.08, fade=.2)
    for f, z in files('tambourine', r'^(Tamb\d_Shake|tambourine_up|Tamb\d_Hit_v1)'):
        x, r = sound(f)
        kit.put('j', 1 if 'Shake' in z[1] else 2, x.mean(1), r, secs=.1, thr=.35, pre=.012, tail=.32, fade=.15)

    def go(q, rng):
        out = np.zeros(LEN)
        dr = smooth(rng, .004, .1, .9)
        used = {'t': [], 'j': []}
        for t, dur, ps, v in q.e:
            on = onbeat(q, t)
            t0 = t + q.lilt(t) * .6 + at(dr, t) + rng.normal(0, .003)
            if ps[0] == 't':
                kit.hit(out, 't', 3, q.shape(t) * .5 + (.5 if on else 0), t0 - .004, rng, used['t'], 35)
            else:
                db = (-5 if on else -8) + rng.normal(0, .7) + q.shape(t) * .5
                kit.hit(out, 'j', 1.4 if on else 1, db, t0 + (.004 if not on else 0) - .014, rng, used['j'], 50, dark=.8 if not on else 0)
        return room(wrapeq(out, {200: 0, 1000: 1, 4000: 0, 9000: -1}), rng, .7, -16, 9000)
    return go


# ---------------------------------------------------------------- the synth: made in code, no recording (Ted: "Polish it as a synth")
# An arpeggio on three oscillators that drift, through a ladder filter that snaps shut, into a tape echo; under it the song's chords
# as a slow pad whose filter opens and closes four times a loop; both through a chorus.

def ladder(f, fc, res):     # a four-pole low-pass's gain at f (res: 0..3.9)
    s = 1j * f / fc
    return abs((1 + res * .55) / ((1 + s) ** 4 + res))


def voice(f0_, n, osc, fc, res, rng):   # harmonics summed through the moving filter: no aliasing, no harshness
    t = np.arange(n) / SR
    H = int(15000. / f0_)
    ts = np.arange(0, n + 64, 64)
    fk = fc(ts / SR)
    out = np.zeros(n)
    X = np.arange(n) / 64
    i = X.astype(int)
    fr = X - i
    G = np.array([ladder(h * f0_, fk, res) for h in range(1, H + 1)])
    for det, g, kind, oc in osc:        # [cents, strength, shape, octave as a factor]
        w = 2 * np.pi * f0_ * oc * 2 ** (det / 1200) * t
        p0 = rng.uniform(0, 2 * np.pi)
        for h in range(1, int(H / oc) + 1):
            a = {'saw': 1 / h, 'square': 1 / h if h % 2 else 0}[kind] * g
            if abs(a) < 1e-4:
                continue
            q = G[min(H - 1, max(0, int(round(h * oc)) - 1))] if oc >= 1 else ladder(h * oc * f0_, fk, res)
            if q.max() * abs(a) < 4e-4:
                continue
            out += np.sin(h * (w + p0)) * a * (q[i] * (1 - fr) + q[i + 1] * fr)
    return out


def saw(f, n, ph):          # a clean saw whose pitch may move (polyBLEP)
    dt = f / SR
    p = (np.cumsum(dt) + ph) % 1
    y = 2 * p - 1
    a = p < dt
    z = p / dt
    y[a] -= (2 * z - z * z - 1)[a]
    b = p > 1 - dt
    z = (p - 1) / dt
    y[b] -= (z * z + 2 * z + 1)[b]
    return y


def tap(x, ms, depth, per, ph):         # a moving delay that comes round with the loop
    i = np.arange(LEN)
    d = (ms + depth * np.sin(2 * np.pi * (i / LEN * round(32 / per)) + ph)) * SR / 1000
    p = (i - d) % LEN
    k = p.astype(int)
    f = p - k
    return x[k] * (1 - f) + x[(k + 1) % LEN] * f


def chorus(x, wet):
    return x * (1 - wet * .35) + wet * .5 * (tap(x, 7.5, 1.9, 1.9, 0) + tap(x, 11., 2.3, 2.7, 2.1))


def echo(x, sec, fb, n, dark):
    y = x.copy()
    e = x
    for k in range(n):
        e = np.roll(e, int(sec * SR))
        e = S.sosfilt(S.butter(1, [180, dark], 'bp', fs=SR, output='sos'), np.r_[e[-8192:], e])[8192:] * fb
        y += e
    return y


def synth(q, rng):
    arp = np.zeros(LEN)
    bright = smooth(rng, 1., .06, .3)
    bright /= abs(bright).max()
    for t, dur, ps, v in q.e:
        for m in ps:
            b = at(bright, t)
            loud = v > .9
            f = hz(m) * 2 ** (rng.normal(0, 2.2) / 1200)
            held = max(dur * .82, .09)
            n = int((held + .16) * SR)
            base = 520 + f * .9 + 260 * b
            amt = (2600 if loud else 1500) * 2 ** (.7 * b)
            dk = .13 if loud else .085
            x = voice(f, n, [(-5, 1., 'saw', 1), (5.5, .9, 'saw', 1), (0, .55, 'square', .5)],
                      lambda u: base + amt * np.exp(-u / dk) * np.clip(u / .004, .3, 1), 1.7, rng)
            u = np.arange(n) / SR
            e = np.clip(u / .003, 0, 1) * (.62 + .38 * np.exp(-u / .16))
            k = n - int(held * SR)
            e[-k:] *= np.exp(-np.arange(k) / SR / .045) * np.linspace(1, 0, k)
            add(arp, x * e * 10 ** (((2.2 if loud else 0) + rng.normal(0, .5) - (m - 66) * .05) / 20), t)
    arp /= np.sqrt((arp ** 2).mean()) * 8
    # the pad: the song's own chords, held while they last
    segs = []
    for (c, p), nx in zip(q.chords, [x[0] for x in q.chords[1:]] + [32.]):
        if segs and sorted(segs[-1][2]) == sorted(p):
            segs[-1][1] = nx
        else:
            segs.append([c, nx, p])
    lo = {'waltz': 50, 'march': 50, 'swing': 52, 'polka': 52}[q.id]
    pad = np.zeros(LEN)
    smooth(rng, 1., .15, .6)            # (unused, but it draws from the dice: without it what Ted chose would come out different)
    for a, z, p in segs:
        n = int((z - a + .55) * SR)
        u = np.arange(n) / SR
        e = np.clip(u / .28, 0, 1) ** 1.3
        k = int(.55 * SR)
        e[-k:] *= fall(k)
        for m in [lo + (x - lo) % 12 for x in p] + [lo - 12 + (p[0] - lo) % 12]:
            for det in (-9, 1, 8):
                lfo = det + rng.normal(0, 1) + 3.5 * np.sin(2 * np.pi * rng.uniform(.18, .55) * u + rng.uniform(0, 6.28))
                add(pad, saw(hz(m) * 2 ** (lfo / 1200), n, rng.random()) * e * (.8 if m < lo else 1.), a)
    pad /= np.sqrt((pad ** 2).mean()) * 8
    c = np.log(520) + np.log(3.6) * (.5 - .5 * np.cos(2 * np.pi * 4 * (np.arange(LEN) / LEN)))
    g = np.exp(np.linspace(np.log(380), np.log(2600), 9))
    lg = np.log(g)
    o = np.zeros(LEN)
    F = np.fft.rfftfreq(LEN, 1 / SR)
    X = np.fft.rfft(pad)
    for j in range(9):
        w = np.clip(1 - abs(c - lg[j]) / (lg[1] - lg[0]), 0, 1)
        if w.max() > 0:
            o += w * np.fft.irfft(X * ladder(F, g[j], 1.3), LEN)
    pad = o / np.sqrt((o ** 2).mean()) / 8
    x = echo(arp, q.beat * (2 / 3 if q.id == 'swing' else .75), .36, 3, 3800) + chorus(pad, .9) * .62
    x = x / np.sqrt((x ** 2).mean()) * .16
    x = chorus(np.tanh(x * 1.7) / 1.7, .35)
    return room(wrapeq(x - x.mean(), {80: 0, 250: 1, 800: 0, 3000: 2.5, 8000: 2.5}), rng, 1.5, -15, 7000)


def finish(x, loud, floor, top):    # to its loudness, nothing under `floor` Hz, the hardest strokes held under `top` a few ms ahead of them
    x = S.sosfiltfilt(S.butter(2, floor, 'hp', fs=SR, output='sos'), np.r_[x[-SR:], x, x[:SR]])[SR:-SR]
    for _ in range(3):
        x = x * 10 ** ((loud - lufs(np.r_[x[-SR:], x], SR)) / 20)
        w = int(.004 * SR)
        e = np.r_[abs(x), abs(x[:SR])]
        g = np.minimum(1, top / np.maximum(maximum_filter1d(e, 2 * w + 1), 1e-9))
        a = np.exp(-1 / (.05 * SR))
        r = np.maximum(1 - g, 0)
        k = np.maximum(S.lfilter([1 - a], [1, -a], r), r)
        h = np.hanning(2 * w + 1)
        h /= h.sum()
        k = S.fftconvolve(k, h, 'same')
        k = np.r_[k[LEN:LEN + SR // 2], k[SR // 2:LEN]]
        x = x * (1 - k)
    return x


# ---------------------------------------------------------------- files

def save(p, x):
    w = wave.open(p, 'wb')
    w.setnchannels(1)
    w.setsampwidth(2)
    w.setframerate(SR)
    w.writeframes((np.clip(x, -1, 1) * 32767).round().astype('<i2').tobytes())
    w.close()


def ogg(L, wav, dst):
    x = np.ascontiguousarray(rd(wav)[0][:, 0], '<f4')
    info = Info(0, SR, 1, 0x200000 | 0x60, 0, 0)            # (Ogg, Vorbis)
    h = L.sf_open(dst.encode(), 0x20, ctypes.byref(info))
    if not h:
        sys.exit('libsndfile cannot write ' + dst)
    q = ctypes.c_double(QUALITY)
    if L.sf_command(h, 0x1300, ctypes.byref(q), 8) != 1:    # (SFC_SET_VBR_ENCODING_QUALITY)
        sys.exit('libsndfile would not take the quality')
    n = 0
    while n < len(x):                                       # (in pieces: one long write can overflow the encoder's stack)
        n += L.sf_writef_float(h, x[n:n + 4096].ctypes.data, len(x[n:n + 4096]))
    L.sf_close(h)


def on(play, banks):
    return lambda q, rng: play(q, banks, rng)


PLAYERS = {'bass': bass, 'guitar': guitar, 'violin': violin, 'trumpet': trumpet, 'tuba': tuba, 'accordion': accordion, 'organ': organ,
           'xylophone': xylophone, 'snare': snare, 'bassdrum': bassdrum, 'tambourine': tambourine, 'synth': lambda: synth,
           'bagpipes': lambda: on(bagpipes, pipes()), 'lute': lambda: on(lute, guitars()), 'harpsichord': lambda: on(harpsichord, harpsichords()),
           'harp': lambda: on(harp, harps())}


if __name__ == '__main__':
    names = [a for a in sys.argv[1:] if not a.startswith('--')]
    opts = dict((a[2:] + '=').split('=')[:2] for a in sys.argv[1:] if a.startswith('--'))
    insts = opts['only'].split(',') if opts.get('only') else list(PLAYERS)
    if len(names) != 3 or set(insts) - set(PLAYERS) or set(opts) - {'only', 'ship', 'sndfile'}:
        sys.exit(__doc__)
    songs = json.load(open(names[0]))
    SOURCES = [s.replace('\\', '/').rstrip('/') + '/' for s in names[1].split(';')]
    work = names[2]
    SNDFILE = opts.get('sndfile', '')
    ship = 'ship' in opts
    repo = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
    noted = os.path.join(repo, 'tests', 'band_stems.json')
    marks = json.load(open(noted)) if ship and len(insts) < len(PLAYERS) else {}
    for inst in insts:
        play = PLAYERS[inst]()
        for s, song in enumerate(songs):
            rng = np.random.default_rng([ord(PICKED[inst]), s, sum(map(ord, inst))] if inst in PICKED else [ord('A'), s, len(inst)])
            x = finish(play(Song(song, inst), rng), LOUD[inst], 28 if inst in DEEP else 45, TOP_DRUMS if inst in DRUMS else TOP)
            name = song['id'] + '_' + inst
            wav = os.path.join(work, name + '.wav')
            save(wav, x)
            print('%-20s %.1f LUFS, peak %.2f' % (name, lufs(np.r_[x[-SR:], x], SR), abs(x).max()), flush=True)
            marks[name] = song['marks'][inst]
            if ship:
                ogg(sndfile(), wav, os.path.join(repo, 'assets', 'band', name + '.ogg'))
    if ship:
        with open(noted, 'w', newline='\n') as f:
            f.write(json.dumps(marks, indent='\t', sort_keys=True) + '\n')
