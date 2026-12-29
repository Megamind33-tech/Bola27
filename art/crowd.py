# Crowd card atlas. CC0 MakeHuman base body, posed by linear skinning, dressed by region, lit in Cycles.
# R = shirt light, G = skin light, B = hair and trousers light, A = coverage. 16 cells, 8 x 2, each 1.2 x 2.4 m.
from build import *
import numpy as np
D='mh/';vs=[];faces=[];grp=''
for l in open(D+'base.obj'):
    if l.startswith('v '):vs.append([float(x) for x in l.split()[1:4]])
    elif l.startswith('g '):grp=l[2:].strip()
    elif l.startswith('f ') and grp in('body','helper-hair'):faces.append((grp,[int(t.split('/')[0])-1 for t in l.split()[1:]]))
P=np.array(vs)*.1;P[:,1]-=P[:13380,1].min()
sk=json.load(open(D+'default.mhskel'));W=json.load(open(D+'default_weights.mhw'))['weights'];J={k:P[v].mean(0) for k,v in sk['joints'].items()}
bones=sk['bones'];names=list(bones);ix={n:i for i,n in enumerate(names)}
A=np.zeros((len(P),len(names)))
for b,l in W.items():
    if b in ix:
        for v,w in l:A[v,ix[b]]+=w
A/=np.maximum(A.sum(1,keepdims=True),1e-6)
def order():
    o=[];seen=set()
    while len(o)<len(names):
        for n in names:
            p=bones[n]['parent']
            if n not in seen and (not p or p in seen):o.append(n);seen.add(n)
    return o
OR=order()
def rot(ax,a):
    ax=np.array(ax,float);ax/=np.linalg.norm(ax);K=np.array([[0,-ax[2],ax[1]],[ax[2],0,-ax[0]],[-ax[1],ax[0],0]]);return np.eye(3)+np.sin(a)*K+(1-np.cos(a))*K@K
def align(a,b):
    a=a/np.linalg.norm(a);b=np.array(b,float);b/=np.linalg.norm(b);c=np.cross(a,b);s=np.linalg.norm(c)
    return np.eye(3) if s<1e-6 else rot(c,np.arctan2(s,a@b))
def pose(t): # t: bone -> target world direction of the limb segment, or ('r',axis,deg)
    M={}
    for n in OR:
        b=bones[n];h=J[b['head']];q=J[b['tail']];p=b['parent'];pm=M[p] if p else np.eye(4)
        R=np.eye(3)
        if n in t:
            v=t[n]
            if v[0]=='r':R=rot(v[1],math.radians(v[2]))
            else:
                end=J[bones[SEG[n]]['tail']];R=pm[:3,:3].T@align(pm[:3,:3]@(end-h),v)@pm[:3,:3]
        L=np.eye(4);L[:3,:3]=R;L[:3,3]=h-R@h;M[n]=pm@L
    T=np.stack([M[n] for n in names]);H=np.c_[P,np.ones(len(P))];o=np.einsum('vb,bij,vj->vi',A,T,H)[:,:3]
    z=A.sum(1)<.5;o[z]=(H[z]@M['head'].T)[:,:3];return o
SEG={'upperarm01.L':'upperarm02.L','upperarm01.R':'upperarm02.R','lowerarm01.L':'lowerarm02.L','lowerarm01.R':'lowerarm02.R','upperleg01.L':'upperleg02.L','upperleg01.R':'upperleg02.R','lowerleg01.L':'lowerleg02.L','lowerleg01.R':'lowerleg02.R'}
def arms(ul,ll,ur,lr,**k):
    d={'upperarm01.L':ul,'lowerarm01.L':ll,'upperarm01.R':ur,'lowerarm01.R':lr};d.update({a.replace('_','.'):b for a,b in k.items()});return d
SIT={'upperleg01.L':(.18,-.1,1),'lowerleg01.L':(.02,-1,-.05),'upperleg01.R':(-.18,-.1,1),'lowerleg01.R':(-.02,-1,-.05)}
hd=lambda x,y:{'neck01':('r',(1,0,0),x),'head':('r',(0,1,0),y)}
DN,DR=(.16,-1,.02),(-.16,-1,.02)
POSES=[arms((.45,1,.1),(.18,1,.1),(-.45,1,.1),(-.18,1,.1)),arms((.35,-.75,.5),(-.45,.45,.8),(-.35,-.75,.5),(.45,.45,.8)),arms(DN,(.05,-1,.25),DR,(-.05,-1,.25)),
 arms((.75,.75,.1),(.15,1,.05),(-.75,.75,.1),(-.15,1,.05)),arms((.25,-.9,.35),(-.9,.05,.5),(-.25,-.9,.35),(.9,-.02,.5)),arms((.3,-.6,.7),(-.3,.8,.5),DR,(-.05,-1,.2)),
 arms((.4,1,.25),(0,1,.1),DR,(.4,-.2,.8)),arms((.75,-.55,.1),(-.55,-.6,.4),(-.75,-.55,.1),(.55,-.6,.4))]
POSES+=[{**arms((.2,-.85,.5),(-.1,-.35,1),(-.2,-.85,.5),(.1,-.35,1)),**SIT},{**arms((.3,-.7,.6),(-.5,.4,.7),(-.3,-.7,.6),(.5,.4,.7)),**SIT},{**arms((.25,-.9,.35),(-.9,.05,.5),(-.25,-.9,.35),(.9,-.02,.5)),**SIT},{**arms((.4,1,.2),(.1,1,.1),(-.4,1,.2),(-.1,1,.1)),**SIT}]
POSES+=[POSES[0],POSES[1],POSES[4],POSES[8]]
YAW=[0,12,-10,0,8,-14,6,-6,5,-8,10,0,-12,15,-15,-10];HAIR=[0,1,0,1,0,0,1,0,1,0,0,1,1,0,1,0]
clear();mats={}
for n,c in(('s',(1,0,0)),('k',(0,1,0)),('h',(0,0,1))):
    m=bpy.data.materials.new(n);m.use_nodes=True;p=m.node_tree.nodes['Principled BSDF'];p.inputs[0].default_value=(*c,1);p.inputs['Roughness'].default_value=.85;p.inputs['Specular IOR Level'].default_value=0;mats[n]=m
reg=np.zeros(len(P),int) # 0 shirt 1 skin 2 trousers/hair
dom=A.argmax(1)
for i,n in enumerate(names):
    k=0
    if any(q in n for q in('leg','foot','toe','pelvis','hip')):k=2
    if any(q in n for q in('head','neck','lowerarm','wrist','finger','metacarpal','jaw','eye','orbic','oris','levator','temporal','risorius','orbic','special','tongue')):k=1
    reg[dom==i]=k
arm=np.array([any(q in names[d] for q in('arm','wrist','finger','metac','hand')) for d in dom]);hipy=J[bones['upperleg01.L']['head']][1];reg[(P[:,1]<hipy+.03)&~arm]=2
eye=np.array(['eye' in names[d] or 'orbic' in names[d] for d in dom])
hz=J[bones['head']['head']];reg[(reg==0)&(P[:,1]>hz[1]+.03)]=2;head=(P[:,1]>hz[1]+.02)&(reg==1);top=P[:13380,1].max()
hairline=head&((P[:,1]>top-.055)|((P[:,2]<hz[2]+.015)&(P[:,1]>top-.17)));reg[hairline]=2
col=bpy.context.scene.collection
for c in range(16):
    o=pose({**POSES[c],**hd(-4+(c*5)%9,(c*37)%40-20)})
    if c>=8 and c not in(12,13,14):o[:,1]-=o[:13380,1][A[:13380,ix['spine05']]>.3].min()-.44 if 'spine05' in ix else 0
    fs=[];mi=[]
    for g,f in faces:
        if g=='helper-hair' and (not HAIR[c] or P[f][:,2].mean()>hz[2]+.035 and P[f][:,1].mean()<top-.05):continue
        fs.append(f);mi.append(2 if g=='helper-hair' else int(np.bincount(reg[f],minlength=3).argmax()))
    me=bpy.data.meshes.new('p');me.from_pydata([(-x,-z,y) for x,y,z in [(-a,b,d) for a,b,d in o]],[],fs)
    for k in 'skh':me.materials.append(mats[k])
    me.polygons.foreach_set('material_index',mi);me.shade_smooth();me.update()
    # clothes sit off the body with a little fold noise
    q=np.empty(len(me.vertices)*3,'f4');me.vertices.foreach_get('co',q);q=q.reshape(-1,3);nn=np.empty_like(q);me.vertex_normals.foreach_get('vector',nn.reshape(-1))
    off=np.where(reg==0,.022,np.where((reg==2)&~head,.016,np.where(hairline,.012,0)));fold=.006*np.sin(q[:,2]*55+q[:,0]*30+c)*np.sin(q[:,0]*41-q[:,2]*17);q+=nn*(off+fold*(off>.013))[:,None];me.vertices.foreach_set('co',q.ravel());me.update()
    ob=bpy.data.objects.new('p',me);cx,cy=c%8,c//8;ob.location=((cx-3.5)*1.2,cy*0,(1-cy)*2.4+.02);ob.rotation_euler.z=math.radians(YAW[c]);col.objects.link(ob)
    if c in(3,):pass
s=bpy.context.scene;w=bpy.data.worlds.new('w');s.world=w;w.use_nodes=True;w.node_tree.nodes['Background'].inputs[0].default_value=(.42,.42,.42,1)
l=bpy.data.lights.new('k','SUN');l.energy=2.1;l.angle=.6;o=bpy.data.objects.new('k',l);o.rotation_euler=(math.radians(48),0,math.radians(-18));col.objects.link(o)
cd=bpy.data.cameras.new('c');cd.type='ORTHO';cd.ortho_scale=9.6;o=bpy.data.objects.new('c',cd);o.location=(0,-20,2.4);o.rotation_euler=(math.pi/2,0,0);col.objects.link(o);s.camera=o
s.render.engine='CYCLES';s.cycles.samples=40;s.cycles.use_denoising=True;s.render.film_transparent=True;s.view_settings.view_transform='Raw';s.render.resolution_x=2048;s.render.resolution_y=1024;s.render.filepath=os.path.abspath('out/crowd.png');s.render.image_settings.color_mode='RGBA';bpy.ops.render.render(write_still=True)
