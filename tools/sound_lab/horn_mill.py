"""The Horn Mill, one stroke of it (scripts/horn_mill_works.gd plays it from the moment the stroke begins, so its times are that script's TURNS, FALL,
SWAP, RISE and LONG): something lets go; the table goes round, nine teeth, each with a clank of its own, and locks; the bell comes down its pole and
strikes; the furnace roars while it rests; then it hoists itself up again in a cloud of steam, creaking, and bumps home; the iron ticks as it cools.
All of it cut from recordings, CC0 and CC BY, on freesound.org (who made them: assets/sfx/README.txt and CREDITS.md), with boom.ogg's bass drum
for the floor under it; nothing is reckoned here.
Files only: nothing here plays anything. Its own dice, so making it again gives the same file. Writes assets/sfx/horn_mill.ogg and a wav to look at.
    python horn_mill.py <folder(s) with the recordings, <sound id>.ogg, split by ;> <folder for the wav>"""
import os, sys, subprocess
import numpy as np, soundfile as sf, imageio_ffmpeg
from scipy import signal as S
SR = 44100
REPO = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..'))
TURNS, FALL, SWAP, RISE, LONG, TEETH = (0.1, 1.5), (1.55, 2.35), 2.6, (3.05, 4.65), 6.0, 9      # s: as in the script
N = int(LONG * SR)
T = np.arange(N) / SR
# where the rickety iron door is hit in 438455 (s): no two teeth sound the same
HITS = [2.04, 3.57, 5.86, 7.50, 9.86, 12.16, 13.80, 16.58, 18.20, 20.49, 22.12]


def smooth(a, b, t):
    u = np.clip((t - a) / (b - a), 0, 1)
    return u * u * (3 - 2 * u)


def sos(x, kind, hz, order=2):
    return S.sosfilt(S.butter(order, hz, kind, fs=SR, output='sos'), x)


class Room:
    def __init__(self, folders):
        self.folders, self.had, self.out = folders, {}, np.zeros(N)

    def take(self, id, a, b, semis=0.0, hp=0, lp=0):
        """From a to b of a recording, higher (and shorter) by semis; as loud as it is there."""
        if id not in self.had:
            path = next(p for p in (os.path.join(f, '%s.ogg' % id) for f in self.folders + [REPO + '/assets/sfx']) if os.path.exists(p))
            x, sr = sf.read(path)
            x = x.mean(1) if x.ndim > 1 else x
            self.had[id] = S.resample_poly(x, SR // 100, sr // 100) if sr != SR else x
        x = self.had[id][max(int(a * SR), 0):int(b * SR)]
        if semis:
            to = int(len(x) / 2 ** (semis / 12.0))
            x = S.resample(np.concatenate([x, np.zeros(2048)]), int((len(x) + 2048) * to / len(x)))[:to]
        if hp:
            x = sos(x, 'high', hp)
        if lp:
            x = sos(x, 'low', lp)
        return x

    def onset(self, id, near):
        """The moment (s) something is struck, within 60 ms of `near`: where the sound jumps most."""
        self.take(id, 0, 0.1)
        a = max(near - 0.06, 0)
        x = self.had[id][int(a * SR):int((near + 0.06) * SR)]
        e = np.convolve(np.abs(sos(x, 'high', 300)), np.ones(132) / 132, 'valid')
        return a + (np.argmax(e[88:] / (e[:-88] + e.max() * 0.02)) + 88) / SR

    def put(self, x, at, level, fin=0.002, fout=0.05, loud='peak'):
        """x at `at` s, its peak (or, for what goes on and on, its average) at level dB."""
        x = x * np.minimum(1, np.arange(len(x)) / max(fin * SR, 1)) * np.minimum(1, np.arange(len(x))[::-1] / max(fout * SR, 1))
        size = np.abs(x).max() if loud == 'peak' else np.sqrt(np.mean(x ** 2))
        i = int(at * SR)
        x = x[:max(N - i, 0)]
        self.out[i:i + len(x)] += x * 10 ** (level / 20) / (size + 1e-9)

    def lay(self, x, env, level):
        """What goes on for the whole stroke, or a part: x over T, as loud as env says, level dB where env is 1."""
        self.out += np.resize(x, N) * env * 10 ** (level / 20) / np.sqrt(np.mean(x ** 2))


def main():
    rng = np.random.default_rng(1230)
    r = Room(sys.argv[1].split(';'))
    # it lets go: a bolt is drawn
    r.put(r.take(840553, r.onset(840553, 1.99) - 0.004, 2.26, -2, hp=90), 0.015, -13, fout=0.08)

    # the table: an old press and a treadle lathe turning, as fast as it goes; and at every tooth the rickety door
    u = np.linspace(0, 1, 4000)
    even = u * u * (3 - 2 * u) * TEETH
    go = np.interp(T, TURNS[0] + u * (TURNS[1] - TURNS[0]), 4 * u * (1 - u), 0, 0)
    turning = go ** 0.6 * (1 - smooth(TURNS[1] - 0.02, TURNS[1] + 0.03, T))
    r.lay(r.take(637769, 3.2, 3.2 + LONG, -3, hp=70, lp=2200), turning, -32)
    r.lay(r.take(58496, 2.6, 2.6 + LONG, -5, hp=90, lp=3800), turning, -31)
    for j in range(TEETH):
        at = TURNS[0] + np.interp(j + 0.62, even, u) * (TURNS[1] - TURNS[0])      # (the script's table_angle: a jerk, then it waits for the next)
        hit = r.onset(438455, HITS[j])
        x = r.take(438455, hit - 0.003, hit + 0.16, -4 + rng.uniform(-1.2, 1.2) + (1.0 if j % 2 else 0.0), hp=110, lp=6000)
        x *= np.exp(-np.arange(len(x)) / SR / 0.042)
        r.put(x, at + rng.uniform(-0.007, 0.007), -7.5 + rng.uniform(-2.0, 1.2) + (1.0 if j in (0, 8) else 0.0), fout=0.04)
    # locked: a cell's bolt goes home, and something loose on it takes a moment longer
    r.put(r.take(322451, r.onset(322451, 1.49) - 0.004, 1.92, -4, hp=100), TURNS[1], -7.5, fout=0.2)
    r.put(r.take(733601, 3.72, 4.05, -3, hp=500, lp=7000), TURNS[1] + 0.07, -25, fin=0.01, fout=0.15)

    # down its pole, faster and faster, its chain running after it
    d = np.clip((T - FALL[0]) / (FALL[1] - FALL[0]), 0, 1)
    speed = np.where((T > FALL[0]) & (T < FALL[1] + 0.012), 0.6 * d + 3.15 * d ** 3.5, 0) / 3.75      # (the script's down(), differentiated)
    slide = np.zeros(N)
    x = r.take(850438, 0.08, 0.72, -9, hp=300, lp=7000)
    slide[int(FALL[0] * SR):int(FALL[0] * SR) + len(x)] = x[:N]
    r.out += slide / np.abs(slide).max() * speed ** 0.7 * 10 ** (-13 / 20)
    chain = np.zeros(N)
    x = r.take(733601, 3.1, 3.72, -5, hp=350, lp=8000)
    chain[int((FALL[0] + 0.02) * SR):int((FALL[0] + 0.02) * SR) + len(x)] = x
    r.out += chain / np.abs(chain).max() * (0.35 + 0.65 * speed) * (T < FALL[1]) * 10 ** (-15 / 20)
    x = r.take(637769, 12.0, 12.9, 2, hp=60, lp=900)
    r.lay(np.concatenate([np.zeros(int(FALL[0] * SR)), x, np.zeros(N - int(FALL[0] * SR) - len(x))]), speed ** 0.8, -26)

    # it strikes: a vault's door for the weight of it, a cell's for the edge, and the bell itself, choked, for it sits on what it hit
    slam = r.take(840553, r.onset(840553, 10.69) - 0.004, 12.9, -1.5, hp=32)
    r.put(slam * (0.22 + 0.78 * np.exp(-np.arange(len(slam)) / SR / 0.16)), FALL[1], -1.0, fin=0.001, fout=0.7)
    edge = r.take(322451, r.onset(322451, 4.09) - 0.003, 4.75, -4, hp=110)
    r.put(edge * (0.2 + 0.8 * np.exp(-np.arange(len(edge)) / SR / 0.09)), FALL[1], 0.0, fin=0.0005, fout=0.4)
    r.put(r.take('boom', 0.0, 0.8, 0, lp=260), FALL[1], -3.0, fin=0.0005, fout=0.4)                    # (the floor under it: a bass drum)
    ring = r.take(856337, r.onset(856337, 0.04) - 0.002, 1.2, -22, hp=140)
    r.put(ring * np.exp(-np.arange(len(ring)) / SR / 0.32), FALL[1], -12, fin=0.001, fout=0.3)
    r.put(r.take(733601, 5.75, 6.2, -4, hp=500, lp=7000), FALL[1] + 0.09, -19, fin=0.01, fout=0.25)       # (its chain falls slack)

    # the furnace, a balloon's burner: open as long as the bell rests, and out of both chimneys
    fire = r.take(778358, 12.76, 14.4, -5, hp=45, lp=2400)
    r.put(fire[:int((RISE[0] - FALL[1] + 0.35) * SR)], FALL[1] + 0.05, -21, fin=0.06, fout=0.5, loud='average')

    # steam, as the rim lifts: the same burner, only what hisses in it; it thins out, comes once more, and dies
    hiss = r.take(778358, 26.7, 26.7 + LONG, 0, hp=1500, lp=9000)
    on = np.clip(T - RISE[0], 0, None)
    steam = (T > RISE[0]) * (1 - np.exp(-on / 0.03)) * (np.exp(-on / 0.38) + 0.13 * np.exp(-on / 1.3))
    again = np.clip(T - RISE[1] - 0.12, 0, None)
    steam += 0.16 * (1 - np.exp(-again / 0.04)) * np.exp(-again / 0.3)
    r.lay(hiss, steam * (1 - smooth(5.5, 5.95, T)), -13)
    r.lay(r.take(778358, 29.0, 29.0 + LONG, -7, hp=200, lp=1500), steam * (1 - smooth(4.6, 5.4, T)), -20)

    # up again without haste: the vault's hinge, a chain taking up the weight link by link
    up = smooth(RISE[0] + 0.05, RISE[0] + 0.4, T) * (1 - smooth(RISE[1] - 0.3, RISE[1] - 0.02, T))
    creak = np.zeros(N)
    x = r.take(840553, 4.93, 6.35, -4, hp=120, lp=4500)
    creak[int((RISE[0] + 0.06) * SR):int((RISE[0] + 0.06) * SR) + len(x)] = x
    r.out += creak / np.abs(creak).max() * up * 10 ** (-11 / 20)
    for at, a, b, level in ((3.3, 0.45, 0.62, -16), (3.52, 0.66, 0.80, -18), (3.77, 3.18, 3.36, -15), (4.0, 1.10, 1.28, -17), (4.21, 3.36, 3.5, -16), (4.42, 5.95, 6.08, -14)):
        r.put(r.take(733601, a, b, -6, hp=400, lp=7000), at, level, fin=0.004, fout=0.07)
    r.lay(r.take(58496, 9.3, 9.3 + LONG, -7, hp=80, lp=2200), up, -32)
    # home: an oven's door, and the choked bell swings free for once
    r.put(r.take(788439, r.onset(788439, 2.58) - 0.004, 3.1, -5, hp=70), RISE[1] - 0.02, -7, fout=0.25)
    r.put(r.take(322451, r.onset(322451, 1.95) - 0.004, 2.3, -6, hp=120), RISE[1] - 0.01, -16, fout=0.2)
    ring = r.take(856337, r.onset(856337, 0.04) - 0.002, 1.6, -19, hp=200)
    r.put(ring * np.exp(-np.arange(len(ring)) / SR / 0.4), RISE[1] - 0.01, -25, fin=0.001, fout=0.4)
    # the iron ticks as it cools
    tick = r.onset(840553, 0.88)
    for at, semis, level in ((5.02, 2, -25), (5.19, 5, -30), (5.56, 1, -28)):
        r.put(r.take(840553, tick - 0.002, tick + 0.05, semis, hp=600), at, level, fout=0.03)

    out = sos(r.out, 'high', 34)
    out = sos(out, 'low', 9000, 1)                                           # (across a hall, not at the ear)
    out = np.tanh(out * 1.6)                                                # (the strike leans on the rest a little, and the peak stays low)
    out[-int(0.12 * SR):] *= np.linspace(1, 0, int(0.12 * SR)) ** 2
    out *= 0.72 / np.abs(out).max()
    wav = os.path.join(sys.argv[2], 'horn_mill.wav')
    sf.write(wav, out, SR, subtype='PCM_16')
    ogg = REPO + '/assets/sfx/horn_mill.ogg'
    subprocess.run([imageio_ffmpeg.get_ffmpeg_exe(), '-y', '-loglevel', 'error', '-i', wav, '-map_metadata', '-1', '-c:a', 'libvorbis', '-q:a', '6', ogg], check=True)
    env = [np.sqrt(np.mean(out[i:i + SR // 5] ** 2)) for i in range(0, len(out) - SR // 5 + 1, SR // 5)]
    print('%.2f s, %d bytes, loudness every 0.2 s (dB): %s' % (len(out) / SR, os.path.getsize(ogg), ' '.join('%.0f' % (20 * np.log10(e + 1e-9)) for e in env)))


main()
