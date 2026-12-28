"""The notes of the music store's awning (scripts/awning_piano.gd): a real upright piano, a Knight, struck hard, one key at a time.
    python awning_piano.py <folder with its Player_vl2_rr1_*.wav, "#" written as "s"> <folder for the .ogg files>
From the Versilian Community Sample Library (CC0; assets/awning_piano/README.txt): every fourth semitone from C#2 (note_37, as MIDI counts) to
A6 (note_93); the game plays the ones between a little faster or slower. Its octaves are counted one lower there. Cut off after 2.6 s, one side
of two (together they cancel the high strings), all as loud to the ear as the built ones were (tools/sound_lab/awning_keys.py), so that a
walk along it is as loud as before. A key more than 7 cents out is brought back to that; the rest stay as the piano has them.
    python awning_piano.py <folder> <out> fb      the other candidate: FreePats' honky-tonk "Piano FB" (.flac)"""
import os, subprocess, sys
import numpy as np, soundfile as sf, imageio_ffmpeg
from scipy import ndimage as N, signal as S
R = 44100
LONG, FADE, AHEAD = 2.6, .7, .003
MOST_OUT = 7
NAMES = ['C', 'Cs', 'D', 'Ds', 'E', 'F', 'Fs', 'G', 'Gs', 'A', 'As', 'B']
AS_LOUD = [37, 49, 93], [-16, -18.2, -18.6]     # LUFS over the first 0.6 s, by note: the built ones', evened out
PEAK = .92


def loud(y):         # ITU-R BS.1770, the first 0.6 s of it
    y = y[:int(.6 * R)]
    y = S.lfilter([1.53512485958697, -2.69169618940638, 1.19839281085285], [1, -1.69065929318241, .73248077421585], y)
    y = S.lfilter([1, -2, 1], [1, -1.99004745483398, .99007225036621], y)
    return -.691 + 10 * np.log10((y ** 2).mean() + 1e-12)


def cents(y, m):     # how far its first partial is off
    f0 = 440 * 2 ** ((m - 69) / 12)
    n = 1 << 20
    s = np.abs(np.fft.rfft(y[3000:3000 + 65536] * np.hanning(len(y[3000:3000 + 65536])), n))
    a, b = int(f0 * .96 * n / R), int(f0 * 1.04 * n / R)
    return 1200 * np.log2((a + np.argmax(s[a:b])) * R / n / f0)


if __name__ == '__main__':
    src, out = sys.argv[1:3]
    fb = 'fb' in sys.argv
    for m in range(37, 94, 4):
        name = NAMES[m % 12]
        f = '%s%d.flac' % (name, m // 12 - 1) if fb else 'Player_vl2_rr1_%s%d.wav' % (name, m // 12 - 2)
        x, r = sf.read(os.path.join(src, f), always_2d=True)
        x = x[:, np.argmax((x[:r] ** 2).mean(0))]
        if r != R:
            x = S.resample_poly(x, R // np.gcd(R, r), r // np.gcd(R, r))
        x = S.sosfiltfilt(S.butter(2, 30, 'high', fs=R, output='sos'), x)
        e = np.abs(x[:R])
        on = max(0, int(np.argmax(e > .08 * e.max())) - int(AHEAD * R))
        off = cents(x[on:], m)
        bend = off - np.clip(off, -MOST_OUT, MOST_OUT)
        n = int(LONG * R)
        at = on + np.arange(n) * 2 ** (-bend / 1200)
        y = N.map_coordinates(x, [at], order=5) if bend else x[on:on + n].copy()
        y = np.r_[y, np.zeros(n - len(y))]
        k = int(AHEAD * R * .7)
        y[:k] *= np.linspace(0, 1, k)
        k = int(FADE * R)
        y[-k:] *= .5 + .5 * np.cos(np.linspace(0, np.pi, k))
        g = 10 ** ((np.interp(m, *AS_LOUD) - loud(y)) / 20)
        held = min(1, PEAK / (g * np.abs(y).max()))
        y *= g * held
        wav = os.path.join(out, 'note_%d.wav' % m)
        sf.write(wav, y, R)
        subprocess.run([imageio_ffmpeg.get_ffmpeg_exe(), '-y', '-loglevel', 'error', '-i', wav, '-map_metadata', '-1', '-c:a', 'libvorbis', '-q:a', '6', wav[:-3] + 'ogg'], check=True)
        os.remove(wav)
        print('note %d: %s, %+.1f cents off%s, peak %.2f, %.1f LUFS%s' % (m, f, off, ', brought to %+.1f' % (off - bend) if bend else '', np.abs(y).max(), loud(y), ' (held back)' if held < 1 else ''))
