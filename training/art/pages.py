# Pictures for the pages: python pages.py <folder with the portraits cNN.png> <folder with blue.png red.png keep.png>
import sys, os, glob
from PIL import Image, ImageFilter
A = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'assets'); ports, art = sys.argv[1:3]; os.makedirs(A + '/ui/men', exist_ok=True)
for n, x, y in [('roof', .02, .30), ('beach', .30, .18), ('estate', .10, .20), ('school', .10, .20), ('field', .30, .22)]:
    i = Image.open(f'{A}/places/{n}.jpg').convert('RGB'); w, h = i.size; H = int(h * .62); W = int(H * 16 / 7.2 * 1.08); c = int(w * x); y0 = int(h * y); i.crop((c, y0, c + W, y0 + H)).resize((1728, 720), Image.LANCZOS).save(f'{A}/ui/wide_{n}.jpg', quality=86)
for f in glob.glob(ports + '/c??.png'): Image.open(f).save(f'{A}/ui/men/{int(os.path.basename(f)[1:3])}.webp', quality=88, method=6)
for n in ['blue', 'red', 'keep']:
    i = Image.open(f'{art}/{n}.png'); b = i.getbbox(); i = i.crop(b); o = Image.new('RGBA', (i.size[0] + 60, i.size[1] + 40)); d = Image.new('RGBA', i.size, (4, 8, 20, 0)); d.putalpha(i.getchannel('A').point(lambda v: int(v * .55))); o.paste(d, (8, 28)); o = o.filter(ImageFilter.GaussianBlur(13)); o.alpha_composite(i, (40, 6)); o.save(f'{A}/ui/{n}.webp', quality=90, method=6); print(n, o.size)
