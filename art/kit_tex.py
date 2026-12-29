from PIL import Image,ImageDraw,ImageFont,ImageFilter
import numpy as np,glob
fp=[f for f in glob.glob('src/**/*.ttf',recursive=True)];print(fp)
A=[f for f in fp if 'nton' in f] or fp;F=lambda s:ImageFont.truetype(A[0],s)
W,EM,OR,INK=(196,199,197),(4,74,48),(240,92,22),(8,40,30);G='../../../../../../home/user/Bola27/game/assets/player/'
import os;G='/home/user/Bola27/game/assets/player/';os.makedirs(G,exist_ok=True)
def leaf(d,x,y,s,a,c):
    t=np.linspace(0,1,24);w=np.sin(np.pi*t)**.8*.32;P=np.r_[np.c_[w,t],np.c_[-w[::-1],t[::-1]]]*s;R=np.array([[np.cos(a),-np.sin(a)],[np.sin(a),np.cos(a)]]);d.polygon([tuple(p) for p in P@R.T+[x,y]],fill=c)
def text(im,s,cx,cy,h,c,sx=1.,ls=0):
    f=F(400);b=f.getbbox(s);t=Image.new('L',(b[2]-b[0]+20,b[3]-b[1]+20));ImageDraw.Draw(t).text((10-b[0],10-b[1]),s,font=f,fill=255);t=t.resize((int(t.width*h/t.height*sx),int(h)),Image.LANCZOS);im.paste(Image.new('RGB',t.size,c),(int(cx-t.width/2),int(cy-h/2)),t)
S=2048;im=Image.new('RGB',(S,S),W);d=ImageDraw.Draw(im);r=np.random.default_rng(4)
yy,xx=np.mgrid[:S,:S];st=(((xx%512)/512*13)%1<.5)*1.0;a=np.array(im).astype(float)*(1-.035*st-.02*((yy//6)%2)*st)[...,None];im=Image.fromarray(a.astype('u1'));d=ImageDraw.Draw(im)
for cx in(512,1536):
    d.rectangle([cx-512,0,cx+511,10],fill=EM)
    for sg in(-1,1):d.rectangle([cx+sg*497-15,300,cx+sg*497+15,1536],fill=EM)
# front: v 0 = collar .. 1536 = hem
text(im,'NORTHLINE',512,560,104,EM,.92);text(im,'RAIL',512,655,44,OR,1.)
c=Image.new('RGB',(120,140),W);q=ImageDraw.Draw(c);q.polygon([(6,6),(114,6),(114,84),(60,134),(6,84)],fill=EM);leaf(q,60,20,88,.0,OR);leaf(q,60,40,66,.62,W);leaf(q,60,40,66,-.62,W);im.paste(c.resize((66,112),Image.LANCZOS),(650,290))
for x0 in(0,1024):
    d.rectangle([x0,1552,x0+1023,2047],fill=W);d.rectangle([x0,1960,x0+1023,2047],fill=EM);d.rectangle([x0,1938,x0+1023,1950],fill=OR)
HOME=im.copy()
def back(im,name,num,c):text(im,num,1536,640,430,c,1.0);text(im,name,1536,330,92,c,1.0)
HOME.save(G+'shirt_0.png')
SQ=[[('ADDAE',1),('OSEI',2),('MBEKI',4),('LINDQVIST',5),('RUANO',3),('TAVARES',8),('KEITA',6),('BRANDT',14),('NAKO',7),('SOLEKO',10),('MARSH',11)],[('STROM',1),('HALDEN',2),('VARGA',5),('ILIC',4),('PERRIN',3),('OKORO',8),('SANTIN',6),('WOLFE',16),('DEMBA',7),('DUARTE',9),('REYES',11)]]
for t,sq in enumerate(SQ):
    for i,(n,k) in enumerate(sq):b=Image.new('RGB',(2048,2048));back(b,n,str(k),(255,255,255));b.crop((1136,284,1936,860)).convert('L').resize((512,368),Image.LANCZOS).save(G+f'mark_{t}_{i}.png')
im=Image.new('RGB',(1024,1024),EM);d=ImageDraw.Draw(im)
d.rectangle([0,985,1023,1023],fill=W)
leaf(d,256-118,700,90,.0,OR);leaf(d,256-118,722,64,.6,W);leaf(d,256-118,722,64,-.6,W);im.save(G+'shorts.png')
im=Image.new('RGB',(512,1024),W);d=ImageDraw.Draw(im)
d.rectangle([0,0,511,90],fill=EM);d.rectangle([0,104,511,120],fill=EM);d.rectangle([0,132,511,140],fill=OR);a=np.array(im).astype(float);a*=(1-.05*(np.arange(512)%8<3))[None,:,None];Image.fromarray(a.astype('u1')).save(G+'sock.png')
# boot: side projection. u heel..toe, v top..sole; left half lateral, right half medial
im=Image.new('RGB',(1024,512),OR);d=ImageDraw.Draw(im);a=np.array(im).astype(float);yy,xx=np.mgrid[:512,:1024];g=np.clip((xx%512)/512,0,1);a*=(1.05-.28*g)[...,None];a*=(1-.10*(((xx+yy)//5%2)^((xx-yy)//5%2)))[...,None];im=Image.fromarray(np.clip(a,0,255).astype('u1'));d=ImageDraw.Draw(im)
for x in(0,512):
    leaf(d,x+330,190,230,1.15,(250,246,236));leaf(d,x+300,300,150,1.45,(8,60,40))
    d.rectangle([x,418,x+511,511],fill=(18,20,20));d.rectangle([x,408,x+511,420],fill=(250,246,236));d.rectangle([x,0,x+150,70],fill=(24,26,26))

# knit weave normal, tileable
n=256;y,x=np.mgrid[:n,:n]/n;h=np.abs(np.sin(np.pi*x*16))**.6*.6+.4*np.abs(np.sin(np.pi*(y*24+.5*np.floor(x*16)%1)));dx=np.roll(h,-1,1)-np.roll(h,1,1);dy=np.roll(h,-1,0)-np.roll(h,1,0);v=np.stack([-dx*1.1,-dy*1.1,np.ones_like(h)],-1);v/=np.linalg.norm(v,axis=-1,keepdims=True);Image.fromarray(((v*.5+.5)*255).astype('u1')).save(G+'knit.png')
a=np.array(Image.open('mh/sys/skins/young_african_male/young_darkskinned_male_diffuse.png').convert('RGB').resize((2048,2048),Image.LANCZOS)).astype(float)/255;b=np.array(Image.open(glob.glob('mh/sys/skins/young_caucasian_male/*diffuse*.png')[0]).convert('RGB').resize((2048,2048),Image.LANCZOS)).astype(float)/255
c=(a**2.2*.66+b**2.2*.34)**(1/2.2);l=c.mean(-1);L=np.array(Image.fromarray((l*255).astype('u1')).filter(ImageFilter.GaussianBlur(6))).astype(float)/255;c=c*(1+1.0*(l-L)/np.maximum(L,.05))[...,None];Image.fromarray((np.clip(c,0,1)*255).astype('u1'))
h=np.array(Image.fromarray((np.clip((l-L)*3+.5,0,1)*255).astype('u1')).filter(ImageFilter.GaussianBlur(.8))).astype(float)/255;dx=np.roll(h,-1,1)-np.roll(h,1,1);dy=np.roll(h,-1,0)-np.roll(h,1,0);v=np.stack([-dx*4,-dy*4,np.ones_like(h)],-1);v/=np.linalg.norm(v,axis=-1,keepdims=True);Image.fromarray(((v*.5+.5)*255).astype('u1')).resize((1024,1024))
Image.open('mh/sys/eyes/materials/brown_eye.png').convert('RGB').resize((512,512)).save(G+'eye.png')
import shutil;q=glob.glob('mh/sys/eyebrows/eyebrow001/*.png');print(q);Image.open(q[0]).convert('RGBA').resize((512,512)).save(G+'brow.png');q=glob.glob('mh/sys/eyelashes/eyelashes01/*.png');print(q);Image.open(q[0]).convert('RGBA').resize((256,256)).save(G+'lash.png')

# away kit: same cut, navy with pale gold, remapped from the home artwork
def remap(n,main,mark):
    a=np.array((HOME if n=='shirt' else Image.open(G+n+'.png')).convert('RGB')).astype(float);d1=np.abs(a-np.array(W)).sum(-1);d2=np.abs(a-np.array(EM)).sum(-1);k=(d1/(d1+d2+1e-6))[...,None];lum=1+(a.mean(-1,keepdims=True)-a.mean(-1,keepdims=True).max())/255*.0;o=np.array(main)*(1-k)+np.array(mark)*k;org=(a[...,:1]>200)&(a[...,2:]<90);o=np.where(org,np.array((120,190,225)),o);im=Image.fromarray(np.clip(o,0,255).astype('u1'))
    if n!='shirt':im.save(G+n+'_b.png');return
    im.save(G+'shirt_1.png')
NV,GD=(17,26,62),(214,190,120)
remap('shirt',NV,GD);remap('sock',NV,GD);remap('shorts',GD,NV)
