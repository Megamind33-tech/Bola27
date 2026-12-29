# Different ways of running: one stride pair each from different people recorded in the CMU Graphics Lab Motion Capture Database (mocap.cs.cmu.edu,
# free to use; BVH files at github.com/una-dinosauria/cmu-mocap), turned onto our skeleton. python3 art/gaits.py <folder of bvh> all|names
import sys,os,json,csv,struct;import numpy as np;import bvh;from glb import load
D,LIST=sys.argv[1:3];OUT=os.path.dirname(os.path.abspath(__file__))+'/../game/assets/athlete/'
STYLES=sorted(f[:-4] for f in os.listdir(D)) if LIST=='all' else LIST.split(',')
j,_=load(OUT+'athlete.glb');JI=j['skins'][0]['joints'];BN=[j['nodes'][i]['name'] for i in JI];par={c:i for i,n in enumerate(j['nodes']) for c in n.get('children',[])};UP=[JI.index(par[i]) if par.get(i) in JI else -1 for i in JI];OFF=np.array([j['nodes'][i].get('translation',[0]*3) for i in JI])
MAP=dict(hips='Hips',spine='LowerBack',chest='Spine1',neck='Neck',head='Head',clav_='Shoulder',uparm_='Arm',loarm_='ForeArm',hand_='Hand',thigh_='UpLeg',shin_='Leg',foot_='Foot',toe_='ToeBase');KID=dict(uparm_='loarm_',loarm_='hand_',thigh_='shin_',shin_='foot_',foot_='toe_');SK=dict(uparm_='ForeArm',loarm_='Hand',thigh_='Leg',shin_='Foot',foot_='ToeBase')
def src(n):
    if n[-2:] in('_L','_R'):return ('Left' if n[-1]=='L' else 'Right')+MAP[n[:-1]]
    return MAP[n]
def arc(a,b):
    a=a/np.linalg.norm(a);b=b/np.linalg.norm(b);v=np.cross(a,b);c=a@b;K=np.array([[0,-v[2],v[1]],[v[2],0,-v[0]],[-v[1],v[0],0]]);return np.eye(3)+K+K@K/(1+c)
def quat(M):
    w=np.sqrt(np.maximum(0,1+M[...,0,0]+M[...,1,1]+M[...,2,2]))/2;q=np.stack([np.copysign(np.sqrt(np.maximum(0,1+M[...,0,0]-M[...,1,1]-M[...,2,2]))/2,M[...,2,1]-M[...,1,2]),np.copysign(np.sqrt(np.maximum(0,1-M[...,0,0]+M[...,1,1]-M[...,2,2]))/2,M[...,0,2]-M[...,2,0]),np.copysign(np.sqrt(np.maximum(0,1-M[...,0,0]-M[...,1,1]+M[...,2,2]))/2,M[...,1,0]-M[...,0,1]),w],-1);return q/np.linalg.norm(q,axis=-1,keepdims=True)
def slerpish(q,t): # continuous sampling, neighbours are close
    q=q.copy()
    for i in range(1,len(q)):q[i]*=np.where((q[i]*q[i-1]).sum(-1,keepdims=True)<0,-1,1)
    a=np.floor(t).astype(int);k=(t-a)[:,None,None];r=q[a]*(1-k)+q[a+1]*k;return r/np.linalg.norm(r,axis=-1,keepdims=True)
N=32;LEG=-(OFF[BN.index('shin_L')][1]+OFF[BN.index('foot_L')][1]);out=[];meta={}
for st in STYLES:
    M=bvh.load(f'{D}/{st}.bvh');ix=M['ix'];P,W=M['P'],M['W'];h=P[:,ix['Hips']];v=np.gradient(bvh.smooth(h,61),axis=0)*120;yaw=np.unwrap(np.arctan2(v[:,0],v[:,2]));sp=np.hypot(v[:,0],v[:,2])
    f=np.stack([np.sin(yaw),0*yaw,np.cos(yaw)],1);gap=((P[:,ix['RightToeBase']]-P[:,ix['LeftToeBase']])*f).sum(1);g=bvh.smooth(gap,13);best=(9e9,)
    for p in range(4,len(g)-70,3):
        for T in range(64,112,2):
            q=p+T
            if q>=len(g)-3 or np.ptp(g[p:q])<.5:continue
            e=np.abs(W[p]-W[q]).mean()*6+np.abs((W[p+2]-W[p])-(W[q+2]-W[q])).mean()*12+abs(yaw[q]-yaw[p])*2+np.ptp(yaw[p:q])-min(sp[p:q].mean(),7)*.3;best=min(best,(e,p,q))
    if best[0]>1e9:print(st,'no stride');continue
    e,p,q=best;T=q-p;lead=int(np.argmax(g[p:q]))/T;idx=np.arange(p,min(q+2,len(W)));y=yaw[p]+(yaw[q]-yaw[p])*(idx-p)/T;c,s=np.cos(-y),np.sin(-y);o=0*c;Ry=np.stack([np.stack([c,o,s],-1),np.stack([o,o+1,o],-1),np.stack([-s,o,c],-1)],-2)
    G=np.zeros((len(idx),21,3,3));SO=M['off'];rest=[]
    for k,n in enumerate(BN):
        A=np.eye(3)
        if n[:-1] in KID:A=arc(OFF[BN.index(KID[n[:-1]]+n[-1])],SO[ix[('Left' if n[-1]=='L' else 'Right')+SK[n[:-1]]]])
        G[:,k]=Ry@W[idx][:,ix[src(n)]]@A
    # toes keep our own flat-foot rest: the source foot's rest slope differs
    L=np.stack([G[:,k] if UP[k]<0 else np.swapaxes(G[:,UP[k]],1,2)@G[:,k] for k in range(21)],1);Q=quat(L);t=((np.arange(N)/N-.10+lead)%1)*T;S0=slerpish(Q,t)
    d=quat(L[T])*1.0;d0=quat(L[0]) # close the loop
    for i in range(N):
        k=t[i]/T;tgt=d0*np.sign((d0*d).sum(-1,keepdims=True));fix=S0[i]*1.0;fix=fix+(tgt-d)*(k**3);S0[i]=fix/np.linalg.norm(fix,axis=-1,keepdims=True)
    H=h[idx]-0;x=np.einsum('nij,nj->ni',Ry,H-h[p]);sc=LEG/-(SO[ix['LeftLeg']][1]+SO[ix['LeftFoot']][1]);u=(idx-p)/T;x-=np.outer(u,x[T]);hp=np.stack([np.interp(t,idx-p,x[:,c]) for c in range(3)],1)*sc
    # height: the lower boot rolls just on the grass at its lowest
    from numpy import einsum
    def fk(q,h):
        R=np.zeros((N,21,3,3));X=np.zeros((N,21,3));qx,qy,qz,qw=[q[...,i] for i in range(4)];m=np.stack([np.stack([1-2*(qy*qy+qz*qz),2*(qx*qy-qz*qw),2*(qx*qz+qy*qw)],-1),np.stack([2*(qx*qy+qz*qw),1-2*(qx*qx+qz*qz),2*(qy*qz-qx*qw)],-1),np.stack([2*(qx*qz-qy*qw),2*(qy*qz+qx*qw),1-2*(qx*qx+qy*qy)],-1)],-2)
        for k in range(21):
            if UP[k]<0:R[:,k]=m[:,k];X[:,k]=h
            else:R[:,k]=R[:,UP[k]]@m[:,k];X[:,k]=X[:,UP[k]]+R[:,UP[k]]@OFF[k]
        return X
    X=fk(S0,hp);low=np.minimum(X[:,BN.index('toe_L'),1]-.022,np.minimum(X[:,BN.index('toe_R'),1]-.022,np.minimum(X[:,BN.index('foot_L'),1],X[:,BN.index('foot_R'),1])-.088));hp[:,1]-=np.sort(low)[2];X=fk(S0,hp)
    di=np.hypot(*(h[q]-h[p])[[0,2]])*sc;kn=[bvh.ang(X[:,BN.index('thigh_'+z)],X[:,BN.index('shin_'+z)],X[:,BN.index('foot_'+z)]) for z in 'LR'];th=[np.degrees(np.arctan2((X[:,BN.index('shin_'+z)]-X[:,BN.index('thigh_'+z)])[:,2],-(X[:,BN.index('shin_'+z)]-X[:,BN.index('thigh_'+z)])[:,1])) for z in 'LR']
    # the stride that keeps the boot that carries him still on the grass
    vs=[]
    for z in 'LR':
        t_=X[:,BN.index('toe_'+z)]*.6+X[:,BN.index('foot_'+z)]*.4;lo=np.minimum(X[:,BN.index('toe_'+z),1],X[:,BN.index('foot_'+z),1]-.066);d_=(np.roll(t_[:,2],-1)-np.roll(t_[:,2],1))/2;vs+=[-d_[i]*N for i in range(N) if lo[i]<lo.min()+.035 and d_[i]<0]
    grip=float(np.median(vs));print('grip %.2f'%grip,end=' ')
    meta[st]=dict(grip=round(grip,3),at=len(out)*N,stride=round(di,3),time=round(T/120,3));out.append(np.concatenate([hp,S0.reshape(N,84)],1));print(f"{st:8s} len{len(P):4d} e{e:6.2f} T{T:3d} {di/(T/120):4.1f}m/s stride {di:4.2f} hip {hp[:,1].min():.2f}-{hp[:,1].max():.2f} thigh {th[1].min():4.0f}..{th[1].max():3.0f} knee min {kn[1].min():3.0f}")
np.concatenate(out).astype('<f4').tofile(OUT+'gaits.bin');json.dump(dict(n=N,bones=BN,styles=meta),open(OUT+'gaits.json','w'),separators=(',',':'));print(os.path.getsize(OUT+'gaits.bin')//1024,'KB')
