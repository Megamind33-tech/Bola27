# What the app needs to dress the training man's movements in the master: python3 wear.py master.npz ../../assets/runner.glb ../../assets/man
import sys,json,numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter
from moves import *
MAN,OLD,OUT=sys.argv[1:4];M=Master(MAN);O=Old(OLD);R=Mover(M,O);ix=M.ix;H=lambda b:M.H[ix[b]];out=dict(bones=[],points=[],foot={});inv={v:k for k,v in SRC.items()}
for i,b in enumerate(M.names):out['bones'].append(dict(name=b,old='Bip01 '+SRC[b] if b in SRC else '',fix=[float(x) for x in R.fix[b].T.reshape(-1)] if b in SRC else []))
un=lambda m:m[:3,:3]/np.linalg.norm(m[:3,:3],axis=0)
for S in('Left','Right'): # his ball of the foot stands where the other man's does, his sole on the ground
    f,t=S+'Foot',S+'Toes';B=un(O.rest[R.n[f]]);new=B@R.fix[f]@M.A[ix[f]].T;d=new@(H(t)-H(f));at=R.pos(t)-d;at[1]=H(f)[1];out['foot'][S]=[float(x) for x in B.T@(at-R.pos(f))];print(S,'ankle moves',(at-R.pos(f)).round(3))
own=M.W.argmax(1)
for b in('Hips','Spine','Chest','UpperChest','Head','LeftShoulder','RightShoulder'): # he lies on these
    k=np.where(own==ix[b])[0]
    if not len(k):continue
    q=M.V[k];c=q.mean(0);seen=set()
    for a in np.arange(0,2*np.pi,np.pi/4):
        for y in(-.5,.5):j=int(((q-c)@np.array([np.cos(a),y,np.sin(a)])).argmax());seen.add(j)
    for j in seen:n=(q[j]-c)/np.linalg.norm(q[j]-c);out['points'].append([ix[b]]+[float(x) for x in M.A[ix[b]].T@(q[j]+n*.006-H(b))])
json.dump(out,open(OUT+'/wear.json','w'),separators=(',',':'));print(len(out['points']),'points to lie on')
def pic(n,s,size,q=92):Image.open(f'../../master/{s}.png').convert('RGB').resize((size,size),Image.LANCZOS).save(f'{OUT}/{n}.jpg',quality=q,subsampling=0)
for p in('head','body'):pic(p+'_color',p+'_color',2048);pic(p+'_normal',p+'_normal',2048 if p=='head' else 1024);pic(p+'_orm',p+'_orm',1024)
pic('eye','eye',256);Image.open('../../master/lashes.png').save(OUT+'/lashes.png')
# folds and weave of plain training clothes; repeats
n=512;rg=np.random.default_rng(2);z=rg.normal(size=(n,n))
def folds(a,s1,s2): # long soft creases that run at an angle
    f=np.fft.fft2(z);ky,kx=np.meshgrid(np.fft.fftfreq(n),np.fft.fftfreq(n),indexing='ij');u=kx*np.cos(a)+ky*np.sin(a);v=-kx*np.sin(a)+ky*np.cos(a);r=np.real(np.fft.ifft2(f*np.exp(-2*np.pi**2*((u*s1)**2+(v*s2)**2))));return r/r.std()
c=folds(1.2,46,11)+.8*folds(1.95,40,9)+.5*folds(.25,30,10);c=np.sign(c)*np.abs(c)**1.3;yy,xx=np.mgrid[0:n,0:n];weave=np.sin(xx*np.pi/2)*np.sin(yy*np.pi/2);hgt=c*2.6+weave*.12;gx=(np.roll(hgt,-1,1)-np.roll(hgt,1,1))/2;gy=(np.roll(hgt,-1,0)-np.roll(hgt,1,0))/2;N=np.stack([-gx,gy,np.ones_like(gx)],-1);N/=np.linalg.norm(N,axis=-1,keepdims=True);Image.fromarray(((N*.5+.5)*255).astype(np.uint8)).save(OUT+'/cloth_normal.jpg',quality=93,subsampling=0)
