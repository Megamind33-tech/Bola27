# Gives the master real shapes: his face is mixed from ours and two real scanned heads (so it is natural, and nobody's), his hands take the real hand's knuckles and pads.
# python3 remodel.py master.npz headuv.npz <scan folder> <Lee Perry-Smith folder> <mh skins> out.npz
import sys,numpy as np
IN,HUV,SCAN,LPS,MH,TO=sys.argv[1:7];sys.argv=['realskin.py',IN,HUV,SCAN,LPS,MH,__import__('os').path.dirname(TO)+'/tex','none']
import realskin as R
from realskin import *
from skin_marks import marks
from hand import lay
ids=np.unique(ht);loc=np.searchsorted(ids,ht);X0=V[ids]
def similar(A,B): # B's frame -> A's
    a,b=A.mean(0),B.mean(0);U,s,Vt=np.linalg.svd((B-b).T@(A-a));E=np.diag([1,1,np.sign(np.linalg.det(Vt.T@U.T))]);r=Vt.T@E@U.T;k=(s*np.diag(E)).sum()/((B-b)**2).sum();return lambda q:(q-b)@r.T*k+a
def smooth(x,t,n):
    import scipy.sparse as sp
    e=np.concatenate([t[:,[0,1]],t[:,[1,2]],t[:,[2,0]]]);A=sp.coo_matrix((np.ones(len(e)),(e[:,0],e[:,1])),(len(x),)*2).tocsr();A=((A+A.T)>0).astype(float);A=sp.diags(1/np.asarray(A.sum(1)).ravel())@A
    for _ in range(n):x=.5*x+.5*(A@x)
    return x
OURM,TH=marks(V,tri,tuv,UV,SV);keys=list(OURM);a=np.array([OURM[k] for k in keys]);near=lambda q:np.array([np.linalg.norm(X0-p,axis=1).argmin() for p in q]);ao=h['ao'][ids]
def head_of(a,b,on,low):
    w=RBFInterpolator(a,b,smoothing=2e-7*np.ptp(b[:,1])**2/np.ptp(a[:,1])**2,kernel='thin_plate_spline');k=np.ptp(b[:,0])/np.ptp(a[:,0]);T=similar(a,b);on=(T(on[0]),on[1]);Q,_=snug(T(w(X0)),loc,ao,near(a),T(b),low,on=on);return Q
one=head_of(a,np.array([TH[k] for k in keys]),(SV,SF),1.35)
SC=dict(eoB=(405,305),eiB=(468,303),eiA=(556,302),eoA=(618,305),tip=(512,398),sept=(512,432),wB=(470,405),wA=(550,405),mB=(452,478),mA=(572,478),ul=(512,462),ll=(512,496),gla=(512,275));sv,su,sf=glb(LPS+'/LeePerrySmith.glb');A,B2=raster(su[sf],2048);SP=pull(A,B2,sf,sv);two=head_of(np.array([OURM[k] for k in SC]),np.array([SP[y*2,x*2] for x,y in SC.values()]),(np.asarray(sv,float),np.asarray(sf)),1.35)
x,y,z=X0.T;w=st(1.535,1.585,y)*(1-st(1.715,1.765,y))*st(.045,.085,z)
eye=np.minimum(*[np.linalg.norm(X0-J[s+'Eye'],axis=1) for s in('Left','Right')]);D=np.zeros_like(X0)
for Q,m in((one,.42),(two,.30)):
    d_=Q-X0;big=smooth(d_,loc,60);big_=big*[.35,.8,.8];D+=m*(big_+1.15*(d_-big))
D*=(1-.92*np.exp(-((y-OURM['mA'][1])/.0045)**2)*(z>.12)*(abs(x)<.03))[:,None]*[0,1,0]+np.array([1,0,1.]);D=smooth(D,loc,1);mir=cKDTree(X0*[-1,1,1]).query(X0)[1];D=.7*D+.3*D[mir]*[-1,1,1] # a real face is not even, but nearly
D*=(w*(.18+.82*st(.0175,.027,eye)))[:,None];print('face moved: %.1f mm on average, %.1f at most'%(np.linalg.norm(D[w>.9],axis=1).mean()*1000,np.linalg.norm(D,axis=1).max()*1000))
N1=V.copy();N1[ids]+=D
for S_ in('Left','Right'):
    i,Q,X,M=lay(d,V,tri,h['ao'],J,S_,snug,SV,SF);dl=np.einsum('nij,nj->ni',np.linalg.inv(M),Q-X);hw=d['W'][i][:,[k for k,n in enumerate(d['names']) if any(f in str(n) for f in('Hand','Thumb','Index','Middle','Ring','Little'))]].sum(1);t=tri[np.isin(tri,i).all(1)];big=smooth(dl,np.searchsorted(i,t),25);m=(st(.6,1,hw))[:,None]*(.30*big+.85*(dl-big));m*=np.minimum(1,.004/np.maximum(np.linalg.norm(m,axis=1),1e-9))[:,None];N1[i]+=m;print(S_,'hand moved %.1f mm at most'%(np.linalg.norm(m,axis=1).max()*1000))
o={k:d[k] for k in d.files};A=d['Vall'].copy();nb=len(V);dv=N1-V;A[:nb]+=dv
if len(A)>nb: # what sits on the face goes along: lashes, not the eyeballs
    q=A[nb:];k=np.where(np.linalg.norm(q-J['Head'],axis=1)<.25)[0];ds,j=cKDTree(X0).query(q[k],k=6);wt=1/(ds+.001);e=(D[j]*(wt/wt.sum(1,keepdims=True))[...,None]).sum(1)*(ds[:,0]<.012)[:,None];A[nb+k]+=e*(np.minimum(*[np.linalg.norm(q[k]-J[s+'Eye'],axis=1) for s in('Left','Right')])>.016)[:,None]
o['V'],o['Vall']=N1,A;np.savez(TO,**o)
