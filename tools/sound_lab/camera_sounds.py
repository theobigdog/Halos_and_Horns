"""The instant camera (camera_props.gd): its shutter and the little motor that pushes the picture out, cut from two CC0 recordings on freesound.org
(Dec 28; assets/sfx/README.txt).
    python camera_sounds.py <folder with the recordings, <sound id>.ogg> <folder for the wavs and oggs>"""
import os, sys, subprocess
import numpy as np, soundfile as sf, imageio_ffmpeg
from toy_sounds import SR, cut, fades
from scipy import signal as S

SNAP = (271378, 2.115, 2.56, 160)     # the latches of an old trunk: a small click (the button), then two hard ones, 6 hundredths apart
MOTOR = (666285, 15.585, 16.93, 140)  # a toy car's works: it starts with a clack, whirrs and stops with another
FASTER = 1.12                         # ...a little smaller than it is


def main(src, dst):
    os.makedirs(dst, exist_ok=True)
    snap = fades(cut(src, *SNAP), 0.003, 0.12)
    n = int(0.10 * SR)
    snap[:n] *= 0.55                  # (the button is quieter than the shutter)
    m = cut(src, *MOTOR)
    motor = fades(S.resample(m, int(len(m) / FASTER)), 0.004, 0.04)
    for name, y, peak in [('camera_snap', snap, 0.7), ('camera_motor', motor, 0.45)]:
        y = y * peak / np.abs(y).max()
        wav = os.path.join(dst, name + '.wav'); sf.write(wav, y, SR)
        print('%-13s %.2f s, peak at %.3f, %.1f dB on average' % (name, len(y) / SR, np.abs(y).argmax() / SR, 20 * np.log10(np.sqrt((y ** 2).mean()))))
        subprocess.run([imageio_ffmpeg.get_ffmpeg_exe(), '-y', '-loglevel', 'error', '-i', wav, '-map_metadata', '-1', '-c:a', 'libvorbis', '-q:a', '6', os.path.join(dst, name + '.ogg')], check=True)


if __name__ == '__main__':
    main(sys.argv[1], sys.argv[2])
