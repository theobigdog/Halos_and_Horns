"""The museum's alarm bell (Do Not Touch): an electric bell, a little hammer on a steel gong some fourteen times a second, three long
rings and then it dies away. Its own dice, so making it again gives the same file. Writes assets/sfx/alarm_bell.ogg and a wav to look at.
    python alarm_bell.py <folder for the wav>"""
import os, sys, subprocess
import numpy as np, soundfile as sf, imageio_ffmpeg
from scipy import signal as S
SR = 44100
REPO = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..'))
# how a 15 cm gong sounds: [Hz, level, how long it sings (s to 1/e)]; each a pair a hair apart, which is what makes a gong shimmer
MODES = [(842, 0.55, 0.62), (2071, 1.0, 0.34), (3710, 0.5, 0.17), (5640, 0.2, 0.08), (7820, 0.07, 0.04)]


def strike(rng, n, hard):
    t = np.arange(n) / SR
    y = np.zeros(n)
    for hz, a, long in MODES:
        for off in (-0.0011, 0.0011):
            y += 0.5 * a * hard ** (hz / 3000.0) * np.sin(2 * np.pi * hz * (1 + off) * t + rng.uniform(0, 0.6)) * np.exp(-t / long)
    y *= 1 - np.exp(-t / 0.0006)
    tick = rng.standard_normal(n) * np.exp(-t / 0.0022)
    return y + 0.16 * S.sosfilt(S.butter(2, [1500, 6500], 'band', fs=SR, output='sos'), tick)


def main():
    rng = np.random.default_rng(1225)
    out = np.zeros(int(6.6 * SR))
    at = 0.02
    for ring in range(3):
        end = at + 1.25
        first = True
        while at < end:
            n = min(int(1.9 * SR), len(out) - int(at * SR))
            hard = rng.uniform(0.75, 1.0) * (0.8 if first else 1.0)
            out[int(at * SR):int(at * SR) + n] += hard * strike(rng, n, hard)
            at += (1 / 14.0) * rng.uniform(0.93, 1.07)
            first = False
        at += 0.62
    out = S.sosfilt(S.butter(2, 300, 'high', fs=SR, output='sos'), out)
    out = S.sosfilt(S.butter(1, 5200, 'low', fs=SR, output='sos'), out)      # (across a hall, not at the ear)
    out[-int(0.5 * SR):] *= np.linspace(1, 0, int(0.5 * SR)) ** 2
    out *= 0.7 / np.abs(out).max()
    wav = os.path.join(sys.argv[1], 'alarm_bell.wav')
    sf.write(wav, out, SR, subtype='PCM_16')
    ogg = REPO + '/assets/sfx/alarm_bell.ogg'
    subprocess.run([imageio_ffmpeg.get_ffmpeg_exe(), '-y', '-loglevel', 'error', '-i', wav, '-map_metadata', '-1', '-c:a', 'libvorbis', '-q:a', '6', ogg], check=True)
    env = [np.sqrt(np.mean(out[i:i + SR // 5] ** 2)) for i in range(0, len(out) - SR // 5, SR // 5)]
    print('%.2f s, %d bytes, loudness every 0.2 s (dB): %s' % (len(out) / SR, os.path.getsize(ogg), ' '.join('%.0f' % (20 * np.log10(e + 1e-9)) for e in env)))


main()
