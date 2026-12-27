"""Take a Number's loudspeaker and ticket machine: cuts the takes of office_voice_takes.py into their five lines and gives them a tired office loudspeaker's sound.
  office_voice.py cut <folder>                  every take -> <folder>/cut/<take>__<line>.wav, how many of its words a speech recognizer gets, how flat it is spoken
  office_voice.py make <folder> <take> <out>    that take's lines -> <out>/<line>.ogg, as assets/sfx has them
  office_voice.py buzz <out> <printer|pins|crank>   ticket_buzz.ogg: a ticket comes out and is torn off, three ways
Files only: nothing is played."""
import sys, os, glob, subprocess, numpy as np, soundfile as sf, soxr, imageio_ffmpeg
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

PHRASES = [(3, 3), (8, 4), (5,), (5, 5), (8, 6)]                          # (syllables of what is said in one breath, line by line: "Now serving." "Number six.")
def parts(x):
    """the five lines: its stretches of speech laid over the phrases in order, each as long as its syllables need (a phrase may be broken by a pause, two of a line may run together, both cost a little)"""
    s = spoken(x); talk = [b - a for a, b in s]; F = [(n, k) for k, l in enumerate(PHRASES) for n in l]; per = sum(talk) / sum(n for n, _ in F); best = {(0, 0): (0.0, [])}
    for f in range(len(F)):
        for i in range(len(s)):
            if (f, i) not in best: continue
            c, way = best[f, i]
            for df, di in [(1, d) for d in range(1, 5)] + [(2, 1)]:
                if f + df > len(F) or i + di > len(s) or F[f][1] != F[f + df - 1][1]: continue
                q = c + abs(np.log(sum(talk[i:i + di]) / (per * sum(n for n, _ in F[f:f + df])))) + .3 * (df + di - 2) + .4 * sum(max(s[k + 1][0] - s[k][1] - .3, 0) for k in range(i, i + di - 1)); k = (f + df, i + di)
                if k not in best or q < best[k][0]: best[k] = (q, way + [(F[f][1], i, i + di - 1)])
    if (len(F), len(s)) not in best: return []
    way = best[len(F), len(s)][1]; return [(s[min(a for l, a, _ in way if l == k)][0], s[max(b for l, _, b in way if l == k)][1]) for k in range(len(PHRASES))]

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

# The ticket machine. The first one was a motor's hum at 94 Hz with a wobble: "someone blowing a raspberry on someone else's belly" (Ted, Dec 26). Lips flutter at 20 to 150 Hz, so nothing here has a tone or a beat down there.
def tear(rng, sec=.17):
    """paper torn along a toothed edge: its teeth give way one after the other, faster and brighter to the end"""
    n = int(sec * SR); u = np.arange(n) / n; y = bandpass(rng.standard_normal(n), 2200, 13000) * .22 * np.sin(np.pi * u ** .7) ** .6
    return norm(y + grains(rng, sec, 46, lambda r: sec * .93 * r ** .7, lambda r: .004 + .007 * r, lambda r: 2600 + 5200 * r, lambda r: .35 + .65 * r), .5)

def put(y, x, at, g=1.0): i = int(at * SR); m = min(len(x), len(y) - i); y[i:i + m] += g * x[:m]
def click(rng, hz, sec=.05): return norm(modes(sec, [(hz, 1, .006), (hz * 1.71, .7, .004), (hz * 2.63, .5, .003)], rng) + .5 * env(int(sec * SR), .0004, .003) * highpass(rng.standard_normal(int(sec * SR)), 1800), 1)

def printer(rng):
    """a little receipt printer: three lines printed, zip, zip, zip, then it feeds the paper out, and it is torn off"""
    y = np.zeros(int(1.05 * SR)); put(y, click(rng, 1500), 0, .22); at = .05
    for sec, hz in ((.07, 655), (.07, 655), (.07, 655), (.22, 790)):
        n = int(sec * SR); t = np.arange(n) / SR; f = hz * (1 - .38 * np.exp(-t / .012)) * (1 + .02 * slow(rng, n, 60)); ph = np.cumsum(f) / SR; hit = np.zeros(n)          # (its motor runs up at every start; steps, not a tone)
        k = np.flatnonzero(np.diff(np.floor(ph), prepend=0) > 0); hit[k] = .6 + .4 * rng.random(len(k)); q = bandpass(hit, 1300, 6500, 2); w = np.minimum(t / .003, 1) * np.minimum((t[-1] - t) / .008, 1)
        put(y, w * (norm(q, .42) + .17 * bandpass(rng.standard_normal(n), 3000, 11000)), at); at += sec + .035
    put(y, tear(rng), at + .06, .85); return y

def pins(rng):
    """a dot matrix printer: two passes of its head, letters and gaps, then torn off"""
    y = np.zeros(int(1.25 * SR)); at = .02
    for hz, sec in ((1240, .27), (1390, .27)):
        n = int(sec * SR); hit = np.zeros(n); hit[(np.arange(int(sec * hz)) * SR / hz).astype(int)] = 1; hit *= np.repeat(rng.choice([.25, .7, 1.0], n // int(.03 * SR) + 1), int(.03 * SR))[:n]
        q = bandpass(hit, 1100, 7500, 2); t = np.arange(n) / SR; put(y, norm(q, .5) * np.minimum(t / .005, 1) * np.minimum((t[-1] - t) / .008, 1) + .05 * bandpass(rng.standard_normal(n), 2500, 9000), at); put(y, click(rng, 900), at + sec + .005, .3); at += sec + .07
    put(y, tear(rng), at + .06, .8); return y

def crank(rng):
    """no motor at all: the button goes down, a ratchet turns, the ticket slides out and is torn off, and a tiny bell says so"""
    y = np.zeros(int(1.5 * SR)); put(y, click(rng, 620, .08), 0, .6); at = .11
    for k in range(6): put(y, click(rng, 1650 + 60 * k), at, .38 + .03 * k); at += .062 - .004 * k
    n = int(.24 * SR); u = np.arange(n) / n; put(y, bandpass(rng.standard_normal(n), 2600, 10000) * np.sin(np.pi * u) ** 1.2 * .10, .14)
    put(y, click(rng, 760, .08), at + .01, .5); put(y, tear(rng), at + .13, .8); put(y, modes(.7, [(2637, 1, .16), (5290, .35, .07), (7920, .15, .04)], rng), at + .36, .16); return y

BUZZ = {'printer': printer, 'pins': pins, 'crank': crank}
def buzz(which):
    y = highpass(BUZZ[which](np.random.default_rng(6)), 420, 3); return fades(y + mono(room(y, .5, 7, 6500, .006, 6))[:len(y)] * .16, .001, .08)

if __name__ == '__main__':
    what = sys.argv[1]
    if what == 'buzz': ogg(buzz(sys.argv[3]), sys.argv[2] + '/ticket_buzz.ogg', -17.0)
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
