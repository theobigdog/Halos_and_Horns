"""The Tutorial's two voices, treated: a choir shimmer for the angel, a low growl for the demon, clear words on top.
Files only: nothing is played. Each side has two sentences in files of their own (44.1 kHz mono WAV).
   python voice_treatment.py <folder with angel1/2.wav and demon1/2.wav> <out folder>
It prints when the second sentence starts, for the card's `line_at`. (Dec 23: tried on placeholder voices.)
Needs numpy, and the ffmpeg that comes with imageio_ffmpeg."""
import subprocess, sys, wave, os
import numpy as np
import imageio_ffmpeg
FF = imageio_ffmpeg.get_ffmpeg_exe()
SR = 44100
rng = np.random.default_rng(7)

def load(p):
    with wave.open(p) as w:
        a = np.frombuffer(w.readframes(w.getnframes()), np.int16).astype(np.float64) / 32768
        return a.reshape(-1, w.getnchannels()).mean(axis=1)

def save(p, a):
    a = np.asarray(a)
    if a.ndim == 1: a = np.stack([a, a], 1)
    with wave.open(p, 'wb') as w:
        w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((np.clip(a, -1, 1) * 32767).astype(np.int16).tobytes())

def ff(a, filt):
    r = subprocess.run([FF, '-hide_banner', '-loglevel', 'error', '-f', 'f64le', '-ar', str(SR), '-ac', '1', '-i', '-', '-af', filt,
                        '-f', 'f64le', '-ac', '1', '-ar', str(SR), '-'], input=a.astype('<f8').tobytes(), capture_output=True)
    if r.stderr: print(r.stderr.decode()[:300])
    return np.frombuffer(r.stdout, '<f8').copy()

def pitch(a, semis, tempo=1.0, formant='preserved'):
    return ff(np.concatenate([a, np.zeros(SR // 4)]), f'rubberband=pitch={2 ** (semis / 12):.5f}:tempo={tempo}:formant={formant}:pitchq=quality')

def band(a, lo=0.0, hi=1e9, soft=0.25):
    """a smooth band-pass by FFT (soft: octaves of slope)"""
    n = len(a); f = np.fft.rfftfreq(n, 1 / SR) + 1e-6
    g = np.ones_like(f)
    if lo > 0: g *= 1 / (1 + (lo / f) ** (2 / soft / 2))
    if hi < 1e8: g *= 1 / (1 + (f / hi) ** (2 / soft / 2))
    return np.fft.irfft(np.fft.rfft(a) * g, n)

def fit(a, n): return a[:n] if len(a) >= n else np.concatenate([a, np.zeros(n - len(a))])
def delay(a, s): return np.concatenate([np.zeros(int(s * SR)), a])
def rms(a): return np.sqrt(np.mean(a[np.abs(a) > 0.01] ** 2)) if np.any(np.abs(a) > 0.01) else 1e-9
def norm(a, to=0.12): return a * to / rms(a)
def db(x): return 10 ** (x / 20)

def room(a, seconds, lo, hi, pre=0.02):
    n = int(seconds * 1.6 * SR); t = np.arange(n) / SR
    m = len(a) + n; res = []
    for _ in range(2):
        ir = band(rng.standard_normal(n) * 10 ** (-3 * t / seconds), lo, hi)
        ir *= np.clip(t / 0.012, 0, 1)
        ir /= np.sqrt(np.sum(ir ** 2))
        L = 1 << int(np.ceil(np.log2(m)))
        res.append(np.concatenate([np.zeros(int(pre * SR)), np.fft.irfft(np.fft.rfft(a, L) * np.fft.rfft(ir, L), L)[:m]]))
    return np.stack(res, 1)

def envelope(a, ms=30):
    k = int(SR * ms / 1000); k = np.hanning(k); k /= k.sum()
    return np.convolve(np.abs(a), k, 'same')

def peak(a, top=0.89): return a * top / np.max(np.abs(a))

def ah(freqs, n):
    """a soft choir "aah": a few voices a note, each with its own small vibrato and drift, through the vowel's formants"""
    t = np.arange(n) / SR; L = np.zeros(n); R = np.zeros(n)
    for f0 in freqs:
        for v in range(4):
            det = f0 * 2 ** (rng.uniform(-9, 9) / 1200)
            vib = 1 + 0.0035 * np.sin(2 * np.pi * rng.uniform(4.6, 5.8) * t + rng.uniform(0, 6)) * np.clip(t / 0.8, 0, 1)
            ph = 2 * np.pi * np.cumsum(det * vib) / SR + rng.uniform(0, 6)
            s = sum(np.sin(k * ph) / k ** 1.4 for k in range(1, 13) if det * k < 9000)
            pan = rng.uniform(0.2, 0.8); L += s * np.sqrt(1 - pan); R += s * np.sqrt(pan)
    def vowel(x):
        return band(x, 550, 950, 0.4) + 0.6 * band(x, 1000, 1500, 0.4) + 0.25 * band(x, 2500, 3400, 0.4) + 0.12 * x
    return np.stack([vowel(L), vowel(R)], 1)

def angel(a):
    a = norm(a)
    lead = pitch(a, 0.6)
    lead = lead + 0.5 * band(lead, 3200, 12000)                       # air and consonants forward
    n = len(lead) + int(2.6 * SR)
    L = fit(lead, n) * 1.0; R = L.copy()
    for cents, d, side, g in [(-13, .017, 0, -11), (12, .024, 1, -11), (-7, .033, 1, -14), (8, .029, 0, -14)]:
        v = fit(delay(pitch(a, 0.6 + cents / 100), d), n) * db(g)
        if side == 0: L += v; R += 0.35 * v
        else: R += v; L += 0.35 * v
    up = band(pitch(a, 12.6), 900, 9000)                               # the shimmer: an octave up, only in the room
    wet = room(fit(lead, n) * 0.55 + fit(up, n) * 0.9, 2.3, 500, 9000, 0.03)
    mix = np.stack([L, R], 1) + fit2(wet, n) * db(-13)
    pad = fit2(ah([293.66, 440.0, 587.33, 739.99], n), n)
    t = np.arange(n) / SR; total = n / SR
    env = np.clip(t / 0.9, 0, 1) * np.clip((total - t) / 1.9, 0, 1)
    duck = 1 - 0.45 * np.clip(fit(envelope(lead, 120), n) / 0.12, 0, 1)   # it steps back under the words
    pad = pad / np.sqrt(np.mean(pad ** 2)) * 0.12 * db(-21) * (env * duck)[:, None]
    return peak(mix + pad)

def fit2(a, n): return a[:n] if len(a) >= n else np.concatenate([a, np.zeros((n - len(a), 2))])

D = dict(low=-6.0, form='preserved', lead=1.0, grow=0.55, deep=0.5, clear=1.5, wet=-21, drive=1.4)

def demon(a, **k):
    k = {**D, **k}
    a = norm(a)
    body = pitch(a, k['low'], 0.97, k['form'])                          # lower, the words' own shape kept
    big = band(pitch(a, k['low'] - 1.5, 0.97, 'shifted'), 0, 1400)      # a bigger throat, only underneath
    deep = band(pitch(a, k['low'] - 7.5, 0.97, 'shifted'), 0, 420)
    n = max(len(body), len(deep), len(big)); body, deep, big = fit(body, n), fit(deep, n), fit(big, n)
    clear = band(body, 1700, 9500)                                      # the consonants forward, so every word stays clear
    wob = np.convolve(rng.standard_normal(n), np.hanning(4410) / 2205, 'same')
    ph = np.cumsum(31 + 9 * wob / (np.std(wob) + 1e-9) * 0.5) / SR      # the growl: a rough flutter around 31 Hz
    flut = (0.5 + 0.5 * np.sin(2 * np.pi * ph)) ** 1.6
    growl = band(np.tanh(big * (0.25 + 1.1 * flut) * 5) * 0.16, 60, 1100)
    dry = body * k['lead'] + growl * k['grow'] + big * 0.35 + deep * k['deep'] + clear * k['clear']
    env = np.clip(envelope(body, 90) / 0.12, 0, 1.2)
    rumble = band(rng.standard_normal(n), 32, 85); rumble *= env * 0.04 / np.std(rumble)
    dry = np.tanh((dry + rumble) * k['drive']) / k['drive']
    m = n + int(1.7 * SR)
    wet = room(fit(dry, m), 1.5, 90, 2600, 0.012)
    return peak(np.stack([fit(dry, m)] * 2, 1) + fit2(wet, m) * db(k['wet']))

if __name__ == '__main__':
    src, out = sys.argv[1], sys.argv[2]
    os.makedirs(out, exist_ok=True)
    for who, make, gap in [('angel', angel, 0.42), ('demon', demon, 0.5)]:
        one, two = load(f'{src}/{who}1.wav'), load(f'{src}/{who}2.wav')
        trim = lambda a: a[max(np.argmax(np.abs(a) > 0.01) - 800, 0): len(a) - np.argmax(np.abs(a[::-1]) > 0.01) + 1500]
        one, two = trim(one), trim(two)
        dry = np.concatenate([one, np.zeros(int(gap * SR)), two])
        save(f'{out}/{who}_dry.wav', peak(norm(dry)))
        save(f'{out}/{who}.wav', make(dry))
        at2 = (len(one) / SR + gap) / (0.97 if who == 'demon' else 1.0)
        print(who, 'speech %.2f s, second sentence at %.2f, file %.2f s' % (len(dry) / SR, at2, len(load(f'{out}/{who}.wav')) / SR))
