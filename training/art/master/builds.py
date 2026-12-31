# The builds of real footballers: standard, lean, strong, compact. Every girth is set to a measured size (metres, round the body), on the same skeleton: his bones do not move.
# python3 builds.py <makehuman/data folder> master.npz out.npz
import sys,numpy as np
from scipy.spatial import ConvexHull
from master import build,axes
DATA,IN,OUT=sys.argv[1:4]
#           neck  chest waist hips  thigh calf  upperarm forearm  (men of 1.80 m: 76, 71, 84 and 79 kg)
SIZE=dict(standard=(.385,1.000,.820,.985,.585,.390,.320,.280),lean=(.370,.950,.775,.940,.545,.370,.292,.264),strong=(.410,1.075,.865,1.030,.625,.412,.358,.303),compact=(.395,1.020,.850,1.015,.620,.412,.334,.290))
SL=['measure/measure-neck-circ','measure/measure-bust-circ','measure/measure-waist-circ','measure/measure-hips-circ','measure/measure-thigh-circ','measure/measure-calf-circ','measure/measure-upperarm-circ','armslegs/l-lowerarm-muscle']
d=np.load(IN);m,v0,k=build(DATA);n=m.nb;V=d['V'];W=d['W'];names=[str(x) for x in d['names']];J=dict(zip(names,d['head']));ix={b:i for i,b in enumerate(names)}
grp=lambda *q:W[:,[i for i,b in enumerate(names) if any(x in b for x in q)]].sum(1)
arm=grp('Arm','Elbow');trunk=grp('Hips','Spine','Chest','Neck','Shoulder')+grp('HipHalf');leg=grp('LeftUpperLeg','LeftLowerLeg','LeftKnee','LeftHipHalf','LeftFoot')
def girth(v,c,a,w,far=.02): # round a limb at c, square to a
    a=a/np.linalg.norm(a);q=v[w>.5];s=(q-c)@a;q=q[abs(s)<far]-c;x=np.cross(a,[0,0,1.]);x/=np.linalg.norm(x);y=np.cross(a,x);return ConvexHull(np.stack([q@x,q@y],1)).area
def sizes(v):
    f=lambda a,b,t:(J[a]+(J[b]-J[a])*t,J[b]-J[a]);y=np.array([0,1.,0]);at=lambda h:np.array([0,h,0]);L=W[:,[i for i,b in enumerate(names) if b.startswith('Left')]].sum(1)
    big=lambda hs,w:max(girth(v,at(h),y,w,.012) for h in hs);lims=lambda a,b,ts,w:max(girth(v,*f(a,b,t),w,.012) for t in ts)
    body=(trunk+grp('UpperLeg','HipHalf')>.6)*(arm<.3)*1.
    return np.array([girth(v,J['Neck']+(J['Head']-J['Neck'])*.25,J['Head']-J['Neck'],(grp('Neck','Head','Jaw')>.3)*1.,.012),big(np.arange(1.24,1.36,.02),body*(abs(v[:,0])<.2)),min(girth(v,at(h),y,body,.012) for h in np.arange(1.02,1.18,.02)),big(np.arange(.86,.97,.02),body),lims('LeftUpperLeg','LeftLowerLeg',(.3,.4),leg),lims('LeftLowerLeg','LeftFoot',(.2,.3,.4),leg),lims('LeftUpperArm','LeftLowerArm',(.4,.5,.6),arm*(v[:,0]>0)),lims('LeftLowerArm','LeftHand',(.15,.25,.35),arm*(v[:,0]>0))])
st=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
# what a slider does to him, with his joints held where they are: how much a point goes away from its own bone, not along with it
bones=[b for b in names if b not in('Root',)];T=d['tail'];Jb=lambda v:{b:m.at(v,x) for b,x in PAIR.items()}
keep=1-st(1.555,1.60,V[:,1])*(1-0*V[:,0]);keep=np.where(V[:,1]>1.5,keep*1.,1.);keep*=1-st(.3,.8,grp('Hand','Thumb','Index','Middle','Ring','Little'));keep*=1-.85*st(.09,.05,V[:,1]) # head, hands and feet stay his own
P0=np.stack([J[b] for b in names]);tail=T
own=np.zeros_like(V);
def rel(D): # takes out the shift of each bone as a whole
    o=D.copy();G=dict(trunk=(trunk>.5),larm=(arm>.5)&(V[:,0]>0),rarm=(arm>.5)&(V[:,0]<0),lleg=leg>.5,rleg=(grp('RightUpperLeg','RightLowerLeg','RightKnee','RightFoot')>.5));sh=np.zeros((len(names),3))
    for i,b in enumerate(names):
        w=W[:,i]
        if w.sum()>5:
            ax=T[i]-P0[i];l=np.linalg.norm(ax);ax=ax/max(l,1e-6);s=(w[:,None]*D).sum(0)/w.sum();sh[i]=s if any(q in b for q in('Arm','Elbow','Leg','Knee','Hip')) and b!='Hips' else s*[0,1,0]
    return o-W@sh
def field(more,muscle=None,lean=None):
    q=dict(k,more=dict(k['more']));
    for a,b in more.items():q['more'][a]=q['more'].get(a,0)+b
    if muscle is not None:q['muscle']=muscle
    if lean is not None:q['lean']=lean
    v=m.shape(q)[:n];v=v.copy();v[:,0]-=(v[:,0].max()+v[:,0].min())/2;return rel(v-v0[:n])*keep[:,None]
import scipy.sparse as sp
t=d['tri'];e=np.concatenate([t[:,[0,1]],t[:,[1,2]],t[:,[2,0]]]);A=sp.coo_matrix((np.ones(len(e)),(e[:,0],e[:,1])),(n,n)).tocsr();A=((A+A.T)>0).astype(float);A=sp.diags(1/np.maximum(np.asarray(A.sum(1)).ravel(),1))@A
def soft(D,k):
    for _ in range(k):D=.5*D+.5*(A@D)
    return D
E=[soft(field({s:.5}),3) for s in SL];print('now',sizes(V).round(3));out={}
for name,want in SIZE.items():
    mus=dict(standard=.9,lean=.78,strong=1.,compact=.95)[name];le=dict(standard=.45,lean=.7,strong=.35,compact=.4)[name];base=soft(field({'armslegs/l-upperarm-shoulder-muscle':dict(standard=.35,lean=.1,strong=.6,compact=.4)[name],'torso/torso-muscle-dorsi':dict(standard=.25,lean=.1,strong=.5,compact=.3)[name],'armslegs/l-lowerleg-muscle':.3,'stomach/stomach-tone':.3},mus,le),3);x=np.array([0,0,1,0,.5,.5,.5,1.5]);want=np.array(want)
    for _ in range(20):
        v=V+base+sum(a*b for a,b in zip(x,E));s=sizes(v);er=want-s
        if abs(er).max()<.002:break
        K=np.stack([(sizes(v+.2*b)-s)/.2 for b in E],1);x+=np.clip(np.linalg.solve(K,er),-1.2,1.2)*.8;x=np.clip(x,-4,4)
    D=v-V;D=.5*(D+D[(mir:=__import__('scipy.spatial',fromlist=['cKDTree']).cKDTree(V).query(V*[-1,1,1])[1])]*[-1,1,1]);out[name]=D.astype(np.float32);print(name,'sizes',sizes(V+D).round(3),'off by at most %.1f mm'%(abs(want-sizes(V+D)).max()*1000),'sliders',x.round(2),'moved',(np.linalg.norm(D,axis=1).max()*1000).round(0),'mm')
np.savez_compressed(OUT,**out)
