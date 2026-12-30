# Shared: smooth steps, and a relief turned into a normal map.
import numpy as np
st=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1)) # IMPORTED
def grad(H,P,ok): # tangent normal from a height in metres
    gx,gy=np.gradient(P,axis=1),np.gradient(P,axis=0);su=np.linalg.norm(gx,axis=-1);sv=np.linalg.norm(gy,axis=-1);lim=lambda s:np.clip(s,np.median(s[ok])*.35,np.median(s[ok])*4);n=np.stack([-np.gradient(H,axis=1)/lim(su),np.gradient(H,axis=0)/lim(sv),np.ones_like(H)],-1);n[~ok]=[0,0,1];return n/np.linalg.norm(n,axis=-1,keepdims=True)
