"""The chosen voices, finished for the game: A4 with its choir and room, D4 lowered and growling. (After voice_treatment.py and voice_sheet.py,
which made what Ted chose from.) Files only: nothing is played.
What is different from the tries, because the first words of A4 sounded drier than the rest:
  * the room and the choir are already sounding when the first word comes (some of the same voice goes into the room beforehand, unheard);
  * one gain for the whole recording, not a loudness step that turns the first seconds up;
  * a phrase far louder or softer than the others is moved part of the way to them."""
import subprocess, sys, os, json
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import voice_treatment as T
SR = T.SR
LEAD_IN = 0.30                       # the room opens this long before the first word
LOUD = -17.0                         # LUFS of every finished recording

def load(p):
    raw = subprocess.run([T.FF, '-loglevel', 'error', '-i', p, '-ar', str(SR), '-ac', '1', '-f', 'f64le', '-'], capture_output=True).stdout
    return np.frombuffer(raw, '<f8').copy()

def phrases(x, quiet=0.10, floor=0.03):
    """[(start, end)] in samples: where it speaks, split at every pause longer than `quiet` seconds"""
    hop = SR // 200
    e = np.sqrt(np.add.reduceat(x ** 2, np.arange(0, len(x), hop)) / hop)
    on = e > floor * np.percentile(e, 95)
    out, k, last = [], None, 0
    for i, v in enumerate(np.append(on, [False] * int(quiet * 200 + 2))):
        if v:
            if k is None: k = i
            last = i
        elif k is not None and i - last > quiet * 200:
            out.append((k * hop, min((last + 1) * hop, len(x)))); k = None
    return [p for p in out if p[1] - p[0] > 0.05 * SR]

def even(x, share=0.5, most=5.0):
    """phrases of very different loudness brought closer to each other"""
    ps = phrases(x)
    if len(ps) < 2: return x
    lv = np.array([20 * np.log10(T.rms(x[a:b]) + 1e-9) for a, b in ps]); w = np.array([b - a for a, b in ps], float)
    mid = np.sum(lv * w) / w.sum()
    g = np.clip((mid - lv) * share, -most, most)
    t = [0]; v = [g[0]]
    for (a, b), q in zip(ps, g): t += [a, b]; v += [q, q]
    curve = np.interp(np.arange(len(x)), t + [len(x)], v + [g[-1]])
    return x * 10 ** (curve / 20)

def trim(x, before=0.02, after=0.06):
    ps = phrases(x)
    a, b = max(ps[0][0] - int(before * SR), 0), min(ps[-1][1] + int(after * SR), len(x))
    y = x[a:b].copy(); k = int(0.008 * SR)
    y[:k] *= np.linspace(0, 1, k); y[-k:] *= np.linspace(1, 0, k)
    return y

def primed(x, seconds=3.0):
    """the line with some of itself in front: (the whole, where the line starts)"""
    pre = x if len(x) <= seconds * SR else x[-int(seconds * SR):]
    pre = np.concatenate([pre, np.zeros(int(0.12 * SR))])
    return np.concatenate([pre, x]), len(pre)

def loud(y, to=LOUD):
    """one gain for all of it; only the very tops are rounded off"""
    p = subprocess.run([T.FF, '-hide_banner', '-nostats', '-f', 'f64le', '-ar', str(SR), '-ac', '2', '-i', '-', '-af', 'ebur128=framelog=quiet', '-f', 'null', '-'],
                       input=np.asarray(y).astype('<f8').tobytes(), capture_output=True).stderr.decode()
    now = float([l for l in p.splitlines() if l.strip().startswith('I:')][-1].split()[1])
    y = y * T.db(to - now); top = 0.80
    a = np.abs(y); hot = a > top
    y[hot] = np.sign(y[hot]) * (top + (0.89 - top) * np.tanh((a[hot] - top) / (0.89 - top)))
    return y

def ride(s, top, to, most=8.0):
    """a layer's level led along with the voice, so that it is `to` dB against it in every phrase"""
    db = lambda a: 10 * np.log10(np.mean(a ** 2) + 1e-12)
    m = s if s.ndim == 1 else s.mean(1)
    t, v = [], []
    for a, b in phrases(top):
        g = np.clip(to - (db(m[a:b]) - db(top[a:b])), -most, most); t += [a, b]; v += [g, g]
    g = 10 ** (np.interp(np.arange(len(top)), t, v) / 20)
    return s * (g if s.ndim == 1 else g[:, None])

def angel(x, parts=None, under=-14, room=-31, choir=-35):
    """A4's sound (voice_sheet.py's: the voice on top, angel() 13 dB under it), the same from the first word on"""
    x = T.norm(even(trim(x))); a, at = primed(x)
    P = lambda s: T.pitch(a, s)
    lead = P(0.6); lead = lead + 0.5 * T.band(lead, 3200, 12000)
    n = len(a) + int(2.6 * SR); cut = at - int(LEAD_IN * SR)
    L = T.fit(lead, n).copy(); R = L.copy()
    for cents, d, side, g in [(-13, .017, 0, -11), (12, .024, 1, -11), (-7, .033, 1, -14), (8, .029, 0, -14)]:
        v = T.fit(T.delay(P(0.6 + cents / 100), d), n) * T.db(g)
        if side == 0: L += v; R += 0.35 * v
        else: R += v; L += 0.35 * v
    voice = np.stack([L, R], 1); voice[:at - int(0.01 * SR)] = 0             # (what went in beforehand is heard only as the room)
    up = T.band(P(12.6), 900, 9000)
    wet = T.fit2(T.room(T.fit(lead, n) * 0.55 + T.fit(up, n) * 0.9, 2.3, 500, 9000, 0.03), n) * T.db(-13)
    pad = T.fit2(T.ah([293.66, 440.0, 587.33, 739.99], n), n)
    duck = 1 - 0.45 * np.clip(T.fit(T.envelope(lead, 120), n) / 0.12, 0, 1)
    pad = pad / np.sqrt(np.mean(pad ** 2)) * 0.12 * T.db(-21) * duck[:, None]
    k = 0.12 * T.db(under) / T.rms((voice + wet + pad)[at:].mean(1))
    top = np.zeros((n, 2)); top[at:at + len(x)] = x[:, None]
    wet = ride(wet * k, top[:, 0], room) / k; pad = ride(pad * k, top[:, 0], choir) / k
    y = (top + (voice + wet + pad) * k)[cut:]
    if parts is not None: parts.update(top=top[cut:, 0], voice=voice[cut:].mean(1) * k, room=wet[cut:].mean(1) * k, choir=pad[cut:].mean(1) * k)
    y = y[:int((LEAD_IN + 2.0) * SR) + len(x)]
    return loud(y * fades(len(y), 0.22, 1.7)[:, None])

def fades(n, i, o):
    t = np.arange(n) / SR
    return np.clip(t / i, 0, 1) ** 1.5 * np.clip((n / SR - t) / o, 0, 1) ** 1.2

def lower(x, semis, throat=0.35):
    """Down by `semis`, as long as before. Each single beat of the vocal cords is moved apart from the next (PSOLA), which keeps the words
    far clearer in a voice this deep than a phase vocoder does. The throat (how big the body sounds) goes down by a share of it."""
    import librosa
    q = semis * throat; r = 2 ** (q / 12)
    if q:                                                               # (played slower: throat, pitch and time together...)
        t = np.arange(int(len(x) / r)) * r; x = np.interp(t, np.arange(len(x)), x)
    down = 2 ** ((semis - q) / 12); H = 128; W = 2048
    lo = librosa.resample(x, orig_sr=SR, target_sr=SR // 4)
    f0, voiced, _ = librosa.pyin(lo, fmin=40, fmax=300, sr=SR // 4, frame_length=W // 2, hop_length=H // 2, resolution=0.2)
    at = np.arange(len(f0)) * (H // 2) * 4
    ok = voiced & np.isfinite(f0)
    f = np.interp(np.arange(len(x)), at[ok], f0[ok]); v = np.interp(np.arange(len(x)), at, ok.astype(float)) > 0.5
    base = T.band(x, 0, 500)
    # (a growl is too uneven for the pitch finder, but it has to go down as well: whatever is strong down low counts as voice)
    el, ea = T.envelope(base, 25), T.envelope(x, 25)
    v |= (el > 0.35 * ea) & (ea > 0.06 * np.percentile(ea, 95))
    marks, per = [], []; i = 0                 # one mark per beat, on its strongest swing
    side = 1 if np.percentile(base, 99.5) > -np.percentile(base, 0.5) else -1
    while i < len(x) - 1:
        P = int(SR / f[i]) if v[i] else SR // 200
        if v[i] and marks and v[max(i - P, 0)]:
            a, b = max(i - P // 5, 0), min(i + P // 5 + 1, len(x)); i = a + int(np.argmax(side * base[a:b]))
        marks.append(i); per.append(P); i += P
    marks, per = np.array(marks), np.array(per)
    y = np.zeros(len(x) + SR); w = np.zeros(len(x) + SR); u = float(marks[0])     # ...the pitch the rest of the way, and the time back
    stretch = r                                                          # (a sample of x lasts `stretch` samples of the result)
    while u / stretch < len(x) - 1:
        k = min(np.searchsorted(marks, u / stretch), len(marks) - 1)
        if k and abs(marks[k - 1] - u / stretch) < abs(marks[k] - u / stretch): k -= 1
        P, m = per[k], marks[k]; is_v = v[m]
        a, b = max(m - P, 0), min(m + P, len(x)); h = np.hanning(2 * P + 1)[a - m + P:b - m + P]
        o = int(u) - (m - a)
        if o >= 0: y[o:o + b - a] += x[a:b] * h; w[o:o + b - a] += h if not is_v else 0
        u += P / down if is_v else P
    return y[:int(len(x) * stretch)]

def pitch(x):
    """how high somebody speaks: the middle of it, in Hz"""
    import librosa
    f0, v, _ = librosa.pyin(librosa.resample(x, orig_sr=SR, target_sr=SR // 4), fmin=32, fmax=300, sr=SR // 4, frame_length=2048, hop_length=256, resolution=0.2)
    return float(np.median(f0[v]))

def demon(x, semis=0.0, throat=0.35, clear=0.0, under=-16, grow=0.3, deep=0.3, parts=None):
    """D4's sound (voice_treatment.demon() 16 dB under the voice), the voice lowered by `semis`; `clear`: consonants forward (dB).
    In the tries the growl ran 3 % slower than the voice and fell behind it, a third of a second by the end; here they go together."""
    x = even(trim(x))
    if semis: x = trim(lower(x, semis, throat))
    x = T.norm(x)
    if clear: x = T.norm(x + T.band(x, 1800, 9000) * (T.db(clear) - 1))
    a, at = primed(x); m = len(a)
    body = a
    big = T.fit(T.band(T.pitch(a, -1.5, 1.0, 'shifted'), 0, 1400), m)
    low = T.fit(T.band(T.pitch(a, -7.5, 1.0, 'shifted'), 0, 420), m)
    crisp = T.band(body, 1700, 9500)
    rng = np.random.default_rng(7)
    wob = np.convolve(rng.standard_normal(m), np.hanning(4410) / 2205, 'same')
    ph = np.cumsum(31 + 9 * wob / (np.std(wob) + 1e-9) * 0.5) / SR
    flut = (0.5 + 0.5 * np.sin(2 * np.pi * ph)) ** 1.6
    growl = T.band(np.tanh(big * (0.25 + 1.1 * flut) * 5) * 0.16, 60, 1100)
    dry = body + growl * grow + big * 0.35 + low * deep + crisp * 1.9
    env = np.clip(T.envelope(body, 90) / 0.12, 0, 1.2)
    rumble = T.band(rng.standard_normal(m), 32, 85); rumble *= env * 0.04 / np.std(rumble)
    dry = np.tanh((dry + rumble) * 1.1) / 1.1
    n = m + int(1.7 * SR); cut = at - int(LEAD_IN * SR)
    wet = T.fit2(T.room(T.fit(dry, n), 1.5, 90, 2600, 0.012), n) * T.db(-21)
    voice = T.fit(dry, n); voice[:at - int(0.01 * SR)] = 0
    k = 0.12 * T.db(under) / T.rms((voice + wet[:, 0])[at:])
    top = np.zeros(n); top[at:at + len(x)] = x
    y = (np.stack([top + voice * k] * 2, 1) + wet * k)[cut:]
    if parts is not None: parts.update(top=top[cut:], voice=voice[cut:] * k, room=wet[cut:].mean(1) * k)
    y = y[:int((LEAD_IN + 1.3) * SR) + len(x)]
    return loud(y * fades(len(y), 0.22, 1.1)[:, None])

def write(y, name):
    """<name>.mp3 to hear on a page, <name>.wav (mono, 22 kHz) for the word check"""
    T.save(name + '_full.wav', y)
    for ext, opt in (('mp3', ['-b:a', '128k']), ('wav', ['-ac', '1', '-ar', '22050'])):
        subprocess.run([T.FF, '-y', '-loglevel', 'error', '-i', name + '_full.wav', *opt, f'{name}.{ext}'], check=True)
    os.remove(name + '_full.wav')
