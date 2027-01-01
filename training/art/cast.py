# The people who speak in the studio, the press room and the scenes of a career: ten grown-ups from Microsoft Rocketbox (MIT) in their own clothes, with every bone of the face, and how they sit, stand and talk with their hands.
# <python with bpy> cast.py person <folder with a/ and m/> <assets/cast> <which>   |   cast.py clips <folder> <work> <m|f>   |   cast.py pack <work> <assets/cast>
# talk.bin: for every recording (fifteen pictures a second) the place of the hips and then the turn of every bone, each against how the bone stands at rest: so they fit anybody with these bones, our footballers too.
import sys,os,glob,json
import numpy as np
WHO=['Male_Adult_03','Male_Adult_18','Female_Adult_09','Business_Male_07','Male_Adult_05','Female_Adult_04','Female_Adult_05','Male_Adult_14','Male_Adult_02','Wood_Male_01']
# name: recording, first picture, how many seconds, and for the seated speakers the recording their legs come from
CLIPS=dict(talk0=('gestic_talk_neutral_01',30,9),talk1=('gestic_talk_neutral_02',60,9),talk2=('gestic_talk_neutral_03',90,9),talk3=('gestic_talk_excited_01',40,9),talk4=('gestic_talk_relaxed_01',40,9),
    stand0=('idle_neutral_02',20,8),stand1=('idle_waiting_01',60,9),phone=('cell_phone_textmessage',60,8),nod=('idle_look_around_01',20,3.4),
    sit0=('sit_chair_idle_neutral_01',30,9),sit1=('sit_chair_idle_neutral_02',30,9),sit2=('sit_chair_idle_relaxed_01',30,9),think=('sit_chair_gestic_thoughtful',20,7),
    says0=('gestic_talk_neutral_01',300,9,'sit_chair_idle_neutral_01'),says1=('gestic_talk_neutral_02',400,9,'sit_chair_idle_neutral_02'),says2=('gestic_talk_neutral_03',400,9,'sit_chair_idle_neutral_01'),says3=('gestic_talk_excited_01',330,9,'sit_chair_idle_neutral_02'),
    walk=('walk_neutral_01',1,0))
FPS=15
mode=sys.argv[1]
def bring(f):
    was=set(bpy.data.objects);bpy.ops.import_scene.fbx(filepath=f);return [o for o in bpy.data.objects if o not in was]
if mode=='person':
    import bpy
    from PIL import Image,ImageFilter
    IN,OUT,K=sys.argv[2],sys.argv[3],int(sys.argv[4]);p=WHO[K];bpy.ops.wm.read_factory_settings(use_empty=True);new=bring(f'{IN}/a/{p}__{p}.fbx');arm=[o for o in new if o.type=='ARMATURE'][0];arm.animation_data_clear()
    from mathutils import Matrix
    for b in arm.pose.bones:b.matrix_basis=Matrix()
    for m in bpy.data.materials:
        k='hair' if 'opac' in m.name.lower() else 'head' if 'head' in m.name.lower() else 'body';m.name=k;m.use_nodes=True
        for n in list(m.node_tree.nodes):
            if n.type=='TEX_IMAGE':m.node_tree.nodes.remove(n)
    for o in new:
        if o.type=='EMPTY':bpy.data.objects.remove(o)
    bpy.ops.export_scene.gltf(filepath=f'{OUT}/p{K}.glb',export_format='GLB',export_animations=False,export_image_format='NONE',export_yup=True,export_morph=False)
    for k,size in (('head',1024),('body',1024),('hair',512)):
        f=glob.glob(f'{IN}/a/{p}__*{dict(hair="opacity").get(k,k)}_color.tga')
        if not f:continue
        im=Image.open(f[0]);
        if k=='hair':im.convert('RGBA').resize((size,size),Image.LANCZOS).save(f'{OUT}/p{K}_hair.png');continue
        im.convert('RGB').resize((size,size),Image.LANCZOS).save(f'{OUT}/p{K}_{k}.jpg',quality=90)
elif mode=='clips':
    import bpy
    IN,OUT,g=sys.argv[2:5];bpy.ops.wm.read_factory_settings(use_empty=True);sc=bpy.context.scene;keep={}
    def rests(arm):return {b.name:(b.parent.matrix_local.inverted()@b.matrix_local if b.parent else b.matrix_local.copy()) for b in arm.data.bones}
    new=bring(f"{IN}/a/{WHO[2 if g=='f' else 0]}__{WHO[2 if g=='f' else 0]}.fbx");man=[o for o in new if o.type=='ARMATURE'][0];STAND=rests(man);HOME=man.matrix_world.copy() # how the people themselves stand at rest: the recordings have a rest of their own
    for o in new:bpy.data.objects.remove(o)
    for a in list(bpy.data.actions):bpy.data.actions.remove(a)
    def read(stem):
        if stem in keep:return keep[stem]
        new=bring(f'{IN}/m/{g}_{stem}.fbx');arm=[o for o in new if o.type=='ARMATURE'][0];end=int(max(a.frame_range[1] for a in bpy.data.actions));bones=[b for b in arm.pose.bones if b.name in STAND and b.name.split(' ',1)[1].split(' ')[-1][0]!='M' and not any(x in b.name for x in('Eye','Mouth','Masseter','Caninus','Cheek','lip'))]
        names=[b.name for b in bones];Q=np.zeros((end,len(bones),4));P=np.zeros((end,3));R=rests(arm);C=[STAND[n].inverted()@R[n] for n in names]
        for i in range(end):
            sc.frame_set(i+1)
            C[0]=(HOME@STAND[names[0]]).inverted()@arm.matrix_world@R[names[0]] # the whole figure moves with what it hangs on
            for j,b in enumerate(bones):q=(C[j]@b.matrix_basis).to_quaternion();Q[i,j]=(q.x,q.y,q.z,q.w)
            P[i]=(C[0]@bones[0].matrix_basis).translation
        for o in new:bpy.data.objects.remove(o)
        for a in list(bpy.data.actions):bpy.data.actions.remove(a)
        for i in range(1,end):
            s=np.sign((Q[i]*Q[i-1]).sum(-1,keepdims=True));s[s==0]=1;Q[i]*=s
        keep[stem]=(names,Q,P);return keep[stem]
    out={}
    for n,c in CLIPS.items():
        names,Q,P=read(c[0]);a=c[1];k=min(int(c[2]*30) if c[2] else len(Q)-1,len(Q)-a);Q=Q[a:a+k].copy();P=P[a:a+k].copy()
        if len(c)>3:
            n2,Q2,P2=read(c[3]);low=[i for i,x in enumerate(names) if any(x.endswith(y) for y in('Pelvis','Thigh','Calf','Foot','Toe0'))]
            for i in low:Q[:,i]=Q2[a%200:a%200+k,n2.index(names[i])]
            P=P2[a%200:a%200+k].copy()
        m=min(18,k//3) if c[2] else 0 # the end runs into the beginning
        if m:
            A=Q[:m].copy();B=P[:m].copy();Q=Q[m:];P=P[m:];w=np.linspace(0,1,m);w=w*w*(3-2*w)
            for i in range(m):
                j=len(Q)-m+i;s=np.sign((Q[j]*A[i]).sum(-1,keepdims=True));q=Q[j]*(1-w[i])+A[i]*s*w[i];Q[j]=q/np.linalg.norm(q,axis=-1,keepdims=True);P[j]=P[j]*(1-w[i])+B[i]*w[i]
        st=30//FPS if c[2] else 1;out[n+'|q']=Q[::st];out[n+'|p']=P[::st];out[n+'|f']=np.array(30/st);print(g,n,len(Q[::st]))
    out['names']=np.array(names);np.savez(f'{OUT}/{g}.npz',**out)
else:
    W,OUT=sys.argv[2:4];head={'clips':{}};blob=b''
    for g in 'mf':
        z=np.load(f'{W}/{g}.npz');head['bones']=[str(x) for x in z['names']]
        for n in CLIPS:
            Q=z[n+'|q'];P=z[n+'|p'];s=1. if np.abs(P).max()<8 else 1.;head['clips'][f'{g}_{n}']=dict(at=len(blob),n=len(Q),fps=float(z[n+'|f']));blob+=P.astype('<f4').tobytes()+np.round(Q*32767).astype('<i2').tobytes()
    open(OUT+'/talk.bin','wb').write(blob);json.dump(head,open(OUT+'/talk.json','w'),separators=(',',':'));print(len(blob),len(head['bones']))
