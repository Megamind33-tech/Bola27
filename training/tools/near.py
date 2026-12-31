import sys,glob,pickle,numpy as np
S=sys.argv[1]
def stat(n,F,fps):
    # F: list of (sideA pts, sideB pts, ball). carrier side = team of nearest man within 1.6 m, ball slow-ish
    d1=[];d2=[];run=[];cur=None;L=[];ap=[]
    for A,B,c in F:
        ok=c is not None and np.isfinite(c).all() and len(A)>3 and len(B)>3
        if ok:
            a=np.sort(np.hypot(*(A-c).T));b=np.sort(np.hypot(*(B-c).T));s=0 if a[0]<b[0] else 1;m=min(a[0],b[0]);o=(b if s==0 else a)
            if m<1.6:
                d1.append(o[0]);d2.append(o[1])
                if cur is not None and cur[0]==s: cur[1]+=1;cur[2]=0
                else:
                    if cur: L.append(cur[1]/fps)
                    cur=[s,1,0]
                continue
        if cur:
            cur[2]+=1
            if cur[2]>fps*4: L.append(cur[1]/fps);cur=None
    d1=np.array(d1);d2=np.array(d2)
    print('%-9s n %5d nearest opp: median %.1f | <1.5 %2d%% <2.5 %2d%% <4 %2d%% <6 %2d%% | second %.1f'%(n,len(d1),np.median(d1),*[100*(d1<k).mean() for k in(1.5,2.5,4,6)],np.median(d2)))
    return d1
al=[]
for p in sorted(glob.glob(S+'/pes/rad/*')):
    try:A,B,C=pickle.load(open(p,'rb'))
    except Exception as e: continue
    f=lambda P:np.array(P).reshape(-1,2)
    F=[(f(a),f(b),np.array(c)) for a,b,c in zip(A,B,C)];stat('PES '+p.split('/')[-1][:5],F,60);al+=F
stat('PES all',al,60)
for v in ('old','new'):
    F=[]
    for p in glob.glob(S+'/lab/pr/'+v+'*.csv'):
        for l in open(p):
            q=l.strip().split(',');m=np.array([list(map(float,x.split())) for x in q[3:25]]);F.append((m[:11],m[11:22],np.array([float(q[1]),float(q[2])])))
    stat(v,F,60)
