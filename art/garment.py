# Cuts shirt, shorts, socks and boots from the CC0 body-suit helper, then simulates cloth over the motion.
from clips import *;import bpy,bmesh,sys,struct
from mathutils import Vector
TF=[f for f,h in zip(BF,BG) if h=='helper-tights'];U=np.unique(np.concatenate([np.array(f) for f in TF]))
kb=cKDTree(V[:13380])
def weights(p,k=6):
    d,i=kb.query(p,k=k);w=1/(d+.004)**2;w/=w.sum(1,keepdims=True);return (A[:13380][i]*w[...,None]).sum(1)
j=lambda n:H[IX[n]]
CR=V[U][(np.abs(V[U,0])<.012)][:,1].min() # crotch
def cut(bm,p,n):
    r=bmesh.ops.bisect_plane(bm,geom=bm.verts[:]+bm.edges[:]+bm.faces[:],plane_co=p,plane_no=n,clear_outer=True)
def make(kind):
    bm=bmesh.new();m={}
    for f in TF:
        c=V[f].mean(0);w=A[f].mean(0);arm=sum(w[IX[x+s]] for x in('uparm','loarm','hand') for s in('.L','.R'));y=c[1]
        keep={'shirt':y>CR+.0,'shorts':y<j('hips')[1]+.14 and y>j('shin.L')[1]-.05 and arm<.3,'sock':y<j('shin.L')[1]+.02,'boot':y<.16}[kind]
        if keep:
            for v in f:
                if v not in m:m[v]=bm.verts.new(V[v])
            bm.faces.new([m[v] for v in f])
    if kind=='shirt':
        for s,sg in(('.L',1),('.R',-1)):
            a,b=j('uparm'+s),j('loarm'+s);d=(b-a)/np.linalg.norm(b-a);co=a+(b-a)*.74
            g=[v for v in bm.verts if v.co.x*sg>.16];gs=set(g);E=[e for e in bm.edges if e.verts[0] in gs and e.verts[1] in gs];F=[f for f in bm.faces if all(v in gs for v in f.verts)]
            bmesh.ops.bisect_plane(bm,geom=g+E+F,plane_co=co,plane_no=d,clear_outer=True)
        cut(bm,(0,CR+.075,0),(0,-1,0));n=j('neck');cut(bm,n+np.array([0,.004,.01]),(0,.86,.51))
    elif kind=='shorts':cut(bm,(0,j('hips')[1]+.075,0),(0,1,0));k=j('shin.L')[1];cut(bm,(0,k+.085,0),(0,-1,0))
    elif kind=='sock':cut(bm,(0,j('shin.L')[1]-.055,0),(0,1,0))
    elif kind=='boot':cut(bm,(0,j('foot.L')[1]+.012,0),(0,.93,-.37) if 0 else (0,1,0))
    bmesh.ops.remove_doubles(bm,verts=bm.verts[:],dist=.0015)
    n={'shirt':1,'shorts':1,'sock':0,'boot':1}[kind]
    if n:bmesh.ops.subdivide_edges(bm,edges=bm.edges[:],cuts=n,use_grid_fill=True,smooth=0)
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces[:]);bm.normal_update()
    if sum((f.calc_center_median()-Vector((0,1,0))).dot(f.normal) for f in bm.faces)<0 and kind in('shirt',):bmesh.ops.reverse_faces(bm,faces=bm.faces[:])
    bm.verts.ensure_lookup_table();bm.verts.index_update();p=np.array([v.co[:] for v in bm.verts]);nn=np.array([v.normal[:] for v in bm.verts]);fs=[[v.index for v in f.verts] for f in bm.faces];nb=[[e.other_vert(v).index for e in v.link_edges] for v in bm.verts];bd=np.array([v.is_boundary for v in bm.verts]);bm.free()
    c=kb.query(p)[1];
    def sm(p,n,lam=.5,keep=None):
        for _ in range(n):
            q=np.array([p[x].mean(0) for x in nb]);l=np.full((len(p),1),lam);l[bd]=0
            for i in np.where(bd)[0]:
                b=[x for x in nb[i] if bd[x]];q[i]=p[b].mean(0) if b else p[i];l[i]=lam
            p=p+(q-p)*l
        return p
    if kind=='shirt':
        p0=p;p=sm(p+nn*.012,10);t=np.clip((j('chest')[1]+.05-p[:,1])/.35,0,1);c0=np.array([0,0,j('spine')[2]+.02]);w=weights(p);arm=w[:,[IX['uparm.L'],IX['uparm.R'],IX['loarm.L'],IX['loarm.R']]].sum(1)
        p=p+nn*(.012+.012*t*(1-arm)+.014*arm)[:,None]
    if kind=='shorts':
        w=weights(p);y0,y1=j('hips')[1]+.03,j('shin.L')[1]+.085;t=np.clip((y0-p[:,1])/(y0-y1),0,1);p=sm(p+nn*.010,8)
        for s in('.L','.R'):
            k=(p[:,0]>0)==(s=='.L');a,b=j('thigh'+s),j('shin'+s);u=(a[1]-p[k,1])/(a[1]-b[1]);ax=a+(b-a)*u[:,None];r=(p[k]-ax)*[1,0,1];p[k]+=r*(t[k,None]*.30)
    if kind=='sock':
        p=p+nn*.0035;p=sm(p,2)
        for s in('.L','.R'):
            a,b=j('shin'+s),j('foot'+s);k=((p[:,0]>0)==(s=='.L'));u=np.clip((a[1]-p[k,1])/(a[1]-b[1]),0,1);f=np.clip(nn[k,2],0,1)**.7*np.clip((u-.14)/.08,0,1)*np.clip((.82-u)/.10,0,1);p[k]+=nn[k]*(.006*f)[:,None]
    if kind=='boot':
        p=sm(p,3);p=p+nn*.0065;lowx=p[:,1]<.034;p[lowx]=p[lowx]
        p[:,1]=np.where(p[:,1]<.012,.012,p[:,1])
    return p,fs,bd
to=lambda p:np.stack([p[...,0],-p[...,2],p[...,1]],-1);fro=lambda p:np.stack([p[...,0],p[...,2],-p[...,1]],-1)
def pc2(path,fr):open(path,'wb').write(struct.pack('<12siiffi',b'POINTCACHE2\0',1,fr.shape[1],0.,1.,len(fr))+to(fr).astype('<f4').tobytes())
def track(clip):
    d=np.load('out/clips.npz');I=np.tile(np.eye(3),(1,len(BN),1,1))
    if clip=='run':
        S=np.concatenate([d['rS']]*3);N=len(d['rS']);r=np.concatenate([d['rr']]*3);keep=N
    else:S=d['kS'];r=d['kr'];keep=len(S)
    L=36;q=np.stack([Slerp([0,1],Ro.from_matrix(np.stack([np.eye(3),S[0,b]])))(np.clip(np.linspace(0,1.12,L),0,1)).as_matrix() for b in range(len(BN))],1);u=np.clip(np.linspace(0,1.12,L),0,1)[:,None]
    hip=H[0];rr=np.concatenate([hip*(1-u)+r[0]*u,r]);SS=np.concatenate([q,S]);return SS,rr,keep
def sim(kind,clip):
    p,fs,bd=make(kind);S,r,keep=track(clip);J=pose(S,r);n=len(S);w=weights(p)
    keepf=[f for f in [f for f,h in zip(BF,BG) if h=='body'] if CR-.45<V[f].mean(0)[1]<j('neck')[1]+.06 and A[f].mean(0)[[IX['hand.L'],IX['hand.R']]].sum()<.2];used=np.unique(np.concatenate([np.array(f) for f in keepf]));mp={a:i for i,a in enumerate(used)}
    bv=V[used].copy()
    if kind=='shirt':
        me=bpy.data.meshes.new('x');me.from_pydata(bv,[],[[mp[i] for i in f] for f in keepf]);me.update();nn=np.empty(len(bv)*3,'f4');me.vertex_normals.foreach_get('vector',nn);hh=np.clip((j('hips')[1]+.08-bv[:,1])/.03,0,1);bv+=nn.reshape(-1,3)*(hh*.012)[:,None]
    bw=A[used];fb=np.stack([skin(bv,bw,S[i],J[i]) for i in range(n)]);fg=np.stack([skin(p,w,S[i],J[i]) for i in range(n)])
    bpy.ops.wm.read_factory_settings(use_empty=True);s=bpy.context.scene;s.frame_start=0;s.frame_end=n-1;s.render.fps=60;s.gravity=(0,0,-9.81)
    def add(nm,v,f,fr):
        me=bpy.data.meshes.new(nm);me.from_pydata(to(v),[],f);o=bpy.data.objects.new(nm,me);s.collection.objects.link(o);path=os.path.abspath(f'out/{kind}_{clip}_{nm}.pc2');pc2(path,fr);m=o.modifiers.new('mc','MESH_CACHE');m.cache_format='PC2';m.filepath=path;m.frame_start=0;return o
    b=add('b',bv,[[mp[i] for i in f] for f in keepf],fb);b.modifiers.new('c','COLLISION');b.collision.thickness_outer=.004;b.collision.cloth_friction=6;b.collision.damping=.6
    g=add('g',p,fs,fg);vg=g.vertex_groups.new(name='pin')
    if kind=='shirt':pw=np.clip((p[:,1]-(j('neck')[1]-.05))/.03,0,1)*(np.abs(p[:,0])<.12)+.0
    else:pw=np.clip((p[:,1]-(j('hips')[1]+.04))/.03,0,1)
    for i in np.where(pw>0)[0]:vg.add([int(i)],float(pw[i]),'REPLACE')
    c=g.modifiers.new('cl','CLOTH');k=c.settings;k.quality=7;k.mass=.13;k.air_damping=1.2;k.tension_stiffness=k.compression_stiffness=45;k.shear_stiffness=16;k.bending_stiffness=.45;k.tension_damping=k.compression_damping=6;k.vertex_group_mass='pin';k.pin_stiffness=1;k.bending_model='ANGULAR'
    c.collision_settings.distance_min=.004;c.collision_settings.collision_quality=3;c.collision_settings.use_self_collision=False;c.point_cache.frame_start=0;c.point_cache.frame_end=n-1
    out=np.empty((n,len(p),3),'f4')
    for i in range(n):
        s.frame_set(i);e=g.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh();q=np.empty(len(p)*3,'f4');e.vertices.foreach_get('co',q);out[i]=fro(q.reshape(-1,3))
    sel=slice(n-keep,n);W3=out[sel];rest=np.empty_like(W3)
    for x,i in enumerate(range(n-keep,n)): # back to rest space
        M=np.einsum('vb,bij->vij',w,S[i]);t=np.einsum('vb,bj->vj',w,J[i]-np.einsum('bij,bj->bi',S[i],H));rest[x]=np.einsum('vij,vj->vi',np.linalg.inv(M),W3[x]-t)
    d=np.linalg.norm(rest-p,axis=2);print(kind,clip,'verts',len(p),'faces',len(fs),'offset mean/99%/max',d.mean().round(4),np.percentile(d,99).round(4),d.max().round(3))
    np.savez(f'out/cloth_{kind}_{clip}.npz',p=p,rest=rest,w=w,bd=bd,f=np.array(fs,dtype=object) if len({len(f) for f in fs})>1 else np.array(fs),world=W3)
if __name__=='__main__' and os.environ.get('GK'):sim(os.environ['GK'],os.environ['GC'])
