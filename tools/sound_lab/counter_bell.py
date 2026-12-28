"""The service bell on a counter (power_triggers.gd "button_bell"): one ding, cut from a CC0 recording of a bicycle's bell on freesound.org
(sound 405628; CREDITS.md). A bicycle's bell is the same small steel cup, and rings many times for one push: this is the last clear stroke of its sixth
ring, left to die away. Nothing is added to it.
    python counter_bell.py <the recording, 44.1 kHz mono wav> <folder for the ogg>"""
import os, sys, subprocess
import numpy as np, soundfile as sf, imageio_ffmpeg
from scipy import signal as S
SR = 44100
AT, LONG = 17.9022, 1.9      # where the stroke begins, how much of it (s)
FADE_IN, FADE_OUT = 0.0008, 0.6
LOW = 400                    # everything under this is the room and the hand (Hz)
PEAK = 0.8

x, sr = sf.read(sys.argv[1])
assert sr == SR and x.ndim == 1
x = S.sosfilt(S.butter(2, LOW, 'high', fs=SR, output='sos'), x)   # (before the cut: the filter has settled by then)
y = x[int(AT * SR):int((AT + LONG) * SR)].copy()
n, m = int(FADE_IN * SR), int(FADE_OUT * SR)
y[:n] *= np.linspace(0, 1, n)
y[-m:] *= np.cos(np.linspace(0, np.pi / 2, m)) ** 2
y *= PEAK / np.abs(y).max()
wav = os.path.join(sys.argv[2], 'counter_bell.wav')
sf.write(wav, y, SR)
subprocess.run([imageio_ffmpeg.get_ffmpeg_exe(), '-y', '-loglevel', 'error', '-i', wav, '-map_metadata', '-1', '-c:a', 'libvorbis', '-q:a', '6', wav[:-3] + 'ogg'], check=True)
os.remove(wav)
print('counter_bell', len(y) / SR, 's, loudest 50 ms', max(np.sqrt((y[i:i + SR // 20] ** 2).mean()) for i in range(0, SR // 2, SR // 100)))
