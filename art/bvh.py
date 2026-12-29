import numpy as np
S=.0254/.45 # CMU ASF length unit -> metres
def R(ax,d):
    a=np.radians(d);c,s=np.cos(a),np.sin(a);z=np.zeros_like(a);o=z+1
    m={'X':[[o,z,z],[z,c,-s],[z,s,c]],'Y':[[c,z,s],[z,o,z],[-s,z,c]],'Z':[[c,-s,z],[s,c,z],[z,z,o]]}[ax]
    return np.moveaxis(np.array(m),2,0)
def load(p):
    names,par,off,ch=[],[],[],[];st=[];L=open(p).read().split('\n');i=0
    while 'MOTION' not in L[i]:
        t=L[i].split();i+=1
        if not t:continue
        if t[0] in('ROOT','JOINT'):names.append(t[1]);par.append(st[-1] if st else -1);st.append(len(names)-1)
        elif t[0]=='End':names.append(names[st[-1]]+'_end');par.append(st[-1]);st.append(len(names)-1);ch.append([])
        elif t[0]=='OFFSET':off.append([float(x) for x in t[1:4]])
        elif t[0]=='CHANNELS':ch.append(t[2:])
        elif t[0]=='}':st.pop()
    D=np.array([[float(x) for x in l.split()] for l in L[i+3:] if l.strip()])[1:];n=len(D);k=0;W=[];P=[]
    for j in range(len(names)):
        r=np.tile(np.eye(3),(n,1,1));p=np.tile(np.array(off[j])*S,(n,1))
        for c in ch[j]:
            v=D[:,k];k+=1
            if 'position' in c:p[:,'XYZ'.index(c[0])]+=v*S
            else:r=r@R(c[0],v)
        if par[j]>=0:q=par[j];P.append(P[q]+np.einsum('nij,nj->ni',W[q],p));W.append(W[q]@r)
        else:P.append(p);W.append(r)
    return dict(names=names,ix={a:i for i,a in enumerate(names)},P=np.stack(P,1),W=np.stack(W,1),par=par,off=np.array(off)*S,n=n)
def smooth(a,w=5):
    k=np.hanning(w+2)[1:-1];k/=k.sum();p=np.pad(a,((w//2,w//2),)+((0,0),)*(a.ndim-1),mode='edge');return np.apply_along_axis(lambda x:np.convolve(x,k,'valid'),0,p)
def vel(a):return np.gradient(smooth(a),axis=0)*120
def ang(a,b,c):
    u=a-b;v=c-b;return np.degrees(np.arccos(np.clip((u*v).sum(-1)/np.linalg.norm(u,axis=-1)/np.linalg.norm(v,axis=-1),-1,1)))
