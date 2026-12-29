"""Menu pictures from our own match renders: python3 art/menu_art.py <folder of cut-outs>. See art/menu_cut.gd for the cut-outs."""
import sys,os
from PIL import Image,ImageFilter,ImageEnhance,ImageDraw
import numpy as np
S=sys.argv[1]; O='game/assets/menu/'; os.makedirs(O,exist_ok=True)
def cut(n):
    a=np.array(Image.open(f'{S}/{n}.png').convert('RGBA')).astype(int); dark=(a[...,:3].max(-1)<30)&(a[...,3]<215); a[dark]=0; im=Image.fromarray(a.astype('uint8')); im=ImageEnhance.Brightness(im).enhance(1.28); return im.crop(im.getbbox())
def fit(im,h): return im.resize((int(im.width*h/im.height),h),Image.LANCZOS)
bg=Image.open('docs/screens/night_close.jpg').convert('RGB').crop((260,40,1600,560))
stadium=lambda w,h,r,t:Image.blend(bg.resize((w,h)).filter(ImageFilter.GaussianBlur(r)),Image.new('RGB',(w,h),t),.45)
stadium(1200,540,16,(6,22,58)).save(O+'back.jpg',quality=88)
H=dict(kick='c_7_shot_1',dynasty='c_7_run_2',cups='c_6_shot_1',nations='c_6_shot_2',clubs='c_7_shot_2',train='c_6_run_1')
for k,n in H.items(): fit(cut(n),920).save(O+f'hero_{k}.webp',quality=90)
def card(name,who,tint=(10,40,96),dark=False):
    W,Hh=560,380; im=stadium(W,Hh,5,tint).convert('RGBA')
    for n,h,x,y in who:
        c=fit(cut(n),h)
        if dark: c=Image.merge('RGBA',[Image.new('L',c.size,v) for v in(8,14,28)]+[c.getchannel('A')])
        im.alpha_composite(c.crop((max(0,-x),max(0,-y),min(c.width,W-x),min(c.height,Hh-y))),(max(0,x),max(0,y)))
    im.convert('RGB').save(O+f'card_{name}.jpg',quality=88)
card('exhibition',[('c_9_shot_1',560,250,16),('c_7_shot_2',560,-30,20)])
card('random',[('c_6_run_1',500,20,40),('c_7_run_1',500,330,40),('c_7_run_2',560,170,18)],(40,70,120),True)
card('training',[('c_6_run_1',620,170,14)],(16,70,60))
card('penalty',[('c_6_shot_2',560,130,14)],(70,20,60))
card('fives',[('c_7_run_1',500,20,30),('c_6_slide_1',560,230,14)],(90,50,10))
for s in range(2):
    for i in range(11):
        im=Image.open(f'{S}/f_{s}_{i}.png').convert('RGBA'); im=ImageEnhance.Brightness(im).enhance(1.25); a=np.array(im)[...,3]; ys=np.where(a.max(1)>40)[0]; y=ys[0]; row=np.where(a[y+40]>40)[0]; cx=int((row[0]+row[-1])/2) if len(row) else 160
        im.crop((cx-84,y-10,cx+84,y+158)).resize((144,144),Image.LANCZOS).save(O+f'face_{s*11+i}.webp',quality=88)
