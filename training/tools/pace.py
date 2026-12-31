# how men off the ball move: PES (radar, tracked) and us, by the same rule. Speeds over half a second.
import sys,csv,glob,pickle,numpy as np
S=sys.argv[1]+'/' # the folder with lab/br*.csv from brain.gd (and pes/rad, never in the repository)
def link(P):
    T=[];live=[]
    for i,p in enumerate(P):
        p=np.array(p).reshape(-1,2);p=p[np.isfinite(p).all(1)&(np.abs(p[:,1])<36)] if len(p) else p;used=set();nl=[]
        for t in live:
            if len(p):
                v=(np.array(t['p'][-1])-np.array(t['p'][-6]))/max(t['i'][-1]-t['i'][-6],1) if len(t['p'])>6 else 0;d=np.hypot(*(p-(t['p'][-1]+v*(i-t['i'][-1]))).T);j=int(d.argmin())
                if d[j]<1.0 and j not in used:used.add(j);t['p'].append(p[j]);t['i'].append(i)
            if i-t['i'][-1]<12:nl.append(t)
        for j in range(len(p)):
            if j not in used:t=dict(p=[p[j]],i=[i]);T.append(t);nl.append(t)
        live=nl
    o=[]
    for t in T:
        if len(t['p'])<90:continue
        a,b=t['i'][0],t['i'][-1];x=np.arange(a,b+1);q=np.array(t['p']);o.append((a,np.stack([np.interp(x,t['i'],q[:,k]) for k in(0,1)],1)))
    return o
def sm(q,w=21):k=np.hanning(w+2)[1:-1];k/=k.sum();h=w//2;x=np.vstack([np.repeat(q[:1],h,0),q,np.repeat(q[-1:],h,0)]);return np.stack([np.convolve(x[:,c],k,'valid') for c in(0,1)],1)
def ask(tr,ball,name):
    V=[];A=[];B=[];turn=[];run=[];near=[];still=[]
    n=len(ball)
    for a,q in tr:
        q=sm(q);b=ball[a:a+len(q)];q=q[:len(b)];d=np.hypot(*(q-b).T)
        if len(q)<60 or np.abs(q[:,0]).mean()>46:continue
        v=(q[30:]-q[:-30])*2;s=np.hypot(*v.T);ok=(d[15:15+len(s)]>5)&np.isfinite(d[15:15+len(s)]);V+=list(s[ok]);acc=np.abs(s[30:]-s[:-30])*2;A+=list(acc[ok[15:15+len(acc)]]);near+=list(d[15:15+len(s)][ok])
        st=s<.6;k=0
        for z in st:
            if z:k+=1
            elif k:still.append(k/60);k=0
        if k:still.append(k/60)
    V=np.array(V);A=np.array(A);c=lambda lo,hi:100*((V>=lo)&(V<hi)).mean()
    print('%-9s %6d | still %2.0f%% walk %2.0f%% jog %2.0f%% run %2.0f%% sprint %2.0f%% | median %.1f m/s 90%% %.1f | change of pace, m/s each second: %.1f, 90%% %.1f | stands for %.1f s (longest tenth %.1f)'%(name,len(V),c(0,.6),c(.6,2),c(2,4),c(4,5.8),c(5.8,99),np.median(V),np.percentile(V,90),np.median(A),np.percentile(A,90),np.median(still) if still else 0,np.percentile(still,90) if still else 0));return V
E_=[]
def fill(b):
    b=np.array([np.array(x,float).reshape(-1)[:2] if np.size(x)>=2 else [np.nan]*2 for x in b]);i=np.arange(len(b));g=np.isfinite(b[:,0]);return np.stack([np.interp(i,i[g],b[g,k]) for k in(0,1)],1)
for p in 'abc':
    A,B,C=pickle.load(open(S+'pes/rad/'+p+'.p','rb'));b=fill(C);ask(link(A)+link(B),b,'PES '+p)
for f in sorted(glob.glob(S+'lab/br*.csv')):
    R=[w for w in csv.reader(open(f))];b=np.array([[float(w[1]),float(w[2])] for w in R]);q=np.array([[[float(v) for v in e.split()] for e in w[3:25]] for w in R]);tr=[];cut=[0]+[i for i in range(1,len(b)) if np.abs(q[i]-q[i-1]).max()>.6]+[len(b)]
    for a,z in zip(cut,cut[1:]):
        if z-a>120:
            for m in list(range(1,11))+list(range(12,22)):tr.append((a,q[a:z,m]))
    ask(tr,b,'US '+f[-5])
