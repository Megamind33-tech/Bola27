# Packs the plain sports body and its own recorded clips into one GLB for Godot. Nothing in the recordings is bent or corrected:
# only the steady forward travel is taken out (the game moves the man), and its speed is written to clips.json.
# The jog, run and sprint are real runners from Carnegie Mellon's recordings (real.py): file, first and last frame, and whether one step is mirrored into two.
# blender-python runner.py -- <Microsoft-Rocketbox folder> <output folder> <folder of CMU .bvh files>
import bpy,sys,os,json,re,numpy as np
from mathutils import Matrix,Vector,Quaternion
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)));import real,quick
R,OUT,CMU=sys.argv[sys.argv.index('--')+1:][:3];BODY=R+'/Assets/Avatars/Professions/Sports_Male_04';XY=R+'/Assets/Animations/all_animations_max_motextr_xy/m_%s.max.fbx';ST=R+'/Assets/Animations/all_animations_max_motextr_static/m_%s.max.fbx'
XYZ=R+'/Assets/Animations/all_animations_max_motextr_xyz/m_%s.max.fbx'
# real people: CMU file, first and last frame. half: one step, mirrored into two. early: a run that turns; he faces his first direction.
LOOP=dict(walk=dict(f='16_47',a=137,b=270),walk_fast=dict(f='16_21',a=101,b=214),trot=dict(f='09_06',a=23,b=112,effort=-.9),jog=dict(f='09_06',a=23,b=112,effort=-.4),run=dict(f='09_06',a=23,b=112),dash=dict(f='09_06',a=23,b=112,effort=1.))
ONCE=dict(run_start=dict(f='104_53',a=92,b=264),run_stop=dict(f='104_56',a=57,b=240),cut=dict(f='16_51',a=18,b=165,early=14),cut_b=dict(f='16_52',a=15,b=152,early=14))
KICK=dict(kick_side=dict(f='10_06',a=318,b=525,early=70),kick_hard=dict(f='11_01',a=314,b=530,early=70)) # early: he faces the way he runs up
ONCE.update(KICK)
KICK.update(kick_wide=dict(KICK['kick_side']),kick_heel=dict(f='16_21',a=125,b=262));ONCE.update(KICK) # made from these by quick.py
ONCE['drag']=dict(f='rohr_dribble.npz',a=94,b=258,early=36) # a footballer brakes, pulls the ball back with his right foot and turns after it (Anderson Rohr)
# the same footballer steps over the ball, left foot and then right, and rolls one with his sole (frames of the recording at 60 a second); quick.py lets him travel meanwhile
f60=lambda x,o:(x-o)/60
ONCE['step']=dict(f='rohr_skills.npz',a=784,b=970);ONCE['roll']=dict(f='rohr_skills.npz',a=420,b=544)
TRAVEL=dict(step=(.75,0.,[[(f60(382,392),f60(407,392)),(f60(437,392),f60(457,392)),(f60(490,392),f60(505,392))],[(f60(403,392),f60(432,392)),(f60(459,392),f60(484,392))]]),
    roll=(.45,.62,[[(f60(206,210),f60(258,210)),(f60(282,210),f60(300,210))],[(f60(196,210),f60(212,210)),(f60(262,210),f60(284,210))]]))
# high balls: the thigh that takes one down and the bicycle kick are Cosindra library motions, getting up off his back is a real man (CMU 77_18 and 114_02)
AIR=dict(thigh=dict(f='cos_thigh.npz',a=4,b=164),bike=dict(f='cos_bike.npz',a=40,b=350),rise=dict(f='77_18',a=100,b=240));AIR['slide']=dict(f='mix_soccer_tackle.npz',a=0,b=210);# tripped: a Mixamo footballer goes down over his shoulder; near falls: made with Kimodo from a sentence; the hop over a man on the ground: Carnegie Mellon
AIR.update(down=dict(f='mix_soccer_trip.npz',a=0,b=190),flail=dict(f='kim_stumble_2.npz',a=300,b=440),flailb=dict(f='kim_trip_2.npz',a=316,b=590),hop=dict(f='127_28',a=36,b=196));
# standing tackles: a footballer pokes his boot at the ball, blocks it with his weight behind it, hooks it away (Anderson Rohr)
AIR.update(poke=dict(f='rohr_def1.npz',a=552,b=720),block=dict(f='rohr_def2.npz',a=858,b=1006),hook=dict(f='rohr_def2.npz',a=480,b=580))
# the goalkeeper: two catches, a scoop and the side-step are Mixamo recordings; a leap (and the full-length dive that grows out of it), a foot save, a smother and his stance are Anderson Rohr's
GK=dict(gk_dive=dict(f='rohr_gk1.npz',a=580,b=740),gk_catch=dict(f='mix_goalkeeper_catch.npz',a=0,b=150),gk_jump=dict(f='mix_goalkeeper_catch_1.npz',a=0,b=324),gk_scoop=dict(f='mix_goalkeeper_scoop.npz',a=0,b=306),gk_side=dict(f='mix_goalkeeper_sidestep.npz',a=0,b=62),
    gk_leap=dict(f='rohr_gk1.npz',a=558,b=738),gk_kick=dict(f='rohr_gk2.npz',a=342,b=516),gk_low=dict(f='rohr_gk3.npz',a=774,b=1050),gk_ready=dict(f='rohr_gk3.npz',a=76,b=226))
# taking a ball down on his chest, and on his forehead, and a jumping header: Mixamo recordings
AIR.update(chest=dict(f='mix_header_soccerball_1.npz',a=42,b=282),head=dict(f='mix_header_soccerball.npz',a=36,b=210),nod=dict(f='mix_soccer_header.npz',a=60,b=252));
# a volley: the shot of a Mixamo footballer, met on the way up, before the ball is down
AIR.update(volley=dict(f='mix_soccer_penalty_kick.npz',a=60,b=180));BODYHIT=dict(chest=.70,head=.57,nod=.68)
# he picks a ball up, and throws it out: made with Kimodo from a sentence each
GK.update(gk_pick=dict(f='kim_pick_1.npz',a=54,b=396),gk_throw=dict(f='111_33',a=624,b=900))
AIR.update(GK);ONCE.update(AIR);DOWN=(162,85,28);RISE_HANDS=[('L',44,76,0,0),('R',100,122,0,0),('L',122,230,1,.1),('R',152,218,1,0)]
# the sliding tackle, and up again out of it, is a Mixamo recording
# warming up: again = the frames between which one repetition can be done again
WARM=dict(warm_jog=dict(f='14_14',a=486,b=1074,again=(664,833)),warm_arms=dict(f='14_20',a=4128,b=4632,again=(4150,4292)),warm_twist=dict(f='14_20',a=474,b=930,again=(522,840)),warm_reach=dict(f='14_20',a=1710,b=2748,again=(1722,2052)),warm_cross=dict(f='14_20',a=2982,b=3672),
    warm_knees=dict(f='14_20',a=924,b=1596,again=(1079,1343)),warm_squat=dict(f='86_02',a=1010,b=1850),warm_legs=dict(f='42_01',a=546,b=1104,again=(786,842)),warm_jacks=dict(f='14_20',a=6,b=462,again=(157,300)),warm_shuffle=dict(f='102_28',a=6,b=700))
TURN=dict(turn_90='turn_left_90',turn_180='turn_left_180',turn_90_m='turn_right_90',turn_180_m='turn_right_180')
IDLE=dict(idle='idle_neutral_01',idle_look='idle_look_around_01',idle_breathe='idle_breathe_01',idle_leg='idle_shake_leg_01',idle_arms='idle_shake_arms_01',idle_stretch='idle_stretch_arms_01',idle_neck='idle_roll_head_01')
PACE=dict(trot=(2.2,1.83),jog=(2.8,2.2),dash=(6.4,3.36)) # m/s and metres a stride where these two are used
# celebrations, made with Kimodo from a sentence each. JOY=1: only these are packed, into joy.glb and joy.json, beside the rest
JOY=dict(warm_joy_up=dict(f='kim_joyfist_1.npz',a=4,b=400),warm_joy_pump=dict(f='kim_joyfist_2.npz',a=4,b=340),warm_joy_wide=dict(f='kim_joyjump_1.npz',a=150,b=404),warm_joy_leap=dict(f='kim_joyjump_2.npz',a=88,b=312))
JUST=os.environ.get('JOY')
JOY['warm_joy_hug']=dict(f='kim_hug_2.npz',a=208,b=416)
# the goalkeeper's arm: overarm, and rolled along the ground; packed with them
ARM=dict(gk_hurl=dict(f='kim_throw_1.npz',a=104,b=384),gk_bowl=dict(f='kim_gkroll_2.npz',a=48,b=184))
if JUST:WARM=JOY;LOOP={};ONCE=ARM;AIR.update(ARM);GK.update(ARM);KICK={};TURN={};IDLE={}
def arm():return [o for o in bpy.context.scene.objects if o.type=='ARMATURE'][0]
def clear():bpy.ops.wm.read_factory_settings(use_empty=True)
clips={}
for n,f in [('_run',XY%'run_neutral'),('_walk',XY%'walk_neutral')]+[(a,XYZ%b) for a,b in TURN.items()]+[(a,ST%b) for a,b in IDLE.items()]:
    clear();bpy.ops.import_scene.fbx(filepath=f);sc=bpy.context.scene;a=arm();r=a.animation_data.action.frame_range;fr=[]
    for k in range(round(r[0]),round(r[1])+1):
        sc.frame_set(k);fr.append({b.name:(a.matrix_world@b.matrix).copy() for b in a.pose.bones})
    clips[n]=(fr,sc.render.fps)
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
RW={b:W@rest[b] for b in B};hands={}
for k in ('_run','_walk'):h=clips.pop(k)[0][0];hands[k]={b:(h[par[b]].inverted()@h[b]).to_quaternion() for b in B if re.search('Hand|Finger',b)}
# a goalkeeper's hands: open, the fingers nearly straight
hands['open']={b:q.slerp((lambda r:r if q.dot(r)>=0 else -r)((RW[par[b]].inverted()@RW[b]).to_quaternion()),.8 if 'Finger' in b else .5) for b,q in hands['_walk'].items()}
def ease(fr,o): # the step ends exactly in the pose its mirror image begins in
    n=len(fr)-1;out=[]
    for i,g in enumerate(fr):
        w=i/n;q={}
        for b in B:
            c=(o[0][b].to_quaternion()@fr[-1][b].to_quaternion().inverted());c=Quaternion().slerp(c if c.w>=0 else -c,w);t=g[b].translation.copy();t.z+=w*(o[0]['Bip01 Pelvis'].translation.z-fr[-1]['Bip01 Pelvis'].translation.z) if not par[b] else 0;q[b]=Matrix.LocRotScale(t,c@g[b].to_quaternion(),g[b].to_scale())
        out.append(q)
    return out
SK=[] # his skin, every fifth point, each on the bone that holds it most: enough to know what touches the ground
for m in ms:
    for v in list(m.data.vertices)[::5]:
        w=[(x.weight,m.vertex_groups[x.group].name) for x in v.groups if m.vertex_groups[x.group].name in RW]
        if w:b=max(w)[1];SK.append((b,(RW[b].inverted()@(m.matrix_world@v.co))[:]))
SK={b:np.array([p for q,p in SK if q==b]) for b in {q for q,_ in SK}}
def lie(fr,n):
    """on the ground with his back, seat or hands he lies on it: neither above nor in it"""
    low=np.array([min(float((P@np.array(f[b])[2,:3]+f[b].translation.z).min()) for b,P in SK.items() if n not in('rise','down','gk_dive') or not re.search('Hand|Finger|Forearm',b)) for f in fr])+.012;up=-low if n=='rise' else np.maximum(-low,0)
    if n!='rise':up=np.array([up[max(0,i-8):i+9].max() for i in range(len(up))])
    if n.startswith('down') or n=='gk_dive':h=np.array([f['Bip01 Pelvis'].translation.z for f in fr]);w=np.clip((.62-h)/.16,0,1);up=np.where(low<0,-low,-low*w) # once he is down he lies on the grass, not above it
    w=np.hanning(33)[1:-1];w/=w.sum();up=np.convolve(np.pad(up,15,'edge'),w,'valid');print('REAL lies',n,'moved %.3f to %.3f'%(up.min(),up.max()))
    return real.touch_grass([{b:Matrix.Translation((0,0,float(u)))@m for b,m in f.items()} for f,u in zip(fr,up)])
for n,c in {**LOOP,**ONCE,**WARM}.items():
    fr=real.carry(f"{CMU}/{c['f']}"+('' if '.' in c['f'] else '.bvh'),c['a'],c['b'],RW,B,par,hands['open' if n in GK else '_walk' if 'w' in n[:1] else '_run'],c.get('early',0),c.get('effort',0.),n in WARM or n in TRAVEL or n in AIR)
    if n=='thigh':fr=quick.skip(fr,30,62,12)
    if n=='chest':fr=quick.skip(fr,106,204,18) # he does not stand and look at the sky
    if n=='chest':quick.FRONT=RW['Bip01 Head'].to_quaternion().inverted()@Vector((0,-1,0));fr=quick.trap(fr,84,par)
    if n in('slide','down','flail','flailb','hop'): # laid along the way he runs, not the way his hips are twisted in the first frame
        d=fr[100]['Bip01 Pelvis'].translation-fr[0]['Bip01 Pelvis'].translation;R0=Matrix.Rotation(-float(np.arctan2(d[0],-d[1])),4,'Z');fr=[{b:R0@m for b,m in f.items()} for f in fr]
    if n in AIR:
        if n=='slide':fr=quick.tempo(fr,[(0,0),(.4,48),(.8,96),(1.05,114),(1.45,140),(1.85,168),(2.2,192),(2.5,len(fr)-1)]) # he slides as he slid; then he has a body to lift
        if n=='down': # he lies there a moment, then over and up through his hands and one knee, as the man on the ground does
            hip=lambda f:(f['Bip01 R Thigh'].translation-f['Bip01 L Thigh'].translation).z;fal=quick.tempo(fr,[(0,0),(.9,108),(1.35,150),(1.75,168)]);gr=UPS;pk=min(range(8,60),key=lambda k:abs(abs(hip(gr[k]))-abs(hip(fal[-1]))));print('DOWN hips',round(hip(fal[-1]),2),'riser',round(hip(gr[pk]),2),'at',pk);gr=gr if hip(gr[pk])*hip(fal[-1])>0 else mirrored(gr,120)[0];fr=quick.onto(fal,gr,len(fal)-44,pk,44)
        if n=='bike':fr=quick.scissor(fr,[(0,0),(.43,.43),(.6,.69),(.87,.71),(1.2,1.2),(2.6,2.6)])
        if n=='rise': # over on to his side as one man did it (his hips would not stand the rest), then up over hands and one knee as another did, mirrored and quicker than he was
            up=real.carry(f'{CMU}/114_02.bvh',600,1310,RW,B,par,hands['_run'],0,0.,True);up,_=mirrored(up,120);up=quick.tempo(up,[(0,0),(.35,75),(.55,125),(.95,245),(1.2,285),(1.5,405),(1.9,480),(2.1,520),(2.65,625),(3.0,690),(3.1,705)])
            fr=quick.onto(fr,up,70,14,40)
            at=np.arange(len(fr));fr,filled=quick.brace(fr,np.interp(at,[0,60,120,200,250,330,370,len(fr)-1],[-5,0,3,5,14,12,5,1]),RW,par);print('RISE back filled out by up to %.0f degrees, the last frame by %.0f'%(filled.max(),filled[-1])) # that man's hips are tipped forward even where he stands
        if n=='rise':UPS=up
        if n=='gk_dive': # on his side, and up again as the other man gets up
            fr=quick.stretch(quick.dive(fr,32,50,56,44,88.,.17),24,52,36,1.,82);gr=UPS;s=lambda f:(f['Bip01 R Thigh'].translation-f['Bip01 L Thigh'].translation).z
            print('DIVE hips',round(s(fr[-1]),2),'riser',round(s(gr[14]),2));gr=gr if s(gr[14])*s(fr[-1])>0 else mirrored(gr,120)[0];fr=quick.onto(fr,gr,len(fr)-34,14,34)
        if n=='gk_throw': # he does not wait with his arm drawn back; and his arm goes where he faces
            fr=quick.tempo(quick.skip(fr,112,160,16),[(0,0),(.7,100),(1.02,132),(1.95,228)]);R0=Matrix.Rotation(np.radians(-20.),4,'Z');fr=[{b:R0@m for b,m in f.items()} for f in fr]
        if n=='gk_hurl':fr=quick.tempo(fr,[(0,0),(.42,92),(.72,146),(1.5,len(fr)-1)])
        fr=lie(fr,n)
        if n=='rise':fr=quick.palms(fr,RISE_HANDS,RW,SK,.55*(1-quick.ramp(np.arange(len(fr)),330,390)),par)
        if n=='bike':fr=quick.palms(fr,[],RW,SK,.55*quick.ramp(np.arange(len(fr)),130,175),par)
    if n in TRAVEL:fr=quick.stride(fr,*TRAVEL[n])
    if c.get('half'):
        o,_=mirrored(fr,120);fr=ease(fr,o);o,_=mirrored(fr,120);d=fr[-1]['Bip01 Pelvis'].translation-o[0]['Bip01 Pelvis'].translation;d.z=0;fr=fr+[{b:Matrix.Translation(d)@m for b,m in g.items()} for g in o[1:]]
    if n=='kick_wide':fr=quick.wide(fr,.7583)
    if n=='kick_heel':fr=quick.heel(fr,125)
    clips[n]=(fr,120)
print('BACK',*['%s:%.0f..%.0f'%(n,min(x),max(x)) for n,(fr,_) in clips.items() for x in [[quick.back(f,RW)[0] for f in fr[::4]]]])
for n in list(ONCE):clips[n+'_m']=mirrored(*clips[n]);ONCE[n+'_m']=ONCE[n]
for n in list(KICK):KICK[n+'_m']=KICK[n]
CYC=32;OUTFPS=32;sc.render.fps=OUTFPS;poses={}
for n in clips:
    fr,fps=clips[n];N=len(fr);T=(N-1)/fps;loop=n in LOOP;H=np.array([f['Bip01 Pelvis'].translation[:] for f in fr]);v=(H[-1]-H[0])/T;v[2]=0;tm=np.arange(N)/fps
    if loop:road=np.outer(tm,v)+[(H[:,0]-tm*v[0]).mean(),(H[:,1]-tm*v[1]).mean(),0]
    else:road=smooth(H,int(fps*.15)*2+1);road[:,2]=0
    if n in IDLE:road=np.tile([H[:,0].mean(),H[:,1].mean(),0],(N,1))
    face=np.zeros(N) # which way his body faces, left positive: where he travels if he runs, where his hips point if he turns on the spot
    if n in TURN or n.startswith(('drag','step','roll')):
        f=np.array([(x['Bip01 Pelvis'].to_quaternion()@RW['Bip01 Pelvis'].to_quaternion().inverted()@Vector((0,-1,0)))[:] for x in fr]);face=np.unwrap(np.arctan2(f[:,0],-f[:,1]));face=smooth(face[:,None],9)[:,0];face-=face[0]
    if n.startswith('rise'): # his heading, once he is up far enough to have one
        l=np.array([(f['Bip01 L Thigh'].translation-f['Bip01 R Thigh'].translation)[:] for f in fr]);face=np.unwrap(np.arctan2(l[:,1],l[:,0]));u=np.clip((H[:,2]-.45)/.4,0,1);u=np.maximum.accumulate(u);u=u*u*(3-2*u);face=smooth((face*u)[:,None],37)[:,0];face-=face[0];print('RISE turns',np.degrees(face[-1]).round())
    if n.removesuffix('_m') in('down','gk_dive','slide'): # the same for a man who went down first: from where he lies on
        l=np.array([(f['Bip01 L Thigh'].translation-f['Bip01 R Thigh'].translation)[:] for f in fr]);face=np.unwrap(np.arctan2(l[:,1],l[:,0]));face-=2*np.pi*np.round(face[-1]/2/np.pi);lo=int(np.argmin(H[:,2]));lo=max(lo,int((1.75 if n[:4]=='down' else 1.0)*fps));u=np.clip((H[:,2]-.45)/.4,0,1);u[:lo]=0;u=np.maximum.accumulate(u);u[-1]=max(u[-1],.98);u/=u[-1];u=u*u*(3-2*u);face=smooth((face*u)[:,None],37)[:,0];print('STANDS UP',n,'turned by',np.degrees(face[-1]).round())
    if n.startswith('gk_throw'): # the ball gone, he faces where his step has turned him
        l=np.array([(f['Bip01 L Thigh'].translation-f['Bip01 R Thigh'].translation)[:] for f in fr]);w=np.unwrap(np.arctan2(l[:,1],l[:,0]));w-=2*np.pi*np.round(w[-1]/2/np.pi);u=np.clip((np.arange(N)/fps-1.1)/.7,0,1);face=w[-1]*u*u*(3-2*u);print('REAL throw turns him',np.degrees(w[-1]).round())
    if n.startswith('cut'):
        g=np.gradient(road,axis=0);face=smooth(np.unwrap(np.arctan2(g[:,0],-g[:,1]))[:,None],37)[:,0];face-=face[0]
    TO=np.array([[(lambda v:(v[0],-v[1],v[2]))(Matrix.Rotation(-face[k],4,'Z')@(f[f'Bip01 {x} Toe0'].translation-Vector(road[k]))) for x in 'LR'] for k,f in enumerate(fr)]) # toes seen from the man: to his left, ahead, up
    Q=np.zeros((N,len(B),4));L=np.zeros((N,len(B),3))
    for k,f in enumerate(fr):
        for i,b in enumerate(B):
            p=par[b];loc=(rest[p].inverted()@rest[b]).inverted()@(f[p].inverted()@f[b]) if p else rest[b].inverted()@(Wi@(Matrix.Rotation(-face[k],4,'Z')@Matrix.Translation(-Vector(road[k]))@f[b]))
            q=loc.to_quaternion();Q[k,i]=q[:];L[k,i]=loc.translation[:]
            if k and (Q[k,i]*Q[k-1,i]).sum()<0:Q[k,i]*=-1
    if loop: # one stride pair = one second, starting where the left foot is furthest forward; the seam is closed over the whole stride
        for X in (Q,L):
            E=X[0]*(np.sign((X[0]*X[-1]).sum(-1,keepdims=True)) if X is Q else 1)-X[-1];X+=np.arange(N)[:,None,None]/(N-1)*E
        fy=np.array([-(f['Bip01 L Foot'].translation[1]-f['Bip01 R Foot'].translation[1]) for f in fr])[:-1];s0=float(np.argmax(fy));print(n,'seam',round(float(np.abs(E).max()),4))
        t=(s0+np.arange(CYC+1)/CYC*(N-1))%(N-1);W3=lambda X:np.concatenate([X[-3:-1],X,X[1:3]])
        sg=np.sign((Q[0]*Q[-1]).sum(-1,keepdims=True));q3=np.concatenate([Q[-3:-1]*sg,Q,Q[1:3]*sg]);Q=curve(q3,t+2);L=curve(W3(L),t+2);TO[-1]=TO[0];TO=curve(W3(TO),t+2)
    else:
        t=np.arange(0,int(T*OUTFPS)+1)/OUTFPS*fps;Q=curve(Q,t);L=curve(L,t);TO=curve(TO,t);road=curve(road,t);face=curve(face,t)
    Q/=np.linalg.norm(Q,axis=-1,keepdims=True)
    for k in range(1,len(Q)):Q[k]*=np.where((Q[k]*Q[k-1]).sum(-1,keepdims=True)<0,-1,1)
    poses[n]=Q;act=bpy.data.actions.new(n);a.animation_data.action=act
    for k in range(len(Q)):
        for i,b in enumerate(B):
            pb=a.pose.bones[b];pb.rotation_quaternion=Q[k,i];pb.keyframe_insert('rotation_quaternion',frame=k)
            if not par[b]:pb.location=L[k,i];pb.keyframe_insert('location',frame=k)
    meta[n]=dict(length=round(T,4),speed=round(float(np.hypot(*v[:2])),3),stride=round(float(np.hypot(*v[:2])*T),4),loop=loop)
    if n not in IDLE:meta[n]['toe']=[[[round(float(c),3) for c in q[i]] for q in TO] for i in (0,1)]
    if n.startswith('gk'):meta[n]['hand']=[[[round(float(c),3) for c in (lambda v:(v[0],-v[1],v[2]))(Matrix.Rotation(-float(np.interp(k/fps*OUTFPS,np.arange(len(face)),face)),4,'Z')@(fr[min(int(round(k)),N-1)][f'Bip01 {x} Finger2'].translation-Vector([float(np.interp(k/fps*OUTFPS,np.arange(len(road)),road[:,0])),float(np.interp(k/fps*OUTFPS,np.arange(len(road)),road[:,1])),0])))] for k in np.arange(int(T*OUTFPS)+1)/OUTFPS*fps] for x in 'LR'] # his palms
    if n in KICK: # the strike: when the boot is fastest, which way it sends the ball, and where the middle of the ball then is
        x='L' if n.endswith('_m') else 'R';tp=np.array([f[f'Bip01 {x} Toe0'].translation[:] for f in fr]);an=np.array([f[f'Bip01 {x} Foot'].translation[:] for f in fr]);v=np.gradient(smooth(tp,9),axis=0)*fps;v[:,2]=0;sp=np.linalg.norm(v,axis=1);k=int(sp.argmax());d=v[k]/sp[k]
        if 'heel' in n:v=np.gradient(smooth(an,9),axis=0)*fps;v[:,2]=0;sp=np.where(np.abs(np.arange(N)/fps-.5)<.12,v[:,1],0);k=int(sp.argmax());sp=np.linalg.norm(v,axis=1);d=v[k]/sp[k]
        c=an[k]+d*.17 if 'heel' in n else tp[k]*.55+an[k]*.45+d*.165;r0=np.array([np.interp(k/fps*OUTFPS,np.arange(len(road)),road[:,j]) for j in (0,1)])
        meta[n].update(hit=round(k/fps,4),foot=0 if x=='L' else 1,aim=round(float(np.arctan2(d[0],-d[1])),4),speed_hit=round(float(sp[k]),2),spot=[round(float(c[0]-r0[0]),3),round(float(tp[k,2]),3),round(float(-(c[1]-r0[1])),3)]);print('KICK',n,{q:meta[n][q] for q in('hit','foot','aim','speed_hit','spot')})
    if n.startswith('thigh'): # where the ball lies on his thigh when that is highest, and which way it then rolls off
        x='L' if n.endswith('_m') else 'R';th=np.array([f[f'Bip01 {x} Thigh'].translation[:] for f in fr]);kn=np.array([f[f'Bip01 {x} Calf'].translation[:] for f in fr]);k=int(kn[:80,2].argmax());d=kn[k]-th[k];d/=np.linalg.norm(d);u=np.array([0,0,1.])-d[2]*d;u/=np.linalg.norm(u);c=th[k]*.38+kn[k]*.62+u*.195
    if n.startswith('bike'): # the strike: the boot is over his head and moves backwards
        x='L' if n.endswith('_m') else 'R';tp=np.array([f[f'Bip01 {x} Toe0'].translation[:] for f in fr]);an=np.array([f[f'Bip01 {x} Foot'].translation[:] for f in fr]);v=np.gradient(smooth(tp,9),axis=0)*fps;k=int(np.where(tp[:,2]>1.45,v[:,1]-np.abs(v[:,2]),-9).argmax());d=v[k]/np.linalg.norm(v[k]);c=tp[k]*.55+an[k]*.45+d*.165;meta[n].update(aim=round(float(np.arctan2(d[0],-d[1])),4),speed_hit=round(float(np.linalg.norm(v[k])),2))
    if n.removesuffix('_m') in BODYHIT: # where the ball meets his chest or forehead: on his skin, its own radius off it
        x=n.removesuffix('_m');k=round(BODYHIT[x]*fps);f=fr[k];P0=lambda b:np.array(f['Bip01 '+b].translation[:]);l=P0('L Thigh')-P0('R Thigh');fw=np.array([l[1],-l[0],0]);fw/=np.linalg.norm(fw)
        p0=(P0('Spine2')*.9+P0('Neck')*.1) if x=='chest' else P0('Head');u=P0('Neck')-P0('Spine2') if x=='chest' else P0('Head')-P0('Neck');u/=np.linalg.norm(u);g=fw-(fw@u)*u;g/=np.linalg.norm(g);d=g if x=='chest' else g*.5+u*.87 if x=='head' else g*.75+u*.66;d/=np.linalg.norm(d)
        S=np.vstack([P@np.array(f[b])[:3,:3].T+np.array(f[b].translation[:]) for b,P in SK.items() if ('Spine' in b if x=='chest' else 'Head' in b)])-p0;t=S@d;near=np.linalg.norm(S-np.outer(t,d),axis=1)<(.09 if x=='chest' else .07);skin=float(t[near].max());c=p0+d*(skin+.11);print('BODYHIT',n,'skin',round(skin,3),'dir',d.round(2))
    if n.startswith('volley'): # met with the laces while the boot is still rising
        x='L' if n.endswith('_m') else 'R';tp=np.array([f[f'Bip01 {x} Toe0'].translation[:] for f in fr]);an=np.array([f[f'Bip01 {x} Foot'].translation[:] for f in fr]);v=np.gradient(smooth(tp,9),axis=0)*fps;k=int(np.where((tp[:,2]>.27)&(v[:,2]>0),np.hypot(v[:,0],v[:,1]),0).argmax());d=v[k]/np.linalg.norm(v[k]);c=tp[k]*.55+an[k]*.45+d*.165;meta[n].update(aim=round(float(np.arctan2(d[0],-d[1])),4),speed_hit=round(float(np.linalg.norm(v[k])),2))
    if n.removesuffix('_m') in ('thigh','bike','chest','head','nod','volley'):
        r0=[np.interp(k/fps*OUTFPS,np.arange(len(road)),road[:,j]) for j in (0,1)];meta[n].update(hit=round(k/fps,4),foot=0 if n.endswith('_m') else 1,spot=[round(float(c[0]-r0[0]),3),round(float(c[2]),3),round(float(-(c[1]-r0[1])),3)]);print('AIR',n,{q:meta[n].get(q) for q in('hit','aim','speed_hit','spot')})
    if 'again' in WARM.get(n,{}):meta[n]['again']=[round((x-WARM[n]['a'])/120,4) for x in WARM[n]['again']]
    if n in PACE:meta[n]['speed'],meta[n]['stride']=PACE[n]
    if n in ONCE or n in TURN or n in WARM:meta[n]['face']=[round(float(x),4) for x in face];meta[n]['road']=[round(float(-(y-road[0,1])),4) for y in road[:,1]];meta[n]['side']=[round(float(x-road[0,0]),4) for x in road[:,0]]
    tr=a.animation_data.nla_tracks.new();tr.name=n;tr.strips.new(n,0,act).name=n;a.animation_data.action=None
    print('CLIP',n,len(Q),'keys',meta[n]['speed'],'m/s stride',meta[n]['stride'],flush=True)
# where each start/stop meets the strides: nearest speed and point of the stride
C=[i for i,b in enumerate(B) if any(x in b for x in('Thigh','Calf','Foot','UpperArm','Forearm','Spine'))]
for n in ([] if JUST else ONCE): # (what is packed by itself never runs into or out of a stride)
    for end,k in (('from',0),('to',-1)):
        best=min((float((1-np.abs((poses[m][j][C]*poses[n][k][C]).sum(-1))).mean()),m,j/CYC) for m in LOOP for j in range(CYC));meta[n][end]=[best[1],round(best[2],3),round(best[0],4)]
    D=np.array([[(1-np.abs((poses[m][j][C]*q[C]).sum(-1))).mean() for j in range(CYC)] for m in ('run',) for q in poses[n]]);meta[n]['meets']=[round(int(x)/CYC,3) for x in D.argmin(1)];meta[n]['off']=[round(float(x),4) for x in D.min(1)]
    r=np.diff(meta[n]['road'])*OUTFPS;w=np.hypot(r,np.diff(meta[n]['side'])*OUTFPS);meta[n]['pace']=[round(float(x),2) for x in w]+[round(float(w[-1]),2)];print('MEET',n,meta[n]['from'],meta[n]['to'],'speeds',w[::4].round(1),'face',np.degrees(meta[n]['face'][::4]).round(),'phase',meta[n]['meets'][::4],'off',meta[n]['off'][::4])
bpy.ops.export_scene.gltf(filepath=OUT+('/joy.glb' if JUST else '/runner.glb'),export_format='GLB',export_animation_mode='NLA_TRACKS',export_image_format='NONE',export_force_sampling=True,export_optimize_animation_size=False,export_yup=True)
json.dump(meta,open(OUT+('/joy.json' if JUST else '/clips.json'),'w'))
