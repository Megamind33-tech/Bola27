# The pictures of tools/photo.gd made small for the pages: python photos.py <folder>
import sys, os
from PIL import Image
A = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'assets', 'ui', 'men')
for k in range(48):
    if os.path.exists(f'{sys.argv[1]}/{k}.png'): Image.open(f'{sys.argv[1]}/{k}.png').convert('RGBA').resize((320, 360), Image.LANCZOS).save(f'{A}/{k}.webp', quality=90, method=6)
for n in ['blue', 'red', 'keep']:
    if not os.path.exists(f'{sys.argv[1]}/{n}.png'): continue
    i = Image.open(f'{sys.argv[1]}/{n}.png').convert('RGBA'); i.crop(i.getbbox()).save(f'{A}/../{n}.webp', quality=90, method=6); print(n, i.getbbox())
