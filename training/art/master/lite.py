# The master for a phone: skin only where it shows, a real shirt, shorts and boots over the rest, few triangles, short curls that are drawn only close by.
# <blender python> lite.py master.npz master.glb out.glb
import bpy,sys,json,struct,numpy as np
from scipy.spatial import cKDTree
MAN,IN,OUT=sys.argv[1:4]
d=np.load(MAN);names=[str(x) for x in d['names']];J={n:p for n,p in zip(names,d['head'])};b=open(IN,'rb').read();n=struct.unpack('<I',b[12:16])[0];js=json.loads(b[20:20+n]);bin_=b[28+n:];CT={5126:np.float32,5123:np.uint16,5125:np.uint32,5121:np.uint8};NC=dict(SCALAR=1,VEC2=2,VEC3=3,VEC4=4,MAT4=16)
def acc(i):
    a=js['accessors'][i];v=js['bufferViews'][a['bufferView']];t=CT[a['componentType']];k=NC[a['type']];x=np.frombuffer(bin_,t,a['count']*k,v['byteOffset']).reshape(-1,k);return x/np.iinfo(t).max if a.get('normalized') else x.astype(float)
def part(name):
    p=next(m for m in js['meshes'] if m['name']==name)['primitives'][0];a=p['attributes'];j=acc(a['JOINTS_0']).astype(int);w=acc(a['WEIGHTS_0']);W=np.zeros((len(j),len(names)))
    for k in range(4):np.add.at(W,(np.arange(len(j)),j[:,k]),w[:,k])
    return dict(v=acc(a['POSITION']),uv=acc(a['TEXCOORD_0']),W=W,t=acc(p['indices']).astype(int).reshape(-1,3),c=acc(a['COLOR_0']) if 'COLOR_0' in a else None,tan=acc(a['TANGENT']) if 'TANGENT' in a else None,n=acc(a['NORMAL']))
st=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
def normals(v,t):
    f=np.cross(v[t[:,1]]-v[t[:,0]],v[t[:,2]]-v[t[:,0]]);n=np.zeros_like(v)
    for k in range(3):np.add.at(n,t[:,k],f)
    return n/(np.linalg.norm(n,axis=1,keepdims=True)+1e-12)
def lap(v,t,it,lock=None):
    import scipy.sparse as sp
    e=np.concatenate([t[:,[0,1]],t[:,[1,2]],t[:,[2,0]]]);A=sp.coo_matrix((np.ones(len(e)),(e[:,0],e[:,1])),(len(v),)*2).tocsr();A=((A+A.T)>0).astype(float);A=sp.diags(1/np.maximum(np.asarray(A.sum(1)).ravel(),1))@A;o=v.copy()
    for _ in range(it):n=.5*v+.5*(A@v);v=n if lock is None else np.where(lock[:,None],o,n)
    return v
# one skin: head and body welded where they meet
H,B=part('Head'),part('Body');v=np.concatenate([B['v'],H['v']]);W=np.concatenate([B['W'],H['W']]);uv=np.concatenate([B['uv'],H['uv']]);t=np.concatenate([B['t'],H['t']+len(B['v'])]);mat=np.r_[np.zeros(len(B['t']),int),np.ones(len(H['t']),int)]
_,first,inv=np.unique(np.round(v*1e5).astype(np.int64),axis=0,return_index=True,return_inverse=True);inv=inv.ravel();P,PW,T,TU=v[first],W[first],inv[t],uv[t];print('skin',len(P),'points',len(T),'triangles')
ax=abs(P[:,0]);sh,el=J['LeftUpperArm'],J['LeftLowerArm'];Q=np.stack([ax,P[:,1],P[:,2]],1);arm=((Q-sh)@(el-sh))/((el-sh)@(el-sh));aw=PW[:,[i for i,n in enumerate(names) if 'Arm' in n or 'Elbow' in n or 'Hand' in n or any(q in n for q in('Thumb','Index','Middle','Ring','Little'))]].sum(1);out=(aw>.5)*1.;arm=np.where(out>.5,arm,-1.);nk=J['Neck'];collar=P[:,1]-(nk[1]-.012-np.clip((P[:,2]-nk[2])*.50,-.02,.05))+np.where(ax>.085,-9,0)*0
N0=normals(P,T)
def clip(t,f,*at): # keeps where f<0, cutting the triangles on the line itself
    """t: triangles; f: value per point; at: arrays per point"""
    o=[];new=[];cache={};n0=len(f);s=f[t]<0
    def mid(a,b):
        k=(min(a,b),max(a,b))
        if k not in cache:cache[k]=n0+len(new);new.append((k[0],k[1],f[k[0]]/(f[k[0]]-f[k[1]])))
        return cache[k]
    src=[]
    for i,(q,z) in enumerate(zip(t,s)):
        m=z.sum()
        if m==3:o.append(tuple(q));src.append(i)
        elif m==0:continue
        else:
            r=0
            while not (z[r] if m==1 else not z[r]):r+=1
            a,b_,c=q[r],q[(r+1)%3],q[(r+2)%3]
            if m==1:o.append((a,mid(a,b_),mid(a,c)));src.append(i)
            else:x,y=mid(a,b_),mid(a,c);o+=[(x,b_,c),(x,c,y)];src+=[i,i]
    if new:a=np.array([[x,y] for x,y,_ in new]);w=np.array([z for *_,z in new])[:,None];at=[np.concatenate([q,q[a[:,0]]*(1-w)+q[a[:,1]]*w]) for q in at]
    return np.array(o),np.array(src),list(at)
def tidy(t,*at):u,i=np.unique(t,return_inverse=True);return i.reshape(-1,3),[q[u] for q in at]
WA=[P,PW]
def rim(t):
    e=np.sort(np.concatenate([t[:,[0,1]],t[:,[1,2]],t[:,[2,0]]]),1);u,c=np.unique(e,axis=0,return_counts=True);return u[c==1]
def cloth(f,thick,smooth):
    """a garment: the skin under it, clipped on its own line, smoothed, and standing off"""
    big,_=tidy(T[(f[T]<.035).any(1)],P);keep=np.unique(T[(f[T]<.035).any(1)]);p=P[keep];w=PW[keep];ff=f[keep];s=lap(p,big,smooth);n=normals(s,big);n=lap(n,big,6);n/=np.linalg.norm(n,axis=1,keepdims=True)+1e-9;off=thick(p);q=s+n*off[:,None]
    tr=cKDTree(P);D,j=tr.query(q);gap=((q-P[j])*N0[j]).sum(1);q=q+n*np.clip(.0045-gap,0,.03)[:,None];q=lap(q,big,2) # never inside him
    inner=(p[:,1]<J['LeftUpperLeg'][1]-.05)&(abs(p[:,0])<.05);q[inner,0]=np.sign(p[inner,0])*np.maximum(abs(q[inner,0]),.003)
    w=lap(w,big,smooth*2);w/=w.sum(1,keepdims=True) # cloth gives way over a wider stretch than skin
    t2,_,(q,w)=clip(big,ff,q,w);t2,(q,w)=tidy(t2,q,w);e=rim(t2);nb={}
    for a,b_ in e:nb.setdefault(a,[]).append(b_);nb.setdefault(b_,[]).append(a)
    k=np.array([x for x in nb if len(nb[x])==2]);N_=np.array([nb[x] for x in k])
    for _ in range(25):q[k]=q[k]*.5+q[N_].mean(1)*.5 # an even edge, not the skin's triangles
    return q,w,t2
wave=lambda p:.0018*np.sin(p[:,1]*31+np.arctan2(p[:,0],p[:,2])*3)+.0014*np.sin(p[:,1]*17-np.arctan2(p[:,0],p[:,2])*5+1.3)
yy=P[:,1];hem=.885
f_shirt=np.maximum.reduce([np.where(out>.5,-9,hem-yy),np.where((ax<.12)&(yy>1.35),collar,-9),(arm-.70)*.27])
top=lambda p:.0075+.018*st(1.25,.95,p[:,1])*(abs(p[:,0])<.2)+.012*st(.18,.32,abs(p[:,0]))+wave(p)
leg=lambda p:.0055+.020*st(.90,.60,p[:,1])+.8*wave(p)
hand=np.where((out>.5)&(arm>.3),1.,0.);f_short=np.maximum(yy-.965,.575-yy);f_short=np.where(aw>.4,1.,f_short)
SHIRT=cloth(f_shirt,top,14);SHORTS=cloth(f_short,leg,16);print('shirt',len(SHIRT[2]),'shorts',len(SHORTS[2]))
f_sock=np.maximum(yy-.405,.045-yy);SOCKS=cloth(f_sock,lambda p:.0052+.0022*st(.385,.402,p[:,1])-.0045*st(.105,.075,p[:,1]),8);print('socks',len(SOCKS[2]))
# boots: a last drawn round each foot, slice by slice from heel to toe
def boot(s):
    k=(P[:,0]*s>0)&(yy<.085);q=P[k];a=J['LeftFoot' if s>0 else 'RightFoot'];b_=J['LeftToes' if s>0 else 'RightToes'];f=(b_-a)*[1,0,1];f/=np.linalg.norm(f);r=np.array([f[2],0,-f[0]]);u=(q-a)@f;c=(q-a)@r;lo,hi=u.min()-.004,u.max()+.008;n=15;m=16;v=[];z=np.linspace(0,1,n);z=.5-.5*np.cos(z*np.pi)
    W0=[];H0=[]
    for x in z:
        x=lo+(hi-lo)*x;g=abs(u-x)<.016;g=g if g.sum()>5 else np.argsort(abs(u-x))[:12];W0.append((c[g].min(),c[g].max()));H0.append(q[g,1].max())
    from scipy.ndimage import gaussian_filter1d as gf
    W0=gf(np.array(W0),1.0,axis=0,mode='nearest');H0=np.minimum(gf(np.array(H0),1.0,mode='nearest')+.007,.088);an=np.linspace(0,2*np.pi,m,endpoint=False)
    for i,x in enumerate(z):
        end=min(1.,np.sqrt(max(1-((x-.5)/.5)**2,0))**.55*1.05);cx=W0[i].mean();w=(np.ptp(W0[i])/2+.006)*max(end,.05);top=H0[i]*(.45+.55*end);co,si=np.cos(an),np.sin(an);X=cx+w*np.sign(co)*abs(co)**.8;Y=np.where(si>0,.018+(top-.018)*abs(si)**.9,.018-.018*np.minimum(abs(si)*1.7,1));lift=.012*max(0,(x-.80)/.2)**2;v.append(a*[1,0,1]+np.outer(np.full(m,lo+(hi-lo)*x),f)+np.outer(X,r)+np.outer(Y+lift,[0,1,0]))
    v=np.concatenate(v);t_=[]
    for i in range(n-1):
        for j in range(m):A,B_,C,D=i*m+j,i*m+(j+1)%m,(i+1)*m+j,(i+1)*m+(j+1)%m;t_+=[(A,C,B_),(B_,C,D)]
    for i,o in((0,1),(n-1,-1)):
        for j in range(1,m-1):t_.append((i*m,i*m+(j if o>0 else j+1),i*m+(j+1 if o>0 else j)))
    t_=np.array(t_);nn=normals(v,t_);mid=v.mean(0)
    if ((v-mid)*nn).sum()<0:t_=t_[:,::-1]
    d_=(v-a)@f;ball=(b_-a)@f;toe=st(ball-.012,ball+.022,d_);W_=np.zeros((len(v),len(names)));S='Left' if s>0 else 'Right';W_[:,names.index(S+'Toes')]=toe;W_[:,names.index(S+'Foot')]=1-toe;return v,W_,t_
b1,b2=boot(1),boot(-1);BOOTS=(np.concatenate([b1[0],b2[0]]),np.concatenate([b1[1],b2[1]]),np.concatenate([b1[2],b2[2]+len(b1[0])]));print('boots',len(BOOTS[2]))
# skin that shows
under=np.maximum.reduce([-(f_shirt+.022),-9*np.ones(len(P))]);hide=np.minimum.reduce([np.where(yy<.07,-1,9.)]+[f_shirt+.020,f_short+.030,f_sock+.02]);keep=(hide[T]>0).any(1);ST,SM,SU=T[keep],mat[keep],TU[keep];print('skin that shows',len(ST))
def thin(v,W,t,target,uvs=None,ms=None,care=None):
    me=bpy.data.meshes.new('m');me.from_pydata(v.tolist(),[],t.tolist());ob=bpy.data.objects.new('m',me);bpy.context.scene.collection.objects.link(ob)
    if uvs is not None:
        l=me.uv_layers.new(name='u')
        l.data.foreach_set('uv',uvs.reshape(-1).astype(np.float32))
    if ms is not None:
        for q in range(2):me.materials.append(bpy.data.materials.new('q%d'%q))
        me.polygons.foreach_set('material_index',ms.astype(np.int32))
    for i,nm in enumerate(names):
        g=ob.vertex_groups.new(name=nm)
        for x in np.where(W[:,i]>1e-4)[0]:g.add([int(x)],float(W[x,i]),'REPLACE')
    if target<len(t):
        m=ob.modifiers.new('d','DECIMATE');m.ratio=target/len(t);m.use_collapse_triangulate=True
        if care is not None:
            g=ob.vertex_groups.new(name='care')
            for x in np.where(care>0)[0]:g.add([int(x)],float(care[x]),'REPLACE')
            m.vertex_group='care';m.invert_vertex_group=True;m.vertex_group_factor=1.0
    e=ob.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh();e.calc_loop_triangles();vv=np.array([x.co[:] for x in e.vertices]);tt=np.array([x.vertices[:] for x in e.loop_triangles]);lo=np.array([x.loops[:] for x in e.loop_triangles]);mm=np.array([x.material_index for x in e.loop_triangles]);WW=np.zeros((len(vv),len(names)))
    for x in e.vertices:
        for g in x.groups:
            if g.group<len(names):WW[x.index,g.group]=g.weight
    U=None
    if uvs is not None:U=np.zeros((len(e.loops),2),np.float32);e.uv_layers[0].data.foreach_get('uv',U.reshape(-1)) if False else None;U=np.array([q.uv[:] for q in e.uv_layers[0].data])[lo]
    return vv,WW,tt,U,mm
M=[];TAN={}
def four(W):j=np.argsort(-W,1)[:,:4];w=np.take_along_axis(W,j,1);return j,w/np.maximum(w.sum(1,keepdims=True),1e-9)
def add(name,v,n,uv,W,t,col=None):j,w=four(W);M.append((name,v,n,uv,j,w,t,col))
def split(v,n,W,t,U): # one point per place and layout corner
    k=np.concatenate([t.reshape(-1,1),np.round(U.reshape(-1,2)*1e5)],1).astype(np.int64);_,i,inv=np.unique(k,axis=0,return_index=True,return_inverse=True);a=t.reshape(-1)[i];return v[a],n[a],U.reshape(-1,2)[i],W[a],inv.reshape(-1,3)
care=np.clip(st(1.50,1.56,yy)*.42+st(1.71,1.74,yy)*.33+st(1.56,1.60,yy)*st(.03,.08,P[:,2])*.33+.35*(PW[:,[i for i,q in enumerate(names) if any(f in q for f in('Thumb','Index','Middle','Ring','Little','Hand'))]].sum(1)>.5),0,1)
v1,W1,t1,U1,m1=thin(P,PW,ST,9200,SU,SM,care);n1=normals(v1,t1);D,j=cKDTree(P).query(v1);n1=np.where((D<.002)[:,None],N0[j],n1)
under=np.minimum(np.minimum(f_shirt,f_short),f_sock);j=cKDTree(P).query(v1,k=3)[1];tuck=st(.004,-.010,under[j].mean(1));v1=v1-n1*(tuck*.008)[:,None] # what lies under cloth stays under it
for name,q in(('BodySkin',0),('HeadSkin',1)):k=m1==q;a,b_,c,e,f=split(v1,n1,W1,t1[k],U1[k]);add(name,a,b_,c,e,f)
def round_uv(v,t): # the weave runs round him
    a=np.arctan2(v[:,0],v[:,2])/(2*np.pi);U=np.stack([a*2.2,v[:,1]*2.2],1)[t];c=U[:,:1,:1];U[...,0]-=np.round((U[...,0]-c[...,0])/2.2)*2.2;return U
for name,(v,w,t),k in(('Shirt',SHIRT,2300),('Shorts',SHORTS,1300),('Socks',SOCKS,900),('Boots',BOOTS,1100)):
    cr=np.zeros(len(v));cr[np.unique(rim(t))]=.9 if len(rim(t)) else 0;v,w,t,_,_=thin(v,w,t,k,care=cr);n=normals(v,t)
    if name=='Shorts':j=cKDTree(P).query(v,k=3)[1];v=v-n*(st(.012,-.012,f_shirt[j].mean(1))*.009)[:,None]
    a,b_,c,e,f=split(v,n,w,t,round_uv(v,t));add(name,a,b_,c,e,f,np.stack([a[:,1],a[:,1]*0,a[:,1]*0,a[:,1]*0+1],1))
for name,k in(('LeftEyeball',130),('RightEyeball',130)):
    q=part(name);kk=np.round(q['v']*1e5).astype(np.int64);_,f1,iv=np.unique(kk,axis=0,return_index=True,return_inverse=True);v,w,t,U,_=thin(q['v'][f1],q['W'][f1],iv.ravel()[q['t']],k,q['uv'][q['t']]);a,b_,c,e,f=split(v,normals(v,t),w,t,U);add(name,a,b_,c,e,f)
# the hair: the scalp again, in layers that stand up to 7 mm off it
from hair import Fade
F=Fade(IN);HI=np.unique(t1[m1==1]);hp=np.zeros(len(v1));uvp=np.zeros((len(v1),2));uvp[t1[m1==1].ravel()]=U1[m1==1].reshape(-1,2);px=np.clip((uvp*2048).astype(int),0,2047);hp[HI]=F(v1[HI],F.mask[px[HI,1],px[HI,0]]>.5,uvp[HI]);k=(m1==1)&(hp[t1]>0).any(1)&(U1[...,0]<.5).any(1);LV=7;TALL=.0075;a,b_,c,e,f=split(v1,n1,W1,t1[k],U1[k]);z=(np.arange(LV)+.4)/LV
rows=[a+b_*(TALL*q*np.clip(st(0,.75,F(a,F.mask[np.clip((e[:,1]*2048).astype(int),0,2047),np.clip((e[:,0]*2048).astype(int),0,2047)]>.5,e)),.08,1)+.0003)[:,None] for q in z];n=len(a);add('Curls',np.concatenate(rows),np.tile(b_,(LV,1)),np.tile(c,(LV,1)),np.tile(e,(LV,1)),np.concatenate([f+n*q for q in range(LV)]),np.repeat(np.stack([z,z,z,z*0+1],1),n,0))
q=part('Lashes');add('Lashes',q['v'],q['n'],q['uv'],q['W'],q['t'])
def fewer(name,segs,count,keep_every): # whole curls, with fewer bends
    q=part(name);z=2*(segs+1);c=len(q['v'])//z;pick=np.random.default_rng(1).permutation(c)[:count];r=np.arange(0,segs+1,keep_every);r=r if r[-1]==segs else np.r_[r,segs];i=(pick[:,None,None]*z+r[None,:,None]*2+np.arange(2)).reshape(-1);m=len(r);o=(np.arange(len(pick))[:,None]*2*m+np.arange(m-1)*2)[...,None];f=(o+np.array([0,1,2,1,3,2])).reshape(-1,3);add(name,q['v'][i],q['n'][i],q['uv'][i],q['W'][i],f,q['c'][i]);TAN[name]=q['tan'][i]
fewer('Brows',3,443,3)
# further off: the whole man in one piece, painted from one picture. Mid for a camera beside him, Far for a whole match (and for every shadow).
def whole(name,skin_n,cloth_n,head=.6):
    v,W,t,U,ms=thin(P,PW,ST,skin_n,SU,SM,np.clip(care*head,0,.97));n=normals(v,t);D,j=cKDTree(P).query(v);n=np.where((D<.002)[:,None],N0[j],n);u3=under[cKDTree(P).query(v,k=3)[1]].mean(1);v=v-n*(st(.004,-.010,u3)*.010)[:,None];see=(u3[t]>-.02).any(1);t,U,ms=t[see],U[see],ms[see]
    hi=np.unique(t[ms==1]);uq=np.zeros((len(v),2));uq[t[ms==1].ravel()]=U[ms==1].reshape(-1,2);px=np.clip((uq*2048).astype(int),0,2047);h=np.zeros(len(v));h[hi]=F(v[hi],F.mask[px[hi,1],px[hi,0]]>.5,uq[hi]);h*=uq[:,0]<.5;v=v+n*(h*.0055)[:,None] # his hair as a shape
    U=U.copy();U[...,0]=U[...,0]*.5+np.where(ms==1,0,.5)[:,None];a,b_,c,e,f=split(v,n,W,t,U);rows=[(a,b_,c,e,f,np.zeros((len(a),2)),0.)];back=lambda v,n,z:np.stack([np.clip(.5-v[:,0]/.5,0,1),np.clip((1.52-v[:,1])/.5,0,1),(n[:,2]<-.25)*(z==1.)],1) # where on his back a number would be: across, down, and whether it is his back at all
    for z,(g,k) in enumerate(zip((SHIRT,SHORTS,SOCKS,BOOTS),cloth_n)):
        v,w,t=g;cr=np.zeros(len(v));cr[np.unique(rim(t))]=.9 if len(rim(t)) else 0;v,w,t,_,_=thin(v,w,t,k,care=cr);n=normals(v,t)
        if z==1:j=cKDTree(P).query(v,k=3)[1];v=v-n*(st(.012,-.012,f_shirt[j].mean(1))*.009)[:,None]
        a,b_,c,e,f=split(v,n,w,t,round_uv(v,t));rows.append((a,b_,np.zeros((len(a),2)),e,f,c,(z+1)*.2))
    at=np.cumsum([0]+[len(r[0]) for r in rows]);j=np.concatenate([r[4]+k for r,k in zip(rows,at)]);v=np.concatenate([r[0] for r in rows]);z=np.concatenate([np.full(len(r[0]),r[6]) for r in rows])
    add(name,v,np.concatenate([r[1] for r in rows]),np.concatenate([r[2] for r in rows]),np.concatenate([r[3] for r in rows]),j,np.concatenate([z[:,None],np.where(z[:,None]==.2,back(v,np.concatenate([r[1] for r in rows]),np.ones(len(v))),0)],1));UV2[name]=np.concatenate([r[5] for r in rows])
UV2={};whole('Mid',4200,(1300,700,500,420));whole('Far',1800,(620,300,200,200),1.25)
for m in M:print('%-13s %6d triangles'%(m[0],len(m[6])))
sys.argv=['x'];BB=b'';views=[];ac=[]
def put(x,ty,ct,tg=None,mm=False,norm=False):
    global BB
    x=np.ascontiguousarray(x);BB+=b'\0'*(-len(BB)%4);views.append(dict(buffer=0,byteOffset=len(BB),byteLength=x.nbytes,**({'target':tg} if tg else {})));BB+=x.tobytes();ac.append(dict(bufferView=len(views)-1,componentType=ct,count=len(x),type=ty,**(dict(normalized=True) if norm else {}),**(dict(min=x.min(0).tolist(),max=x.max(0).tolist()) if mm else {})));return len(ac)-1
nodes=[dict(k) for k in js['nodes'] if 'mesh' not in k and k.get('name')!='Master'];ib=put(np.float32(acc(js['skins'][0]['inverseBindMatrices'])),'MAT4',5126);mats=[];meshes=[]
for name,v,n,uv,j,w,t,col in M:
    at=dict(POSITION=put(v.astype(np.float32),'VEC3',5126,34962,True),NORMAL=put(n.astype(np.float32),'VEC3',5126,34962),TEXCOORD_0=put(uv.astype(np.float32),'VEC2',5126,34962),JOINTS_0=put(j.astype(np.uint8),'VEC4',5121,34962),WEIGHTS_0=put(np.round(w*65535).astype(np.uint16),'VEC4',5123,34962,norm=True))
    if name in UV2:at['TEXCOORD_1']=put(UV2[name].astype(np.float32),'VEC2',5126,34962)
    if name in TAN:at['TANGENT']=put(TAN[name].astype(np.float32),'VEC4',5126,34962)
    if col is not None:at['COLOR_0']=put(np.round(np.clip(col,0,1)*255).astype(np.uint8),'VEC4',5121,34962,norm=True)
    mats.append(dict(name=name));meshes.append(dict(name=name,primitives=[dict(attributes=at,indices=put(t.astype(np.uint32).reshape(-1),'SCALAR',5125,34963),material=len(mats)-1)]));nodes.append(dict(name=name,mesh=len(meshes)-1,skin=0))
nodes.append(dict(name='Master',children=[0]+list(range(len(names),len(nodes)))));o=dict(asset=js['asset'],scene=0,scenes=[dict(nodes=[len(nodes)-1])],nodes=nodes,meshes=meshes,materials=mats,skins=[dict(inverseBindMatrices=ib,joints=list(range(len(names))),skeleton=0)],accessors=ac,bufferViews=views,buffers=[dict(byteLength=len(BB))]);BB+=b'\0'*(-len(BB)%4);JJ=json.dumps(o,separators=(',',':')).encode();JJ+=b' '*(-len(JJ)%4);open(OUT,'wb').write(struct.pack('<III',0x46546C67,2,28+len(JJ)+len(BB))+struct.pack('<II',len(JJ),0x4E4F534A)+JJ+struct.pack('<II',len(BB),0x004E4942)+BB);print('written',len(BB)//1024,'KB; always drawn',sum(len(m[6]) for m in M if m[0] not in('Hair','Brows','Lashes','Mid','Far')),'triangles; close by',sum(len(m[6]) for m in M))
