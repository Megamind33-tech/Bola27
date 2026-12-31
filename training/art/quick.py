import re
# Two passes no free recording has, made out of recorded ones. Only the kicking leg is told when to do what; every joint keeps to angles a real man's leg went through.
import numpy as np
from mathutils import Matrix,Vector,Quaternion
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
HANG=re.compile('Thigh|Calf|Foot|Toe') # they hang from his lowest back joint, but stay where they are when he bends it
TOP=['Bip01 '+x for x in('Spine','Spine1','Spine2')]
def lean(f,deg,axis,par):
    """his back bends by so much about an axis, a third at each joint; he keeps looking where he looked"""
    f=dict(f);head=f['Bip01 Head'].to_quaternion()
    for t in TOP:
        o=f[t].translation.copy();M=Matrix.Translation(o)@Matrix.Rotation(np.radians(deg/3),4,Vector(axis))@Matrix.Translation(-o)
        for b in f:
            q=b
            while q and q!=t:q=par[q]
            if q==t and not HANG.search(b):f[b]=M@f[b]
    m=f['Bip01 Head'];o=m.translation.copy();q=m.to_quaternion();d=(q.slerp(head if q.dot(head)>=0 else -head,.6)@q.inverted()).to_matrix().to_4x4();M=Matrix.Translation(o)@d@Matrix.Translation(-o)
    for b in f:
        q=b
        while q and q!='Bip01 Head':q=par[q]
        if q:f[b]=M@f[b]
    return f
def back(f,rest):
    """degrees his chest is bent forward over his hips (backward: less than nothing), and his own left"""
    a,b=((f[t].to_quaternion()@rest[t].to_quaternion().inverted()) for t in('Bip01 Pelvis','Bip01 Spine2'));u=a.inverted()@(b@Vector((0,0,1)));return float(np.degrees(np.arctan2(-u.y,u.z))),a@Vector((1,0,0))
def brace(fr,want,rest,par,tuck=.75):
    """a back that is hollower than wanted is filled out: mostly his hips tuck under him, his legs left where they stand, and his chest comes over a little"""
    c=np.array([max(0,w-back(f,rest)[0]) for f,w in zip(fr,want)]);w=np.hanning(33)[1:-1];w/=w.sum();c=np.convolve(np.pad(c,15,'edge'),w,'valid');out=[]
    for f,k in zip(fr,c):
        if k>.2:
            left=back(f,rest)[1];o=(f['Bip01 L Thigh'].translation+f['Bip01 R Thigh'].translation)/2;M=Matrix.Translation(o)@Matrix.Rotation(np.radians(-tuck*k),4,left)@Matrix.Translation(-o);g={b:(m.copy() if HANG.search(b) else M@m) for b,m in f.items()}
            f=lean(g,float(k),left[:],par)
        out.append(f)
    return out,c
def palms(fr,holds,rest,skin,loose,par,fps=120):
    """hands that carry his weight: the palm lies open and flat on the grass and stays on its spot while elbow and wrist give way. holds: (side, from frame, to frame, does he push himself up on it, how much further ahead it stands);
    rest: the body's world rest matrices (there the hands are open); skin: {bone: points}; loose: how open his fingers are when they rest on nothing, for every frame"""
    v3=lambda m:np.array(m.translation[:]);unit=lambda v:v/np.linalg.norm(v);n=len(fr);fr=[dict(f) for f in fr];slerp=lambda u,v,k:u.slerp(v if u.dot(v)>=0 else -v,k);PLAN={}
    for s in 'LR':
        U,A,H=(f'Bip01 {s} {x}' for x in('UpperArm','Forearm','Hand'));F=[b for b in rest if b.startswith(f'Bip01 {s} Finger')];open_={b:rest[H].inverted()@rest[b] for b in F};at=lambda q:v3(rest[f'Bip01 {s} Finger{q}'])
        ahead=unit((at(1)+at(2)+at(3)+at(4))/4-v3(rest[H]));down=np.cross(ahead,at(1)-at(4));down=unit(down*np.sign(down@np.array([-1. if s=='L' else 1.,0,-1.])));level=np.stack([ahead,np.cross(down,ahead),down],1) # his palm as it is in the rest pose, where the arms hang at a slant
        flat=np.array([(rest[b]@Vector(p))[:] for b in [H]+F if b in skin for p in skin[b]])-v3(rest[H]);thick=float(np.percentile(flat@down,97));W=np.zeros(n);G=np.zeros((n,3));Q=[None]*n;push=np.zeros(n)
        for a,b,on,far in [h[1:] for h in holds if h[0]==s]:
            w=np.array([v3(fr[i][H]) for i in range(a,b+1)]);spot=np.median(w,0);spot[2]=thick+.002;c=(a+b)//2
            if on:sh=np.mean([v3(fr[i][U]) for i in range(a,b+1)],0);spot[:2]=spot[:2]*.35+sh[:2]*.65 # a hand that carries stands under its shoulder
            if on:way=np.mean([v3(fr[i]['Bip01 Neck'])-v3(fr[i]['Bip01 Pelvis']) for i in range(a,b+1)],0)[:2];way=unit(way);z=.5 if s=='L' else -.5;way=np.array([way[0]*np.cos(z)-way[1]*np.sin(z),way[0]*np.sin(z)+way[1]*np.cos(z)]) # fingers ahead and a little out
            else:way=unit(np.mean([v3(fr[i][H])-v3(fr[i][A]) for i in range(a,b+1)],0)[:2])
            spot[:2]+=way*far
            w3=np.array([way[0],way[1],0]);d3=np.array([0,0,-1.]);m=Matrix((np.stack([w3,np.cross(d3,w3),d3],1)@level.T).tolist())@rest[H].to_quaternion().to_matrix()
            for i in range(max(a-22,0),min(b+23,n)):
                k=ramp(i,a-22,a) if i<a else 1-ramp(i,b,b+22)
                if k>W[i]:W[i]=k;G[i]=spot;Q[i]=m.to_quaternion();push[i]=k*on
            print('PALM',s,a,b,'spot',spot.round(2),'he let it slide %.2f m'%np.linalg.norm((w-w.mean(0))[:,:2],axis=1).max(),'wrist height %.3f'%thick)
        PLAN[s]=(W,G,Q,push)
    # he leans over his hands until his arms reach the ground, elbows just off straight
    bend=np.zeros(n);AX=[None]*n
    for i,f in enumerate(fr):
        if not any(PLAN[s][3][i]>0 for s in 'LR'):continue
        t=v3(f['Bip01 Neck'])-v3(f['Bip01 Pelvis']);ax=unit(np.array([-t[1],t[0],0.]));AX[i]=ax
        for deg in range(0,46):
            g=lean(f,deg,ax,par) if deg else f;ok=True
            for s in 'LR':
                if PLAN[s][3][i]>.5:u,e,c=(v3(g[f'Bip01 {s} {x}']) for x in('UpperArm','Forearm','Hand'));ok&=np.linalg.norm(PLAN[s][1][i]-u)<=.985*(np.linalg.norm(e-u)+np.linalg.norm(c-e))
            if ok:break
        bend[i]=deg
    bend=np.minimum(bend,30);bend=np.array([bend[max(0,i-5):i+6].max() for i in range(n)]);w=np.hanning(33)[1:-1];w/=w.sum();bend=np.convolve(np.pad(bend,15,'edge'),w,'valid');last=None
    for i in range(n):
        if bend[i]>.2:
            t=v3(fr[i]['Bip01 Neck'])-v3(fr[i]['Bip01 Pelvis']);ax=AX[i] if AX[i] is not None else unit(np.array([-t[1],t[0],0.]));fr[i]=lean(fr[i],float(bend[i]),ax,par)
    if holds:print('PALM leans at most %.0f degrees'%bend.max())
    for s in 'LR':
        W,G,Q,_=PLAN[s];U,A,H=(f'Bip01 {s} {x}' for x in('UpperArm','Forearm','Hand'));F=[b for b in rest if b.startswith(f'Bip01 {s} Finger')];open_={b:rest[H].inverted()@rest[b] for b in F};local={b:skin[b] for b in [H]+F if b in skin}
        short=0
        for i,f in enumerate(fr):
            k=W[i];h,e,c=v3(f[U]),v3(f[A]),v3(f[H]);q=f[H].to_quaternion();loc={b:f[H].inverted()@f[b] for b in F};sc=f[H].to_scale()
            if k>0:
                q=slerp(q,Q[i],k);g=c*(1-k)+G[i]*k
                if k<1: # coming down or leaving, no finger goes into the grass
                    m=Matrix.LocRotScale(Vector(g),q,sc);w=max(k,float(loose[i]));P={b:m@Matrix.LocRotScale(loc[b].translation.lerp(open_[b].translation,w),slerp(loc[b].to_quaternion(),open_[b].to_quaternion(),w),loc[b].to_scale()) for b in F};P[H]=m
                    g[2]+=max(0,.002-min((x@Vector(p))[2] for b,x in P.items() if b in local for p in local[b]))
                l1=np.linalg.norm(e-h);l2=np.linalg.norm(c-e);d=g-h;r=np.linalg.norm(d)
                if k==1:short=max(short,r-(l1+l2)*.998)
                r=min(r,(l1+l2)*.998);d=unit(d);g=h+d*r;u=unit(c-h);bend=(e-h)-((e-h)@u)*u;bend=bend-(bend@d)*d;bend=unit(bend+np.array([0,0,.02*k]));bend=unit(bend-(bend@d)*d);x=(l1*l1-l2*l2+r*r)/(2*r);j=h+d*x+bend*np.sqrt(max(l1*l1-x*x,0))
                for b,p,z,o in((U,e-h,j-h,h),(A,c-e,g-j,j)):R=Vector(p).rotation_difference(Vector(z)).to_matrix().to_4x4();M=f[b].copy();M.translation=(0,0,0);f[b]=Matrix.Translation(Vector(o))@R@M
                c=g
            f[H]=Matrix.LocRotScale(Vector(c),q,sc);w=max(k,float(loose[i]))
            for b in F:f[b]=f[H]@Matrix.LocRotScale(loc[b].translation.lerp(open_[b].translation,w),slerp(loc[b].to_quaternion(),open_[b].to_quaternion(),w),loc[b].to_scale())
        print('PALM',s,'out of reach by at most %.3f'%short)
    return fr
def tempo(fr,knots,fps=120):
    """the same recording at another pace: knots = (second, frame of the recording)"""
    n=int(knots[-1][0]*fps)+1;return [between(fr,x) for x in path(knots,n,fps)]
def onto(fr,gr,a,b,n):
    """from frame a on the first recording turns into the second, from its frame b, over n frames; the second is first laid where the first man lies, pointing the way he points"""
    up=lambda f:(f['Bip01 Neck'].translation-f['Bip01 Pelvis'].translation);m=a+n//2;q=b+n//2;u,v=up(fr[m]),up(gr[q]);t=float(np.arctan2(u[1],u[0])-np.arctan2(v[1],v[0]));R=Matrix.Rotation(t,4,'Z');c=fr[m]['Bip01 Pelvis'].translation-R@gr[q]['Bip01 Pelvis'].translation;c[2]=0
    M=Matrix.Translation(c)@R;print('ONTO turned by %.0f degrees'%np.degrees(t));return skip(fr[:a+n]+[{x:M@w for x,w in f.items()} for f in gr[b:]],a,a+n,n)
def dive(fr,off,land,hold,tail,tilt=86.,low=.2):
    """a goalkeeper's leap becomes a full-length dive: off = the frame he leaves the ground, land = frames until he is down, hold = the frame of the recording whose reach he keeps, tail = frames he lies there.
    He flies on as fast as he left the ground, falls as anything falls, and his body goes over to the side until it lies along the grass. Shoulder and side come down first, the legs a moment later, and what speed he has left rolls him a little on to his chest."""
    H=np.array([f['Bip01 Pelvis'].translation[:] for f in fr]);v=(H[off+4]-H[off-8])/12*120;v[0]=max(v[0],2.9);up=lambda f:f['Bip01 Neck'].translation-f['Bip01 Pelvis'].translation
    lean=np.array([np.degrees(np.arctan2(up(f)[0],up(f)[2])) for f in fr]);out=[];T=land/120;vz=(low-H[off][2]+4.9*T*T)/T;p=Vector(H[off]);print('DIVE leaves at %.1f m/s, rises at %.1f, leaning %.0f degrees'%(v[0],vz,lean[off]))
    for i in range(off+land+tail):
        s=min(i,hold);x=(i-off+14)/(land+4);x=min(max(x,0),1);x=x*x*(3-2*x);down=ramp(i,off+land-6,off+land+10);want=lean[max(off-14,0)]*(1-x)+(tilt+7-17*down)*x;roll=22*ramp(i,off+land-6,off+land+34);a=(want-lean[s])*min(max((i-off+14)/16,0),1)
        if i>off:
            t=(i-off)/120;w=v[0] if i<=off+land else max(v[0]-7.5*(i-off-land)/120,0);p=Vector((p.x+w/120,p.y+v[1]*(.4 if i<off+land else 0)/120,max(H[off][2]+vz*t-4.9*t*t,low) if i<=off+land else low))
        else:p=Vector(H[i])
        M=Matrix.Translation(p)@Matrix.Rotation(np.radians(roll),4,'X')@Matrix.Rotation(np.radians(a),4,'Y')@Matrix.Translation(-fr[s]['Bip01 Pelvis'].translation);out.append({b:M@m for b,m in fr[s].items()})
    return out
def _chain(f,x,bones,tip,dirs,w):
    """points one joint after another: bones of the limb, where each of them should go, how much"""
    for k,(b,d) in enumerate(zip(bones,dirs)):
        o=f[f'Bip01 {x} {b}'].translation.copy();c=(f[f'Bip01 {x} {(bones+[tip])[k+1]}'].translation-o).normalized();q=Quaternion().slerp(c.rotation_difference(d.normalized()),w);M=Matrix.Translation(o)@q.to_matrix().to_4x4()@Matrix.Translation(-o)
        for n in f:
            if n.startswith(f'Bip01 {x} ') and any(y in n for y in bones[k:]+[tip]+(['Finger'] if tip=='Hand' else ['Toe0'])):f[n]=M@f[n]
def stretch(fr,a,b,legs,much=1.,land=999):
    """both arms go out to full length beyond his head from frame a to frame b, the hands a ball apart in front of his face; from frame legs on his legs trail together behind him, the upper knee a little bent"""
    for i,f in enumerate(fr):
        w=float(ramp(i,a,b))*much;v=float(ramp(i,legs,legs+26))*.9;g=float(ramp(i,land-6,land+20))
        up=(f['Bip01 Neck'].translation-f['Bip01 Pelvis'].translation).normalized();l=(f['Bip01 L UpperArm'].translation-f['Bip01 R UpperArm'].translation);l=(l-up*l.dot(up)).normalized();ahead=l.cross(up).normalized()
        if ahead.y>0 and abs(ahead.y)>.3:ahead=-ahead
        if w>0:
            _chain(f,'L',['UpperArm','Forearm'],'Hand',(up*.8+ahead*.6-l*.02,up*.93+ahead*.3-l*.12),w)
            _chain(f,'R',['UpperArm','Forearm'],'Hand',(up*.8+ahead*.55+l*.16,up*.93+ahead*.3+l*.2),w)
        if w>0: # the hands go on where the forearms point, palms to the ball, thumbs to each other; the forearm turns half of the way with them
            for x,sg in (('L',-1),('R',1)):
                H=f[f'Bip01 {x} Hand'].translation.copy();E=f[f'Bip01 {x} Forearm'].translation.copy();ax=(H-E).normalized();F=lambda q:f[f'Bip01 {x} Finger{q}'].translation
                def frame(a,c):
                    a=a.normalized();c=(c-a*c.dot(a)).normalized();return Matrix((a,c,a.cross(c))).transposed()
                q=(frame(ax*.98-ahead*.2,l*sg)@frame(F(2)-H,F(1)-F(4)).transposed()).to_quaternion();q=Quaternion().slerp(q if q.w>=0 else -q,w);t=2*np.arctan2(Vector((q.x,q.y,q.z)).dot(ax),q.w);T=Matrix.Translation(H)@Matrix.Rotation(t*.5,4,ax)@Matrix.Translation(-H);Q=Matrix.Translation(H)@q.to_matrix().to_4x4()@Matrix.Translation(-H)
                for n in f:
                    if n.startswith(f'Bip01 {x} '):
                        if 'Forearm' in n:f[n]=T@f[n]
                        elif 'Hand' in n or 'Finger' in n:f[n]=Q@f[n]
        if v>0:
            _chain(f,'L',['Thigh','Calf'],'Foot',(-up+ahead*(.1+.3*g)-l*.03,-up-ahead*(.25+.1*g)-l*.03),v)
            _chain(f,'R',['Thigh','Calf'],'Foot',(-up+ahead*(.42+.3*g)+l*(.1-.08*g),-up-ahead*(.5-.15*g)+l*(.08-.12*g)),v)
    return fr
def trap(fr,h,par,fps=120):
    """a high ball on the chest, h = the frame it arrives. Before it: he sets one foot back, sinks into his knees, opens his arms wide and lifts his chest to it. As it arrives his chest gives, his shoulders come round it
    and his hips go back, so that it drops dead in front of him; his eyes follow it down, and he is ready to step on to it."""
    kids={b:[n for n in par if _under(n,b,par)] for b in par}
    def bend(f,b,ax,deg):
        o=f[b].translation.copy();M=Matrix.Translation(o)@Matrix.Rotation(np.radians(deg),4,ax)@Matrix.Translation(-o)
        for n in [b]+kids[b]:f[n]=M@f[n]
    out=[]
    for i,g in enumerate(fr):
        f={b:m.copy() for b,m in g.items()};l=f['Bip01 L Thigh'].translation-f['Bip01 R Thigh'].translation;l.z=0;l.normalize();ahead=l.cross(Vector((0,0,1)));up=Vector((0,0,1))
        if ahead.y>0:ahead=-ahead
        ax=ahead.cross(up).normalized();ax=ax if (Matrix.Rotation(.1,3,ax)@up).dot(ahead)>0 else -ax # turning about it bows him forward
        set_=float(ramp(i,h-52,h-14));give=float(ramp(i,h-2,h+16));eyes=float(ramp(i,h-1,h+20));rise=float(ramp(i,h+34,h+80));keep=set_*(1-.75*rise)
        feet={}
        for x,far in (('L',.10),('R',-.24)):
            s=float(ramp(i,*((h-58,h-34) if x=='R' else (h-36,h-16))));m=f[f'Bip01 {x} Foot'].copy();t=f[f'Bip01 {x} Toe0'].copy();d=ahead*far*s+l*(.05 if x=='L' else -.05)*s+up*.07*np.sin(np.pi*s)*(0<s<1);flat=fr[max(h-66,0)][f'Bip01 {x} Foot'];tq=(flat.inverted()@fr[max(h-66,0)][f'Bip01 {x} Toe0']);p=m.translation.lerp(Vector((m.translation.x,m.translation.y,flat.translation.z)),set_)+d;q=m.to_quaternion();z=flat.to_quaternion();m=Matrix.LocRotScale(p,q.slerp(z if q.dot(z)>=0 else -z,set_),m.to_scale());feet[x]=(m,m@tq)
        d=ahead*(-.07*set_+.02*set_-.09*give*(1-rise))-up*(.075*keep+.05*give*(1-rise));T=Matrix.Translation(d)
        for n in f:f[n]=T@f[n]
        for b,deg in (('Bip01 Spine',6*give),('Bip01 Spine1',13*give),('Bip01 Spine2',13*give)):bend(f,b,ax,deg*(1-.6*rise)-(2*set_*(1-give)))
        # his face: up to the ball before it comes, but not craned back; then down with it
        lift=FACE(f,ax,ahead,up);goal=lift*(1-eyes)*(.72 if lift>0 else 1)+(-38*eyes*(1-rise)-22*rise*eyes);bend(f,'Bip01 Neck',ax,(lift-goal)*.45);bend(f,'Bip01 Head',ax,(lift-goal)*.55)
        for x,sg in (('L',1),('R',-1)):
            o=l*sg;w=float(ramp(i,h-50,h-12))*(1-.85*float(ramp(i,h+40,h+85)))
            u0=o*.86-up*.36-ahead*.28;e0=o*.62+up*.30+ahead*.55;u1=o*.66-up*.70+ahead*.10;e1=o*.42-up*.12+ahead*.85;k=float(ramp(i,h,h+24));lag=float(ramp(i,h+4,h+30))
            _chain(f,x,['UpperArm','Forearm'],'Hand',(u0.lerp(u1,k)+up*(.06 if sg>0 else -.04),e0.lerp(e1,lag)),w)
            A=feet[x][0].translation;H=f[f'Bip01 {x} Thigh'].translation;K=f[f'Bip01 {x} Calf'].translation;F_=f[f'Bip01 {x} Foot'].translation;a=(K-H).length;b=(F_-K).length;r=A-H;D=min(r.length,(a+b)*.998);n=r.normalized();y=(a*a-b*b+D*D)/(2*D);p=ahead+o*.22;p=(p-n*p.dot(n)).normalized();k_=H+n*y+p*np.sqrt(max(a*a-y*y,0))
            _chain(f,x,['Thigh','Calf'],'Foot',(k_-H,A-k_),1.)
            for n_,m in zip((f'Bip01 {x} Foot',f'Bip01 {x} Toe0'),feet[x]):
                f[n_]=m
        out.append(f)
    return out
def _under(n,b,par):
    while par.get(n):
        n=par[n]
        if n==b:return True
    return False
def FACE(f,ax,ahead,up):
    """how many degrees his face looks up: the skull's own front, as it was set at rest"""
    v=f['Bip01 Head'].to_quaternion()@FRONT;v=v-ax*v.dot(ax);return float(np.degrees(np.arctan2(v.dot(up),v.dot(ahead))))
FRONT=Vector((0,1,0))
