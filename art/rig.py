# Game skeleton (23 bones) from the MakeHuman rig, and retargeting of CMU motion onto it.
from human import *
import bvh
BN=['hips','spine','chest','neck','head']+[a+s for s in('.L','.R') for a in('clav','uparm','loarm','hand','thigh','shin','foot','toe')]
MH={'hips':'root','spine':'spine04','chest':'spine02','neck':'neck01','head':'head','clav':'clavicle','uparm':'upperarm01','loarm':'lowerarm01','hand':'wrist','thigh':'upperleg01','shin':'lowerleg01','foot':'foot','toe':'toe1-1'}
PA={'hips':None,'spine':'hips','chest':'spine','neck':'chest','head':'neck','clav':'chest','uparm':'clav','loarm':'uparm','hand':'loarm','thigh':'hips','shin':'thigh','foot':'shin','toe':'foot'}
def side(n):return n[-2:] if n[-2:] in('.L','.R') else ''
base=lambda n:n[:-2] if side(n) else n
mh=lambda n:MH[base(n)]+side(n)
def par(n):
    p=PA[base(n)];return None if p is None else p+side(n) if p in('clav','uparm','loarm','thigh','shin','foot') else p
RACE={'caucasian':.3,'african':.7}
V=person(RACE,muscle=.8,lean=.5,height=.04);V=V-[0,V[:13380,1].min(),0];V*=.1
JT={k:V[v].mean(0) for k,v in SK['joints'].items()};H=np.array([JT[SK['bones'][mh(n)]['head']] for n in BN])
for s in('.L','.R'): # toe hinge at the ball of the foot
    k=BN.index('toe'+s);f=H[BN.index('foot'+s)];H[k]=[f[0]+(H[k][0]-f[0])*.4,.025,H[k][2]]
def curl():
    global V
    from collections import defaultdict
    O=V.copy()
    for sd in('.L','.R'):
        wr=JT[SK['bones']['wrist'+sd]['head']];k1=JT[SK['bones']['finger2-1'+sd]['head']];k5=JT[SK['bones']['finger5-1'+sd]['head']];pn=np.cross(k1-wr,k5-wr);pn/=np.linalg.norm(pn);tp=JT[SK['bones']['finger3-3'+sd]['tail']]
        if pn[1]>0:pn=-pn # palm faces down in the rest pose
        for f in range(2,6):
            M=np.eye(3);T=np.zeros(3)
            for j in(1,2,3):
                b=SK['bones'][f'finger{f}-{j}{sd}'];h=JT[b['head']];t=JT[b['tail']];d=t-h;ax=np.cross(d,pn);ax/=np.linalg.norm(ax);a=np.radians((18,34,24)[j-1]+(f-2)*4);K=np.array([[0,-ax[2],ax[1]],[ax[2],0,-ax[0]],[-ax[1],ax[0],0]]);R=np.eye(3)+np.sin(a)*K+(1-np.cos(a))*K@K
                T=M@(h-R@h)+T;M=M@R
                for v,w in WT[f'finger{f}-{j}{sd}']:V[v]+=w*(M@O[v]+T-O[v])
curl()
IX={n:i for i,n in enumerate(BN)};PI=[IX[par(n)] if par(n) else -1 for n in BN]
OW={mh(n):n for n in BN}
def owner(b):
    if b.startswith('toe') and '.' in b:return 'toe'+b[-2:]
    while b not in OW:b=SK['bones'][b]['parent']
    return OW[b]
A=np.zeros((len(V),len(BN)))
for b,l in WT.items():
    if b in SK['bones']:
        i=IX[owner(b)]
        for v,w in l:A[v,i]+=w
bad=A.sum(1)<.3
from scipy.spatial import cKDTree
kt=cKDTree(V[:13380]);A[bad]=A[:13380][kt.query(V[bad])[1]];A/=A.sum(1,keepdims=True)
def al(a,b):
    a=a/np.linalg.norm(a);b=b/np.linalg.norm(b);c=np.cross(a,b);s=np.linalg.norm(c);d=a@b
    if s<1e-7:return np.eye(3)
    k=c/s;K=np.array([[0,-k[2],k[1]],[k[2],0,-k[0]],[-k[1],k[0],0]]);return np.eye(3)+s*K+(1-d)*K@K
CM={'hips':'Hips','spine':'Spine','chest':'Spine1','neck':'Neck1','head':'Head','clav':'Shoulder','uparm':'Arm','loarm':'ForeArm','hand':'Hand','thigh':'UpLeg','shin':'Leg','foot':'Foot','toe':'ToeBase'}
cm=lambda n:({'.L':'Left','.R':'Right'}[side(n)] if side(n) else '')+CM[base(n)]
TIP={'uparm':'loarm','loarm':'hand','thigh':'shin','shin':'foot','foot':'toe'}
def retarget(f):
    m=bvh.load(f'mh/mc/{f}.bvh');W=m['W'];S=np.zeros((m['n'],len(BN),3,3))
    ro=np.zeros((len(m['names']),3))
    for i,q in enumerate(m['par']):ro[i]=(ro[q] if q>=0 else 0)+m['off'][i]*(q>=0)
    for n in BN:
        i=IX[n];src=m['ix'][cm(n)];M=np.eye(3);b=base(n)
        if b in TIP:
            t=TIP[b]+side(n);M=al(H[IX[t]]-H[i],ro[m['ix'][cm(t)]]-ro[src])
        elif b=='hand':M=al(H[i]-H[IX['loarm'+side(n)]],np.array([1. if side(n)=='.L' else -1,0,0]))
        if b=='foot': # keep the sole's own pitch: only yaw comes from the bone line
            M=np.eye(3)
        S[:,i]=W[:,src]@M
    leg=lambda a:np.linalg.norm(a[0]-a[1])+np.linalg.norm(a[1]-a[2])
    k=leg([H[IX[x+'.L']] for x in('thigh','shin','foot')])/leg([ro[m['ix']['Left'+x]] for x in('UpLeg','Leg','Foot')])
    root=m['P'][:,m['ix']['Hips']]*k
    return S,root,k
SO=np.array([i for i in range(13380) if A[i,[IX[x] for x in('foot.L','foot.R','toe.L','toe.R')]].sum()>.9 and V[i,1]<.03])
def pose(S,root): # joint positions and skin matrices
    n=len(S);J=np.zeros((n,len(BN),3))
    for i,p in enumerate(PI):J[:,i]=root+0 if p<0 else J[:,p]+np.einsum('nij,j->ni',S[:,p],H[i]-H[p])
    return J
def skin(P,w,S,J):
    o=np.zeros((len(P),3))
    for i in range(len(BN)):
        k=w[:,i]>0
        if k.any():o[k]+=w[k,i:i+1]*((P[k]-H[i])@S[i].T+J[i])
    return o
def ground(S,root,sm=9):
    J=pose(S,root);lo=np.array([skin(V[SO],A[SO],S[i],J[i])[:,1].min() for i in range(len(S))]);return lo
if __name__=='__main__':
    print('height',np.ptp(V[:13380,1]));
    for f in('09_01','35_22','10_03','11_01'):
        S,r,k=retarget(f);lo=ground(S,r);print(f,'scale',round(k,3),'lowest foot',np.round(np.percentile(lo,[0,10,50,90]),3))
