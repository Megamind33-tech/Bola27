# Packs the streets round the grounds and the photographed surfaces of the stands. Buildings: CC-BY models (CREDITS.md) from the Objaverse mirror;
# surfaces: Poly Haven, CC0. Usage: city.py <folder with raw/*.glb, stadium_01.jpg and surf/*.jpg> <game/assets/city>
import sys,os,gzip,json,struct
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from PIL import Image,ImageFilter,ImageEnhance
from city_glb import load
src,out=sys.argv[1:3]
# name: metres per unit, turn in quarter turns so that its front looks along +z
B={'21818e':(1,0),'9a6bbc':(1,0),'592cc5':(1,0),'65523e':(1,0),'8bf9f7':(1,0),'cfcb64':(.01,0),'e6e105':(.3,0),
   'cde0ef':(1,0),'d390f8':(1,0),'bbed1d':(1,0),'8fb848':(.01,0),'ec891e':(1,0),'4407c6':(1,0),'9e8917':(.01,0),
   'dcf171':(.01,0),'1f341f':(.01,0),'4d2c3f':(.01,0),'6488ad':(.01,0),'f8c0a5':(.01,0),'14e3d5':(.01,0)}
TURN=json.load(open(os.path.join(src,'turn.json'))) if os.path.exists(os.path.join(src,'turn.json')) else {}
def loose(T,small): # which triangles belong to a piece bigger than `small` metres
    q=np.round(T.reshape(-1,3)*50).astype('i8'); _,ix=np.unique(q,axis=0,return_inverse=True); ix=ix.reshape(-1,3); up=np.arange(ix.max()+1)
    while True: # the smallest number spreads through everything that touches
        m=up[ix].min(1); n=up.copy()
        for c in range(3): np.minimum.at(n,ix[:,c],m)
        if (n==up).all(): break
        up=n
    g=up[ix[:,0]]; lo=np.full((len(up),3),1e9); hi=-lo
    for c in range(3): np.minimum.at(lo,g,T[:,c]); np.maximum.at(hi,g,T[:,c])
    return np.linalg.norm(hi-lo,axis=1)[g]>small
sheet=Image.new('RGB',(5*1024,4*1024)); info=[]; blob=b''
for i,(n,(k,_)) in enumerate(B.items()):
    P,U,I,im=load(os.path.join(src,'raw',n+'.glb'))[0]
    if im is None: raise SystemExit(n+' has no picture')
    im=im.convert('RGBA'); bg=Image.new('RGBA',im.size,(90,88,84,255)); bg.alpha_composite(im); sheet.paste(bg.convert('RGB').resize((1024,1024),Image.LANCZOS),(i%5*1024,i//5*1024))
    P=P*k; t=TURN.get(n,0)
    for _ in range(t): P=np.stack([P[:,2],P[:,1],-P[:,0]],1)
    lo,hi=P.min(0),P.max(0); P-=[(lo[0]+hi[0])/2,lo[1],(lo[2]+hi[2])/2]
    T=P[I.reshape(-1,3)]; N=np.cross(T[:,1]-T[:,0],T[:,2]-T[:,0]); a=np.linalg.norm(N,axis=1); keep=(a>1e-3); N=N[keep]/a[keep,None]; T=T[keep]; UV=U[I.reshape(-1,3)][keep]
    k=loose(T,2.2 if max(hi-lo)<30 else 4.0); T,N,UV=T[k],N[k],UV[k]
    v=np.concatenate([T.reshape(-1,3),np.repeat(N,3,0),UV.reshape(-1,2)],1).astype('<f4')
    info.append(dict(n=n,at=len(blob)//4,count=len(v),size=[round(float(x),2) for x in hi-lo])); blob+=v.tobytes()
os.makedirs(out,exist_ok=True); h=json.dumps(info).encode()
open(os.path.join(out,'city.bin'),'wb').write(gzip.compress(struct.pack('<I',len(h))+h+blob,9)); sheet.save(os.path.join(out,'fronts.jpg'),quality=88)
# surfaces, 4 x 2 of 512: 0 roof steel from below, 1 glass front, 2 brick with windows, 3 brick, 4 profiled sheet, 5 asphalt, 6 cladding, 7 concrete
ph=Image.open(os.path.join(src,'stadium_01.jpg')).convert('RGB'); k=2100/2016
def cut(q): # corners in the picture, clockwise from top left
    q=[(5050+x*k,1380+y*k) for x,y in q]; return ph.transform((512,512),Image.QUAD,sum(([*q[j]] for j in (0,3,2,1)),[]),Image.BICUBIC)
def flat(im): # take the slow changes of light out, so it repeats
    a=np.asarray(im.convert('RGB')).astype('f4'); b=np.asarray(im.convert('RGB').filter(ImageFilter.GaussianBlur(90))).astype('f4'); return Image.fromarray(np.clip(a/np.maximum(b,8)*a.mean((0,1)),0,255).astype('u1'))
S=[cut([(975,82),(1280,92),(1230,288),(985,284)]),cut([(742,333),(1047,326),(1047,365),(742,373)]),cut([(1364,322),(1569,334),(1569,408),(1364,398)])]
for n in ('brick','sheet','asphalt','clad','concrete'): S.append(flat(Image.open(os.path.join(src,'surf',n+'.jpg')).convert('RGB').resize((512,512),Image.LANCZOS)))
s=Image.new('RGB',(2048,1024))
for i,x in enumerate(S): s.paste(x,(i%4*512,i//4*512))
s.save(os.path.join(out,'surfaces.jpg'),quality=92); print(json.dumps(info),os.path.getsize(os.path.join(out,'fronts.jpg'))>>10,os.path.getsize(os.path.join(out,'city.bin'))>>10)
