import sys,pickle,numpy as np
from scipy.optimize import linear_sum_assignment as lsa
H=np.zeros(5);n=0;ah=[];near=[];foe=[];turn=0;mate=0;live=0;sprint_top=[]
for k in 'abc':
    A,B,C=pickle.load(open(sys.argv[1]+'/%s.p'%k,'rb')); N=len(C); fps=float(sys.argv[2]); C=np.array(C)
    def track(F):
        T=[];act=[]
        for t,p in enumerate(F):
            p=np.array(p).reshape(-1,2); used=set()
            if act and len(p):
                D=np.array([[np.hypot(*(q-a[-1][1])) for q in p] for a in act]); r,c=lsa(D)
                for i,j in zip(r,c):
                    if D[i,j]<1.2: act[i].append((t,p[j])); used.add(j)
            for j in range(len(p)):
                if j not in used: act.append([(t,p[j])])
            keep=[]
            for a in act:
                (keep if t-a[-1][0]<fps*.5 else T).append(a)
            act=keep
        return [a for a in T+act if len(a)>fps*1.5]
    Q=[]
    for F in (A,B):
        P=[dict() for _ in range(N)]
        for i,a in enumerate(track(F)):
            t=np.array([x[0] for x in a]); xy=np.array([x[1] for x in a]); g=np.arange(t[0],t[-1]+1); w=int(fps*.8)|1; s=np.stack([np.convolve(np.pad(np.interp(g,t,xy[:,z]),w//2,'edge'),np.ones(w)/w,'valid') for z in (0,1)],1); v=np.gradient(s,axis=0)*fps
            for j,q in enumerate(g): P[q][i]=(s[j],v[j])
        Q.append(P)
    m=[np.mean([np.mean([q[0][0] for q in f.values()]) for f in P if f]) for P in Q]; d=[1 if m[0]<m[1] else -1,1 if m[1]<m[0] else -1]
    last=lt=None
    for t in range(0,N,max(1,int(fps/10))):
        for P in Q:
            for s,v in P[t].values():
                if abs(s[0])>44: continue
                p=np.hypot(*v); 
                if p>11: continue
                n+=1;H[0 if p<.3 else 1 if p<2 else 2 if p<4 else 3 if p<5.5 else 4]+=1; sprint_top.append(p)
        if not np.isfinite(C[t,0]): continue
        b=C[t]; best=min(((np.hypot(*(s-b)),T,i) for T in (0,1) for i,(s,v) in Q[T][t].items()),default=(9,0,0))
        if best[0]>1.6: continue
        T,i=best[1:]; live+=1; me=Q[T][t][i][0]; a=c=0
        for j,(s,v) in Q[T][t].items():
            if j==i: continue
            sp=np.hypot(*v); a+=(s[0]-me[0])*d[T]>2 and sp>4 and v[0]*d[T]>.5*sp; c+=np.hypot(*(s-me))<15
        ah.append(a);near.append(c); D=[np.hypot(*(s-me)) for s,v in Q[1-T][t].values()]; foe.append(min(D) if D else np.nan)
        if last==(T,i): lt=t
        if last and last!=(T,i): turn+=last[0]!=T; mate+=last[0]==T
        last=(T,i)
    print(k,N,'frames, sides',np.round(m,1),'men',np.mean([len(f) for f in Q[0]]).round(1),np.mean([len(f) for f in Q[1]]).round(1))
print('PES 2021: share',np.round(100*H/n),'99th percentile speed %.1f'%np.percentile(sprint_top,99),'| runners ahead %.2f any %.0f%% mates15 %.1f nearest foe %.1f (%d looks) changes %d mates %d'%(np.mean(ah),100*np.mean(np.array(ah)>0),np.mean(near),np.nanmean(foe),live,turn,mate))
