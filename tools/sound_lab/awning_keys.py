"""The notes of the music store's awning (scripts/awning_piano.gd): a small upright piano, built, no recording in it.
    python tools/sound_lab/awning_keys.py <folder for the .wav files>      (needs numpy; ffmpeg makes them .ogg: assets/awning_keys/README.txt)
Every fourth semitone from C#2 to A6; the game plays the ones between a little faster or slower.
A struck string, three to a note: its partials a little sharper than whole multiples (it is stiff), as loud as the hammer leaves them
(it strikes an eighth of the way along, and its felt swallows the high ones), each dying the sooner the higher it is, first quickly,
then slowly; the knock of the key and the hammer; the soundboard."""
import sys, wave
import numpy as np

R = 44100
LONG = 2.6      # s


def note(m, rng):
    f0 = 440.0 * 2 ** ((m - 69) / 12.0)
    n = int(R * LONG)
    t = np.arange(n) / R
    stiff = 1.6e-4 * 2 ** ((m - 48) / 11.0) if m > 48 else 1.6e-4
    y = np.zeros(n)
    k = 1
    while k <= 46:
        f = k * f0 * np.sqrt((1 + stiff * k * k) / (1 + stiff))
        if f > 11000:
            break
        loud = abs(np.sin(np.pi * k / 8.0)) * 0.92 + 0.08
        loud *= k ** -0.85 * np.exp(-(f / (2300.0 + 9.0 * m)) ** 1.15)
        slow = 0.55 + 0.011 * (m - 36) + (f / 2600.0) ** 1.25          # 1/s
        fast = slow * 3.6 + 1.2
        for cents, share in ((-0.55, 0.32), (0.0, 0.38), (0.6, 0.30)):
            ff = f * 2 ** (cents / 1200.0)
            env = 0.62 * np.exp(-fast * t) + 0.38 * np.exp(-slow * t)
            y += loud * share * env * np.sin(2 * np.pi * ff * t + rng.uniform(-0.25, 0.25))
        k += 1
    y *= 1 - np.exp(-t / (0.0011 + 0.0011 * 2 ** ((60 - m) / 24.0)))     # (the felt gives a little)
    # the knock: wood under the key, felt on the string
    noise = rng.normal(size=n)
    low = np.zeros(n)
    a = 0.0
    c = 1 - np.exp(-2 * np.pi * 420.0 / R)
    for i in range(int(0.12 * R)):
        a += c * (noise[i] - a)
        low[i] = a
    knock = low * np.exp(-t * 62.0) * 1.1 + 0.22 * np.sin(2 * np.pi * 96 * t) * np.exp(-t * 38.0)
    y = y / np.max(np.abs(y)) + knock * 0.30
    # the soundboard: a short bright-to-dull smear under it
    ir_n = int(0.11 * R)
    ir = rng.normal(size=ir_n) * np.exp(-np.arange(ir_n) / R * 46.0)
    ir = np.convolve(ir, np.ones(9) / 9.0, 'same')
    ir /= np.sqrt(np.sum(ir ** 2))
    N = 1 << int(np.ceil(np.log2(n + ir_n)))
    wet = np.fft.irfft(np.fft.rfft(y, N) * np.fft.rfft(ir, N), N)[:n]
    y = y + 0.16 * wet
    # as loud to the ear all the way up, going by its first third of a second
    sp = np.abs(np.fft.rfft(y[:int(0.35 * R)])) ** 2
    fr = np.fft.rfftfreq(int(0.35 * R), 1 / R)
    f2 = fr ** 2
    aw = (12194.0 ** 2 * f2 ** 2) / ((f2 + 20.6 ** 2) * np.sqrt((f2 + 107.7 ** 2) * (f2 + 737.9 ** 2)) * (f2 + 12194.0 ** 2) + 1e-9)
    heard = np.sqrt(np.sum(sp * aw ** 2))
    y *= 1.0 / heard
    fade = int(0.7 * R)
    y[-fade:] *= 0.5 + 0.5 * np.cos(np.linspace(0, np.pi, fade))
    return y


if __name__ == '__main__':
    out = sys.argv[1]
    got = {m: note(m, np.random.default_rng(m)) for m in range(37, 94, 4)}
    # (half way between as loud to the ear and as loud to the meter: a low note as loud as a high one to the ear is a boom)
    for m in got:
        got[m] = got[m] / np.sqrt(np.max(np.abs(got[m])))
    top = max(np.max(np.abs(y)) for y in got.values())
    for m, y in got.items():
        w = wave.open('%s/note_%d.wav' % (out, m), 'wb')
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(R)
        w.writeframes((y / top * 0.84 * 32767).astype('<i2').tobytes())
        w.close()
        s = np.abs(np.fft.rfft(y[2000:2000 + 65536] * np.hanning(65536), 1 << 20))
        f0 = 440.0 * 2 ** ((m - 69) / 12.0)
        a, b = int(f0 * 0.95 * (1 << 20) / R), int(f0 * 1.05 * (1 << 20) / R)
        f = (a + np.argmax(s[a:b])) * R / (1 << 20)
        print('note %d: %.2f Hz, %.1f cents off, peak %.2f' % (m, f, 1200 * np.log2(f / f0), np.max(np.abs(y)) / top * 0.84))
