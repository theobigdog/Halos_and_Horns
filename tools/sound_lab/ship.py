"""The new sounds as the game would load them: assets/sfx/<id>.ogg and the voices in assets/tutorial/voice_a and voice_b (nothing loads them yet)."""
import os, sys, json, subprocess, glob, shutil
import numpy as np, soundfile as sf, imageio_ffmpeg
FF = imageio_ffmpeg.get_ffmpeg_exe(); W = 'E:/PersonalProjects/v015_previews/night_dec24/sound_work'; REPO = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..')); tot = 0
def ogg(src, dst, q):
    subprocess.run([FF, '-y', '-loglevel', 'error', '-i', src, '-map_metadata', '-1', '-c:a', 'libvorbis', '-q:a', str(q), dst], check=True); return os.path.getsize(dst)
os.makedirs(REPO + '/assets/sfx', exist_ok=True)
for n in json.load(open(W + '/levels.json')):
    d = f'{REPO}/assets/sfx/{n["id"]}.ogg'; tot += ogg(f'{W}/final/{n["id"]}.wav', d, 6); a, sr = sf.read(f'{W}/final/{n["id"]}.wav'); b, _ = sf.read(d)
    if len(a) != len(b): print('LENGTH', n['id'], len(a), len(b))
    if n['loop']: b = b if b.ndim == 1 else b.mean(1); print(n['id'], 'seam step %.4f, usual step %.4f' % (abs(b[0] - b[-1]), np.percentile(np.abs(np.diff(b)), 99)))
print('sounds %.2f MB' % (tot / 1e6)); v = 0
for x in 'AB':
    o = f'{REPO}/assets/tutorial/voice_{x.lower()}'; os.makedirs(o, exist_ok=True); L = {}
    for f in sorted(glob.glob(f'{W}/voice{x}/*.wav')): v += ogg(f, f'{o}/{os.path.basename(f)[:-4]}.ogg', 5)
    for w in ('angel', 'demon'): L.update(json.load(open(f'{W}/voice{x}/lines_{w}.json')))
    json.dump(dict(sorted(L.items())), open(o + '/lines.json', 'w', newline='\n'), indent='\t')
print('voices %.2f MB' % (v / 1e6))
