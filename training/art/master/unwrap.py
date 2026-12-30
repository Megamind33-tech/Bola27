# A layout of its own for his head, with most of the room for the face. blender-python unwrap.py master.npz headuv.npz
import bpy,sys,numpy as np
d=np.load(sys.argv[-2]);V,tri,tuv,UV=d['V'],d['tri'],d['tuv'],d['UV']
p=np.arange(len(UV))
def f(a):
    while p[a]!=a:p[a]=p[p[a]];a=p[a]
    return a
for t in tuv:
    a=f(t[0])
    for x in t[1:]:p[f(x)]=a
nose=V[:,2].copy();nose[V[:,1]<V[:,1].max()-.25]=-9;tip=int(nose.argmax());g=f(tuv[np.where((tri==tip).any(1))[0][0]][0]);head=np.array([f(t[0])==g for t in tuv]);H=np.where(head)[0]
bpy.ops.wm.read_factory_settings(use_empty=True)
vs,inv=np.unique(tri[H],return_inverse=True);F=inv.reshape(-1,3);m=bpy.data.meshes.new('h');m.from_pydata(V[vs].tolist(),[],F.tolist());o=bpy.data.objects.new('h',m);bpy.context.scene.collection.objects.link(o)
u=m.uv_layers.new(name='uv');u.data.foreach_set('uv',UV[tuv[H]].astype(np.float32).ravel())
top=V[:,1].max();P=V[vs];w=np.clip((P[:,2]-(P[:,2].max()-.10))/.05,0,1)*np.clip((P[:,1]-(top-.26))/.03,0,1)*np.clip((top-.045-P[:,1])/.03,0,1) # the face
vg=o.vertex_groups.new(name='face')
for i,x in enumerate(w):vg.add([i],float(.15+.85*x),'REPLACE')
bpy.context.view_layer.objects.active=o;o.select_set(True);bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT');bpy.ops.uv.select_all(action='SELECT');bpy.ops.uv.seams_from_islands()
bpy.ops.uv.unwrap(method='MINIMUM_STRETCH',iterations=60,use_weights=True,weight_group='face',weight_factor=1.0,margin=0);bpy.ops.object.mode_set(mode='OBJECT')
q=np.zeros(len(F)*6,np.float32);m.uv_layers[0].data.foreach_get('uv',q);q=q.reshape(-1,3,2)
def at(v):return q[F==np.searchsorted(vs,v)].mean(0)
chin=np.where((abs(V[:,0])<.004)&(V[:,1]<V[tip,1]-.05)&(V[:,1]>V[tip,1]-.09)&(V[:,2]>V[tip,2]-.05))[0];e=at(tip)-at(chin[0]) if len(chin) else np.array([0,1.]);a=np.arctan2(e[0],e[1]);R=np.array([[np.cos(a),np.sin(a)],[-np.sin(a),np.cos(a)]]).T
q=q@R;lo=q.reshape(-1,2).min(0);sz=np.ptp(q.reshape(-1,2),0);q=(q-lo)/sz.max()*.99+.005
np.savez_compressed(sys.argv[-1],head=head,uv=q,tip=tip);A=lambda t:np.abs((t[:,1,0]-t[:,0,0])*(t[:,2,1]-t[:,0,1])-(t[:,1,1]-t[:,0,1])*(t[:,2,0]-t[:,0,0]))/2
a=(q[:,1]-q[:,0]);b=q[:,2]-q[:,0];s=a[:,0]*b[:,1]-a[:,1]*b[:,0];print('head',len(H),'triangles; layout filled %.2f; flipped %d'%(A(q).sum(),min((s>0).sum(),(s<0).sum())),sz)
# how much sky each point sees, and how thick he is under it (ears and nostrils let light through)
from mathutils.bvhtree import BVHTree
from mathutils import Vector
fn=np.cross(V[tri[:,1]]-V[tri[:,0]],V[tri[:,2]]-V[tri[:,0]]);N=np.zeros_like(V)
for k in range(3):np.add.at(N,tri[:,k],fn)
N/=np.linalg.norm(N,axis=1,keepdims=True)+1e-12;T=BVHTree.FromPolygons(V.tolist(),tri.tolist());rng=np.random.default_rng(1);D=rng.normal(size=(40,3));D/=np.linalg.norm(D,axis=1,keepdims=True);ao=np.ones(len(V));th=np.ones(len(V));near=V[:,1]>top-.36
for i in range(len(V)):
    n=N[i];o=Vector(V[i]+n*.0006);d=D*np.sign(D@n)[:,None];d=d+n;d/=np.linalg.norm(d,axis=1,keepdims=True);k=d if near[i] else d[:16];ao[i]=1-sum((lambda h:0 if h is None else max(0,1-h/.12))(T.ray_cast(o,Vector(x),.12)[3]) for x in k)/len(k)
    if near[i]:h=T.ray_cast(Vector(V[i]-n*.0006),Vector(-n),.06)[3];th[i]=1 if h is None else h/.06
z=dict(np.load(sys.argv[-1]));np.savez_compressed(sys.argv[-1],**z,ao=ao,thick=th,N=N);print('sky seen %.2f..%.2f'%(ao.min(),ao.max()))
