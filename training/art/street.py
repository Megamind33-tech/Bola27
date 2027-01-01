# What is painted on a street court: white boards with the marks of many games, two murals, the mark in the middle of the floor. All made here from nothing. python street.py <assets/places> <font.ttf>
import sys,numpy as np
from PIL import Image,ImageDraw,ImageFont,ImageFilter
from scipy.ndimage import gaussian_filter as G,zoom
OUT,FONT=sys.argv[1:3];rng=np.random.default_rng(27)
def noise(h,w,s,seed,o=5):
    r=np.random.default_rng(seed);a=np.zeros((h,w));k=1.
    for i in range(o):
        n=r.standard_normal((max(int(h/s*2**i),2)+3,max(int(w/s*2**i),2)+3));n[:,-3:]=n[:,:3];z=zoom(n,(h/(n.shape[0]-3),w/(n.shape[1]-3)),order=3)[:h,:w];a+=z*k;k*=.55
    return (a-a.mean())/a.std()
def wear(c,h,w,seed,much=1.,chips=1.): # dirt at the foot, chips, streaks of rain, scuffs of the ball
    y=np.linspace(0,1,h)[:,None];n=noise(h,w,h*.5,seed);f=noise(h,w,h*.08,seed+1);rain=G(np.random.default_rng(seed+2).standard_normal((h,w)),(h*.16,1.3));rain/=rain.std()
    dirt=np.clip((y-.72)*3.0+n*.22+f*.10,0,1)*.55*much+np.clip(rain-.6,0,2)*.05*much+np.clip(n-.8,0,1)*.10*much;c=c*(1-dirt[...,None])+np.array([.30,.26,.21])*dirt[...,None]
    chip=np.clip((f*.6+n*.7+(y-.5)*1.1-1.75)*6,0,1)[...,None]*chips;c=c*(1-chip)+np.array([.47,.46,.44])*(.9+.1*f[...,None])*chip
    return c
# the boards: 5 m x 1 m, two panels with a steel post each
h,w=256,1280;c=np.ones((h,w,3))*np.array([.84,.84,.82]);im=Image.fromarray((c*255).astype('u1'));d=ImageDraw.Draw(im,'RGBA')
for _ in range(38):
    x,y=rng.integers(0,w),rng.integers(20,h-10);r=rng.integers(8,24);s=int(rng.integers(18,55));d.ellipse([x-r,y-r,x+r,y+r],fill=(70,66,60,s//2));d.arc([x-r,y-r,x+r,y+r],rng.integers(0,360),rng.integers(200,560),fill=(50,46,42,s),width=2)
for _ in range(26):x,y=rng.integers(0,w),rng.integers(40,h);l=rng.integers(20,120);d.line([x,y,x+l,y+rng.integers(-9,9)],fill=(50,48,46,int(rng.integers(30,90))),width=int(rng.integers(1,3)))
c=np.asarray(im.filter(ImageFilter.GaussianBlur(.8)))/255.;c=wear(c,h,w,4,.8,.0);c[:16]=np.array([.13,.14,.15])*(1+.25*np.linspace(1,-1,16)[:,None,None])
for x in (0,w//2):
    t=np.arange(22)/21.;c[:,x:x+22]=(np.array([.56,.58,.60])*(.55+.6*np.sin(t*np.pi))[:,None])[None];c[:,x+22:x+27]*=.62
Image.fromarray((c.clip(0,1)*255).astype('u1')).save(f'{OUT}/panel.jpg',quality=90)
def ball(d,x,y,r,a): # a football seen in space: the twelve black fives
    p=(1+5**.5)/2;V=np.array([(0,s,t*p) for s in(-1,1) for t in(-1,1)]+[(s,t*p,0) for s in(-1,1) for t in(-1,1)]+[(t*p,0,s) for s in(-1,1) for t in(-1,1)])/np.hypot(1,p);ca,sa=np.cos(a),np.sin(a);R=np.array([[ca,0,sa],[0,1,0],[-sa,0,ca]])@np.array([[1,0,0],[0,np.cos(.5),-np.sin(.5)],[0,np.sin(.5),np.cos(.5)]]);V=V@R.T
    d.ellipse([x-r,y-r,x+r,y+r],fill=(246,245,238),outline=(18,30,48),width=max(int(r*.05),2))
    for i,v in enumerate(V):
        u=np.cross(v,[.3,.9,.2]);u/=np.linalg.norm(u);q=np.cross(v,u);near=sorted(range(12),key=lambda j:-V[j]@v)[1:6];e=V[near[0]]-v*(V[near[0]]@v);a0=np.arctan2(e@q,e@u)
        P=[v*np.cos(.36)+(u*np.cos(a0+k*2*np.pi/5)+q*np.sin(a0+k*2*np.pi/5))*np.sin(.36) for k in range(5)]
        for k in range(5):
            s=P[k];t=V[near[0]]  # seams
            m=s+(s-v)*.62;m/=np.linalg.norm(m)
            if s[2]>0 and m[2]>-.05:d.line([x+s[0]*r,y-s[1]*r,x+m[0]*r,y-m[1]*r],fill=(18,30,48),width=max(int(r*.035),1))
        if all(s[2]>-.02 for s in P):d.polygon([(x+s[0]*r,y-s[1]*r) for s in P],fill=(18,30,48))
def mural(name,seed,cols,word):
    h,w=768,3072;y,x=np.mgrid[0:h,0:w]/h;n=noise(h,w,h*1.4,seed,2)*.10;c=np.ones((h,w,3))*np.array(cols[0]);f=y+.20*np.sin(x*1.9+.6)+.11*np.sin(x*4.1+2+seed)+n-.05*x
    edge=[-.20,-.02,.06,.24,.30,.52,.58,.74,.92,1.02]
    for k,e in enumerate(edge):
        t=f-e-.045*np.sin(x*(2.2+.37*k)+k*1.7);m=np.clip(t*h/1.6,0,1)[...,None];c=c*(1-m)+np.array(cols[(k%(len(cols)-1))+1])*m
    im=Image.fromarray((c.clip(0,1)*255).astype('u1'));d=ImageDraw.Draw(im,'RGBA')
    for k in range(64): # beads along one of the waves
        X=.35+k*.058;Y=.44-(.20*np.sin(X*1.9+.6)+.11*np.sin(X*4.1+2+seed)-.05*X)+.045*np.sin(X*3.1+6);r=h*(.006+.014*abs(np.sin(k*.33)));d.ellipse([X*h-r,Y*h-r,X*h+r,Y*h+r],fill=tuple(int(q*255) for q in cols[0])+(255,))
    ball(d,int(w*.72),int(h*.40),int(h*.25),.5);ft=ImageFont.truetype(FONT,int(h*.34))
    for off,col in(((10,12),(14,24,40,255)),((0,0),(250,246,232,255))):d.text((w*.10+off[0],h*.50+off[1]),word,font=ft,fill=col,anchor='lm',stroke_width=10 if off[0] else 0,stroke_fill=(14,24,40,255))
    c=np.asarray(im)/255.;g=noise(h,w,h*.02,seed+9,3);c=c*(.95+.035*g[...,None]);j=np.ones((h,w));bx=h/3.6*.40;by=h/3.6*.20 # the wall is built of blocks
    for r_ in range(int(h/by)+1):
        Y=int(r_*by);j[Y:Y+2]*=.86
        for q in range(int(w/bx)+2):X=int((q+.5*(r_%2))*bx);j[Y:int(Y+by),X:X+2]*=.88
    c=wear(c*j[...,None],h,w,seed+3,.8);Image.fromarray((c.clip(0,1)*255).astype('u1')).resize((2048,512),Image.LANCZOS).save(f'{OUT}/{name}.jpg',quality=90)
mural('mural_sky',3,[(.93,.91,.85),(.16,.45,.62),(.55,.78,.86),(.93,.91,.85),(.07,.22,.36),(.90,.66,.22),(.30,.62,.76)],'PLAY LOUD')
mural('mural_sun',8,[(.95,.90,.80),(.86,.30,.16),(.97,.66,.20),(.95,.90,.80),(.30,.12,.28),(.10,.46,.46),(.93,.46,.24)],'OUR STREET')
# the mark on the floor: B27 leaning in a cut shield; the game puts it on as old white paint
im=Image.new('L',(1024,1024),0);d=ImageDraw.Draw(im);d.polygon([(150,250),(930,250),(840,640),(560,800),(60,640)],fill=255);d.polygon([(196,286),(884,286),(806,614),(552,758),(112,614)],fill=0);ft=ImageFont.truetype(FONT,330);t=Image.new('L',(900,420),0);ImageDraw.Draw(t).text((450,210),'B27',font=ft,fill=255,anchor='mm');t=t.transform((900,420),Image.AFFINE,(1,.22,-46,0,1,0),Image.BICUBIC);im.paste(255,(60,262),t);im=im.resize((512,512),Image.LANCZOS);im.save(f'{OUT}/mark.png')
