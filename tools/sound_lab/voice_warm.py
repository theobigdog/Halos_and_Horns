"""The Tutorial's two voices, warmer and more human: the same takes (voice_ship.py's picks), another way of treating them.
What made them tinny and robotic (voice_look.py): the demon was 6 to 14 dB over a natural voice from 2.5 to 10 kHz, and copies of the voice made by a phase
vocoder ran along 17 and 23 ms behind it (a comb: every pitch gets the same hollow ring); the angel's takes have a bump at 1 to 2 kHz and a hole at
315 Hz, her room began at 500 Hz, and four vocoder copies lay behind her.
Now: * the voice is taken apart into what the vocal cords do and what the mouth does (linear prediction). The beats of the cords are set further apart for
       the lower voice, the mouth rings on between them as it does in a real deep voice. No vocoder anywhere.
     * the growl is in the cords themselves (every second beat stronger, by turns), not a copy laid under it.
     * the average color is brought most of the way to natural speech (Byrne and others 1994), a little warmer; sharp s sounds are held back.
     * one real-sounding stone room, with its low end.
  voice_warm.py A|B angel|demon <out folder> [cards...]"""
import sys, os, json, subprocess
import numpy as np, numba, soxr, soundfile as sf, librosa
from scipy import signal as S
from scipy.ndimage import gaussian_filter1d
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [HERE, HERE + '/../previews_src/queue_tutorial']
import lab, kit
import voice_finish as F, voice_treatment as T, voice_ship as V
from voice_look import HZ, NATURAL, average
SET = dict(room=-23.0, growl=.12, throat=0.0, chest=.35, share=.8, edge=2.0, aroom=-21.0, ahigh=-27, choir=-34, aedge=1.5); SET.update(json.loads(os.environ.get('VOICE', '{}')))      # (what was tuned against the word check)
SR, LO = 44100, 24000                                                        # (the takes are 24 kHz: that is where the cords and the mouth are worked on)
ORDER, HOP = 26, 120
NEW = 'E:/PersonalProjects/v015_previews/night_dec24/sound_work/again/'

@numba.njit(cache=True)
def _inverse(x, K, hop):
    n = len(x); p = K.shape[1]; b = np.zeros(p + 1); e = np.zeros(n)
    for i in range(n):
        t = i / hop; a = min(int(t), len(K) - 2); u = min(t - a, 1.0); f = x[i]; last = x[i]
        for j in range(p):
            k = K[a, j] * (1 - u) + K[a + 1, j] * u; old = b[j]; b[j] = last; last = old + k * f; f = f + k * old
        e[i] = f
    return e

@numba.njit(cache=True)
def _mouth(e, K, hop):
    n = len(e); p = K.shape[1]; b = np.zeros(p + 1); y = np.zeros(n)
    for i in range(n):
        t = i / hop; a = min(int(t), len(K) - 2); u = min(t - a, 1.0); f = e[i]
        for j in range(p - 1, -1, -1):
            k = K[a, j] * (1 - u) + K[a + 1, j] * u; f = f - k * b[j]; b[j + 1] = b[j] + k * f
        b[0] = f; y[i] = f
    return y

def mouth_of(x):
    """the mouth over time as reflections (always stable), one row every HOP samples"""
    W = 720; w = np.hanning(W); xp = np.concatenate([np.zeros(W // 2), x, np.zeros(W)]); K = []
    for i in range(0, len(x) + 2 * HOP, HOP):
        s = xp[i:i + W] * w if i + W <= len(xp) else np.zeros(W); r = np.fft.irfft(np.abs(np.fft.rfft(s, 2048)) ** 2)[:ORDER + 1]; r = r * np.exp(-.5 * (2 * np.pi * 45 / LO * np.arange(ORDER + 1)) ** 2); r[0] = r[0] * 1.00005 + 1e-9
        a = np.array([1.0]); er = r[0]; ks = []
        for m in range(1, ORDER + 1):
            k = -np.dot(a, r[m:0:-1][:m]) / er; ks.append(k); a = np.append(a, 0) + k * np.append(a, 0)[::-1]; er *= 1 - k * k
        K.append(ks)
    return np.clip(np.array(K), -.9995, .9995)

def beats(x, e):
    """every beat of the vocal cords: (where, how long, whether it is voice at all)"""
    f0, vo, _ = librosa.pyin(librosa.resample(x, orig_sr=LO, target_sr=LO // 2), fmin=45, fmax=420, sr=LO // 2, frame_length=1024, hop_length=64, resolution=.2); at = np.arange(len(f0)) * 128; ok = vo & np.isfinite(f0)
    n = len(x); f = np.interp(np.arange(n), at[ok], f0[ok]); v = np.interp(np.arange(n), at, ok.astype(float)) > .5
    base = S.sosfiltfilt(S.butter(2, 500, 'low', fs=LO, output='sos'), x); env = lambda a: np.convolve(np.abs(a), np.hanning(601) / 300, 'same'); el, ea = env(base), env(x); v |= (el > .35 * ea) & (ea > .06 * np.percentile(ea, 95))
    side = -1 if np.percentile(e, 99.7) < -np.percentile(e, .3) else 1; es = side * S.sosfiltfilt(S.butter(2, 2500, 'low', fs=LO, output='sos'), e); M, P, B = [], [], []; i = 0
    while i < n - 1:
        p = int(LO / f[i]) if v[i] else HOP
        if v[i]:
            fresh = not (M and B[-1]); w = p // 2 if fresh else p // 5; a, b = max(i - w, 0), min(i + w + 1, n); c = a + int(np.argmax(es[a:b])); i = c if not M or c > M[-1] + p // 3 else i
        M.append(i); P.append(p); B.append(bool(v[i])); i += p
    return np.array(M), np.array(P), np.array(B)

def voice(x, semis, throat=0.0, growl=0.0, seed=5):
    """x (44.1 kHz) `semis` lower or higher, the mouth's size by `throat` semitones, as long as before; growl: how much stronger every second beat is"""
    x = soxr.resample(x, SR, LO); pre = S.lfilter([1, -.95], [1], x); K = mouth_of(pre); e = _inverse(pre, K, HOP); M, P, B = beats(x, e); rng = np.random.default_rng(seed)
    r = 2 ** (throat / 12); stretch = 1 / r; down = 2 ** ((semis - throat) / 12)                # (worked out `stretch` times as long, then played faster or slower)
    n = int(len(x) * stretch) if False else int(len(x) * r); y = np.zeros(n + LO); w = np.zeros(n + LO); u = float(M[0]) * r; g = np.clip(.5 + .7 * kit.slow(rng, int(len(x) / LO * SR) + SR, 1.6), 0, 1); turn = 1
    while u / r < len(x) - 1:
        s = u / r; k = min(np.searchsorted(M, s), len(M) - 1); k = k - 1 if k and abs(M[k - 1] - s) < abs(M[k] - s) else k; p, m, is_v = P[k], M[k], B[k]
        a, b = max(m - p, 0), min(m + p, len(e)); h = np.hanning(2 * p + 1)[a - m + p:b - m + p]; o = int(round(u)) - (m - a)
        if is_v: turn = -turn; amp = 1 + turn * growl * g[int(s / LO * SR)]; step = p / down * (1 + rng.normal(0, .004) + turn * .03 * growl * g[int(s / LO * SR)])
        else: amp = 1; step = p
        if o >= 0: y[o:o + b - a] += e[a:b] * h * amp; w[o:o + b - a] += h if not is_v else 0
        u += step
    Kr = K if r == 1 else np.stack([np.interp(np.arange(0, n + 2 * HOP, HOP) / r / HOP, np.arange(len(K)), c) for c in K.T], 1)
    z = S.lfilter([1], [1, -.95], _mouth(y[:n], Kr, HOP)); z = S.sosfilt(S.butter(2, 35, 'high', fs=LO, output='sos'), z)
    z = soxr.resample(z, LO, SR); return kit.speed(np.append(z, np.zeros(8)), r) if r != 1 else z

def color(x, goal, share=SET['share'], most=(-13, 9)):
    """the average color brought `share` of the way to natural speech plus `goal` [(Hz, dB)]"""
    d = average(x, SR); want = np.interp(np.log2(HZ), [np.log2(a) for a, _ in goal], [b for _, b in goal]); g = np.clip((want - d) * share, *most); g = gaussian_filter1d(g, .7, mode='nearest')
    lows = 3 if d[0] < -10 else 0; g[:lows] = g[lows]                                                    # (a woman has nothing under her own pitch: don't pull up noise there)
    return kit.tilt(x, [(20, min(g[0], 2))] + list(zip(HZ, g)) + [(16000, g[-1])])

def tame(x, lo=4600, hi=10500, over=1.6, by=.6):
    """sharp s sounds held back while they last"""
    b = T.band(x, lo, hi); e = T.envelope(b, 8); ref = over * np.sqrt(np.mean(e[e > .1 * e.max()] ** 2)) * .75 + 1e-9; g = np.minimum(1, (ref / np.maximum(e, 1e-9))) ** by; return x - b * (1 - gaussian_filter1d(g, 40))

ANGEL = [(100, 0), (200, 2.0), (315, 2.0), (500, .5), (1000, -.5), (2000, -.5 + SET['aedge']), (3150, -1 + SET['aedge']), (5000, -1), (10000, 0)]
DEMON = [(100, 5.0), (160, 4.0), (250, 2.5), (500, .5), (1000, 0), (1600, SET['edge'] * .6), (2500, SET['edge']), (3150, SET['edge']), (5000, -.5), (10000, -2)]

def finish(x, wet, tail, extra=None):
    """the voice in the middle, its room round it, the same timing as the game's files have"""
    pre = int(F.LEAD_IN * SR); n = pre + len(x) + int(tail * SR); y = np.zeros((n, 2)); y[pre:pre + len(x)] += x[:, None]; y += T.fit2(np.concatenate([np.zeros((pre, 2)), wet]), n)
    if extra is not None: y += extra(n, pre)
    return F.loud(y * F.fades(n, .1, tail * .85)[:, None])

def angel(x):
    x = F.even(x); x = T.norm(tame(color(x, ANGEL))); x = np.tanh(x * 1.3) / 1.3
    up = T.band(voice(x, 12.0), 700, 6000); near = kit.room(x, 1.9, 13, 3800, .018, 61, 150); high = kit.room(up, 2.6, 17, 3500, .03, 62, 500)
    n = max(len(near), len(high)); wet = T.fit2(near, n) * T.db(SET['aroom']) + T.fit2(high, n) * T.db(SET['ahigh'])
    def choir(n, pre):
        T.rng = np.random.default_rng(7); pad = T.ah([293.66, 440.0, 587.33, 739.99], n); d = 1 - .4 * np.clip(T.fit(np.concatenate([np.zeros(pre), T.envelope(x, 120)]), n) / .12, 0, 1); return pad / np.sqrt(np.mean(pad ** 2)) * .12 * T.db(SET['choir']) * d[:, None]
    return finish(x, wet, 2.0, choir)

def demon(x):
    """x: already lowered"""
    x = F.even(x); x = T.norm(tame(color(x, DEMON))); x = np.tanh(x * 1.5) / 1.5
    wet = kit.room(x, 1.6, 15, 2000, .016, 63, 70) * T.db(SET['room']); return finish(x, wet, 1.3)

def deeper(x):
    """to D4.8's 66 Hz as voice_ship.py does it, but with the mouth ringing on, a growl in the cords, and a bigger chest under it all"""
    f = F.pitch(x); s = float(np.clip(12 * np.log2(V.DEEP / V.FROM) - V.SAME * 12 * np.log2(f / V.FROM), -10, -5.5)); x = F.even(x)
    top = voice(x, s, SET['throat'], SET['growl']); chest = voice(x, s, -3.0, SET['growl'] * 1.5); n = max(len(top), len(chest)); return T.norm(F.trim(T.fit(top, n) + SET['chest'] * T.band(T.fit(chest, n), 0, 700)))

AGAIN = {}                                                                    # B: card (or card and line) -> the take spoken again, filled in by voice_pick.py
if os.path.exists(HERE + '/again.json'): AGAIN = json.load(open(HERE + '/again.json'))
def take(p): return V.take(p) if not (isinstance(p, str) and p.startswith('again:')) else F.T.norm(F.trim(F.load(NEW + p[6:] + '.wav')))

def one(a):
    who, id, pick, lines, out = a; ready = lambda p: deeper(take(p)) if who == 'demon' else take(p); cut = V.CUT.get(id) if not str(pick).startswith('again:') else None
    parts = [ready(p) for p in pick] if isinstance(pick, list) else [F.trim(q) for q in np.split(ready(pick), [int(cut * SR)])] if cut else V.split(ready(pick), lines); starts, x = [], np.zeros(0)
    for p in parts: starts.append(round(len(x) / SR + F.LEAD_IN, 2)); x = np.concatenate([x, p, np.zeros(int(V.GAP * SR))])
    y = (angel if who == 'angel' else demon)(x[:-int(V.GAP * SR)]); sf.write(f'{out}/{id}.wav', y, SR, subtype='PCM_16'); os.makedirs(out + '/check', exist_ok=True); ends = starts[1:] + [len(y) / SR]
    for i, (s, e) in enumerate(zip(starts, ends)): sf.write(f'{out}/check/{id}-{i + 1}.wav', soxr.resample(y[int(max(s - .05, 0) * SR):int(e * SR)].mean(1), SR, 22050), 22050)
    return id, starts, round(len(y) / SR, 2)

if __name__ == '__main__':
    from concurrent.futures import ProcessPoolExecutor
    ver, who, out = sys.argv[1:4]; only = sys.argv[4:]; os.makedirs(out, exist_ok=True); L = V.words(); J = []
    for id, p in V.PICKS[who].items():
        if ver == 'B': p = [('again:' + AGAIN[f'{id}{k + 1}']) if f'{id}{k + 1}' in AGAIN else q for k, q in enumerate(p)] if isinstance(p, list) else 'again:' + AGAIN[id] if id in AGAIN else p
        if (not only or id in only) and (ver == 'A' or 'again:' in str(p)): J.append((who, id, p, L[id], out))
    old = json.load(open(V.OUT + '/lines.json')); at = {}
    with ProcessPoolExecutor(8) as ex:
        for id, s, whole in ex.map(one, J): at[id] = s; print('%-13s lines at %-26s (today %s) %.2f s' % (id, s, old.get(id), whole))
    json.dump(at, open(f'{out}/lines_{who}.json', 'w'), indent=1); open(out + '/check/words_%s.txt' % who, 'w').write(''.join(f'{id}-{i + 1}\t{t}\n' for id in at for i, t in enumerate(L[id])))
