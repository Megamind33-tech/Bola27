# Lines scan 018 (his own hair) up with scan 045 (his skin). Run in the folder with s045.npz and s018.npz.
import numpy as np
from scipy.spatial import cKDTree
S='./'
g=lambda p:(lambda v:np.stack([-(v[:,0]-.045),v[:,2],v[:,1]-.05],1))(np.load(S+f's{p}.npz')['v'])
a,b=g('045'),g('018');k=(a[:,1]>1.56)&(a[:,1]<1.70)&(a[:,2]>.05)&(abs(a[:,0])<.07);X=a[k][::4]
q=b[(b[:,1]>1.60)&(b[:,1]<1.75)];tip=q[q[:,2].argmax()];t0=X[X[:,2].argmax()];R=np.eye(3);nb=b[(abs(b[:,0])<.006)&(b[:,1]>1.655)&(b[:,1]<1.672)];na=a[(abs(a[:,0])<.008)&(a[:,1]>1.621)&(a[:,1]<1.637)];t=nb[nb[:,2].argmax()]-na[na[:,2].argmax()];print('start',t);T=cKDTree(b[b[:,1]>1.5])
B=b[b[:,1]>1.5]
for i in range(80):
    Y=X@R.T+t;D,j=T.query(Y,workers=4);w=D<max(.02*.93**i,.0025);P,Q=X[w],B[j[w]];pc,qc=P.mean(0),Q.mean(0);U,s,Vt=np.linalg.svd((P-pc).T@(Q-qc));E=np.diag([1,1,np.sign(np.linalg.det(Vt.T@U.T))]);R=Vt.T@E@U.T;t=qc-R@pc
print('fit mm',np.median(D)*1000,np.percentile(D,90)*1000,w.mean(),R,t);np.savez(S+'to018.npz',R=R,t=t)
