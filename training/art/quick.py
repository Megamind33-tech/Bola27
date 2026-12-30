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
