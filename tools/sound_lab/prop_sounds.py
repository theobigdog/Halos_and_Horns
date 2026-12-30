"""The props' real sounds: coins, squeaky toys, balls, the snack machine, the striker, china, hinges, and the ceiling train's whistle, cut from CC0 and
CC BY recordings on freesound.org (Dec 29; who made them: assets/sfx/README.txt and CREDITS.md). Files only: nothing here plays anything.
    python prop_sounds.py <folder(s) with the recordings, <sound id>.ogg, split by ;> <folder for the files>
How loud each one is, is in the file (LEVEL), not in the props' lists: a 3D player takes the highs off whatever it plays softly (at 2 m: 8 dB off
everything over 6 kHz at volume_db -9, 29 dB at -20), so all of them are played at about -9, as they were when they were picked by ear.
Where a file can't be that loud, the engine's own dulling is done here (DULL), and the game plays it at -5; what still sticks out is held down.
Copy the .ogg files into assets/sfx."""
import os, sys, subprocess
import numpy as np, soundfile as sf, imageio_ffmpeg
from scipy import signal as S
from scipy.ndimage import minimum_filter1d
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import lab
SR, TOP = 44100, 0.95
QUIET = dict(gate=26)
# file: (recording, from, to (seconds), {how}): semis: higher and shorter; hp, lp: nothing under, over it; fin, fout: how long it fades in, out;
# gate: dB under the top where the room between the sounds goes quiet
FILES = dict(
    # money
    change_motor=(877551, 1.05, 2.1, dict(fin=.05, fout=.15)), change_coins=(369856, 15.35, 17.6, dict(hp=150)),
    coin_slot=(711784, .55, 1.12, dict(hp=250)), coins_back=(29642, 2.62, 3.48, dict(hp=250)), coins_spill=(395824, .44, 1.3, dict(hp=150)),
    coin_flick=(419469, .19, .32, dict(hp=600, fout=.05)), coins_in_glass=(326991, 1.53, 2.1, dict(hp=250)),
    till_bell=(633232, 1.38, 2.0, dict(hp=150)), till_shut=(633232, 13.1, 13.5, dict(hp=100)),
    # what falls out of a machine
    vend_key=(716931, .70, .92, dict(hp=150)), vend_coil=(245036, 2.6, 3.5, dict(hp=500, fin=.05, fout=.12)), vend_drop=(547388, 10.04, 10.75, dict(hp=110, gate=24)),
    vend_flap=(177985, 2.5, 2.8, dict(hp=150)), vend_shut=(547388, 12.43, 12.95, dict(hp=150)), vend_heave=(427432, .03, .6, dict(lp=1100, semis=-2, fout=.35)),
    # toys, and what is full of air
    duck_squeak_a=(350917, .08, .64, {}), duck_squeak_b=(350917, 1.57, 2.05, {}),
    sock_hm=(170768, .08, .68, dict(semis=3, lp=4500)), sock_dunno=(743948, .27, 1.1, dict(semis=8, lp=5000)),
    ball_rub_a=(582748, 1.77, 2.45, dict(hp=200, fout=.12)), ball_rub_b=(582748, 3.78, 4.12, dict(hp=200, fout=.06)), ball_rub_c=(582748, 4.13, 4.74, dict(hp=200, fout=.1)),
    ball_bounce_a=(831442, .12, .75, {}), ball_bounce_b=(831442, 1.15, 1.75, {}), ball_bounce_c=(831442, 2.04, 2.6, {}), ball_bounce_d=(831442, 2.83, 3.35, {}), ball_bounce_e=(831442, 3.52, 4.0, {}),
    teddy_moo=(517641, .50, 2.12, {}),
    balloon_creak_a=(234208, 8.22, 8.69, {}), balloon_creak_b=(234208, 2.59, 2.98, {}), balloon_creak_c=(234208, 4.31, 4.68, {}), balloon_creak_d=(234208, 12.83, 13.25, {}),
    splash_a=(519006, .25, .95, dict(hp=120, fin=.03, fout=.2)), splash_b=(519006, 1.1, 1.95, dict(hp=120, fin=.02, fout=.2)), splash_c=(519006, 3.18, 3.95, dict(hp=120, fout=.3)),
    pond_knock_a=(656884, 29.93, 30.2, dict(semis=9, hp=250)), pond_knock_b=(656884, 31.74, 32.0, dict(semis=11, hp=250)), pond_knock_c=(656884, 33.06, 33.3, dict(semis=8, hp=250)),
    # the little high striker
    striker_mallet=(386226, 0, .35, {}), striker_up=(850438, .12, .60, dict(hp=400, fin=.1, fout=.04)), striker_bell=(66952, 0, 2.0, dict(fin=.001, fout=.7)),
    striker_down=(850438, .40, .98, dict(hp=400, fin=.05, fout=.2)), striker_home=(494476, .17, .5, {}),
    # china, glass, a knife
    spoon_stirs=(181716, 3.58, 5.0, dict(hp=250, fout=.2)), spoon_taps=(181716, 5.78, 6.5, dict(hp=250, fout=.2)),
    bottle_ring_a=(608710, 0, .42, dict(fout=.1)), bottle_ring_b=(608710, .42, 1.0, dict(fout=.15)),
    glass_lid_up=(344397, .18, .55, dict(hp=300, fout=.12)), glass_lid_down=(344397, 1.08, 1.75, dict(hp=250)),
    cups_rattle=(51117, 1.28, 2.3, dict(hp=250, fout=.15)), cup_down=(51117, .55, .85, dict(hp=250)),
    cheese_knife=(444023, .55, 1.60, dict(hp=150)), cheese_out=(444023, 1.66, 2.0, {}), cheese_back=(87507, 14.95, 15.45, {}),
    # hinges, wheels, chains
    chair_folds=(188219, .10, 1.05, dict(hp=120)), casters=(371371, .45, 1.95, dict(hp=120)), casters_click=(736179, 2.6, 2.95, {}),
    cart_rattles=(815604, .75, 2.6, dict(hp=140, fout=.4)), wicker=(561407, 5.2, 6.4, dict(hp=600, fout=.15)),
    scale_chain_a=(733601, .48, 1.3, dict(lp=9000)), scale_chain_b=(733601, 3.15, 3.9, dict(lp=9000)),
    # the ceiling train
    train_whistle=(98853, 13.0, 14.75, dict(hp=300)),
)
# dB over the piece as cut() leaves it (all equally loud); True: dulled
LEVEL = dict(
    change_motor=(-4.7, False), change_coins=(4.3, True), coin_slot=(3.1, False), coins_back=(4.1, False), coins_spill=(7.1, True),
    coin_flick=(0.7, False), coins_in_glass=(9.4, True), till_bell=(9.2, True), till_shut=(5.2, True), vend_key=(-1.7, False),
    vend_coil=(-9.1, False), vend_drop=(3, False), vend_flap=(-4.9, False), vend_shut=(0, False), vend_heave=(0.9, False),
    duck_squeak_a=(16.1, False), duck_squeak_b=(13.1, False), sock_hm=(12.4, False), sock_dunno=(11.4, False), ball_rub_a=(4, False),
    ball_rub_b=(1, False), ball_rub_c=(3, False), ball_bounce_a=(0.2, True), ball_bounce_b=(-0.8, True), ball_bounce_c=(0.2, False),
    ball_bounce_d=(0, False), ball_bounce_e=(-3, False), teddy_moo=(9.2, False), balloon_creak_a=(6.5, True), balloon_creak_b=(8.5, False),
    balloon_creak_c=(5.5, False), balloon_creak_d=(2.5, False), splash_a=(7, True), splash_b=(4, True), splash_c=(2, True), pond_knock_a=(3, True),
    pond_knock_b=(2, True), pond_knock_c=(1, True), striker_mallet=(5.5, True), striker_up=(-5.5, False), striker_bell=(3.5, False),
    striker_down=(-12.5, False), striker_home=(-5.5, False), spoon_stirs=(9.8, True), spoon_taps=(10.8, True), bottle_ring_a=(3.1, True),
    bottle_ring_b=(2.1, False), glass_lid_up=(-1, False), glass_lid_down=(4, False), cups_rattle=(-0.4, False), cup_down=(2.6, False),
    cheese_knife=(7.2, False), cheese_out=(5.2, True), cheese_back=(1.2, True), chair_folds=(-3.3, False), casters=(-4.8, False),
    casters_click=(-8.8, False), cart_rattles=(-2.1, False), wicker=(2, True), scale_chain_a=(0.4, True), scale_chain_b=(4.4, True),
    train_whistle=(10, False),
)
# what a 3D player at -9 dB does to its sound 2 m away: [Hz, dB] (measured with through_bus.gd)
DULL = [[0, 0], [2000, .3], [3000, .5], [4000, -.9], [5000, -3.6], [6000, -6.0], [7000, -7.2], [8000, -7.7], [22050, -7.4]]


def recording(src, i, have={}):
    if i not in have:
        x, r = sf.read(next(p for p in (os.path.join(d, '%d.ogg' % i) for d in src.split(';')) if os.path.exists(p)), always_2d=True)
        x = x.mean(1) if x.shape[1] == 1 or np.corrcoef(x.T).min() > .2 else x[:, 0]
        g = np.gcd(SR, r)
        have[i] = S.resample_poly(x, SR // g, r // g)
    return have[i]


def cut(x, semis=0, hp=80, lp=0, fin=.004, fout=.04, gate=0):
    if semis:
        x = S.resample_poly(x, 1000, int(round(1000 * 2 ** (semis / 12))))
    x = S.sosfiltfilt(S.butter(2, hp, 'high', fs=SR, output='sos'), np.pad(x, 2000))[2000:-2000]
    if lp:
        x = S.sosfiltfilt(S.butter(2, lp, 'low', fs=SR, output='sos'), x)
    if gate:
        e = np.sqrt(np.convolve(x ** 2, np.ones(882) / 882, 'same'))
        x = x * S.filtfilt(np.ones(441) / 441, [1], np.clip((e / (e.max() * lab.db(-gate))) ** 2, .03, 1))
    n, m = int(fin * SR), int(fout * SR)
    x[:n] *= np.linspace(0, 1, n)
    x[-m:] *= .5 + .5 * np.cos(np.linspace(0, np.pi, m))
    x = x * lab.db(-20 - lab.loud(x, SR))
    top = np.abs(x).max()
    return x if top <= .97 else np.tanh(x / top * 1.3) / np.tanh(1.3) * .95


def held(x, by, ahead=.0015, lets_go=.03):
    """its spikes `by` dB lower: turned down just before each and let go again after it, what lies under them untouched"""
    top = np.abs(x).max() * lab.db(-by)
    n = int(ahead * SR)
    need = minimum_filter1d(np.minimum(1, top / np.maximum(np.abs(x), 1e-9)), 2 * n + 1)
    back, g, out = np.exp(-1 / (lets_go * SR)), 1.0, np.empty(len(x))
    for i, k in enumerate(need):
        g = min(k, 1 - (1 - g) * back)
        out[i] = g
    return x * np.minimum(np.convolve(np.pad(out, n // 2, mode='edge'), np.ones(n) / n, 'same')[n // 2:n // 2 + len(x)], np.minimum(1, top / np.maximum(np.abs(x), 1e-9)))


def dulled(x):
    f = np.fft.rfft(np.pad(x, 4096))
    hz = np.fft.rfftfreq(len(x) + 8192, 1 / SR)
    return np.fft.irfft(f * lab.db(np.interp(hz, *zip(*DULL))), len(x) + 8192)[4096:-4096]


def make(src, level=LEVEL):
    out = {}
    for n, (i, a, b, how) in FILES.items():
        x = cut(recording(src, i)[int(a * SR):int(b * SR)].copy(), **how)
        db, dull = level.get(n, (0, False))
        x = (dulled(x) if dull else x) * lab.db(db)
        over = lab.to_db(np.abs(x).max() / TOP)
        if over > 0:
            print('  %s: spikes %.1f dB lower' % (n, over))
            x = held(x, over)
        out[n] = x
    return out


def main(src, dst):
    os.makedirs(dst, exist_ok=True)
    for n, x in make(src).items():
        wav = os.path.join(dst, n + '.wav')
        sf.write(wav, x, SR)
        subprocess.run([imageio_ffmpeg.get_ffmpeg_exe(), '-y', '-loglevel', 'error', '-i', wav, '-map_metadata', '-1', '-c:a', 'libvorbis', '-q:a', '6', os.path.join(dst, n + '.ogg')], check=True)
        os.remove(wav)
    print(len(FILES), 'files')


if __name__ == '__main__':
    main(sys.argv[1], sys.argv[2])
