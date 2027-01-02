# python3 art/heads.py [find] (in training/): are there two men with the same head? Measures every head as Men.shape makes it: how far the two most alike are apart, in millimetres, all round the face. `find` looks for the numbers of Men.LOOK that set them furthest apart and prints them.
import sys
args=sys.argv[:];src=open('art/skin.py').read().split("b=men['Body_0']")[0];exec(src)
st=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1));g=lambda x,c,w:np.exp(-((x-c)/w)**2)
def shape(p,q):
    x,y,z=p.T;s=np.sign(x);a=abs(x);on=st(1.545,1.60,y);front=st(-.03,.06,z);low=1-st(1.60,1.665,y);n=np.exp(-(x/.021)**2-((y-1.643)/.016)**2)*st(.085,.115,z)
    X=x*(1+on*(q[0]+q[1]*low*(.35+.65*front)+q[3]*n*1.6));Y=y-on*q[2]*front*np.maximum(1.668-y,0)+on*q[2]*.3*np.maximum(y-1.70,0);Z=z+on*front*low*q[1]*.02-n*q[3]*.008
    tip=g(a,0,.016)*st(.10,.125,z);Z=Z+.001*(q[4]*tip*g(y,1.645,.016)+q[6]*g(a,.055,.022)*g(y,1.655,.018)*front+q[7]*g(a,0,.03)*g(y,1.583,.016)*front+q[8]*g(y,1.708,.014)*st(.06,.10,z)+q[10]*g(a,0,.024)*g(y,1.617,.012)*st(.08,.11,z))
    Y=Y-.001*q[5]*tip*g(y,1.638,.012);X=X+.001*s*(q[6]*.7*g(a,.06,.02)*g(y,1.655,.018)*front+q[9]*g(y,1.665,.03)*st(.066,.082,a)*g(z,-.005,.035));return np.c_[X,Y,Z]
def sig(p):
    o=[]
    for y0 in np.arange(1.575,1.725,.015):
        q=p[abs(p[:,1]-y0)<.011];a=np.degrees(np.arctan2(q[:,0],q[:,2]))
        for c in range(-90,91,15):m=abs(a-c)<11;o.append(np.hypot(q[m][:,0],q[m][:,2]).max() if m.any() else np.nan)
    return np.array(o)
txt=open('scripts/men.gd').read();num=lambda t:[float(v) for v in re.findall(r'-?[\d.]+',t)]
K={int(a):(int(b),num(c)) for a,b,c in re.findall(r'(\d+): \[(\d+), -1, [\d.]+, \[([^\]]*)\]\]',txt.split('const KIN')[1].split('\n')[0])}
N=48;raw=[men[f'Head_{H[K[i][0] if i in K else i]}_0']['POSITION'] for i in range(N)]
far=lambda A,B:np.nanmean(abs(A-B))*1000
WIDE=np.array([.040,.09,.055,.16,3.5,2.5,3.0,4.0,2.2,3.5,1.6])
if args[1:]==['find']:
    r=np.random.default_rng(7);Q=[];G=[]
    for i in range(N):
        much=.75 if i<24 else 1.0;best=None
        for t in range(160):
            q=r.uniform(-1,1,11)*WIDE*much
            if i in K:q[:4]=np.clip(np.array(K[i][1])+q[:4]*.3,-.08,.24)
            s=sig(shape(raw[i],q));d=min([far(s,o) for o in G] or [9]);d-=.25*np.abs(q/WIDE).mean()
            if best is None or d>best[0]:best=(d,q,s)
        Q.append(best[1].round(3));G.append(best[2])
    print('const LOOK := ['+', '.join('['+', '.join('%g'%v for v in q)+']' for q in Q)+']');sys.exit()
Q=[num(t) for t in re.findall(r'\[([^\[\]]*)\]',txt.split('const LOOK :=')[1].split('\n')[0])] if 'const LOOK' in txt else [K[i][1]+[0]*7 if i in K else [0]*11 for i in range(N)]
G=[sig(shape(raw[i],Q[i])) for i in range(N)];D=sorted((far(G[a],G[b]),a,b) for a in range(N) for b in range(a));print('HEADS nearest two %.1f mm, each to his nearest %.1f on average; most alike'%(D[0][0],np.mean([min(d for d,a,b in D if i in(a,b)) for i in range(N)])),[(round(float(d),1),a,b) for d,a,b in D[:5]])
