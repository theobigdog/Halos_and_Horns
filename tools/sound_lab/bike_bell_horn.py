"""The bicycle's bell and the tricycle's horn (sports_props.gd), Dec 26. The bell: a thumb lever that spins two loose clappers round inside
a steel dome, a fast uneven rattle of strikes, quicker as the thumb pushes, slower as the spring lets go. The horn: a brass reed in a
small trumpet, blown by a rubber bulb, and the breath the bulb takes back. Its own dice: making them again gives the same files.
    python bike_bell_horn.py <folder for the wavs>"""
import os, sys, subprocess
import numpy as np, soundfile as sf, imageio_ffmpeg
from scipy import signal as S
SR = 44100
REPO = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..'))
DOME = [(1985, 0.62, 0.55), (4630, 1.0, 0.30), (7480, 0.42, 0.13), (10350, 0.16, 0.06), (3120, 0.16, 0.10)]   # Hz, level, seconds to 1/e


def band(y, lo, hi, n=2):
    return S.sosfilt(S.butter(n, [lo, hi], 'band', fs=SR, output='sos'), y)


def strike(rng, n, hard, side):
    t = np.arange(n) / SR
    y = np.zeros(n)
    for i, (hz, a, long) in enumerate(DOME):
        w = a * hard ** (0.6 + hz / 5000.0) * (1 + 0.35 * side * np.cos(i * 2.1))   # (the two clappers meet it at different places)
        for off, share in ((-0.0016, 0.55), (0.0016, 0.45)):
            y += w * share * np.sin(2 * np.pi * hz * (1 + off) * t + rng.uniform(0, 1.2)) * np.exp(-t / (long * rng.uniform(0.85, 1.1)))
    y *= 1 - np.exp(-t / 0.00035)
    return y + 0.35 * hard * band(rng.standard_normal(n) * np.exp(-t / 0.0014), 2200, 9000)


def bell():
    rng = np.random.default_rng(12261)
    out = np.zeros(int(1.9 * SR))
    at, side = 0.012, 1
    hits = []
    while at < 0.40:   # the push, then the spring's way back
        u = at / 0.40
        rate = 22 + 17 * np.sin(np.pi * min(u * 1.25, 1.0)) if u < 0.8 else 17
        hits.append((at, (0.55 + 0.45 * np.sin(np.pi * min(u * 1.15 + 0.12, 1))) * rng.uniform(0.7, 1.0), side))
        at += (1 / rate) * rng.uniform(0.86, 1.15)
        side = -side
    for at, hard, side in hits:
        i = int(at * SR)
        out[i:] *= 1 - 0.13 * hard   # (a clapper that touches the dome also stills it a little)
        out[i:] += hard * strike(rng, len(out) - i, hard, side)
    n = int(0.44 * SR)   # the gears under it
    t = np.arange(n) / SR
    teeth = np.zeros(n)
    k = 0.004
    while k < 0.42:
        i = int(k * SR)
        m = min(300, n - i)
        teeth[i:i + m] += rng.uniform(0.4, 1.0) * rng.standard_normal(m) * np.exp(-np.arange(m) / 45.0)
        k += rng.uniform(0.0075, 0.012)
    out[:n] += 0.34 * band(teeth, 900, 4200) * np.sin(np.pi * np.clip(t / 0.44, 0, 1)) ** 0.5
    out = S.sosfilt(S.butter(1, 7800, 'low', fs=SR, output='sos'), out)
    return S.sosfilt(S.butter(2, 500, 'high', fs=SR, output='sos'), out), 0.3


def horn():
    rng = np.random.default_rng(12262)
    n = int(0.62 * SR)
    t = np.arange(n) / SR
    blow = np.clip(t / 0.022, 0, 1) ** 1.3 * (1 - np.clip((t - 0.235) / 0.075, 0, 1)) ** 1.4   # the squeeze
    blow *= 1 - 0.2 * np.clip(t / 0.25, 0, 1)
    slow = S.sosfilt(S.butter(1, 30, 'low', fs=SR, output='sos'), rng.standard_normal(n)) * 9
    hz = 318 * (1 - 0.2 * np.exp(-t / 0.013) + 0.045 * blow - 0.12 * np.clip((t - 0.22) / 0.08, 0, 1)) * (1 + 0.006 * slow)
    ph = np.cumsum(hz) / SR
    frac = ph % 1.0
    # the reed: open a while, then slapped shut on its brass, a little different each time
    beat = 1 + 0.12 * np.interp(np.arange(n), np.arange(0, n, 140), rng.standard_normal(len(np.arange(0, n, 140))))
    open_ = 0.42 + 0.1 * (1 - blow)
    pulse = np.clip(np.sin(np.pi * np.clip(frac / open_, 0, 1)), 0, 1) ** 1.6 * beat
    pulse = np.diff(pulse, prepend=0) * 9 + 0.5 * (pulse - pulse.mean())
    src = (pulse + 0.22 * rng.standard_normal(n) * (frac < open_)) * blow
    out = 0.12 * src
    for f, q, a in ((640, 4.5, 1.0), (1180, 6, 0.95), (1930, 7, 0.7), (2850, 7, 0.5), (4100, 6, 0.22)):   # the little trumpet's own notes
        b, c = S.iirpeak(f, q, fs=SR)
        out += a * S.lfilter(b, c, src)
    out = np.tanh(out * 1.6) / 1.6
    back = np.clip((t - 0.30) / 0.03, 0, 1) * np.exp(-np.clip(t - 0.33, 0, None) / 0.075)   # the bulb fills again
    air = band(rng.standard_normal(n), 700, 3000) * 0.10 + 0.02 * np.sin(2 * np.pi * np.cumsum(410 + 60 * t) / SR) * (1 + slow * 0.2)
    out += air * back * np.abs(out).max() * 1.6
    out[:int(0.012 * SR)] += 0.05 * band(rng.standard_normal(int(0.012 * SR)), 300, 1500)   # (a palm on rubber)
    out = S.sosfilt(S.butter(2, 260, 'high', fs=SR, output='sos'), out)
    return S.sosfilt(S.butter(1, 6500, 'low', fs=SR, output='sos'), out), 0.06


def room(rng, y, much):   # (a street, not a studio: a few early echoes off the walls)
    out = y.copy()
    for ms, a in ((11.3, 0.10), (19.7, 0.07), (31.1, 0.05), (46.9, 0.03)):
        i = int(ms * SR / 1000)
        out[i:] += much * a * S.sosfilt(S.butter(1, 3500, 'low', fs=SR, output='sos'), y)[:-i]
    return out


for name, make in (('bicycle_bell', bell), ('bulb_horn', horn)):
    y, fade = make()
    y = room(None, y, 1.0)
    m = int(fade * SR)
    y[-m:] *= np.linspace(1, 0, m) ** 2
    y *= 0.72 / np.abs(y).max()
    wav = os.path.join(sys.argv[1], name + '.wav')
    sf.write(wav, y, SR, subtype='PCM_16')
    ogg = REPO + '/assets/sfx/%s.ogg' % name
    subprocess.run([imageio_ffmpeg.get_ffmpeg_exe(), '-y', '-loglevel', 'error', '-i', wav, '-map_metadata', '-1', '-c:a', 'libvorbis', '-q:a', '6', ogg], check=True)
    env = [np.sqrt(np.mean(y[i:i + SR // 20] ** 2)) for i in range(0, len(y) - SR // 20, SR // 20)]
    sp = np.abs(np.fft.rfft(y)) ** 2
    f = np.fft.rfftfreq(len(y), 1 / SR)
    print(name, '%.2f s, %d bytes, middle of its spectrum %.0f Hz; loudness every 0.05 s (dB): %s' % (len(y) / SR, os.path.getsize(ogg), (sp * f).sum() / sp.sum(), ' '.join('%.0f' % (20 * np.log10(e + 1e-9)) for e in env)))
