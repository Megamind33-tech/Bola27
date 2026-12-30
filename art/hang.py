# Hangs the kit on a moving man in Blender: real cloth, real collision, from pose to pose. Called by tailor.py with a Python that has bpy (pip install bpy).
import bpy,sys,os,struct,numpy as np
d=np.load(sys.argv[1]);out=sys.argv[2];tmp=os.path.dirname(os.path.abspath(out));p,F,G,free,cv,cf,CV,take=(d[k] for k in('p','F','G','free','cv','cf','CV','take'));n=len(G)
to=lambda q:np.stack([q[...,0],-q[...,2],q[...,1]],-1);fro=lambda q:np.stack([q[...,0],q[...,2],-q[...,1]],-1)
bpy.ops.wm.read_factory_settings(use_empty=True);s=bpy.context.scene;s.frame_start=0;s.frame_end=n-1;s.render.fps=60;s.gravity=(0,0,-4.0)
def add(nm,v,f,fr):
    path=f'{tmp}/{nm}.pc2';open(path,'wb').write(struct.pack('<12siiffi',b'POINTCACHE2\0',1,fr.shape[1],0.,1.,len(fr))+to(fr).astype('<f4').tobytes())
    me=bpy.data.meshes.new(nm);me.from_pydata(to(v).tolist(),[],f.tolist());o=bpy.data.objects.new(nm,me);s.collection.objects.link(o);m=o.modifiers.new('mc','MESH_CACHE');m.cache_format='PC2';m.filepath=path;m.frame_start=0;return o
b=add('body',cv,cf,CV);b.modifiers.new('c','COLLISION');c=b.collision;c.thickness_outer=.004;c.thickness_inner=.03;c.cloth_friction=3;c.damping=.5
g=add('kit',p,F,G);vg=g.vertex_groups.new(name='pin')
for i in range(len(p)):vg.add([int(i)],float(max(1-free[i],d['soft'])),'REPLACE')
m=g.modifiers.new('cl','CLOTH');k=m.settings;k.quality=5;k.mass=.12;k.air_damping=3;k.tension_stiffness=30;k.compression_stiffness=20;k.shear_stiffness=12;k.bending_stiffness=.8;k.tension_damping=k.compression_damping=8;k.vertex_group_mass='pin';k.pin_stiffness=1
# threads are as long as they were cut, whatever the first pose does to them
sk=g.shape_key_add(name='cut');k.rest_shape_key=sk
m.collision_settings.distance_min=.003;m.collision_settings.collision_quality=2;m.collision_settings.use_self_collision=False;m.point_cache.frame_start=0;m.point_cache.frame_end=n-1
Q=[];want=set(take.tolist())
for i in range(n):
    s.frame_set(i)
    if i in want:e=g.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh();q=np.empty(len(p)*3,'f4');e.vertices.foreach_get('co',q);Q.append(fro(q.reshape(-1,3)))
np.save(out,np.array(Q))
