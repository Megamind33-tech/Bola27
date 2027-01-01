# The people beside a street court: python murmur.py <folder with m.onnx and vo/> <folder of downloads> <assets/sound>
# murmur0, murmur1: many voices, far off, with every sentence cut into bits and put together in another order, so that it is people and never words; under it a real crowd that chats (Gregor Quendel, CC BY 4.0). Two lengths that do not fit each other: together they do not come round again within a match.
# ohh0..3, yay0..2, few0..2: what a few dozen do when something happens, several of each.
import sys,os,glob,subprocess
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)));from shout import *
D,S,O=sys.argv[1:4];W=sys.argv[4:] or ['murmur','ohh','yay','few'];g=np.random.default_rng(21);V=Voice(D,4)
HE=['am_adam','am_echo','am_eric','am_fenrir','am_liam','am_michael','am_onyx','am_puck','bm_daniel','bm_fable','bm_george','bm_lewis'];HER=['af_bella','af_kore','af_sarah','af_nova','bf_emma','bf_isabella','bf_lily']
def wr(n,x,q=1):
    x=np.clip(x,-.97,.97);subprocess.run(['ffmpeg','-v','error','-y','-f','f32le','-ac','2','-ar',str(R),'-i','-','-map_metadata','-1','-c:a','libvorbis','-q:a',str(q),f'{O}/{n}.ogg'],input=x.astype('<f4').tobytes(),check=True);print(n,round(len(x)/R,1),'s rms',round(float(x.std()),3))
def rd(k,a,d):return np.frombuffer(subprocess.run(['ffmpeg','-v','error','-ss',str(a),'-t',str(d),'-i',glob.glob(f'{S}/q/*/* - {k} - *.mp3')[0],'-ac','2','-ar',str(R),'-f','f32le','-'],capture_output=True,check=True).stdout,'<f4').reshape(-1,2).astype(float)
two=lambda f,x:np.stack([f(x[:,0]),f(x[:,1])],1)
def put(o,x,at,pan,round_=False):
    n=len(o);q=int(at*R)+np.arange(len(x));m=slice(None)
    if round_:q%=n
    else:m=q<n;q=q[m]
    np.add.at(o,(q,0),x[m]*np.cos(pan*np.pi/2));np.add.at(o,(q,1),x[m]*np.sin(pan*np.pi/2))
def even(x,w=2.):k=int(w*R)//2;c=np.concatenate([[0],np.cumsum((x**2).mean(1))]);i=np.arange(len(x));a=np.maximum(i-k,0);b=np.minimum(i+k,len(x));e=np.sqrt((c[b]-c[a])/(b-a));return x/np.maximum(e,e.max()*.05)[:,None]
def loop(x,f):f=int(f*R);w=np.linspace(0,1,f)[:,None];o=x[f:].copy();o[-f:]=o[-f:]*np.sqrt(1-w)+x[:f]*np.sqrt(w);return o
TALK=["He was there with his brother and two others from the other side of the town.","I never really thought about it, but you may be right this time.","We could go down to the water later, if it does not start to rain.","She said that they would come over on Sunday, all of them together.","It costs more than it did last year, and it is not even better.","You have to see the new one, it is a lot bigger than before.","No, he moved away a long time ago, somewhere near the coast.","My mother makes it with a little bit of lemon and a lot of pepper."]
MORE=[("Ontem fomos à praia e ficamos lá até muito tarde com toda a família.",['pf_dora','pm_alex']),("La semana pasada estuvimos en casa de mi primo y comimos muy bien.",['ef_dora','em_alex']),("Ieri siamo andati al mercato e abbiamo comprato tante cose buone.",['if_sara','im_nicola']),("Hier on est allés chez ma tante, et il y avait beaucoup de monde.",['ff_siwis'])]
def bits(x): # cut where it is quiet, each bit shorter than a word, in another order
    e=np.sqrt(np.convolve(x**2,np.ones(360)/360,'same'));c=[0]
    while c[-1]<len(x)-int(.20*R):a=c[-1]+int(.085*R);b=min(c[-1]+int(.19*R),len(x)-1);c.append(a+int(np.argmin(e[a:b])))
    p=[x[a:b] for a,b in zip(c,c[1:])];g.shuffle(p);f=int(.018*R);w=np.linspace(0,1,f);o=p[0].copy()
    for q in p[1:]:
        if len(q)<2*f:continue
        o[-f:]=o[-f:]*(1-w)+q[:f]*w;o=np.concatenate([o,q[f:]])
    return o
if 'murmur' in W:
    said=[(V.say(t,v,g.uniform(.95,1.2))) for t in TALK for v in g.choice(HE+HER,3,replace=False)]+[V.say(t,v) for t,vs in MORE for v in vs]
    for n,T in enumerate((43.,31.)):
        o=np.zeros((int(T*R),2))
        for p in range(26): # so many talk, each with pauses, some near and most of them not
            far=g.uniform(.45,1.);pan=g.uniform(.05,.95);k=g.uniform(.90,1.10);at=g.uniform(0,T);left=T*g.uniform(.45,.7);x0=said[g.integers(len(said))]
            while left>0:
                x=bits(x0);x=np.interp(np.arange(0,len(x)-1,k),np.arange(len(x)),x);x=band(x/np.sqrt((x**2).mean()),190,1500+2300*(1-far));u=np.arange(len(x))/len(x);x*=np.sin(np.pi*u)**.35*10**(-far*11/20)
                for d,v,s in((0,1,0),(.017,.4,.2),(.037,.32,-.25),(.061,.25,.3),(.097,.18,-.3),(.143,.12,.1)):put(o,x*v,at+d,np.clip(pan+s,0,1),True)
                at+=len(x)/R+g.uniform(.3,3.);left-=len(x)/R
        o=even(o,3.);r=even(rd('07',23,14.5),2.5);r=r[np.arange(int((T+3)*R))%len(r)];r=loop(two(lambda y:band(y,160,3800),r),3.)[:len(o)];m=even(o,2.)*.75+np.pad(r/r.std(),((0,len(o)-len(r)),(0,0)))*.5;wr(f'murmur{n}',m/m.std()*.075,0)
def group(words,n,spread,high,hold,tail,down=0.,low_=200,top_=5200):
    o=np.zeros((int((2.6+tail)*R),2))
    for i in range(n):
        v=(HE*2+HER)[g.integers(31)];x=V.say(words[g.integers(len(words))],v,g.uniform(.8,1.05));p=pw.harvest(x,R)[0];p=np.median(p[p>0]) if (p>0).any() else 150.;y=shout(x,np.clip(high*(1.45 if v in HER else 1.)*g.uniform(.85,1.18)/p,.8,2.0),hold*g.uniform(.85,1.2),g.uniform(.96,1.06),1.8)
        if down:k=np.linspace(1.03,1-down,int(len(y)/(1-down/2)));q=np.cumsum(k);y=np.interp(q[q<len(y)-1],np.arange(len(y)),y)
        far=g.uniform(0,1);put(o,yard(band(y,low_,top_*(1-.5*far)),1.6,g)*10**(-far*9/20),abs(g.normal(0,spread)),g.uniform(.05,.95))
    return o
def end(x,a,b):t=np.arange(len(x))/R;T=len(x)/R;return x*(np.clip(t/a,0,1)*np.clip((T-t)/b,0,1)**1.4)[:,None]
def claps(n,T,fast,a0=.5):
    c=np.zeros((int(T*R),2))
    for i in range(n):
        f=g.uniform(*fast);pan=g.uniform(.05,.95);far=g.uniform(.3,1);a=g.uniform(0,a0);lo,hi=g.uniform(700,1100),g.uniform(2200,4200)
        for j in range(int(g.uniform(.5,.95)*(T-a0)*f)):h=band(g.normal(size=int(.05*R))*np.exp(-np.arange(int(.05*R))/R/.006),lo,hi)*far*g.uniform(.7,1);put(c,yard(h,1.2,g),a+j/f*g.uniform(.98,1.02),pan)
    return c
if 'ohh' in W:
    for n,w in enumerate((["Ohhh!","Oh!","Ohhh no!"],["Ahhh!","Oh!","Ohhh!"],["Ohhh!","Nooo!","Ohh!"],["Ooooh!","Ohhh!","Wow!"])):
        x=group(w,15,.13,[185,195,180,215][n],1.9,.2,[.22,.18,.26,.08][n],top_=3400);wr(f'ohh{n}',end(x/x.std()*.10,.01,1.2))
if 'yay' in W:
    for n in range(3):
        x=group(["Yeah!","Yes!","Yeaaah!","Wooo!","Goal!","Come on!","Yes!"],20,.28,255,1.6,.9);r=rd(['05','06','04'][n],[4,6,2][n],3.5);r=two(lambda y:band(y,220,5500),r);r=np.pad(r/r.std(),((0,max(len(x)-len(r),0)),(0,0)))[:len(x)];c=claps(12,3.4,(3.5,5.2),.7)[:len(x)];c=np.pad(c,((0,len(x)-len(c)),(0,0)));m=x/x.std()+r*.55+c/c.std()*.35;wr(f'yay{n}',end(m/m.std()*.11,.02,1.5))
if 'few' in W:
    for n in range(3):c=claps([13,9,18][n],[3.,2.6,3.6][n],(3.2,4.9));wr(f'few{n}',end(c/abs(c).max()*.5,.01,.8))
