"""What a basket sounds like (hoop_cheer.gd): the scoreboard's buzzer in a school's gym and a little rocket, cut from CC0 recordings on freesound.org
(CREDITS.md). Nothing is added to them; the bang is held down so that what follows it is heard as well.
    python hoop_sounds.py <folder with 719952, 140726 and 394174, as .mp3 or .wav, their names beginning with the number> <folder for the oggs>
  hoop_buzzer   719952  "High school basketball game with crowd noise", 158.1 s in: one buzz, and the gym after it
  hoop_rocket   140726  "tiny_rocket": it goes up, whistling
  hoop_pop      394174  "Single Firework", heard from a way off"""
import glob, os, subprocess, sys
import numpy as np, soundfile as sf, imageio_ffmpeg
from scipy import ndimage as N, signal as S
SR = 44100
#        name          from    at (s)  long  fade in, out  nothing under (Hz)  loudest  held down to (of its peak)
CUTS = [('hoop_buzzer', 719952, 158.112, 2.0, .004, .75, 170, .7, 1.),
        ('hoop_rocket', 140726, .02, .8, .004, .3, 500, .5, 1.),
        ('hoop_pop', 394174, .004, 1.3, .001, .7, 60, .8, .16)]

for name, number, at, long, up, down, low, peak, hold in CUTS:
    x, sr = sf.read(glob.glob(os.path.join(sys.argv[1], '%d*' % number))[0], always_2d=True)
    x = x[max(0, int((at - 1) * sr)):int((at + long + .5) * sr)].mean(1)
    at = min(at, 1.)
    x = S.sosfiltfilt(S.butter(2, low, 'high', fs=sr, output='sos'), x)
    y = S.resample_poly(x[int(at * sr):int((at + long) * sr)], SR // 300, sr // 300) if sr != SR else x[int(at * sr):int((at + long) * sr)].copy()
    n, m = int(up * SR), int(down * SR)
    y[:n] *= np.linspace(0, 1, n)
    y[-m:] *= np.cos(np.linspace(0, np.pi / 2, m)) ** 2
    y /= np.abs(y).max()
    if hold < 1:
        loud = N.uniform_filter1d(N.maximum_filter1d(np.abs(y), SR // 100), SR // 200)
        y *= hold / np.maximum(loud, hold)
    y *= peak / np.abs(y).max()
    wav = os.path.join(sys.argv[2], name + '.wav')
    sf.write(wav, y, SR)
    subprocess.run([imageio_ffmpeg.get_ffmpeg_exe(), '-y', '-loglevel', 'error', '-i', wav, '-map_metadata', '-1', '-c:a', 'libvorbis', '-q:a', '6', wav[:-3] + 'ogg'], check=True)
    os.remove(wav)
    print(name, round(len(y) / SR, 2), 's, loudest 50 ms', round(max(np.sqrt((y[i:i + SR // 20] ** 2).mean()) for i in range(0, len(y) - SR // 20, SR // 100)), 3))
