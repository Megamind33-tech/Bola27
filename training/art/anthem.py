# What is played when a cup is lifted, composed here and made from nothing: brass, strings, timpani, cymbals, in a big room. python anthem.py out.wav  (Lift: the cup is up after 7.7 s, when the tune comes in)
import sys, wave, numpy as np
R = 32000; B = 60 / 92; g = np.random.default_rng(5); LEN = 29.5; N = int(R * LEN); dry = np.zeros((N + R * 4, 2))
def hz(m): return 440 * 2 ** ((m - 69) / 12)
def put(at, s, v, pan=0.0): i = int(at * R); dry[i:i + len(s), 0] += s * v * (1 - pan) ** .5; dry[i:i + len(s), 1] += s * v * (1 + pan) ** .5
def env(n, a, r, k=.85): x = np.arange(n) / R; d = n / R; return np.minimum(x / a, 1) ** 1.3 * (k + (1 - k) * np.exp(-x * 3)) * np.clip((d - x) / r, 0, 1)
def horn(m, d, bright=1.0): # partials that open as he blows harder
    n = int(R * d); x = np.arange(n) / R; e = env(n, .045, .14); o = np.zeros(n)
    for cents, ph in ((-5, 0), (0, 2), (6, 4)):
        f = hz(m) * 2 ** (cents / 1200); p = 2 * np.pi * f * x + .012 * f / 50 * np.sin(2 * np.pi * 5.1 * x + ph) * np.clip(x - .25, 0, .6) + ph
        for h in range(1, 15):
            if f * h < 13000: o += np.sin(p * h + h * h * .7) / h ** .75 * e ** (1 + h * .32) * np.exp(-h / (5.0 * bright)) * (1.35 if 700 < f * h < 1600 else 1)
    return o * .3
def strings(m, d):
    n = int(R * d); x = np.arange(n) / R; o = np.zeros(n)
    for k in range(5):
        f = hz(m) * 2 ** (g.uniform(-9, 9) / 1200); p = 2 * np.pi * (f * x + .0009 * f / 5 * np.sin(2 * np.pi * 5.4 * x + k))
        for h in range(1, 12): o += np.sin(p * h + g.uniform(0, 6)) / h ** 1.25 * np.exp(-f * h / 4200)
    return o * env(n, .32, .5, 1) * .14
def tim(m, v=1): x = np.arange(int(R * 1.6)) / R; f = hz(m); return v * (sum(a * np.sin(2 * np.pi * f * q * x * (1 + .012 * np.exp(-x * 30))) * np.exp(-x * d) for q, a, d in ((1, 1, 2.6), (1.5, .5, 3.6), (1.99, .33, 5), (2.44, .2, 7))) + .25 * g.normal(size=len(x)) * np.exp(-x * 90))
def band(s, a, b): F = np.fft.rfft(s); q = np.fft.rfftfreq(len(s), 1 / R); F *= 1 / (1 + (a / np.maximum(q, 1)) ** 6) / (1 + (q / b) ** 6); return np.fft.irfft(F, len(s))
def crash(): x = np.arange(int(R * 3.4)) / R; return band(g.normal(size=len(x)), 2600, 13000) * np.exp(-x * 1.5) * np.minimum(x / .004, 1)
def swell(d): x = np.arange(int(R * d)) / R; return band(g.normal(size=len(x)), 3000, 12000) * (x / d) ** 3
# he takes it: strings and a roll, waiting on the fifth
for m, w in ((45, 1), (57, .8), (64, .7), (69, .7), (76, .45)): put(0, strings(m, 7.75), .55 * w, (m - 60) / 40)
for k, m in enumerate((69, 69, 69, 74)): put(1.2 + k * B * (1 if k < 3 else 1), horn(m, B * (.8 if k < 3 else 2.2), .8), .34, -.3)
for k, m in enumerate((69, 69, 74, 76)): put(4.2 + k * B, horn(m, B * (.8 if k < 3 else 1.6), .9), .38, .3)
for k in range(44): put(5.4 + k * .052, tim(45, (k / 44) ** 1.6 * .5), .5)
put(5.9, swell(1.8), .24)
dry *= .42 # it waits, quietly
# it is up
Z = 7.7; CH = [(38, 62, 66, 69), (43, 62, 67, 71), (45, 61, 64, 69), (38, 62, 66, 69), (35, 62, 66, 71), (43, 62, 67, 71), (45, 61, 64, 69), (45, 62, 64, 69)]
TUNE = [(0, 1.5, 74), (1.5, .5, 76), (2, 2, 78), (4, 1.5, 79), (5.5, .5, 78), (6, 2, 74), (8, 1.5, 76), (9.5, .5, 78), (10, 1, 76), (11, 1, 73), (12, 4, 74), (16, 1.5, 78), (17.5, .5, 79), (18, 2, 81), (20, 1.5, 83), (21.5, .5, 81), (22, 2, 79), (24, 1, 78), (25, 1, 76), (26, 1, 78), (27, 1, 76), (28, 5.0, 74)]
TUNE = [(a, d, m) for a, d, m in TUNE]
for b in range(7):
    at = Z + b * 4 * B; c = CH[b] if b < 6 else CH[6]
    for m in c[1:]: put(at, strings(m + 12, 4 * B + .35), .30, (m - 66) / 14); put(at, horn(m - 12 if m > 66 else m, 4 * B * .96, .55), .15, (66 - m) / 14)
    put(at, strings(c[0] + 12, 4 * B + .3), .6); put(at, horn(c[0], 4 * B * .95, .5), .30, .2)
    for k, v in ((0, 1), (2, .6), (3, .45), (3.5, .6)): put(at + k * B, tim(c[0] + (0 if k != 3 else 7), v), .42)
    if b % 2 == 0: put(at, crash(), .15 if b else .26, .25)
for a, d, m in TUNE: put(Z + a * B, horn(m, d * B * .97, 1.15), .36, -.15); put(Z + a * B, horn(m - 12, d * B * .97, .9), .22, .25); put(Z + a * B, strings(m + 12, d * B + .2), .20, .1)
for m in (38, 50, 62, 66, 69, 74): put(Z + 28 * B, strings(m, 4.2), .4, (m - 60) / 30); put(Z + 28 * B, horn(m, 3.4, .8), .16, (60 - m) / 30)
put(Z + 28 * B, crash(), .22); put(Z + 28 * B, tim(38), .6)
# the room
L = int(R * 2.6); x = np.arange(L) / R; out = dry[:N].copy()
for c in (0, 1):
    ir = band(g.normal(size=L), 180, 5200) * np.exp(-x * 2.9); ir[:int(.018 * R)] = 0; ir /= np.sqrt((ir ** 2).sum()); n = N + L; w = np.fft.irfft(np.fft.rfft(dry[:N, c], n) * np.fft.rfft(ir, n), n)[:N]; out[:, c] = dry[:N, c] * .72 + w * .42
out = np.tanh(out / abs(out).max() * 1.5); out[-int(R * 1.6):] *= np.linspace(1, 0, int(R * 1.6))[:, None] ** 1.5
w = wave.open(sys.argv[1], 'wb'); w.setnchannels(2); w.setsampwidth(2); w.setframerate(R); w.writeframes((out / abs(out).max() * .9 * 32767).astype('<i2').tobytes()); print(len(out) / R)
