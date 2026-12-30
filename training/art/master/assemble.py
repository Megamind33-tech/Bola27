# Puts the master footballer together in one file: skeleton, body, head, eyes, lashes, and the thin layers his hair and beard are drawn in.
# python3 assemble.py master.npz headuv.npz <makehuman system assets> <texture folder> out.glb
import sys,json,struct,numpy as np
from PIL import Image
from master import obj
from bake import look
MAN,HUV,SYS,TEX,OUT=sys.argv[1:6];d=np.load(MAN);h=np.load(HUV);V,W,tri,tuv,UV=d['Vall'],d['Wall'],d['tri'],d['tuv'],d['UV'];head=h['head'];NB=d['V'].shape[0];AO=h['ao']
def normals(v,t):
    f=np.cross(v[t[:,1]]-v[t[:,0]],v[t[:,2]]-v[t[:,0]]);n=np.zeros_like(v)
    for k in range(3):np.add.at(n,t[:,k],f)
    return n/(np.linalg.norm(n,axis=1,keepdims=True)+1e-12)
BN=normals(V[:NB],tri)
def weld(t,uv): # one corner for every place and layout point
    k=np.concatenate([t.reshape(-1,1),np.round(uv.reshape(-1,2)*1e6)],1).astype(np.int64);_,i,inv=np.unique(k,axis=0,return_index=True,return_inverse=True);return t.reshape(-1)[i],uv.reshape(-1,2)[i],inv.reshape(-1,3)
def fit(p): # a MakeHuman part on this man
    s=np.ones(3);R=[];w8=[];on=False
    for l in open(p,errors='ignore'):
        t=l.split()
        if not t or t[0][0]=='#':continue
        if t[0] in('x_scale','y_scale','z_scale'):i='xyz'.index(t[0][0]);s[i]=abs(V[int(t[1])][i]-V[int(t[2])][i])/float(t[3])
        elif t[0]=='obj_file':o=t[1]
        elif t[0]=='verts':on=True
        elif t[0]=='delete_verts':on=False
        elif on and t[0].isdigit():
            a=[int(t[0])] if len(t)==1 else [int(x) for x in t[:3]];w=[1.] if len(t)==1 else [float(x) for x in t[3:6]];R.append(sum(b*V[i] for i,b in zip(a,w))+(np.array([float(x) for x in t[6:9]])*s if len(t)>8 else 0));w8.append(sum(b*W[i] for i,b in zip(a,w)))
    _,vt,f,ft,_=obj(p[:p.rindex('/')+1]+o);T=[];U=[]
    for a,b in zip(f,ft):
        for j in range(1,len(a)-1):T.append([a[0],a[j],a[j+1]]);U.append([vt[b[0]],vt[b[j]],vt[b[j+1]]])
    return np.array(R),np.array(w8),np.array(T),np.array(U)
M=[]
def add(name,v,n,uv,w,t,col=None):
    j=np.argsort(-w,1)[:,:4];q=np.take_along_axis(w,j,1);q=q/q.sum(1,keepdims=True);j=np.where(q>0,j,0);M.append((name,v,n,uv,j,q,t,col))
a,u,t=weld(tri[~head],UV[tuv[~head]]);add('Body',V[a],BN[a],u,W[a],t)
a,u,t=weld(tri[head],h['uv']);add('Head',V[a],BN[a],u,W[a],t);HA,HU,HT=a,u,t
names=[str(x) for x in d['names']];rv,rw,rt,ru=fit(SYS+'/eyes/high-poly/high-poly.mhclo');k=~((ru[:,:,0].min(1)>.85)&(ru[:,:,1].max(1)<.15));rt,ru=rt[k],ru[k] # the clear front is drawn by the shader
for S,sg in(('Left',1),('Right',-1)):
    q=rv[rt][:,:,0].mean(1)*sg>0;a,u,t=weld(rt[q],ru[q]);n=normals(rv,rt[q])[a];w=np.zeros((len(a),len(names)));w[:,names.index(S+'Eye')]=1;c=d['head'][names.index(S+'Eye')];e=(rv[a]-c);add(S+'Eyeball',rv[a],n,u,w,t);print(S,'eye centre',c.round(4),'radius %.4f'%np.linalg.norm(e,axis=1).max(),'front',(rv[a][e[:,2].argmax()]-c).round(4))
lv,lw,lt,lu=fit(SYS+'/eyelashes/eyelashes01/eyelashes01.mhclo');a,u,t=weld(lt,lu);add('Lashes',lv[a],normals(lv,lt)[a],u,lw[a],t)
mask=np.asarray(Image.open(TEX+'/head_hair.png').convert('RGB'),np.float32)/255;mv=look(mask,HU*[2048,-2048]+[0,2048]-.5)
def under(name,cut,layers,length): # the dark of the hair near the skin, between the curls
    k=(mv[:,0][HT]>cut).any(1);f=HT[k];i,inv=np.unique(f,return_inverse=True);f=inv.reshape(-1,3);p,n=V[HA[i]],BN[HA[i]];v=[];c=[];T=[]
    for l in range(layers):s=(l+1)/layers;v.append(p+n*(.0004+length*s*mv[i,1])[:,None]);c.append(np.tile([s,0,0,1],(len(i),1)));T.append(f+l*len(i))
    add(name,np.concatenate(v),np.tile(n,(layers,1)),np.tile(HU[i],(layers,1)),np.tile(W[HA[i]],(layers,1)),np.concatenate(T),np.concatenate(c));print(name,layers*len(f),'triangles')
def curls(name,count,longest,seed=4,segs=15):
    """every curl is there: a thin ribbon that winds up from its root. Its line is the point, its run the tangent, its side in the layout; the shader turns it to the eye"""
    rg=np.random.default_rng(seed);t=HT[(mv[:,0][HT]>.02).any(1)];p=V[HA[t]];ar=np.linalg.norm(np.cross(p[:,1]-p[:,0],p[:,2]-p[:,0]),axis=1);j=rg.choice(len(t),count*3,p=ar/ar.sum());b=rg.random((len(j),2));m=b.sum(1)>1;b[m]=1-b[m];b=np.stack([1-b.sum(1),b[:,0],b[:,1]],1);t=t[j]
    mm=look(mask,((HU[t]*b[...,None]).sum(1))*[2048,-2048]+[0,2048]-.5);k=(rg.random(len(j))<mm[:,0])&(mm[:,1]>.03);t,b,mm=t[k][:count],b[k][:count],mm[k][:count];n=len(t)
    P=(V[HA[t]]*b[...,None]).sum(1);R=(BN[HA[t]]*b[...,None]).sum(1);R/=np.linalg.norm(R,axis=1,keepdims=True);w=(W[HA[t]]*b[...,None]).sum(1)
    clump=P/.0045;cell=np.floor(clump);hsh=np.modf(np.abs(np.sin(cell@np.array([[12.98,39.3,27.1],[78.2,11.1,61.7],[37.7,83.2,94.6]]))*43758.5))[0];lean=(hsh-.5)*.75+rg.normal(0,.22,(n,3));D=R+lean*(.35+.65*mm[:,1:2]);D/=np.linalg.norm(D,axis=1,keepdims=True) # neighbours lean together in little tufts
    X=np.cross(D,rg.normal(size=(n,3)));X/=np.linalg.norm(X,axis=1,keepdims=True);Y=np.cross(D,X);le=longest*(.10+.90*mm[:,1])*rg.uniform(.72,1.1,n)*(.86+.28*hsh[:,0]);turns=le/.0052*rg.uniform(.8,1.25,n);rad=np.minimum(rg.uniform(.0009,.0019,n),le*.22);ph=hsh[:,1]*6.28+rg.normal(0,.7,n);s=np.linspace(0,1,segs+1)
    an=ph[:,None]+turns[:,None]*s*6.283;q=rad[:,None]*np.clip(s*3,0,1);L_=P[:,None]+D[:,None]*(le[:,None]*s)[...,None]+X[:,None]*(q*np.cos(an)-q[:,:1])[...,None]+Y[:,None]*(q*np.sin(an))[...,None];Tn=np.gradient(L_,axis=1);Tn/=np.linalg.norm(Tn,axis=2,keepdims=True)+1e-12
    v=np.repeat(L_,2,1).reshape(-1,3);nn=np.repeat(R,2*(segs+1),0);tg=np.repeat(Tn,2,1).reshape(-1,3);side=np.tile([0.,1.],n*(segs+1));up=np.tile(np.repeat(s,2),n);shade=np.repeat(rg.random(n),2*(segs+1));tl=np.repeat(mm[:,1],2*(segs+1));o=(np.arange(n)[:,None]*2*(segs+1)+np.arange(segs)*2)[...,None];f=(o+np.array([0,1,2,1,3,2])).reshape(-1,3)
    M.append((name,v,nn,np.stack([side,up],1),*(lambda j_,q_:(np.repeat(j_,2*(segs+1),0),np.repeat(q_,2*(segs+1),0)))(*(lambda j_:(j_,(lambda z:z/z.sum(1,keepdims=True))(np.take_along_axis(w,j_,1))))(np.argsort(-w,1)[:,:4])),f,np.stack([up,shade,tl,tl*0+1],1)));TAN[name]=np.concatenate([tg,np.ones((len(tg),1))],1);print(name,n,'curls',len(f),'triangles')
TAN={}
def crop(name,scale,most): # the hair itself: the shape of real hair, cut short, wearing its own photograph
    t=HT[(mv[:,1][HT]>.02).any(1)];p=V[HA[t]];n=BN[HA[t]];u=HU[t];w=W[HA[t]]
    for _ in range(2): # finer
        def cut(x):a,b,c=x[:,0],x[:,1],x[:,2];ab,bc,ca=(a+b)/2,(b+c)/2,(c+a)/2;return np.concatenate([np.stack(q,1) for q in((a,ab,ca),(ab,b,bc),(ca,bc,c),(ab,bc,ca))])
        p,n,u,w=map(cut,(p,n,u,w))
    k=np.round(np.concatenate([p.reshape(-1,3)*1e6,u.reshape(-1,2)*1e6],1)).astype(np.int64);_,i,inv=np.unique(k,axis=0,return_index=True,return_inverse=True);p,n,u,w=p.reshape(-1,3)[i],n.reshape(-1,3)[i],u.reshape(-1,2)[i],w.reshape(-1,W.shape[1])[i];f=inv.reshape(-1,3);n/=np.linalg.norm(n,axis=1,keepdims=True)
    H=look(mask,u*[2048,-2048]+[0,2048]-.5)[:,1];h_=most*np.clip((H-.35)/.65,0,1)**.8;keep=(h_[f]>.0008).any(1);f=f[keep];v=p+n*(h_-.0006)[:,None]
    q=np.unique(np.round(p*1e6).astype(np.int64),axis=0,return_inverse=True)[1].ravel();nn=normals(np.stack([np.bincount(q,v[:,a])/np.maximum(np.bincount(q),1) for a in range(3)],1),q[f])[q];e=np.unique(f);re=np.zeros(len(p),int);re[e]=np.arange(len(e));s_=np.clip(h_[e]/.004,0,1);add(name,v[e],nn[e],u[e],w[e],re[f],np.stack([s_,s_,s_,s_*0+1],1));print(name,len(f),'triangles, %.0f mm high'%(h_.max()*1000))
    return v,nn,u,w,f,h_
CROP=crop('HairCrop',1,.0032)
def flyaway(count,seed=5,segs=7): # single real curls standing off it, so its edge is hair and not a line
    v,n,u,w,f,h_=CROP;rg=np.random.default_rng(seed);ph=np.asarray(Image.open(TEX+'/head_color.png').convert('L'),np.float32)[...,None]/255;p=v[f];ar=np.linalg.norm(np.cross(p[:,1]-p[:,0],p[:,2]-p[:,0]),axis=1)*np.clip(h_[f].mean(1)/.002,.06,1);j=rg.choice(len(f),count,p=ar/ar.sum());b=rg.random((count,2));m=b.sum(1)>1;b[m]=1-b[m];b=np.stack([1-b.sum(1),b[:,0],b[:,1]],1);t=f[j];g=lambda x:(x[t]*b.reshape(count,3,*[1]*(x.ndim-1))).sum(1)
    P,R,U,w_,hh=g(v),g(n),g(u),g(w),g(h_);R/=np.linalg.norm(R,axis=1,keepdims=True);lum=look(ph,U*[2048,-2048]+[0,2048]-.5)[:,0];le=np.clip(hh/.0032,.16,1)*rg.uniform(.0032,.0058,count);D=R+rg.normal(0,.42,(count,3));D/=np.linalg.norm(D,axis=1,keepdims=True);X=np.cross(D,rg.normal(size=(count,3)));X/=np.linalg.norm(X,axis=1,keepdims=True);Y=np.cross(D,X);s=np.linspace(0,1,segs+1);an=rg.uniform(0,6.28,count)[:,None]+(le/.0036*rg.uniform(.8,1.4,count))[:,None]*s*6.283;q=np.minimum(rg.uniform(.0007,.0016,count),le*.3)[:,None]
    L_=(P-R*.0004)[:,None]+D[:,None]*(le[:,None]*s)[...,None]+X[:,None]*(q*np.cos(an))[...,None]+Y[:,None]*(q*np.sin(an))[...,None];Tn=np.gradient(L_,axis=1);Tn/=np.linalg.norm(Tn,axis=2,keepdims=True);z=2*(segs+1);o=(np.arange(count)[:,None]*z+np.arange(segs)*2)[...,None];F_=(o+np.array([0,1,2,1,3,2])).reshape(-1,3);ji=np.argsort(-w_,1)[:,:4];jw=np.take_along_axis(w_,ji,1);jw/=jw.sum(1,keepdims=True)
    M.append(('Hair',np.repeat(L_,2,1).reshape(-1,3),np.repeat(R,z,0),np.stack([np.tile([0.,1.],count*(segs+1)),np.tile(np.repeat(s,2),count)],1),np.repeat(ji,z,0),np.repeat(jw,z,0),F_,np.stack([np.tile(np.repeat(s,2),count),np.repeat(rg.random(count)*.8+.1,z),np.ones(count*z),np.ones(count*z)],1)));TAN['Hair']=np.concatenate([np.repeat(Tn,2,1).reshape(-1,3),np.ones((count*z,1))],1);print('Hair',count,'curls')
flyaway(15000)
def lashes_of_brow(count,seed=9,segs=3): # the eyebrows and the light moustache: single hairs, standing where the photograph shows them
    rg=np.random.default_rng(seed);t=HT[(V[HA[HT]][...,2]>.08).all(1)&(mv[:,2][HT]>=0).all(1)];p=V[HA[t]];ar=np.linalg.norm(np.cross(p[:,1]-p[:,0],p[:,2]-p[:,0]),axis=1);j=rg.choice(len(t),count*60,p=ar/ar.sum());b=rg.random((len(j),2));m=b.sum(1)>1;b[m]=1-b[m];b=np.stack([1-b.sum(1),b[:,0],b[:,1]],1);t=t[j]
    mm=look(mask,((HU[t]*b[...,None]).sum(1))*[2048,-2048]+[0,2048]-.5)[:,2];k=rg.random(len(j))<mm;t,b,mm=t[k][:count],b[k][:count],mm[k][:count];n=len(t);P=(V[HA[t]]*b[...,None]).sum(1);R=(BN[HA[t]]*b[...,None]).sum(1);R/=np.linalg.norm(R,axis=1,keepdims=True);w=(W[HA[t]]*b[...,None]).sum(1);sx=np.sign(P[:,0]);ax=abs(P[:,0]);brow=P[:,1]>1.67
    g=np.where(brow[:,None],np.stack([sx*np.interp(ax,[.010,.018,.030,.05],[.25,.75,1,1]),np.interp(ax,[.010,.018,.030,.05],[.95,.6,.15,-.35]),0*sx],1),np.stack([sx*np.interp(ax,[0,.02,.03],[.2,.6,.5]),0*sx-1,0*sx],1))+rg.normal(0,.16,(n,3));g-=R*(g*R).sum(1,keepdims=True);g/=np.linalg.norm(g,axis=1,keepdims=True);le=np.where(brow,rg.uniform(.0045,.0085,n),rg.uniform(.0015,.0032,n))*(.6+.4*mm);s=np.linspace(0,1,segs+1)
    L_=P[:,None]+g[:,None]*(le[:,None]*s)[...,None]+R[:,None]*(.0002+le[:,None]*.30*(s-s*s*.75))[...,None];Tn=np.gradient(L_,axis=1);Tn/=np.linalg.norm(Tn,axis=2,keepdims=True);q=2*(segs+1);o=(np.arange(n)[:,None]*q+np.arange(segs)*2)[...,None];f=(o+np.array([0,1,2,1,3,2])).reshape(-1,3);ji=np.argsort(-w,1)[:,:4];jw=np.take_along_axis(w,ji,1);jw/=jw.sum(1,keepdims=True)
    M.append(('Brows',np.repeat(L_,2,1).reshape(-1,3),np.repeat(R,q,0),np.stack([np.tile([0.,1.],n*(segs+1)),np.tile(np.repeat(s,2),n)],1),np.repeat(ji,q,0),np.repeat(jw,q,0),f,np.stack([np.tile(np.repeat(s,2),n),np.repeat(rg.random(n),q),np.ones(n*q),np.ones(n*q)],1)));TAN['Brows']=np.concatenate([np.repeat(Tn,2,1).reshape(-1,3),np.ones((n*q,1))],1);print('Brows',n,'hairs',int(brow.sum()),'in the brows')
lashes_of_brow(1500)
# --- glTF
B=b'';views=[];acc=[]
def put(x,ty,ct,tg=None,mm=False,norm=False):
    global B
    x=np.ascontiguousarray(x);B+=b'\0'*(-len(B)%4);views.append(dict(buffer=0,byteOffset=len(B),byteLength=x.nbytes,**({'target':tg} if tg else {})));B+=x.tobytes();acc.append(dict(bufferView=len(views)-1,componentType=ct,count=len(x),type=ty,**(dict(normalized=True) if norm else {}),**(dict(min=x.min(0).tolist(),max=x.max(0).tolist()) if mm else {})));return len(acc)-1
par,A,H=d['parent'],d['axes'],d['head'];nodes=[];G=[np.block([[A[i],H[i][:,None]],[np.zeros((1,3)),np.ones((1,1))]]) for i in range(len(names))]
from scipy.spatial.transform import Rotation as Ro
for i,b in enumerate(names):
    m=np.linalg.inv(G[par[i]])@G[i] if par[i]>=0 else G[i];c=[k for k in range(len(names)) if par[k]==i];nodes.append(dict(name=b,translation=m[:3,3].tolist(),rotation=Ro.from_matrix(m[:3,:3]).as_quat().tolist(),**({'children':c} if c else {})))
ib=put(np.array([np.linalg.inv(g).T for g in G],np.float32).reshape(-1,16),'MAT4',5126);mats=[];meshes=[]
for name,v,n,uv,j,q,t,col in M:
    at=dict(POSITION=put(v.astype(np.float32),'VEC3',5126,34962,True),NORMAL=put(n.astype(np.float32),'VEC3',5126,34962),TEXCOORD_0=put((uv*[1,-1]+[0,1]).astype(np.float32),'VEC2',5126,34962),JOINTS_0=put(j.astype(np.uint8),'VEC4',5121,34962),WEIGHTS_0=put(np.round(q*65535).astype(np.uint16),'VEC4',5123,34962,norm=True))
    if name in TAN:at['TANGENT']=put(TAN[name].astype(np.float32),'VEC4',5126,34962)
    if col is not None:at['COLOR_0']=put(np.round(np.clip(col,0,1)*255).astype(np.uint8),'VEC4',5121,34962,norm=True)
    mats.append(dict(name=name));meshes.append(dict(name=name,primitives=[dict(attributes=at,indices=put(t.astype(np.uint32).reshape(-1),'SCALAR',5125,34963),material=len(mats)-1)]));nodes.append(dict(name=name,mesh=len(meshes)-1,skin=0))
nodes.append(dict(name='Master',children=[0]+list(range(len(names),len(nodes)))));js=dict(asset=dict(version='2.0',copyright='Body: MakeHuman, CC0. Face and hands partly after HSRD-100, Digital Reality Lab, CC BY 4.0, and Infinite, Lee Perry-Smith, CC BY 3.0'),scene=0,scenes=[dict(nodes=[len(nodes)-1])],nodes=nodes,meshes=meshes,materials=mats,skins=[dict(inverseBindMatrices=ib,joints=list(range(len(names))),skeleton=0)],accessors=acc,bufferViews=views,buffers=[dict(byteLength=len(B))])
B+=b'\0'*(-len(B)%4);J=json.dumps(js,separators=(',',':')).encode();J+=b' '*(-len(J)%4);open(OUT,'wb').write(struct.pack('<III',0x46546C67,2,28+len(J)+len(B))+struct.pack('<II',len(J),0x4E4F534A)+J+struct.pack('<II',len(B),0x004E4942)+B);print('written',len(B)//1024,'KB',sum(len(m[6]) for m in M),'triangles')
