# The drums under the show before a match, made from nothing: python drums.py out.wav  (140 beats a minute, 10 bars; Entrance.BEAT)
import sys, wave, numpy as np
R = 32000; B = 60 / 140; n = int(R * B * 40); o = np.zeros(n + R); g = np.random.default_rng(7)
def put(at, s, v): i = int(at * B * R); o[i:i + len(s)] += s * v
def t(d): return np.arange(int(R * d)) / R
def kick(): x = t(.42); return np.sin(2 * np.pi * (46 * x + 95 * .035 * (1 - np.exp(-x / .035)))) * np.exp(-x / .15) + .35 * np.exp(-x / .004) * g.normal(size=len(x)) * .5
def bass(f, d): x = t(d); s = np.tanh(2.2 * np.sin(2 * np.pi * f * x)) * np.minimum(x / .008, 1) * np.exp(-x / (d * .6)); return s
def band(s, a, b): F = np.fft.rfft(s); q = np.fft.rfftfreq(len(s), 1 / R); F[(q < a) | (q > b)] = 0; return np.fft.irfft(F, len(s))
def clap(): x = t(.3); e = sum(np.where(x >= d, np.exp(-np.maximum(x - d, 0) / .008), 0) for d in (0, .011, .023)) + np.where(x >= .03, np.exp(-np.maximum(x - .03, 0) / .07), 0) * .9; return band(g.normal(size=len(x)), 700, 6500) * e
def hat(d): x = t(.12); return band(g.normal(size=len(x)), 7000, 15000) * np.exp(-x / d)
for bar in range(10):
    z = bar * 4
    for k in (0, .75, 1.5, 2.5) + ((3.5,) if bar % 2 else ()): put(z + k, kick(), .95)
    for k in (1, 3): put(z + k, clap(), .55)
    for k in np.arange(0, 4, .25): put(z + k, hat(.012 if k % 1 else .03), .16 if k % .5 else .30)
    if bar % 4 == 3: [put(z + 3 + k / 4, hat(.015), .3) for k in range(4)]
    for k, f, d in ((0, 46.2, .30), (.75, 46.2, .3), (1.5, 55, .3), (2.5, 55 if bar % 4 == 3 else 41.2, .6)): put(z + k, bass(f, d), .5)
o = np.tanh(o[:n] * 1.1); o[-int(R * .3):] *= np.linspace(1, 0, int(R * .3)); w = wave.open(sys.argv[1], 'wb'); w.setnchannels(1); w.setsampwidth(2); w.setframerate(R); w.writeframes((o / abs(o).max() * .85 * 32767).astype('<i2').tobytes()); print(len(o) / R)
