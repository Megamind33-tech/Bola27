# The gusset of the shorts: where the two legs are sewn together the cloth is laid smooth and takes its movement from both thighs, so it does not
# crumple when he kneels or strides. Run once, straight after kit.py:  python3 art/gusset.py <athlete.glb from kit.py> <athlete.glb out> <kit_nor.png>
import sys,json,struct;import numpy as np;from PIL import Image
b=bytearray(open(sys.argv[1],'rb').read());n=struct.unpack_from('<I',b,12)[0];j=json.loads(b[20:20+n]);o=28+n
def view(i):
    a=j['accessors'][i];v=j['bufferViews'][a['bufferView']];assert 'byteStride' not in v;t={5126:'<f4',5123:'<u2',5121:'u1',5125:'<u4'}[a['componentType']];c={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[a['type']]
    return np.frombuffer(b,t,a['count']*c,o+v.get('byteOffset',0)+a.get('byteOffset',0)).reshape(-1,c)
p=[m for m in j['meshes'] if m['name']=='Kit'][0]['primitives'][0];A={k:view(v) for k,v in p['attributes'].items()};F=view(p['indices']).reshape(-1,3).astype(int);P=A['POSITION'];part=A['COLOR_0'][:,2]
ss=lambda a,b_,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b_-a),0,1))
short=(part>.5)&(part<.7);W=np.zeros((len(P),21));np.add.at(W,(np.arange(len(P))[:,None],A['JOINTS_0'].astype(int)),A['WEIGHTS_0'])
_,ix=np.unique(np.round(P/1e-4).astype(int),axis=0,return_inverse=True);ix=ix.ravel();N=ix.max()+1;f=F[short[F].all(1)];f=ix[f];E=np.concatenate([f[:,[0,1]],f[:,[1,2]],f[:,[2,0]]]);E=np.unique(np.sort(np.r_[E],1),axis=0);E=E[E[:,0]!=E[:,1]];E=np.r_[E,E[:,::-1]]
deg=np.bincount(E[:,0],minlength=N);first=np.zeros(N,int);first[ix]=np.arange(len(P));X=P[first].astype(float).copy();V=W[first].copy();sh=np.zeros(N,bool);sh[ix[short]]=True
def spread(x):
    y=np.zeros_like(x);np.add.at(y,E[:,0],x[E[:,1]]);return y/np.maximum(deg,1)[:,None]
low=X[sh&(np.abs(X[:,0])<.008),1].min();q=(X-[0,low+.01,0])*[1,1,.45];near=ss(.075,.030,np.linalg.norm(q,axis=1))*sh*(deg>0);k=near[:,None] # deeper from front to back than it is wide
for _ in range(40):V+=(spread(V)-V)*k*.6
for _ in range(8):X+=(spread(X)-X)*k*.5
new=X[ix];V=V[ix];m=short&(near[ix]>1e-3);print('crotch at %.3f m,'%low,m.sum(),'points, moved up to %.1f mm'%(np.linalg.norm(new-P,axis=1)[m].max()*1000))
fn=np.cross(X[f[:,1]]-X[f[:,0]],X[f[:,2]]-X[f[:,0]]);NN=np.zeros((N,3))
for c in range(3):np.add.at(NN,f[:,c],fn)
NN=NN[ix];old=A['NORMAL'].copy();NN*=np.sign((NN*old).sum(1).sum());NN/=np.linalg.norm(NN,axis=1,keepdims=True)+1e-12;nn=old+(NN-old)*near[ix][:,None];nn/=np.linalg.norm(nn,axis=1,keepdims=True)
J=np.argsort(-V,1)[:,:4];w=np.take_along_axis(V,J,1);w/=w.sum(1,keepdims=True);J=np.where(w>0,J,0)
for k_,x in(('POSITION',new),('NORMAL',nn),('JOINTS_0',J),('WEIGHTS_0',w)):A[k_][m]=x[m].astype(A[k_].dtype)
open(sys.argv[2],'wb').write(b)
# and the folds that were painted there from the crumpled cloth go flat
I=np.array(Image.open(sys.argv[3]).convert('RGB')).astype(float);R=I.shape[0];M=np.zeros((R,R));uv=A['TEXCOORD_0']*R-.5;kv=near[ix]
for t in F[short[F].all(1)&(kv[F].max(1)>0)]:
    a=uv[t];x0,y0=np.maximum(np.floor(a.min(0)).astype(int)-1,0);x1,y1=np.minimum(np.ceil(a.max(0)).astype(int)+1,R-1);D=(a[1,0]-a[0,0])*(a[2,1]-a[0,1])-(a[2,0]-a[0,0])*(a[1,1]-a[0,1])
    if abs(D)<1e-9:continue
    yy,xx=np.mgrid[y0:y1+1,x0:x1+1];u=((a[1,0]-xx)*(a[2,1]-yy)-(a[2,0]-xx)*(a[1,1]-yy))/D;v=((a[2,0]-xx)*(a[0,1]-yy)-(a[0,0]-xx)*(a[2,1]-yy))/D;w=1-u-v;i=(np.minimum(np.minimum(u,v),w)>-.15);c=np.clip(u*kv[t[0]]+v*kv[t[1]]+w*kv[t[2]],0,1);M[y0:y1+1,x0:x1+1]=np.where(i,np.maximum(M[y0:y1+1,x0:x1+1],c),M[y0:y1+1,x0:x1+1])
M=np.clip(M*1.6,0,1)[...,None];Image.fromarray((I+(np.array([127.5,127.5,205.])-I)*M).round().astype('u1')).save(sys.argv[3]);print('folds eased over',int((M>0).sum()),'pixels')
