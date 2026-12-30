"""The skills that had no sound, the melee and the Minion's end, cut from real recordings on freesound.org (Dec 28-29; assets/sfx/README.txt).
    python skill_sounds.py <folder(s) with the recordings, <sound id>.ogg, split by ;> <folder for the oggs>
The recordings are the site's own high-quality previews. Only what was picked by ear is here. LEVEL is what makes each as loud as it was when it was
picked: teleport -20 LUFS where they leave and -23 where they land, fire burst -17.5, vanish -24, leap -25, melee -26, minion -28, as heard through the
game's bright channel (through_bus.gd). The swing is that soft on purpose: the hit marker's own sound is only -30.
A piece = p(id, from s, to s, gain dB, speed, high-pass Hz, fade in s, fade out s); lay([(at s, piece), ...]) puts pieces together."""
import os, sys
from fractions import Fraction
import numpy as np, soundfile as sf, scipy.signal as S
R = 44100
LEVEL = {'teleport_out': -3.803, 'teleport_in': -10.712, 'fire_burst': -1.861, 'vanish_on': -8.349, 'vanish_off': -5.184, 'leap': -11.076, 'minion_pop': -13.248,
         'melee_stick_1': -6.972, 'melee_stick_2': -7.601, 'melee_stick_3': -6.092, 'melee_pillow_1': -7.043, 'melee_pillow_2': -7.107, 'melee_pillow_3': -4.760}
_read = {}


def src(i):
    if i not in _read:
        x, r = sf.read(next(q for q in (os.path.join(d, '%d.ogg' % i) for d in sys.argv[1].split(';')) if os.path.exists(q)), always_2d=True)
        if r != R:
            f = Fraction(R, r)
            x = S.resample_poly(x, f.numerator, f.denominator, axis=0)
        _read[i] = x - x.mean(0)
    return _read[i]


def p(i, a, b, db=0, speed=1.0, hp=35, fi=.004, fo=.03, wide=False):
    x = src(i)
    m, A, B = int(.05 * R), int(a * R), int(b * R)
    y = x[max(0, A - m):B + m]
    if not wide:
        y = y.mean(1, keepdims=True)
    y = S.sosfilt(S.butter(2, hp, 'hp', fs=R, output='sos'), y, axis=0)
    y = y[A - max(0, A - m):][:B - A]
    if speed != 1.0:
        f = Fraction(1 / speed).limit_denominator(60)
        y = S.resample_poly(y, f.numerator, f.denominator, axis=0)
    k, l, y = max(2, int(fi * R)), max(2, int(fo * R)), y.copy()
    y[:k] *= (.5 - .5 * np.cos(np.linspace(0, np.pi, k)))[:, None]
    y[-l:] *= (.5 + .5 * np.cos(np.linspace(0, np.pi, l)))[:, None]
    return y / max(1e-9, np.abs(y).max()) * 10 ** (db / 20)   # (every piece at its own full height, then db below that)


def lay(parts, sides=1):
    o = np.zeros((max(int(t * R) + len(y) for t, y in parts), sides))
    for t, y in parts:
        k = int(t * R)
        o[k:k + len(y)] += y
    return o


def shape(y, pts):
    return y * np.interp(np.arange(len(y)) / R, [a for a, _ in pts], [10 ** (d / 20) for _, d in pts])[:, None]


def swat(a, b, speed):   # (the pillow comes round, and lands)
    return lay([(0, p(609353, 1.0, 1.36, -13, 2.4, hp=200, fi=.05, fo=.04)), (.09, p(609353, a, b, 0, speed, hp=48, fo=.12))])


O = {
    # Teleport: a match is struck where the demon was, and blown out where they land
    'teleport_out': lay([(0, p(256803, .0, .17, fo=.05)), (.10, p(172146, 4.66, 4.80, -3, hp=90, fi=.01, fo=.06)), (.12, p(256510, 2.82, 3.0, -7, .8, fi=.02, fo=.06)),
                         (.2, shape(p(172146, 4.81, 6.0, -13, hp=250, fi=.03, fo=.6), [(0, 0), (.25, -3), (1.1, -14)]))]),
    'teleport_in': lay([(0, p(671503, .72, 1.16, hp=90, fi=.02, fo=.12))]),
    # Fire Burst: a string of firecrackers all round, none of them on time
    'fire_burst': lay([(0, p(140710, 5.40, 6.6, -2, hp=55, fo=.25)), (.04, p(140710, 7.70, 8.40, -5, 1.08, hp=55, fo=.2)),
                       (.55, p(140710, 8.9, 10.3, -7, .94, hp=70, fi=.1, fo=.8)), (.0, p(256510, 2.82, 3.0, -8, .6, fi=.01, fo=.08))]),
    # Invisibility: a bedsheet over you, and off again (two sides: in your own ears)
    'vanish_on': lay([(0, p(637534, 1.02, 2.7, 0, .95, wide=True, fi=.05, fo=.5))], 2),
    'vanish_off': lay([(0, p(161415, .50, 1.30, 0, 1.1, hp=60, wide=True, fi=.05, fo=.3))], 2),
    # Leap of Faith, the jump: a parachute catches the wind
    'leap': lay([(0, p(72853, .18, 1.0, 0, .95, hp=45, fi=.06, fo=.25))]),
    # the melee: a swing, never a blow (it sounds the same on a demon, a prop and nothing). A bamboo stick, and a pillow
    'melee_stick_1': lay([(0, p(850165, .0, .30, 0, .92, hp=75, fi=.006, fo=.12)), (.0, p(855844, .07, .40, -7, 1.1, hp=150, fi=.02, fo=.15))]),
    'melee_stick_2': lay([(0, p(850166, .0, .27, 0, .92, hp=75, fi=.006, fo=.12)), (.0, p(855844, .07, .40, -9, 1.2, hp=150, fi=.02, fo=.15))]),
    'melee_stick_3': lay([(0, p(850164, .0, .28, 0, .9, hp=75, fi=.006, fo=.12)), (.0, p(855844, .07, .40, -7, 1.02, hp=150, fi=.02, fo=.15))]),
    'melee_pillow_1': swat(.150, .50, 1.0),
    'melee_pillow_2': swat(3.335, 3.72, 1.0),
    'melee_pillow_3': swat(4.405, 4.78, 1.03),
    # a Minion's end: three soap bubbles
    'minion_pop': lay([(0, p(507006, .535, .605, -1, hp=150, fo=.02)), (.085, p(507006, .675, .735, -5, hp=150, fo=.015)), (.20, p(507006, .99, 1.04, -3, hp=150, fo=.015))]),
}
os.makedirs(sys.argv[2], exist_ok=True)
for name, y in O.items():
    y = y / np.abs(y).max() * .7 * 10 ** (LEVEL[name] / 20)
    with sf.SoundFile(os.path.join(sys.argv[2], name + '.ogg'), 'w', R, y.shape[1], format='OGG', subtype='VORBIS', compression_level=.2) as f:
        for i in range(0, len(y), 8192):   # (in one go the encoder runs out of stack)
            f.write(y[i:i + 8192])
    print('%-15s %.2f s, peak %.3f' % (name, len(y) / R, np.abs(y).max()))
