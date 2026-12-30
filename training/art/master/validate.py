# Does the master skeleton stand up to a footballer's life? Every line is a test with its limit; one failure fails the skeleton. python3 validate.py master.npz
import sys,re,numpy as np
from pose import *
from master import MEN,STATURE,FINGERS
M=Master(sys.argv[1]);ix=M.ix;bad=0;H={n:M.H[i] for n,i in ix.items()};A={n:M.A[i] for n,i in ix.items()}
def test(name,ok,said):
    global bad;bad+=not ok;print(('ok    ' if ok else 'FAIL  ')+name+': '+said)
# 1 the tree
NEED='Hips Spine Chest UpperChest Neck Head Jaw LeftEye RightEye'.split()+[s+b for s in('Left','Right') for b in ['Shoulder','UpperArm','LowerArm','Hand','UpperLeg','LowerLeg','Foot','Toes']+[f+p for f,q in FINGERS.items() for p in q]]
miss=[b for b in NEED if b not in ix];test('bones',not miss,f'{len(M.names)}, all {len(NEED)} of the standard humanoid there'+(f', missing {miss}' if miss else ''))
P={n:M.names[M.par[i]] if M.par[i]>=0 else None for n,i in ix.items()};w=[(b,p) for b,p in [('LeftUpperLeg','Hips'),('RightUpperLeg','Hips'),('Spine','Hips'),('LeftShoulder','UpperChest'),('RightShoulder','UpperChest'),('Neck','UpperChest'),('Head','Neck'),('Hips','Root')] if P[b]!=p];test('tree',not w and M.par.tolist().count(-1)==1 and all(p<i for i,p in enumerate(M.par)),'legs on the hips, arms on the chest, one root' if not w else str(w))
e=max(np.abs(H['Left'+n[5:]]*[1,1,1]-H[n]*[-1,1,1]).max() for n in ix if n.startswith('Right'));test('both sides alike',e<.001,'%.2f mm at most (1)'%(e*1000))
e=max(np.abs(a.T@a-np.eye(3)).max()+abs(np.linalg.det(a)-1) for a in M.A);test('axes square',e<1e-6,'%.0e'%e)
# 2 his measures
d=lambda a,b:np.linalg.norm(H[a]-H[b])/STATURE
for n,a,b,g in (('upper arm','LeftUpperArm','LeftLowerArm',MEN['upper_arm']),('forearm','LeftLowerArm','LeftHand',MEN['forearm']),('thigh','LeftUpperLeg','LeftLowerLeg',MEN['thigh']),('shin','LeftLowerLeg','LeftFoot',MEN['shank'])):test(n,abs(d(a,b)/g-1)<.02,'%.1f cm, measured men %.1f (within 2%%)'%(d(a,b)*180,g*180))
for n,x,lo,hi in (('stature',M.V[:,1].max(),1.795,1.805),('hip joints apart',H['LeftUpperLeg'][0]*2,.155,.195),('shoulder joints apart',H['LeftUpperArm'][0]*2,.33,.41),('hip joint above the ground',H['LeftUpperLeg'][1],.90,.98),('ankle above the ground',H['LeftFoot'][1],.055,.095),('foot length',np.ptp(M.V[(M.V[:,1]<.05)&(M.V[:,0]>0),2]),.25,.29)):test(n,lo<=x<=hi,'%.1f cm (%.1f to %.1f)'%(x*100,lo*100,hi*100))
# 3 the joints sit in the middle of the limb
def ring(n,at=0.,half=.012,V=None,G=None,Q=None):
    i=ix[n];h=M.H[i];y=M.A[i][:,1];s=(M.V-h)@y;own=M.W[:,[i]+[j for j,p in enumerate(M.par) if p==i or j==M.par[i]]].sum(1)>.5;k=np.where((np.abs(s-at)<half)&own&(np.linalg.norm(M.V-h-np.outer(s,y),axis=1)<.16))[0];return k
def mid(n,k):p=M.V[k]-H[n];y=A[n][:,1];p=p-np.outer(p@y,y);an=np.arctan2(p@A[n][:,0],p@A[n][:,2]);r=np.linalg.norm(p,axis=1);b=[p[np.abs((an-t+np.pi)%(2*np.pi)-np.pi)<.5] for t in np.linspace(-np.pi,np.pi,12,endpoint=False)];c=np.mean([q.mean(0) for q in b if len(q)],0);return np.linalg.norm(c),r.mean()
for n in('LeftLowerArm','LeftHand','LeftLowerLeg'):c,r=mid(n,ring(n));test(n+' centred',c<.4*r,'%.0f mm off the middle of a limb %.0f mm thick (under 40%% of its half width)'%(c*1000,r*2000))
# 4 the hinges
o=np.degrees(np.arccos(abs(A['LeftLowerLeg'][:,0]@A['LeftUpperLeg'][:,0])));test('knee hinge',o<3 and abs(A['LeftLowerLeg'][0,0])>.98,'%.1f degrees off the thigh\'s, straight across the leg'%o)
o=np.degrees(np.arccos(np.clip(abs(A['LeftLowerArm'][:,0]@A['LeftUpperArm'][:,0]),0,1)));test('elbow hinge',o<3,'%.1f degrees off the upper arm\'s'%o)
G,Q=M.fk({'LeftLowerLeg':turn([1,0,0],130),'RightLowerLeg':turn([1,0,0],130)});b=Q[ix['LeftFoot']];o=(b-H['LeftUpperLeg'])@A['LeftUpperLeg'][:,0];test('a bent knee',abs(o)<.03 and b[2]<-.2,'brings the heel %.0f cm behind him, %.1f cm beside the line of his thigh (3)'%(-b[2]*100,o*100))
G,Q=M.fk({s+'LowerArm':turn([1,0,0],110) for s in('Left','Right')});a,b=Q[ix['LeftHand']],Q[ix['RightHand']];c=H['LeftHand'];test('a bent elbow',a[1]>c[1]+.1 and np.abs(a*[-1,1,1]-b).max()<.002,'lifts the hand %.0f cm, both alike'%((a[1]-c[1])*100))
f0,_=M.fk({});cl={s+f+p:turn([1,0,0],60) for s in('Left','Right') for f,q in FINGERS.items() for p in q if f!='Thumb'};G,Q=M.fk(cl);t=Q[ix['LeftMiddleDistal']];d0=np.linalg.norm(H['LeftMiddleDistal']-H['LeftHand']);d1=np.linalg.norm(t-Q[ix['LeftHand']]);test('a closed hand',d1<d0*.75,'finger tips come from %.0f to %.0f mm from the wrist'%(d0*1000,d1*1000))
# 5 the skin
s=M.W.sum(1);n=(M.W>0).sum(1);test('weights',abs(s-1).max()<1e-6 and n.max()<=4 and (n>0).all(),'every point held, by %d bones at most (4)'%n.max())
un=[b for b in M.names if b!='Root' and M.W[:,ix[b]].max()<=.0];test('no idle bones',not un,str(un) if un else 'each moves some skin')
E3=np.concatenate([M.tri[:,[0,1]],M.tri[:,[1,2]],M.tri[:,[2,0]]]);l0=np.linalg.norm(M.V[E3[:,0]]-M.V[E3[:,1]],axis=1);vol=lambda V:np.einsum('ij,ij->i',V[M.tri[:,0]],np.cross(V[M.tri[:,1]],V[M.tri[:,2]])).sum()/6;v0=vol(M.V)
X=[1,0,0];Y=[0,1,0];Z=[0,0,1]
both=lambda b,q:{s+b:q for s in('Left','Right')}
POSES={'run, leading knee up':(dict(LeftUpperLeg=turn(X,-85),LeftLowerLeg=turn(X,100),RightUpperLeg=turn(X,15),RightLowerLeg=turn(X,20),**both('LowerArm',turn(X,80))),{}),
 'kick, leg drawn back':(dict(RightUpperLeg=turn(X,30),RightLowerLeg=turn(X,110),RightFoot=turn(X,-25)),{}),'kick, follow through':(dict(RightUpperLeg=turn(X,-100),RightLowerLeg=turn(X,8)),{}),
 'deep squat':(dict(**both('UpperLeg',turn(X,-105)),**both('LowerLeg',turn(X,130)),**both('Foot',turn(X,-20))),{}),
 'keeper, arms up':({},dict(LeftShoulder=([1,.75,0],0),RightShoulder=([-1,.75,0],0),LeftUpperArm=([.25,1,.1],0),RightUpperArm=([-.25,1,.1],0),LeftLowerArm=([0,1,.1],0),RightLowerArm=([0,1,.1],0))),
 'arms straight out':({},dict(LeftUpperArm=([1,0,0],0),RightUpperArm=([-1,0,0],0),LeftLowerArm=([1,0,0],0),RightLowerArm=([-1,0,0],0))),
 'hands turned over':(dict(**both('Hand',turn(Y,85))),{}),'upper arms rolled':(dict(LeftUpperArm=turn(Y,80),RightUpperArm=turn(Y,-80)),{}),'legs turned out':(dict(LeftUpperLeg=turn(Y,45),RightUpperLeg=turn(Y,-45)),{}),
 'chest bowed':(dict(Spine=turn(X,20),Chest=turn(X,20),UpperChest=turn(X,15),Neck=turn(X,15)),{}),'chest arched':(dict(Spine=turn(X,-12),Chest=turn(X,-15),UpperChest=turn(X,-10),Neck=turn(X,-15)),{}),
 'elbows closed':(both('LowerArm',turn(X,125)),{})}
def shape(k):
    G,Q=M.fk(*POSES[k]);return M.skin(G,Q),G,Q
if len(sys.argv)>2:np.savez_compressed(sys.argv[2],tri=M.tri,names=list(POSES),rest=M.V,V=np.array([shape(k)[0] for k in POSES]),P=np.array([shape(k)[2] for k in POSES]),par=M.par,H=M.H)
for k in POSES:
    V,G,Q=shape(k);q=np.linalg.norm(V[E3[:,0]]-V[E3[:,1]],axis=1)/np.maximum(l0,.002);hi=np.percentile(q,99.5);dv=(vol(V)/v0-1)*100;test(k,hi<2.2 and abs(dv)<6,'skin stretched %.2f times at worst (2.2), body %+.1f%% (6)'%(hi,dv))
def girth(k,n,at):
    V,G,Q=shape(k);r=ring(n,at,.015);i=ix[n];y=A[n][:,1];a=M.V[r]-H[n];a-=np.outer(a@y,y);y2=G[i][:,1];b=V[r]-Q[i];b-=np.outer(b@y2,y2);a-=a.mean(0);b-=b.mean(0);return np.sqrt((b**2).sum()/(a**2).sum())
for t,k,n,at in (('forearm, hand turned','hands turned over','LeftLowerArm',.14),('wrist, hand turned','hands turned over','LeftLowerArm',.24),('upper arm, rolled','upper arms rolled','LeftUpperArm',.1),('thigh, turned out','legs turned out','LeftUpperLeg',.2),('upper arm, arms up','keeper, arms up','LeftUpperArm',.13),('thigh, squat','deep squat','LeftUpperLeg',.2),('thigh, knee up','run, leading knee up','LeftUpperLeg',.2)):g=girth(k,n,at);test(t,g>.88,'keeps %.0f%% of its thickness (88)'%(g*100))
print('\n%s: %d failed'%('SKELETON PASSES' if not bad else 'NOT YET',bad));sys.exit(bad>0)
