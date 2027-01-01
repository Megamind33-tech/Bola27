# People talking beside a court: nobody's recording, spoken by the open voices of Kokoro-82M (Apache-2.0). python talk.py <folder with m.onnx and vo/> <out.wav>
# Pairs stand in a half ring, each with his own pitch and distance; they wait for each other, two pairs do not.
import sys, glob, os, wave, numpy as np, onnxruntime as ort
from kokoro_onnx.tokenizer import Tokenizer
D, OUT = sys.argv[1:3]; R = 24000; T = 30.0; g = np.random.default_rng(11); tk = Tokenizer(); net = ort.InferenceSession(D + '/m.onnx')
def say(text, v, lang, speed):
    ids = tk.tokenize(tk.phonemize(text, lang))[:500]; st = np.fromfile(f'{D}/vo/{v}.bin', np.float32).reshape(-1, 1, 256)[len(ids)]
    return net.run(None, {'input_ids': np.array([[0, *ids, 0]], np.int64), 'style': st, 'speed': np.array([speed], np.float32)})[0].ravel()
def bend(x, k): return np.interp(np.arange(0, len(x) - 1, k), np.arange(len(x)), x)
def low(x, f): F = np.fft.rfft(x); q = np.fft.rfftfreq(len(x), 1 / R); return np.fft.irfft(F / (1 + (q / f) ** 4) * (1 / (1 + (170 / np.maximum(q, 1)) ** 4)), len(x))
EN = [["Did you see that? He went right past him.", "I saw it. He does that every single time.", "They should give him more room, man.", "No, no, you have to close him down early.", "My cousin used to play here, you know.", "Really? Was he any good?", "He was all right. Too slow to come back.", "Ha! Just like you then."],
 ["Who's winning?", "I just got here, I don't know.", "Come on, play it wide!", "He never looks up, that's the problem.", "You want something to drink?", "Yeah, get me a cold one please.", "Save my place, I'm coming back."],
 ["This keeper is unbelievable.", "He's been like that all season.", "Look at his feet, look at his feet!", "Oh, lovely touch.", "See, that's what I was telling you.", "You say that about everybody."],
 ["What time does it finish?", "I have to pick up the kids at six.", "Stay a little bit, it's getting good.", "All right, five more minutes.", "That's what you said last week."],
 ["I told him to shoot from there.", "From there? You're crazy.", "He can hit it, trust me.", "Okay, okay. We will see.", "Push up! Push up, guys!"],
 ["Honestly the new court is much better.", "The old one had holes everywhere.", "I twisted my ankle there twice.", "Twice? I stopped counting."]]
OT = [(["Olha esse menino, joga demais.", "É verdade, ele é muito rápido.", "Vamos, toca a bola!", "Ontem foi melhor, eu acho."], 'pt-br', ('pf_dora', 'pm_alex')), (["Mira cómo la controla.", "Sí, es buenísimo.", "¿Quieres agua?", "No, gracias, estoy bien.", "¡Vamos, vamos, arriba!"], 'es', ('ef_dora', 'em_alex')), (["Il est fort, celui-là.", "Attends, regarde bien maintenant.", "Oui, c'est pas mal du tout."], 'fr-fr', ('ff_siwis', 'bm_fable'))]
US = ['am_adam', 'am_echo', 'am_eric', 'am_fenrir', 'am_liam', 'am_michael', 'am_onyx', 'am_puck', 'bm_daniel', 'bm_fable', 'bm_george', 'bm_lewis']; HER = ['af_bella', 'af_kore', 'af_sarah', 'af_nova', 'bf_emma', 'bf_isabella', 'bf_lily']
n = int(T * R); o = np.zeros((n, 2)); groups = [(e, 'en-us', (US[(2 * i) % 12], (HER + US)[(3 * i + 1) % 19])) for i, e in enumerate(EN)] + OT
for lap in range(2):
    for i, (lines, lang, who) in enumerate(groups):
        at = g.uniform(0, T); pan = g.uniform(0.08, 0.92); far = g.uniform(0.25, 1.0) if lap == 0 else g.uniform(0.7, 1.3); k = [g.uniform(.90, 1.10) for _ in who]; order = lines if lap == 0 else lines[::-1]
        for j, t in enumerate(order):
            x = bend(say(t, who[j % 2], 'en-gb' if who[j % 2][0] == 'b' and lang[:2] == 'en' else lang, g.uniform(.95, 1.25)), k[j % 2]); x = low(x / (np.sqrt((x ** 2).mean()) + 1e-6), 5200 / (1 + 2.2 * far)) * 10 ** (-far * 14 / 20) * g.uniform(.7, 1.2)
            for d, v, s in ((0, 1, 0), (.011, .35, .2), (.023, .28, -.25), (.041, .20, .3), (.067, .13, -.3), (.105, .07, .1)): # the ground and the walls round them
                p = np.clip(pan + s, 0, 1); z = int((at + d) * R); q = (z + np.arange(len(x))) % n; o[q, 0] += x * v * np.cos(p * np.pi / 2); o[q, 1] += x * v * np.sin(p * np.pi / 2)
            at += len(x) / R + g.uniform(.1, 2.6)
o = np.tanh(o / (o.std() * 4.5)) * .8; w = wave.open(OUT, 'wb'); w.setnchannels(2); w.setsampwidth(2); w.setframerate(R); w.writeframes((o * 32000).astype('<i2').tobytes()); print('talk', T, 's')
