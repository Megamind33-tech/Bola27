# Bola27 main stand, built in metres as repeatable 8 m bays. +x along touchline, +y away from pitch, z up. Touchline is y=0.
import bpy,math,json,sys
from mathutils import Vector as V
BAY=8.;NB=17
LOW=dict(n=18,y0=8.,z0=1.05,r0=.26,k=.005);UPP=dict(n=22,y0=19.8,z0=10.7,r0=.455,k=.002)
def levels(t):
    z=[t['z0']]
    for i in range(1,t['n']):z.append(z[-1]+t['r0']+t['k']*i)
    return z
LZ,UZ=levels(LOW),levels(UPP);LYE=LOW['y0']+.8*LOW['n'];UYE=UPP['y0']+.8*UPP['n']
VOM={'low':(5,13),'upp':(1,6)};VX=(3.28,5.88)
class B:
    def __init__(s,name): s.n=name;s.v=[];s.f=[];s.m=[];s.uv=[];s.mats=[]
    def mi(s,m):
        if m not in s.mats:s.mats.append(m)
        return s.mats.index(m)
    def poly(s,pts,m,uv=None):
        i=len(s.v);s.v+=[tuple(p) for p in pts];s.f.append(tuple(range(i,i+len(pts))));s.m.append(s.mi(m))
        if uv is None:
            n=(V(pts[1])-V(pts[0])).cross(V(pts[2])-V(pts[0]));a=[abs(c) for c in n];k=a.index(max(a))
            uv=[((p[0],p[1]) if k==2 else (p[0],p[2]) if k==1 else (p[1],p[2])) for p in pts]
        s.uv+=uv
    def box(s,x0,x1,y0,y1,z0,z1,m,skip=''):
        p=lambda a,b,c:(x1 if a else x0,y1 if b else y0,z1 if c else z0)
        for k,q in {'-x':[(0,1,0),(0,0,0),(0,0,1),(0,1,1)],'+x':[(1,0,0),(1,1,0),(1,1,1),(1,0,1)],'-y':[(0,0,0),(1,0,0),(1,0,1),(0,0,1)],'+y':[(1,1,0),(0,1,0),(0,1,1),(1,1,1)],'-z':[(0,1,0),(1,1,0),(1,0,0),(0,0,0)],'+z':[(0,0,1),(1,0,1),(1,1,1),(0,1,1)]}.items():
            if k not in skip.split(','): s.poly([p(*c) for c in q],m)
    def prism(s,x0,x1,yz,m): # yz counter-clockwise seen from +x
        s.poly([(x1,y,z) for y,z in yz],m);s.poly([(x0,y,z) for y,z in reversed(yz)],m)
        for a,b in zip(yz,yz[1:]+yz[:1]): s.poly([(x0,*a),(x0,*b),(x1,*b),(x1,*a)],m)
    def tube(s,a,b,r,m,n=8):
        a,b=V(a),V(b);d=(b-a).normalized();u=d.orthogonal().normalized();w=d.cross(u);L=(b-a).length
        c=[u*math.cos(6.28318*i/n)*r+w*math.sin(6.28318*i/n)*r for i in range(n)]
        for i in range(n):
            j=(i+1)%n;s.poly([a+c[i],a+c[j],b+c[j],b+c[i]],m,[(i/n*r*6,0),((i+1)/n*r*6,0),((i+1)/n*r*6,L),(i/n*r*6,L)])
    def obj(s,mats):
        me=bpy.data.meshes.new(s.n);me.from_pydata(s.v,[],s.f);uv=me.uv_layers.new(name='UVMap')
        for i,c in enumerate(s.uv):uv.data[i].uv=c
        for m in s.mats:me.materials.append(mats[m])
        for p,m in zip(me.polygons,s.m):p.material_index=m
        me.update();return bpy.data.objects.new(s.n,me)
def tier(b,t,Z,vom,rng):
    y0=t['y0'];n=t['n'];seats=[]
    for i in range(n):
        y=y0+.8*i;z=Z[i];below=(Z[i-1] if i else z-1.05)-.15
        cut=vom and rng[0]<=i<rng[1]
        for a,c in ([(0,VX[0]),(VX[1],BAY)] if cut else [(0,BAY)]):
            b.box(a,c,y,y+.8,z-.15,z,'tread','-y,+y,-x,+x' if not cut else '-y,+y')
            if i or t is UPP:b.box(a,c,y,y+.12,below if i else z-.5,z-.0005,'cast','+z,-x,+x' if not cut else '+z')
        if i<n-1:
            h=(Z[i+1]-z)/2;b.box(0,1.15,y+.42,y+.8,z,z+h,'tread','-z,+y,-x');b.box(0,1.15,y+.418,y+.47,z+h,z+h+.004,'yellow','-z,+y')
        b.box(0,1.15,y-.002,y+.05,z,z+.004,'yellow','-z,+y')
        for k in range(13):
            x=1.43+.52*k
            if cut and VX[0]-.2<x<VX[1]+.2: continue
            seats.append((round(x,3),round(y+.66,3),round(z,3),i,k))
        if i%3==0 and i<n-2:
            zz=Z[i+2];b.tube((.0,y+.3,z),(.0,y+.3,z+.95),.024,'steel',6);b.tube((0,y+1.9,zz),(0,y+1.9,zz+.95),.024,'steel',6);b.tube((0,y+.3,z+.95),(0,y+1.9,zz+.95),.024,'steel',6)
    if vom:
        r0,r1=rng;ya=y0+.8*r0;yb=y0+.8*r1;zf=Z[r0]
        for x0 in(VX[0]-.14,VX[1]):
            b.prism(x0,x0+.14,[(ya,zf-.15),(yb+4,zf-.15),(yb+4,Z[r1]-.1),(yb,Z[r1]-.1),(yb,Z[r1]+.95),(ya,zf+.95)],'wall')
        b.box(*VX,ya,yb+4,zf-.15,zf,'tread','-z')
        b.box(*VX,yb-.14,yb,Z[r1]-.4,Z[r1]+.95,'wall')
        b.box(*VX,yb+3.9,yb+4,zf,Z[r1],'dark');b.box(4.1,5.06,yb+.6,yb+3,Z[r1]-.42,Z[r1]-.4,'lamp');b.box(*VX,yb,yb+4,Z[r1]-.4,Z[r1]-.3,'wall')
        b.box(4.13,5.03,yb-.16,yb-.14,Z[r1]+.3,Z[r1]+.6,'sign')
    return seats
def bay(vom):
    b=B('bay_vom' if vom else 'bay')
    s=tier(b,LOW,LZ,vom,VOM['low']);s2=tier(b,UPP,UZ,vom,VOM['upp'])
    # pitch wall, gate rail
    b.box(0,BAY,7.75,8.,0,1.95,'green','-z');b.box(0,BAY,7.70,8.05,1.95,2.01,'cast')
    # surround
    b.poly([(0,2.6,.002),(BAY,2.6,.002),(BAY,7.75,.002),(0,7.75,.002)],'turfmat')
    # concourse behind lower tier, hospitality glazing
    z=LZ[-1];gy=24.4
    b.box(0,BAY,LYE,gy,z-.25,z,'tread','-x,+x');b.box(0,BAY,LYE-.02,LYE+.1,z,z+1.0,'cast','-x,+x')
    b.box(0,BAY,gy,gy+.3,z,z+.5,'panel','-x,+x');top=UZ[0]+.2
    b.poly([(0,gy+.15,z+.5),(BAY,gy+.15,z+.5),(BAY,gy+.15,top),(0,gy+.15,top)],'glass')
    for i in range(5):b.box(i*2-.04 if i else 0,i*2+.04 if i<4 else BAY,gy,gy+.2,z+.5,top,'steeldark')
    b.box(0,BAY,gy-.02,gy+.22,z+2.9,z+3.0,'steeldark','-x,+x')
    b.box(0,BAY,gy+5,gy+5.1,z,top+2,'panel');b.box(0,BAY,gy+.3,gy+5,z-.1,z,'dark');b.box(0,BAY,gy+.3,gy+5,top+.6,top+.7,'panel')
    for i in range(3):b.box(1+i*2.5,2.2+i*2.5,gy+1.2,gy+1.5,top+.55,top+.6,'lamp')
    # raker and soffit below the upper tier
    y0,y1=UPP['y0'],UYE;za,zb=UZ[0],UZ[-1]
    b.poly([(0,y1,zb-.9),(BAY,y1,zb-.9),(BAY,y0,za-.5),(0,y0,za-.5)],'wall')
    b.prism(-.25,.25,[(y0+.3,za-.85),(y1,zb-1.9),(y1,zb-.9),(y0+.3,za-.5)],'cast')
    # upper balustrade: fascia with LED ribbon, glass, rail
    b.box(0,BAY,y0-.35,y0,za-.75,za+.32,'white','-x,+x');b.box(0,BAY,y0-.38,y0-.352,za-.55,za+.12,'ribbon','-x,+x')
    b.poly([(0,y0-.12,za+.32),(BAY,y0-.12,za+.32),(BAY,y0-.12,za+1.05),(0,y0-.12,za+1.05)],'glass');b.tube((0,y0-.12,za+1.08),(BAY,y0-.12,za+1.08),.03,'steel',8)
    for i in range(4):b.box(i*2+.97,i*2+1.03,y0-.14,y0-.1,za+.32,za+1.06,'steel')
    # rear wall and light slot
    b.box(0,BAY,UYE,UYE+.25,0,zb+3.0,'wall','-x,+x');b.box(0,BAY,UYE-.05,UYE+.3,zb+3,zb+3.12,'cast','-x,+x')
    b.box(-.3,.3,UYE+.25,UYE+.95,0,31.,'steelwhite')
    # roof truss at x=0
    yt=[UYE+.6-i*3.15 for i in range(10)]+[8.9];T=lambda y:31.2-(UYE+.6-y)*.075;Bt=lambda y:27.3+(UYE+.6-y)*.055
    for a,c in zip(yt,yt[1:]):
        b.tube((0,a,T(a)),(0,c,T(c)),.15,'steelwhite',10);b.tube((0,a,Bt(a)),(0,c,Bt(c)),.17,'steelwhite',10)
        m=(a+c)/2;b.tube((0,a,T(a)),(0,m,Bt(m)),.075,'steelwhite',8);b.tube((0,m,Bt(m)),(0,c,T(c)),.075,'steelwhite',8)
    for y in yt:b.box(0,BAY,y-.06,y+.06,T(y)+.12,T(y)+.34,'steelwhite','-x,+x')
    # profiled deck; last 6.3 m translucent
    P=.4;xs=[]
    for i in range(20):xs+=[(i*P,0),(i*P+.12,0),(i*P+.17,.055),(i*P+.35,.055)]
    xs.append((BAY,0))
    for ya,yb,m in((UYE+1.4,yt[8],'deck'),(yt[8],8.6,'poly')):
        for (a,h),(c,g) in zip(xs,xs[1:]):b.poly([(a,ya,T(ya)+.36+h),(c,ya,T(ya)+.36+g),(c,yb,T(yb)+.36+g),(a,yb,T(yb)+.36+h)],m)
    b.box(0,BAY,8.45,8.65,28.1,29.6,'green','-x,+x');b.box(0,BAY,8.43,8.45,28.1,28.2,'white','-x,+x')
    b.tube((0,10.4,27.9),(BAY,10.4,27.9),.07,'steelwhite',8)
    for x in(1.4,2.6,5.4,6.6):
        b.box(x-.42,x+.42,10.1,10.4,27.1,27.75,'steeldark');b.box(x-.38,x+.38,10.085,10.1,27.14,27.71,'flood')
    return b,s+s2
def seat(lod):
    b=B(f'seat_lod{lod}');W=.225
    def shell(f,nu,nv,m,th):
        P=[[V(f(i/nu,j/nv)) for i in range(nu+1)] for j in range(nv+1)]
        N=lambda j,i:(P[j][min(i+1,nu)]-P[j][max(i-1,0)]).cross(P[min(j+1,nv)][i]-P[max(j-1,0)][i]).normalized()*th
        Q=[[P[j][i]-N(j,i) for i in range(nu+1)] for j in range(nv+1)]
        for j in range(nv):
            for i in range(nu):
                b.poly([P[j][i],P[j][i+1],P[j+1][i+1],P[j+1][i]],m)
                if lod<2:b.poly([Q[j+1][i],Q[j+1][i+1],Q[j][i+1],Q[j][i]],m)
        if lod<2:
            e=[(0,i) for i in range(nu)]+[(j,nu) for j in range(nv)]+[(nv,i) for i in range(nu,0,-1)]+[(j,0) for j in range(nv,0,-1)]
            for a,c in zip(e,e[1:]+e[:1]):b.poly([P[a[0]][a[1]],Q[a[0]][a[1]],Q[c[0]][c[1]],P[c[0]][c[1]]],m)
    def rnd(u,v): # rounded rectangle narrowing at corners
        x=2*u-1;k=max(0,abs(2*v-1)-.72)/.28;return x*W*(1-.16*k**2.2)
    nu,nv={0:(8,8),1:(3,3),2:(1,1)}[lod]
    c=lambda u:(2*u-1)**2
    shell(lambda u,v:(rnd(u,v),.02+.10*v-.05*c(u)-.018*math.sin(v*3.1416),.42+.40*v),nu,nv,'seat',.012)
    shell(lambda u,v:(rnd(u,v)*.97,-.075+.035*v-.02*c(u)+.022*math.sin(v*3.1416),.40+.37*v),nu,nv,'seat',.016)
    if lod<2:
        b.box(-.03,.03,-.03,.12,.30,.42,'steeldark');b.box(-.24,.24,-.02,.02,.385,.415,'steeldark')
        if lod==0:
            b.box(-.05,.05,.10,.13,.2,.44,'steeldark')
            for s in(-1,1):b.box(s*.235-.012,s*.235+.012,-.05,.05,.36,.46,'steeldark')
            b.box(-.035,.035,.0835,.0855,.735,.77,'white')
    else:b.box(-.03,.03,-.03,.1,.0,.42,'steeldark','-z,+z')
    return b
def board():
    b=B('ad_board')
    b.prism(0,BAY,[(3.0,.02),(3.55,.02),(3.42,1.0),(3.30,1.0)],'steeldark')
    b.poly([(.02,3.012,.06),(BAY-.02,3.012,.06),(BAY-.02,3.276,.97),(.02,3.276,.97)],'led',[(0,0),(1,0),(1,1),(0,1)]);return b
def dugout():
    b=B('dugout');L=7.;n=10;arc=[(5.2+1.4*math.cos(i/n*1.75),.25+1.85*math.sin(i/n*1.75)) for i in range(n+1)]
    b.box(0,L,4.9,6.7,.0,.25,'cast')
    for a,c in zip(arc,arc[1:]):
        b.poly([(0,*a),(0,*c),(L,*c),(L,*a)],'glass')
    for x in[0,L/3,2*L/3,L]:
        for a,c in zip(arc,arc[1:]):b.tube((x,*a),(x,*c),.03,'steelwhite',6)
    for p in(arc[0],arc[5],arc[-1]):b.tube((0,*p),(L,*p),.03,'steelwhite',6)
    for x in(0,L):
        b.poly([(x,4.98,.25)]+[(x,*p) for p in reversed(arc)],'glass')
    for i in range(10):
        x=.5+i*.665;b.box(x-.24,x+.24,5.75,6.2,.62,.74,'leather');b.box(x-.24,x+.24,6.12,6.24,.74,1.45,'leather');b.box(x-.05,x+.05,5.9,6.05,.25,.62,'steeldark')
        b.box(x-.15,x+.15,6.11,6.23,1.45,1.68,'leather')
    return b
def end():
    b=B('end_wall')
    b.prism(0,.3,[(8,0),(UYE+.25,0),(UYE+.25,UZ[-1]+3),(UYE,UZ[-1]+1.2),(UPP['y0'],UZ[0]+1.2),(UPP['y0'],UZ[0]-1.2),(LYE,LZ[-1]+1.1),(8,2.1)],'wall');return b
