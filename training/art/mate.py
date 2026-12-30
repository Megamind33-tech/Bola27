# The team mate: the same plain training clothes with another man's head, hair and skin, and an orange vest. Every Rocketbox man has exactly the same
# skeleton, so he needs no recordings of his own: only his skin is written (mate.glb), and his two or three pictures.
# blender-python mate.py -- <Microsoft-Rocketbox folder> <output folder>
import bpy,sys,re,numpy as np
from mathutils import Vector
R,OUT=sys.argv[sys.argv.index('--')+1:][:2];P=R+'/Assets/Avatars/Professions/Sports_Male_%s'
bpy.ops.wm.read_factory_settings(use_empty=True);M={};A={}
for k in ('04','03'):
    was=set(bpy.data.objects);bpy.ops.import_scene.fbx(filepath=P%k+f'/Export/Sports_Male_{k}.fbx');new=set(bpy.data.objects)-was;M[k]=[o for o in new if o.type=='MESH'][0];A[k]=[o for o in new if o.type=='ARMATURE'][0]
def drop(o,test):
    bpy.ops.object.select_all(action='DESELECT');bpy.context.view_layer.objects.active=o;o.select_set(True);bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='DESELECT');bpy.ops.object.mode_set(mode='OBJECT')
    for p in o.data.polygons:p.select=test(o.data.materials[p.material_index].name)
    bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.delete(type='FACE');bpy.ops.object.mode_set(mode='OBJECT')
drop(M['04'],lambda n:'head' in n);drop(M['03'],lambda n:'body' in n)
def ring(o):
    e={}
    for p in o.data.polygons:
        if 'opacity' in o.data.materials[p.material_index].name:continue
        for q in p.edge_keys:e[q]=e.get(q,0)+1
    return [v for v in {v for q,c in e.items() if c==1 for v in q} if 1.4<(o.matrix_world@o.data.vertices[v].co).z<1.56]
h=[M['03'].matrix_world@M['03'].data.vertices[v].co for v in ring(M['03'])];inv=M['04'].matrix_world.inverted();far=0;b=ring(M['04']);move={}
for v in b: # the collar closes on the new neck
    c=M['04'].matrix_world@M['04'].data.vertices[v].co;t=min(h,key=lambda x:(x-c).length);far=max(far,(t-c).length);move[v]=t-c
for x in M['04'].data.vertices:
    c=M['04'].matrix_world@x.co;w=[(max(0,1-(M['04'].matrix_world@M['04'].data.vertices[v].co-c).length/.05),v) for v in b]
    if x.index not in move and max(w)[0]>0:s=sum(a for a,_ in w);move[x.index]=sum((move[v]*a for a,v in w),Vector())/s*max(w)[0]
for v,d in move.items():M['04'].data.vertices[v].co=inv@(M['04'].matrix_world@M['04'].data.vertices[v].co+d)
print('NECK ring',len(b),len(h),'furthest %.3f m'%far)
bpy.ops.object.select_all(action='DESELECT');M['03'].select_set(True);M['04'].select_set(True);bpy.context.view_layer.objects.active=M['04'];bpy.ops.object.join();m=M['04'];a=A['04'];bpy.data.objects.remove(A['03'])
keep=lambda n:not re.search(r'Nub|Eye|Lid|Brow|Cheek|Lip|Mouth|Jaw|Nose|Tongue|Teeth|Pony|Footsteps',n,re.I)
Q={x.name:(x.parent.name if x.parent else None) for x in a.data.bones}
def up(n):
    while n and not keep(n):n=Q[n]
    return n
for g in list(m.vertex_groups): # face bones: their skin follows the head
    if g.name in Q and not keep(g.name):
        t=m.vertex_groups.get(up(g.name)) or m.vertex_groups.new(name=up(g.name))
        for v in m.data.vertices:
            w=[x.weight for x in v.groups if x.group==g.index]
            if w:t.add([v.index],w[0],'ADD')
        m.vertex_groups.remove(g)
bpy.context.view_layer.objects.active=a;bpy.ops.object.mode_set(mode='EDIT')
for x in list(a.data.edit_bones):
    if not keep(x.name):a.data.edit_bones.remove(x)
bpy.ops.object.mode_set(mode='OBJECT')
if a.animation_data:a.animation_data_clear()
bpy.ops.export_scene.gltf(filepath=OUT+'/mate.glb',export_format='GLB',export_animations=False,export_image_format='NONE',export_yup=True)
print('SURFACES',[x.name for x in m.data.materials],'faces',len(m.data.polygons))
def pic(p):
    i=bpy.data.images.load(p);n=np.empty(len(i.pixels),np.float32);i.pixels.foreach_get(n);return n.reshape(i.size[1],i.size[0],4)
def save(n,x,alpha=False,size=1024):
    f=x.shape[0]//size
    if f>1:x=x[:size*f,:size*f].reshape(size,f,size,f,4).mean((1,3))
    i=bpy.data.images.new(n,x.shape[1],x.shape[0],alpha=alpha);y=x.copy()
    if not alpha:y[...,3]=1
    i.pixels.foreach_set(y.astype(np.float32).ravel());i.filepath_raw=f'{OUT}/{n}.'+('png' if alpha else 'jpg');i.file_format='PNG' if alpha else 'JPEG';i.save()
T='/Textures/';c=pic(P%'04'+T+'m026_body_color.tga');d=pic(P%'03'+T+'m300_body_color.tga')
def skin(x):r,g,b=x[...,0],x[...,1],x[...,2];return np.clip((r-b*1.22)/.08,0,1)*np.clip((r-g*1.08)/.04,0,1)*np.clip((r-.3)/.1,0,1)*np.clip((g-r*.45)/.1,0,1)
half=lambda x:x[:x.shape[0]//2] # the lower half of the picture holds legs and arms, away from red kit
sc=skin(c);sd=skin(half(d))>.9;to=np.median(half(d)[sd][:,:3],0);fr=np.median(c[sc>.9][:,:3],0);print('SKIN',fr.round(2),'->',to.round(2))
blue=np.clip((c[...,2]-c[...,0]*1.35)/.06,0,1)*np.clip((c[...,2]-.08)/.05,0,1);l=(c[...,:3]@np.array([.25,.45,.3]));l=l/np.percentile(l[blue>.9],85);o=np.stack([.93*l,.36*l**1.05,.05*l],-1);o=np.clip(o*np.where(l[...,None]<.6,1.15,1),0,1)
y=c[...,:3]*(1-sc[...,None])+np.clip(c[...,:3]*to/fr,0,1)*sc[...,None];y=y*(1-blue[...,None])+o*blue[...,None];c[...,:3]=y;save('mate_body_color',c)
save('mate_head_color',pic(P%'03'+T+'m300_head_color.tga'));save('mate_head_normal',pic(P%'03'+T+'m300_head_normal.tga'));save('mate_hair_color',pic(P%'03'+T+'m300_opacity_color.tga'),True,512)
