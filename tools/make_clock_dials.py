"""The clocks' dials (clock_props.gd): assets/textures/clocks/dials.png, 2048 x 1024, cells of 512 (the last is free).
    0 school      1 enamel     2 cuckoo     3 heaven
    4 ember       5 castle     6 moon (an arch over a dial)
Numbers are Roman, drawn here stroke by stroke, or plain digits in Inter: nothing invented, nothing that could be read as anything else.
    C:\\devtools\\voicegen\\venv\\Scripts\\python.exe -I tools/make_clock_dials.py"""
import math, os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

REPO = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
S = 4                 # drawn this much bigger
N = 512 * S
C = N / 2
rng = np.random.default_rng(1226)
ROMAN = ['XII', 'I', 'II', 'III', 'IIII', 'V', 'VI', 'VII', 'VIII', 'IX', 'X', 'XI']   # (IIII, as clocks have it)


def noise(n, cells, octaves=4):
    out = np.zeros((n, n))
    for o in range(octaves):
        k = cells * 2 ** o
        g = Image.fromarray((rng.random((k, k)) * 255).astype('uint8')).resize((n, n), Image.BICUBIC)
        out += np.asarray(g, float) / 255 / 2 ** o
    out -= out.min()
    return out / out.max()


def ground(col, amount=0.06, cells=6):
    f = 1 + amount * (noise(N // 2, cells) - 0.5) * 2
    a = np.clip(np.array(col)[None, None, :] * f[:, :, None], 0, 255).astype('uint8')
    return Image.fromarray(a).resize((N, N), Image.BICUBIC)


def at(r, deg):   # (deg from the top, clockwise; r 1 the rim)
    a = math.radians(deg)
    return C + math.sin(a) * r * C, C - math.cos(a) * r * C


def ring(d, r, w, col):
    r0 = (r + w / 2) * C
    d.ellipse([C - r0, C - r0, C + r0, C + r0], outline=col, width=max(1, int(w * C)))


def ray(d, deg, r0, r1, w0, col, w1=None):
    w1 = w0 if w1 is None else w1
    a = math.radians(deg)
    t = (math.cos(a), math.sin(a))
    p, q = at(r0, deg), at(r1, deg)
    d.polygon([(p[0] - t[0] * w0 * C / 2, p[1] - t[1] * w0 * C / 2), (p[0] + t[0] * w0 * C / 2, p[1] + t[1] * w0 * C / 2),
               (q[0] + t[0] * w1 * C / 2, q[1] + t[1] * w1 * C / 2), (q[0] - t[0] * w1 * C / 2, q[1] - t[1] * w1 * C / 2)], fill=col)


def roman(word, h, col):
    """A numeral in thick and thin strokes with flat feet, h high."""
    thick, thin, foot = h * 0.17, h * 0.06, h * 0.05
    wide = {'I': 0.30, 'V': 0.74, 'X': 0.76}
    w = sum(wide[c] for c in word) * h
    im = Image.new('RGBA', (int(w + h * 0.2), int(h * 1.1)), (*col[:3], 0))
    d = ImageDraw.Draw(im)
    x, y0, y1 = h * 0.1, h * 0.05, h * 1.05
    def foot_at(cx, y, half):
        d.rectangle([cx - half, y - foot / 2 if y > h / 2 else y, cx + half, y + (0 if y > h / 2 else foot)], fill=col)
    for c in word:
        W = wide[c] * h
        l, r = x + W * 0.17, x + W * 0.83
        if c == 'I':
            m = x + W / 2
            d.rectangle([m - thick / 2, y0, m + thick / 2, y1], fill=col)
            foot_at(m, y0, W * 0.47); foot_at(m, y1, W * 0.47)
        elif c == 'V':
            m = x + W / 2
            d.polygon([(l - thick / 2, y0), (l + thick / 2, y0), (m + thin, y1), (m - thin, y1)], fill=col)
            d.polygon([(r - thin / 2, y0), (r + thin / 2, y0), (m + thin, y1), (m, y1)], fill=col)
            foot_at(l, y0, W * 0.17); foot_at(r, y0, W * 0.14)
        else:
            d.polygon([(l - thick / 2, y0), (l + thick / 2, y0), (r + thick / 2, y1), (r - thick / 2, y1)], fill=col)
            d.polygon([(r - thin / 2, y0), (r + thin / 2, y0), (l + thin / 2, y1), (l - thin / 2, y1)], fill=col)
            for px in (l, r):
                foot_at(px, y0, W * 0.16); foot_at(px, y1, W * 0.16)
        x += W
    return im


def numerals(im, r, h, col, squeeze=1.0):
    for i, word in enumerate(ROMAN):
        g = roman(word, h * C, col)
        if len(word) > 2:
            g = g.resize((int(g.width * 0.84 * squeeze), g.height), Image.LANCZOS)
        g = g.rotate(-30 * i, expand=True, resample=Image.BICUBIC)
        x, y = at(r, 30 * i)
        im.paste(g, (int(x - g.width / 2), int(y - g.height / 2)), g)


def star(d, x, y, r, col, points=5, inner=0.42, turn=0.0):
    p = []
    for i in range(points * 2):
        a = math.pi * i / points + turn
        q = r if i % 2 == 0 else r * inner
        p.append((x + math.sin(a) * q, y - math.cos(a) * q))
    d.polygon(p, fill=col)


def soft_dark(im, edge=0.25, power=3.0):   # (a dial is a little darker to its rim)
    y, x = np.mgrid[0:N, 0:N]
    r = np.hypot(x - C, y - C) / C
    f = 1 - edge * np.clip(r, 0, 1.1) ** power
    return Image.fromarray(np.clip(np.asarray(im, float) * f[:, :, None], 0, 255).astype('uint8'))


def cracks(im, col, n, seed):   # (hair cracks in old enamel)
    r = np.random.default_rng(seed)
    over = Image.new('RGBA', im.size, (*col, 0))
    d = ImageDraw.Draw(over)
    for _ in range(n):
        a = r.uniform(0, 360)
        p = [at(r.uniform(0.9, 1.0), a)]
        x, y = p[0]
        h = math.atan2(C - y, C - x) + r.uniform(-0.7, 0.7)
        for _ in range(r.integers(8, 26)):
            h += r.uniform(-0.35, 0.35)
            x += math.cos(h) * C * 0.03; y += math.sin(h) * C * 0.03
            p.append((x, y))
        d.line(p, fill=(*col, 70), width=S)
    im.paste(over, (0, 0), over)


def school():
    im = soft_dark(ground((243, 243, 238), 0.012), 0.06)
    d = ImageDraw.Draw(im)
    ink = (24, 25, 28)
    for i in range(60):
        big = i % 5 == 0
        ray(d, i * 6, 0.955, 0.875 if big else 0.915, 0.022 if big else 0.009, ink)
    f = ImageFont.truetype(REPO + '/assets/fonts/Inter-SemiBold.otf', int(0.205 * C))
    for h in range(1, 13):
        x, y = at(0.72, h * 30)
        d.text((x, y), str(h), font=f, fill=ink, anchor='mm')
    star(d, C, C - 0.36 * C, 0.045 * C, (188, 42, 36))
    return im


def enamel():
    im = soft_dark(ground((240, 232, 212), 0.03), 0.16)
    cracks(im, (120, 96, 66), 9, 4)
    d = ImageDraw.Draw(im)
    ink = (28, 24, 26)
    ring(d, 0.945, 0.007, ink); ring(d, 0.885, 0.007, ink)
    for i in range(60):
        ray(d, i * 6, 0.945, 0.885, 0.024 if i % 5 == 0 else 0.007, ink)
    numerals(im, 0.715, 0.235, ink)
    ring(d, 0.5, 0.006, (150, 110, 48))
    for i in range(12):
        x, y = at(0.44, i * 30)
        d.ellipse([x - 0.012 * C, y - 0.012 * C, x + 0.012 * C, y + 0.012 * C], fill=(150, 110, 48))
    for i in range(16):
        ray(d, i * 22.5, 0.05, 0.3 if i % 2 == 0 else 0.22, 0.05, (190, 152, 84), 0.002)
    return im


def cuckoo():
    a = noise(N // 2, 3, 3)
    y, x = np.mgrid[0:N // 2, 0:N // 2]
    grain = 0.5 + 0.5 * np.sin((x / 26.0 + a * 9.0) * 1.0)
    f = 0.78 + 0.22 * grain + 0.1 * noise(N // 2, 60, 2)
    im = Image.fromarray(np.clip(np.array((92, 56, 32))[None, None] * f[:, :, None], 0, 255).astype('uint8')).resize((N, N), Image.BICUBIC)
    im = soft_dark(im, 0.3)
    d = ImageDraw.Draw(im)
    ring(d, 0.95, 0.03, (52, 31, 18)); ring(d, 0.5, 0.02, (52, 31, 18))
    for i in range(60):
        px, py = at(0.9, i * 6)
        q = (0.012 if i % 5 else 0.02) * C
        d.ellipse([px - q, py - q, px + q, py + q], fill=(233, 220, 190))
    numerals(im, 0.7, 0.27, (238, 227, 200))
    for i in range(8):
        ray(d, i * 45, 0.1, 0.42, 0.11, (66, 40, 23), 0.01)
    return im


def heaven():
    im = soft_dark(ground((246, 240, 226), 0.035), 0.1)
    d = ImageDraw.Draw(im)
    blue, gold, deep = (52, 86, 150), (206, 160, 62), (150, 106, 34)
    r0 = 0.96 * C
    d.ellipse([C - r0, C - r0, C + r0, C + r0], fill=blue)
    for i in range(60):
        px, py = at(0.905, i * 6)
        if i % 5 == 0:
            star(d, px, py, 0.042 * C, (250, 226, 150), 5, 0.42, math.radians(i * 6))
        else:
            d.ellipse([px - 0.009 * C, py - 0.009 * C, px + 0.009 * C, py + 0.009 * C], fill=(226, 232, 246))
    r1 = 0.85 * C
    d.ellipse([C - r1, C - r1, C + r1, C + r1], fill=(247, 241, 228))
    ring(d, 0.85, 0.018, gold); ring(d, 0.965, 0.02, gold)
    numerals(im, 0.68, 0.235, deep)
    for i in range(24):
        ray(d, i * 15, 0.13, 0.47 if i % 2 == 0 else 0.36, 0.05, gold if i % 2 == 0 else (228, 190, 104), 0.002)
    d.ellipse([C - 0.17 * C, C - 0.17 * C, C + 0.17 * C, C + 0.17 * C], fill=(236, 198, 104))
    ring(d, 0.17, 0.012, deep)
    return im


def ember():
    f = noise(N // 2, 7, 5)
    base = np.array((26, 20, 20))[None, None] * (0.6 + 0.8 * f[:, :, None])
    im = Image.fromarray(np.clip(base, 0, 255).astype('uint8')).resize((N, N), Image.BICUBIC)
    hot = Image.new('RGBA', (N, N), (0, 0, 0, 0))
    d = ImageDraw.Draw(hot)
    red, orange = (232, 60, 14, 255), (255, 140, 34, 255)
    ring(d, 0.95, 0.018, red); ring(d, 0.5, 0.012, red)
    for i in range(60):
        ray(d, i * 6, 0.94, 0.86 if i % 5 == 0 else 0.905, 0.03 if i % 5 == 0 else 0.009, orange if i % 5 == 0 else red, 0.004)
    font = ImageFont.truetype(REPO + '/assets/fonts/NewRocker-Regular.ttf', int(0.29 * C))
    for i, w in enumerate(ROMAN):
        g = Image.new('RGBA', (int(0.8 * C), int(0.44 * C)), (0, 0, 0, 0))
        ImageDraw.Draw(g).text((g.width / 2, g.height / 2), w, font=font, fill=orange, anchor='mm')
        if len(w) > 2:
            g = g.resize((int(g.width * 0.78), g.height), Image.LANCZOS)
        g = g.rotate(-30 * i, expand=True, resample=Image.BICUBIC)
        x, y = at(0.685, 30 * i)
        hot.alpha_composite(g, (int(x - g.width / 2), int(y - g.height / 2)))
    r = np.random.default_rng(9)
    for _ in range(7):   # the cracks it burns through
        a = r.uniform(0, 360)
        x, y = at(0.08, a); h = math.radians(a - 90); p = [(x, y)]
        for _ in range(12):
            h += r.uniform(-0.6, 0.6)
            x += math.cos(h) * C * 0.03; y += math.sin(h) * C * 0.03
            p.append((x, y))
        for w, c in ((9, red), (3, orange)):
            d.line(p, fill=c, width=w * S // 2, joint='curve')
    halo = hot.filter(ImageFilter.GaussianBlur(10 * S))
    im = Image.fromarray(np.clip(np.asarray(im, float) + np.asarray(halo, float)[:, :, :3] * np.asarray(halo, float)[:, :, 3:] / 255 * 0.55, 0, 255).astype('uint8'))
    im.paste(hot, (0, 0), hot)
    return im


def castle():
    im = soft_dark(ground((34, 46, 74), 0.16, 9), 0.3)
    d = ImageDraw.Draw(im)
    gold = (206, 164, 82)
    ring(d, 0.955, 0.028, gold); ring(d, 0.49, 0.022, gold)
    for i in range(60):
        ray(d, i * 6, 0.94, 0.86 if i % 5 == 0 else 0.9, 0.02 if i % 5 == 0 else 0.009, gold)
    numerals(im, 0.67, 0.25, gold)
    for i in range(16):
        ray(d, i * 22.5, 0.12, 0.44 if i % 2 == 0 else 0.32, 0.075, gold if i % 2 == 0 else (168, 84, 40), 0.002)
    r0 = 0.17 * C
    d.ellipse([C - r0, C - r0, C + r0, C + r0], fill=(222, 184, 100))
    n = noise(N // 2, 26, 3)
    worn = Image.fromarray(((n > 0.74) * 150).astype('uint8')).resize((N, N), Image.BICUBIC).filter(ImageFilter.GaussianBlur(S))
    im.paste(ground((58, 52, 50), 0.2, 9), (0, 0), worn)   # (paint gone, down to the iron)
    return im


def moon():
    im = ground((24, 36, 78), 0.12, 4)
    d = ImageDraw.Draw(im)
    r = np.random.default_rng(21)
    for _ in range(46):
        x, y, q = r.uniform(0.05, 0.95) * N, r.uniform(0.04, 0.8) * N, r.uniform(0.008, 0.026) * C
        star(d, x, y, q * 1.6, (240, 214, 140), 5, 0.42, r.uniform(0, 1))
    m = (N * 0.5, N * 0.46, N * 0.21)
    d.ellipse([m[0] - m[2], m[1] - m[2], m[0] + m[2], m[1] + m[2]], fill=(236, 204, 122))
    d.ellipse([m[0] - m[2] * 0.5, m[1] - m[2] * 1.02, m[0] + m[2] * 1.4, m[1] + m[2] * 0.88], fill=(27, 40, 84))   # (a new moon lying back)
    for i, (cy, c) in enumerate(((0.86, (60, 82, 122)), (0.95, (38, 58, 92)))):   # hills
        d.polygon([(0, N)] + [(N * t / 40, N * (cy + 0.045 * math.sin(t * 0.42 + i * 2.1) + 0.02 * math.sin(t * 0.9))) for t in range(41)] + [(N, N)], fill=c)
    return im


def main():
    sheet = Image.new('RGB', (2048, 1024))
    for i, make in enumerate((school, enamel, cuckoo, heaven, ember, castle, moon)):
        sheet.paste(make().convert('RGB').resize((512, 512), Image.LANCZOS), (i % 4 * 512, i // 4 * 512))
    sheet.save(REPO + '/assets/textures/clocks/dials.png', optimize=True)


main()
