# python -I art/boards.py <fonts> : the adverts of firms that do not exist -> assets/venue/ads.png, sixteen rows of 1024 x 128. Fonts: Google Fonts, OFL.
import sys, math, os
from PIL import Image, ImageDraw, ImageFont, ImageFilter
F = sys.argv[1]; W, H = 2048, 256; here = os.path.dirname(os.path.abspath(__file__))
def font(n, s): return ImageFont.truetype(f"{F}/{n}.ttf", s)
AR, AN, RA, PO, PB, BE, RI, LO = "ArchivoBlack-Regular", "Anton-Regular", "RacingSansOne-Regular", "Poppins-SemiBold", "Poppins-Black", "BebasNeue-Regular", "Righteous-Regular", "Lobster-Regular"
def ground(a, b, kind):
    im = Image.new("RGB", (W, H)); px = im.load()
    for x in range(W):
        t = x / W
        for y in range(0, H, 1):
            s = t * 0.75 + (1 - y / H) * 0.25; px[x, y] = tuple(int(p + (q - p) * s) for p, q in zip(a, b))
    lay = Image.new("RGBA", (W, H), (0, 0, 0, 0)); d = ImageDraw.Draw(lay)
    if kind == "slash":
        for k, al in ((1480, 46), (1620, 30), (1730, 60)): d.polygon([(k, H), (k + 90, H), (k + 190, 0), (k + 100, 0)], fill=(255, 255, 255, al))
    if kind == "dots":
        for i in range(60):
            for j in range(9): r = 11 * max(0, (i - 22) / 38); x = W - 60 * 15 + i * 15; d.ellipse([x * 1.0 - r / 1.6, j * 32 - r / 1.6, x + r / 1.6, j * 32 + r / 1.6], fill=(255, 255, 255, 50))
    if kind == "wave":
        for k in range(3): d.polygon([(x, 150 + k * 34 + 44 * math.sin(x / 210.0 + k * 0.9)) for x in range(0, W + 1, 16)] + [(W, H), (0, H)], fill=(255, 255, 255, 22))
    if kind == "rays":
        for k in range(18): a0 = math.pi * (k / 18.0); d.polygon([(1700, 300), (1700 - 1900 * math.cos(a0), 300 - 1900 * math.sin(a0)), (1700 - 1900 * math.cos(a0 + 0.08), 300 - 1900 * math.sin(a0 + 0.08))], fill=(255, 255, 255, 20))
    im.paste(lay, (0, 0), lay); return im
def mark(d, x, y, r, kind, c, bg):
    if kind == "kite": d.polygon([(x, y - r), (x + r * 0.72, y - r * 0.1), (x, y + r), (x - r * 0.72, y - r * 0.1)], fill=c); d.line([(x, y - r), (x, y + r)], fill=bg, width=7); d.line([(x - r * 0.72, y - r * 0.1), (x + r * 0.72, y - r * 0.1)], fill=bg, width=7)
    if kind == "bowl": d.pieslice([x - r, y - r, x + r, y + r], 0, 180, fill=c); [d.line([(x - r * 0.5 + k * r * 0.5, y - r * 0.15), (x - r * 0.5 + k * r * 0.5, y - r * 0.9)], fill=c, width=12) for k in range(3)]
    if kind == "wheel": d.ellipse([x - r, y - r, x + r, y + r], outline=c, width=16); [d.line([(x - r * math.cos(a), y - r * math.sin(a)), (x + r * math.cos(a), y + r * math.sin(a))], fill=c, width=6) for a in (0, math.pi / 4, math.pi / 2, 3 * math.pi / 4)]
    if kind == "bars": [d.rounded_rectangle([x - r + k * r * 0.45, y - r * h, x - r + k * r * 0.45 + r * 0.28, y + r * h], 8, fill=c) for k, h in enumerate((0.35, 0.8, 1.0, 0.6, 0.3))]
    if kind == "eye": d.ellipse([x - r, y - r, x + r, y + r], fill=c); d.ellipse([x - r * 0.5, y - r * 0.5, x + r * 0.5, y + r * 0.5], fill=bg); d.ellipse([x + r * 0.02, y - r * 0.36, x + r * 0.34, y - r * 0.04], fill=c)
    if kind == "bolt": d.polygon([(x + r * 0.35, y - r), (x - r * 0.65, y + r * 0.15), (x - r * 0.05, y + r * 0.15), (x - r * 0.35, y + r), (x + r * 0.65, y - r * 0.2), (x + r * 0.05, y - r * 0.2)], fill=c)
    if kind == "watch": d.ellipse([x - r, y - r, x + r, y + r], outline=c, width=12); d.line([(x, y), (x, y - r * 0.66)], fill=c, width=10); d.line([(x, y), (x + r * 0.45, y + r * 0.25)], fill=c, width=10)
    if kind == "wing": [d.polygon([(x - r, y - r * 0.6 + k * r * 0.55), (x + r * (1.0 - k * 0.3), y - r * 0.9 + k * r * 0.55), (x + r * (0.7 - k * 0.3), y - r * 0.45 + k * r * 0.55)], fill=c) for k in range(3)]
    if kind == "horn": d.arc([x - r * 1.5, y - r, x + r * 0.1, y + r * 1.4], 290, 60, fill=c, width=18); d.arc([x - r * 0.1, y - r, x + r * 1.5, y + r * 1.4], 120, 250, fill=c, width=18)
    if kind == "ring": d.ellipse([x - r, y - r, x + r, y + r], outline=c, width=22)
    if kind == "leaf": d.pieslice([x - r * 1.4, y - r, x + r * 0.6, y + r], 300, 60, fill=c); d.pieslice([x - r * 0.6, y - r, x + r * 1.4, y + r], 120, 240, fill=c)
K = (255, 255, 255)
ALL = [("BOLA27", RA, 190, "", (4, 52, 32), (10, 120, 70), K, "slash", ""),
 ("KITE COLA", LO, 176, "COLD. ALWAYS.", (150, 4, 10), (225, 20, 24), K, "wave", "kite"), ("ZEBU NOODLES", RI, 138, "THREE MINUTES", (246, 160, 8), (255, 204, 40), (62, 14, 4), "rays", "bowl"),
 ("OKAPI BIKES", AN, 158, "GO YOUR OWN WAY", (0, 74, 52), (6, 140, 98), K, "slash", "wheel"), ("TAMBO RADIO", BE, 196, "LOUD ON 97.7", (10, 12, 20), (40, 36, 62), (255, 200, 26), "dots", "bars"),
 ("lumo phones", PB, 140, "SEE MORE", (10, 22, 120), (50, 90, 235), (210, 246, 255), "dots", "eye"), ("FENNEC BOOTS", AR, 128, "QUICKER THAN YOU", (214, 58, 2), (255, 116, 20), K, "slash", "bolt"),
 ("NORDUK", PO, 150, "EVERY SECOND", (6, 6, 9), (34, 32, 36), (236, 206, 140), "", "watch"), ("SAVANNA AIR", PB, 136, "FIFTY CITIES", (236, 240, 246), (200, 214, 232), (186, 20, 32), "wave", "wing"),
 ("ORYX MOTORS", AR, 130, "BUILT FOR THE ROAD", (28, 32, 40), (92, 100, 116), K, "slash", "horn"), ("HALO SPORT", AR, 146, "NOTHING IN THE WAY", (3, 4, 5), (22, 34, 22), (130, 255, 90), "dots", "ring"),
 ("zambara tea", PO, 150, "SINCE THIS MORNING", (160, 20, 12), (206, 44, 26), (255, 238, 214), "wave", "leaf"), ("NORTHLINE RAIL", AR, 128, "ON TIME", (6, 20, 56), (18, 60, 130), K, "slash", "bars"),
 ("okavo", PB, 186, "THE WATER", (250, 250, 248), (214, 238, 232), (10, 104, 66), "wave", "leaf"), ("KITE & HOLLOW", AN, 156, "TAILORS", (14, 14, 17), (46, 40, 30), (244, 184, 42), "", ""), ("MERIDIAN TOOLS", AR, 126, "MADE TO LAST", (232, 84, 8), (252, 130, 30), (16, 12, 10), "slash", "bolt")]
im = Image.new("RGB", (W, H * 16))
for i, (t, f, s, tag, a, b, c, kind, m) in enumerate(ALL):
    g = ground(a, b, kind); d = ImageDraw.Draw(g); ft = font(f, s); w = d.textlength(t, font=ft); tf = font(PO, 50); tw = d.textlength(tag, font=tf) if tag else 0
    both = (200 if m else 0) + w + (70 + tw if tag else 0)
    if t == "BOLA27": [d.text((W * k / 4 + W / 8 * 2 * 0 + W / 4 * 1, 128), t, fill=c, font=ft, anchor="mm") for k in (0, 2)]
    else:
        x = (W - both) / 2
        if m: mark(d, x + 80, 128, 74, m, c, tuple((p + q) // 2 for p, q in zip(a, b))); x += 200
        d.text((x, 128), t, fill=c, font=ft, anchor="lm"); x += w + 36
        if tag: d.line([(x, 70), (x, 186)], fill=c, width=5); d.text((x + 34, 128), tag, fill=c, font=tf, anchor="lm")
    im.paste(g, (0, H * i))
im.resize((1024, 2048), 3).save(os.path.join(here, "../assets/venue/ads.png"))
