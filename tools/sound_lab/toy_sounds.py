"""The toy chest's lid and the toy train's roll (toy_props.gd), cut from CC0 and CC BY recordings on freesound.org (Dec 27; assets/sfx/README.txt).
    python toy_sounds.py <folder with the recordings, <sound id>.ogg> <folder for the wavs and oggs>
Every option that was tried is made; SHIP says which became which file in assets/sfx."""
import os, sys, subprocess
import numpy as np, soundfile as sf, imageio_ffmpeg
from scipy import signal as S
SR = 44100
SHIP = {'creak_e': 'toy_lid_creak', 'shut_c': 'toy_lid_shut', 'tap': 'toy_lid_tap', 'roll_a': 'toy_train_roll'}
PEAK = 0.7
# id, from, to (s), low cut (Hz), fade in, fade out (s)
CUTS = {
    'creak_a': (791999, 0.205, 0.925, 110, 0.004, 0.05),    # a creaking box, the lid's 0.75 s
    'creak_b': (475294, 5.075, 6.05, 90, 0.004, 0.15),      # a small wooden box, opened
    'creak_c': (352423, 0.72, 1.32, 200, 0.03, 0.08),       # a wooden toy's wheel, squeaking on its axle
    'creak_d': (24244, 0.225, 0.955, 90, 0.02, 0.1),        # a cupboard door, opened at normal speed (the second try: d, e, f)
    'creak_e': (144451, 0.0, 0.7, 90, 0.002, 0.1),          # another cupboard door: a low groan that climbs into a squeak
    'creak_f': (316683, 2.735, 3.475, 110, 0.004, 0.03),    # a pantry door's hinge, slowing down
    'shut_a': (52097, 13.715, 14.0, 70, 0.002, 0.12),       # the lid of a small wooden toy box
    'shut_b': (475294, 8.03, 8.75, 70, 0.002, 0.25),        # the small wooden box again, in a room
    'shut_c': (732683, 0.19, 0.42, 60, 0.004, 0.1),         # a wooden chest, shut softly
    'tap': (52097, 1.425, 1.62, 70, 0.003, 0.08),           # the toy box's lid touching
}
# The train goes out, back past where it stood, and home: it stands still for a moment at these times (toy_props.gd pose), so the
# roll is three pushes. Each: id, from (s); the three as loud as it is fast.
TURNS = [0.0, 0.784, 1.616, 2.4]
ROLLS = {
    'roll_a': (557272, [9.57, 1.22, 1.79], 90),     # a wooden truck on a wooden floor, with the squeak of its axles
    'roll_b': (865387, [2.19, 7.62, 11.08], 90),    # a wooden muddler rolling on wood
    'roll_c': (491745, [13.29, 13.75, 14.88], 90),  # a toy brick car on a wooden floor
}
# ...and the truck's own knocks where the train turns round: [from, to (s) in the recording, when, how loud beside the roll's peak]
KNOCKS = [[9.055, 9.17, 0.77, 0.75], [11.985, 12.1, 1.60, 0.6]]


def cut(src, i, a, b, low):
    x, sr = sf.read(os.path.join(src, '%d.ogg' % i), always_2d=True)
    x = x.mean(1)[max(0, int((a - 0.2) * sr)):int((b + 0.05) * sr)]
    x = S.sosfilt(S.butter(2, low, 'high', fs=sr, output='sos'), x)
    g = np.gcd(sr, SR)
    x = S.resample_poly(x, SR // g, sr // g)
    skip = int(min(a, 0.2) * SR)
    return x[skip:skip + int((b - a) * SR)].copy()


def fades(y, fin, fout):
    n, m = int(fin * SR), int(fout * SR)
    y[:n] *= np.linspace(0, 1, n)
    y[-m:] *= np.cos(np.linspace(0, np.pi / 2, m)) ** 2
    return y


def roll(src, i, starts, low):
    out = np.zeros(int(TURNS[-1] * SR))
    for k, at in enumerate(starts):
        a, b = TURNS[k], TURNS[k + 1]
        y = cut(src, i, at, at + b - a, low)
        t = (a + np.arange(len(y)) / SR) / TURNS[-1]
        ease = t * t * (3 - 2 * t)
        fast = np.abs(np.cos(2 * np.pi * ease) * t * (1 - t)) * 4                  # (its speed, 1 at the most)
        y = y / np.sqrt((y ** 2).mean()) * np.minimum(1, fast * 1.6) ** 0.6        # (the three equally loud, quiet only near the turns)
        n = int(a * SR); y = y[:len(out) - n]; out[n:n + len(y)] += y
    if i == 557272:
        top = np.abs(out).max()
        for a, b, when, loud in KNOCKS:
            y = fades(cut(src, i, a, b, low), 0.003, 0.05); n = int(when * SR)
            out[n:n + len(y)] += y * loud * top / np.abs(y).max()
    return fades(out, 0.01, 0.03)


def main(src, dst):
    os.makedirs(dst, exist_ok=True)
    made = {n: fades(cut(src, i, a, b, low), fi, fo) for n, (i, a, b, low, fi, fo) in CUTS.items()}
    made.update({n: roll(src, *r) for n, r in ROLLS.items()})
    for n, y in made.items():
        y = y * PEAK / np.abs(y).max()
        wav = os.path.join(dst, n + '.wav'); sf.write(wav, y, SR)
        print('%-8s %.2f s, peak at %.3f' % (n, len(y) / SR, np.abs(y).argmax() / SR), SHIP.get(n, ''))
        if n in SHIP:
            subprocess.run([imageio_ffmpeg.get_ffmpeg_exe(), '-y', '-loglevel', 'error', '-i', wav, '-map_metadata', '-1', '-c:a', 'libvorbis', '-q:a', '6', os.path.join(dst, SHIP[n] + '.ogg')], check=True)


if __name__ == '__main__':
    main(sys.argv[1], sys.argv[2])
