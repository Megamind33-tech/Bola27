# Real skin for the master footballer: photographed on a real person by 112 cameras (HSRD-100, Digital Reality Lab, CC BY 4.0, person HSR0042, scan 045), laid on our own face and body.
# Nothing of the colour is painted. Only the fine relief is computed: pores from the photograph's own small shadows and from Infinite, a head scan by Lee Perry-Smith (CC BY 3.0).
# python3 realskin.py master.npz headuv.npz <folder with s045.npz c045.npy> <Lee Perry-Smith folder> <makehuman skins> out head|body
import sys,os,numpy as np
from PIL import Image
from scipy.interpolate import RBFInterpolator
from scipy.spatial import cKDTree
from scipy.ndimage import gaussian_filter,binary_dilation
from bake import *
from skin import st,grad
MAN,HUV,SCAN,LPS,MH,OUT,WHAT=sys.argv[1:8];os.makedirs(OUT,exist_ok=True);N=2048
d=np.load(MAN);h=np.load(HUV);V,tri,tuv,UV=d['V'],d['tri'],d['tuv'],d['UV'];head=h['head'];ht=tri[head];J={str(n):p for n,p in zip(d['names'],d['head'])}
s=np.load(SCAN+'/s045.npz');C=np.load(SCAN+'/c045.npy',mmap_mode='r');CX,CZ=.045,-.05
SV=np.stack([-(s['v'][:,0]-CX),s['v'][:,2],s['v'][:,1]+CZ],1);SF,SU=s['f'],s['ft'];ST=s['t'] # upright, facing +z, his left at +x
save=lambda a,n:Image.fromarray((np.clip(a,0,1)*255+.5).astype(np.uint8)).save(f'{OUT}/{n}')
class Surface:
    """the nearest place on part of the scan, and its colour"""
    def __init__(o,k,step,src=None):
        v_,f_,u_,o.st=src or (SV,SF,SU,ST);o.f,o.u=f_[k],u_[k];a,b,c=(v_[o.f[:,i]] for i in range(3));o.a,o.e,o.g=a,b-a,c-a;ar=np.linalg.norm(np.cross(o.e,o.g),axis=1)/2;n=np.maximum(1,np.ceil(ar/step**2)).astype(int);i=np.repeat(np.arange(len(a)),n);r=np.random.default_rng(0).random((len(i),2));m=r.sum(1)>1;r[m]=1-r[m];first=np.r_[0,np.cumsum(n)[:-1]];r[first]=1/3;o.i=i;o.T=cKDTree(a[i]+r[:,:1]*o.e[i]+r[:,1:]*o.g[i])
    def __call__(o,Q):
        D,j=o.T.query(Q,workers=4);i=o.i[j];p=Q-o.a[i];e,g=o.e[i],o.g[i];ee,eg,gg=(e*e).sum(1),(e*g).sum(1),(g*g).sum(1);pe,pg=(p*e).sum(1),(p*g).sum(1);q=ee*gg-eg*eg+1e-20;u=np.clip((gg*pe-eg*pg)/q,0,1);v=np.clip((ee*pg-eg*pe)/q,0,1);z=np.maximum(u+v,1);u,v=u/z,v/z;t=o.st[o.u[i]];return D,(t[:,0]*(1-u-v)[:,None]+t[:,1]*u[:,None]+t[:,2]*v[:,None])
def colour(uv,C=C): # bilinear from 16384 x 16384
    n=C.shape[0];x=uv[:,0]*n-.5;y=(1-uv[:,1])*n-.5;x0=np.floor(x).astype(int);y0=np.floor(y).astype(int);fx,fy=(x-x0)[:,None],(y-y0)[:,None];g=lambda X,Y:C[Y.clip(0,n-1),X.clip(0,n-1)].astype(np.float32);return ((g(x0,y0)*(1-fx)+g(x0+1,y0)*fx)*(1-fy)+(g(x0,y0+1)*(1-fx)+g(x0+1,y0+1)*fx)*fy)/255
def fill(img,ok,sig=(3,6,20,60,160)): # what the scan cannot give is filled from its neighbourhood
    o=np.where(ok[...,None],img,0);done=ok.copy()
    for g in sig:
        w=gaussian_filter(ok.astype(np.float32),g);c=np.stack([gaussian_filter(np.where(ok,img[...,i],0).astype(np.float32),g) for i in range(3)],-1)/np.maximum(w,1e-6)[...,None];k=~done&(w>.02);o[k]=c[k];done|=k
    o[~done]=np.median(img[ok],0);return o
NZ=Noise(3)
def snug(Q,t,ao,mark,to,low,near=.012,lams=(300,150,80,40,20,10,6,4,3,2,2,2),on=None):
    """our face, pulled on to the real one like a mask: every point comes to the skin, neighbours stay neighbours, the marks stay on their marks"""
    import scipy.sparse as sp;from scipy.sparse.linalg import factorized
    n=len(Q);e=np.concatenate([t[:,[0,1]],t[:,[1,2]],t[:,[2,0]]]);A=sp.coo_matrix((np.ones(len(e)),(e[:,0],e[:,1])),(n,n)).tocsr();A=((A+A.T)>0).astype(float);L=sp.diags(np.ones(n))-sp.diags(1/np.asarray(A.sum(1)).ravel())@A;LL=(L.T@L).tocsc()
    SV_,SF_=on or (SV,SF);k=(SV_[:,1]>low);ix=np.where(k)[0];re=np.full(len(SV_),-1);re[ix]=np.arange(len(ix));f=re[SF_];f=f[(f>=0).all(1)];X=SV_[ix];sn=np.zeros_like(X);fn=np.cross(X[f[:,1]]-X[f[:,0]],X[f[:,2]]-X[f[:,0]])
    for i in range(3):np.add.at(sn,f[:,i],fn)
    sn/=np.linalg.norm(sn,axis=1,keepdims=True)+1e-12;K=cKDTree(X);open_=st(.12,.4,ao)
    for lam in lams:
        m=np.zeros((n,3));g=np.cross(Q[t[:,1]]-Q[t[:,0]],Q[t[:,2]]-Q[t[:,0]])
        for i in range(3):np.add.at(m,t[:,i],g)
        m/=np.linalg.norm(m,axis=1,keepdims=True)+1e-12;D,j=K.query(Q,k=8,workers=4);fit=np.einsum('nki,ni->nk',sn[j],m);cost=D+.02*(fit<.4);b=cost.argmin(1);r=np.arange(n);j,D,fit=j[r,b],D[r,b],fit[r,b];d=X[j]-Q;d=sn[j]*(d*sn[j]).sum(1,keepdims=True)*.9+d*.1;w=open_*(fit>.4)*np.exp(-(D/near)**2)+1e-6
        if mark is not None:d[mark]=to-Q[mark];w[mark]=6
        solve=factorized((sp.diags(w)+lam*LL).tocsc());Q=Q+np.stack([solve(w*d[:,i]) for i in range(3)],1)
    print('mask: %.2f mm from his skin in the middle'%(np.median(D[open_>.9])*1000));return Q,D
def real_hair(T,B,ok,W,P,OUR):
    """how high his real hair stands over each place of the skull, and its colour there (scan 018, the same man without the cap)"""
    from scipy.ndimage import zoom,median_filter
    q=np.load(SCAN+'/s018.npz');C8=np.load(SCAN+'/c018.npy',mmap_mode='r');to=np.load(SCAN+'/to018.npz');v=np.stack([-(q['v'][:,0]-CX),q['v'][:,2],q['v'][:,1]+CZ],1);v=(v-to['t'])@to['R'];f=q['f'];fc=v[f].mean(1);S8=Surface((fc[:,1]>1.56)&(fc[:,1]<1.90),.0010,(v,f,q['ft'],q['t']))
    M=4;ids=np.unique(ht);n=np.zeros_like(V);g=np.cross(W[ht[:,1]]-W[ht[:,0]],W[ht[:,2]]-W[ht[:,0]])
    for i in range(3):np.add.at(n,ht[:,i],g)
    n/=np.linalg.norm(n,axis=1,keepdims=True)+1e-12;Q=pull(T,B,ht,W);nn=pull(T,B,ht,n);k=ok[::M,::M]&(P[::M,::M,1]>1.60);q0=Q[::M,::M][k];n0=nn[::M,::M][k];n0/=np.linalg.norm(n0,axis=1,keepdims=True);top=np.zeros(len(q0));found=np.zeros(len(q0),bool)
    for hh in np.arange(.048,-.0031,-.0015):
        i=np.where(~found)[0]
        if not len(i):break
        D,_=S8.T.query(q0[i]+n0[i]*hh,workers=4,distance_upper_bound=.0013);j=i[np.isfinite(D)];top[j]=hh;found[j]=True
    g=np.zeros(k.shape);g[k]=np.clip(top,0,None);w=k.astype(float);sm=lambda s_:gaussian_filter(g*w,s_)/np.maximum(gaussian_filter(w,s_),1e-3);g=median_filter(np.where(k,g,sm(4)),7);g=np.where(k,g,0);g=sm(1.2);g=np.minimum(g,1.6*np.clip(gaussian_filter(g*w,7)/np.maximum(gaussian_filter(w,7),1e-3)-.004,0,None));Hh=zoom(g,M,order=1)[:N,:N]*ok
    y,z=P[...,1],P[...,2];gy=OUR['gla'][1];m=ok&(y>1.60);hc=np.zeros((N,N,3),np.float32);nq=nn[m]/np.linalg.norm(nn[m],axis=1,keepdims=True);D,uv=S8(Q[m]+nq*Hh[m][:,None]);hc[m]=colour(uv,C8);ang=np.degrees(np.arctan2(abs(P[...,0]),z-.044));start=np.interp(ang,[0,40,55,75,95,180],np.array([.024,.022,.004,-.022,-.05,-.10])+gy);hair=st(-.004,.006,y-start)*ok;print('hair: %.0f mm high at most, %.1f mm off'%(Hh.max()*1000,np.median(D)*1000));return hair,Hh,pad(hc,m)
def do_head():
    from skin_marks import marks
    T,B=raster(h['uv'],N);ok=T>=0;P=pad(pull(T,B,ht,V),ok);Nn=pull(T,B,ht,h['N']);ao=pad(pull(T,B,ht,h['ao']),ok);th=pad(pull(T,B,ht,h['thick']),ok)
    OUR,TH=marks(V,tri,tuv,UV,SV);keys=list(OUR);a=np.array([OUR[k] for k in keys]);b=np.array([TH[k] for k in keys]);w=RBFInterpolator(a,b,smoothing=2e-7,kernel='thin_plate_spline');ids=np.unique(ht);W=np.zeros((len(V),3));W[ids]=w(V[ids])
    W[ids],off=snug(W[ids],np.searchsorted(ids,ht),h['ao'][ids],np.array([np.linalg.norm(V[ids]-a,axis=1).argmin() for a in a]),b,TH['chin'][1]-.15)
    lo,hi=W[ids].min(0)-.01,W[ids].max(0)+.01;fc=SV[SF].mean(1);hs=Surface(((fc>lo)&(fc<hi)).all(1),.0009);Q=pull(T,B,ht,W)[ok];D,uv=hs(Q);far=np.zeros((N,N));far[ok]=D;c=np.zeros((N,N,3),np.float32);c[ok]=colour(uv);print('head: laid on, %.2f mm off in the middle, %.1f at the 95th'%(np.median(D)*1000,np.percentile(D,95)*1000))
    hair,Hh,hc=real_hair(T,B,ok,W,P,OUR)
    r,g,bl=c[...,0],c[...,1],c[...,2];x,y,z=P[...,0],P[...,1],P[...,2];ax=abs(x);gy=OUR['gla'][1];cap=binary_dilation((bl>r*.93)&(y>gy+.018)&ok,iterations=16);good=ok&~cap&~((y>gy+.040)|((z<.03)&(y>OUR['tip'][1]+.02)))&~binary_dilation((bl>r*.97)&ok&((y>gy-.02)|(z<.05)),iterations=10)
    ear=st(.0675,.0715,ax)*(y>1.60)*(y<1.72)*(z<.085);inner=np.minimum.reduce([np.linalg.norm(P-J[S+'Eye'],axis=-1) for S in('Left','Right')])<.0171;mouth=ok&(ao<.10)&(abs(y-OUR['mA'][1])<.02)
    ear=gaussian_filter(np.where(ok,ear,0).astype(np.float32),7);lum0=c.mean(-1);under=ok&(ax<.032)&(y<OUR['tip'][1]-.002)&(y>OUR['ul'][1]+.001);spill=binary_dilation(under&(ao>.22)&(lum0<.62*gaussian_filter(lum0,40)),iterations=5)&(y>OUR['ul'][1]+.0045)
    calm=np.stack([gaussian_filter(c[...,i],14) for i in range(3)],-1).mean(-1);odd=binary_dilation(ok&(lum0>1.28*calm)&(ao>.3)&(y>OUR['mA'][1]+.012),iterations=5);good&=(ear<.02)&~odd&~binary_dilation((far>.0016)&(ao>.3)&(z>.05)&(y>OUR['chin'][1]-.004),iterations=4)&~inner&~spill;skin=fill(c,good);grain=c-np.stack([gaussian_filter(c[...,i],9) for i in range(3)],-1);cand=np.argwhere(gaussian_filter((good&(z>.06)).astype(np.float32),25)>.985)[::997];cost=[np.abs(grain[a-60:a+60,b-60:b+60]).max() if good[a-60:a+60,b-60:b+60].all() else 9 for a,b in cand];py,px=cand[int(np.argmin(cost))];print('grain from',py,px,round(float(min(cost)),3));t=grain[py-60:py+60,px-60:px+60];t=np.concatenate([t,t[::-1]]);t=np.concatenate([t,t[:,::-1]],1);skin=skin+np.tile(t,(N//240+1,N//240+1,1))[:N,:N]
    ouv=np.zeros((N,N,2),np.float32);q=tuv[head][T[ok]];ouv[ok]=(UV[q]*B[ok][...,None]).sum(1);mh=look(pic(MH+'/young_african_male/young_darkskinned_male_diffuse.png'),pad(ouv,ok)*[2048,-2048]+[0,2048]-.5);lumi=mh.mean(-1);soft=gaussian_filter(lumi,60);e=np.clip(lumi/soft,.5,1.5)[...,None]
    skin=np.where(ear[...,None]>0,skin*(1-ear[...,None])+ear[...,None]*skin*e*(.55+.45*ao[...,None]),skin);wt=np.clip(gaussian_filter(good.astype(np.float32),5)*2-1,0,1)[...,None]*good[...,None];c=c*wt+skin*(1-wt);c[inner]=np.array([.33,.17,.14]);c[mouth]=c[mouth]*.30
    # the photograph is evenly lit: colour as it is. Relief: small dark places are low
    lum=c.mean(-1);fine=gaussian_filter(lum,.6)-gaussian_filter(lum,3.5);loc=np.sqrt(gaussian_filter(fine**2,30))+1e-4;fine=np.clip(fine/loc,-2.5,2);brow=st(.84,.60,lum/gaussian_filter(pad(skin,ok).mean(-1),25))
    sx=scan_relief(P,OUR);H=1.1e-5*fine*(1-brow)+1.25e-5*sx[0]+3.0e-5*sx[1]
    nose=np.exp(-((ax/.017)**2+((y-OUR['tip'][1])/.017)**2+((z-OUR['tip'][2])/.03)**2));front=np.exp(-((ax/.045)**2+((y-gy-.028)/.024)**2))*(z>.09);cheek=np.exp(-(((ax-.043)/.018)**2+((y-OUR['tip'][1]-.012)/.018)**2))*(z>.09);chin=np.exp(-((ax/.02)**2+((y-OUR['chin'][1])/.014)**2))*(z>.09);lips=np.exp(-(((ax/.030)**2+((y-OUR['mA'][1])/.011)**2)**2))*(z>.12)
    oil=np.clip(front+nose+.7*cheek+.5*chin,0,1);rough=np.clip(.58-.20*oil-.16*lips-.03*fine+.04*NZ.fbm(P,.012)+.15*brow,.2,.9)
    # his hair, his hairline and the barber's fade are the photograph's own
    on=hair*(1-st(.0675,.0705,ax)*(1-st(.028,.040,abs(z-.05)))*(1-st(1.686,1.698,y)));t=c*0;k=on[...,None];target=np.median(c[good&(y>gy+.02)],0);kin=np.median(hc[ok&(Hh<.002)&(hair>.95)&(y>gy+.01)&(hc.mean(-1)>.22)],0);print('forehead',target.round(3),'other scan',kin.round(3));hc=hc*np.where((Hh<.003)[...,None],target/kin,1);l=hc.mean(-1,keepdims=True);deep=st(.001,.005,Hh)[...,None];hc=hc*(1-deep)+deep*(l*.55+hc*.45)*np.where(l>.20,(.20+.25*(l-.20))/np.maximum(l,.01),1)*np.array([1.06,.98,.92]);bz=(brow*(abs(y-gy-.012)<.018)*(z>.08)*(~inner)*(ao>.4))[...,None];c=c*(1-.40*bz);c=c*(1-k)+hc*k
    ang=np.degrees(np.arctan2(ax,z-.044));low=np.interp(ang,[0,30,42,52,62,78,95,120,180],np.array([.046,.045,.042,.030,.016,.010,.002,-.030,-.052])+gy)+.0012*NZ.fbm(P,.004,3);up_=y-low;taper=st(-.004,.040,up_)*st(40,58,ang)+st(-.001,.006,up_)*(1-st(40,58,ang));taper*=on;stub=np.clip(.75+.35*NZ(P,.0007)+.25*NZ(P,.0016),.25,1.15)
    dark=np.array([.105,.092,.086])*(.8+.5*np.clip(hc.mean(-1),0,.4))[...,None];k=np.clip(st(.05,.75,taper)*.97*(stub+(1-stub)*st(.12,.5,taper)),0,.97)[...,None];c=c*(1-k)+dark*k;tall=np.clip(taper,0,1)*(taper>.06);scalp=st(.25,.7,taper);brow=np.where(on>.5,np.maximum(brow*(z<.09),scalp),brow);rough=np.clip(rough+.25*scalp,.2,.95);H=H*(1-scalp)
    n=grad(gaussian_filter(H,.5),P,ok);save(pad(c,ok),'head_color.png');save(pad(n,ok)*.5+.5,'head_normal.png');thin=np.clip(ear*1.2+.5*nose,0,1)*st(.2,.8,1-th);save(pad(np.stack([np.clip(ao,0,1)**1.2*(1-.85*np.clip(brow,0,1)*(1-lips))*(1-.7*scalp),rough,thin],-1),ok),'head_orm.png');face=np.where((z>.085)&(y>OUR['mA'][1]-.004)&(ax<.062)&~inner&(ao>.45),brow*(1-st(.4,.9,lips)),0)*(((y>gy+.003)&(y<gy+.027))|((y<OUR['tip'][1]-.012)&(ax<.042)));save(pad(np.stack([scalp,tall,gaussian_filter(face.astype(np.float32),1.5)],-1),ok),'head_hair.png')
pic=lambda p:np.asarray(Image.open(p).convert('RGB'),np.float32)/255
def scan_relief(P,OUR):
    """pores and creases of the second scan, wrapped on by the same marks"""
    SC=dict(eoB=(405,305),eiB=(468,303),eiA=(556,302),eoA=(618,305),tip=(512,398),sept=(512,432),wB=(470,405),wA=(550,405),mB=(452,478),mA=(572,478),ul=(512,462),ll=(512,496),gla=(512,275))
    sv,su,sf=glb(LPS+'/LeePerrySmith.glb');A,B2=raster(su[sf],2048);SP=pull(A,B2,sf,sv);a=np.array([OUR[k] for k in SC]);b=np.array([SP[y*2,x*2] for x,y in SC.values()]);w=RBFInterpolator(a,b,smoothing=1e-7,kernel='thin_plate_spline');M=8;X=P[::M,::M].reshape(-1,3);near=(X[:,2]>.05)&(X[:,1]>1.50)
    k=A>=0;yy,xx=np.where(k);q=np.zeros((len(X),2),np.float32);G=np.zeros_like(X);G[near]=w(X[near]);from scipy.ndimage import zoom
    Y=np.stack([zoom(G.reshape(N//M,N//M,3)[...,i],M,order=1) for i in range(3)],-1);m=(P[...,2]>.06)&(P[...,1]>1.52);D,i=cKDTree(SP[k]).query(Y[m],workers=4);u=np.zeros((N,N,2),np.float32);u[m]=np.stack([xx[i],yy[i]],-1)*2+.5;D0=np.asarray(Image.open(LPS+'/Infinite-Level_02_Disp_NoSmoothUV-4096.jpg').convert('L'),np.float32)/255
    f=gaussian_filter(D0,.8)-gaussian_filter(D0,7);g=gaussian_filter(D0,7)-gaussian_filter(D0,40);w8=gaussian_filter((m&(P[...,2]>.07)).astype(np.float32),8);o=[]
    for t in(f,g):t=np.where(m,look(t,u),0);o.append(np.clip(t/t[m].std(),-3,3)*w8)
    return o
def do_body():
    px=lambda x,y,z:np.array([(x-500)*.0019,.92+(500-y)*.0019,(z-500)*.0019]);R={}
    for S_,q in(('Left',((620,225,440),(685,345,440),(710,487,497),(706,590,520),(560,510,440),(572,722,425),(602,925,415),(618,962,500))),('Right',((380,225,440),(315,345,440),(290,487,497),(291,590,520),(440,510,440),(425,722,425),(405,925,415),(385,962,500)))):
        for b,p in zip(('UpperArm','LowerArm','Hand','_tip','UpperLeg','LowerLeg','Foot','_ball'),q):R[S_+b]=px(*p)
    from pose import between
    names=[str(x) for x in d['names']];Q=np.zeros_like(V);nk=J['Neck'];hp=J['Hips'];top,bot=np.array([0,.92+(500-190)*.0019,-.09]),px(500,480,445)
    for i,b in enumerate(names):
        w=d['W'][:,i:i+1]
        if w.max()==0:continue
        S_='Left' if b.startswith('Left') else 'Right';k=b[len(S_):] if b.startswith(S_) else ''
        a=None
        if 'UpperArm' in k:a=('UpperArm','LowerArm')
        elif 'LowerArm' in k or 'Elbow' in k:a=('LowerArm','Hand')
        elif any(f in k for f in('Hand','Thumb','Index','Middle','Ring','Little')):a=('Hand','_tip')
        elif 'UpperLeg' in k or 'HipHalf' in k:a=('UpperLeg','LowerLeg')
        elif 'LowerLeg' in k or 'KneeHalf' in k:a=('LowerLeg','Foot')
        elif k in('Foot','Toes'):a=('Foot','_ball')
        if a:
            h0=J[S_+a[0]];e=J[S_+a[1]] if a[1][0]!='_' else (J[S_+'MiddleDistal'] if a[1]=='_tip' else J[S_+'Toes']);y=e-h0;l=np.linalg.norm(y);y=y/l;z=R[S_+a[1]]-R[S_+a[0]];m=np.linalg.norm(z);v=V-h0;t=v@y;v=v*1.12+np.outer(t*(m/l-1.12),y);X=R[S_+a[0]]+v@between(y,z/m).T
        else:t=(V[:,1]-hp[1])/(nk[1]-hp[1]);X=np.stack([V[:,0]*1.18,bot[1]+t*(top[1]-bot[1]),V[:,2]*1.18+bot[2]*(1-t)+top[2]*t-(hp[2]*(1-t)+nk[2]*t)],1)
        Q+=w*X
    bt=tri[~head];ids=np.unique(bt);W=np.zeros_like(V);W[ids],off=snug(Q[ids],np.searchsorted(ids,bt),h['ao'][ids],None,None,-1,.05,(400,200,100,60,40,30,20,14,10,8,6,5))
    T,B=raster(UV[tuv],N);T=np.where(np.isin(T,np.where(~head)[0]),T,-1);ok=T>=0;P=pad(pull(T,B,tri,V),ok);ao=pad(pull(T,B,tri,h['ao']),ok);bs=Surface(np.ones(len(SF),bool),.0022);D,uv=bs(pull(T,B,tri,W)[ok]);c=np.zeros((N,N,3),np.float32);c[ok]=sum(colour(uv+o) for o in np.array([[0,0],[1,0],[0,1],[1,1]])*1.6/16384)/4;far=np.zeros((N,N));far[ok]=D;print('body: laid on, %.1f mm off in the middle, %.1f at the 95th'%(np.median(D)*1000,np.percentile(D,95)*1000))
    from hand import lay
    HW=V.copy();hs=Surface((SV[SF][:,:,0]<-.27).all(1)&(SV[SF][:,:,1]<1.0).all(1)&(SV[SF][:,:,1]>.70).all(1),.0008);hv=np.zeros(len(V));hi=[k for k,n in enumerate(names) if any(q in n for q in('Hand','Thumb','Index','Middle','Ring','Little'))]
    for S_ in('Left','Right'):i,q,_,_=lay(d,V,tri,h['ao'],J,S_,snug,SV,SF);HW[i]=q;hv[i]=d['W'][i][:,hi].sum(1)
    hk=pull(T,B,tri,hv);hm=ok&(hk>.05);D2,uv=hs(pull(T,B,tri,HW)[hm]);hcol=np.zeros((N,N,3),np.float32);hcol[hm]=colour(uv);hk=st(.10,.65,hk)*hm;print('hands: %.2f mm off in the middle, %.1f at the 95th'%(np.median(D2)*1000,np.percentile(D2,95)*1000))
    has=lambda p:pad(pull(T,B,tri,d['W'][:,[i for i,q in enumerate(names) if any(k in q for k in p)]].sum(1)),ok);fing=has(('Hand','Thumb','Index','Middle','Ring','Little'));foot=has(('Foot','Toes'))
    arm_l=has(('LeftLowerArm','LeftElbow'))+has(('LeftHand',));arm_r=has(('RightLowerArm','RightElbow'))+has(('RightHand',));ml=ok&(arm_l>.30);mr=ok&(arm_r>.15);_,q=cKDTree(P[mr]*[-1,1,1]).query(P[ml],workers=4);w_=st(.30,.8,arm_l[ml])[:,None];c[ml]=c[ml]*(1-w_)+c[mr][q]*w_;far[ml]=np.where(w_[:,0]>.5,far[mr][q],far[ml]) # his left arm was not caught well: it is his right one
    r,g,b=c[...,0],c[...,1],c[...,2];good=ok&(far<.012)&(r>b*1.12)&(r>.16)&(fing<.55)&(foot<.3);skin=fill(c,good,(8,30,90,250));yy,xx=np.mgrid[0:N,0:N];mh=pic(MH+'/young_african_male/young_darkskinned_male_diffuse.png');lum=mh.mean(-1);tone=np.median(c[good&(has(('LowerArm',))>.5)],0);med=np.median(mh[ok&(fing<.1)],0);hand=tone*np.clip(mh/med,.3,2.6)**.8;k=st(.15,.6,foot)[...,None];skin=skin*(1-k)+hand*k
    wt=(np.clip(gaussian_filter(good.astype(np.float32),6)*2-1,0,1)*good)[...,None];c=c*wt+skin*(1-wt);edge=ok&(hk>.05)&(hk<.5);gain=np.median(c[edge],0)/np.median(hcol[edge],0);print('hand to arm',gain.round(2));hcol=hcol*(1+(np.clip(gain,.75,1.3)-1)*(1-.5*st(.6,1,hk))[...,None]);c=c*(1-hk[...,None])+hcol*hk[...,None];lum=c.mean(-1);fine=gaussian_filter(lum,.6)-gaussian_filter(lum,3);fine=np.clip(fine/(np.sqrt(gaussian_filter(fine**2,30))+1e-4),-2.5,2);n=grad((1.6e-5+2.2e-5*hk)*fine+hk*2.0e-3*np.clip(gaussian_filter(lum,1.2)-gaussian_filter(lum,7),-.06,.03)+1.0e-5*NZ(P,.0016),P,ok);x,y,z=P[...,0],P[...,1],P[...,2]
    sh=J['LeftUpperArm'];el=J['LeftLowerArm'];ax=abs(x);arm=((np.stack([ax,y,z],-1)-sh)@(el-sh))/((el-sh)@(el-sh));own=has(('Arm','Hand','Elbow','Thumb','Index','Middle','Ring','Little'))
    topc=(y>1.0)&(y<J['Neck'][1]+.048-np.clip((z-J['Neck'][2])*.75,0,.063))&~((ax>.17)&(arm>.58));shorts=(y<=1.0)&(y>.52)&(own<.3);boots=y<.10
    F=np.load(OUT+'/head_raw.npz');fk=F['good']&(F['P'][...,2]>.05);want=np.median(F['c'][fk].astype(np.float32),0);arm_=np.median(c[ok&(has(('LowerArm',))>.5)],0);print('face',want.round(3),'arm',arm_.round(3));pale=np.clip((c.mean(-1)/arm_.mean()-1.12)/.25,0,1)*hk;c=c*(1+(want*1.10/arm_-1)*.85*(1-.45*pale[...,None])) # one man: his arms and legs keep only a little of their lighter tone
    hc_=pic(OUT+'/head_photo.png');u8=lambda p:look(hc_,p*[2048,-2048]+[0,2048]-.5);T2,B_=raster(h['uv'],1024);o2=T2>=0;P2=pull(T2,B_,ht,V)[o2];C2=np.stack([gaussian_filter(hc_[...,i],12) for i in range(3)],-1)[::2,::2][o2];nk=(P2[:,1]<J['Neck'][1]+.09);kd=cKDTree(P2[nk]);m=ok&(P[...,1]>J['Neck'][1]-.12)&(abs(P[...,0])<.12);D3,q=kd.query(P[m],workers=4);low3=np.stack([gaussian_filter(c[...,i],12) for i in range(3)],-1)[m];b_=st(.09,.0,D3)[:,None];c[m]=c[m]*(1+b_*(np.clip(C2[nk][q]/np.maximum(low3,.05),.5,1.6)-1))
    save(pad(c,ok),'body_color.png');save(pad(n,ok)*.5+.5,'body_normal.png');save(np.stack([ao,np.clip(.55-.03*fine,.3,.8),np.where(topc,1.,np.where(shorts,.66,np.where(boots,.33,0.)))],-1),'body_orm.png')
OUR_NECK=lambda TH:TH['chin'][1]-.12
TOP=V[:,1].max()
if __name__=='__main__' and WHAT=='head':do_head()
if __name__=='__main__' and WHAT=='body':do_body()
