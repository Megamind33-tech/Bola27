# The air of the places: python air.py <folder of downloads> <talk.wav> <out folder>   (sources and licences: CREDITS.md)
# Crowd: "Free Crowd Cheering Sounds", Gregor Quendel (CC BY 4.0). Street, birds, dog, children, gulls, waves, applause: CC0 recordings from OpenGameArt. Talk: art/talk.py. Drums: made here.
import sys, glob, subprocess, numpy as np
S, TALK, O = sys.argv[1:4]; R = 32000; g = np.random.default_rng(5)
def rd(f, a=0, d=None): return np.frombuffer(subprocess.run(['ffmpeg', '-v', 'error', '-ss', str(a), *(['-t', str(d)] if d else []), '-i', f, '-ac', '2', '-ar', str(R), '-f', 'f32le', '-'], capture_output=True, check=True).stdout, '<f4').reshape(-1, 2).astype(float)
def wr(n, x, q=2, mono=False):
    x = np.clip(x, -.97, .97); x = x.mean(1, keepdims=True) if mono else x; subprocess.run(['ffmpeg', '-v', 'error', '-y', '-f', 'f32le', '-ac', str(x.shape[1]), '-ar', str(R), '-i', '-', '-map_metadata', '-1', '-c:a', 'libvorbis', '-q:a', str(q), f'{O}/{n}.ogg'], input=x.astype('<f4').tobytes(), check=True); print(n, round(len(x) / R, 2), 's', 'rms', round(float(x.std()), 3))
C = lambda k, a=0, d=None: rd(glob.glob(f'{S}/q/*/* - {k} - *.mp3')[0], a, d)
def band(x, lo, hi): F = np.fft.rfft(x, axis=0); f = np.fft.rfftfreq(len(x), 1 / R); return np.fft.irfft(F * (1 / (1 + (lo / np.maximum(f, 1)) ** 6) / (1 + (f / hi) ** 6))[:, None], len(x), axis=0)
def env(x, a, b): t = np.arange(len(x)) / R; T = len(x) / R; return x * (np.clip(t / max(a, 1e-3), 0, 1) * np.clip((T - t) / b, 0, 1) ** 1.5)[:, None]
def level(x, r): return x * r / x.std()
def even(x, w=1.5): k = int(w * R); e = np.sqrt(np.convolve((x ** 2).mean(1), np.ones(k) / k, 'same')[::200]); return x / np.interp(np.arange(len(x)), np.arange(len(e)) * 200, np.maximum(e, e.max() * .05))[:, None]
def loop(x, f): f = int(f * R); w = np.linspace(0, 1, f)[:, None]; o = x[f:].copy(); o[-f:] = o[-f:] * np.sqrt(1 - w) + x[:f] * np.sqrt(w); return o
def bend(x, k): # the pitch along the way; k: one number, or from .. to
    k = np.linspace(*k, int(len(x) / np.mean(k))) if isinstance(k, tuple) else np.full(int(len(x) / k), k); p = np.cumsum(k); p = p[p < len(x) - 1]; return np.stack([np.interp(p, np.arange(len(x)), x[:, c]) for c in (0, 1)], 1)
# the house: its murmur, its noise when something is on, its clapping in time with the drums, and what it says to what happens
wr('calm', level(band(loop(even(C('10', 3, 27)) * .8 + even(C('07', 24, 14)[np.arange(27 * R) % (14 * R)], 2.5) * .25, 3), 110, 6000), .09))
wr('up', level(band(loop(even(C('05', 4, 14)) * .8 + even(np.concatenate([C('01', 5, 7), C('02', 6, 7)])) * .55, 2), 120, 7500), .12))
beat = .823; song = even(C('08', 4.6, beat * 10), 3.0); song = level(loop(song, beat * 2), .10); n = len(song); t = np.arange(int(.35 * R)) / R
def drum(f, d): return np.sin(2 * np.pi * (f * t + f * .9 * .03 * (1 - np.exp(-t / .03)))) * np.exp(-t / d) + .25 * np.exp(-t / .006) * g.normal(size=len(t))
for k in range(8):
    for at, f, v in ((0, 62, .34), (.5, 62, .16), (.75, 88, .12)) if k % 4 != 3 else ((0, 62, .34), (.25, 88, .16), (.5, 88, .18), (.75, 88, .2)):
        d = drum(f, .11) * v; i = int((k + at) * beat * R); q = (i + np.arange(len(d))) % n; song[q, 0] += d * .8; song[q, 1] += d
        for e, w in ((.043, .25), (.081, .16), (.13, .1)): q = (i + int(e * R) + np.arange(len(d))) % n; song[q, 0] += d * w; song[q, 1] += d * w * .8
wr('song', song * .8)
wr('theirs', env(level(band(C('04', 1, 7), 200, 2600), .10), .08, 4)) # those in the far corner
wr('groan', env(level(band(bend(C('06', 6, 3.4), (1.0, .72)), 90, 1900), .15), .12, 2.2))
x = bend(C('07', 9.5, 3.6), .70); wh = np.zeros((int(3.6 * R), 2))
for i in range(26): # whistles against the referee, many people
    a = g.uniform(0, 1.9); d = g.uniform(.5, 1.5); m = int(d * R); tt = np.arange(m) / R; f = g.uniform(1900, 3300); v = np.sin(2 * np.pi * np.cumsum(f * (1 + .10 * np.sin(np.pi * tt / d) + .012 * np.sin(2 * np.pi * g.uniform(5, 9) * tt))) / R) * np.sin(np.pi * tt / d) ** .6 * g.uniform(.2, 1); p = g.uniform(.1, .9); j = int(a * R); m = min(m, len(wh) - j); wh[j:j + m, 0] += v[:m] * (1 - p); wh[j:j + m, 1] += v[:m] * p
for e, w in ((.05, .4), (.11, .3), (.19, .2), (.31, .12)): z = int(e * R); wh[z:] += wh[:-z] * w
m = min(len(x), len(wh)); wr('boo', env(level(band(x[:m], 80, 1500), .11) + level(wh[:m], .035), .15, 2))
A = rd(glob.glob(f'{S}/applause*.wav')[0], 6, 12); wr('claps', env(level(band(A[:int(5 * R)], 250, 9000), .10), .25, 3.2))
# the street
wr('talk', level(band(rd(TALK), 150, 7000), .085), 1)
wr('city', level(band(loop(even(rd(f'{S}/gatve_Varniu_2.ogg', 2, 26), 6), 3), 45, 2600), .07), 0)
wr('birds', loop(band(rd(f'{S}/birds-isaiah658_0.ogg', 1, 27), 1200, 12000), 2) * 2.2, 0, True)
k = rd(f'{S}/children.wav'); wr('kids', env(level(band(k, 250, 6500), .07), .1, 1.0), 1)
wr('dog', env(level(band(rd(f'{S}/dog_barking_mono.wav'), 200, 3000), .09), .01, .4), 1, True)
for i, f in enumerate(('Seagull_Ambient_1', 'Seagull_Ambient_4', 'Seagull_Big_Ambient')): wr(f'gull{i}', env(level(band(rd(f'{S}/{f}.wav'), 500, 7000), .08), .02, .3), 1, True)
for i, f in enumerate(sorted(glob.glob(f'{S}/wave_0*.flac'))): wr(f'wave{i}', env(level(band(rd(f), 60, 8000), .08), .5, 1.2), 1)
# a few dozen beside a street court: they shout, they groan, they clap
b = rd(f'{S}/crowd_shouting_0.ogg'); p = level(band(k[:int(2.0 * R)], 300, 7000), .06); y = level(band(b[int(4 * R):int(7.5 * R)], 180, 6500), .13); y[:len(p)] += p; y += level(A[:len(y)], .045); wr('yay', env(y, .05, 2.2))
wr('ohh', env(level(band(bend(b[int(9 * R):int(11.2 * R)], (1.02, .74)), 140, 2400), .12), .08, 1.5))
c = np.zeros((int(3 * R), 2))
for i in range(13): # so few that each clap is heard
    f = g.uniform(3.2, 4.8); pan = g.uniform(.1, .9); far = g.uniform(.3, 1); a = g.uniform(0, .5)
    for j in range(int(g.uniform(5, 10))):
        z = int((a + j / f * g.uniform(.97, 1.03)) * R); h = g.normal(size=int(.05 * R)) * np.exp(-np.arange(int(.05 * R)) / R / .006); h = band(np.stack([h, h], 1), g.uniform(700, 1100), g.uniform(2200, 4200)) * far
        if z + len(h) < len(c): c[z:z + len(h)] += h * [1 - pan, pan]
for e, w_ in ((.017, .3), (.039, .18), (.08, .08)): z = int(e * R); c[z:] += c[:-z] * w_
wr('few', c * .5 / abs(c).max())
# the roar: it breaks out at once, and goes on
q = C('03'); e = np.convolve(abs(q).max(1), np.ones(3200) / 3200, 'same')[::100]; i = int(np.argmax(e > .62 * e.max())) * 100; q = q[max(i - int(.1 * R), 0):][:int(9 * R)]; print('roar from', i / R, 'top', np.argmax(np.convolve(abs(q).max(1), np.ones(8000) / 8000, 'same')) / R); wr('roar', env(level(band(q, 100, 8000), .17), .10, 5.5), 3)
