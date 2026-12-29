# Builds athlete.glb and its textures from Microsoft Rocketbox (MIT): one footballer body, twelve heads, our recorded clips.
from rig import *
from scipy.spatial.transform import Rotation as Ro
import bpy,struct,glob,json,os
from PIL import Image,ImageDraw,ImageFont,ImageFilter
from scipy.spatial import cKDTree
from scipy.ndimage import gaussian_filter1d,gaussian_filter as gf
from mathutils.bvhtree import BVHTree
from mathutils import Vector
RB='/home/user/microsoft/microsoft-rocketbox/Assets/Avatars/';G='/home/user/Bola27/game/assets/athlete/';os.makedirs(G,exist_ok=True)
MHH=H.copy();MHSO=(V[SO].copy(),A[SO].copy())
def mapb(n):
    n=n.replace('Bip01 ','');s='.L' if n[:2]=='L ' else '.R' if n[:2]=='R ' else ''
    if s:
        k=n[2:];return next((v for q,v in(('Clavicle','clav'),('UpperArm','uparm'),('Forearm','loarm'),('Hand','hand'),('Finger','hand'),('Thigh','thigh'),('Calf','shin'),('Foot','foot'),('Toe','toe')) if k.startswith(q)),'hips')+s
    return {'Pelvis':'hips','Spine':'spine','Spine1':'spine','Spine2':'chest','Neck':'neck'}.get(n,'head')
fz=lambda v:np.stack([v[...,0],v[...,2],-v[...,1]],-1)
def load(p,curl=True):
    n=p.split('/')[1];bpy.ops.wm.read_factory_settings(use_empty=True);bpy.ops.import_scene.fbx(filepath=f'{RB}{p}/Export/{n}.fbx');o=[o for o in bpy.context.scene.objects if o.type=='MESH'][0];a=o.find_armature()
    B_={b.name:(fz(np.array(a.matrix_world@b.head_local)),b.parent and b.parent.name) for b in a.data.bones};me=o.data;P=fz(np.array([o.matrix_world@v.co for v in me.vertices]));R3=np.array(o.matrix_world.to_3x3().normalized())
    gn=[g.name for g in o.vertex_groups];WB=np.zeros((len(P),len(gn)))
    for v in me.vertices:
        for g in v.groups:WB[v.index,g.group]=g.weight
    WB/=np.maximum(WB.sum(1,keepdims=True),1e-9);me.calc_loop_triangles();cn=fz(np.array([R3@np.array(c.vector) for c in me.corner_normals]));uv=np.array([u.uv[:] for u in me.uv_layers[0].data]);uv[:,1]=1-uv[:,1]
    if curl: # relaxed fingers
        Q=P.copy()
        for s in 'LR':
            wr=B_[f'Bip01 {s} Hand'][0];k1=B_[f'Bip01 {s} Finger1'][0];k4=B_[f'Bip01 {s} Finger4'][0];pn=np.cross(k1-wr,k4-wr);pn/=np.linalg.norm(pn);tip=B_[f'Bip01 {s} Finger22'][0]-B_[f'Bip01 {s} Finger2'][0];th=B_[f'Bip01 {s} Finger02'][0]-wr;pn*=np.sign(pn@th) or 1
            for f in range(1,5):
                M=np.eye(3);T=np.zeros(3)
                for i,j_ in enumerate(('','1','2')):
                    nm=f'Bip01 {s} Finger{f}{j_}';h=B_[nm][0];d=B_[f'Bip01 {s} Finger{f}2'][0]-B_[f'Bip01 {s} Finger{f}'][0];ax=np.cross(d,pn);ax/=np.linalg.norm(ax);R_=Ro.from_rotvec(ax*np.radians((14,26,18)[i]+(f-1)*4)).as_matrix();T=M@(h-R_@h)+T;M=M@R_
                    if nm in gn:Q+=WB[:,gn.index(nm)][:,None]*(P@M.T+T-P)
        P=Q
    if not curl: # match face: brows drawn in, lids lowered a little, instead of the wide neutral stare
        for q,o_ in dict(MMiddleEyebrow=(0,-.0022,.0006),LInnerEyebrow=(-.0010,-.0030,.0008),RInnerEyebrow=(.0010,-.0030,.0008),LOuterEyebrow=(0,-.0008,0),ROuterEyebrow=(0,-.0008,0),LEyeBlinkTop=(0,-.0030,.0004),REyeBlinkTop=(0,-.0030,.0004),LEyeBlinkBottom=(0,.0010,.0002),REyeBlinkBottom=(0,.0010,.0002)).items():
            if 'Bip01 '+q in gn:P=P+WB[:,gn.index('Bip01 '+q)][:,None]*np.array(o_)
    w=np.zeros((len(P),len(BN)))
    for i,nm in enumerate(gn):w[:,IX[mapb(nm)]]+=WB[:,i]
    out={}
    for m,mt in enumerate(me.materials):
        L=np.array([t.loops[:] for t in me.loop_triangles if t.material_index==m]);vi=np.array([l.vertex_index for l in me.loops])[L].reshape(-1);key=np.c_[vi,np.round(uv[L.reshape(-1)]*8192),np.round(cn[L.reshape(-1)]*50)].astype(np.int64);_,f,inv=np.unique(key,axis=0,return_index=True,return_inverse=True);src=vi[f];lo=L.reshape(-1)[f]
        out[mt.name.split('_')[1].split('.')[0]]=dict(p=P[src],n=cn[lo],uv=uv[lo],w=w[src],t=inv.reshape(-1,3),src=src)
    return out,B_
body,BB=load('Professions/Sports_Male_02');names={mapb(k):None for k in BB}
for n in BN: # joints of the new body
    b=n[:-2] if n[-2:] in('.L','.R') else n;s=n[-1]+' ' if b!=n else '';H[IX[n]]=BB['Bip01 '+s+{'hips':'Pelvis','spine':'Spine','chest':'Spine2','neck':'Neck','head':'Head','clav':'Clavicle','uparm':'UpperArm','loarm':'Forearm','hand':'Hand','thigh':'Thigh','shin':'Calf','foot':'Foot','toe':'Toe0'}[b]][0]
for s in('.L','.R'):H[IX['toe'+s]][1]=.02
parts=[dict(name='Body',**body['body'])]
HEADS=['Professions/Sports_Male_02','Professions/Sports_Male_03','Professions/Sports_Male_01','Professions/Sports_Male_04']+['Adults/Male_Adult_'+x for x in('12','04','07','10','11','16','20','01')]
TONE=[]
LEN=[.55,.8,.5,.45,.9,.75,.6,.5,.45,.6,.5,.45] # hair length against 14 mm
HAIR=[];SKIN=[];HIDE=[];EARS=[];PHOTO=[]
def hairmap(i,im): # R hair length, G stubble, B density. Density fades out past the hairline and length only grows in behind it, as real hair does
    L_=lin(np.array(im.resize((1024,1024),Image.LANCZOS)));a=np.log(L_+.004);h=np.median(a[90:240,130:270].reshape(-1,3),0);k=np.median(a[300:360,420:470].reshape(-1,3),0);d=h-k;t=gf(((a-k)@d)/(d@d),3);m=np.clip((t-.38)/.3,0,1);SKIN.append(np.median(L_[300:360,420:470].reshape(-1,3),0).round(4).tolist());HAIR.append(np.median(L_[90:240,130:270].reshape(-1,3),0).round(4).tolist())
    y,x=np.mgrid[:1024,:1024]/1024.;u=np.abs(x-.5);top=np.interp(u,[0,.09,.15,.17,.19,.24,.5],[.150,.165,.215,.31,.33,.33,.42]);scalp=(y<top)*1.;m=np.where((u>.2)|(y<.10),np.maximum(m,scalp),m)
    line=np.interp(u,[0,.08,.115,.14,.155,.175,.20,.24,.5],[.128,.130,.142,.168,.225,.262,.30,.33,.40] if i==4 else [.112,.118,.135,.165,.225,.262,.30,.33,.40]);wob=gf(np.random.default_rng(i).normal(size=(1024,1024)),14);line=line+wob/wob.std()*.0045
    s0=np.maximum(m*scalp,(y<line)*1.);c=.232-.03*np.clip((y-.30)/.09,0,1);burn=np.exp(-((u-(c-.028))/.013)**4)*np.clip((.398-y)/.05,0,1)*(y>.26);ear=np.exp(-(((u-.255)/.042)**2+((y-.355)/.06)**2)*1.2);s0=np.maximum(s0,burn*.8)*np.clip(1-1.7*ear,0,1)
    den=np.clip(gf(s0,9)*1.2-.06,0,1);fade=np.clip((.385-y)/.20,0,1)**.8;r=np.clip(gf(s0,15)*2-1,0,1)**.75*(.10+.90*fade);g=m*(1-np.clip(den*2,0,1))*(y>.33)*(y<.60)*(u<.24)
    # second style: skin fade. A hides the photographed hair, B grades stubble up the sides, R leaves length only on top
    S_=lambda v:np.clip(v,0,1)**2*(3-2*np.clip(v,0,1));back=.045*S_((u-.30)/.12);ln=line-wob/wob.std()*.0035;f0=(y<ln)*1.;hide=np.clip(gf(np.maximum(s0,f0),9)*2.6,0,1)
    fden=gf(f0,3.5)*(.02+.98*S_((.345+back-y)/.13))*np.clip(1-1.7*ear,0,1);fr=np.clip(gf(f0,11)*2-1,0,1)**.6*S_((.262+back-y)/.12);fden=np.where(u<.165,gf(f0,3.5),fden)
    if i==1: # this head keeps its crown and two hair strips on separate patches low in the texture
        c_=((x>.725)&(y>.62)&(y<.985))|((x>.445)&(x<.74)&(y>.85))|(np.array(__import__('PIL.ImageDraw',fromlist=['x']) and (lambda I:(__import__('PIL.ImageDraw',fromlist=['x']).Draw(I).polygon([(168,662),(378,828),(334,922),(116,734)],fill=1),I)[1])(Image.new('L',(1024,1024))))>0);r=np.where(c_,1.,r);den=np.where(c_,1.,den);g=g*(1-c_)
    if i==1:hide=np.where(c_,1.,hide);fden=np.where(c_,1.,fden);fr=np.where(c_,1.,fr)
    HIDE.append(hide);PHOTO.append((s0,L_));EARS.append((np.clip(1-1.7*ear,0,1)*(y<.6) if i!=1 else np.where(c_,1.,np.clip(1-1.7*ear,0,1)),g*(1-hide)))
    Image.fromarray((np.clip(np.stack([r,g,den],-1),0,1)*255).astype('u1')).save(G+f'hair_{i}.png')
def skinmap(): # tiling: RG pore and droplet slope, B droplet cover, A strand noise
    rng=np.random.default_rng(4);N=1024;z=np.zeros((N,N));cov=np.zeros((N,N));y,x=np.mgrid[:N,:N]
    for j in range(620):
        cx,cy=rng.random(2)*N;r=rng.choice([2.2,3.2,4.5,6.5,9],p=[.36,.3,.2,.1,.04]);st=1+rng.random()*(1.6 if r>4 else .3);R=int(r*4)+2;yy,xx=np.mgrid[-R:R+1,-R:R+1];a_=rng.normal(0,.25);u=xx*np.cos(a_)+yy*np.sin(a_);v=(yy*np.cos(a_)-xx*np.sin(a_))/st;q=np.sqrt(np.clip(1-(u*u+v*v)/(r*r),0,1))
        iy=(int(cy)+yy)%N;ix=(int(cx)+xx)%N;z[iy,ix]=np.maximum(z[iy,ix],q*r*.55);cov[iy,ix]=np.maximum(cov[iy,ix],q>0)
    n1=rng.normal(size=(N,N));w_=lambda s_:gf(n1,s_,mode='wrap')/gf(n1,s_,mode='wrap').std();pore=np.minimum(w_(2.2),.4)*.35+w_(5)*.25;h=z+pore*(1-cov)
    gx=(np.roll(h,-1,1)-np.roll(h,1,1))/2;gy=(np.roll(h,-1,0)-np.roll(h,1,0))/2;st=gf(rng.normal(size=(N,N)),1.3,mode='wrap');st=np.argsort(np.argsort(st.ravel())).reshape(N,N)/(N*N)
    Image.fromarray((np.clip(np.stack([gx*.42+.5,gy*.42+.5,gf(cov,.7),st],-1),0,1)*255).astype('u1')).save(G+'skin.png')
skinmap()
lin=lambda c:(np.asarray(c,float)/255)**2.2
bt=np.array(Image.open(RB+'Professions/Sports_Male_02/Textures/m301_body_color.tga').convert('RGB'));ref=np.median(lin(bt[1350:1650,120:420]).reshape(-1,3),0)
for i,h in enumerate(HEADS):
    q,_=load(h,False);a=dict(q['head']);keep=a['p'][a['t']][:,:,1].min(1)>1.452;a['t']=a['t'][keep];a['p']=a['p'].copy();lowr=np.clip((1.535-a['p'][:,1])/.05,0,1);c=np.array([0,0,-.012]);a['p'][:,[0,2]]-=(a['p'][:,[0,2]]-c[[0,2]])*(lowr*.045)[:,None];parts.append(dict(name=f'Head{i}',**a))
    T=RB+h+'/Textures/';im=Image.open(glob.glob(T+'*head_color.tga')[0]).convert('RGB');px=lin(np.array(im)[430:900,780:1270]).reshape(-1,3);l=px.sum(1);TONE.append((np.median(px[(l>np.percentile(l,30))],0)/ref).round(3).tolist());im.save(G+f'head_{i}.jpg',quality=91);hairmap(i,im)
    n=Image.open(glob.glob(T+'*head_normal.tga')[0]).convert('RGB')
    n.save(G+f'head_{i}_nor.jpg',quality=92)
    if 'opacity' in q:
        parts.append(dict(name=f'Lock{i}',**q['opacity']));o=np.array(Image.open(glob.glob(T+'*opacity_color.tga')[0]).convert('RGBA'));Image.fromarray(o).resize((512,512),Image.LANCZOS).save(G+f'lock_{i}.png')
# ---- expressions: Rocketbox's own sculpted face shapes, mixed into the few looks a match needs; and the head trimmed to the skull for fades
LR=lambda **k:{f'{n}{x}':v for n,v in k.items() for x in('Left','Right')}
MIX=dict(shout=dict(JawOpen=1.,MouthFunnel=.3,**LR(MouthUpperUp=.35,MouthLowerDown=.45,MouthSmile=.25,BrowDown=.45,EyeSquint=.7,CheekSquint=.5,NoseSneer=.25)),
 smile=dict(AU_06_CheekRaiser=.6,**LR(MouthSmile=.9,BrowOuterUp=.25,EyeSquint=.4,CheekSquint=.4)),
 strain=LR(MouthStretch=.45,MouthUpperUp=.45,MouthLowerDown=.6,BrowDown=.9,EyeSquint=1.,CheekSquint=.8,NoseSneer=.8),
 breathe=dict(JawOpen=.42,MouthFunnel=.25,**LR(MouthLowerDown=.2)),blink=LR(EyeBlink=.74))
HP=[q for q in parts if q['name'][:4]=='Head'];TR=[]
for i,q in enumerate(HP):
    z=np.load(f'out/fk_{i}.npz');q['mo']={}
    for n,m_ in MIX.items():
        d=np.zeros((len(z['_base']),3))
        for k,v in m_.items():d+=v*z[next(x for x in z.files if x==k or x[:3]=='AK_' and x.split('_',2)[2]==k)]
        if n=='smile': # lift the corners themselves: up, out and back into the cheek, lips closed
            for x in('Left','Right'):
                v=np.linalg.norm(z[next(k for k in z.files if k.endswith('MouthSmile'+x))],axis=1);w=np.where(v>.8*v.max(),v,0);c_=(z['_base']*w[:,None]).sum(0)/w.sum();r_=np.linalg.norm((z['_base']-c_)*[1,1.3,.6],axis=1);d+=np.exp(-(r_/.016)**2)[:,None]*np.array([np.sign(c_[0])*.0022,.0040,-.0024])
        q['mo'][n]=d[q['src']]
    ey=q['p'][np.hypot(q['uv'][:,0]-.262,q['uv'][:,1]-.932)<.06].mean(0);q['c']=np.array([0,ey[1]+.035,ey[2]-.092]);TR.append(BVHTree.FromPolygons([tuple(x) for x in q['p']],[tuple(map(int,x)) for x in q['t']]))
from scipy.ndimage import distance_transform_edt
def fademap(i,q): # hairline and fade laid out on the skull itself (metres and angles), then written into the texture
    Q=np.full((1024,1024,3),np.nan);uvp=q['uv']*1024
    for t_ in q['t']:
        A_=uvp[t_];lo=np.maximum(np.floor(A_.min(0)).astype(int),0);hi=np.minimum(np.ceil(A_.max(0)).astype(int)+1,1024)
        if (hi<=lo).any():continue
        yy_,xx_=np.mgrid[lo[1]:hi[1],lo[0]:hi[0]]+.5;e1,e2=A_[1]-A_[0],A_[2]-A_[0];D_=e1[0]*e2[1]-e1[1]*e2[0]
        if abs(D_)<1e-9:continue
        u1=((xx_-A_[0,0])*e2[1]-(yy_-A_[0,1])*e2[0])/D_;u2=((yy_-A_[0,1])*e1[0]-(xx_-A_[0,0])*e1[1])/D_;k_=(u1>-.02)&(u2>-.02)&(u1+u2<1.02);pp=q['p'][t_];Q[lo[1]:hi[1],lo[0]:hi[0]][k_]=(pp[0]+u1[...,None]*(pp[1]-pp[0])+u2[...,None]*(pp[2]-pp[0]))[k_]
    ix=distance_transform_edt(np.isnan(Q[...,0]),return_distances=False,return_indices=True);Q=Q[ix[0],ix[1]]-q['c'];hgt=Q[...,1];az=np.degrees(np.abs(np.arctan2(Q[...,0],Q[...,2])));el=np.degrees(np.arctan2(hgt,np.hypot(Q[...,0],Q[...,2])))
    nz=gf(np.random.default_rng(40+i).normal(size=(1024,1024)),6);nz/=nz.std();S_=lambda v:np.clip(v,0,1)**2*(3-2*np.clip(v,0,1))
    f0=np.clip((el-np.interp(az,[0,20,38,48,56,62,70,180],[30,30,28,21,9,-6,-30,-90])+nz*.7)/4.0+.5,0,1);bk=.022*S_((az-95)/45);y_=np.mgrid[:1024,:1024][0]/1024.;ph,L_=PHOTO[i];big=np.clip(gf(ph,3)*1.6-.3,0,1)*S_((hgt+.022)/.02)*S_((85-az)/15) if i in(1,5) else 0*hgt;f0=np.maximum(f0,big)
    ok=EARS[i][0]*((y_<.6) if i!=1 else 1);den=np.maximum(f0*np.clip((hgt+.034+bk+nz*.0006)/.088,0,1)**1.25,big)*ok;ln_=f0**2*S_((hgt-.012+bk)/.085)*ok
    HIDE[i]=np.maximum(HIDE[i],np.clip(gf(f0,4)*1.5,0,1)*S_((hgt+.05+bk)/.03)*ok)
    HIDE[i]=np.maximum(HIDE[i],S_((az-92)/12)*S_((hgt+.150)/.03)*ok)
    lum=L_.sum(2);md=np.median(lum[300:360,420:470]);wt=(1-HIDE[i])**4*(np.abs(np.log(lum/md+1e-3))<.45)*(y_<.56)+1e-6;fill_=np.stack([gf(L_[...,k]*wt,34)/gf(wt,34) for k in range(3)],-1);Image.fromarray((np.clip(fill_,0,1)**(1/2.2)*255).astype('u1')).resize((128,128),Image.LANCZOS).save(G+f'bare_{i}.png')
    Image.fromarray((np.clip(np.stack([ln_,EARS[i][1]*(1-HIDE[i]),den,HIDE[i]],-1),0,1)*255).astype('u1')).resize((512,512),Image.LANCZOS).save(G+f'fade_{i}.png')
for i,q in enumerate(HP):fademap(i,q)
for i,q in enumerate(HP):
    d=q['p']-q['c'];r_=np.linalg.norm(d,axis=1);d/=r_[:,None];px=(np.clip(q['uv'],0,.999)*1024).astype(int);mk=HIDE[i][px[:,1],px[:,0]];mk[q['p'][:,1]<q['c'][1]-(.19 if i==1 else .10)]=0;t_=r_.copy()
    for v in np.nonzero(mk>.02)[0]:
        R=[]
        for k,o_ in enumerate(HP):
            h_=TR[k].ray_cast(Vector(o_['c']+d[v]*.4),Vector(-d[v]),.4)
            if h_[0] is not None:R.append(.4-h_[3])
        t_[v]=min(r_[v],np.percentile(R,12)-.001)
    cut=(t_-r_)*mk;u_,iv=np.unique(np.round(q['p'],4),axis=0,return_inverse=True);iv=iv.ravel();cn_=np.bincount(iv);c1=np.bincount(iv,cut)/cn_;E_=np.unique(np.sort(np.concatenate([iv[q['t']][:,[0,1]],iv[q['t']][:,[1,2]],iv[q['t']][:,[2,0]]]),1),axis=0);dg=np.bincount(E_.ravel(),minlength=len(u_))
    for _ in range(6):c1=.5*c1+.5*(np.bincount(E_[:,0],c1[E_[:,1]],len(u_))+np.bincount(E_[:,1],c1[E_[:,0]],len(u_)))/np.maximum(dg,1)
    mv=np.bincount(iv,mk)/cn_;c1*=np.clip(mv*3,0,1);q['mo']['cut']=d*c1[iv][:,None];print('cut',i,round(float(c1.min())*1000,1),'mm')
# ---- kit artwork over the photographed cloth
def fill(a,x0,y0,x1,y1,vert=False):
    s=a[y0-3:y0,x0:x1].mean(0)[None],a[y1:y1+3,x0:x1].mean(0)[None]
    if vert:t=np.linspace(0,1,y1-y0)[:,None,None];a[y0:y1,x0:x1]=s[0]*(1-t)+s[1]*t
    else:
        l,r=a[y0:y1,x0-4:x0].mean(1)[:,None],a[y0:y1,x1:x1+4].mean(1)[:,None];t=np.linspace(0,1,x1-x0)[None,:,None];a[y0:y1,x0:x1]=l*(1-t)+r*t
C=bt.astype(float)/255
fill(C,905,1130,1000,1215,True);fill(C,1056,1146,1134,1226,True);fill(C,872,1240,1190,1374);fill(C,572,865,600,955);fill(C,888,415,1168,845);fill(C,300,282,402,398);fill(C,1650,362,1745,396)
yy,xx=np.mgrid[:2048,:2048];r,g,b=C[...,0],C[...,1],C[...,2];side_=(xx<620)|(xx>1430);skin_=side_&(((yy>424)&(yy<644))|(yy>1195))&(r>g*1.12)&(g>b*1.02)&(g>.22);boot=(((xx>430)&(xx<800))|((xx>1255)&(xx<1620)))&(yy>1430)&~skin_;boot&=(yy>1755)|((xx>500)&(xx<610))|((xx>1435)&(xx<1545))
red=np.clip((r-g*2.2)/.15,0,1)*~skin_;l=C.mean(-1);t=np.clip((l-.17)/.42,0,1);t=t*t*(3-2*t)
F='/home/user/Bola27/game/assets/ui/BarlowCondensed-Bold.ttf'
def word(d,s,cx,cy,h,c,wmax=None):
    f=ImageFont.truetype(F,h);b_=d.textbbox((0,0),s,font=f)
    while wmax and b_[2]-b_[0]>wmax:h-=2;f=ImageFont.truetype(F,h);b_=d.textbbox((0,0),s,font=f)
    d.text((cx-(b_[0]+b_[2])/2,cy-(b_[1]+b_[3])/2),s,font=f,fill=c)
def kit(name,black,white,trim,tag,shorts=None,socks=None):
    black,white,trim=[np.array(x)/255 for x in(black,white,trim)];o=np.zeros_like(C)
    def lay(k,w_):sb=np.clip(l/.115,.55,1.9)**.45;sw=np.clip(l/.79,.2,1.12);return k*(sb*(1-t))[...,None]+w_*(sw*t)[...,None]
    o=lay(black,white)
    if shorts:m=side_&(yy<424);o=np.where(m[...,None],lay(np.array(shorts[0])/255,np.array(shorts[1])/255),o)
    if socks:m=side_&(yy>=640)&(yy<1160)&((xx<545)|(xx>1505));o=np.where(m[...,None],lay(np.array(socks[0])/255,np.array(socks[1])/255),o)
    o=o*(1-red[...,None])+trim*(np.clip(r/.82,.3,1.1)*red)[...,None];o=np.where((skin_|boot)[...,None],C,o);im=Image.fromarray((np.clip(o,0,1)*255).astype('u1'));d=ImageDraw.Draw(im);tc=tuple(int(x*255) for x in tag)
    word(d,'OKAVO' if name=='body_1.jpg' else 'NORTHLINE',1028,1292,92,tc,300);word(d,'ENERGY' if name=='body_1.jpg' else 'RAIL',1028,1352,34,tuple(int(x*255) for x in trim),150)
    cx,cy=1095,1184;d.polygon([(cx-26,cy-32),(cx+26,cy-32),(cx+26,cy+10),(cx,cy+36),(cx-26,cy+10)],fill=tuple(int(x*255) for x in trim));d.polygon([(cx-21,cy-27),(cx+21,cy-27),(cx+21,cy+8),(cx,cy+29),(cx-21,cy+8)],fill=tuple(int(x*255) for x in white));d.polygon([(cx,cy-20),(cx+12,cy),(cx,cy+18),(cx-12,cy)],fill=tuple(int(x*255) for x in black));im.save(G+name,quality=94)
kit('body_0.jpg',(6,84,54),(214,216,212),(236,104,30),(.02,.30,.19));kit('body_1.jpg',(17,24,58),(25,35,78),(206,178,104),(.82,.71,.43),((190,164,96),(17,24,58)),((17,24,58),(17,24,58)))
kit('body_2.jpg',(196,150,14),(216,176,34),(28,28,30),(.1,.1,.1),((28,28,30),(60,60,60)),((196,150,14),(216,176,34)));kit('body_3.jpg',(150,28,44),(172,40,58),(24,24,28),(.93,.9,.88),((24,24,28),(60,60,60)),((150,28,44),(172,40,58)))
m=np.stack([gf(skin_*1.,1.2),gf(boot*1.,1.),0*r],-1);Image.fromarray((np.clip(m,0,1)*255).astype('u1')).resize((1024,1024),Image.LANCZOS).save(G+'body_mask.png')
Image.open(RB+'Professions/Sports_Male_02/Textures/m301_body_normal.tga').convert('RGB').save(G+'body_nor.jpg',quality=94)
SQ=[[('ADDAE',1),('OSEI',2),('MBEKI',4),('LINDQVIST',5),('RUANO',3),('TAVARES',8),('KEITA',6),('BRANDT',14),('NAKO',7),('SOLEKO',10),('MARSH',11)],[('STROM',1),('HALDEN',2),('VARGA',5),('ILIC',4),('PERRIN',3),('OKORO',8),('SANTIN',6),('WOLFE',16),('DEMBA',7),('DUARTE',9),('REYES',11)]]
for a_,sq in enumerate(SQ):
    for i,(n,k) in enumerate(sq):im=Image.new('L',(384,576));d=ImageDraw.Draw(im);word(d,n,192,70,84,255,350);word(d,str(k),192,345,400,255,340);im.save(G+f'mark_{a_}_{i}.png')
# ---- shade baked per vertex
q=parts[0];tree=BVHTree.FromPolygons([tuple(x) for x in q['p']],[tuple(map(int,x)) for x in q['t']]);dirs=np.random.default_rng(1).normal(size=(40,3));dirs/=np.linalg.norm(dirs,axis=1,keepdims=True)
for q in parts:
    ao=np.ones(len(q['p']))
    if q['name']=='Body':
        for i in range(len(ao)):
            hh=ws=0
            for r_ in dirs:
                c=r_@q['n'][i];r_=r_ if c>0 else -r_;c=abs(c);ws+=c
                if tree.ray_cast(Vector(q['p'][i]+q['n'][i]*.006),Vector(r_),.35)[0] is not None:hh+=c
            ao[i]=1-hh/ws
    q['col']=np.c_[ao,np.zeros((len(ao),2)),np.ones(len(ao))]
# ---- light body for the shadow on the grass
P=np.concatenate([parts[0]['p'],parts[1]['p']]);T=np.concatenate([parts[0]['t'],parts[1]['t']+len(parts[0]['p'])]);W0=np.concatenate([parts[0]['w'],parts[1]['w']]);bpy.ops.wm.read_factory_settings(use_empty=True);me=bpy.data.meshes.new('s');u_,inv=np.unique(np.round(P*1e4).astype(int),axis=0,return_inverse=True);inv=inv.reshape(-1);T2=inv[T];T2=T2[(T2[:,0]!=T2[:,1])&(T2[:,1]!=T2[:,2])&(T2[:,0]!=T2[:,2])];me.from_pydata(u_/1e4,[],T2.tolist());o=bpy.data.objects.new('s',me);bpy.context.scene.collection.objects.link(o);md=o.modifiers.new('d','DECIMATE');md.ratio=.17;e=o.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh();sp=np.array([v.co[:] for v in e.vertices]);e.calc_loop_triangles();st=np.array([x.vertices[:] for x in e.loop_triangles])
parts.append(dict(name='Shade',p=sp,n=np.tile([0,1.,0],(len(sp),1)),uv=np.zeros((len(sp),2)),w=W0[cKDTree(P).query(sp)[1]],t=st,col=np.ones((len(sp),4))))
# ---- a footballer's build: wide shoulders and full chest over a narrow waist, strong thighs and calves. Rest pose, metres.
def athletic(p,w,uv=None):
    J={n:k for k,n in enumerate(BN)};W=lambda *n:sum(w[:,J[x]] for x in n);p=p.copy();y=p[:,1];d=np.zeros_like(p);sg=np.sign(p[:,0])
    tw=W('hips','spine','chest','neck')+W('clav.L','clav.R');sx=np.interp(y,[.72,.86,.95,1.06,1.16,1.28,1.40,1.50],[1.03,1.0,.935,.885,.94,1.05,1.075,1.0]);sz=np.interp(y,[.72,.86,.95,1.06,1.16,1.28,1.40,1.50],[1.04,1.02,.93,.885,.95,1.07,1.06,1.0])
    d[:,0]+=p[:,0]*(sx-1)*tw;d[:,2]+=(p[:,2]-.01)*(sz-1)*tw
    for x in 'LR':
        s_=1 if x=='L' else -1;aw=W(f'uparm.{x}',f'loarm.{x}',f'hand.{x}');d[:,0]+=s_*.015*aw
        for a,b,c_,at,am in((f'uparm.{x}',f'loarm.{x}',None,[0,.25,.6,1],[.15,.15,.10,.05]),(f'loarm.{x}',f'hand.{x}',None,[0,.3,1],[.08,.12,0]),(f'thigh.{x}',f'shin.{x}',None,[0,.4,.85,1],[.04,.09,.05,.02]),(f'shin.{x}',f'foot.{x}',None,[0,.12,.32,.6,1],[.02,.07,.15,.07,0])):
            o=H[J[a]];v=H[J[b]]-o;L=np.linalg.norm(v);v=v/L;r=p-o;t=r@v;rad=r-t[:,None]*v;d+=rad*(np.interp(t/L,at,am)*w[:,J[a]])[:,None]
    p=p+d
    if uv is None:return p
    # the kit is cloth, not skin: it hangs straight from chest and shoulder blades, stands off the waist and falls over the shorts
    u,v=uv.T;aw=W('uparm.L','uparm.R','loarm.L','loarm.R');shirt=(abs(u-.5)<.172)&(v>.08)&(v<.84)&(y>.86);sleeve=(~shirt)&(abs(u-.5)<.245)&(v>.29)&(v<.64)&(aw>.05)&(y>1.0);short=(~shirt)&(~sleeve)&(abs(u-.5)>.215)&(v<.206)&(y>.55)&(y<1.1);J_=p.copy();hem=np.clip((1.30-y)/.33,0,1)
    k=np.where(shirt,1+.03*(y<1.44)-.03*(y>1.48)+.17*hem**1.2,1.);J_[:,0]=p[:,0]*k;J_[:,2]=(p[:,2]-.01)*np.where(shirt,1+.05+.16*hem,1.)+.01
    # the hem is worn out: carry the last hand's width straight down, clear of the shorts
    c=J_[:,[0,2]]-[0,.01];r_=np.hypot(*c.T)+1e-6;an=np.arctan2(c[:,1],c[:,0]);b_=shirt&(y>1.0)&(y<1.10);lo=np.clip((1.03-y)/.08,0,1)*shirt
    for q_ in np.where(lo>0)[0]:
        da=np.abs((an[b_]-an[q_]+np.pi)%(2*np.pi)-np.pi);rt=(r_[b_]*np.exp(-(da/.16)**2)).sum()/max(np.exp(-(da/.16)**2).sum(),1e-9);f=max(1,rt*(1+.05*lo[q_])/r_[q_]);J_[q_,[0,2]]=c[q_]*f+[0,.01];J_[q_,1]-=.085*lo[q_]
    for x in 'LR':
        o=H[J[f'uparm.{x}']];e=H[J[f'loarm.{x}']]-o;L=np.linalg.norm(e);e=e/L;r=p-o;t=r@e;m=sleeve&(np.sign(p[:,0])==np.sign(o[0]));J_[m]+=((r-t[:,None]*e)*(np.clip(t/L,0,.7)*.38)[:,None])[m]
        o=H[J[f'thigh.{x}']];m=short&(np.sign(p[:,0])==np.sign(o[0]));f=np.clip((.86-y)/.22,0,1);J_[m,0]+=((p[:,0]-o[0])*f*.10)[m];J_[m,2]+=((p[:,2]-o[2])*f*.12)[m]
    global LOOSE
    LOOSE=np.where(shirt,.25+.75*hem,np.where(sleeve,.5,np.where(short,.35+.5*np.clip((.86-y)/.22,0,1),0)));print('cloth',int(shirt.sum()),int(sleeve.sum()),int(short.sum()));return J_
for q in parts:
    if q['name']=='Shade':q['p']=athletic(q['p'],q['w'])
    if q['name']=='Body':q['p']=athletic(q['p'],q['w'],q['uv']);q['col']=np.array(q['col'],float).copy();q['col'][:,1]=LOOSE
# creases: long soft ridges that fork and die out, like damp polyester. RG slope, B height, A fine mottling for skin
def creases(N=512,seed=5):
    rng=np.random.default_rng(seed);h=np.zeros((N,N))
    for lx,ly,a in((46,11,1.),(26,7,.55),(13,4.5,.22)):
        n=gf(rng.normal(size=(N,N)),(ly,lx),mode='wrap');n/=n.std();n2=gf(rng.normal(size=(N,N)),(ly*1.6,lx*.6),mode='wrap');n2/=n2.std();r=np.exp(-np.abs(n+.35*n2)*1.7);h+=a*r*np.clip(.55+.5*n2,0,1.3)
    h=gf(h,1.6,mode='wrap');h=(h-h.min())/(h.max()-h.min());gx=(np.roll(h,-1,1)-np.roll(h,1,1))*8;gy=(np.roll(h,-1,0)-np.roll(h,1,0))*8;m=sum(gf(rng.normal(size=(N,N)),s,mode='wrap')*s*w for s,w in((3,1.),(9,1.),(24,.8)));m=(m-m.mean())/m.std()*.17+.5
    Image.fromarray((np.clip(np.stack([gx*.5+.5,gy*.5+.5,h,m],-1),0,1)*255).astype('u1')).save(G+'cloth.png')
creases()
# ---- recorded clips moved from the old joints to these
def arc(p,q):
    p=p/np.linalg.norm(p);q=q/np.linalg.norm(q);c=np.cross(p,q);n_=np.linalg.norm(c);return np.eye(3) if n_<1e-6 else Ro.from_rotvec(c/n_*np.arctan2(n_,p@q)).as_matrix()
FIX=np.tile(np.eye(3),(len(BN),1,1))
for s in('.L','.R'):
    for a_,b_ in(('clav','uparm'),('uparm','loarm'),('loarm','hand'),('thigh','shin'),('shin','foot')):FIX[IX[a_+s]]=arc(H[IX[b_+s]]-H[IX[a_+s]],MHH[IX[b_+s]]-MHH[IX[a_+s]])
    FIX[IX['hand'+s]]=FIX[IX['loarm'+s]];fl=lambda X:(X[IX['toe'+s]]-X[IX['foot'+s]])*[1,0,1];FIX[IX['foot'+s]]=FIX[IX['toe'+s]]=arc(fl(H),fl(MHH))
k=(H[IX['thigh.L']][1]-.1)/(MHH[IX['thigh.L']][1]-MHH[IX['foot.L']][1]);print('leg scale',k)
sole=parts[0];si=np.where(sole['p'][:,1]<.10)[0];HN=H.copy()
def low(S,r,P_,A_,HH):
    global H
    o=H.copy();H[:]=HH;J=pose(S,r);v=np.array([skin(P_,A_,S[i],J[i])[:,1].min() for i in range(len(S))]);H[:]=o;return v
def move(S,r,open_=0):
    a=low(S,r,*MHSO,MHH);Q=np.einsum('nbij,bjk->nbik',S,FIX)
    for s,sg in(('.L',1),('.R',-1)):
        q_=Ro.from_rotvec([0,0,sg*np.radians(open_)]).as_matrix()
        for b_ in('thigh','shin'):Q[:,IX[b_+s]]=q_@Q[:,IX[b_+s]]
    r=r*k;b_=low(Q,r,sole['p'][si],sole['w'][si],HN);r=r.copy();r[:,1]+=gaussian_filter1d(np.maximum(a,0)*k-b_,2,mode='nearest');return Q,r
exec(open('player.py').read().split("def frame(d_,f)")[1].split("an=[anim(")[0].join(["def frame(d_,f)",""]).replace("wide=.185,drop=.050","wide=.165,drop=.035").replace("r[i]=H[0]","r[i]=H[0]"))
d=dict(np.load('out/clips.npz'));KS,Kr=move(d['kS'],d['kr'],2.0)
gp=gaussian_filter1d(Kr[:,[0,2]],5,axis=0,mode='nearest');Kf=Kr-np.c_[gp[:,0],0*gp[:,0],gp[:,1]]
JK=pose(KS,Kf);hk=int(round(float(d['kh'])));f=JK[hk,IX['foot.R']];tt=JK[hk,IX['toe.R']];print('hit',hk,f.round(3),tt.round(3))
# Clips recorded on this very skeleton (Rocketbox, MIT): no retargeting.
from scipy.spatial.transform import Slerp
Z=np.load('out/rb.npz');CL={}
def grab(n,a=0,b=None):
    S=Z[n+'_S'][a:b].copy();r=Z[n+'_P'][a:b,0].copy();r[:,1]-=low(S,r,sole['p'][si],sole['w'][si],HN).min();return S,r
def loop(n,N=48): # one stride in one second, right toe furthest ahead at 0.10
    S,r=grab(n);v=(r[-1]-r[0])/(len(S)-1);dist=np.hypot(*(r[-1]-r[0])[[0,2]]);r=r-np.arange(len(S))[:,None]*v*[1,0,1];r[:,[0,2]]-=r[:-1,[0,2]].mean(0);J=pose(S,r);n0=len(S)-1;t0=np.argmax(J[:-1,IX['toe.R'],2])
    q=((np.arange(N)/N-.10)*n0+t0)%n0;T=np.arange(n0+1);S2=np.stack([Slerp(T,Ro.from_matrix(S[:,b]))(q).as_matrix() for b in range(len(BN))],1);r2=np.stack([np.interp(q,T,r[:,c]) for c in range(3)],1);return S2,r2,dist
ST={}
for k_,n in(('walk','m_walk_neutral_02'),('jog','m_run_neutral_01'),('run','m_run_fast_02')):
    S,r,q=loop(n);CL[k_+'-loop']=(S,r,1,48);ST[k_]=dict(stride=float(q),time=(len(Z[n+'_S'])-1)/30);J=pose(S,r);print(k_,ST[k_],'left ahead at',np.argmax(J[:,IX['toe.L'],2])/48)
for k_,n,a,b in(('idle','m_idle_neutral_01',0,None),('idle2','m_idle_neutral_02',0,None),('stop','m_run_stop',0,None),('cheer','m_cheer_01',38,190)):
    S,r=grab(n,a,b);h0=r[0]*[1,0,1];r=r-h0
    if k_=='stop':r[:,[0,2]]-=np.linspace(0,1,len(r))[:,None]*r[-1,[0,2]]
    if 'idle' in k_:S,r=S[:-1:2],r[:-1:2];CL[k_+'-loop']=(S,r,1,15)
    else:CL[k_]=(S,r,0,30)
CL['kick']=(KS,Kf,0,60)
# Football clips from Anderson Rohr's free soccer pack (used in the game under its licence; the pack itself is not redistributed). rko.py reads them.
RB=dict(hips='Hips',spine='Spine2',chest='Spine4',neck='Neck',head='Head',clav='Shoulder',uparm='Arm',loarm='ForeArm',hand='Hand',thigh='Thigh',shin='Shin',foot='Foot',toe='Toe');MV={'kick':dict(hit=hk/60,toe=tt.tolist(),len=len(KS)/60,root=gp.round(4).tolist())}
for k_,n,a,b,hf in(('side','Side_Foot_Kick',64,128,84),('tap','Defending_02',434,480,446),('cheer_knees','Goal_Celebration_01',10,205,0),('cheer_arms','Goal_Celebration_02',8,212,0),('cheer_leap','Goal_Celebration_03',8,190,0)):
    z=np.load(f'out/rk_{n}.npz');B=[str(x) for x in z['B']];nm=lambda b_:({'.L':'Left','.R':'Right'}.get(b_[-2:],'')+RB[b_.split('.')[0]]);ix=[B.index(nm(b_)) for b_ in BN];S=z['S'][a:b][:,ix].copy();P_=z['P0'][ix];r=z['P'][a:b,0].copy()
    for s in('.L','.R'):
        for a_,b_ in(('clav','uparm'),('uparm','loarm'),('loarm','hand'),('thigh','shin'),('shin','foot')):S[:,IX[a_+s]]=S[:,IX[a_+s]]@arc(H[IX[b_+s]]-H[IX[a_+s]],P_[IX[b_+s]]-P_[IX[a_+s]])
        S[:,IX['hand'+s]]=S[:,IX['loarm'+s]]@S[:,IX['loarm'+s]].transpose(0,2,1)@S[:,IX['loarm'+s]];Fx=arc(fl(H),fl(P_));S[:,IX['foot'+s]]=S[:,IX['foot'+s]]@Fx;S[:,IX['toe'+s]]=S[:,IX['toe'+s]]@Fx
    kk=(H[IX['thigh.L']][1]-.1)/(P_[IX['thigh.L']][1]-P_[IX['foot.L']][1]);r=(r-r[0]*[1,0,1])*kk;lo=low(S,r,sole['p'][si],sole['w'][si],HN)
    if k_=='cheer_knees': r[:,1]-=lo.min()*0;jn=pose(S,r);r[:,1]+=gaussian_filter1d(np.maximum(.055-jn[:,[IX['shin.L'],IX['shin.R']],1].min(1),-lo),2,mode='nearest')
    elif k_=='cheer_leap': r[:,1]-=np.percentile(lo,15)
    else: r[:,1]-=gaussian_filter1d(lo,2,mode='nearest')
    g_=gaussian_filter1d(r[:,[0,2]],5,axis=0,mode='nearest');r[:,0]-=g_[:,0];r[:,2]-=g_[:,1];j_=pose(S,r)[hf-a if hf else 0,IX['toe.R']];CL[k_]=(S,r,0,60);MV[k_]=dict(hit=max(hf-a,0)/60,toe=j_.tolist(),len=len(S)/60,root=(g_-g_[0]).round(4).tolist());print(k_,len(S),'toe',j_.round(2))
json.dump(dict(moves=MV,stride=ST,hit=hk/60,hit_toe=tt.tolist(),hit_foot=f.tolist(),kick_len=len(KS)/60,root=gp.round(4).tolist(),tones=TONE,skin=SKIN,hair=HAIR,locks=[int(q['name'][4:]) for q in parts if q['name'][:4]=='Lock']),open(G+'athlete.json','w'))
# ---- glTF
buf=bytearray();views=[];acc=[]
def ac(a,ct,ty,tgt=None,mm=False):
    a=np.ascontiguousarray(a)
    while len(buf)%4:buf.append(0)
    v=dict(buffer=0,byteOffset=len(buf),byteLength=a.nbytes)
    if tgt:v['target']=tgt
    views.append(v);buf.extend(a.tobytes());x=dict(bufferView=len(views)-1,componentType=ct,count=len(a),type=ty)
    if mm:x['min']=np.atleast_1d(a.min(0)).tolist();x['max']=np.atleast_1d(a.max(0)).tolist()
    acc.append(x);return len(acc)-1
f4=lambda a:np.asarray(a,'<f4');nodes=[];meshes=[];mats=[]
for i,n in enumerate(BN):
    z=dict(name=n.replace('.','_'),translation=(H[i]-(H[PI[i]] if PI[i]>=0 else 0)).tolist());c=[x for x in range(len(BN)) if PI[x]==i];nodes.append(z)
    if c:z['children']=c
ib=np.tile(np.eye(4),(len(BN),1,1));ib[:,:3,3]=-H;sk=dict(joints=list(range(len(BN))),inverseBindMatrices=ac(f4(ib.transpose(0,2,1).reshape(-1,16)),5126,'MAT4'),skeleton=0)
for q in parts:
    us=np.unique(q['t']);mp=np.zeros(len(q['p']),int);mp[us]=np.arange(len(us));t=mp[q['t']];x={a:q[a][us] for a in('p','n','uv','w','col')};o=np.argsort(-x['w'],1)[:,:4];ww=np.take_along_axis(x['w'],o,1);ww/=ww.sum(1,keepdims=True);o[ww==0]=0
    if q['name'][:4]=='Head': # one normal per point, so hair layers do not part along the texture seam
        nn=x['n']/np.linalg.norm(x['n'],axis=1,keepdims=True);_,iv=np.unique(np.round(x['p'],4),axis=0,return_inverse=True);iv=iv.ravel();S=np.zeros((iv.max()+1,3));np.add.at(S,iv,nn);S=S[iv];S/=np.maximum(np.linalg.norm(S,axis=1,keepdims=True),1e-6);x['n']=np.where((S*nn).sum(1,keepdims=True)>.5,S,nn);print('weld',q['name'],int((np.abs(x['n']-nn).max(1)>.01).sum()))
    a=dict(POSITION=ac(f4(x['p']),5126,'VEC3',34962,True),NORMAL=ac(f4(x['n']/np.linalg.norm(x['n'],axis=1,keepdims=True)),5126,'VEC3',34962),TEXCOORD_0=ac(f4(x['uv']),5126,'VEC2',34962),JOINTS_0=ac(o.astype('u1'),5121,'VEC4',34962),WEIGHTS_0=ac(f4(ww),5126,'VEC4',34962),COLOR_0=ac(f4(x['col']),5126,'VEC4',34962));tg=[]
    if 'mo' in q:
        _,iv=np.unique(np.round(x['p'],4),axis=0,return_inverse=True);iv=iv.ravel()
        def gn_(p):
            f=np.cross(p[t[:,1]]-p[t[:,0]],p[t[:,2]]-p[t[:,0]]);S=np.zeros((iv.max()+1,3))
            for k in range(3):np.add.at(S,iv[t[:,k]],f)
            S=S[iv];return S/np.maximum(np.linalg.norm(S,axis=1,keepdims=True),1e-12)
        n0=gn_(x['p']);sg=np.sign((n0*x['n']).sum(1,keepdims=True))
        for d_ in q['mo'].values():d_=d_[us];tg.append(dict(POSITION=ac(f4(d_),5126,'VEC3',34962,True),NORMAL=ac(f4((gn_(x['p']+d_)-n0)*sg),5126,'VEC3',34962)))
    nodes.append(dict(name=q['name'],mesh=len(meshes),skin=0));q['node']=len(nodes)-1;meshes.append(dict(name=q['name'],primitives=[dict(attributes=a,indices=ac(t.reshape(-1).astype('<u4'),5125,'SCALAR',34963),material=len(mats),**(dict(targets=tg) if tg else {}))],**(dict(weights=[0.]*len(tg),extras=dict(targetNames=list(q['mo']))) if tg else {})));mats.append(dict(name=q['name'],doubleSided=q['name'][:4]=='Lock'));print(q['name'],len(us),len(t),end=' | ')
def anim(name,S,r,loop,fps=60):
    if loop:S,r=np.concatenate([S,S[:1]]),np.concatenate([r,r[:1]])
    t=ac(f4(np.arange(len(S))/fps),5126,'SCALAR',None,True);sm=[];ch=[]
    for i in range(len(BN)):
        L=S[:,i] if PI[i]<0 else np.einsum('nji,njk->nik',S[:,PI[i]],S[:,i]);q=Ro.from_matrix(L).as_quat()
        for z in range(1,len(q)):
            if q[z]@q[z-1]<0:q[z]*=-1
        sm.append(dict(input=t,output=ac(f4(q),5126,'VEC4'),interpolation='LINEAR'));ch.append(dict(sampler=len(sm)-1,target=dict(node=i,path='rotation')))
    sm.append(dict(input=t,output=ac(f4(r),5126,'VEC3'),interpolation='LINEAR'));ch.append(dict(sampler=len(sm)-1,target=dict(node=0,path='translation')));return dict(name=name,samplers=sm,channels=ch)
an=[anim(k_,*v) for k_,v in CL.items()]
js=json.dumps(dict(asset=dict(version='2.0'),scene=0,scenes=[dict(nodes=[0]+[q['node'] for q in parts])],nodes=nodes,meshes=meshes,materials=mats,skins=[sk],animations=an,accessors=acc,bufferViews=views,buffers=[dict(byteLength=len(buf))])).encode();js+=b' '*(-len(js)%4)
while len(buf)%4:buf.append(0)
open(G+'athlete.glb','wb').write(struct.pack('<4sII',b'glTF',2,28+len(js)+len(buf))+struct.pack('<I4s',len(js),b'JSON')+js+struct.pack('<I4s',len(buf),b'BIN\0')+buf);print('MB',len(buf)/1e6)
W=Image.new('RGB',(2000,1000));W.paste(Image.open(G+'body_0.jpg').resize((1000,1000)),(0,0));W.paste(Image.open(G+'body_1.jpg').resize((1000,1000)),(1000,0));W.paste(Image.open(G+'body_mask.png').resize((300,300)),(0,700));W.save('../head/k.jpg')
