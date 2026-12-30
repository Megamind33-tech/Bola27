# Packs the plain sports body and its own recorded clips into one GLB for Godot. Nothing in the recordings is bent or corrected:
# only the steady forward travel is taken out (the game moves the man), and its speed is written to clips.json.
# blender-python runner.py -- <Microsoft-Rocketbox folder> <output folder>
import bpy,sys,os,json,re,numpy as np
from mathutils import Matrix,Vector
R,OUT=sys.argv[sys.argv.index('--')+1:][:2];BODY=R+'/Assets/Avatars/Professions/Sports_Male_04';XY=R+'/Assets/Animations/all_animations_max_motextr_xy/m_%s.max.fbx';ST=R+'/Assets/Animations/all_animations_max_motextr_static/m_%s.max.fbx'
LOOP=dict(walk_slow='walk_slow_02',walk='walk_neutral',walk_fast='walk_fast_02',jog='run_slow_02',run='run_neutral',sprint='run_fast_02',sprint_b='run_fast_01');ONCE=dict(run_start='run_start',run_stop='run_stop',walk_start='walk_start',walk_stop='walk_stop');IDLE=dict(idle='idle_neutral_01',idle_look='idle_look_around_01',idle_breathe='idle_breathe_01')
def arm():return [o for o in bpy.context.scene.objects if o.type=='ARMATURE'][0]
def clear():bpy.ops.wm.read_factory_settings(use_empty=True)
clips={}
for n,f in [(a,XY%b) for a,b in {**LOOP,**ONCE}.items()]+[(a,ST%b) for a,b in IDLE.items()]:
    clear();bpy.ops.import_scene.fbx(filepath=f);sc=bpy.context.scene;a=arm();r=a.animation_data.action.frame_range;fr=[]
    for k in range(round(r[0]),round(r[1])+1):
        sc.frame_set(k);fr.append({b.name:(a.matrix_world@b.matrix).copy() for b in a.pose.bones})
    clips[n]=(fr,sc.render.fps)
for n in ('run_start','run_stop','walk_start','walk_stop'):clips[n+'_m']=None;ONCE[n+'_m']=n
clear();bpy.ops.import_scene.fbx(filepath=BODY+'/Export/Sports_Male_04.fbx');sc=bpy.context.scene;a=arm();ms=[o for o in sc.objects if o.type=='MESH']
print('MESH',[(m.name,len(m.data.polygons),[x.name for x in m.data.materials]) for m in ms])
if a.animation_data:a.animation_data_clear()
keep=lambda n:not re.search(r'Nub|Eye|Lid|Brow|Cheek|Lip|Mouth|Jaw|Nose|Tongue|Teeth|Pony|Footsteps',n,re.I)
print('DROP',sum(not keep(b.name) for b in a.data.bones),'KEEP',[b.name for b in a.data.bones if keep(b.name)])
P={b.name:(b.parent.name if b.parent else None) for b in a.data.bones}
def up(n):
    while n and not keep(n):n=P[n]
    return n
for m in ms: # face bones: their skin follows the head
    for g in list(m.vertex_groups):
        if g.name in P and not keep(g.name):
            t=m.vertex_groups.get(up(g.name)) or m.vertex_groups.new(name=up(g.name))
            for v in m.data.vertices:
                w=[x.weight for x in v.groups if x.group==g.index]
                if w:t.add([v.index],w[0],'ADD')
            m.vertex_groups.remove(g)
bpy.context.view_layer.objects.active=a;bpy.ops.object.mode_set(mode='EDIT')
for b in list(a.data.edit_bones):
    if not keep(b.name):a.data.edit_bones.remove(b)
bpy.ops.object.mode_set(mode='OBJECT')
B=[b.name for b in a.data.bones];meta={};W=a.matrix_world.copy();Wi=W.inverted();rest={b.name:b.matrix_local.copy() for b in a.data.bones};par={b.name:(b.parent.name if b.parent else None) for b in a.data.bones}
for b in a.pose.bones:b.rotation_mode='QUATERNION'
a.animation_data_create()
def curve(A,t): # Catmull-Rom through the recorded frames
    i=np.clip(np.floor(t).astype(int),0,len(A)-2);k=(t-i).reshape((-1,)+(1,)*(A.ndim-1));g=lambda j:A[np.clip(j,0,len(A)-1)];p0,p1,p2,p3=g(i-1),g(i),g(i+1),g(i+2)
    return .5*(2*p1+(p2-p0)*k+(2*p0-5*p1+4*p2-p3)*k**2+(3*p1-p0-3*p2+p3)*k**3)
def smooth(x,w=9):
    k=np.hanning(w+2)[1:-1];k/=k.sum();h=w//2;x=np.vstack([2*x[0]-x[h:0:-1],x,2*x[-1]-x[-2:-h-2:-1]]);return np.stack([np.convolve(x[:,c],k,'valid') for c in range(x.shape[1])],1)
FL=Matrix.Diagonal((-1,1,1,1));other=lambda b:b.replace(' L ',' ~ ').replace(' R ',' L ').replace(' ~ ',' R ')
def mirrored(fr,fps): # the same recording seen in a mirror: left becomes right
    r={b:W@rest[b] for b in B};out=[]
    for f in fr:
        g={}
        for b in B:
            o=other(b);o=o if o in f else b;d=(f[o].to_quaternion().to_matrix()@r[o].to_quaternion().to_matrix().inverted()).to_4x4();m=(FL@d@FL).to_3x3()@r[b].to_quaternion().to_matrix();t=f[o].translation;g[b]=Matrix.LocRotScale(Vector((-t[0],t[1],t[2])),m.to_quaternion(),f[b].to_scale())
        out.append(g)
    return out,fps
CYC=32;OUTFPS=32;sc.render.fps=OUTFPS;poses={}
for n in clips:
    if clips[n] is None:clips[n]=mirrored(*clips[n[:-2]])
    fr,fps=clips[n];N=len(fr);T=(N-1)/fps;loop=n in LOOP;H=np.array([f['Bip01 Pelvis'].translation[:] for f in fr]);v=(H[-1]-H[0])/T;v[2]=0;tm=np.arange(N)/fps
    if loop:road=np.outer(tm,v)+[(H[:,0]-tm*v[0]).mean(),(H[:,1]-tm*v[1]).mean(),0]
    else:road=smooth(H);road[:,2]=0
    if n in IDLE:road=np.tile([H[:,0].mean(),H[:,1].mean(),0],(N,1))
    Q=np.zeros((N,len(B),4));L=np.zeros((N,len(B),3))
    for k,f in enumerate(fr):
        for i,b in enumerate(B):
            p=par[b];loc=(rest[p].inverted()@rest[b]).inverted()@(f[p].inverted()@f[b]) if p else rest[b].inverted()@(Wi@(Matrix.Translation(-Vector(road[k]))@f[b]))
            q=loc.to_quaternion();Q[k,i]=q[:];L[k,i]=loc.translation[:]
            if k and (Q[k,i]*Q[k-1,i]).sum()<0:Q[k,i]*=-1
    if loop: # one stride pair = one second, starting where the left foot is furthest forward; the seam is closed over the whole stride
        for X in (Q,L):
            E=X[0]*(np.sign((X[0]*X[-1]).sum(-1,keepdims=True)) if X is Q else 1)-X[-1];X+=np.arange(N)[:,None,None]/(N-1)*E
        fy=np.array([-(f['Bip01 L Foot'].translation[1]-f['Bip01 R Foot'].translation[1]) for f in fr])[:-1];s0=float(np.argmax(fy));print(n,'seam',round(float(np.abs(E).max()),4))
        t=(s0+np.arange(CYC+1)/CYC*(N-1))%(N-1);W3=lambda X:np.concatenate([X[-3:-1],X,X[1:3]])
        sg=np.sign((Q[0]*Q[-1]).sum(-1,keepdims=True));q3=np.concatenate([Q[-3:-1]*sg,Q,Q[1:3]*sg]);Q=curve(q3,t+2);L=curve(W3(L),t+2)
    else:
        t=np.arange(0,int(T*OUTFPS)+1)/OUTFPS*fps;Q=curve(Q,t);L=curve(L,t);road=curve(road,t)
    Q/=np.linalg.norm(Q,axis=-1,keepdims=True)
    for k in range(1,len(Q)):Q[k]*=np.where((Q[k]*Q[k-1]).sum(-1,keepdims=True)<0,-1,1)
    poses[n]=Q;act=bpy.data.actions.new(n);a.animation_data.action=act
    for k in range(len(Q)):
        for i,b in enumerate(B):
            pb=a.pose.bones[b];pb.rotation_quaternion=Q[k,i];pb.keyframe_insert('rotation_quaternion',frame=k)
            if not par[b]:pb.location=L[k,i];pb.keyframe_insert('location',frame=k)
    meta[n]=dict(length=round(T,4),speed=round(float(np.hypot(*v[:2])),3),stride=round(float(np.hypot(*v[:2])*T),4),loop=loop)
    if n in ONCE:meta[n]['road']=[round(float(-(y-road[0,1])),4) for y in road[:,1]];meta[n]['side']=[round(float(x-road[0,0]),4) for x in road[:,0]]
    tr=a.animation_data.nla_tracks.new();tr.name=n;tr.strips.new(n,0,act).name=n;a.animation_data.action=None
    print('CLIP',n,len(Q),'keys',meta[n]['speed'],'m/s stride',meta[n]['stride'],flush=True)
# where each start/stop meets the strides: nearest speed and point of the stride
C=[i for i,b in enumerate(B) if any(x in b for x in('Thigh','Calf','Foot','UpperArm','Forearm','Spine'))]
for n in ONCE:
    for end,k in (('from',0),('to',-1)):
        best=min((float((1-np.abs((poses[m][j][C]*poses[n][k][C]).sum(-1))).mean()),m,j/CYC) for m in LOOP for j in range(CYC));meta[n][end]=[best[1],round(best[2],3),round(best[0],4)]
    D=np.array([[(1-np.abs((poses[m][j][C]*q[C]).sum(-1))).mean() for j in range(CYC)] for m in ('jog',) for q in poses[n]]);meta[n]['meets']=[round(int(x)/CYC,3) for x in D.argmin(1)];meta[n]['off']=[round(float(x),4) for x in D.min(1)]
    r=np.diff(meta[n]['road'])*OUTFPS;print('MEET',n,meta[n]['from'],meta[n]['to'],'speeds',r[::4].round(1),'side',meta[n]['side'][-1])
bpy.ops.export_scene.gltf(filepath=OUT+'/runner.glb',export_format='GLB',export_animation_mode='NLA_TRACKS',export_image_format='NONE',export_force_sampling=True,export_optimize_animation_size=False,export_yup=True)
json.dump(meta,open(OUT+'/clips.json','w'))
