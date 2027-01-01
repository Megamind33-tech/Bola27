# What stands round the courts, built in three dimensions, with the light of the day worked out beforehand by following rays (sun, sky, one bounce).
# <python with numpy, trimesh, embreex> town.py <parts> <downloads> <assets> sheet | estate | roof | beach | school | cars
# out: town/<place>.bin (corners in four directions, leaves apart), town/<place>.png (light on large faces), town/<place>_court.png (shade on the court), town/<place>_sky.jpg; sheet: surfaces.jpg (4 x 5 surfaces) and leaves.png
import sys,math,numpy as np,time
from PIL import Image
PARTS,DL,OUT,WHAT=sys.argv[1:5];rng=np.random.default_rng(len(WHAT)*7+1);lin=lambda c:np.asarray(c,float)**2.2
PLASTER,WORN,BRICK,DARK,CONCRETE,ASPHALT,PAVE,METAL,TILES,GRASS,F6,F18,F19,F21,WIN,PROPS,SAND,ROCK,F20,BITUMEN=range(20)
TILE={PLASTER:3,WORN:3,BRICK:1.6,DARK:1.8,CONCRETE:3.2,ASPHALT:4,PAVE:2.4,METAL:2.2,TILES:2.6,GRASS:4,F6:28,F18:20,F19:20,F21:46,SAND:3.2,ROCK:14,F20:20,BITUMEN:3}
if WHAT=='sheet':
    g=lambda f:Image.open(f).convert('RGB').resize((1024,1024),Image.LANCZOS)
    def grey(im,mean=.62,k=.9):
        a=np.asarray(im)/255.;l=a@[.3,.59,.11];l=(l/l.mean()-1)*k;c=a/l.mean() if 0 else 1;t=(a/np.maximum(a.mean((0,1)),1e-3));t=t*.25+(1+l)[...,None]*.75;return Image.fromarray((np.clip(t*mean,0,1)*255).astype('u1'))
    def grass(im):a=np.asarray(im)/255.;l=a@[.3,.59,.11];l=l/l.mean();return Image.fromarray((np.clip(l[...,None]*np.array([.33,.40,.19]),0,1)*255).astype('u1'))
    L=[grey(g(f'{DL}/white_plaster_rough_01.jpg'),.70,.20),grey(g(f'{DL}/worn_plaster_wall.jpg'),.62,.8),g(f'{DL}/red_brick_03.jpg'),g(f'{DL}/brick_wall_10.jpg'),grey(g(f'{DL}/concrete_wall_008.jpg'),.62,.7),g(f'{DL}/asphalt_02.jpg'),grey(g(f'{DL}/concrete_pavement.jpg'),.58),grey(g(f'{DL}/box_profile_metal_sheet.jpg'),.62),g(f'{DL}/clay_roof_tiles_02.jpg'),grass(g(f'{DL}/leafy_grass.jpg')),g(f'{DL}/Facade006.jpg'),g(f'{DL}/Facade018A.jpg'),g(f'{DL}/Facade019A.jpg'),g(f'{DL}/Facade021A.jpg'),g(f'{PARTS}/windows.png'),g(f'{PARTS}/props.png'),g(f'{OUT}/places/sand.jpg'),grey(g(f'{DL}/rock_face.jpg'),.45),g(f'{DL}/Facade020A.jpg'),grey(g(f'{DL}/bitumen.jpg'),.40)]
    im=Image.new('RGB',(4096,5120))
    for i,a in enumerate(L):im.paste(a,(i%4*1024,i//4*1024))
    import os;os.makedirs(f'{OUT}/town',exist_ok=True);im.save(f'{OUT}/town/surfaces.jpg',quality=92)
    a=np.asarray(Image.open(f'{PARTS}/leaves.png')).copy();from scipy.ndimage import distance_transform_edt as E
    i=E(a[...,3]<160,return_distances=False,return_indices=True);a[...,:3]=a[i[0],i[1],:3];Image.fromarray(a).save(f'{OUT}/town/leaves.png');sys.exit()
v3=lambda *a:np.array(a,float);UP=v3(0,1,0);Q=[];M=[];LV=[] # quads (P4,UV4,layer,tint,mode,emit)  meshes  leaf cards
def quad(P,UV,layer,tint=(1,1,1),mode=None,emit=0.,tr=True):
    P=np.array(P,float);UV=np.array(UV,float);w=np.linalg.norm(P[1]-P[0]);h=np.linalg.norm(P[3]-P[0])
    if mode is None:mode='v' if min(w,h)<.9 else 'l'
    Q.append((P,UV,layer,np.array(tint,float)*np.ones(3),mode,emit,tr))
def rect(a,t,n,s0,s1,y0,y1,layer,tint=(1,1,1),off=0.,cell=None,**k):
    if s1-s0<.01 or y1-y0<.01:return
    p=lambda s,y:a+t*s+UP*(y-a[1])+n*off;T=TILE.get(layer,1)
    if cell is None:uv=[(s0/T,-y0/T),(s1/T,-y0/T),(s1/T,-y1/T),(s0/T,-y1/T)]
    else:
        x,y=cell%4/4,cell//4/4;e=.004;uv=[(x+e,y+.25-e),(x+.25-e,y+.25-e),(x+.25-e,y+e),(x+e,y+e)]
    quad([p(s0,y0),p(s1,y0),p(s1,y1),p(s0,y1)],uv,layer,tint,**k)
def ground(x0,x1,z0,z1,y,layer,tint=(1,1,1),step=9.,turn=False):
    nx=max(1,round((x1-x0)/step));nz=max(1,round((z1-z0)/step));T=TILE[layer];X=np.linspace(x0,x1,nx+1);Z=np.linspace(z0,z1,nz+1)
    for i in range(nx):
        for j in range(nz):
            P=[(X[i],y,Z[j+1]),(X[i+1],y,Z[j+1]),(X[i+1],y,Z[j]),(X[i],y,Z[j])];quad(P,[(p[2]/T,p[0]/T) if turn else (p[0]/T,p[2]/T) for p in P],layer,tint)
def box(x0,x1,y0,y1,z0,z1,layer,tint=(1,1,1),top=None,bottom=False,toplayer=None,**k):
    for a,t,n,l in((v3(x0,y0,z1),v3(1,0,0),v3(0,0,1),x1-x0),(v3(x1,y0,z1),v3(0,0,-1),v3(1,0,0),z1-z0),(v3(x1,y0,z0),v3(-1,0,0),v3(0,0,-1),x1-x0),(v3(x0,y0,z0),v3(0,0,1),v3(-1,0,0),z1-z0)):rect(a,t,n,0,l,y0,y1,layer,tint,**k)
    T=TILE.get(toplayer or layer,1);f=lambda y,r:quad(r,[(p[0]/T,p[2]/T) for p in r],layer if toplayer is None else toplayer,tint if top is None else top,**k)
    f(y1,[(x0,y1,z1),(x1,y1,z1),(x1,y1,z0),(x0,y1,z0)])
    if bottom:f(y0,[(x0,y0,z0),(x1,y0,z0),(x1,y0,z1),(x0,y0,z1)])
def bar(a,b,r,layer,tint,sides=5,mode='v'):
    a,b=np.array(a,float),np.array(b,float);d=(b-a)/np.linalg.norm(b-a);u=np.cross(d,UP if abs(d[1])<.9 else v3(1,0,0));u/=np.linalg.norm(u);w=np.cross(d,u);c=[u*math.cos(k*math.tau/sides)+w*math.sin(k*math.tau/sides) for k in range(sides+1)]
    for k in range(sides):quad([a+c[k]*r,a+c[k+1]*r,b+c[k+1]*r,b+c[k]*r],[(.01,.01)]*4 if layer==PROPS else [(k*r,0),(k*r+r,0),(k*r+r,3),(k*r,3)],layer,tint,mode)
# --- buildings
def hole(a,t,n,s0,s1,y0,y1,cell,wall,tint,deep=.16,sill=True,trim=(.8,.78,.74)):
    p=lambda s,y,o:a+t*s+UP*(y-a[1])+n*o;T=TILE[wall]
    for A,B in(((s0,y0),(s0,y1)),((s0,y1),(s1,y1)),((s1,y1),(s1,y0)),((s1,y0),(s0,y0))):quad([p(*A,0),p(*B,0),p(*B,-deep),p(*A,-deep)],[(0,0),(.8/T,0),(.8/T,deep/T),(0,deep/T)],wall,np.array(tint)*.9,'v')
    rect(a,t,n,s0,s1,y0,y1,WIN,off=-deep+.01,cell=cell,mode='v',emit=1.6 if cell in(14,15) else 0)
    if sill:
        for q in([(s0-.08,y0-.09,.0),(s1+.08,y0-.09,.0),(s1+.08,y0-.09,.12),(s0-.08,y0-.09,.12)],):pass
        quad([p(s0-.08,y0-.10,.12),p(s1+.08,y0-.10,.12),p(s1+.08,y0,.12),p(s0-.08,y0,.12)],[(0,0),(1,0),(1,.1),(0,.1)],CONCRETE,trim,'v');quad([p(s0-.08,y0,.12),p(s1+.08,y0,.12),p(s1+.08,y0,-.1),p(s0-.08,y0,-.1)],[(0,0),(1,0),(1,.1),(0,.1)],CONCRETE,trim,'v')
def front(a,b,y0,fl,wall,tint,windows,door=None,doorat=0,balcony=(),near=True,low=None,fh=3.05):
    a=np.array(a,float);b=np.array(b,float);L=np.linalg.norm(b-a);t=(b-a)/L;n=np.cross(t,UP);bays=max(1,round(L/3.0));w=L/bays;y=y0
    for f in range(fl):
        s=0.;lay,tn=(low[:2] if low and f==0 else (wall,tint))
        for i in range(bays):
            c=(i+.5)*w;d=f==0 and door is not None and i==doorat
            if d:ww,y_0,y_1,cell=(2.0,.05,2.75,9) if door==9 else (1.15,.05,2.35,door)
            elif f==0 and low and low[0]==PLASTER and low[2:]:ww,y_0,y_1,cell=2.5,.15,2.65,low[2]
            else:
                cell=windows[(i*3+f*5+int(a[0]))%len(windows)];ww=1.0 if cell in(2,3,6,15) else 1.55;y_0,y_1=.85,2.55
            s0,s1=c-ww/2,c+ww/2
            if near:
                rect(a,t,n,s,s0,y,y+fh,lay,tn);rect(a,t,n,s0,s1,y,y+y_0,lay,tn);rect(a,t,n,s0,s1,y+y_1,y+fh,lay,tn);hole(a,t,n,s0,s1,y+y_0,y+y_1,cell,lay,tn,sill=not d and y_0>.5);s=s1
            else:rect(a,t,n,s0,s1,y+y_0,y+y_1,WIN,off=.03,cell=cell,mode='v',emit=1.4 if cell in(14,15) else 0,tr=False)
            if (i,f) in balcony:
                o=a+t*(c-1.35)+UP*(y-a[1]+.0);P=lambda s,h,k:o+t*s+UP*h+n*k
                for r in([P(0,-.16,1.1),P(2.7,-.16,1.1),P(2.7,0,1.1),P(0,0,1.1)],[P(0,0,1.1),P(2.7,0,1.1),P(2.7,0,0),P(0,0,0)],[P(0,-.16,0),P(2.7,-.16,0),P(2.7,-.16,1.1),P(0,-.16,1.1)],[P(0,-.16,0),P(0,-.16,1.1),P(0,0,1.1),P(0,0,0)],[P(2.7,-.16,1.1),P(2.7,-.16,0),P(2.7,0,0),P(2.7,0,1.1)]):quad(r,[(0,0),(1,0),(1,.3),(0,.3)],CONCRETE,(.75,.74,.72),'v')
                for A,B,k in((P(0,0,1.06),P(2.7,0,1.06),1.35),(P(0,0,0),P(0,0,1.06),.5),(P(2.7,0,1.06),P(2.7,0,0),.5)):card([A,B,B+UP*1.0,A+UP*1.0],(.5,.75,.5+.25*min(k,1),1.0),(.9,.9,.9),0)
        if near:rect(a,t,n,s,L,y,y+fh,lay,tn)
        y+=fh
    if not near:rect(a,t,n,0,L,y0,y,wall,tint)
    return t,n,L,y
def house(a,b,depth,fl,wall,tint,windows,door=8,doorat=0,balcony=(),roof='tile',y0=0.,low=None,trim=(.80,.78,.74),side=True):
    a=v3(a[0],y0,a[1]);b=v3(b[0],y0,b[1]);t,n,L,y=front(a,b,y0,fl,wall,tint,windows,door,doorat,balcony,low=low);c,d=b-n*depth,a-n*depth
    for p,q in((b,c),(c,d),(d,a)):front(p,q,y0,fl,wall,tint,windows,near=False)
    rect(a,t,n,0,L,y-.22,y,CONCRETE,trim,off=.16,mode='v');quad([a+UP*(y-y0-.22),b+UP*(y-y0-.22),b+n*.16+UP*(y-y0-.22),a+n*.16+UP*(y-y0-.22)][::-1],[(0,0),(1,0),(1,.1),(0,.1)],CONCRETE,trim,'v')
    f=lambda p,h:p+UP*(h-p[1])
    if roof=='tile':
        r=depth*.30;e=.35;A,B,C,D=(f(a+n*e,y),f(b+n*e,y),f(c-n*e,y),f(d-n*e,y));R0,R1=f((a+d)/2,y+r),f((b+c)/2,y+r);sl=math.hypot(depth/2+e,r);T=TILE[TILES]
        quad([A,B,R1,R0],[(0,0),(L/T,0),(L/T,-sl/T),(0,-sl/T)],TILES,(.95,.95,.95));quad([C,D,R0,R1],[(0,0),(L/T,0),(L/T,-sl/T),(0,-sl/T)],TILES,(.95,.95,.95))
        for p,q,m in((b,c,R1),(d,a,R0)):quad([f(p,y),f(q,y),m,m],[(0,0),(depth/3,0),(depth/6,-r/3),(depth/6,-r/3)],wall,tint)
        g=a+t*L*.8-n*depth*.35;box(g[0]-.35,g[0]+.35,y,y+r+1.0,g[2]-.35,g[2]+.35,BRICK)
    else:
        quad([f(a,y),f(b,y),f(c,y),f(d,y)],[(0,0),(L/3,0),(L/3,depth/3),(0,depth/3)],BITUMEN)
        for p,q in((a,b),(b,c),(c,d),(d,a)):
            tt=(q-p)/np.linalg.norm(q-p);nn=np.cross(tt,UP);rect(f(p,y),tt,nn,0,np.linalg.norm(q-p),y,y+.55,wall,tint,mode='v');rect(f(q,y),-tt,-nn,0,np.linalg.norm(q-p),y,y+.55,wall,tint,off=-.2,mode='v')
    return y
def tower(cx,cz,w,d,y0,y1,layer,tint=(1,1,1),top=True,kit=True):
    T=TILE[layer]
    for a,t,n,l in((v3(cx-w/2,y0,cz+d/2),v3(1,0,0),v3(0,0,1),w),(v3(cx+w/2,y0,cz+d/2),v3(0,0,-1),v3(1,0,0),d),(v3(cx+w/2,y0,cz-d/2),v3(-1,0,0),v3(0,0,-1),w),(v3(cx-w/2,y0,cz-d/2),v3(0,0,1),v3(-1,0,0),d)):
        p=lambda s,y:a+t*s+UP*(y-y0);k=max(1,round(l/T*6))/6/l;h=y1-y0;quad([p(0,y0),p(l,y0),p(l,y1),p(0,y1)],[(0,0),(l*k,0),(l*k,-h/T),(0,-h/T)],layer,tint)
        rect(a,t,n,0,l,y1,y1+1.1,CONCRETE,(.6,.58,.56),mode='v');rect(a+t*l,-t,-n,0,l,y1,y1+1.1,CONCRETE,(.6,.58,.56),off=-.3,mode='v')
    P=[(cx-w/2,y1,cz+d/2),(cx+w/2,y1,cz+d/2),(cx+w/2,y1,cz-d/2),(cx-w/2,y1,cz-d/2)];quad(P,[(p[0]/3,p[2]/3) for p in P],BITUMEN,(1,1,1))
    if kit:
        for _ in range(rng.integers(2,5)):
            x=cx+rng.uniform(-.34,.34)*w;z=cz+rng.uniform(-.34,.34)*d;s=rng.uniform(.8,2.6);h=rng.uniform(1.2,3.6);box(x-s,x+s,y1,y1+h,z-s*.7,z+s*.7,METAL if rng.random()<.5 else CONCRETE,rng.uniform(.5,.95)*np.ones(3))
        if rng.random()<.5:x=cx+rng.uniform(-.3,.3)*w;z=cz+rng.uniform(-.3,.3)*d;bar((x,y1,z),(x,y1+rng.uniform(5,11),z),.07,CONCRETE,(.3,.3,.32),4)
def tank(x,y,z,r=1.5,h=2.6):
    for i in range(4):q=(x+r*.7*(1 if i&1 else -1),y,z+r*.7*(1 if i&2 else -1));bar(q,(q[0],y+1.8,q[2]),.08,CONCRETE,(.25,.25,.26),4)
    n=14;c=[(x+r*math.cos(k*math.tau/n),z+r*math.sin(k*math.tau/n)) for k in range(n+1)]
    for k in range(n):
        A,B=c[k+1],c[k];quad([(A[0],y+1.8,A[1]),(B[0],y+1.8,B[1]),(B[0],y+1.8+h,B[1]),(A[0],y+1.8+h,A[1])],[(0,0),(.3,0),(.3,-1),(0,-1)],METAL,(.55,.40,.30),'v');quad([(A[0],y+1.8+h,A[1]),(B[0],y+1.8+h,B[1]),(x,y+2.6+h,z),(x,y+2.6+h,z)],[(0,0),(.3,0),(.15,.5),(.15,.5)],METAL,(.45,.42,.40),'v')
# --- things
def thing(name,x,z,turn=0.,y=0.,k=1.,tint=(1.25,1.25,1.25)):
    d=np.load(f'{PARTS}/{name}.npz');V=d['V'].astype(float);P=V[:,[0,2,1]]*[1,1,-1];N=V[:,[3,5,4]]*[1,1,-1];c,s=math.cos(turn),math.sin(turn);R=np.array([[c,0,s],[0,1,0],[-s,0,c]]);M.append((P*k@R.T+[x,y,z],N@R.T,d['U'],d['T'],PROPS,np.array(tint,float)*np.ones(3)))
WHITE=(.99,.99)
def solid(P,F,C,x,z,turn,y=0.,smooth=True): # a small mesh of plain colours
    P=np.array(P,float);c,s=math.cos(turn),math.sin(turn);R=np.array([[c,0,s],[0,1,0],[-s,0,c]]);fn=[];V=[];N=[];T=[];K=[];acc=np.zeros_like(P)
    for f in F:n=np.cross(P[f[1]]-P[f[0]],P[f[2]]-P[f[0]]);acc[list(f)]+=n;fn.append(n/max(np.linalg.norm(n),1e-9))
    acc/=np.maximum(np.linalg.norm(acc,axis=1),1e-9)[:,None]
    for f,n,k in zip(F,fn,C):
        b=len(V)
        for i in f:V.append(P[i]);m=acc[i] if smooth and acc[i]@n>.5 else n;N.append(m);K.append(k)
        T+=[(b,b+1,b+2)]+([(b,b+2,b+3)] if len(f)==4 else [])
    M.append((np.array(V)@R.T+[x,y,z],np.array(N)@R.T,np.tile(WHITE,(len(V),1)),np.array(T),PROPS,np.array(K)))
CAR=[(-2.05,.36,.74,.60,.66,.62),(-1.93,.22,.82,.70,.74,.73),(-1.05,.20,.85,.86,.74,.92),(-.32,.20,.86,.90,.60,1.40),(.35,.20,.86,.91,.60,1.45),(1.10,.20,.86,.92,.60,1.42),(1.62,.20,.85,.93,.60,1.30),(1.96,.24,.83,.90,.68,.99),(2.05,.36,.76,.72,.68,.76)]
VAN=[(-2.25,.36,.80,.66,.70,.70),(-2.12,.24,.90,.86,.78,.92),(-1.62,.22,.94,1.05,.80,1.16),(-1.05,.22,.95,1.10,.80,1.86),(0,.22,.95,1.10,.82,1.95),(1.2,.22,.95,1.10,.82,1.95),(2.1,.24,.94,1.10,.82,1.90),(2.25,.34,.90,1.05,.80,1.80)]
def car(x,z,turn,col,S=CAR,van=False,y=0.):
    col=lin(col)*1.4;gl=lin((.20,.23,.27));P=[];F=[];C=[];bl=lin((.10,.10,.10))
    for s in S:X,y0,w,yb,wr,yr=s;P+=[(X,y0,-w*.94),(X,(y0+yb)/2,-w*1.02),(X,yb,-w),(X,yr,-wr),(X,yr+.03,0),(X,yr,wr),(X,yb,w),(X,(y0+yb)/2,w*1.02),(X,y0,w*.94)]
    for i in range(len(S)-1):
        a,b=i*9,(i+1)*9;tall=min(S[i][5]-S[i][3],S[i+1][5]-S[i+1][3]);half=max(S[i][5]-S[i][3],S[i+1][5]-S[i+1][3]);up=abs(S[i+1][5]-S[i][5])
        for k in range(8):
            g=(k in(2,5) and half>.25 and not(van and i>3)) or (k in(3,4) and up>.25);F.append((a+k,a+k+1,b+k+1,b+k));C.append(gl if g else col)
    e=(len(S)-1)*9;F+=[(8,7,1,0),(7,6,2,1),(6,5,3,2),(e,e+1,e+7,e+8),(e+1,e+2,e+6,e+7),(e+2,e+3,e+5,e+6)];C+=[bl,col,col,bl,col,gl if van else col]
    L=S[0][0];E=S[-1][0]
    for sd in(-1,1):
        for X,c,w in((L-.012,lin((1,1,.95))*1.5,.2),(E+.012,lin((.75,.06,.05)),.16)):
            b=len(P);q=[(X+(.03 if X<0 else -.03),.60,sd*.62-w/2),(X+(.03 if X<0 else -.03),.60,sd*.62+w/2),(X+(.05 if X<0 else -.05),.74,sd*.62+w/2),(X+(.05 if X<0 else -.05),.74,sd*.62-w/2)];P+=q;F.append((b,b+1,b+2,b+3) if X>0 else (b+3,b+2,b+1,b));C.append(c)
        for X in(-1.30,1.28 if not van else 1.35):
            b=len(P);n=12;r=.32;zo=sd*(S[3][2]+.02);P+=[(X+r*math.cos(k*math.tau/n),.32+r*math.sin(k*math.tau/n),zo) for k in range(n)]+[(X+r*math.cos(k*math.tau/n),.32+r*math.sin(k*math.tau/n),zo-sd*.2) for k in range(n)]+[(X+.19*math.cos(k*math.tau/n),.32+.19*math.sin(k*math.tau/n),zo+sd*.012) for k in range(n)]+[(X,.32,zo+sd*.0)]
            for k in range(n):
                j=(k+1)%n;o=(lambda f:f if sd>0 else f[::-1]);F.append(o((b+k,b+j,b+2*n+j,b+2*n+k)));C.append(bl*.6);F.append(o((b+2*n+k,b+2*n+j,b+3*n)));C.append(lin((.55,.56,.58))*(1 if k%2 else .5));F.append(o((b+n+k,b+n+j,b+j,b+k)));C.append(bl*.5)
    F=[f if True else f for f in F];solid(P,F,C,x,z,turn,y)
def card(P,uv,tint,sway,n=None,sz=1.):LV.append((np.array(P,float),uv,np.array(tint,float)*np.ones(3),sway,n,sz))
crown=np.load(f'{PARTS}/crown.npz');trunk=np.load(f'{PARTS}/trunk.npz')
GREEN=v3(.50,.66,.27)
def tree(x,z,k=.55,y=0.,tint=(1,1,1),turn=None,many=130):
    a=rng.uniform(0,math.tau) if turn is None else turn;c,s=math.cos(a),math.sin(a);R=np.array([[c,0,s],[0,1,0],[-s,0,c]]);V=trunk['V'].astype(float);P=V[:,[0,2,1]]*[1,1,-1];N=V[:,[3,5,4]]*[1,1,-1]
    M.append((P*k@R.T+[x,y-.05,z],N@R.T,(trunk['U']%1)*.0+[.3,.55],trunk['T'],PROPS,lin((.52,.44,.38))*2.2));C=crown['C'][:,[0,2,1]]*[1,1,-1];r=crown['R'];mid=np.array([C[:,0].mean(),C[:,1].mean()*.8,C[:,2].mean()])
    for i in rng.permutation(len(C))[:many]:
        p=C[i];o=(p-mid);o/=np.linalg.norm(o)+1e-6
        for q in range(2):
            w=o*.5+rng.normal(size=3)*.6;w[1]*=.5;w/=np.linalg.norm(w);u=np.cross(UP,w);u/=np.linalg.norm(u);v=np.cross(w,u);g=rng.uniform(-.5,.5);u,v=u*math.cos(g)+v*math.sin(g),v*math.cos(g)-u*math.sin(g);z_=r[i]*rng.uniform(.95,1.3)*k;c0=(p+rng.normal(size=3)*.25)*k@R.T+[x,y,z];U,W=u@R.T*z_,v@R.T*z_;j=rng.integers(0,4);f=(j%2*.25,j//2*.5,j%2*.25+.25,j//2*.5+.5)
            if rng.random()<.5:f=(f[2],f[1],f[0],f[3])
            shade=rng.uniform(.8,1.2);card([c0-U-W,c0+U-W,c0+U+W,c0-U+W],f,np.array(tint)*GREEN*shade,.035*k*(1+p[1]/12),o@R.T,.62)
def bush(x,z,k=1.,y=0.,tint=(1,1,1)):
    j=rng.integers(0,2);a=rng.uniform(0,3)
    for q in range(3):
        d=v3(math.cos(a+q*1.05),0,math.sin(a+q*1.05))*k*.95;c=v3(x,y-.05,z);card([c-d,c+d,c+d+UP*2*k,c-d+UP*2*k],(.5+j*.25+.005,.0,.75+j*.25-.005,.5),np.array(tint)*GREEN*1.1*rng.uniform(.85,1.15),.02,v3(0,.8,0)+np.cross(d,UP)*.2,.7)
def fence(x0,z0,x1,z1,y=0.,h=1.9):
    a,b=v3(x0,y,z0),v3(x1,y,z1);L=np.linalg.norm(b-a);n=max(1,round(L/2));t=(b-a)/n
    for i in range(n):card([a+t*i,a+t*(i+1),a+t*(i+1)+UP*h,a+t*i+UP*h],(.75,.5,1.,1.),(.7,.7,.72),0,None,0.)
def palm(x,z,h=8.,y=0.):
    b=rng.uniform(-.12,.12);p=[v3(x+b*h*(i/6)**2,y+h*i/6,z) for i in range(7)]
    for i in range(6):bar(p[i]-UP*.05,p[i+1],.21-.014*i,WORN,(.50,.42,.34),7)
    for i in range(20):
        a=i*2.399;el=.95-i*.075;L=rng.uniform(2.9,3.5);d=v3(math.cos(a),0,math.sin(a));o=d*math.cos(el)+UP*math.sin(el);w=np.cross(o,d)*0+np.cross(d,UP);up=np.cross(w,o)*1.0;c=p[6]
        for tl in(.55,-.55):
            q=up*math.cos(tl)+w*math.sin(tl);card([c-q*L*.25,c+o*L-q*L*.25,c+o*L+q*L*.25,c+q*L*.25],(.5,.75,.75,.5),(1.15,1.15,1.05),.05,UP*.6+d*.4,.5)
def pole(x,z,h=8.5,to=None):
    bar((x,0,z),(x,h,z),.13,WORN,(.42,.34,.27),7);box(x-.9,x+.9,h-.8,h-.66,z-.07,z+.07,WORN,(.40,.33,.26))
    if to:
        for s in(-.8,0,.8):
            n=7;q=[(x+(to[0]-x)*i/n+s,h-.6-1.1*4*(i/n)*(1-i/n)*.5,z+(to[1]-z)*i/n) for i in range(n+1)]
            for i in range(n):bar(q[i],q[i+1],.016,PROPS,(.05,.05,.05),3)
COL=lambda *c:lin(np.array(c)*.72+np.mean(c)*.28)*1.5
if WHAT=='cars': # those that drive: two shapes, each corner with what it is made of (0 as it is, 1 painted, 2 glass, 3 wheel, 4 lamp) and, for a wheel, where its axle is
    import struct
    b=b''
    for S,van in((CAR,False),(VAN,True)):
        M.clear();car(0,0,0.,(.5,.5,.5),S,van);P,N,_,T,_,K=M[0];paint=lin((.5,.5,.5))*1.4;gl=lin((.20,.23,.27));bl=lin((.10,.10,.10));like=lambda c:np.abs(K-c).max(1)<1e-6
        kind=np.zeros(len(P));kind[like(paint)]=1;kind[like(gl)]=2;wheel=like(bl*.6)|like(bl*.5)|like(lin((.55,.56,.58)))|like(lin((.55,.56,.58))*.5);kind[wheel]=3;kind[like(lin((1,1,.95))*1.5)|like(lin((.75,.06,.05)))]=4
        ax=np.where(P[:,0]<0,-1.30,1.28 if not van else 1.35);f=lambda a:np.ascontiguousarray(a,'<f4').tobytes();b+=struct.pack('<II',len(P),len(T)*3)+f(P)+f(N)+f(np.c_[K,kind/8.])+f(np.c_[np.where(wheel,ax,0),np.where(wheel,.32,0)])+np.ascontiguousarray(T[:,::-1],'<i4').tobytes();print(len(P),len(T),[int((kind==k).sum()) for k in range(5)],P.min(0),P.max(0))
    open(f'{OUT}/town/cars.bin','wb').write(b);sys.exit()
# ======================================================================= the places
SUN=None
if WHAT=='estate':
    sunaz,sunel,sunc,skyc,haze=2.45,46,v3(1.0,.93,.80)*1.02,v3(.50,.62,.80)*.50,(.70,.77,.84);X,Z=32.,21.;SKY=('kloofendal_48d_partly_cloudy_puresky',.9)
    ground(-46,62,-24,-Z,0,PAVE,(.72,.68,.62));ground(-46,-X,-Z,Z,0,ASPHALT,(1.75,1.55,1.3));ground(-120,120,-32.5,-24,-.12,ASPHALT,(1.25,1.25,1.25));ground(-120,120,-35.5,-32.5,0,PAVE);ground(-46,62,Z,26,0,ASPHALT,(1.75,1.55,1.3));ground(-120,120,26,34,-.12,ASPHALT,(1.25,1.25,1.25));ground(-120,120,34,38,0,PAVE);ground(X,62,-Z,Z,0,GRASS);ground(-120,-46,-24,26,0,GRASS);ground(62,120,-24,26,0,GRASS);ground(-120,120,-75,-35.5,0,ASPHALT,(1.1,1.1,1.1),14);ground(-120,120,38,70,0,GRASS,step=14)
    for z,n in((-24,1),(-32.5,-1),(26,-1),(34,1)):rect(v3(-120,-.12,z),v3(1,0,0),v3(0,0,-1. if n>0 else 1.),0,240,-.12,0,CONCRETE,(1,1,1),mode='v') if 0 else box(-120,120,-.12,.02,z-.09,z+.09,CONCRETE,(.95,.95,.93),mode='v')
    for i in range(-20,21):quad([(i*5.5-1.2,-.105,-28.15),(i*5.5+1.2,-.105,-28.15),(i*5.5+1.2,-.105,-28.3),(i*5.5-1.2,-.105,-28.3)],[(0,0),(.1,0),(.1,.1),(0,.1)],CONCRETE,(1.3,1.3,1.25),'v',tr=False)
    T=[((.86,.40,.34),PLASTER),((.93,.87,.72),PLASTER),((.38,.62,.66),PLASTER),(None,BRICK),((.95,.94,.90),PLASTER),((.52,.20,.22),PLASTER),((.90,.70,.36),PLASTER),((.55,.68,.52),PLASTER),(None,DARK),((.72,.80,.86),PLASTER),((.94,.82,.74),PLASTER)]
    x=-100.;i=0
    while x<100: # the row across the street: each house its own height and colour
        c,l=T[(i*4+2)%len(T)];w=[6.1,9.0,6.1,9.1][i%4];fl=[2,3,2,3,2][i%5];tn=(1.1,1.1,1.1) if c is None else COL(*c);shop=i%4==1
        house((x,-35.5),(x+w,-35.5),9,fl,l,tn,[[0,1,0],[2,3,2],[7,0,7],[5,6]][i%4],[8,9,10,11][i%4],i%2 if not shop else 2,balcony=[(1,1)] if fl==3 else ([(0,1)] if i%3==0 else []),roof='tile' if i%3 else 'flat',low=(PLASTER,lin((.22,.27,.25) if i%8==1 else (.30,.16,.14))*1.5,13 if i%8==1 else 12) if shop else None)
        if shop:rect(v3(x,0,-35.5),v3(1,0,0),v3(0,0,1),.3,w-.3,2.78,3.25,METAL,COL(.80,.24,.16) if i%8==1 else COL(.14,.34,.42),off=.10,mode='v')
        if i%2:thing('exterior_aircon_unit',x+w*.5,-35.3,y=3.3,tint=(1.6,1.6,1.6))
        x+=w;i+=1
    for cx,cz,w,d,h,c in((-62,-68,26,14,31,(.86,.80,.68)),(-22,-72,30,14,37,(.80,.82,.82)),(22,-70,26,14,31,(.88,.76,.62)),(62,-74,30,14,40,(.78,.80,.84))): # the blocks behind
        for a,b in(((cx-w/2,cz+d/2),(cx+w/2,cz+d/2)),((cx+w/2,cz+d/2),(cx+w/2,cz-d/2)),((cx-w/2,cz-d/2),(cx-w/2,cz+d/2))):front(v3(a[0],0,a[1]),v3(b[0],0,b[1]),0,int(h/3.05),CONCRETE,COL(*c),[0,7,1,0,7],near=False)
        y=int(h/3.05)*3.05;box(cx-w/2-.3,cx+w/2+.3,y,y+.8,cz-d/2-.3,cz+d/2+.3,CONCRETE,COL(*c)*.8);box(cx-3,cx+3,y+.8,y+3.6,cz-2,cz+2,CONCRETE,COL(*c)*.8)
        for k in range(1,int(h/3.05)):rect(v3(cx-w/2,0,cz+d/2),v3(1,0,0),v3(0,0,1),0,w,k*3.05-.10,k*3.05+.10,CONCRETE,COL(*c)*.72,off=.05,mode='v',tr=False)
    for i,(cx,cz,w,h,l) in enumerate(((-120,-150,34,62,F21),(-60,-170,30,78,F18),(5,-160,28,66,F6),(70,-180,36,90,F19),(130,-150,30,58,F20),(-170,-60,34,48,F18),(175,-70,34,56,F21),(160,60,30,44,F18),(-160,50,36,52,F19))):tower(cx,cz,w,w*.8,0,h,l)
    for z0,i in((-16,0),(-4,1),(8,2)): # the left end: a wall of houses behind the painted wall
        c,l=T[(i*5+1)%len(T)];house((-46,z0+12),(-46,z0),9,3,l,(1.1,1.1,1.1) if c is None else COL(*c),[0,2,1],10,1,balcony=[(1,1),(2,2)],roof='flat' if i==1 else 'tile')
    i=0;x=-66.
    while x<66:c,l=T[(i*3+4)%len(T)];w=[9.1,6.1,9.0][i%3];house((x+w,40.),(x,40.),9,2+i%2,l,(1.1,1.1,1.1) if c is None else COL(*c),[[0,1],[2,3]][i%2],8+i%4,0,roof='tile' if i%2 else 'flat');x+=w;i+=1
    cs=[(.72,.10,.09),(.80,.81,.83),(.10,.16,.30),(.16,.17,.18),(.86,.84,.78),(.28,.36,.30),(.55,.57,.60),(.78,.50,.12)]
    for i,x in enumerate(np.arange(-58,60,7.3)):
        if i%5==3:continue
        x+=rng.uniform(-.7,.7);f=rng.random()<.5;car(x,-31.2,(0 if f else math.pi)+rng.uniform(-.02,.02),cs[i%8],VAN if i%6==2 else CAR,i%6==2)
        if i%3==0:car(x+2,32.7,math.pi,cs[(i+3)%8])
    for x in(-40,-13,14,41):thing('street_lamp_01',x,-23.4,k=1.0);thing('street_lamp_01',x+9,25.2)
    P=[(-52,-33.2),(-25,-33.2),(2,-33.2),(29,-33.2),(56,-33.2)]
    for i,(x,z) in enumerate(P):pole(x,z,8.6,P[i+1] if i<4 else None)
    thing('covered_car',48,-31.1,math.pi/2,-.12);thing('utility_box_01',-9,-33.4,math.pi);thing('utility_box_01',37,-22.4)
    for x in(-18.5,7.5,22):thing('metal_trash_can',x,-34.9,rng.uniform(0,6))
    for x,z,k in((-29,-22.6,.50),(-3.5,-22.7,.42),(21,-22.6,.52),(38,-14,.62),(46,-3,.70),(37,8,.56),(52,-16,.72),(55,10,.75),(44,17,.6),(-39,-14,.50),(-39,15,.5),(-58,-10,.7),(-20,36.4,.5),(8,36.5,.55),(30,36.4,.5),(70,-6,.8),(75,14,.8),(-64,12,.8)):tree(x,z,k,many=130 if x*x+z*z<2600 else 80)
    for x in np.arange(33.2,60,1.5):
        for z in(-20.3,20.2):bush(x,z+rng.uniform(-.3,.3),rng.uniform(.55,.8))
    fence(32.6,-21,62,-21);fence(62,-21,62,21);fence(32.6,21,62,21)
    for x,z,a in((39,-5,.3),(42,6,1.2),(36.5,13,.1)):thing('wooden_picnic_table',x,z,a)
    for x,z in((-41,-20),(-43,-6),(-43,6),(-41,19),(-33.5,18.5),(-33.5,-18.5)):bush(x,z,.8)
if WHAT=='roof':
    sunaz,sunel,sunc,skyc,haze=2.25,19,v3(1.5,.92,.60)*1.0,v3(.52,.50,.66)*.72,(.72,.58,.56);X,Z=30.35,17.85;SKY=('belfast_sunset_puresky',1.25);S=-46.
    ground(-420,420,-420,420,S,ASPHALT,(.9,.9,.95),60)
    for a,b,c,d in((-31,31,-Z-.4,-Z),(-31,31,Z,Z+.4),(-31,-X,-Z,Z),(X,31,-Z,Z)):box(a,b,S,-.02,c,d,CONCRETE,(.8,.78,.76))
    def near(x0,x1,z0,z1,y,l,tn=(1,1,1),kind=0):
        for a,b in(((x0,z1),(x1,z1)),((x1,z1),(x1,z0)),((x1,z0),(x0,z0)),((x0,z0),(x0,z1))):front(v3(a[0],y-24.4,a[1]),v3(b[0],y-24.4,b[1]),y-24.4,8,l,tn,[0,1,14,0,7,1],near=False)
        box(x0,x1,S,y-24.4,z0,z1,CONCRETE,(.6,.58,.57));ground(x0,x1,z0,z1,y,BITUMEN,(1.25,1.2,1.2),9)
        for a,b,c,d in((x0,x1,z0,z0+.3),(x0,x1,z1-.3,z1),(x0,x0+.3,z0,z1),(x1-.3,x1,z0,z1)):box(a,b,y,y+.85,c,d,l,tn,top=(.8,.78,.75),toplayer=CONCRETE,mode='v')
        cx,cz=(x0+x1)/2,(z0+z1)/2;w,d=x1-x0,z1-z0
        if kind!=2:tank(cx+w*.27,y,cz-d*.18)
        hx,hz=cx-w*.22,cz-d*.1;box(hx-2.2,hx+2.2,y,y+2.9,hz-1.8,hz+1.8,BRICK if l!=BRICK else WORN,(1,1,1),top=(.7,.7,.7),toplayer=CONCRETE);rect(v3(hx-2.2,y,hz+1.8),v3(1,0,0),v3(0,0,1),1.5,2.6,y,y+2.2,WIN,off=.02,cell=11,mode='v',tr=False)
        for k in range(5):
            x,z=rng.uniform(x0+2,x1-2),rng.uniform(z0+2,z1-2)
            if abs(x-hx)<3.5 and abs(z-hz)<3:continue
            s=rng.uniform(.6,1.3);box(x-s,x+s,y+.25,y+.25+rng.uniform(.8,1.5),z-s*.7,z+s*.7,METAL,rng.uniform(.7,1.2)*np.ones(3))
        for k in range(3):x,z=rng.uniform(x0+2,x1-2),z1-rng.uniform(1,3);bar((x,y,z),(x,y+rng.uniform(2.5,4.5),z),.035,CONCRETE,(.3,.3,.3),4)
        bar((x0+1.2,y+.3,cz+d*.3),(x1-1.2,y+.3,cz+d*.3),.13,METAL,(.9,.9,.9),6)
        for k in range(4):thing('exterior_aircon_unit',x0+3+k*1.3,z1-1.6,y=y+.1,k=1.3,tint=(1.5,1.5,1.5))
    near(-34,-9,-42,-21.5,-3.2,BRICK,(1.1,1.1,1.1));near(-7,17,-46,-21.5,-1.2,PLASTER,COL(.82,.74,.62),1);near(19,46,-44,-22,-5.0,WORN,COL(.74,.66,.60));near(35,62,-18,8,-2.6,DARK,(1.3,1.3,1.3));near(35,60,11,36,-6,BRICK);near(-64,-35.5,-16,12,-4.2,PLASTER,COL(.62,.66,.70));near(-60,-36,15,40,-2,BRICK);near(-30,-4,32,56,-7,WORN,COL(.7,.62,.54));near(0,28,32,58,-4,PLASTER,COL(.76,.60,.50))
    B=[F18,F19,F21,F20,F6];k=0;TN=((1.1,1.1,1.1),(.78,.95,1.2),(1.2,.98,.82),(.80,.84,.95),(1.35,1.3,1.2),(.95,1.05,1.0));free=lambda x,z,h:min(h,43+max(0,math.hypot(x,z)-30)*.30) if abs((math.atan2(x,-z)-sunaz+math.pi)%math.tau-math.pi)<.5 else h # nothing between the sun and the court
    for gx in range(-7,8):
        for gz in range(-7,8):
            x,z=gx*46.+rng.uniform(-3,3),gz*46.+rng.uniform(-3,3);r=math.hypot(x,z)
            if abs(x)<80 and abs(z)<72 or r>340:continue
            w,d=rng.uniform(24,35),rng.uniform(24,35);h=rng.uniform(26,62)+(rng.random()<.24)*rng.uniform(25,75);k+=1;tower(x,z,w,d,S,S+free(x,z,h),B[int(rng.integers(0,5))],TN[k%6],kit=r<200)
    for x,z,h,l in((-44,-66,46,F18),(-12,-74,66,F21),(26,-70,40,F19),(58,-62,78,F20),(74,-16,58,F18),(-84,-10,70,F19),(-76,-52,50,F6),(82,34,52,F21),(-80,44,46,F18)):tower(x,z,26,22,S,S+free(x,z,h),l,TN[int(x+z)%6])
if WHAT=='beach':
    sunaz,sunel,sunc,skyc,haze=2.4,48,v3(1.02,.95,.84)*1.0,v3(.50,.64,.84)*.50,(.66,.79,.90);X,Z=90.,60.;SKY=('kloofendal_43d_clear_puresky',1.0)
    box(-200,200,-.2,1.1,46,46.6,PLASTER,COL(.90,.86,.78));ground(-200,200,46.6,54,1.1,PAVE,(1.15,1.1,1.0),14);ground(-200,200,54,62,1.0,ASPHALT,(1.3,1.3,1.3),16);ground(-200,200,62,66,1.1,PAVE,(1.1,1.1,1.0),14);ground(-200,200,66,140,1.0,GRASS,(1,1,.9),20)
    T=[(.96,.94,.88),(.95,.84,.66),(.92,.72,.58),(.86,.90,.92),(.96,.90,.76),(.80,.62,.52)];x=-120.;i=0
    while x<120:w=[12.,15.1,9.1,18.][i%4];house((x+w,66.),(x,66.),11,[3,4,2,5][i%4],PLASTER,COL(*T[i%6]),[[0,7],[1,0],[2,0]][i%3],9,1,balcony=[(a,b) for a in range(0,6,2) for b in(1,2,3) if b<[3,4,2,5][i%4]],roof='flat' if i%3 else 'tile',y0=1.1);x+=w+(3 if i%2 else 0);i+=1
    for i,x in enumerate(np.arange(-90,95,9.)):palm(x+rng.uniform(-1,1),50.5,rng.uniform(7,10),1.1)
    for i,x in enumerate(np.arange(-80,85,13.)):car(x,60.6,math.pi,[(.85,.85,.86),(.70,.12,.10),(.12,.22,.40),(.82,.80,.74)][i%4],y=1.0)
    for x in np.arange(-84,90,24.):thing('street_lamp_01',x,48,y=1.1)
    for cx,cz in((46,-8),(-50,6)): # beach bars: posts, a counter, a roof of planks
        for a in(-3,3):
            for b in(-2,2):bar((cx+a,0,cz+b),(cx+a,2.7,cz+b),.08,WORN,(.6,.46,.32),6)
        s=-1 if cx>0 else 1;box(cx-3.4,cx+3.4,2.7,2.82,cz-2.5,cz+2.5,WORN,COL(.66,.50,.34),bottom=True);box(cx+s*2.4-.3,cx+s*2.4+.3,0,1.05,cz-2,cz+2,METAL,COL(.20,.50,.56),top=COL(.7,.55,.4));box(cx-s*2.2-.5,cx-s*2.2+.5,0,2.2,cz-1.9,cz+1.9,WORN,COL(.55,.42,.30))
        for k in range(3):thing('wooden_picnic_table',cx+s*(6+k*.6),cz-5+k*5,rng.uniform(0,1))
        palm(cx+1,cz-5,7.5);palm(cx-2,cz+5.5,6.5)
    for x,z,a,c in((38,-27,.5,(.20,.42,.62)),(44,-26,.7,(.82,.30,.16)),(-41,-27,-.6,(.90,.88,.82)),(-58,-26,-.4,(.16,.50,.42))): # boats pulled up
        P=[];F=[];C=[];n=9
        for i in range(n):u=i/(n-1);w=.85*math.sin(min(u*1.25+.22,1.0)*math.pi)**.55 if u<1 else .02;w=max(w if u<.62 else .85*(1-((u-.62)/.38)**2),.02);X_=-2.3+4.6*u;h=.62+.30*u*u;P+=[(X_,h,-w),(X_,.10+.18*u**3,-w*.55),(X_,.10+.18*u**3,w*.55),(X_,h,w),(X_,h-.02,w*.86),(X_,.28+.1*u,0),(X_,h-.02,-w*.86)]
        for i in range(n-1):
            for k in range(7):F.append((i*7+k,(i*7+(k+1)%7),(i+1)*7+(k+1)%7,(i+1)*7+k));C.append(lin(c)*1.4 if k<3 else lin((.75,.62,.46)))
        F.append((0,6,5,4,)) if 0 else None;solid(P,F,C,x,z,a)
    n=64;H={};gx=np.linspace(105,560,n);gz=np.linspace(-430,60,n) # the headland
    sm=rng.normal(size=(9,9));from scipy.ndimage import zoom;no=zoom(sm,n/9,order=3)[:n,:n]
    ht=lambda i,j:max(0,(1-((gx[i]-360)/250)**2)*(1-((gz[j]+190)/240)**2)*105*(1+.22*no[i,j])*min(1,max(0,(gx[i]-100)/70)))-.8
    hh=np.array([[ht(i,j) for j in range(n)] for i in range(n)]);hx,hz=np.gradient(hh,gx[1]-gx[0],gz[1]-gz[0]);nn=np.stack([-hx,np.ones_like(hh),-hz],-1);nn/=np.linalg.norm(nn,axis=-1)[...,None];P=np.stack([np.repeat(gx[:,None],n,1),hh,np.repeat(gz[None],n,0)],-1);g=np.clip((nn[...,1]-.80)/.12+zoom(rng.normal(size=(12,12)),n/12,order=1)[:n,:n]*.35,0,1)[...,None]*np.clip((hh-3)/8,0,1)[...,None]
    K=g*lin((.52,.60,.36))*2.2+(1-g)*lin((.74,.66,.56))*2.2;T=[t for i in range(n-1) for j in range(n-1) if hh[i:i+2,j:j+2].max()>-.5 for t in((i*n+j,i*n+j+1,i*n+n+j+1),(i*n+j,i*n+n+j+1,i*n+n+j))];M.append((P.reshape(-1,3),nn.reshape(-1,3),np.stack([P[...,0]/22,(P[...,2]+P[...,1])/22],-1).reshape(-1,2),np.array(T),ROCK,K.reshape(-1,3)))
    for _ in range(26):a=rng.integers(3,n//2);b=rng.integers(8,n-4);y=ht(a,b);y>2 and house((gx[a]+5,gz[b]),(gx[a]-5,gz[b]),8,2,PLASTER,COL(*T[rng.integers(0,6)]),[0,2],None,roof='tile',y0=y-1)
    for x,z,k in((70,40,.8),(84,38,.9),(-70,41,.8),(-88,39,.9),(95,20,.9),(-96,18,.9)):tree(x,z,k,tint=(.85,.95,.85))
    for x in np.arange(-92,95,3.1):bush(x,45.2+rng.uniform(-.3,.3),rng.uniform(.4,.7))
if WHAT=='school':
    sunaz,sunel,sunc,skyc,haze=0,60,v3(0,0,0),v3(.98,1.0,1.0)*.0,(.8,.8,.8);X,Z=29.6,18.8;SKY=None;W=33.;N_=-21.;S_=33.;E=8.6;R=12.6
    ground(-W,W,N_,-Z,0,CONCRETE,COL(.66,.62,.55));ground(-W,-X,-Z,Z,0,CONCRETE,COL(.66,.62,.55));ground(X,W,-Z,Z,0,CONCRETE,COL(.66,.62,.55));ground(-W,W,Z,S_,0,CONCRETE,COL(.66,.62,.55));cream=COL(.90,.85,.72);green=COL(.20,.42,.34)
    def wall(a,b,doors):
        a=v3(a[0],0,a[1]);b=v3(b[0],0,b[1]);L=np.linalg.norm(b-a);t=(b-a)/L;n=np.cross(t,UP);m=round(L/6);w=L/m
        for i in range(m):
            s=i*w
            if i in doors:
                c=s+w/2;rect(a,t,n,s,c-1.05,0,2.6,BRICK,(1.15,1.1,1.05));rect(a,t,n,c+1.05,s+w,0,2.6,BRICK,(1.15,1.1,1.05));hole(a,t,n,c-1.05,c+1.05,0,2.6,9 if i%2 else 10,BRICK,(1,1,1),.2,False)
            else:rect(a,t,n,s,s+w,0,2.6,BRICK,(1.15,1.1,1.05))
            rect(a,t,n,s,s+w,2.6,2.95,PLASTER,green,off=.05,mode='v');rect(a,t,n,s,s+w,2.95,5.0,PLASTER,cream);rect(a,t,n,s,s+w,7.6,E,PLASTER,cream);rect(a,t,n,s,s+.5,5,7.6,PLASTER,cream,mode='v');rect(a,t,n,s+w-.5,s+w,5,7.6,PLASTER,cream,mode='v')
            k=4
            for q in range(k):
                x0=s+.5+(w-1)*q/k;x1=s+.5+(w-1)*(q+1)/k
                for r in(0,1):rect(a,t,n,x0+.05,x1-.05,5.05+r*1.3,6.25+r*1.3,PLASTER,(1.25,1.38,1.5),off=-.15,mode='e',emit=3.4)
                rect(a,t,n,x1-.05,x1+.05,5,7.6,METAL,(.55,.6,.58),off=-.05,mode='v')
            rect(a,t,n,s+.5,s+w-.5,6.25,6.35,METAL,(.55,.6,.58),off=-.05,mode='v');rect(a,t,n,s+.5,s+w-.5,5,7.6,PLASTER,(.3,.3,.3),off=-.16,mode='v')
    wall((-W,N_),(W,N_),{1,4,7,9});wall((W,N_),(W,S_),{2,6});wall((W,S_),(-W,S_),{2,8});wall((-W,S_),(-W,N_),{2,6})
    f=lambda z:E+(R-E)*(1-abs((z-(N_+S_)/2)/((S_-N_)/2)));c=(N_+S_)/2;zs=np.linspace(N_,S_,13)
    for i in range(11):
        x0,x1=-W+6*i,-W+6*i+6
        for j in range(12):
            z0,z1=zs[j],zs[j+1];lamp=(j in(2,5,6,9));P=[(x0,f(z0),z0),(x1,f(z0),z0),(x1,f(z1),z1),(x0,f(z1),z1)];l=abs(z1-z0)*1.03
            if lamp and i%2==0:quad(P,[(p[0]/3,p[2]/3) for p in P],METAL,(1.2,1.22,1.2),'e',4.2)
            else:quad(P,[(p[0]/2.2,p[2]/2.2) for p in P],METAL,COL(.74,.76,.72))
    for i in range(12): # steel frames
        x=-W+6*i;x=min(max(x,-W+.2),W-.2)
        for z in(N_+.35,S_-.35):box(x-.16,x+.16,0,f(z)-.1,z-.16,z+.16,METAL,green)
        for s0,s1 in zip(zs[:-1],zs[1:]):
            a,b=(x,f(s0)-.15,s0),(x,f(s1)-.15,s1);d,e=(x,E-.55+(f(s0)-E)*.45,s0),(x,E-.55+(f(s1)-E)*.45,s1);bar(a,b,.10,METAL,green,4);bar(d,e,.08,METAL,green,4);bar(a,e,.045,METAL,green,4);bar(d,a,.045,METAL,green,4)
    for z in(-14,-4,6,16,26):bar((-W,f(z)-.12,z),(W,f(z)-.12,z),.06,METAL,green,4)
    for x in np.arange(-30,31,12.): # lamps
        for z in(-9,6,20):y=f(z)-2.0;box(x-.9,x+.9,y,y+.16,z-.3,z+.3,METAL,(.6,.6,.6));quad([(x-.85,y-.01,z-.26),(x+.85,y-.01,z-.26),(x+.85,y-.01,z+.26),(x-.85,y-.01,z+.26)],[(0,0),(.1,0),(.1,.1),(0,.1)],PLASTER,(1.4,1.3,1.1),'e',9.);bar((x-.8,y+.1,z),(x-.8,f(z),z),.015,METAL,(.3,.3,.3),3);bar((x+.8,y+.1,z),(x+.8,f(z),z),.015,METAL,(.3,.3,.3),3)
    for x0,x1 in((-25.5,-16.5),(-7.5,1.5),(10,20)):
        n=int((x1-x0)/.5)
        for k in range(n):box(x0+k*.5,x0+k*.5+.47,0,1.95,N_+.02,N_+.5,METAL,COL(.26,.44,.56) if (k//4)%2 else COL(.80,.62,.22),mode='v') # lockers
    for x in(-12,4,24):rect(v3(x,0,N_),v3(1,0,0),v3(0,0,1),0,3,1.1,2.4,WORN,COL(.60,.42,.28),off=.04,mode='v');[rect(v3(x+.2+k*.7,0,N_),v3(1,0,0),v3(0,0,1),0,.5,1.3+.1*(k%2),2.05+.1*(k%2),PLASTER,COL(*c_),off=.06,mode='v') for k,c_ in enumerate(((.95,.94,.9),(.92,.80,.4),(.6,.8,.9),(.95,.9,.9)))]
    for sx in(-1,1): # a basket at each end
        x=sx*(W-.1);box(min(x,x-sx*1.3),max(x,x-sx*1.3),3.9,3.98,-.05,.05,METAL,(.3,.3,.3));box(min(x-sx*1.3,x-sx*1.36),max(x-sx*1.3,x-sx*1.36),2.95,4.0,-.9,.9,PLASTER,(1.4,1.4,1.4))
        r=[(x-sx*(1.62+.23*math.cos(a)),3.05,.23*math.sin(a)) for a in np.linspace(0,math.tau,11)];[bar(r[k],r[k+1],.016,PROPS,COL(.85,.30,.10),3) for k in range(10)]
    for x in np.arange(-24,28,8.):thing('wooden_picnic_table',x,28+rng.uniform(-1,1),rng.uniform(0,3))
# ======================================================================= light
t0=time.time();toward=v3(math.sin(sunaz)*math.cos(math.radians(sunel)),math.sin(math.radians(sunel)),-math.cos(sunaz)*math.cos(math.radians(sunel)))
def hdr(f): # a Radiance picture, line by line
    b=open(f,'rb').read();i=b.index(b'\n\n')+2;j=b.index(b'\n',i);q=b[i:j].split();h,w=int(q[1]),int(q[3]);d=np.frombuffer(b,np.uint8)[j+1:];o=np.zeros((h,w,4),np.uint8);p=0
    for y in range(h):
        p+=4
        for c in range(4):
            x=0
            while x<w:
                n=int(d[p]);p+=1
                if n>128:o[y,x:x+n-128,c]=d[p];p+=1;x+=n-128
                else:o[y,x:x+n,c]=d[p:p+n];p+=n;x+=n
    return o[...,:3].astype(float)*np.ldexp(1.,o[...,3:].astype(int)-136)
import trimesh;from trimesh.ray.ray_pyembree import RayMeshIntersector
surf=np.asarray(Image.open(f'{OUT}/town/surfaces.jpg').resize((64,80),Image.BOX))/255.;mean=np.array([lin(surf[i//4*16:i//4*16+16,i%4*16:i%4*16+16].mean((0,1))) for i in range(20)])
V=[];F=[];AL=[];EM=[];NO=[]
def add(P,T,al,em):o=len(V) and sum(len(v) for v in V);V.append(P);F.append(np.array(T)+o);AL.append(np.tile(al,(len(T),1)));EM.append(np.full(len(T),em))
for P,uv,l,tn,mode,em,tr in Q:
    if tr:add(P,[(0,1,2),(0,2,3)],np.clip(mean[l]*tn,0,.85),em)
for P,N,U,T,l,tn in M:add(P,T,(.15,.15,.15),0)
for P,uv,tn,sw,n,sz in LV:
    if sz>0:c=P.mean(0);add(c+(P-c)*sz*.8,[(0,1,2),(0,2,3)],(.05,.09,.03),0)
if WHAT!='school':g=np.array([(-X,0,Z),(X,0,Z),(X,0,-Z),(-X,0,-Z)],float);add(g,[(0,1,2),(0,2,3)],(.2,.2,.2) if WHAT!='beach' else (.5,.42,.3),0)
else:add(np.array([(-X,0,Z),(X,0,Z),(X,0,-Z),(-X,0,-Z)],float),[(0,1,2),(0,2,3)],(.12,.18,.13),0)
V=np.concatenate(V);F=np.concatenate(F);AL=np.concatenate(AL);EM=np.concatenate(EM);rt=RayMeshIntersector(trimesh.Trimesh(V,F,process=False));print('triangles to follow rays in',len(F))
def onb(n):a=np.where(np.abs(n[:,1:2])<.9,[[0,1,0]],[[1,0,0]]);u=np.cross(a,n);u/=np.linalg.norm(u,axis=1)[:,None];return u,np.cross(n,u)
AMB=v3(.30,.31,.31) if WHAT=='school' else v3(0,0,0);Etri=np.zeros((len(F),3))
def light(P,N,rays,sunrays=4):
    out=np.zeros((len(P),3));B=60000
    for b in range(0,len(P),B):
        p=P[b:b+B];n=N[b:b+B];m=len(p);o=p+n*.02;e=np.zeros((m,3));nl=np.maximum(n@toward,0)
        if sunc.sum()>0:
            for _ in range(sunrays):
                d=toward+rng.normal(size=(m,3))*.008;d/=np.linalg.norm(d,axis=1)[:,None];k=nl>0
                if k.any():e[k]+=(rt.intersects_first(o[k],d[k])<0)[:,None]*nl[k,None]*sunc/sunrays
        u,w=onb(n);r0=rng.random((m,2))
        for i in range(rays):
            a=((i+.5)/rays+r0[:,0])%1;ph=math.tau*((i*.61803+r0[:,1])%1);r=np.sqrt(a);d=u*(r*np.cos(ph))[:,None]+w*(r*np.sin(ph))[:,None]+n*np.sqrt(1-a)[:,None];h=rt.intersects_first(o,d);free=h<0;e[free]+=skyc*(1.15-.35*np.maximum(d[free,1:2],0))*(d[free,1:2]>-.02)*1/rays;q=h[~free];e[~free]+=AL[q]*(Etri[q]+EM[q][:,None])/rays
        out[b:b+B]=e+AMB*(1+.25*n[:,1:2])
    return out
A,B_,C_=V[F[:,0]],V[F[:,1]],V[F[:,2]];nt=np.cross(B_-A,C_-A);nt/=np.maximum(np.linalg.norm(nt,axis=1),1e-9)[:,None];mid=(A+B_+C_)/3
for _ in range(2 if WHAT!='school' else 4):Etri=light(mid,nt,24,1)
# charts for the large faces
dens=lambda c:3.2 if max(abs(c[0])-35,abs(c[2])-24,0)<16 else 1.6 if np.hypot(c[0],c[2])<85 else .45
ch=[]
for i,q in enumerate(Q):
    if q[4]=='l':P=q[0];k=dens(P.mean(0));ch.append([i,int(np.clip(np.linalg.norm(P[1]-P[0])*k,2,200))+1,int(np.clip(max(np.linalg.norm(P[3]-P[0]),np.linalg.norm(P[2]-P[1]))*k,2,200))+1])
SZ=1024;area=sum(w*h for _,w,h in ch);up=min(2.2,math.sqrt(.93*SZ*SZ/area)) # as fine as the picture has room for
ch=[[i,min(int(w*up),400),min(int(h*up),400)] for i,w,h in ch]
while True:
    ch.sort(key=lambda c:-c[2]);x=y=row=0;ok=True;at=[]
    for i,w,h in ch:
        if x+w>SZ:x=0;y+=row;row=0
        if y+h>SZ:ok=False;break
        at.append((i,x,y,w,h));x+=w;row=max(row,h)
    if ok:break
    ch=[[i,max(2,int(w*.93)),max(2,int(h*.93))] for i,w,h in ch]
LM=np.zeros((SZ,SZ,3));PP=[];NN=[];IX=[];print('charts',len(ch),'filled',y+row,round(time.time()-t0),'s')
for i,x,y,w,h in at:
    P=Q[i][0];u,v=np.meshgrid(np.linspace(0,1,w),np.linspace(0,1,h));u_=(.5+(u-.5)*.985)[...,None];v_=(.5+(v-.5)*.985)[...,None];p=(P[0]*(1-u_)+P[1]*u_)*(1-v_)+(P[3]*(1-u_)+P[2]*u_)*v_;n=np.cross(P[1]-P[0],P[3]-P[0]);ln=np.linalg.norm(n);n=n/ln if ln>1e-6 else UP;PP.append(p.reshape(-1,3));NN.append(np.tile(n,(w*h,1)));yy,xx=np.mgrid[y:y+h,x:x+w];IX.append(np.stack([yy.ravel(),xx.ravel()],1))
PP=np.concatenate(PP);NN=np.concatenate(NN);IX=np.concatenate(IX);L=light(PP,NN,40);LM[IX[:,0],IX[:,1]]=L;print('texels',len(PP),round(time.time()-t0),'s')
from scipy.ndimage import uniform_filter
for i,x,y,w,h in at: # the grain of few rays is smoothed inside each face
    LM[y:y+h,x:x+w]=uniform_filter(LM[y:y+h,x:x+w],(3,3,0),mode='nearest')
enc=lambda a:(np.sqrt(np.clip(a/2,0,1))*255+.5).astype('u1');Image.fromarray(enc(LM)).save(f'{OUT}/town/{WHAT}.png')
k={'beach':10}.get(WHAT,10);w,h=int(X*2*(k if X<50 else 5)),int(Z*2*(k if X<50 else 5));u,v=np.meshgrid((np.arange(w)+.5)/w*2*X-X,(np.arange(h)+.5)/h*2*Z-Z);p=np.stack([u,np.full_like(u,.01),v],-1).reshape(-1,3);c=light(p,np.tile(UP,(len(p),1)),48).reshape(h,w,3);c=uniform_filter(c,(3,3,0) if sunc.sum() else (25,25,0),mode='nearest');full=np.percentile(c@[.3,.59,.11],85);c=c*(full/np.percentile(c.reshape(-1,3),85,axis=0))**.7;print('full light on the court',full);Image.fromarray((np.clip(c/full*.8,0,1)*255).astype('u1')).save(f'{OUT}/town/{WHAT}_court.png')
# corners
out=[[] for _ in range(4)];side=lambda c:(0 if c[2]<0 else 2) if abs(c[2])/Z>abs(c[0])/X else (1 if c[0]>0 else 3);where={i:(x,y,w,h) for i,x,y,w,h in at};one=math.sqrt(.5);vl=[];vq=[]
for i,(P,uv,l,tn,mode,em,tr) in enumerate(Q):
    if mode=='v':n=np.cross(P[1]-P[0],P[3]-P[0]);ln=np.linalg.norm(n);n=n/ln if ln>1e-9 else UP;c=P.mean(0);vl.append(np.concatenate([c+(P-c)*.9,np.tile(n,(4,1))],1))
for P,N,U,T,l,tn in M:vl.append(np.concatenate([P,N],1))
vl=np.concatenate(vl) if vl else np.zeros((0,6));VLt=light(vl[:,:3],vl[:,3:],40);print('corners lit',len(vl),round(time.time()-t0),'s');o=0
for i,(P,uv,l,tn,mode,em,tr) in enumerate(Q):
    if mode=='l':
        x,y,w,h=where[i];u2=np.array([(x+.5,y+.5),(x+w-.5,y+.5),(x+w-.5,y+h-.5),(x+.5,y+h-.5)])/SZ;c=np.tile(tn,(4,1))/1.
    elif mode=='e':u2=np.full((4,2),-1.);c=np.tile(tn,(4,1))
    else:
        u2=np.full((4,2),-1.);c=VLt[o:o+4]*tn+(em*.55*tn if em else 0);o+=4
    out[side(P.mean(0))].append((P,uv,u2,c,l,np.array([(0,2,1),(0,3,2)])))
for P,N,U,T,l,tn in M:n=len(P);out[side(P.mean(0))].append((P,U,np.full((n,2),-1.),VLt[o:o+n]*tn,l,T[:,[0,2,1]]));o+=n
def pack(L):
    n=0;I=[]
    for q in L:I.append(q[5]+n);n+=len(q[0])
    if not L:return np.array([0,0],np.int32).tobytes()
    P=np.concatenate([q[0] for q in L]).astype('f4');U=np.concatenate([q[1] for q in L]).astype('f4');U2=np.concatenate([q[2] for q in L]).astype('f4');C=np.concatenate([np.concatenate([enc(q[3]),np.full((len(q[0]),1),q[4],'u1')],1) for q in L]).astype('u1');I=np.concatenate(I).astype('i4');return np.array([len(P),I.size],np.int32).tobytes()+P.tobytes()+U.tobytes()+U2.tobytes()+C.tobytes()+I.tobytes()
b=b''.join(pack(q) for q in out);lf=[[] for _ in range(4)]
if LV:
    cs=np.array([P.mean(0) for P,*_ in LV]);ns=np.array([n if n is not None else UP for *_,n,_ in LV],float);ns/=np.maximum(np.linalg.norm(ns,axis=1),1e-6)[:,None];le=light(cs+ns*.25,ns,24)+sunc*.10
    for (P,uv,tn,sw,n,sz),e,c in zip(LV,le,cs):
        u0,v0,u1,v1=uv;U=np.array([(u0,v1),(u1,v1),(u1,v0),(u0,v0)]);k=np.array([.86,.86,1.1,1.1])[:,None] if sz else np.ones((4,1));lf[side(c)].append((P,U,np.column_stack([np.full(4,sw),np.full(4,(c[0]*.37+c[2]*.21)%6.28)]),e*tn*k,0,np.array([(0,2,1),(0,3,2)])))
b+=b''.join(pack(q) for q in lf);open(f'{OUT}/town/{WHAT}.bin','wb').write(b);print('sides',[sum(len(q[5]) for q in s) for s in out],'leaves',[sum(len(q[5]) for q in s) for s in lf],len(b)//1000,'kB',round(time.time()-t0),'s')
if SKY: # the half of the sky over the horizon, turned so that its sun stands at the left edge
    a=hdr(f'{DL}/{SKY[0]}.hdr');h,w=a.shape[:2];l=a.sum(-1);j=np.unravel_index(uniform_filter(l,9).argmax(),l.shape);print('sun in the picture at',j[1]/w,90-j[0]/h*180);a=np.roll(a,-j[1],1)[:h//2+8];m=np.percentile(a@[.3,.59,.11],60);c=a*SKY[1]*.34/m;c=c/(1+c*.55)*1.25;Image.fromarray((np.clip(c,0,1)**(1/2.2)*255).astype('u1')).resize((2048,528),Image.LANCZOS).save(f'{OUT}/town/{WHAT}_sky.jpg',quality=92)
print('toward',toward.round(4),'haze',haze)
