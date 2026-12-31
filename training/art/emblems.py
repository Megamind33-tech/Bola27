# The signs of the clubs: python emblems.py <icons.json of @iconify-json/game-icons> <chromium shot script> <work folder>. Drawings by the authors of game-icons.net, CC BY 3.0.
# assets/ui/emblems.png, 8 by 7 signs of 160 points: red = how far it is to the edge of the drawing, green = to the edge of its whole outline, blue = the twelve shapes of a badge (first cells). 0.5 is the edge, 1 step = 12 points.
import json,sys,subprocess,os
import numpy as np
from PIL import Image
from scipy.ndimage import distance_transform_edt as edt, binary_fill_holes, label, binary_closing
D=json.load(open(sys.argv[1]))['icons']; W=os.path.abspath(sys.argv[3]); A=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../assets/ui')
SIGNS='lion,tiger-head,wolf-head,wolf-howl,bear-head,eagle-emblem,eagle-head,hawk-emblem,charging-bull,buffalo-head,shark-jaws,shark-bite,snake,elephant-head,rhinoceros-horn,gorilla,fox,horse-head,stag-head,ram-profile,goat,croc-jaws,spiked-dragon-head,sea-dragon,boar,owl,barn-owl,scorpion,spider-alt,raven,hyena-head,griffin-symbol,unicorn,rooster,monkey,saber-toothed-cat-head,falcon-moon,lynx-head,kangaroo,bee,feline,parrot-head,piranha,octopus,crown,imperial-crown,anchor,power-lightning,flame,polar-star,thor-hammer,crossed-swords,castle,soccer-ball,palm-tree,oak'.split(',')
assert len(SIGNS)==56 and all(s in D for s in SIGNS)
SHAPES=['M56 40H456V270C456 400 340 460 256 492C172 460 56 400 56 270Z','M56 70L136 70L256 24L376 70L456 70V280C456 400 350 450 256 494C162 450 56 400 56 280Z','M256 20A236 236 0 1 1 255.9 20Z','M256 16L462 120V360L256 496L50 360V120Z',
 'M70 24C120 64 190 60 256 24C322 60 392 64 442 24L476 100C420 180 476 260 456 320C430 410 330 440 256 494C182 440 82 410 56 320C36 260 92 180 36 100Z','M256 10C290 50 460 220 500 256C460 292 290 462 256 502C222 462 52 292 12 256C52 220 222 50 256 10Z','M256 12C400 12 440 140 440 256C440 372 400 500 256 500C112 500 72 372 72 256C72 140 112 12 256 12Z',
 'M80 36H432Q468 36 468 72V300Q468 420 256 484Q44 420 44 300V72Q44 36 80 36Z','M30 40H482L440 230C410 340 330 420 256 496C182 420 102 340 72 230Z','M96 30H416L440 60C430 130 480 150 480 200C480 330 400 440 256 494C112 440 32 330 32 200C32 150 82 130 72 60Z',None,'']
import math
SHAPES[10]='M'+'L'.join('%f %f'%(256+(222+14*math.cos(16*t))*math.sin(t),256-(222+14*math.cos(16*t))*math.cos(t)) for t in [2*math.pi*i/720 for i in range(720)])+'Z'
N=960; cell=lambda b:'<svg style="display:block;float:left" width=%d height=%d viewBox="-40 -40 592 592">%s</svg>'%(N,N,b)
def draw(name,bodies):
    out=[]
    for k in range(0,len(bodies),8):
        h=W+'/%s%d.html'%(name,k); open(h,'w').write('<body style="margin:0;background:#fff;color:#000">'+''.join(map(cell,bodies[k:k+8]))); p=h[:-4]+'png'; subprocess.check_call(['node',sys.argv[2],h,p,str(N*4)])
        im=np.array(Image.open(p).convert('L'))<128
        for i in range(len(bodies[k:k+8])): out.append(im[(i//4)*N:(i//4+1)*N,(i%4)*N:(i%4+1)*N])
        os.remove(p); os.remove(h)
    return out
def far(m):
    d=(edt(m)-edt(~m))/6.0 if m.any() else np.full(m.shape,-99.0); d=d[:N,:N].reshape(160,6,160,6).mean((1,3)); return np.clip(0.5+d/24.0,0,1)
def whole(m): # the drawing with its inner lines closed
    c=binary_closing(np.pad(m,60),np.hypot(*np.ogrid[-9:10,-9:10])<9.5,iterations=2)[60:-60,60:-60] | m; f=binary_fill_holes(c); return f
O=np.zeros((160*7,160*8,3),np.uint8)
for i,m in enumerate(draw('s',[D[s]['body'] for s in SIGNS])):
    y,x=i//8*160,i%8*160; O[y:y+160,x:x+160,0]=far(m)*255; O[y:y+160,x:x+160,1]=far(whole(m))*255
for i,m in enumerate(draw('b',['<path d="%s"/>'%s if s else '' for s in SHAPES])): y,x=i//8*160,i%8*160; O[y:y+160,x:x+160,2]=far(m)*255
Image.fromarray(O).save(A+'/emblems.png',optimize=True); print(os.path.getsize(A+'/emblems.png'))
# digits in three hands: a second and a third row under what was there
from PIL import ImageDraw,ImageFont
P=A+'/../men/digits.png'; d=Image.open(P).convert('L'); r=d.crop((0,0,640,104)); o=Image.new('L',(640,312)); o.paste(r,(0,0))
if len(sys.argv)>4:
    for row,f in enumerate(sys.argv[4:6],1):
        for n in range(10):
            F=ImageFont.truetype(f,400); k=26 if row==1 else 0; b=F.getbbox(str(n),stroke_width=k); g=Image.new('L',(b[2]-b[0],b[3]-b[1])); ImageDraw.Draw(g).text((-b[0],-b[1]),str(n),255,F,stroke_width=k); w=min(56,int(g.width*92/g.height*1.1)) if n!=1 else min(34,int(g.width*92/g.height*1.1)); g=g.resize((w,92),Image.LANCZOS); o.paste(g,(n*64+32-w//2,row*104+6))
    o.save(P)
