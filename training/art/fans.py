# The people in the stands, photographed once each from Microsoft Rocketbox (MIT): real clothes, recorded sitting, clapping and cheering.
# <python with bpy> fans.py <folder with a/ (avatars, textures) and m/ (movements)> <output folder> <part> <of>    then: fans.py <folder> <output folder> sheet <crowd.png>
# 64 who sit (128 x 128, from the shins up), 32 who stand (128 x 256). The first 24 seated and 12 standing are the team's: their shirts are white and the game dyes them.
import sys,os,glob,random,math
IN,OUT=sys.argv[1:3];SIT=64;UP=32
men=['Male_Adult_%02d'%i for i in (1,2,3,4,5,7,8,9,12,14,16,18,20)];women=['Female_Adult_%02d'%i for i in (1,2,3,4,7,8,9,11,12,13)]
PLAIN='Male_Adult_16 Male_Adult_08 Male_Adult_01 Female_Adult_02 Male_Adult_20 Female_Adult_13 Male_Adult_18 Male_Adult_09 Female_Adult_12 Female_Adult_01'.split()
SITS='breathe_01 gestic_shrug_01 gestic_thoughtful idle_look_around idle_neutral_01 idle_neutral_02 idle_relaxed_01 idle_scratch_head idle_touch_face idle_waiting_01 idle_nervous_01'.split()
def cast():
    r=random.Random(7);all=[];folk=men+women+men;r.shuffle(folk);k=0
    plain=[p for p in folk if p in PLAIN]
    for n in range(SIT):
        p=plain[n%len(plain)] if n<24 else folk[k%len(folk)];k+=1;g='f' if p in women else 'm';o=[a for a in SITS if os.path.exists(f'{IN}/m/{g}_sit_chair_{a}.fbx')]
        if n%6==5: a=g+'_claphands_0%d'%(1+n%2);base=g+'_sit_chair_idle_neutral_01'
        else: a=g+'_sit_chair_'+o[n%len(o)];base=None
        all.append((n,p,a,base,r.uniform(.15,.85),r.uniform(-28,28),n<24))
    for n in range(UP):
        if n>=29: p=['Construction_Male_01','Security_Male_01','Construction_Male_03'][n-29];a=['m_idle_neutral_02','m_idle_look_around_01','m_crouch_idle'][n-29];f=.5;y=[0,20,-25][n-29]
        else:
            p=plain[(n*5+3)%len(plain)] if n<12 else folk[k%len(folk)];k+=1;g='f' if p in women else 'm';o=['cheer_01','cheer_03','cheer_04','cheer_05','claphands_01','claphands_02','wave_01'];
            if n%12>=9:o=['idle_look_around_01','idle_waiting_01','idle_nervous_01']
            o=[a for a in o if os.path.exists(f'{IN}/m/{g}_{a}.fbx')];a=g+'_'+o[n%len(o)];f=r.uniform(.25,.75);y=r.uniform(-22,22)
        all.append((SIT+n,p,a,None,f,y,n<12))
    return all
if sys.argv[3]=='sheet':
    from PIL import Image
    o=Image.new('RGBA',(2048,1024))
    for n,*_ in cast():
        m=Image.open(f'{OUT}/{n:03d}.png').convert('RGBA');i=n-SIT
        if n<SIT:o.paste(m.resize((128,128),Image.LANCZOS),(n%16*128,n//16*128))
        else:o.paste(m.resize((128,256),Image.LANCZOS),(i%16*128,512+i//16*256))
    # under the cut-out the colour goes on, so that a small picture has no dark rim
    import numpy as np;from scipy.ndimage import distance_transform_edt
    q=np.asarray(o).copy();bad=q[...,3]<140;ix=distance_transform_edt(bad,return_distances=False,return_indices=True);q[...,:3]=q[ix[0],ix[1],:3];Image.fromarray(q).save(sys.argv[4],optimize=True);sys.exit()
import bpy,numpy as np
from mathutils import Matrix,Vector,Quaternion
PART,OF=int(sys.argv[3]),int(sys.argv[4]);D=bpy.data;jobs=[j for j in cast() if j[0]%OF==PART and not os.path.exists(f'{OUT}/{j[0]:03d}.png')]
def bring(p):was=set(D.objects);bpy.ops.import_scene.fbx(filepath=p);return [o for o in D.objects if o not in was]
def tone(m,color,cut,white):
    m.use_nodes=True;t=m.node_tree;t.nodes.clear();N=t.nodes.new;L=t.links.new;o=N('ShaderNodeOutputMaterial');b=N('ShaderNodeBsdfDiffuse');i=N('ShaderNodeTexImage');i.image=D.images.load(color);src=i.outputs['Color'];L(b.outputs[0],o.inputs[0])
    if white: # the shirt: whatever is cloth between hip and neck turns white, its folds stay
        c=N('ShaderNodeAttribute');c.attribute_name='shirt';bw=N('ShaderNodeRGBToBW');L(src,bw.inputs[0]);mr=N('ShaderNodeMapRange');mr.inputs['From Min'].default_value=0;mr.inputs['From Max'].default_value=white;mr.inputs['To Min'].default_value=.38;mr.inputs['To Max'].default_value=.80;L(bw.outputs[0],mr.inputs[0]);mx=N('ShaderNodeMix');mx.data_type='RGBA';L(c.outputs['Fac'],mx.inputs[0]);L(src,mx.inputs[6]);L(mr.outputs[0],mx.inputs[7]);src=mx.outputs[2]
    L(src,b.inputs[0])
    if cut:
        a=N('ShaderNodeBsdfTransparent');x=N('ShaderNodeMixShader');L(i.outputs['Alpha'],x.inputs[0]);L(a.outputs[0],x.inputs[1]);L(b.outputs[0],x.inputs[2]);L(x.outputs[0],o.inputs[0])
from PIL import Image
for n,p,a,base,f,yaw,fan in jobs:
    bpy.ops.wm.read_factory_settings(use_empty=True);D=bpy.data;sc=bpy.context.scene
    new=bring(f'{IN}/a/{p}__{p}.fbx');arm=[o for o in new if o.type=='ARMATURE'][0];body=[o for o in new if o.type=='MESH'];tx={k:(glob.glob(f'{IN}/a/{p}__*{k}_color.tga')+[None])[0] for k in('body','head','opacity')}
    dg=lambda:bpy.context.evaluated_depsgraph_get()
    arm.animation_data_clear();[setattr(b,'matrix_basis',Matrix()) for b in arm.pose.bones];bpy.context.view_layer.update();G=arm.matrix_world.copy()
    top={b.name:(G@b.head_local).z for b in arm.data.bones};neck=[v for k,v in top.items() if k.endswith('Neck')][0];hip=[v for k,v in top.items() if k.endswith('Pelvis')][0];im=np.asarray(Image.open(tx['body']).convert('RGB').resize((512,512))).astype(float)/255;lin=lambda x:np.where(x<.04045,x/12.92,((x+.055)/1.055)**2.4)
    for m in body:
        me=m.data;names={g.index:g.name for g in m.vertex_groups};at=me.attributes.new('shirt','FLOAT','CORNER');uv=me.uv_layers.active.data;val=np.zeros(len(me.loops));ls=[]
        for q in me.polygons:
            if 'body' not in me.materials[q.material_index].name.lower():continue
            for li in q.loop_indices:
                v=me.vertices[me.loops[li].vertex_index];z=(m.matrix_world@v.co).z;g=max(v.groups,key=lambda g:g.weight,default=None);nm=names[g.group] if g else '';u=uv[li].uv;c=im[min(int((1-u[1]%1)*512),511),min(int(u[0]%1*512),511)]
                skin=c[0]>.3 and c[0]>c[2]*1.35 and c[0]>c[1]*1.1;ok=(hip+.03<z<neck+.10 and not any(w in nm for w in('Hand','Finger','Thigh','Calf','Head'))) and not skin
                if ok:val[li]=1;ls.append(float(lin(c)@[.21,.72,.07]))
        at.data.foreach_set('value',val);wh=max(float(np.percentile(ls,85)),.02) if fan and ls else 0
        for i,mt in enumerate(me.materials):
            k=mt.name.lower();w='opacity' if 'opac' in k else 'head' if 'head' in k else 'body'
            if tx[w]:tone(mt,tx[w],w=='opacity',wh if w=='body' else 0)
    def pose(path,frac,only=None):
        nw=bring(path);ar=[o for o in nw if o.type=='ARMATURE'][0];act=ar.animation_data.action;r=act.frame_range;sc.frame_set(int(r[0]+(r[1]-r[0])*frac));bpy.context.view_layer.update();W=ar.matrix_world;Q={}
        for b in ar.pose.bones:
            if only and not any(w in b.name for w in only):continue
            Q[b.name]=(W@b.matrix).to_quaternion();hz=(W@b.head).copy() if b.name.endswith('Pelvis') else None
            if hz is not None:Q['at']=hz
        for o in nw:D.objects.remove(o)
        return Q
    Q=pose(f'{IN}/m/{base or a}.fbx',f)
    if base:
        C=pose(f'{IN}/m/{a}.fbx',f,('Clavicle','UpperArm','Forearm','Hand','Finger'));Q.update({k:v for k,v in C.items() if k!='at'})
    Gi=G.inverted()
    def walk(b):
        rest=G@b.bone.matrix_local
        if b.name in Q:
            h=(G@b.matrix).translation
            if b.name.endswith('Pelvis') and 'at' in Q:h=Q['at']
            b.matrix=Gi@Matrix.LocRotScale(h,Q[b.name],rest.to_scale());bpy.context.view_layer.update()
        for c in b.children:walk(c)
    for b in arm.pose.bones:
        if not b.parent:walk(b)
    e=[m.evaluated_get(dg()) for m in body];V=np.concatenate([np.array([m.matrix_world@v.co for v in m.data.vertices]) for m in e]);pel=arm.matrix_world@[b for b in arm.pose.bones if b.name.endswith('Pelvis')][0].head;low=V[:,2].min()
    # which way he faces: from hip to hip
    hp=[arm.matrix_world@[b for b in arm.pose.bones if b.name.endswith(s+' Thigh')][0].head for s in('L','R')];ac=hp[0]-hp[1];face=Vector((ac.y,-ac.x,0)).normalized()
    sit=n<SIT;w,h=(1.3,1.3) if sit else (1.3,2.6);bottom=(pel.z-.36 if sit else low-.03);aim=Vector((pel.x,pel.y,bottom+h/2));d=Matrix.Rotation(math.radians(yaw),3,'Z')@face;el=math.radians(9)
    cam=D.objects.new('c',D.cameras.new('c'));sc.collection.objects.link(cam);sc.camera=cam;cam.data.type='ORTHO';cam.data.ortho_scale=max(w,h);back=(d*math.cos(el)+Vector((0,0,math.sin(el))));cam.location=aim+back*8;cam.rotation_euler=(-back).to_track_quat('-Z','Y').to_euler()
    sun=D.objects.new('s',D.lights.new('s','SUN'));sun.data.energy=2.3;sun.data.angle=.6;sc.collection.objects.link(sun);sd=Matrix.Rotation(math.radians(35),3,'Z')@d;sun.rotation_euler=(-(sd+Vector((0,0,1.5)))).to_track_quat('-Z','Y').to_euler()
    wd=D.worlds.new('w');sc.world=wd;wd.use_nodes=True;wd.node_tree.nodes['Background'].inputs[1].default_value=.75;wd.node_tree.nodes['Background'].inputs[0].default_value=(1,1,1,1)
    s=sc;s.render.engine='CYCLES';s.cycles.samples=24;s.cycles.use_denoising=False;s.render.threads_mode='FIXED';s.render.threads=1;s.render.film_transparent=True;s.view_settings.view_transform='Standard';s.render.resolution_x=256;s.render.resolution_y=256 if sit else 512;s.render.image_settings.color_mode='RGBA';s.render.filepath=f'{OUT}/{n:03d}.png';bpy.ops.render.render(write_still=True)
