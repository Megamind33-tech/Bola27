# The master man in a pose: turns are given about each bone's own directions (x the hinge, y along the bone), in degrees, or as a direction to point in.
import numpy as np
def turn(ax,deg):
    a=np.radians(deg);ax=np.asarray(ax,float);ax=ax/np.linalg.norm(ax);K=np.array([[0,-ax[2],ax[1]],[ax[2],0,-ax[0]],[-ax[1],ax[0],0]]);return np.eye(3)+np.sin(a)*K+(1-np.cos(a))*K@K
def between(a,b):
    a=a/np.linalg.norm(a);b=b/np.linalg.norm(b);c=np.cross(a,b);s=np.linalg.norm(c);d=a.dot(b)
    if s<1e-8:return np.eye(3) if d>0 else turn([1,0,0] if abs(a[0])<.9 else [0,1,0],180)
    return turn(c,np.degrees(np.arctan2(s,d)))
def along(R): # how far a turn (in the bone's own directions) rolls it about its length
    w=np.sqrt(max(0,1+np.trace(R)))/2;y=(R[0,2]-R[2,0])/(4*w) if w>1e-6 else 1.;return np.degrees(2*np.arctan2(y,w))
def part(R,k): # so much of a turn
    a=np.degrees(np.arccos(np.clip((np.trace(R)-1)/2,-1,1)));w=np.array([R[2,1]-R[1,2],R[0,2]-R[2,0],R[1,0]-R[0,1]]);return turn(w,a*k) if np.linalg.norm(w)>1e-7 else np.eye(3)
def swing(R):return R@turn([0,1,0],-along(R)) # the turn without its roll
class Master:
    def __init__(s,f):
        d=np.load(f);s.names=[str(x) for x in d['names']];s.ix={n:i for i,n in enumerate(s.names)};s.par=d['parent'];s.H=d['head'];s.T=d['tail'];s.A=d['axes'];s.V=d['V'];s.W=d['W'];s.tri=d['tri'];s.tuv=d['tuv'];s.UV=d['UV']
        s.L=[s.A[s.par[i]].T@s.A[i] if s.par[i]>=0 else s.A[i] for i in range(len(s.names))];s.O=[s.A[s.par[i]].T@(s.H[i]-s.H[s.par[i]]) if s.par[i]>=0 else s.H[i] for i in range(len(s.names))]
    def fk(s,turns={},point={},hips=None):
        """turns: {bone: 3x3 in its own directions}; point: {bone: (world direction, roll in degrees)}"""
        n=len(s.names);G=np.zeros((n,3,3));P=np.zeros((n,3));Q=[np.eye(3)]*n
        for i,b in enumerate(s.names):
            p=s.par[i];g=(G[p] if p>=0 else np.eye(3))@s.L[i];P[i]=(P[p]+G[p]@s.O[i]) if p>=0 else s.O[i]
            if b=='Hips' and hips is not None:P[i]=P[i]+hips
            if b in point:d,r=point[b];q=g.T@between(g[:,1],np.asarray(d,float))@g@turn([0,1,0],r)
            else:q=turns.get(b,np.eye(3))
            if b.endswith('Half'):q=part(swing(Q[p]) if 'Hip' in b else Q[p],-.5)
            if 'Twist' in b:
                S='Left' if b[0]=='L' else 'Right'
                if 'LowerArm' in b:h=S+'Hand';k=turns.get(h);q=turn([0,1,0],along(k)*(.5 if b[-1]=='2' else 1)) if k is not None else np.eye(3) # the forearm turns with the hand
                else:q=turn([0,1,0],-along(Q[p])*(.5 if b[-1]=='2' else 1)) # the skin at the shoulder and the hip does not roll with the bone
            Q[i]=q;G[i]=g@q
        return G,P
    def skin(s,G,P):
        o=np.zeros_like(s.V)
        for i in range(len(s.names)):
            w=s.W[:,i];k=w>0
            if k.any():o[k]+=w[k,None]*((s.V[k]-s.H[i])@(G[i]@s.A[i].T).T+P[i])
        return o
