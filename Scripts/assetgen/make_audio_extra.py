"""Sounds added in 0.6.0. A separate file with its own random seed, so make_audio.py keeps producing identical files."""
import numpy as np, wave, os
from scipy.signal import butter, sosfilt
SR = 32000
O = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "game", "assets", "audio")
rng = np.random.default_rng(60)
def f(x, lo=None, hi=None, o=2):
    s = butter(o, [lo, hi], 'band', fs=SR, output='sos') if lo and hi else butter(o, lo or hi, 'high' if lo else 'low', fs=SR, output='sos')
    return sosfilt(s, x, axis=0)
def t(d): return np.arange(int(d * SR)) / SR
def N(d): return rng.standard_normal(int(d * SR))
def loop(x, x0):
    n = int(x0 * SR); w = np.linspace(0, 1, n); y = x[:-n].copy(); y[:n] = x[:n] * np.sqrt(w) + x[-n:] * np.sqrt(1 - w); return y
def save(n, x, p=.8):
    x = (x / np.max(np.abs(x)) * p * 32767).astype('<i2')
    with wave.open(f"{O}/{n}.wav", "wb") as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes(x.tobytes())
# siren: slow wail between 620 and 1240 Hz, whole cycles so that it loops
d = 4.0; q = t(d); fr = 930 - 310 * np.cos(2 * np.pi * q / d); ph = np.cumsum(fr) / SR; ph *= round(ph[-1]) / ph[-1]
x = sum(np.sin(2 * np.pi * k * ph) / k ** 1.3 for k in range(1, 8)); save("siren", np.tanh(x * 1.2), .7)
# fishing: rod whip and line, plop of the float, ratchet of the reel
q = t(.5); save("cast", f(N(.5), 700, 5200) * np.exp(-((q - .12) / .06) ** 2) + .35 * f(N(.5), 3000, 9000) * np.exp(-((q - .28) / .12) ** 2), .55)
q = t(.4); save("plop", np.sin(2 * np.pi * (260 * q + 320 * q * q)) * np.exp(-q * 17) + .3 * f(N(.4), 600, 4000) * np.exp(-q * 24), .6)
x = np.zeros(SR); c = f(N(.02), 2500, 9000) * np.exp(-t(.02) * 260)
for k in range(20): i = k * SR // 20; x[i:i + len(c)] += c * rng.uniform(.7, 1)
save("reel", x, .5)
# room tone of a shop: air conditioning, fridge hum, a trace of voices
d = 7.0; q = t(d); x = f(N(d), 60, 420) * .7 + f(N(d), 900, 2600) * .05 + .10 * np.sin(2 * np.pi * 100 * q) + .05 * np.sin(2 * np.pi * 200 * q)
x += f(N(d), 300, 1100) * .22 * np.clip(f(N(d), None, 3.0) * 60, 0, 1); save("room", loop(x, 1.0), .5)
# door bell of a shop
q = t(1.3); save("chime", sum(a * np.sin(2 * np.pi * h * q) * np.exp(-q * e) for h, a, e in ((1318, 1, 4), (2637, .4, 7), (3950, .2, 11))) + .8 * np.where(q > .22, np.sin(2 * np.pi * 1046 * q) * np.exp(-(q - .22) * 4), 0), .5)

# 0.7.0: steps on planks and on wet ground. Own random seed, the sounds above stay identical.
rng = np.random.default_rng(70)
for i in range(4):
    q = t(.20); fr = 148 + i * 17
    x = f(N(.20), 300, 2600) * np.exp(-q * 60) * .55 + np.sin(2 * np.pi * fr * q) * np.exp(-q * 30) + .45 * np.sin(2 * np.pi * fr * 2.32 * q) * np.exp(-q * 44)
    save(f"wood_{i}", x, .5)
for i in range(2):
    q = t(.24); save(f"puddle_{i}", f(N(.24), 1500 + i * 400, 8000) * np.exp(-((q - .05) / .045) ** 2) + .3 * f(N(.24), 700, 3000) * np.exp(-((q - .11) / .05) ** 2), .4)
