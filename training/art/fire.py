# Smoke and the sounds of fire, all made here: python fire.py <assets folder>   (needs numpy, PIL, ffmpeg)
import sys, subprocess, numpy as np
from PIL import Image
O = sys.argv[1]; g = np.random.default_rng(9); R = 32000
def noise(n, f): # clouds: every octave half as strong
    o = np.zeros((n, n)); y, x = np.mgrid[0:n, 0:n] / n
    for k in range(6):
        m = f * 2 ** k; q = g.random((m + 1, m + 1)); u, v = x * m, y * m; i, j = u.astype(int), v.astype(int); a, b = u - i, v - j; a, b = a * a * (3 - 2 * a), b * b * (3 - 2 * b)
        o += ((q[j, i] * (1 - a) + q[j, i + 1] * a) * (1 - b) + (q[j + 1, i] * (1 - a) + q[j + 1, i + 1] * a) * b - .5) / 2 ** k
    return o
N = 128; sheet = np.zeros((2 * N, 2 * N, 4), np.uint8)
for k in range(4):
    y, x = (np.mgrid[0:N, 0:N] + .5) / N * 2 - 1; n = noise(N, 3); r = np.hypot(x + .18 * noise(N, 2), y + .18 * noise(N, 2)); d = np.clip((1 - r / .86) * 1.5 + n * .75 * (1 - r ** 2), 0, 1) * np.clip((1 - np.hypot(x, y)) * 6, 0, 1); d = d * d * (3 - 2 * d)
    gy, gx = np.gradient(d + .5 * n); lit = np.clip(.62 - gy * 9 - gx * 4, .15, 1) # the light comes from above
    t = np.stack([lit * 255, lit * 255, lit * 255, d * 235], -1).astype(np.uint8); sheet[N * (k // 2):N * (k // 2) + N, N * (k % 2):N * (k % 2) + N] = t
Image.fromarray(sheet).save(f'{O}/venue/smoke.png', optimize=True)
def wr(n, x, q=2): x = x / np.abs(x).max() * .9; subprocess.run(['ffmpeg', '-v', 'error', '-y', '-f', 'f32le', '-ac', '2', '-ar', str(R), '-i', '-', '-map_metadata', '-1', '-c:a', 'libvorbis', '-q:a', str(q), f'{O}/sound/{n}.ogg'], input=x.astype(np.float32).tobytes(), check=True)
def band(x, lo, hi): F = np.fft.rfft(x, axis=0); f = np.fft.rfftfreq(len(x), 1 / R); return np.fft.irfft(F * (1 / (1 + (lo / np.maximum(f, 1)) ** 4) / (1 + (f / hi) ** 4))[:, None], len(x), axis=0)
def room(x, long, wet): # the stands throw it back
    n = int(long * 3 * R); t = np.arange(n) / R; h = g.normal(size=(n, 2)) * np.exp(-t / long)[:, None]; h[:int(.05 * R)] = 0; h = band(h, 90, 2600); m = len(x) + n; w = np.fft.irfft(np.fft.rfft(x, m, axis=0) * np.fft.rfft(h, m, axis=0), m, axis=0); o = np.zeros((m, 2)); o[:len(x)] = x; return o + w / np.abs(w).max() * np.abs(x).max() * wet
for i, (f, d) in enumerate(((46, .22), (58, .16), (38, .30))): # a shell bursts: a crack, a blow in the chest, and the roll of it round the ground
    n = int(1.0 * R); t = np.arange(n) / R; x = band(g.normal(size=(n, 2)), 60, 900) * np.exp(-t / d)[:, None] * 5 + band(g.normal(size=(n, 2)), 900, 9000) * np.exp(-t / .018)[:, None] * 1.6 + (np.sin(2 * np.pi * (f * t + 3.2 * (1 - np.exp(-t / .04)))) * np.exp(-t / (d * 1.2)))[:, None] * 1.5
    x = np.tanh(x * 1.2); wr(f'boom{i}', (room(x, .55, .34) * np.clip((2.6 - np.arange(n + int(.55 * 3 * R)) / R) / .8, 0, 1)[:, None])[:int(2.6 * R)])
n = int(1.3 * R); t = np.arange(n) / R; f = 900 + 1500 * (t / 1.3) ** .7 + 60 * np.sin(t * 55); w = np.sin(2 * np.pi * np.cumsum(f) / R) * .25 * np.clip((t - .15) / .2, 0, 1); x = band(g.normal(size=(n, 2)), 700, 6000) * .5 + w[:, None]; x *= (np.clip(t / .03, 0, 1) * np.exp(-t / .8) * np.clip((1.3 - t) / .15, 0, 1))[:, None]; wr('rise', x, 1)
n = int(2.2 * R); x = np.zeros((n, 2))
for k in range(420): # hundreds of small cracks
    a = int(np.clip(g.gamma(2.2, .33), 0, 2.1) * R); m = min(int(.012 * R), n - a); s = g.normal(size=m) * np.exp(-np.arange(m) / (R * g.uniform(.0008, .0025))) * g.uniform(.2, 1); p = g.uniform(.2, .8); x[a:a + m, 0] += s * p; x[a:a + m, 1] += s * (1 - p)
wr('crackle', room(band(x, 900, 11000), .4, .25)[:int(2.6 * R)], 1)
n = int(4.0 * R); t = np.arange(n) / R; x = band(g.normal(size=(n, 2)), 1400, 10000) * (.7 + .3 * band(g.normal(size=(n, 1)), 2, 25) / .05 * .05)[:, :1]; x *= (np.clip(t / .05, 0, 1) * np.clip((4 - t) / .9, 0, 1))[:, None]; wr('fizz', x, 1) # a fountain of sparks
