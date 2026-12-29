# Writes player.glb: skin, kit with cloth motion as morph targets, hair shells, eyes, and the clips.
from garment import *
from mathutils.bvhtree import BVHTree
V[:13380]+=np.load('out/headmove.npy')[:13380]
d=np.load('out/clips.npz');rng=np.random.default_rng(2)
def tri(fs):return np.array([t for f in fs for t in([f[0],f[k],f[k+1]] for k in range(1,len(f)-1))],int)
def normals(p,t):
    n=np.zeros_like(p);c=np.cross(p[t[:,1]]-p[t[:,0]],p[t[:,2]]-p[t[:,0]])
    for k in range(3):np.add.at(n,t[:,k],c)
    return n/np.maximum(np.linalg.norm(n,axis=1,keepdims=True),1e-9)
def outward(p,t): # make winding face out (checked against limb or torso axis)
    return t
parts=[]
def add(name,p,fs,uvf,w,morph=None,extra=None,nrm=None):
    # uvf: per-face-corner uv
    t=tri(fs);corner=np.array([c for f in uvf for c in([f[0],f[k],f[k+1]] for k in range(1,len(f)-1))],float).reshape(-1,2);idx=t.reshape(-1)
    n=normals(p,t) if nrm is None else nrm;key=np.c_[idx,np.round(corner*16384)].astype(np.int64);u,first,inv=np.unique(key,axis=0,return_index=True,return_inverse=True);inv=inv.reshape(-1);src=idx[first]
    parts.append(dict(name=name,p=p[src],n=n[src],uv=corner[first],w=w[src],t=inv.reshape(-1,3),src=src,morph=None if morph is None else [(a[src],b[src]) for a,b in morph],col=None if extra is None else extra[src]))
OCC=[] # occluders in rest pose for baked ambient occlusion
B=[(f,ft) for f,ft,h in zip(BF,BFT,BG) if h=='body']
def flipfix(p,fs): # consistent outward winding: volume sign
    t=tri(fs);v=np.einsum('ij,ij->',p[t[:,0]]-p.mean(0),np.cross(p[t[:,1]]-p.mean(0),p[t[:,2]]-p.mean(0)));return [list(f)[::-1] for f in fs] if v<0 else [list(f) for f in fs]
n_out=lambda p,fs:normals(p,tri(fs))
# ---- kit with morphs
def garment(kind,K):
    a,b=(np.load(f'out/cloth_{kind}_{c}.npz',allow_pickle=True) for c in('run','kick'));w=a['w'];fs=flipfix(a['p'],[list(map(int,f)) for f in a['f']]);R=np.concatenate([a['rest'],b['rest']]).astype(float)
    lim=.075;D=R-a['p'];m=np.linalg.norm(D,axis=2,keepdims=True);D*=np.minimum(1,lim/np.maximum(m,1e-6));nb=[[] for _ in range(len(w))]
    for f in fs:
        for i in range(len(f)):nb[f[i]].append(f[i-1]);nb[f[i-1]].append(f[i])
    em={}
    for f in fs:
        for i in range(len(f)):e=(min(f[i],f[i-1]),max(f[i],f[i-1]));em[e]=em.get(e,0)+1
    rim=[[] for _ in range(len(w))]
    for (x,y),c in em.items():
        if c==1:rim[x].append(y);rim[y].append(x)
    pad=max(map(len,nb));NB=np.array([x+[i]*(pad-len(x)) for i,x in enumerate(nb)]);ri=np.array([i for i,x in enumerate(rim) if len(x)==2]);RB=np.array([rim[i] for i in ri]);low=a['p'][ri,1]<np.median(a['p'][ri,1]) if kind=='shirt' else np.ones(len(ri),bool)
    for it in range(4): # calm the cloth: hems hang even, no tatters
        for _ in range(4):D[:,ri]=.4*D[:,ri]+.3*(D[:,RB[:,0]]+D[:,RB[:,1]])
        D=.5*D+.5*D[:,NB].mean(2)
    mid=D.mean(0);X=(D-mid).reshape(len(D),-1);U_,s,Vt=np.linalg.svd(X,full_matrices=False);print(kind,'comps',K,'keeps',(s[:K]**2).sum()/(s**2).sum(),'max err mm',1000*np.linalg.norm((X-(U_[:,:K]*s[:K])@Vt[:K]).reshape(len(D),-1,3),axis=2).max())
    base=a['p']+mid
    if kind=='shirt':
        for sd in('.L','.R'): # sleeves hang close to the arm
            k=w[:,[IX['uparm'+sd],IX['loarm'+sd]]].sum(1);o=j('uparm'+sd);ax=j('loarm'+sd)-o;ax=ax/np.linalg.norm(ax);r=(base-o)-((base-o)@ax)[:,None]*ax;base=base-r*(np.clip((k-.15)/.7,0,1)**1.5*.22)[:,None]
        t=np.clip((CR+.26-base[:,1])/.185,0,1);base[:,1]-=.045*t*t*(w[:,[IX[x+s] for x in('uparm','loarm','hand') for s in('.L','.R')]].sum(1)<.3)
        base=base+n_out(base,fs)*(np.clip((CR+.20-base[:,1])/.12,0,1)*.012)[:,None]
    t=tri(fs);n0=normals(base,t);mo=[];Wt=[]
    for k in range(K):
        c=Vt[k].reshape(-1,3);sc=np.abs(U_[:,k]*s[k]).max();mo.append((c*sc,normals(base+c*sc*.5,t)*1.-n0));mo[-1]=(mo[-1][0],mo[-1][1]*2);Wt.append(U_[:,k]*s[k]/sc)
    Wt=np.array(Wt).T;nr=len(a['rest']);return base,fs,w,mo,(Wt[:nr],Wt[nr:]),n0
def uv_torso(p,fs,w,kind):
    out=[];c=np.array([0,0,j('spine')[2]+.015]);top,bot=p[:,1].max(),p[:,1].min();arm=w[:,[IX[x+s] for x in('uparm','loarm') for s in('.L','.R')]].sum(1)
    for f in fs:
        q=p[f];o=[];m=q.mean(0)
        if kind=='shirt' and arm[f].mean()>.62:
            s='.L' if m[0]>0 else '.R';a,b=j('uparm'+s),j('loarm'+s);ax=(b-a)/np.linalg.norm(b-a);e1=np.array([0,0,1.]);e1-=ax*(e1@ax);e1/=np.linalg.norm(e1);e2=np.cross(ax,e1);mt=np.arctan2((m-a)@e2,(m-a)@e1)
            for x in q:
                th=np.arctan2((x-a)@e2,(x-a)@e1);th=mt+(th-mt+np.pi)%(2*np.pi)-np.pi;L=np.linalg.norm(b-a)*.74;o.append(((.25 if s=='.L' else .75)+th/(2*np.pi)*.49,.765+np.clip((x-a)@ax/L,0,1)*.235))
        else:
            front=m[2]>c[2]
            if kind=='shorts':
                k=np.abs(p[:,0]).max();out.append([((.25 if front else .75)+np.clip(x[0]/k*(1 if front else -1),-1,1)*.245,(top-x[1])/(top-bot)) for x in q]);continue
            for x in q:
                th=np.arctan2(x[0],(x[2]-c[2])*(1 if front else -1));th=np.clip(th,-1.56,1.56);u=(.25 if front else .75)+(th if front else -th)*(-1)**(0)/np.pi*.5*(1)
                hb=.75 if kind=='shirt' else 1.;o.append((u,(top-x[1])/(top-bot)*hb))
        out.append(o)
    return out
BVH=None
shirt=garment('shirt',14);shorts=garment('shorts',10)
for nm,g in(('Shirt',shirt),('Shorts',shorts)):
    p,fs,w,mo,wt,n0=g
    if nm=='Shorts':fs=[f for f in fs if p[f][:,1].min()<CR+.15];p=p.copy();c=np.array([0,0,j('hips')[2]]);p[:,[0,2]]=c[[0,2]]+(p[:,[0,2]]-c[[0,2]])*(1-.10*np.clip((p[:,1]-CR-.03)/.10,0,1))[:,None]
    add(nm,p,fs,uv_torso(p,fs,w,nm.lower()),w,mo,nrm=n0);parts[-1]['wt']=wt;OCC.append((p,tri(fs)))
# ---- socks and boots
for kind in('sock','boot'):
    if kind=='boot': # photographed shoe with laces, sole pressed down to stud height
        sv,svt,sf,sft=fit('mh/sys/clothes/shoes06/shoes06.mhclo',V/.1);sv=sv*.1;keepb=[i for i,(f,t) in enumerate(zip(sf,sft)) if not(svt[t][:,0].min()>.74 and svt[t][:,1].max()<.2)];us=np.unique(np.concatenate([sf[i] for i in keepb]));rm={int(a):i for i,a in enumerate(us)}
        shoe=(sv[us],[[rm[a] for a in sf[i]] for i in keepb],[[(svt[a][0],1-svt[a][1]) for a in sft[i]] for i in keepb]);lo=shoe[0][:,1].min();shoe[0][:,1]=np.where(shoe[0][:,1]<.045,.012+(shoe[0][:,1]-lo)*(.045-.012)/(.045-lo),shoe[0][:,1]);print('shoe low',lo)
    p,fs,_=make(kind);p=p.copy();w=weights(p,3)
    for s in(1,-1): pass
    L=[f for f in fs if p[f].mean(0)[0]>0];Rr=[f for f in fs if p[f].mean(0)[0]<=0];fs=flipfix(p,L)+flipfix(p,Rr);uv=[];y0,y1=p[:,1].max(),p[:,1].min()
    for f in fs:
        q=p[f];s='.L' if q.mean(0)[0]>0 else '.R';a=j('shin'+s)
        if kind=='sock':
            c=a+(j('foot'+s)-a)*np.clip((a[1]-q.mean(0)[1])/(a[1]-j('foot'+s)[1]),0,1);t0=np.arctan2(*(q.mean(0)-c)[[0,2]]);uv.append([((lambda t:.5+(t0+(t-t0+np.pi)%(2*np.pi)-np.pi)/(2*np.pi))(np.arctan2(*(x-c)[[0,2]])),(y0-x[1])/(y0-.05)) for x in q])
        else:
            z=p[p[:,0]>0][:,2];lat=(q.mean(0)[0]-j('foot'+s)[0])*(1 if s=='.L' else -1)>0;uv.append([((0 if lat else .5)+.5*np.clip((x[2]-z.min())/np.ptp(z),.004,.996),(y0-x[1])/(y0-y1)) for x in q])
    if kind=='boot': # studs
        nv=len(p);add_p=[];add_f=[];add_w=[]
        for s in('.L','.R'):
            k=(p[:,0]>0)==(s=='.L');z0,z1=p[k][:,2].min(),p[k][:,2].max();
            for zt,off in((.12,.018),(.12,-.018),(.56,.030),(.56,-.028),(.70,.034),(.70,-.030),(.70,.002),(.84,.022),(.84,-.018)):
                z=z0+zt*(z1-z0);b=p[k&(np.abs(p[:,2]-z)<.012)&(p[:,1]<.03)];cx=(b[:,0].mean() if len(b) else j('foot'+s)[0])+off;o=nv+len(add_p)
                for yy,rr in((.013,.0062),(-.0005,.0042)):
                    for q in range(6):add_p.append([cx+rr*np.cos(q*np.pi/3),yy,z+rr*np.sin(q*np.pi/3)])
                for q in range(6):add_f.append([o+q,o+(q+1)%6,o+6+(q+1)%6,o+6+q])
                add_f.append([o+6+q for q in range(6)][:4]);add_f.append([o+6,o+9,o+10,o+11])
        p=shoe[0];add_f=[[a-nv+len(p) for a in f] for f in add_f];w=np.r_[weights(p,4),weights(np.array(add_p),3)];p=np.r_[p,np.array(add_p)];fs=shoe[1]+add_f;uv=shoe[2]+[[(.62,.14)]*4]*len(add_f)
    add(kind.capitalize(),p,fs,uv,w);OCC.append((p,tri(fs)))
# ---- skin: hidden faces go
arm=A[:,[IX[x+s] for x in('uparm','loarm','hand') for s in('.L','.R')]].sum(1);leg=A[:,[IX[x+s] for x in('thigh','shin','foot','toe') for s in('.L','.R')]].sum(1)
keep=[]
sl={s:(j('uparm'+s),(j('loarm'+s)-j('uparm'+s))) for s in('.L','.R')}
for f,ft in B:
    c=V[f].mean(0);s='.L' if c[0]>0 else '.R';a,b=sl[s];along=(c-a)@b/(b@b);ok=False
    if c[1]>j('neck')[1]-.035 and abs(c[0])<.13:ok=True
    elif A[f][:,[IX[x+s] for x in('uparm','loarm','hand')]].sum(1).mean()>.6 and along>.42:ok=True
    elif j('shin.L')[1]-.09<c[1]<j('shin.L')[1]+.24 and abs(c[0])<.4 and leg[f].mean()>.6:ok=True
    if ok:keep.append((f,ft))
used=np.unique(np.concatenate([f for f,_ in keep]));mp={int(a):i for i,a in enumerate(used)};full=normals(V,tri([f for f,_ in B]))
bt=BT.copy();bt[:,1]=1-bt[:,1];add('Skin',V[used],[[mp[i] for i in f] for f,_ in keep],[bt[ft] for _,ft in keep],A[used],nrm=full[used]);OCC.append((V[:13380],tri([f for f,_ in B])))
# ---- eyes, brows, lashes
RW=V/.1
def fitted(nm,path,bone='head'):
    v,vt,f,ft=fit(D+path,RW);v=v*.1;t=vt.copy();t[:,1]=1-t[:,1];w=np.zeros((len(v),len(BN)));w[:,IX[bone]]=1
    if nm=='Brow':v=v+normals(v,tri(f))*0+np.array([0,0,.0012])
    add(nm,v,f,[t[q] for q in ft],w)
from human import D
fitted('Eye','sys/eyes/low-poly/low-poly.mhclo');fitted('Brow','sys/eyebrows/eyebrow001/eyebrow001.mhclo');fitted('Lash','sys/eyelashes/eyelashes01/eyelashes01.mhclo')
for nm,h in(('CutA','short01'),('CutB','short02'),('CutC','short04'),('CutD','afro01')):fitted(nm,f'sys/hair/{h}/{h}.mhclo')
# ---- hair: fade cut as shells grown from the scalp
eye=(JT['eye.L____head']+JT['eye.R____head'])/2;hb=j('head');top=V[:13380,1].max();zf=eye[2]+.01;ze=hb[2]+.0
def line(z):return np.interp(z,[ze-.10,ze-.055,ze-.005,ze+.022,zf-.025,zf+.02],eye[1]+np.array([-.052,-.045,.012,.040,.064,.072]))
hv=[(f,ft) for f,ft in B if V[f].mean(0)[1]>line(V[f].mean(0)[2])-.012 and A[f][:,IX['head']].mean()>.7];u2=np.unique(np.concatenate([f for f,_ in hv]));q={int(a):i for i,a in enumerate(u2)}
ears=np.array(sorted(set(v for b in('.L','.R') for v in range(13380) if abs(V[v,0])>.078 and abs(V[v,1]-eye[1])<.05 and V[v,2]<ze+.04)))
bm=bmesh.new();vs=[bm.verts.new(V[i]) for i in u2]
for f,_ in hv:bm.faces.new([vs[q[i]] for i in f])
bmesh.ops.subdivide_edges(bm,edges=bm.edges[:],cuts=1,use_grid_fill=True);bm.verts.index_update();hp=np.array([v.co[:] for v in bm.verts]);hf=[[v.index for v in f.verts] for f in bm.faces];bm.free()
hn=full[:13380][kb.query(hp,k=4)[1]].mean(1);hn/=np.linalg.norm(hn,axis=1,keepdims=True);edge=np.clip((hp[:,1]-line(hp[:,2])+.004*np.sin(hp[:,0]*310)+.003*np.sin(hp[:,2]*420+1))/.040,0,1);up=np.clip((hp[:,1]-(eye[1]+.045))/.055,0,1);ln=edge**1.5*(.0016+.0075*up**1.2)*np.where(hp[:,2]>zf-.03,.85,1)
N=14;P=[];Fc=[];C=[]
for s in range(N):
    k=(s+.35)/N;P.append(hp+hn*(ln*k)[:,None]+np.array([0,0,0]));Fc+=[[i+s*len(hp) for i in f] for f in hf];C.append(np.c_[np.ones(len(hp))*k,edge,up,np.ones(len(hp))])
P=np.concatenate(P);C=np.concatenate(C);w=np.zeros((len(P),len(BN)));w[:,IX['head']]=1;root=np.tile(hp,(N,1));Fc=flipfix(P,Fc);add('Hair',P,Fc,[[(root[i,0]*4+.5,root[i,1]*4%1*0+root[i,2]*4+.5) for i in f] for f in Fc],w,extra=C,nrm=np.tile(hn,(N,1)))
parts[-1]['uv2']=np.c_[root[parts[-1]['src'],1],np.zeros(len(parts[-1]['src']))]
# ---- one low-detail body for shadows
g=np.clip((V[:13380,1]-.45)/.05,0,1)*np.clip((j('neck')[1]-V[:13380,1])/.03,0,1)*(1-A[:13380][:,[IX['loarm.L'],IX['loarm.R'],IX['hand.L'],IX['hand.R']]].sum(1));me=bpy.data.meshes.new('s');me.from_pydata(V[:13380]+full[:13380]*(g*.022+.003)[:,None],[],[f for f,_ in B]);ob=bpy.data.objects.new('s',me);bpy.context.scene.collection.objects.link(ob);mo=ob.modifiers.new('d','DECIMATE');mo.ratio=.07;e=ob.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh();sp=np.array([v.co[:] for v in e.vertices]);sf=[list(f.vertices) for f in e.polygons];add('Shade',sp,sf,[[(0,0)]*len(f) for f in sf],weights(sp,2))
# ---- winding check, ambient occlusion
op=np.concatenate([p for p,_ in OCC]);o=0;ot=[]
for p,t in OCC:ot.append(t+o);o+=len(p)
tree=BVHTree.FromPolygons([tuple(x) for x in op],[tuple(map(int,t)) for t in np.concatenate(ot)]);dirs=rng.normal(size=(40,3));dirs/=np.linalg.norm(dirs,axis=1,keepdims=True)
for q in parts:
    if q['name'] in('Hair',):continue
    fn=np.cross(q['p'][q['t'][:,1]]-q['p'][q['t'][:,0]],q['p'][q['t'][:,2]]-q['p'][q['t'][:,0]]);s=(fn*q['n'][q['t'][:,0]]).sum(1)
    if (s<0).mean()>.5:q['t']=q['t'][:,::-1]
    ao=np.ones(len(q['p']))
    if q['name'] in('Skin','Shirt','Shorts','Sock','Boot'):
        for i in range(len(ao)):
            n=q['n'][i];h=0;ws=0
            for r in dirs:
                c=r@n;r=r if c>0 else -r;c=abs(c);ws+=c
                if tree.ray_cast(Vector(q['p'][i]+n*.007),Vector(r),.35)[0] is not None:h+=c
            ao[i]=1-h/ws
    g=np.zeros(len(ao))
    if q['name']=='Skin':x=q['p'];g=np.clip((x[:,1]-line(x[:,2])+.012)/.034,0,1)*(x[:,1]>j('head')[1])*(np.abs(x[:,0])<.074+.02*(x[:,1]>eye[1]+.03))
    q['col']=np.c_[ao,g,np.zeros(len(ao)),np.ones(len(ao))]
# ---- one joined body for distant players: about 2,800 triangles, kind of part in COLOR.g
fp=[];fu=[];fw=[];fc=[];ft=[];fn=[];off=0
for q in [x for x in parts if x['name'] in('Skin','Shirt','Shorts','Sock','Boot')]:
    kind={'Skin':0,'Shirt':1,'Shorts':2,'Sock':3,'Boot':4}[q['name']];goal={'Skin':1000,'Shirt':850,'Shorts':380,'Sock':280,'Boot':300}[q['name']]
    key,inv=np.unique(np.c_[np.round(q['p']*1e5),np.round(q['uv']*(4096 if kind==1 else 0))].astype(np.int64),axis=0,return_inverse=True);inv=inv.reshape(-1);first=np.zeros(len(key),int);first[inv]=np.arange(len(inv))
    t=inv[q['t']];t=t[(t[:,0]!=t[:,1])&(t[:,1]!=t[:,2])&(t[:,0]!=t[:,2])];me=bpy.data.meshes.new('f');me.from_pydata(q['p'][first],[],t.tolist());ob=bpy.data.objects.new('f',me);bpy.context.scene.collection.objects.link(ob);mo=ob.modifiers.new('d','DECIMATE');mo.ratio=min(1,goal/len(t));e=ob.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh()
    p=np.array([v.co[:] for v in e.vertices]);T=tri([list(f.vertices) for f in e.polygons]);n=normals(p,T)
    near=[]
    from scipy.spatial import cKDTree as KD
    cen=np.zeros_like(p);cnt=np.zeros(len(p))
    for k in range(3):np.add.at(cen,T[:,k],p[T].mean(1));np.add.at(cnt,T[:,k],1)
    probe=p+(cen/np.maximum(cnt,1)[:,None]-p)*.08;src=KD(q['p']).query(probe)[1]
    fp.append(p);fu.append(q['uv'][src]);fw.append(q['w'][src]);g=np.full(len(p),kind/8);g[(kind==0)&(q['col'][src,1]>.45)]=5/8;fc.append(np.c_[q['col'][src,0],g,np.zeros(len(p)),np.ones(len(p))]);fn.append(n if (n*q['n'][src]).sum()>0 else -n);ft.append(T+off);off+=len(p)
parts.append(dict(name='Far',p=np.concatenate(fp),n=np.concatenate(fn),uv=np.concatenate(fu),w=np.concatenate(fw),t=np.concatenate(ft),morph=None,col=np.concatenate(fc)))
# ---- glTF
buf=bytearray();views=[];acc=[]
def ac(a,ct,ty,tgt=None,mm=False):
    a=np.ascontiguousarray(a);
    while len(buf)%4:buf.append(0)
    v=dict(buffer=0,byteOffset=len(buf),byteLength=a.nbytes);
    if tgt:v['target']=tgt
    views.append(v);buf.extend(a.tobytes());x=dict(bufferView=len(views)-1,componentType=ct,count=len(a),type=ty)
    if mm:x['min']=np.atleast_1d(a.min(0)).tolist();x['max']=np.atleast_1d(a.max(0)).tolist()
    acc.append(x);return len(acc)-1
f4=lambda a:np.asarray(a,'<f4')
nodes=[];meshes=[];mats=[]
for i,n in enumerate(BN):nodes.append(dict(name=n.replace('.','_'),translation=(H[i]-(H[PI[i]] if PI[i]>=0 else 0)).tolist(),children=[k for k in range(len(BN)) if PI[k]==i]))
for n in nodes:
    if not n['children']:del n['children']
ib=np.tile(np.eye(4),(len(BN),1,1));ib[:,:3,3]=-H;skin_=dict(joints=list(range(len(BN))),inverseBindMatrices=ac(f4(ib.transpose(0,2,1).reshape(-1,16)),5126,'MAT4'),skeleton=0)
for q in parts:
    o=np.argsort(-q['w'],1)[:,:4];ww=np.take_along_axis(q['w'],o,1);ww/=ww.sum(1,keepdims=True);o[ww==0]=0
    a=dict(POSITION=ac(f4(q['p']),5126,'VEC3',34962,True),NORMAL=ac(f4(q['n']/np.linalg.norm(q['n'],axis=1,keepdims=True)),5126,'VEC3',34962),TEXCOORD_0=ac(f4(q['uv']),5126,'VEC2',34962),JOINTS_0=ac(o.astype('u1'),5121,'VEC4',34962),WEIGHTS_0=ac(f4(ww),5126,'VEC4',34962),COLOR_0=ac(f4(q['col']),5126,'VEC4',34962))
    if 'uv2' in q:a['TEXCOORD_1']=ac(f4(q['uv2']),5126,'VEC2',34962)
    pr=dict(attributes=a,indices=ac(q['t'].reshape(-1).astype('<u4'),5125,'SCALAR',34963),material=len(mats));mats.append(dict(name=q['name'],doubleSided=q['name'] in('Shirt','Shorts')));me=dict(name=q['name'],primitives=[pr])
    if q['morph']:pr['targets']=[dict(POSITION=ac(f4(x),5126,'VEC3',34962,True),NORMAL=ac(f4(y),5126,'VEC3',34962)) for x,y in q['morph']];me['weights']=[0.]*len(q['morph'])
    q['node']=len(nodes);nodes.append(dict(name=q['name'],mesh=len(meshes),skin=0));meshes.append(me);print(q['name'],'verts',len(q['p']),'tris',len(q['t']))
def anim(name,S,r,wt,fps=60):
    t=ac(f4(np.arange(len(S))/fps),5126,'SCALAR',None,True);sm=[];ch=[]
    def tr(node,path,a,ty):sm.append(dict(input=t,output=ac(f4(a),5126,ty),interpolation='LINEAR'));ch.append(dict(sampler=len(sm)-1,target=dict(node=node,path=path)))
    for i in range(len(BN)):
        L=S[:,i] if PI[i]<0 else np.einsum('nji,njk->nik',S[:,PI[i]],S[:,i]);q=Ro.from_matrix(L).as_quat()
        for k in range(1,len(q)):
            if q[k]@q[k-1]<0:q[k]*=-1
        tr(i,'rotation',q,'VEC4')
    tr(0,'translation',r,'VEC3')
    for q in parts:
        if q['morph']:tr(q['node'],'weights',wt[q['name']].reshape(-1),'SCALAR')
    return dict(name=name,samplers=sm,channels=ch)
W={q['name']:q['wt'] for q in parts if 'wt' in q}
from scipy.ndimage import gaussian_filter1d
ground_path=gaussian_filter1d(d['kr'][:,[0,2]],5,axis=0,mode='nearest');flat=lambda r,g:r-np.c_[g[:,0],np.zeros(len(g)),g[:,1]]
d=dict(d);RK=d['kr'];d['kr']=flat(RK,ground_path)
def loop(S,r,w):return np.concatenate([S,S[:1]]),np.concatenate([r,r[:1]]),{k:np.concatenate([x,x[:1]]) for k,x in w.items()}
# the recorded runner has narrower hips: open the legs a little so feet land under their own hip
for s,sg in(('.L',1),('.R',-1)):
    q=Ro.from_rotvec([0,0,sg*np.radians(4.5)]).as_matrix()
    for b in('thigh','shin'):d['rS'][:,IX[b+s]]=q@d['rS'][:,IX[b+s]]
    d['rS'][:,IX['foot'+s]]=Ro.from_rotvec([0,sg*np.radians(4),0]).as_matrix()@d['rS'][:,IX['foot'+s]];d['rS'][:,IX['toe'+s]]=Ro.from_rotvec([0,sg*np.radians(4),0]).as_matrix()@d['rS'][:,IX['toe'+s]]
def frame(d_,f):d_=d_/np.linalg.norm(d_);f=f-d_*(f@d_);f=f/np.linalg.norm(f);return np.stack([d_,f,np.cross(d_,f)],1)
def stance(N=240,wide=.185,drop=.050):
    'Balanced waiting stance: planted feet, soft knees over the toes, chest up, hands loose, slow weight shift.'
    S=np.tile(np.eye(3),(N,len(BN),1,1));r=np.tile(H[0],(N,1));rx=lambda a:Ro.from_rotvec([np.radians(a),0,0]).as_matrix();ro=lambda x,y,z:Ro.from_euler('yxz',[y,x,z],degrees=True).as_matrix()
    for i in range(N):
        a=2*np.pi*i/N;sw=np.sin(a);br=np.sin(2*a);r[i]=H[0]+[.022*sw,-drop+.004*br,-.035];hip=ro(7,3*sw,1.6*sw);S[i,IX['hips']]=hip;S[i,IX['spine']]=ro(9,2*sw,-.6*sw);S[i,IX['chest']]=ro(8-.8*br,-2*sw,-1.2*sw);S[i,IX['neck']]=ro(6,4*sw,0);S[i,IX['head']]=ro(1,9*sw,0)
        for s,sg in(('.L',1),('.R',-1)):
            S[i,IX['clav'+s]]=S[i,IX['chest']]@Ro.from_rotvec([0,0,-sg*np.radians(3+.6*br)]).as_matrix()
            h=r[i]+hip@(H[IX['thigh'+s]]-H[0]);an=H[IX['foot'+s]].copy();an[0]=sg*wide;an[2]=H[IX['foot'+s]][2]+(.045 if sg>0 else -.055);out=np.radians(13);pole=np.array([sg*np.sin(out),0,np.cos(out)])
            l1=np.linalg.norm(H[IX['shin'+s]]-H[IX['thigh'+s]]);l2=np.linalg.norm(H[IX['foot'+s]]-H[IX['shin'+s]]);v=an-h;D_=min(np.linalg.norm(v),(l1+l2)*.9995);u=v/np.linalg.norm(v);x=(l1*l1-l2*l2+D_*D_)/(2*D_);y=np.sqrt(max(l1*l1-x*x,0));pp=pole-u*(pole@u);pp/=np.linalg.norm(pp);kn=h+u*x+pp*y;z=np.array([0,0,1.])
            S[i,IX['thigh'+s]]=frame(kn-h,pole)@frame(H[IX['shin'+s]]-H[IX['thigh'+s]],z).T;S[i,IX['shin'+s]]=frame(an-kn,pole)@frame(H[IX['foot'+s]]-H[IX['shin'+s]],z).T
            S[i,IX['foot'+s]]=S[i,IX['toe'+s]]=Ro.from_rotvec([0,sg*out,0]).as_matrix()
            def arc(p,q):p=p/np.linalg.norm(p);q=q/np.linalg.norm(q);c=np.cross(p,q);n_=np.linalg.norm(c);return np.eye(3) if n_<1e-6 else Ro.from_rotvec(c/n_*np.arctan2(n_,p@q)).as_matrix()
            up=H[IX['loarm'+s]]-H[IX['uparm'+s]];S[i,IX['uparm'+s]]=arc(up,np.array([sg*(.30+.02*br),-1,-.16]));fd=np.array([sg*.10,-1,.52+.03*sw*sg]);q0=S[i,IX['uparm'+s]];S[i,IX['loarm'+s]]=arc(q0@(H[IX['hand'+s]]-H[IX['loarm'+s]]),fd)@q0;S[i,IX['hand'+s]]=S[i,IX['loarm'+s]]
    return S,r
an=[anim('run-loop',*loop(d['rS'],d['rr'],{k:x[0] for k,x in W.items()})),anim('kick',d['kS'],d['kr'],{k:x[1] for k,x in W.items()})]
# standing: slow sway from the same recording before the run-up
S,r,_=retarget('11_01');h=404;S,r=yaw_to(S,r,h-60,h);n=np.r_[np.linspace(200,110,90)];n=np.r_[n,n[::-1][1:-1]];Q,p=resample(S,r,n);Q=Q.copy();Q[:,IX['neck']]=Ro.from_rotvec([-.16,0,0]).as_matrix()@Q[:,IX['neck']];Q[:,IX['head']]=Ro.from_rotvec([-.42,0,0]).as_matrix()@Q[:,IX['head']];lo=ground(Q,p);p[:,1]-=lo;Q,p=stance();n=np.arange(len(Q));print('ankles',pose(Q,p)[0][[IX['foot.L'],IX['foot.R'],IX['shin.L'],IX['shin.R']]].round(3),'rest',H[IX['foot.L']].round(3));an.append(anim('ready-loop',*loop(Q,p,{k:np.repeat(x[0].mean(0)[None]*0,len(n),0) for k,x in W.items()})))
J=pose(d['kS'],d['kr']);k=int(round(float(d['kh'])));f=J[k,IX['foot.R']];t=J[k,IX['toe.R']];print('hit',k,'foot',f.round(3),'toe',t.round(3),'plant',J[k,IX['toe.L']].round(3))
Jr=pose(d['rS'],d['rr']);json.dump(dict(run_speed=float(d['rv']),hit=k/60,hit_toe=t.tolist(),hit_foot=f.tolist(),kick_len=len(d['kS'])/60,run_len=len(d['rS'])/60,root=ground_path.round(4).tolist(),run_toe_r=[x.tolist() for x in Jr[:,IX['toe.R']]],run_toe_l=[x.tolist() for x in Jr[:,IX['toe.L']]]),open('/home/user/Bola27/game/assets/player/player.json','w'))
G=dict(asset=dict(version='2.0'),scene=0,scenes=[dict(nodes=[0]+[q['node'] for q in parts])],nodes=nodes,meshes=meshes,materials=mats,skins=[skin_],animations=an,accessors=acc,bufferViews=views,buffers=[dict(byteLength=len(buf))]);js=json.dumps(G).encode();js+=b' '*(-len(js)%4)
while len(buf)%4:buf.append(0)
open('/home/user/Bola27/game/assets/player/player.glb','wb').write(struct.pack('<4sII',b'glTF',2,12+8+len(js)+8+len(buf))+struct.pack('<I4s',len(js),b'JSON')+js+struct.pack('<I4s',len(buf),b'BIN\0')+buf);print('MB',len(buf)/1e6)
