# Original Bola27 match ball. 12 curved panels, thermally bonded seams, print and grain. All analytic.
import numpy as np
from scipy.spatial import cKDTree
from scipy.ndimage import gaussian_filter
from PIL import Image,ImageDraw,ImageFont
import glob,sys
N=1024;PAD=10;R=109.8 # mm
ph=(1+5**.5)/2
def nrm(a): return a/np.linalg.norm(a,axis=-1,keepdims=True)
ico=nrm(np.array([[0,s,t*ph] for s in(1,-1) for t in(1,-1)]+[[s,t*ph,0] for s in(1,-1) for t in(1,-1)]+[[t*ph,0,s] for s in(1,-1) for t in(1,-1)],float))
dod=nrm(np.array([[a,b,c] for a in(1,-1) for b in(1,-1) for c in(1,-1)]+[[0,a/ph,b*ph] for a in(1,-1) for b in(1,-1)]+[[a/ph,b*ph,0] for a in(1,-1) for b in(1,-1)]+[[a*ph,0,b/ph] for a in(1,-1) for b in(1,-1)],float))
if abs((ico@dod.T).max()-0.7947)>.01: dod=dod[:,[1,0,2]]
assert abs((ico@dod.T).max()-0.7947)<.01
FACES=[((1,0,0),(0,1,0),(0,0,1)),((0,1,0),(-1,0,0),(0,0,1)),((-1,0,0),(0,-1,0),(0,0,1)),((0,-1,0),(1,0,0),(0,0,1)),((0,0,1),(0,1,0),(-1,0,0)),((0,0,-1),(0,1,0),(1,0,0))]
rng=np.random.default_rng(27)
i=np.arange(62000);z=1-2*(i+.5)/62000;t=np.pi*(1+5**.5)*i
grain=cKDTree(np.c_[np.sqrt(1-z*z)*np.cos(t),np.sqrt(1-z*z)*np.sin(t),z])
w=rng.normal(size=(40,3));wf=nrm(w)*np.geomspace(2,60,40)[:,None];wp=rng.uniform(0,6.28,40);wa=np.geomspace(2,60,40)**-.6
def noise(d): 
    o=np.zeros(d.shape[:-1])
    for f,p,a in zip(wf,wp,wa): o+=a*np.sin(d@f+p+2*np.sin(d@f[[1,2,0]]*.7+p*2))
    return o/2
def rot(d,ax,ang):
    c,s=np.cos(ang)[...,None],np.sin(ang)[...,None];return d*c+np.cross(np.broadcast_to(ax,d.shape),d)*s+ax*(d@ax)[...,None]*(1-c)
def warp(d,k):
    o=d
    for v in dod:
        a=np.arccos(np.clip(d@v,-1,1));o=rot(o,v,k*np.exp(-(a/.30)**2))
    return nrm(o)
def ss(a,b,x): x=np.clip((x-a)/(b-a),0,1);return x*x*(3-2*x)
fp=[f for f in glob.glob('/usr/share/fonts/**/*.ttf',recursive=True) if 'Bold' in f and 'Sans' in f and 'Oblique' not in f and 'Italic' not in f]
im=Image.new('L',(1200,520),0);dr=ImageDraw.Draw(im);f=ImageFont.truetype(fp[0],230);dr.text((600,190),'BOLA27',255,font=f,anchor='mm')
dr.text((600,390),'MATCH  BALL   SIZE 5',255,font=ImageFont.truetype(fp[0],62),anchor='mm')
stamp=np.asarray(im)/255.
col=np.zeros((2*N,4*N,3));nor=np.zeros_like(col);nor[...]=(.5,.5,1);rgh=np.full((2*N,4*N),.45);ao=np.ones((2*N,4*N))
col[...]=.8
S=N-2*PAD
for k,(n,uu,vv) in enumerate(FACES):
    n,uu,vv=[np.array(x,float) for x in(n,uu,vv)]
    a=((np.arange(-1,N+1)+.5-PAD)/S*2-1)*np.pi/4
    A,B=np.meshgrid(np.tan(a),np.tan(-a)) # row 0 is top = +v
    d=nrm(n+A[...,None]*uu+B[...,None]*vv)
    w=warp(d,.62)
    s=np.sort(np.arccos(np.clip(w@ico.T,-1,1)),-1);seam=(s[...,1]-s[...,0])*R*.62 # approx mm from seam
    gd,_=grain.query(d,workers=4);gd*=R
    n1=noise(d)
    panel=1-np.exp(-seam/4.5)
    groove=np.exp(-(seam/.95)**2)
    gr=np.exp(-(gd/.55)**2)*ss(1.2,3,seam)
    h=.55*panel-.95*groove+.055*gr+.02*n1
    # print
    da=np.arccos(np.clip(d@dod.T,-1,1));vi=da.argmin(-1);rv=np.take_along_axis(da,vi[...,None],-1)[...,0]
    V=dod[vi];I=ico[np.argsort(-(dod@ico.T),axis=1)[:,0]][vi]
    e1=nrm(I-(I*V).sum(-1,keepdims=True)*V);e2=np.cross(V,e1);phi=np.arctan2((d*e2).sum(-1),(d*e1).sum(-1))
    px=.0016
    c3=np.cos(3*(phi-rv*2.7)-.6)
    def blade(lo,hi,th): 
        return np.clip((c3-(th+1.1*((rv-lo)/(hi-lo))**2))/(3*px/np.maximum(rv,.03)+.004)+.5,0,1)*np.clip((rv-lo)/px+.5,0,1)*np.clip((hi-rv)/px+.5,0,1)
    m1=blade(.075,.345,-.15);m2=blade(.115,.300,.32)
    prim=(vi<8)
    base=np.array([.83,.835,.81]);green=np.array([.012,.105,.062]);hot=np.array([.80,.115,.012]);ink=np.array([.018,.022,.026])
    C=np.broadcast_to(base,d.shape).copy()
    c1=np.where(prim[...,None],green,ink);c2=np.where(prim[...,None],hot,green)
    C=C*(1-m1[...,None])+c1*m1[...,None];C=C*(1-m2[...,None])+c2*m2[...,None]
    pr=np.maximum(m1,m2)
    for q in (0,3): # stamp on opposite panels
        P=ico[q];up=np.array([.3,.2,1.]);r=nrm(np.cross(up,P));t=np.cross(P,r)
        g=d@P;X=(d@r)/np.maximum(g,.1);Y=(d@t)/np.maximum(g,.1)
        sx=((X/.50+.5)*1199);sy=((.5-Y/(.50*520/1200))*519);ok=(g>.5)&(sx>=0)&(sx<1199)&(sy>=0)&(sy<519)
        val=np.zeros(g.shape);val[ok]=stamp[sy[ok].astype(int),sx[ok].astype(int)]
        val=gaussian_filter(val,.5)*(1-pr);C=C*(1-val[...,None])+ink*val[...,None]
    dirt=np.clip(.5+.5*n1,0,1)
    scuff=ss(.62,1.0,dirt)*.10
    C=C*(1-scuff[...,None])+np.array([.20,.17,.09])*scuff[...,None]
    cav=(1-.72*groove)[...,None];C=C*cav
    rg=.40+.05*pr*-1+.10*dirt+.18*groove+.05*(1-gr)
    P=(R+h)[...,None]*d
    du=(P[1:-1,2:]-P[1:-1,:-2]);dv=(P[:-2,1:-1]-P[2:,1:-1]);on=nrm(np.cross(du,dv))
    di=d[1:-1,1:-1];tu=d[1:-1,2:]-d[1:-1,:-2];tu=nrm(tu-(tu*di).sum(-1,keepdims=True)*di);tb=np.cross(di,tu)
    tn=np.stack([(on*tu).sum(-1),(on*tb).sum(-1),(on*di).sum(-1)],-1)
    y,x=divmod(k,4);sl=np.s_[y*N:(y+1)*N,x*N:(x+1)*N]
    col[sl]=C[1:-1,1:-1];nor[sl]=tn*.5+.5;rgh[sl]=rg[1:-1,1:-1];ao[sl]=1-.6*groove[1:-1,1:-1]
srgb=np.where(col<=.0031308,col*12.92,1.055*np.clip(col,1e-6,1)**(1/2.4)-.055)
sv=lambda a,n:Image.fromarray((np.clip(a,0,1)*255+.5).astype('u1')).save(n)
sv(srgb,'src/ball_col.png');sv(nor,'src/ball_nor.png');sv(np.stack([ao,rgh,ao*0],-1),'src/ball_orm.png')
