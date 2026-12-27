"""Take a Number's loudspeaker and ticket machine: cuts the takes of office_voice_takes.py into their five lines and gives them a tired office loudspeaker's sound.
  office_voice.py cut <folder>                  every take -> <folder>/cut/<take>__<line>.wav, how many of its words a speech recognizer gets, how flat it is spoken
  office_voice.py make <folder> <take> <out>    that take's lines -> <out>/<line>.ogg, as assets/sfx has them
  office_voice.py buzz <out>                    ticket_buzz.ogg: a small motor pushes the ticket out, and it is torn off
Files only: nothing is played."""
import sys, os, glob, itertools, subprocess, numpy as np, soundfile as sf, soxr, imageio_ffmpeg
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import lab
from kit import *
from office_voice_lines import LINES
LOUD = -16.0                                                               # (LUFS of the loudest 0.2 s, over all of a line: a first guess)

def spoken(x):
    """[(start, end)] in seconds: where it speaks, pauses under 0.22 s bridged"""
    hop = SR // 100; e = np.sqrt(np.add.reduceat(x ** 2, np.arange(0, len(x), hop)) / hop); on = np.flatnonzero(e > .035 * np.percentile(e, 95)); out = []
    for i in on:
        if out and i - out[-1][1] <= 22: out[-1][1] = i + 1
        else: out.append([i, i + 1])
    return [(a / 100, b / 100) for a, b in out if b - a >= 6]

def parts(x):
    """the five lines: of its longest pauses, the four that leave pieces about as long as their words are"""
    s = spoken(x); gaps = sorted(range(len(s) - 1), key=lambda i: s[i][1] - s[i + 1][0])[:11]; n = np.array([len(t) for _, t in LINES], float); n /= n.sum(); best = None
    for c in itertools.combinations(sorted(gaps), len(LINES) - 1):
        a = [0] + [i + 1 for i in c]; b = list(c) + [len(s) - 1]; q = [(s[i][0], s[j][1]) for i, j in zip(a, b)]; d = np.array([v - u for u, v in q]); d /= d.sum()
        score = sum(min(s[i + 1][0] - s[i][1], 1.5) for i in c) - 9 * np.abs(d - n).sum()
        if best is None or score > best[0]: best = (score, q)
    return best[1] if best else []

def lines(p):
    x, sr = sf.read(p, dtype='float64'); x = norm(soxr.resample(x if x.ndim == 1 else x.mean(1), sr, SR), .9)
    return {name: cut(x, max(a - .06, 0), min(b + .12, len(x) / SR), .01, .06) for (name, _), (a, b) in zip(LINES, parts(x))}

def chime(rng):
    """two soft notes going down, the second a shade flat: nobody has tuned it since"""
    n = int(1.5 * SR); t = np.arange(n) / SR; y = np.zeros(n)
    for at, hz, g in ((0.0, 659.3, 1.0), (.42, 519.0, .9)):
        i = int(at * SR); q = t[:n - i]; w = np.minimum(q / .006, 1) * np.exp(-q / .38)
        y[i:] += g * w * (np.sin(TAU * hz * q) + .28 * np.sin(TAU * hz * 2.003 * q) * np.exp(-q / .12) + .10 * np.sin(TAU * hz * 3.99 * q) * np.exp(-q / .05))
    return y * .32

def speaker(y, seed):
    """out of a small box under the ceiling: no bass, few highs, a little overdriven, a hard room round it, and its hum while it is on"""
    rng = np.random.default_rng(seed); n = len(y) + int(.45 * SR); y = np.pad(y, (int(.05 * SR), 0)); y = np.pad(y, (0, n - len(y))) if n > len(y) else y[:n]; t = np.arange(len(y)) / SR
    v = bandpass(y, 260, 5200, 2); v = tilt(v, [(200, -2), (700, 0), (1600, 3), (3000, 4), (6000, 0), (12000, -8)]); v = warm(norm(v, .9), 1.7)
    v += .0035 * np.sin(TAU * 120 * t) + .0018 * np.sin(TAU * 240 * t) + .0022 * bandpass(rng.standard_normal(len(y)), 900, 5000)
    v = v + mono(room(v, .7, 9, 4200, .012, seed))[:len(v)] * .20
    return fades(v, .02, .25)

def mono(x): return x if x.ndim == 1 else x.mean(1)
def ogg(y, dst, want):
    y = y * lab.db(want - lab.loud(y[:, None], SR)); p = np.abs(y).max(); y = soft(y) if p > .9 else y; w = dst[:-4] + '.wav'; sf.write(w, y, SR, subtype='PCM_16')
    subprocess.run([imageio_ffmpeg.get_ffmpeg_exe(), '-y', '-loglevel', 'error', '-i', w, '-map_metadata', '-1', '-c:a', 'libvorbis', '-q:a', '5', dst], check=True); os.remove(w)
    print('%-26s %.2f s, peak %.2f, %d KB' % (os.path.basename(dst), len(y) / SR, np.abs(y).max(), os.path.getsize(dst) // 1024))

def buzz():
    rng = np.random.default_rng(6); n = int(.95 * SR); t = np.arange(n) / SR; y = np.zeros(n)
    m = int(.46 * SR); q = t[:m]; hz = 94 + 5 * np.sin(TAU * 2.2 * q) - 14 * np.exp(-q / .03); ph = TAU * np.cumsum(hz) / SR                      # the motor
    saw = sum(np.sin(ph * k + .3 * k) / k ** .9 for k in range(1, 26)); saw = bandpass(saw * (1 + .25 * slow(rng, m, 40)), 150, 5200, 2); w = np.minimum(q / .012, 1) * np.minimum((q[-1] - q) / .02, 1)
    y[:m] += norm(saw, .5) * w + .10 * w * bandpass(rng.standard_normal(m), 1500, 7000)
    i, r = int(.60 * SR), int(.13 * SR); u = np.arange(r) / r; tear = bandpass(rng.standard_normal(r), 1800, 12000) * (.4 + .6 * (rng.random(r // 60 + 1).repeat(60)[:r])) * np.minimum(u / .08, 1) * (1 - u) ** .6      # torn off
    y[i:i + r] += norm(tear, .42); return fades(y + mono(room(y, .5, 7, 5200, .006, 6))[:n] * .16, .002, .1)

if __name__ == '__main__':
    what = sys.argv[1]
    if what == 'buzz': ogg(buzz(), sys.argv[2] + '/ticket_buzz.ogg', -17.0)
    elif what == 'make':
        L = lines(f'{sys.argv[2]}/takes/{sys.argv[3]}.wav'); os.makedirs(sys.argv[4], exist_ok=True)
        for i, (name, _) in enumerate(LINES):
            y = norm(L[name], .8); bell = chime(None); lead = name in ('office_wait_important', 'office_form_one', 'office_no_exit')                 # (the board dings by itself before "six"; the intercom is only a click)
            y = np.concatenate([bell[:int(1.15 * SR)] * np.minimum((1.15 * SR - np.arange(int(1.15 * SR))) / 2000, 1), y]) if lead else y
            ogg(speaker(y, i + 1), f'{sys.argv[4]}/{name}.ogg', LOUD)
    else:
        d = sys.argv[2]; os.makedirs(d + '/cut', exist_ok=True); names = []; look = {}
        for p in sorted(glob.glob(d + '/takes/*.wav')):
            k = os.path.basename(p)[:-4]; L = lines(p)
            if len(L) < len(LINES): print(k, 'has too few pauses'); continue
            for name, y in L.items(): f = f'{d}/cut/{name}__{k}.wav'; sf.write(f, soxr.resample(norm(y, .8), SR, 22050), 22050); names.append(f)
            look[k] = ' '.join('%.1f' % (len(y) / SR) for y in L.values())
        open(d + '/words.txt', 'w').write('\n'.join(f'{a}\t{b}' for a, b in LINES) + '\n')
        out = subprocess.run([sys.executable, 'C:/devtools/voicegen/check/hear.py', d + '/words.txt'] + names, capture_output=True, text=True).stdout; got = {}
        for l in out.splitlines():
            if '__' in l: name, k = l.split()[0].split('__'); got.setdefault(k, {})[name] = l.split()[1]
        for k in look: print('%-14s' % k, 'words', ' '.join('%4s' % got.get(k, {}).get(n, '?') for n, _ in LINES), ' seconds', look[k])
