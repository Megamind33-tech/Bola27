# Carries a recorded person (Carnegie Mellon motion capture, BVH) onto the game body, joint by joint. Bones point where the person's bones
# pointed and knees and elbows hinge where theirs did; hip height and travel are scaled by leg length. No pose is made up.
import os,sys,numpy as np
from mathutils import Matrix,Vector,Quaternion
sys.path.insert(0,os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../art'));import bvh
C=np.array([[1,0,0],[0,0,-1],[0,1,0]],float) # recording: x left, y up, z ahead -> game body: x left, z up, -y ahead
unit=lambda v:v/np.linalg.norm(v)
def frame(d,s): # axes along a bone and across it
    d=unit(d);s=unit(s-(s@d)*d);return np.stack([d,s,np.cross(d,s)],1)
def yaw(a):c,s=np.cos(a),np.sin(a);return np.array([[c,0,s],[0,1,0],[-s,0,c]])
def mend(M,most1=48):
    """where the cameras lost a foot (an ankle bent past what an ankle can do, or snapping), join the good frames either side"""
    W=M['W'];ix=M['ix'];n=M['n'];lost=0
    for s in ('Left','Right'):
        for up,lo,most in ((s+'Leg',s+'Foot',most1),(s+'Foot',s+'ToeBase',45)):
            r=np.einsum('nji,njk->nik',W0[:,ix[up]] if lo.endswith('Base') else W[:,ix[up]],W0[:,ix[lo]] if lo.endswith('Base') else W[:,ix[lo]])
            q=[Matrix(x.tolist()).to_quaternion() for x in r]
            deg=lambda a:np.degrees(2*np.arccos(min(abs(a.w),1.)))
            bad=np.array([deg(x)>most for x in q])
            for i in range(1,n):
                if deg(q[i-1].inverted()@q[i])>9:bad[i-1:i+1]=True
            bad=np.convolve(bad,np.ones(7),'same')>0;good=np.where(~bad)[0];lost+=int(bad.sum())
            if lo.endswith('Foot'):W0=W.copy()
            for i in np.where(bad)[0]:
                a=good[good<i];b=good[good>i];a=a[-1] if len(a) else b[0];b=b[0] if len(b) else a;k=(i-a)/(b-a) if b!=a else 0;k=k*k*(3-2*k);x=q[a];y=q[b]
                q[i]=x.slerp(y if x.dot(y)>=0 else -y,k)
            W[:,ix[lo]]=np.einsum('nij,njk->nik',W[:,ix[up]],np.array([x.to_matrix() for x in q]))
    return lost
def touch_grass(F,least=.03,soft=.02):
    """the game body's arms are a little longer than the recorded man's: where his fingers would go into the ground, the elbows give and he touches it"""
    V=lambda m:np.array(m.translation[:])
    for t,out in (('L',1.),('R',-1.)):
        U,A,H=[f'Bip01 {t} {x}' for x in ('UpperArm','Forearm','Hand')];tips=[x for x in F[0] if x.startswith(f'Bip01 {t} Finger')];hand=[H]+tips
        d=soft*np.logaddexp(0,(least-np.array([min(f[x].translation.z for x in tips) for f in F]))/soft);d=bvh.smooth(d,9);print('HANDS',t,'raised at most %.3f'%d.max())
        for f,e in zip(F,d):
            if e<.0005:continue
            a,b,c=V(f[U]),V(f[A]),V(f[H]);l1=np.linalg.norm(b-a);l2=np.linalg.norm(c-b);g=c+np.array([0,0,e]);n=unit(g-a);r=min(np.linalg.norm(g-a),(l1+l2)*.999);g=a+n*r
            w=(b-a)-((b-a)@n)*n+np.array([out*.03,.02,0]);w=unit(w-(w@n)*n);x=(l1*l1-l2*l2+r*r)/(2*r);k=a+n*x+w*np.sqrt(max(l1*l1-x*x,0))
            for m,u,v,o in ((U,b-a,k-a,a),(A,c-b,g-k,k)):q=Vector(u).rotation_difference(Vector(v)).to_matrix().to_4x4();M=f[m].copy();M.translation=(0,0,0);f[m]=Matrix.Translation(Vector(o))@q@M
            for m in hand:f[m]=Matrix.Translation(Vector(g-c))@f[m]
    return F
def rohr(path):
    """a recording read by ../../art/rko.py, laid out like a Carnegie Mellon one: 120 frames a second, the same joint names"""
    z=np.load(path);B=[str(x) for x in z['B']];U=dict(Hips='pelvis',LowerBack='spine_01',Spine='spine_02',Spine1='spine_04',Neck1='neck_01',Head='head')
    for s,t in (('Left','_l'),('Right','_r')):U.update({s+'UpLeg':'thigh'+t,s+'Leg':'calf'+t,s+'Foot':'foot'+t,s+'ToeBase':'ball'+t,s+'Shoulder':'clavicle'+t,s+'Arm':'upperarm'+t,s+'ForeArm':'lowerarm'+t,s+'Hand':'hand'+t})
    j=[B.index(b) for b in U.values()];n=len(z['S']);t=np.arange(0,int(round((n-1)*120/z['fps']))+1)/2*z['fps']/60;i=np.minimum(t.astype(int),n-2);k=t-i;mix=lambda A,k:A[i]*(1-k)+A[i+1]*k
    W=mix(z['S'][:,j],k[:,None,None,None]);u,_,v=np.linalg.svd(W);names=list(U);off=np.zeros((len(names),3))
    for a,b in [(s+x,s+y) for s in ('Left','Right') for x,y in (('UpLeg','Leg'),('Leg','Foot'),('Foot','ToeBase'),('Arm','ForeArm'),('ForeArm','Hand'))]:off[names.index(b)]=z['P0'][B.index(U[b])]-z['P0'][B.index(U[a])]
    return dict(names=names,ix={a:q for q,a in enumerate(names)},P=mix(z['P'][:,j],k[:,None,None]),W=u@v,off=off,n=len(t))
def carry(path,a,b,rest,B,par,hand,early=0,effort=0.,still=False):
    """frames a..b of a recording as {bone: world matrix}; rest = the body's world rest matrices, hand = {bone: local rotation} for wrists and fingers
    early: he faces the way he travels in the first so many frames (for a run that turns); effort: 0 = as recorded; 1 = the same run at a full sprint, which no free recording reaches: he drives
    further back, lifts knee and heel higher, swings his arms wider and leans in, but lands no further ahead; below 0 = an easier trot
    still: an exercise, done where he stands"""
    M=rohr(path) if path.endswith('.npz') else bvh.load(path);lost=mend(M,70 if still else 48);ix=M['ix'];lo=max(a-6,0);hi=min(b+7,M['n']);P=bvh.smooth(M['P'][lo:hi],7);W=bvh.smooth(M['W'][lo:hi],9);a-=lo;b-=lo
    u,_,vt=np.linalg.svd(W);W=u@vt
    h=P[:,ix['Hips']];way=h[a+early if early else b]-h[a];T=C@yaw(-np.arctan2(way[0],way[2]))
    if still:l=(M['P'][lo+a:lo+a+40,ix['LeftUpLeg']]-M['P'][lo+a:lo+a+40,ix['RightUpLeg']]).mean(0);T=C@yaw(np.arctan2(l[2],l[0])) # an exercise: he begins it facing ahead
    off=M['off'];rp=lambda n:np.array(rest['Bip01 '+n].translation[:]);rr=lambda n:np.array(rest['Bip01 '+n].to_quaternion().to_matrix())
    src=np.linalg.norm(off[ix['LeftLeg']])+np.linalg.norm(off[ix['LeftFoot']]);tgt=np.linalg.norm(rp('L Thigh')-rp('L Calf'))+np.linalg.norm(rp('L Calf')-rp('L Foot'));k=tgt/src
    sc=rest['Bip01 Pelvis'].to_scale();G={} # bone -> rotations through time
    turn=lambda j:np.einsum('ij,njk,kl->nil',T,W[:,ix[j]],C.T)
    for t,s in dict(Pelvis='Hips',Spine='LowerBack',Spine1='Spine',Spine2='Spine1',Neck='Neck1',Head='Head').items():G[t]=turn(s)
    for n,w in () if still or path.endswith('.npz') else (('Neck',.6),('Head',1.)): # people look level while they run: only the recording's constant head tilt is taken out (not where he turns round)
        f=G[n][a:b+1]@np.array([0,-1.,0]);p=np.arctan2(f[:,2].mean(),-f[:,1].mean())*w;c,s=np.cos(p),np.sin(p);G[n]=np.array([[1,0,0],[0,c,-s],[0,s,c]])@G[n]
    for n in list(G):G[n]=G[n]@rr(n)
    F=np.array([0,-1.,0]);X=np.array([1.,0,0])
    for t,s in (('L','Left'),('R','Right')):
        for tb,te,sb,se,cross in (('Thigh','Calf','UpLeg','Leg',X),('Calf','Foot','Leg','Foot',X),('UpperArm','Forearm','Arm','ForeArm',F),('Forearm','Hand','ForeArm','Hand',F)):
            q=ix[s+sb];d0=C@off[ix[s+se]];A=np.einsum('ij,njk->nik',T,W[:,q])@C.T@frame(d0,cross);G[f'{t} {tb}']=A@frame(rp(f'{t} {te}')-rp(f'{t} {tb}'),cross).T@rr(f'{t} {tb}')
        G[t+' Foot']=turn(s+'Foot')@rr(t+' Foot');G[t+' Toe0']=turn(s+'ToeBase')@rr(t+' Toe0');G[t+' Clavicle']=turn(s+'Shoulder')@rr(t+' Clavicle')
    if effort:
        def tilt(names,e): # e > 0 swings ahead
            z=np.zeros(len(e));o=z+1;c,q=np.cos(-e),np.sin(-e);X3=np.moveaxis(np.array([[o,z,z],[z,c,-q],[z,q,c]]),2,0)
            for x in names:G[x]=X3@G[x]
        def lead(x,y):d=G[x]@rr(x).T@unit(rp(y)-rp(x));return np.arctan2(-d[:,1],-d[:,2])
        n=len(W)
        for t in 'LR':
            th=lead(t+' Thigh',t+' Calf');kn=th-lead(t+' Calf',t+' Foot');e=(th-th[a:b+1].mean())*.24*effort;e*=np.where(e*effort>0,np.clip((kn-.6)/.7,0,1),1);tilt([f'{t} {x}' for x in ('Thigh','Calf','Foot','Toe0')],e)
            tilt([f'{t} {x}' for x in ('Calf','Foot','Toe0')],-np.clip(kn-.9,0,None)*.32*effort)
            ar=lead(t+' UpperArm',t+' Forearm');tilt([f'{t} UpperArm',f'{t} Forearm'],(ar-ar[a:b+1].mean())*.35*effort)
        tilt(['Spine','Spine1','Spine2']+[f'{t} {x}' for t in 'LR' for x in ('Clavicle','UpperArm','Forearm')],np.full(n,-.10*effort));tilt(['Pelvis','Neck'],np.full(n,-.05*effort)) # the top goes ahead
    hips=(P@T.T)*k;hips=(hips[:,ix['LeftUpLeg']]+hips[:,ix['RightUpLeg']])/2;hips[:,:2]-=hips[a,:2];lr={x:rest[par[x]].inverted()@rest[x] for x in B if par[x]};out=[]
    for i in range(a,b+1):
        g={};R={n:Matrix(G[n][i].tolist()).to_quaternion() for n in G}
        pe=Matrix.LocRotScale(None,R['Pelvis'],sc);top=[x for x in B if not par[x]][0];g[top]=pe if top=='Bip01 Pelvis' else pe@lr['Bip01 Pelvis'].inverted()
        for x in B:
            if not par[x]:continue
            m=g[par[x]]@lr[x];n=x[6:];q=R[n] if n in R else (g[par[x]].to_quaternion()@hand[x] if x in hand else m.to_quaternion());g[x]=Matrix.LocRotScale(m.translation,q,sc)
        mid=(g['Bip01 L Thigh'].translation+g['Bip01 R Thigh'].translation)/2;mv=Matrix.Translation(Vector(hips[i])-mid);out.append({x:mv@m for x,m in g.items()})
    low=[min(min(f[f'Bip01 {s} Toe0'].translation.z-rp(s+' Toe0')[2],f[f'Bip01 {s} Foot'].translation.z-rp(s+' Foot')[2]) for s in 'LR') for f in out];z=float(np.percentile(low,12))
    print('REAL',os.path.basename(path),'ankle frames mended',lost,'of',4*M['n'],f'scale {k:.3f} ground {z:.3f} lowest {min(low)-z:.3f} pelvis tilt',round(float(np.degrees(np.arctan2(G["Pelvis"][a:b+1]@rr("Pelvis").T@np.array([0,-1.,0]),1)[:,2].mean())),1))
    out=[{x:Matrix.Translation((0,0,-z))@m for x,m in f.items()} for f in out]
    return touch_grass(out) if still else out
