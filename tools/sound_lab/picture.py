"""Sounds side by side as pictures (time across, pitch up on an ear's scale, brighter = louder): picture.py <out.png> <a.wav> <b.wav> ...   Rows of 4."""
import sys, os
import numpy as np
from PIL import Image, ImageDraw
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import lab
def one(p, w=460, h=230, sec=None):
    x, sr = lab.read(p); m = lab.mono(x); n = 2048; H = max(int(len(m) / w), 32); m2 = np.pad(m, (n // 2, n))
    F = np.abs(np.fft.rfft(np.lib.stride_tricks.sliding_window_view(m2, n)[::H][:w] * np.hanning(n), 4096)); f = np.fft.rfftfreq(4096, 1 / sr)
    y = 40 * 2 ** (np.arange(h) / h * np.log2(18000 / 40)); D = np.stack([np.interp(y, f, r, right=0) for r in F], 1); D = lab.to_db(D / (D.max() + 1e-9)); v = np.clip((D + 65) / 65, 0, 1)[::-1]
    im = np.stack([np.clip(v * 2.2 - .2, 0, 1), np.clip(v * 2 - .9, 0, 1), np.clip(np.sin(v * np.pi) * .7 + (v > .9) * .3, 0, 1)], 2)
    I = Image.new('RGB', (w + 6, h + 44), (18, 19, 28)); I.paste(Image.fromarray((im * 255).astype(np.uint8)), (3, 18)); d = ImageDraw.Draw(I); l = lab.look(x, sr)
    d.text((4, 3), os.path.basename(p)[:44], fill=(255, 220, 120)); d.text((4, h + 20), '%.2f s  loud %.1f  full %.1f  moves %.1f  att %d ms' % (l['seconds'], l['loud'], l['full'], l['moves'], l['attack_ms']), fill=(200, 200, 200))
    for hz in (100, 1000, 3200, 10000): yy = 18 + h - int(np.log2(hz / 40) / np.log2(18000 / 40) * h); d.line([(3, yy), (9, yy)], fill=(255, 255, 255)); d.text((11, yy - 6), str(hz), fill=(150, 150, 150))
    e = np.sqrt(np.maximum(np.convolve(m ** 2, np.ones(400) / 400, 'same'), 0)); e = e[np.linspace(0, len(e) - 1, w).astype(int)]; e = e / (e.max() + 1e-9); d.line([(3 + i, 18 + h - 1 - int(v * 40)) for i, v in enumerate(e)], fill=(120, 255, 160))
    return I
if __name__ == '__main__':
    P = [one(p) for p in sys.argv[2:]]; c = min(int(os.environ.get("COLS", 4)), len(P)); r = -(-len(P) // c); w, h = P[0].size; I = Image.new('RGB', (w * c, h * r))
    for i, p in enumerate(P): I.paste(p, (i % c * w, i // c * h))
    I.save(sys.argv[1]); print(I.size)
