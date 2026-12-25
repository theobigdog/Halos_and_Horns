"""The angels' giggles ("Tee-hee-hee") from the voice model's takes (giggle_takes.py): giggles.py <folder> [ids...] -> <folder>/final/angel_giggle_<id>.wav and .ogg, as assets/sfx has them.
The voice as performed: no pitching, no sparkle, only pauses tightened, the bass of a close microphone off, a little air above the model's 12 kHz and a small room.
Then as loud as WANT where it is heard, at the end of the game's own channel (through_bus.gd, headless)."""
import sys, os, json, subprocess, numpy as np, soundfile as sf, soxr, imageio_ffmpeg
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import lab
from kit import *
from level import limit
GODOT = os.environ.get('GODOT', 'C:/devtools/Godot_v4.7.2-stable_win64/Godot_v4.7.2-stable_win64_console.exe')
WANT = -10.5                                                               # (LUFS, its loudest 0.2 s; the other angel taunts are heard at -8.0 to -11.5: a first guess)
def join(name, parts):
    """[(from, to, pause before it), ...] of one take, one after the other, each with short soft ends"""
    x, sr = sf.read(f'takes/{name}.wav', dtype='float64'); x = norm(soxr.resample(x if x.ndim == 1 else x.mean(1), sr, SR), 1); m = np.zeros(int(4 * SR)); end = 0
    for a, b, gap in parts: y = cut(x, a, b, .012, .03); i = int((end / SR + gap) * SR); m[i:i + len(y)] += y; end = i + len(y)
    return m[:end]
def finish(y, seed, eq=None):
    y = highpass(y, 170, 2); y = tilt(y, eq) if eq else y; y = air(y, np.random.default_rng(seed), -24, 9000, 16000); n = len(y) + int(.3 * SR); y = np.pad(y, (0, n - len(y)))
    return fades(y + mono(room(y, .8, 8, 6500, .006, seed))[:n] * .22, .003, .22)
BOOK = {
    'a': lambda: finish(join('escape_b_1_9', [(.20, .47, 0), (.86, 1.165, .06), (1.25, 2.50, .04)]), 1),                                  # held in behind closed lips, then it bursts out
    'b': lambda: finish(join('hand_a_1_8', [(.28, 1.66, 0)]), 2, [(200, 0), (700, 0), (1500, 5), (3000, 8), (6000, 6), (12000, 3)]),      # behind her hand, mouth shut
    'c': lambda: finish(join('run_a_1_9', [(.0, 1.86, 0)]), 3),                                                                           # a tumbling run, then a gasp for air
    'e': lambda: finish(join('tease_a_1_6', [(.02, 1.09, 0)]), 5),                                                                        # teasing, the last one long and falling
    'f': lambda: finish(join('two_b_1_7', [(.04, .70, 0), (.88, 1.40, .07), (1.54, 2.18, .05)]), 6),                                      # a quick giggle, then a long happy sigh
}
if __name__ == '__main__':
    os.chdir(sys.argv[1]); at = os.getcwd().replace('\\', '/'); ids = sys.argv[2:] or list(BOOK); [os.makedirs(d, exist_ok=True) for d in ('raw', 'bus', 'final')]; jobs = []
    for k in ids:
        y = BOOK[k](); sf.write(f'raw/{k}.wav', norm(y - y.mean(), .7), SR, subtype='PCM_24')
        jobs.append(dict([('in', f'{at}/raw/{k}.wav'), ('out', f'{at}/bus/{k}.wav'), ('bus', 'SFX bright'), ('seconds', len(y) / SR + 1.2), ('loop', False)]))
    json.dump(jobs, open('jobs.json', 'w')); subprocess.run([GODOT, '--headless', '--path', HERE + '/../..', '-s', 'res://tools/sound_lab/through_bus.gd', '--', at + '/jobs.json'], capture_output=True, timeout=150)
    for k in ids:
        x, sr = lab.read(f'raw/{k}.wav'); b, r = lab.read(f'bus/{k}.wav'); y = x * db(WANT - lab.loud(b, r)); down = to_db(np.abs(y).max() / .93); y = y * db(min(0, 3 - down)); y = limit(y) if np.abs(y).max() > .93 else y
        o = f'final/angel_giggle_{k}'; sf.write(o + '.wav', y, sr, subtype='PCM_16'); print('%s %.2f s, limiter %.1f dB' % (k, len(y) / sr, max(0, min(down, 3))))
        subprocess.run([imageio_ffmpeg.get_ffmpeg_exe(), '-y', '-loglevel', 'error', '-i', o + '.wav', '-map_metadata', '-1', '-c:a', 'libvorbis', '-q:a', '6', o + '.ogg'], check=True)
