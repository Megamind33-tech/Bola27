# The master's hand posed like the photographed one, joint by joint, then drawn on to its skin.
import numpy as np
from pose import between
PX=dict(Hand=(285,60),Thumb=((430,85),(505,165),(572,218),(646,250)),Index=((468,325),(533,412),(568,492),(592,554)),Middle=((395,318),(430,472),(443,570),(453,643)),Ring=((310,318),(308,469),(298,562),(297,639)),Little=((228,325),(206,422),(178,489),(155,552)))
PARTS=dict(Thumb=('Metacarpal','Proximal','Distal'))
def lay(d,V,tri,ao,J,S,snug,SV,SF):
    s=1 if S=='Left' else -1;names=[str(n) for n in d['names']];tail={n:t for n,t in zip(names,d['tail'])};m=np.array([-1 if S=='Left' else 1,1,1.]) # the real one is a right hand
    k=(SV[SF][:,:,0]<-.27).all(1)&(SV[SF][:,:,1]<1.0).all(1)&(SV[SF][:,:,1]>.70).all(1);f=SF[k];u,inv=np.unique(f,return_inverse=True);HV=SV[u];HF=inv.reshape(-1,3)
    def at(p):
        z=(p[0]/700-.5)*.24+.03;y=.84+(.5-p[1]/700)*.24;q=HV[np.hypot(HV[:,1]-y,HV[:,2]-z)<.0035];return np.array([(q[:,0].min()+q[:,0].max())/2,y,z])
    R={'Hand':at(PX['Hand'])};G={'Hand':J[S+'Hand']*m};nx={}
    for F in('Thumb','Index','Middle','Ring','Little'):
        P=PARTS.get(F,('Proximal','Intermediate','Distal'));q=[at(p) for p in PX[F]];g=[J[S+F+p]*m for p in P]+[tail[S+F+P[2]]*m]
        for i,p in enumerate(P):R[F+p],G[F+p],nx[F+p]=q[i],g[i],(q[i+1],g[i+1])
    def frame(A):y=(A['MiddleProximal']-A['Hand']);z=A['IndexProximal']-A['LittleProximal'];y=y/np.linalg.norm(y);x=np.cross(y,z);x/=np.linalg.norm(x);return np.stack([x,y,np.cross(x,y)],1)
    Rh=frame(R)@frame(G).T;sc=np.linalg.norm(R['MiddleProximal']-R['Hand'])/np.linalg.norm(G['MiddleProximal']-G['Hand']);T={'Hand':(Rh*sc,G['Hand'],R['Hand'])}
    for b,(q1,g1) in nx.items():
        g=g1-G[b];r=q1-R[b];lg,lr=np.linalg.norm(g),np.linalg.norm(r);y=g/lg;B=between(Rh@y,r/lr)@Rh;T[b]=(B@(np.eye(3)*sc+np.outer(y,y)*(lr/lg-sc)),G[b],R[b])
    W=d['W'];hw=np.zeros(len(V));M=np.zeros((len(V),3,3));X=np.zeros_like(V);Vm=V*m
    for i,n in enumerate(names):
        if not n.startswith(S):continue
        b=n[len(S):];b='Hand' if b not in T and 'LowerArm' in b else b
        if b not in T:continue
        A,g,r=T[b];w=W[:,i];hw+=w*(names[i][len(S):] in T);M+=w[:,None,None]*A;X+=w[:,None]*((Vm-g)@A.T+r)
    t=tri[(hw[tri]>.02).all(1)];ids=np.unique(t);tl=np.searchsorted(ids,t)
    if S=='Left':tl=tl[:,::-1]
    Q,D=snug(X[ids],tl,ao[ids],None,None,-1,.007,(300,150,80,40,25,16,10,8,6,5),on=(HV,HF));return ids,Q,X[ids],M[ids]@np.diag(m)
