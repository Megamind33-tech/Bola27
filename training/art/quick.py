# Two passes no free recording has, made out of recorded ones. Only the kicking leg is told when to do what; every joint keeps to angles a real man's leg went through.
import numpy as np
from mathutils import Matrix,Vector
LEG=['Bip01 R '+x for x in ('Thigh','Calf','Foot','Toe0')]
def ramp(x,a,b):k=np.clip((x-a)/(b-a),0,1);return k*k*(3-2*k)
def path(knots,n,fps):
    """goes through (second, frame) points without a corner"""
    t=np.arange(-12,n+12)/fps;K=np.array(knots,float);v=np.interp(t,K[:,0],K[:,1]);v[t<0]+=(t[t<0])*fps;w=np.hanning(15)[1:-1];return np.convolve(v,w/w.sum(),'same')[12:-12]
def turn(f,m):
    h=f[LEG[0]].translation.copy();r=Matrix.Translation(h)@m@Matrix.Translation(-h)
    for b in LEG:f[b]=r@f[b]
def wide(fr,hit,fps=120,by=.65):
    """the side-foot pass with the leg turned across at the hip: the ball leaves to the side of a man who runs on"""
    out=[]
    for i,f in enumerate(fr):
        s=i/fps-hit;w=ramp(s,-.3,-.05)*(1-ramp(s,.12,.46));f={b:m.copy() for b,m in f.items()}
        if w>0:turn(f,Matrix.Rotation(by*w,4,'Z'))
        out.append(f)
    return out
def heel(fr,a,fps=120):
    """a walking man's right foot goes round the ball, and the same swing played backwards brings the heel into it. fr starts at frame a of the recording"""
    n=int(1.2*fps);LG=path([(0,145),(.167,165),(.4,202),(.45,203),(.58,174),(.64,173),(.92,207),(1.3,252)],n,fps);BO=path([(0,145),(.25,175),(.53,191),(.92,207),(1.3,252)],n,fps);out=[]
    def at(x):
        x=np.clip(x-a,0,len(fr)-1.001);i=int(x);k=x-i;p,q=fr[i],fr[i+1];return {b:Matrix.LocRotScale(p[b].translation.lerp(q[b].translation,k),p[b].to_quaternion().slerp(q[b].to_quaternion() if p[b].to_quaternion().dot(q[b].to_quaternion())>=0 else -q[b].to_quaternion(),k),p[b].to_scale()) for b in p}
    for i in range(n):
        s=i/fps;f=at(BO[i]);g=at(LG[i]);m=f['Bip01 Pelvis']@g['Bip01 Pelvis'].inverted()
        for b in LEG:f[b]=m@g[b]
        w=ramp(s,.12,.3)*(1-.3*ramp(s,.38,.54))*(1-ramp(s,.6,.95))
        if w>0:turn(f,Matrix.Rotation(.31*w,4,'Y')) # round the ball, and back beside the standing foot, so that the ball gets past it
        out.append(f)
    return out
def stride(fr,ahead,side,stand,fps=120):
    """a move recorded almost on the spot, done while he travels (metres a second, ahead and to his left). stand: for the left and the right foot, the seconds it stands, from and to:
    there it stays on its spot, and it covers the way while it is in the air. The legs reach for it at hip and knee; if they cannot, the hips go down a little"""
    n=len(fr);t=np.arange(n)/fps;V=np.array([side,-ahead,0.]);v3=lambda m:np.array(m.translation[:]);unit=lambda v:v/np.linalg.norm(v);go={}
    for s,st in zip('LR',stand):
        K=[(a,(a+b)/2) for a,b in st];x=np.zeros(n)
        for q,(a,b) in enumerate(st):
            x[(t>=a)&(t<=b)]=(a+b)/2
            if q:p=st[q-1];w=(t>p[1])&(t<a);u=ramp(t[w],p[1],a);x[w]=(p[0]+p[1])/2*(1-u)+(a+b)/2*u
        x[t<st[0][0]]=t[t<st[0][0]]+(st[0][0]+st[0][1])/2-st[0][0];x[t>st[-1][1]]=t[t>st[-1][1]]+(st[-1][0]+st[-1][1])/2-st[-1][1];go[s]=np.outer(x,V)
    B=np.outer(t,V);low=np.zeros(n)
    for s in 'LR':
        for i,f in enumerate(fr):
            h,k,c=(v3(f[f'Bip01 {s} {j}']) for j in('Thigh','Calf','Foot'));full=(np.linalg.norm(k-h)+np.linalg.norm(c-k))*.992;g=c+go[s][i]-B[i]-h;r=np.hypot(g[0],g[1]);low[i]=max(low[i],-g[2]-np.sqrt(max(full**2-r*r,.01)))
    low=np.maximum(low,0);w=np.hanning(39)[1:-1];w/=w.sum();low=np.array([low[max(0,i-9):i+10].max() for i in range(n)]);low=np.convolve(np.pad(low,18,'edge'),w,'valid');print('STRIDE hips lower by at most %.3f'%low.max());out=[]
    for i,f in enumerate(fr):
        m=Matrix.Translation(Vector(B[i]-[0,0,low[i]]));f={b:m@x for b,x in f.items()}
        for s in 'LR':
            U,A,F,T=(f'Bip01 {s} {j}' for j in('Thigh','Calf','Foot','Toe0'));h,k,c=v3(f[U]),v3(f[A]),v3(f[F]);g=v3(fr[i][F])+go[s][i];l1=np.linalg.norm(k-h);l2=np.linalg.norm(c-k);d=g-h;r=min(np.linalg.norm(d),(l1+l2)*.999);d=unit(d);g=h+d*r
            u=unit(c-h);bend=(k-h)-((k-h)@u)*u;bend=bend+np.array([0,-.01,0]);bend=unit(bend-(bend@d)*d);x=(l1*l1-l2*l2+r*r)/(2*r);k2=h+d*x+bend*np.sqrt(max(l1*l1-x*x,0))
            for b,p,q,o in((U,k-h,k2-h,h),(A,c-k,g-k2,k2)):
                R=Vector(p).rotation_difference(Vector(q)).to_matrix().to_4x4();M=f[b].copy();M.translation=(0,0,0);f[b]=Matrix.Translation(Vector(o))@R@M
            for b in(F,T):f[b]=Matrix.Translation(Vector(g-c))@f[b]
        out.append(f)
    return out
def between(fr,x):
    x=float(np.clip(x,0,len(fr)-1.001));i=int(x);k=x-i;p,q=fr[i],fr[i+1];o={}
    for b in p:
        u=p[b].to_quaternion();v=q[b].to_quaternion();o[b]=Matrix.LocRotScale(p[b].translation.lerp(q[b].translation,k),u.slerp(v if u.dot(v)>=0 else -v,k),p[b].to_scale())
    return o
def skip(fr,a,b,n):
    """leaves out what lies between frames a and b: over n frames the first part turns into the second"""
    out=fr[:a]
    for i in range(n):
        p,q=fr[a+i],fr[b+i];k=float(ramp(i,0,n-1));o={}
        for x in p:
            u=p[x].to_quaternion();v=q[x].to_quaternion();o[x]=Matrix.LocRotScale(p[x].translation.lerp(q[x].translation,k),u.slerp(v if u.dot(v)>=0 else -v,k),p[x].to_scale())
        out.append(o)
    return out+fr[b+n:]
def scissor(fr,knots,fps=120):
    """a bicycle kick: the leg that does not kick goes up first and waits there while the other whips past it. knots: (second, second of the recording its left leg is taken from)"""
    at=path(knots,len(fr),fps)*fps;out=[]
    for i,f in enumerate(fr):
        g=between(fr,at[i]);m=f['Bip01 Pelvis']@g['Bip01 Pelvis'].inverted();f=dict(f)
        for b in LEG:b=b.replace(' R ',' L ');f[b]=m@g[b]
        out.append(f)
    return out
