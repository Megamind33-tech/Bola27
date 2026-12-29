from rig import *
from scipy.spatial.transform import Rotation as Ro, Slerp
def resample(S,r,t):
    n=len(r);x=np.arange(n);o=np.stack([Slerp(x,Ro.from_matrix(S[:,b]))(t).as_matrix() for b in range(S.shape[1])],1);return o,np.stack([np.interp(t,x,r[:,k]) for k in range(3)],1)
def yaw_to(S,r,a,b): # travel along +z, start at origin
    d=r[b]-r[a];y=np.arctan2(d[0],d[2]);c,s=np.cos(-y),np.sin(-y);R=np.array([[c,0,s],[0,1,0],[-s,0,c]]);return np.einsum('ij,nbjk->nbik',R,S),(r-r[a]*[1,0,1])@R.T
def run(f='09_01',rate=1.35,fps=60):
    S,r,_=retarget(f);best=(9,)
    for a in range(8,60):
        for T in range(72,100):
            if a+T+1>=len(S)-4:continue
            e=np.abs(S[a]-S[a+T]).mean()+np.abs((S[a+1]-S[a])-(S[a+T+1]-S[a+T])).mean()*4;best=min(best,(e,a,T))
    e,a,T=best;S,r=yaw_to(S,r,a,a+T);N=int(round(T/120*fps/rate));t=np.arange(N)/N*T;P,q=resample(S,r,a+t);w=np.clip((t/T-.72)/.28,0,1);w=w*w*(3-2*w)
    if a>=T*.28:pass
    P2,q2=resample(S,r,np.maximum(a+t-T,0)) # earlier stride leads into the loop start
    ok=(a+t-T)>=0;w=np.where(ok,w,0)
    for i in np.where(w>0)[0]:
        for b in range(P.shape[1]):P[i,b]=Slerp([0,1],Ro.from_matrix(np.stack([P[i,b],P2[i,b]])))(w[i]).as_matrix()
    adv=r[a+T]-r[a];speed=adv[2]/(N/fps);q=q.copy();q[:,2]-=np.arange(N)/N*adv[2];q[:,0]-=np.arange(N)/N*adv[0];q2[:,2]-=(np.arange(N)/N-1)*adv[2];q2[:,0]-=(np.arange(N)/N-1)*adv[0];q=q*(1-w[:,None])+q2*w[:,None]
    q[:,1]-=np.percentile(ground(P,q),8)-0;return P,q,speed,(e,a,T)
def kick(f='11_01',a=int(os.environ.get('KA','200')),b=560,hit=404,rate=1.2,fps=60):
    S,r,_=retarget(f);S,r=yaw_to(S,r,hit-60,hit);b=min(b,len(S)-2);t=np.arange(a,b,120/fps*rate);P,q=resample(S,r,t);lo=ground(P,q)
    from scipy.ndimage import minimum_filter1d,gaussian_filter1d
    q[:,1]-=gaussian_filter1d(minimum_filter1d(lo,21),6);return P,q,float((hit-a)/(120/fps*rate))
if __name__=='__main__':
    P,q,v,i=run();print('run',len(P),'speed',v,i,'steps/s',2/(len(P)/60));K,k,h=kick();print('kick',len(K),'hit',h)
    np.savez('out/clips.npz',rS=P,rr=q,rv=v,kS=K,kr=k,kh=h);J=pose(K,k);t=J[:,IX['toe.R']];print('toe speed',(np.linalg.norm(np.diff(t,axis=0),axis=1)*60).max(),'height',np.ptp(V[:13380,1]))
