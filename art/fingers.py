# Gives the footballer real fingers: two joints in each of four fingers and in each thumb, with the hand's own weight shared out along them.
# Called by tailor.py. The joints hang from the hips in the file, after the legs, so that the engine's 21 bones keep their numbers; player.gd moves them to the hands.
import numpy as np
from scipy.sparse import csr_matrix
from scipy.sparse.csgraph import dijkstra
HAND=np.array([.614054,1.090214,.088326]);HIPS=np.array([0,.9666,0])
# knuckle, middle joint, tip, in metres from the wrist of the left hand
F_=dict(index=((.060,-.055,.050),(.069,-.093,.060),(.048,-.130,.066)),middle=((.060,-.062,.029),(.073,-.101,.037),(.041,-.138,.045)),ring=((.059,-.062,.010),(.070,-.100,.015),(.036,-.127,.018)),little=((.054,-.060,-.010),(.060,-.091,-.010),(.028,-.108,-.007)),thumb=((.024,-.042,.049),(.019,-.068,.069),(.021,-.089,.083)))
def frame(name): # x of a finger joint is the axis it closes about; y runs along the finger
    a,b,c=map(np.array,F_[name]);ip=np.array(F_['index'][1]);x=np.cross(b-a,(ip-c) if name=='thumb' else (c-b));x/=np.linalg.norm(x);o=[]
    for p,q in((a,b),(b,c)):y=(q-p)/np.linalg.norm(q-p);X=x-y*(x@y);X/=np.linalg.norm(X);o.append(np.c_[X,y,np.cross(X,y)])
    return (a,b,c),o
def quat(M):
    w=np.sqrt(max(0,1+np.trace(M)))/2
    if w<.05:
        e,v=np.linalg.eig(M);i=np.argmin(abs(e-1));x=np.real(v[:,i]);x/=np.linalg.norm(x);t=np.arccos(np.clip((np.trace(M)-1)/2,-1,1));s=np.sin(t/2);A=np.array([[0,-x[2],x[1]],[x[2],0,-x[0]],[-x[1],x[0],0]]);R=np.eye(3)+np.sin(t)*A+(1-np.cos(t))*A@A;s=s if np.allclose(R,M,atol=1e-3) else -s;return [*(x*s),np.cos(t/2)]
    return [(M[2,1]-M[1,2])/(4*w),(M[0,2]-M[2,0])/(4*w),(M[1,0]-M[0,1])/(4*w),w]
def names(s):return ['%s%d_%s'%(f,i,s) for f in F_ for i in(1,2)]
def joints(s): # global rest of each, 4x4
    m=1 if s=='L' else -1;S=np.diag([m,1,1.]);o=[]
    for f in F_:
        (a,b,c),fr=frame(f)
        for p,R in((a,fr[0]),(b,fr[1])):M=np.eye(4);M[:3,:3]=S@R@np.diag([m,1,1.]);M[:3,3]=S@(HAND+p);o.append(M) # mirrored, and still right-handed
    return o
def share(P,Fc,J,W,hand,first): # P vertices, J W dense weights (n x joints); returns new dense weights with 20 more columns
    q,inv=np.unique(P.round(4),axis=0,return_inverse=True);inv=inv.ravel();f=inv[Fc];n=len(q);e=np.vstack([f[:,[0,1]],f[:,[1,2]],f[:,[2,0]]]);e=np.unique(np.sort(e,1),axis=0);e=e[e[:,0]!=e[:,1]];l=np.linalg.norm(q[e[:,0]]-q[e[:,1]],axis=1);G=csr_matrix((np.r_[l,l],(np.r_[e[:,0],e[:,1]],np.r_[e[:,1],e[:,0]])),(n,n));out=np.c_[W,np.zeros((len(P),20))];ease=lambda x:np.clip(x,0,1)**2*(3-2*np.clip(x,0,1))
    for si,s in enumerate('LR'):
        m=1 if s=='L' else -1;H=HAND*[m,1,1];tips=[int(np.argmin(np.linalg.norm(q-(H+np.array(c)*[m,1,1]),axis=1))) for a,b,c in F_.values()];D=dijkstra(G,indices=tips);near=D.argmin(0)
        for i,(a,b,c) in enumerate(F_.values()):
            a,b,c=(np.array(v)*[m,1,1] for v in(a,b,c));x=q-H;length=np.linalg.norm(b-a)+np.linalg.norm(c-b);on=(near==i)&(D[i]<length*1.12);u=(b-a)/np.linalg.norm(b-a);bis=u+(c-b)/np.linalg.norm(c-b);bis/=np.linalg.norm(bis)
            one=ease(((x-a)@u+.004)/.020)*on*ease((length*1.12-D[i])/.014);two=ease(((x-b)@bis+.007)/.014)*on;w=out[:,hand[si]].copy();o1,o2=one[inv],two[inv];k=first+si*10+i*2;out[:,k]=w*o1*(1-o2);out[:,k+1]=w*o1*o2;out[:,hand[si]]=w*(1-o1)
    return out
