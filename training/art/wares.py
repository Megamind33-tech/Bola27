# The store's pictures, cut out. python wares.py PHOTOS(tools/wares.gd) OUT
import sys,glob,os
from PIL import Image
a,b=sys.argv[1:]
for f in sorted(glob.glob(a+'/*.png')):
    im=Image.open(f).convert('RGBA');im=im.crop(im.getchannel('A').getbbox());im.thumbnail((340,340),3);im.save(b+'/'+os.path.basename(f)[:-4]+'.webp',quality=88)
