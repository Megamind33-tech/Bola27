# Small software renderer: turns a mesh round so its shape can be checked without the game.
from glb import *
from PIL import Image
def comps(P,F):
    _,ix=np.unique(np.round(P,4),axis=0,return_inverse=True);ix=ix.ravel();l=np.arange(ix.max()+1)
    f=ix[F]
    while True:
        m=l[f].min(1);l2=l.copy()
        for k in range(3):np.minimum.at(l2,f[:,k],m)
        l2=l2[l2]
        if (l2==l).all():break
        l=l2
    return l[ix]
def rast(P,F,N,view,S=500,sc=None,c0=None,col=None):
    c,s=np.cos(view),np.sin(view);R=np.array([[c,0,-s],[0,1,0],[s,0,c]]);p=P@R.T;n=N@R.T
    c0=(P.max(0)+P.min(0))/2 if c0 is None else c0;p=p-(c0@R.T);sc=sc or S*.46/np.abs(p).max();x=p[:,0]*sc+S/2;y=-p[:,1]*sc+S/2;z=p[:,2]
    im=np.full((S,S,3),.5);zb=np.full((S,S),-9.)
    L=np.array([-.4,.6,.7]);L/=np.linalg.norm(L)
    for a,b,d in F:
        X=x[[a,b,d]];Y=y[[a,b,d]];x0,x1,y0,y1=int(max(X.min(),0)),int(min(X.max()+1,S-1)),int(max(Y.min(),0)),int(min(Y.max()+1,S-1))
        if x1<x0 or y1<y0:continue
        A=(X[1]-X[0])*(Y[2]-Y[0])-(X[2]-X[0])*(Y[1]-Y[0])
        if abs(A)<1e-9:continue
        yy,xx=np.mgrid[y0:y1+1,x0:x1+1];u=((X[1]-xx)*(Y[2]-yy)-(X[2]-xx)*(Y[1]-yy))/A;v=((X[2]-xx)*(Y[0]-yy)-(X[0]-xx)*(Y[2]-yy))/A;w=1-u-v
        m=(u>=-1e-6)&(v>=-1e-6)&(w>=-1e-6);zz=u*z[a]+v*z[b]+w*z[d];m&=zz>zb[y0:y1+1,x0:x1+1]
        nn=u[...,None]*n[a]+v[...,None]*n[b]+w[...,None]*n[d];nn/=np.linalg.norm(nn,axis=-1,keepdims=True)+1e-9
        sh=.25+.75*np.clip(nn@L,0,1);
        if A>0:sh=sh*.4
        k=np.ones(3) if col is None else col[a]
        zb[y0:y1+1,x0:x1+1][m]=zz[m];im[y0:y1+1,x0:x1+1][m]=(sh[...,None]*k)[m]
    return Image.fromarray((np.clip(im,0,1)*255).astype('u1'))
