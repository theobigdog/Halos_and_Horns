"""The bicycle's bell and the tricycle's horn (sports_props.gd), cut from two CC0 recordings on freesound.org (Dec 27; CREDITS.md):
one ring of sound 405628, and the second honk of sound 468441 with the breath the bulb takes back.
    python bike_bell_horn.py <bell recording, 44.1 kHz mono wav> <horn recording, the same> <folder for the oggs>"""
import os, sys, subprocess
import numpy as np, soundfile as sf, imageio_ffmpeg
from scipy import signal as S
SR = 44100
CUTS = {'bicycle_bell': (0, 7.47, 1.9, 0.7, 150), 'bulb_horn': (1, 0.575, 0.55, 0.12, 90)}   # which, from, how long, fade out (s), low cut (Hz)
LOUD = {'bicycle_bell': 0.70, 'bulb_horn': 0.80}   # the peak

for name, (which, at, long, fade, low) in CUTS.items():
    x, sr = sf.read(sys.argv[1 + which])
    assert sr == SR and x.ndim == 1
    y = x[int(at * SR):int((at + long) * SR)].copy()
    y = S.sosfilt(S.butter(2, low, 'high', fs=SR, output='sos'), y)
    n, m = int(0.004 * SR), int(fade * SR)
    y[:n] *= np.linspace(0, 1, n)
    y[-m:] *= np.cos(np.linspace(0, np.pi / 2, m)) ** 2
    y *= LOUD[name] / np.abs(y).max()
    wav = os.path.join(sys.argv[3], name + '.wav')
    sf.write(wav, y, SR)
    subprocess.run([imageio_ffmpeg.get_ffmpeg_exe(), '-y', '-loglevel', 'error', '-i', wav, '-map_metadata', '-1', '-c:a', 'libvorbis', '-q:a', '6', wav[:-3] + 'ogg'], check=True)
    print(name, len(y) / SR, 's, rms', np.sqrt((y ** 2).mean()))
