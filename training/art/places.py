# Cuts the strip a camera can see out of a 360 degree photograph (Poly Haven, CC0). python places.py PHOTOS OUT
import sys, numpy as np
from PIL import Image
Image.MAX_IMAGE_PIXELS = None
TOP, LOW = 0.25, 0.70 # of the height; place.gdshader has the same two
NAMES = {"roof": "sunset_jhbcentral", "beach": "spiaggia_di_mondello", "estate": "urban_courtyard_02", "school": "school_quad", "field": "suburban_football_field", "stadium": "stadium_01", "arena": "circus_arena"}
HIDE = {"estate": [(0.108, 0.352, 0.142, 0.432)], "school": [(0.470, 0.4905, 0.523, 0.518)]} # writing on real buildings: painted over
for n, p in NAMES.items():
    im = Image.open("%s/%s.jpg" % (sys.argv[1], p)).convert("RGB"); w, h = im.size
    for q in HIDE.get(n, []):
        b = tuple(int(q[i] * (w if i % 2 == 0 else h)) for i in range(4)); t = np.asarray(im.crop(b)).astype(float); a = t[:, :14].mean(1); c = t[:, -14:].mean(1); k = np.linspace(0, 1, t.shape[1])[None, :, None]
        im.paste(Image.fromarray((a[:, None] * (1 - k) + c[:, None] * k + np.random.default_rng(1).normal(0, 2, t.shape)).clip(0, 255).astype(np.uint8)), b[:2]) # each row runs from what is left of it to what is right of it
    im = im.crop((0, int(h * TOP), w, int(h * LOW))).resize((8192, 1840), Image.LANCZOS); im.save("%s/%s.jpg" % (sys.argv[2], n), quality=90)
