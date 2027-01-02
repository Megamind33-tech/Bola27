# python3 art/skin.py (in training/): does the skin of every man's arms belong to his face? Measures both as assets/men/man.gdshader draws them and prints how far apart they are (2 can just be seen).
# TONES in scripts/men.gd: face beside arm, half way (geometric) to the neck's colour that art/rocket.py measured, 0.84 as light, blue never under 0.8 of green (0.88 on light skin). FLESH in scripts/runner.gd: the last three lines.
import json,struct,re,numpy as np;from PIL import Image
D='assets/men/';lin=lambda c:np.where(c<=.04045,c/12.92,((c+.055)/1.055)**2.4)
def load(f):
    b=open(D+f,'rb').read();n=struct.unpack('<I',b[12:16])[0];j=json.loads(b[20:20+n]);B=b[28+n:]
    def acc(i):
        a=j['accessors'][i];v=j['bufferViews'][a['bufferView']];k={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[a['type']];t={5126:'f4',5121:'u1',5123:'u2',5125:'u4'}[a['componentType']];s=v.get('byteStride',0);o=v.get('byteOffset',0)+a.get('byteOffset',0);w=np.dtype(t).itemsize*k
        if s and s!=w:r=np.stack([np.frombuffer(B,t,k,o+q*s) for q in range(a['count'])])
        else:r=np.frombuffer(B,t,k*a['count'],o).reshape(-1,k)
        return r/{'u1':255.,'u2':65535.}.get(t,1.) if a.get('normalized') else r
    return {m['name']:{k:acc(v) for k,v in m['primitives'][0]['attributes'].items()} for m in j['meshes']}
src=open('scripts/men.gd').read();H=re.findall(r'"([mn]\d+)"',src.split('const HEADS')[1].split(']')[0]);T=np.array([[float(x) for x in t.split(',')] for t in re.findall(r'Vector3\(([^)]*)\)',src.split('const TONES')[1].split('\n')[0])])
men=load('men.glb');men.update(load('more.glb'));kit=lin(np.asarray(Image.open(D+'kit_color.png').convert('RGB'))/255.)
def at(img,uv):h,w=img.shape[:2];return img[np.clip((uv[:,1]%1*h).astype(int),0,h-1),np.clip((uv[:,0]%1*w).astype(int),0,w-1)]
b=men['Body_0'];P=b['POSITION'];c=at(kit,b['TEXCOORD_0']);sk=(c[:,0]-c[:,2])/np.maximum(c[:,0],.02)>.34;arm=sk&(abs(P[:,0])>.3);leg=sk&(P[:,1]<.7)
A=np.median(c[arm],0);print('arm',A.round(3),'leg',np.median(c[leg],0).round(3),arm.sum(),leg.sum())
sheet=[lin(np.asarray(Image.open(D+f).convert('RGB').resize((1536,1024) if 'heads' in f else (1024,1024)))/255.) for f in('heads_color.jpg','more_color.jpg')]
def tame(c,k):l=(c*[.3,.59,.11]).sum();return (l+(c-l)*k)/(1+.45*c.max()**2)
def lab(l):
    f=lambda t:np.cbrt(t) if t>.008856 else 7.787*t+16/116;M=np.array([[.4124,.3576,.1805],[.2126,.7152,.0722],[.0193,.1192,.9505]])@l/[.9505,1,1.089];x,y,z=map(f,M);return np.array([116*y-16,500*(x-y),200*(y-z)])
off=[]
for i,h in enumerate(H):
    m=men[f'Head_{h}_0'];p=m['POSITION'];late=i>23;q=i-24 if late else i;s=sheet[late];cols=s.shape[1]//256;t=s[q//cols*256:q//cols*256+256,q%cols*256:q%cols*256+256];c=at(t,m['TEXCOORD_0']);x,y,z=abs(p[:,0]),p[:,1],p[:,2]
    R=[(y>1.50)&(y<1.56),(y>1.60)&(y<1.66)&(z>.05)&(x>.03)&(x<.065),(y>1.66)&(y<1.675)&(z>.06)&(x>.035),(y>1.705)&(y<1.73)&(z>.085)]
    R=sorted([np.median(c[r],0) for r in R if r.sum()>3],key=lambda v:-v@[.3,.59,.11]);f=(R[0]+R[1])/2 # the two lightest places: no beard, no hair, no shadow
    face=tame(f,.9)*[1,.99,.9];arm_=tame(A*T[i],.9)*[1,.99,.9];a_,b_=lab(face),lab(arm_);off.append([np.linalg.norm(a_-b_),np.linalg.norm((a_-b_)[1:])]);print(h,'apart %.1f, in hue alone %.1f'%tuple(off[-1]),'beside the arm',(f/A).round(3))
print('SKIN apart %.1f, in hue alone %.1f'%tuple(np.mean(off,0)))
for i,n in((0,'m019'),(1,'m022'),(2,'m027')):
    w=load('wear.glb')[f'Wear_{n}_0'];t=lin(np.asarray(Image.open(D+f'wear{i}_color.png').convert('RGB'))/255.);P=w['POSITION'];c=at(t,w['TEXCOORD_0']);q=(c[:,0]-c[:,2])/np.maximum(c[:,0],.02)>.34;q&=(abs(P[:,0])>.57);print('wear',i,q.sum(),np.median(c[q],0).round(3),'flesh',(A/np.median(c[q],0)).round(3))
