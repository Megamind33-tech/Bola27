# The athlete's body: takes the kit body of men.glb (art/rocket.py, art/keeper.py), rounds it, gives it the muscles, bones and hollows of a footballer and bakes what light cannot reach.
# The skeleton, the weights, the pictures' layout and the place of every old corner stay, so every movement, glove, badge and number fits as before. Heads are not touched.
#   <python with numpy scipy pillow bpy meshoptimizer> art/rocket.py <Microsoft-Rocketbox> <raw> kit
#   <the same python> art/athlete.py <Microsoft-Rocketbox> <raw>      (in training/)
# -> assets/men/athlete.glb (Body_0..2, Keeper_0..2, each with four shapes beside the standard one: lean, strong, compact, tall), athlete_color.png (A = bare skin), athlete_relief.png (x, y, trim, gloss), weave.png (jersey x y, sock rib x y)
import sys,json,struct,ctypes as ct,numpy as np,scipy.ndimage as nd
from scipy.spatial import cKDTree
from PIL import Image
RB,RAW=sys.argv[1:3];D='assets/men/';N=2048
TYPE={5126:'f4',5121:'u1',5123:'u2',5125:'u4'};WIDE={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}
SHAPES=['lean','strong','compact','tall'] # beside `standard`, which is the mesh itself; Men.PROFILE knows the order
LODS={'Body':(10500,4200,1700),'Keeper':(12500,5000,2000)} # triangles, near to far
def st(a,b,x):t=np.clip((x-a)/(b-a),0,1);return t*t*(3-2*t)
def g(x,c,w):return np.exp(-((x-c)/w)**2)
def unit(v):return v/np.maximum(np.linalg.norm(v,axis=-1,keepdims=True),1e-9)

# ---- in and out ----
raw=open(D+'men.glb','rb').read();n_=struct.unpack('<I',raw[12:16])[0];J=json.loads(raw[20:20+n_]);BIN=raw[28+n_:]
def acc(i):
    a=J['accessors'][i];v=J['bufferViews'][a['bufferView']];k=WIDE[a['type']];t=TYPE[a['componentType']];r=np.frombuffer(BIN,t,k*a['count'],v.get('byteOffset',0)+a.get('byteOffset',0)).reshape(-1,k)
    return r/{'u1':255.,'u2':65535.}.get(t,1.) if a.get('normalized') else r
def mesh(name):
    p=[m for m in J['meshes'] if m['name']==name][0]['primitives'][0];A=p['attributes'];return {k:acc(A[v]).astype(float) for k,v in(('P','POSITION'),('U','TEXCOORD_0'),('V','TEXCOORD_1'),('C','COLOR_0'),('W','WEIGHTS_0'))}|{'B':acc(A['JOINTS_0']).astype(int),'I':acc(p['indices']).reshape(-1,3).astype(int)}
def write(path,meshes):
    j={k:json.loads(json.dumps(J[k])) for k in('asset','scene','scenes')};names=set(m['name'] for m in J['meshes']);nodes=[];to={}
    for i,q in enumerate(J['nodes']):
        if 'mesh' in q:continue
        to[i]=len(nodes);nodes.append(json.loads(json.dumps(q)))
    for q in nodes:
        if 'children' in q:q['children']=[to[c] for c in q['children'] if c in to]
    blob=bytearray();views=[];ac=[]
    def put(x,t,kind,target=None,norm=False,lim=False):
        x=np.ascontiguousarray(x,t);blob.extend(b'\0'*(-len(blob)%4));views.append({'buffer':0,'byteOffset':len(blob),'byteLength':x.nbytes}|({'target':target} if target else {}));blob.extend(x.tobytes())
        ac.append({'bufferView':len(views)-1,'componentType':{'f4':5126,'u1':5121,'u2':5123,'u4':5125}[t],'count':len(x),'type':kind}|({'normalized':True} if norm else {})|({'min':x.min(0).tolist(),'max':x.max(0).tolist()} if lim else {}));return len(ac)-1
    s=json.loads(json.dumps(J['skins'][0]));s['inverseBindMatrices']=put(acc(s['inverseBindMatrices']),'f4','MAT4');s['joints']=[to[i] for i in s['joints']]
    if 'skeleton' in s:s['skeleton']=to[s['skeleton']]
    j['skins']=[s];j['meshes']=[];hang=[i for i,q in enumerate(J['nodes']) if 'mesh' in q and J['meshes'][q['mesh']]['name']=='Body_0'][0];mum=[to[i] for i,q in enumerate(J['nodes']) if hang in q.get('children',[])];root=nodes[mum[0]].setdefault('children',[]) if mum else j['scenes'][j.get('scene',0)]['nodes']
    if not mum:root[:]=[to[c] for c in root if c in to]
    else:
        for z in j['scenes']:z['nodes']=[to[c] for c in z['nodes'] if c in to]
    for name,m in meshes.items():
        a={'POSITION':put(m['P'],'f4','VEC3',34962,lim=True),'NORMAL':put(m['N'],'f4','VEC3',34962),'TEXCOORD_0':put(m['U'],'f4','VEC2',34962),'TEXCOORD_1':put(m['V'],'f4','VEC2',34962),'COLOR_0':put(np.round(m['C']*255),'u1','VEC4',34962,True),'JOINTS_0':put(m['B'],'u1','VEC4',34962),'WEIGHTS_0':put(m['W'],'f4','VEC4',34962)}
        j['meshes'].append({'name':name,'extras':{'targetNames':SHAPES},'weights':[0]*len(SHAPES),'primitives':[{'attributes':a,'indices':put(m['I'].reshape(-1,1),'u2' if len(m['P'])<65536 else 'u4','SCALAR',34963),'targets':[{'POSITION':put(p,'f4','VEC3',34962,lim=True),'NORMAL':put(q,'f4','VEC3',34962)} for p,q in m['T']]}]});nodes.append({'name':name,'mesh':len(j['meshes'])-1,'skin':0});root.append(len(nodes)-1)
    j['nodes']=nodes;j['bufferViews']=views;j['accessors']=ac;j['buffers']=[{'byteLength':len(blob)}];t=json.dumps(j,separators=(',',':')).encode();t+=b' '*(-len(t)%4);blob.extend(b'\0'*(-len(blob)%4));open(path,'wb').write(struct.pack('<4sII',b'glTF',2,28+len(t)+len(blob))+struct.pack('<I4s',len(t),b'JSON')+t+struct.pack('<I4s',len(blob),b'BIN\0')+bytes(blob))

# ---- rounding: each edge gets a corner in its middle, lifted onto the curve its two ends describe (PN triangles); hems and soles stay edges ----
def weld(P):_,f,i=np.unique(np.round(P,5),axis=0,return_index=True,return_inverse=True);return f,i.ravel()
def normals(P,F):n=np.cross(P[F[:,1]]-P[F[:,0]],P[F[:,2]]-P[F[:,0]]);o=np.zeros_like(P);[np.add.at(o,F[:,k],n) for k in range(3)];return unit(o)
def creases(P,F,cos=.45):
    fn=unit(np.cross(P[F[:,1]]-P[F[:,0]],P[F[:,2]]-P[F[:,0]]));e={}
    for t,f in enumerate(F):
        for a,b in((f[0],f[1]),(f[1],f[2]),(f[2],f[0])):e.setdefault((min(a,b),max(a,b)),[]).append(t)
    return {k for k,t in e.items() if len(t)!=2 or fn[t[0]]@fn[t[1]]<cos}
def rounder(m,still):
    f,w=weld(m['P']);P=m['P'][f].copy();F=w[m['I']];nn=normals(P,F);hard=creases(P,F);rim={}
    for a,b in creases(P,F,-2):
        if P[a][1]>1.45 and abs(P[a][0])<.14:rim.setdefault(a,[]).append(b);rim.setdefault(b,[]).append(a) # the opening for his neck, a loop of 22 corners
    for _ in range(3):
        q={a:P[a]*.5+(P[n[0]]+P[n[1]])*.25 for a,n in rim.items()}
        for a,x in q.items():P[a]=x
    m['P']=m['P'].copy();at=np.isin(w,list(rim));m['P'][at]=P[w[at]];mid={};n=len(m['P']);add={k:[] for k in 'PUVCWB'};I=[]
    def half(a,b):
        k=(min(a,b),max(a,b))
        if k in mid:return mid[k]
        p,q=m['P'][a],m['P'][b];x=(p+q)/2;wa,wb=w[a],w[b]
        if (min(wa,wb),max(wa,wb)) not in hard and not(still[a] or still[b]):x=x-np.clip((((q-p)@nn[wa])*nn[wa]+((p-q)@nn[wb])*nn[wb])/8,-.006,.006)
        if wa in rim and wb in rim[wa]:c0=[z for z in rim[wa] if z!=wb][0];c1=[z for z in rim[wb] if z!=wa][0];x=(9*(P[wa]+P[wb])-P[c0]-P[c1])/16
        t={}
        for i in(a,b):
            for j_,v in zip(m['B'][i],m['W'][i]):t[j_]=t.get(j_,0)+v/2
        t=sorted(t.items(),key=lambda z:-z[1])[:4];t+=[(0,0.)]*(4-len(t));s=sum(v for _,v in t);c=(m['C'][a]+m['C'][b])/2;c[:2]=m['C'][a][:2]
        for k_,v in zip('PUVCWB',(x,(m['U'][a]+m['U'][b])/2,(m['V'][a]+m['V'][b])/2,c,[v/s for _,v in t],[j_ for j_,_ in t])):add[k_].append(v)
        mid[k]=n+len(add['P'])-1;return mid[k]
    for a,b,c in m['I']:
        ab,bc,ca=half(a,b),half(b,c),half(c,a);I+=[(a,ab,ca),(ab,b,bc),(ca,bc,c),(ab,bc,ca)]
    return {k:np.concatenate([m[k],np.array(add[k])]) for k in 'PUVCWB'}|{'I':np.array(I)}

# ---- anatomy: how far the surface stands out, in millimetres, by where it is. Legs and arms in their own measure: t along the bone, the angle round it from the front, outwards positive ----
SHO,ELB,WRI=np.array([.210,1.428,-.025]),np.array([.416,1.230,-.019]),np.array([.588,1.046,.081]);HIP,KNE,ANK=np.array([.088,.895,0.]),np.array([.109,.497,.016]),np.array([.117,.102,-.015])
#         pecs  lats  traps delts waist glutes quads vastus hams  calf  calfH ham/knee forearm biceps
HOW=dict(
 standard=(3.0, 2.0,  1.5,  2.0,  0.0,  2.0,   3.0,  4.0,   2.5,  5.0,  .27,  1.0,     3.0,    2.0),
 lean    =(1.0, 0.0,  0.5,  0.0, -5.0,  0.0,   0.5,  4.0,   1.0,  4.0,  .24,  1.5,     2.5,    0.5),
 strong  =(7.0, 7.5,  5.0,  7.0,  1.0,  5.0,   8.0,  7.5,   5.0,  7.5,  .29,  0.9,     6.0,    6.5),
 compact =(4.0, 3.0,  2.0,  3.0,  5.0,  8.0,   8.5,  8.5,   6.0,  10.0, .31,  0.8,     4.0,    3.0),
 tall    =(1.5, 3.5,  1.0,  3.5, -4.0,  1.0,   1.5,  5.0,   1.5,  4.0,  .20,  1.4,     3.0,    1.0))
def limb(p,a,b,front):
    d=b-a;L=np.linalg.norm(d);d=d/L;q=p-a;t=q@d/L;r=q-np.outer(q@d,d);f=front-d*(front@d);f=f/np.linalg.norm(f);o=np.cross(d,f);o=o*np.sign(o[0] or 1);return t,np.degrees(np.arctan2(r@o,r@f)),np.linalg.norm(r,axis=1)
def round_(a,c,w):return np.exp(-(((a-c+180)%360-180)/w)**2)
def sculpt(P,cloth,how,far_leg,far_arm): # cloth: 1 where it hangs over him and shows less
    pec,lat,trap,delt,waist,glu,quad,vas,ham,calf,high,knee,fore,bic=HOW[how];p=P*[1,1,1];p[:,0]=abs(p[:,0]);x,y,z=p.T;o=np.zeros(len(p));bare=1-cloth*.45;fwd=np.array([0,0,1.])
    # thigh and knee
    t,a,_=limb(p,HIP,KNE,fwd);leg=far_leg*st(-.06,.12,t)
    o+=leg*(quad*g(t,.45,.30)*round_(a,10,60)+ham*g(t,.50,.28)*round_(a,180,60)+vas*g(t,.84,.10)*round_(a,-48,26)+vas*.55*g(t,.74,.13)*round_(a,46,26))
    o+=leg*knee*(3.6*g(t,1.00,.055)*round_(a,2,20)-2.4*g(t,.985,.07)*(round_(a,46,17)+round_(a,-46,17))-1.6*g(t,.90,.035)*round_(a,0,22)-2.6*g(t,1.01,.06)*round_(a,180,26)+2.2*g(t,.94,.09)*(round_(a,146,15)+round_(a,-146,15)))
    # shin and calf: the inner head of the calf sits lower and stands out more than the outer one, then it runs out into the tendon
    t,a,_=limb(p,KNE,ANK,fwd);low=far_leg*st(-.02,.05,t)*(1-st(.96,1.04,t))
    o+=low*(calf*g(t,high,.16)*round_(a,-142,40)+calf*.72*g(t,high-.05,.14)*round_(a,146,36)-1.4*g(t,high,.15)*round_(a,180,11)+calf*.28*g(t,high+.20,.13)*round_(a,90,35)+1.7*g(t,.09,.035)*round_(a,0,16)+1.0*g(t,.45,.35)*round_(a,-12,14)-calf*.34*g(t,.80,.14)*(round_(a,128,30)+round_(a,-128,30))+1.2*g(t,.86,.12)*round_(a,180,14))
    # shoulder, upper arm, elbow, forearm
    t,a,_=limb(p,SHO,ELB,fwd);arm=far_arm
    o+=arm*(delt*g(t,.12,.22)*round_(a,60,80)+bic*g(t,.58,.20)*round_(a,0,48)+bic*.8*g(t,.50,.22)*round_(a,180,50)+1.6*g(t,.99,.05)*round_(a,180,26)-1.4*g(t,.94,.06)*round_(a,0,24))
    t,a,_=limb(p,ELB,WRI,fwd);f_=arm*st(0.,.08,t)*(1-st(.90,1.0,t));o+=f_*(fore*g(t,.20,.17)*round_(a,50,48)+fore*.9*g(t,.24,.18)*round_(a,-70,50)-fore*.35*g(t,.80,.16)*(round_(a,0,45)+round_(a,180,45)))
    # trunk, under a shirt
    body=(1-far_arm)*(1-far_leg)*st(.80,.90,y);front,back=st(.0,.07,z),st(.0,-.07,z)
    o+=body*(pec*front*(g(y,1.335,.060)*g(x,.085,.065)-.45*g(y,1.255,.030)*g(x,.09,.07))-1.2*front*g(x,0,.014)*g(y,1.33,.07)+lat*(g(y,1.25,.085)*st(.08,.15,x)*(1-front*.6))+lat*.5*back*g(y,1.34,.06)*g(x,.095,.045)-3.2*back*g(x,0,.022)*g(y,1.20,.20)+1.6*back*g(x,.040,.022)*g(y,1.10,.12)+trap*g(y,1.475,.035)*st(.05,.10,x)*(1-st(.15,.20,x))+waist*g(y,1.07,.075)*(.45+.55*st(.06,.13,x))+glu*back*g(y,.90,.065)*g(x,.085,.055))
    return o*bare*.001
def regions(m): # how much each corner goes with a leg, with an arm
    names=[J['nodes'][i]['name'] for i in J['skins'][0]['joints']];L=np.array([any(k in n for k in('Thigh','Calf','Knee','Foot','Toe','HipHalf')) for n in names]);A=np.array([any(k in n for k in('UpperArm','Forearm','ForeTwist','UpTwist','ElbowHalf','ShoulderHalf')) for n in names]);H=np.array(['Finger' in n or n.endswith('Hand') for n in names])
    return [(m['W']*q[m['B']]).sum(1) for q in(L,A,H)]
def even(x,w,F,n): # a value for each welded corner, spread over its neighbours
    E=np.concatenate([F[:,[0,1]],F[:,[1,2]],F[:,[2,0]]]);E=np.concatenate([E,E[:,::-1]]);o=x.copy();k=np.maximum(np.bincount(E[:,0],minlength=len(x)),1)
    for _ in range(n):s=np.zeros_like(o);np.add.at(s,E[:,0],o[E[:,1]]);o=.5*o+.5*(s.T/k).T
    return o

def sleeves(body,old): # a goalkeeper: the footballer's shirt, its short sleeves opened above the hem and grown on from those very corners down into his gloves; the gloves are those of art/keeper.py
    names=[J['nodes'][i]['name'] for i in J['skins'][0]['joints']];IB=acc(J['skins'][0]['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1);at={k:np.linalg.inv(q)[:3,3] for k,q in zip(names,IB)}
    e=np.minimum(body['U'][:,0],1-body['U'][:,0]);v=body['U'][:,1];shirt=np.round(body['C'][:,0],1)==.2;cut=shirt&((v>.30)&(v<.66)&(e<.285)|(v>=.57)&(e<.25));gone=cut[body['I']].any(1)
    from scipy.sparse import coo_matrix;from scipy.sparse.csgraph import connected_components
    f,w=weld(body['P']);P=body['P'][f];F=w[body['I'][~gone]];k=connected_components(coo_matrix((np.ones(len(F)*2),(np.r_[F[:,0],F[:,1]],np.r_[F[:,1],F[:,2]])),(len(P),)*2),directed=False)[1];main=np.bincount(k[F[:,0]]).argmax();gone[np.nonzero(~gone)[0][k[F[:,0]]!=main]]=True;arm=body['I'][gone];parts=[]
    def pick(m,I):u,i=np.unique(I,return_inverse=True);return {k:m[k][u] for k in 'PUVCWB'}|{'I':i.reshape(-1,3)}
    parts.append(pick(body,body['I'][~gone]));glove=old['C'][:,0]>.9;parts.append(pick(old,old['I'][glove[old['I']].all(1)]));F=w[body['I'][~gone]];E={}
    for a,b in np.r_[F[:,[0,1]],F[:,[1,2]],F[:,[2,0]]]:E[a,b]=1
    nxt={b:a for a,b in E if (b,a) not in E and abs(P[a][0])>.2} # round each opening, the way the new cloth has to run
    low=np.unique(arm[(body['U'][arm][...,1]>=.60).all(1)]);skin=body['P'][low] # his arm as it is under the cloth
    for side,sign in(('L',1),('R',-1)):
        S,El,H=(at[f'Bip01 {side} {q}'] for q in('UpperArm','Forearm','Hand'));sign=np.sign(S[0]);go=[i for i in nxt if P[i][0]*sign>0];print('opening',len(go),'x',sorted(set(round(abs(P[i][0]),2) for i in go)));ring=[go[0]]
        while nxt[ring[-1]]!=ring[0]:ring.append(nxt[ring[-1]])
        assert len(ring)==len(go),(len(ring),len(go));u,q_=unit(El-S),unit(H-El);l1,l2=np.linalg.norm(El-S),np.linalg.norm(H-El);t=np.linspace(0,1,40)[:,None];k=.05;c=np.concatenate([S+u*np.linspace(0,l1-k,30)[:,None],(1-t)**2*(El-u*k)+2*t*(1-t)*El+t*t*(El+q_*k),El+q_*np.linspace(k,l2+.1,40)[:,None]]);keep=np.r_[True,np.linalg.norm(np.diff(c,axis=0),axis=1)>1e-6];c=c[keep];d=np.r_[0,np.cumsum(np.linalg.norm(np.diff(c,axis=0),axis=1))];X=lambda x:np.stack([np.interp(x,d,c[:,z]) for z in range(3)],-1);wrist=d[np.argmin(np.linalg.norm(c-H,axis=1))];elbow=l1-.01
        def frame(x):t=unit(X(x+.004)-X(x-.004));a=unit(np.array([0,1.,0])-t[...,1:2]*t);return t,a,np.cross(t,a)
        def polar(p):
            x=d[cKDTree(c).query(p)[1]]
            for _ in range(4):t,a,b=frame(x);x=x+((p-X(x))*t).sum(-1)
            t,a,b=frame(x);q=p-X(x);return x,np.arctan2((q*b).sum(-1),(q*a).sum(-1)),np.linalg.norm(q,axis=-1)
        mine=skin[skin[:,0]*sign>0];sx,sa,sr=polar(mine);Q=P[ring];x0,a0,r0=polar(Q);turn=np.unwrap(a0);assert abs(abs(turn[-1]-turn[0]+((a0[0]-turn[-1]+np.pi)%(2*np.pi)-np.pi))-2*np.pi)<.01,'the opening does not go round once'
        def flesh(x,a): # how far out his skin is, evened over a few centimetres
            o=np.zeros(len(x))
            for i in range(len(x)):
                da=(sa-a[i]+np.pi)%(2*np.pi)-np.pi;g_=np.exp(-((sx-max(x[i],.235))/.016)**2-(da/.34)**2)+1e-12;o[i]=(g_*sr).sum()/g_.sum()
            return o
        K=38;M=len(ring);end=wrist-.012;n0=len(ring)+1;cols=np.r_[0:M,0];R=[];U=[];G=[];par=np.r_[0,np.cumsum(abs((np.diff(np.r_[a0,a0[0]])+np.pi)%(2*np.pi)-np.pi))]/(2*np.pi)
        for k in range(K+1):
            f_=k/K;x=x0+(end-x0)*f_;s=x-x0;z=st(0,.14,s);h=flesh(x,a0);loose=.013-.0065*st(.5,1.,f_)+.004*np.exp(-((x-elbow)/.05)**2);h=h+loose
            fold=(.0028*np.sin(x*150+1.6*np.sin(a0+1)+sign)*np.exp(-((x-elbow)/.07)**2)+.0020*np.sin(x*118-1.3*np.cos(a0))*st(.74,.86,f_)*(1-st(.95,1.,f_))+.0016*np.sin(2*a0+x*46))*st(.0,.05,s)
            r=r0*(1-z)+h*z+fold;t,a,b=frame(x);p=X(x)+(np.cos(a0)[:,None]*a+np.sin(a0)[:,None]*b)*r[:,None]
            if k==0:p=Q.copy()
            R.append(p[cols]);U.append(np.c_[.355+.29*(1-abs(2*par-1)),np.full(M+1,.63+.205*f_)]);G.append(np.r_[s,s[0]])
        R,U,G=(np.concatenate(q) for q in(R,U,G));full=np.zeros((len(low),len(names)));full[np.arange(len(low))[:,None],body['B'][low]]=0;np.add.at(full,(np.arange(len(low))[:,None],body['B'][low]),body['W'][low]);hemw=np.zeros((M,len(names)));np.add.at(hemw,(np.arange(M)[:,None],body['B'][f[ring]]),body['W'][f[ring]])
        d2=((skin[None]-R[:,None])**2).sum(-1);k_=np.exp(-(d2-d2.min(1,keepdims=True))/(2*.018**2));W=(k_@full)/k_.sum(1,keepdims=True);z=st(0,.07,G)[:,None];W=hemw[np.tile(cols,K+1)]*(1-z)+W*z;B=np.argsort(-W,1)[:,:4];W=np.take_along_axis(W,B,1);W/=W.sum(1,keepdims=True)
        I=[]
        for k in range(K):
            for i in range(M):a=k*(M+1)+i;I+=[(a,a+1,a+M+1),(a+1,a+M+2,a+M+1)]
        I=np.array(I);ax=X(polar(R)[0]);n=np.cross(R[I[:,1]]-R[I[:,0]],R[I[:,2]]-R[I[:,0]]);
        if ((R[I[:,0]]-ax[I[:,0]])*n).sum()<0:I=I[:,::-1]
        parts.append(dict(P=R,U=U,V=np.tile([9.,-.3],(len(R),1)),C=np.tile([.2,0,0,1.],(len(R),1)),W=W,B=B,I=I));print('sleeve',side,M,'round, from',x0.min().round(3),'to',round(end,3))
    o=0;I=[]
    for q in parts:I.append(q['I']+o);o+=len(q['P'])
    return {k:np.concatenate([q[k] for q in parts]) for k in 'PUVCWB'}|{'I':np.concatenate(I)}
def dense(name):
    m=mesh(name);glove=m['C'][:,0]>.9;m=sleeves(rounder(mesh('Body_0'),np.zeros(len(mesh('Body_0')['P']),bool)),rounder(m,glove)) if name.startswith('Keeper') else rounder(m,glove);f,w=weld(m['P']);P=m['P'][f];F=w[m['I']];F=F[(F[:,0]!=F[:,1])&(F[:,1]!=F[:,2])&(F[:,0]!=F[:,2])]
    leg,arm,hand=[q[f] for q in regions(m)];zone=m['C'][f,0];cloth=np.where((zone<.5),1.,.35);bare=(abs(P[:,0])>.30)&(zone<.3)&(P[:,1]<1.30)&(not name.startswith('Keeper'))|(zone<.5)&(P[:,1]<.62);cloth[bare]=0
    still=(zone>.7)|(np.isin(f,np.nonzero(m['C'][:,0]>.9)[0]))
    # what the modeller left angular: a little evening out that keeps the volume, not on hands, boots, collar and hems
    hard={v for e in creases(P,F) for v in e};keep=np.zeros(len(P));keep[list(hard)]=1;keep=np.maximum(keep,np.maximum(hand>.3,still));free=(1-np.minimum(even(keep,w,F,1)*1.6,1))[:,None]
    for lam in(.42,-.44)*2:P=P+free*lam*(even(P,w,F,1)-P)*2*.5
    E=np.array(list(creases(P,F,-2)));E=E[P[E[:,0]][:,1]>1.45];E=E[abs(P[E[:,0]][:,0])<.14];R=np.concatenate([P[E[:,0]]*(1-k)+P[E[:,1]]*k for k in(0,.25,.5,.75)]);P=P+normals(P,F)*(.0045*st(.032,.004,cKDTree(R).query(P)[0]))[:,None] # the collar stands off his neck
    n=normals(P,F);free=free[:,0]*np.where(P[:,1]>1.47,1-st(1.47,1.50,P[:,1])*st(.10,.07,abs(P[:,0])),1);hem=even(free,w,F,2);out={}
    for how in HOW:
        own=lambda h:sculpt(P,cloth,h,np.clip(leg,0,1),np.clip(arm,0,1));d=even(own('standard')+(own(how)-own('standard'))*1.7,w,F,1)*hem*(~still);q=P+n*d[:,None];out[how]=(q[w],normals(q,F)[w])
    m['P'],m['N']=out['standard'];m['T']=[(out[s][0]-m['P'],out[s][1]-m['N']) for s in SHAPES];print(name,'points',len(f),'triangles',len(m['I']),'largest step between two shapes %.1f mm'%(1000*max(np.linalg.norm(t[0],axis=1).max() for t in m['T'])));return m
def less(m,goal): # fewer triangles on the same corners: weights, shapes and rounded light of the fine one stay with each
    from meshoptimizer._loader import lib
    f=lib.meshopt_simplifyWithAttributes;f.restype=ct.c_size_t;f.argtypes=[ct.c_void_p,ct.c_void_p,ct.c_size_t,ct.c_void_p,ct.c_size_t,ct.c_size_t,ct.c_void_p,ct.c_size_t,ct.c_void_p,ct.c_size_t,ct.c_void_p,ct.c_size_t,ct.c_float,ct.c_uint,ct.c_void_p]
    # knees, calves, hands and shoulders are where he is looked at and where he bends; the flat of the boot's sole is not
    P=np.ascontiguousarray(m['P'],np.float32);I=np.ascontiguousarray(m['I'].ravel(),np.uint32);A=np.ascontiguousarray(np.c_[m['N']*.5,m['U']*.6,m['C'][:,:1]],np.float32);w=np.float32([.35,.35,.35,1,1,1]);o=np.zeros(I.size,np.uint32);err=ct.c_float()
    k=f(o.ctypes.data,I.ctypes.data,I.size,P.ctypes.data,len(P),12,A.ctypes.data,24,w.ctypes.data,6,None,goal*3,.25,0,ct.addressof(err));I=o[:k].reshape(-1,3).astype(int);use,I2=np.unique(I,return_inverse=True);r={q:m[q][use] for q in 'PNUVCWB'};r['I']=I2.reshape(-1,3);r['T']=[(a[use],b[use]) for a,b in m['T']];print('   ',len(I),'triangles',len(use),'corners, off by %.2f %%'%(err.value*100));return r

# ---- pictures ----
def lay(m,vals): # what the corners carry, drawn into the layout of the kit's picture
    out=np.zeros((N,N,vals.shape[1]),np.float32);on=np.zeros((N,N),bool);uv=m['U']*N-.5
    for t in m['I']:
        a,b,c=uv[t];x0,y0=np.maximum(np.floor(np.minimum(np.minimum(a,b),c)).astype(int)-1,0);x1,y1=np.minimum(np.ceil(np.maximum(np.maximum(a,b),c)).astype(int)+2,N);d=(b[1]-c[1])*(a[0]-c[0])+(c[0]-b[0])*(a[1]-c[1])
        if abs(d)<1e-9 or x1<=x0 or y1<=y0:continue
        X,Y=np.meshgrid(np.arange(x0,x1),np.arange(y0,y1));u=((b[1]-c[1])*(X-c[0])+(c[0]-b[0])*(Y-c[1]))/d;v=((c[1]-a[1])*(X-c[0])+(a[0]-c[0])*(Y-c[1]))/d;w=1-u-v;q=(u>-.02)&(v>-.02)&(w>-.02);out[Y[q],X[q]]=u[q][:,None]*vals[t[0]]+v[q][:,None]*vals[t[1]]+w[q][:,None]*vals[t[2]];on[Y[q],X[q]]=True
    ix=nd.distance_transform_edt(~on,return_distances=False,return_indices=True);return out[tuple(ix)],on
def reach(m): # how much of the sky each corner sees past his own body, arms half out
    import bpy;from mathutils.bvhtree import BVHTree;from mathutils import Vector
    f,w=weld(m['P']);P=m['P'][f];F=w[m['I']];n=normals(P,F);T=BVHTree.FromPolygons(P.tolist(),F.tolist());r=np.random.default_rng(3);K=56;o=np.zeros(len(P));z=(np.arange(K)+.5)/K;ph=np.arange(K)*2.39996;D0=np.stack([np.sqrt(1-z)*np.cos(ph),np.sqrt(1-z)*np.sin(ph),np.sqrt(z)],1)
    for i in range(len(P)):
        h=np.array([1,0,0]) if abs(n[i][0])<.8 else np.array([0,1,0]);a=unit(np.cross(n[i],h));b=np.cross(n[i],a);q=Vector(P[i]+n[i]*.0015);s=0.
        for d in D0@np.stack([a,b,n[i]]):
            hit=T.ray_cast(q,Vector(d),.30)[3];s+=1 if hit is None else min(hit/.30,1)**.6
        o[i]=s/K
    return even(o,w,F,1)[w]
def pictures(m):
    c=np.asarray(Image.open(RAW+'/kit_color.png').convert('RGB')).astype(np.float32)/255;r=np.asarray(Image.open(RAW+'/kit_normal.png').convert('RGB')).astype(np.float32)/255;sp=np.asarray(Image.open(RB+'/Assets/Avatars/Professions/Sports_Male_03/Textures/m300_body_specular.tga').convert('L')).astype(np.float32)/255
    # where the printed stripes of the old kit ended they left ticks in cloth and relief: out with them
    for q in(340,373,403,435,465,495,526,560):
        x0=int(round(q*N/900))
        for a in(c,r):
            for y0,y1 in((60,620),(820,1900)):k=np.linspace(0,1,23)[None,:,None];a[y0:y1,x0-11:x0+12]=a[y0:y1,x0-14:x0-11].mean(1,keepdims=True)*(1-k)+a[y0:y1,x0+12:x0+15].mean(1,keepdims=True)*k
    ao=reach(m);print('sky seen',np.percentile(ao,[1,10,50,90]).round(2));L,on=lay(m,np.c_[m['P'],ao,m['C'][:,0]]);X,Y,Z,A,zone=[L[...,i] for i in range(5)];x=abs(X);mm=np.median(np.linalg.norm(np.diff(L[...,:3],axis=1),axis=-1)[on[:,1:]])*1000;print('one dot is %.2f mm'%mm)
    # bare skin by where it is, not by its colour: nails are skin too
    arm=(x>.30)&(zone<.3);skin=nd.gaussian_filter((((c[...,0]-c[...,2])/np.maximum(c[...,0],.02))>.25).astype(np.float32),1.5)>.5;t,_,_=limb(np.stack([x,Y,Z],-1).reshape(-1,3),ELB,WRI,np.array([0,0,1.]));t=t.reshape(N,N);hand=arm&(t>.55);skin=(skin|hand)&on&(zone<.7);skin=nd.binary_opening(nd.binary_closing(skin,iterations=3),iterations=2);skin|=nd.binary_dilation(skin,iterations=8)&~on
    lum=c.mean(-1);chroma=(c[...,0]-c[...,2])/np.maximum(c[...,0],.02);pale=hand&(chroma<.27);far=nd.gaussian_filter(np.where(hand[...,None],c,0),(14,14,0))/np.maximum(nd.gaussian_filter(hand.astype(np.float32),14)[...,None],1e-3);nail=far*[1.10,1.06,1.06]*np.clip(lum/np.maximum(far.mean(-1),.05),.8,1.15)[...,None];w=nd.gaussian_filter(pale.astype(np.float32),1.2)[...,None];c=c*(1-w)+nail*w;print('nails and palms put right: %.2f %% of the hands'%(100*pale.sum()/hand.sum()))
    # the cut of the shirt: a collar, cuffs and the hem of the shorts in the second colour, instead of the stripes of 2008
    old=r[...,2]>.5;yy,xx=np.mgrid[:N,:N];side=np.minimum(xx,N-1-xx);scar=nd.binary_dilation(old&(side>612),iterations=17)&on&~skin&(zone<.3);ok=(on&~scar&(zone<.3)&~skin).astype(np.float32);den=sum(nd.gaussian_filter(ok,s_)*q_ for s_,q_ in((9,1),(26,.02)));soft=nd.gaussian_filter(scar.astype(np.float32),3)[...,None]
    for a_ in(c,r):a_[...]=a_*(1-soft)+(sum(nd.gaussian_filter(a_*ok[...,None],(s_,s_,0))*q_ for s_,q_ in((9,1),(26,.02)))/np.maximum(den,1e-5)[...,None])*soft
    leg=skin&(Y<.75);calm=nd.gaussian_filter(r,(5,5,0));r[leg]=r[leg]*.45+calm[leg]*.55 # the photographed knee was pressed in like a bruise
    f,wl=weld(m['P']);F=wl[m['I']];E=np.array(list(creases(m['P'][f],F,-2)));q=m['P'][f];ring=np.concatenate([q[E[:,0]]*(1-k)+q[E[:,1]]*k for k in np.linspace(0,1,24)]);ring=ring[ring[:,1]>1.45];dc=cKDTree(ring).query(L[...,:3].reshape(-1,3))[0].reshape(N,N)*1000;cloth=on&~skin&(zone<.5);shirt=cloth&(zone<.3);cuff=shirt&old&(side>534)&(side<562)&(yy>650)&(yy<1180);up=nd.distance_transform_edt(~cuff)*mm;hemd=nd.distance_transform_edt(~(skin&(zone<.5)&(zone>.3)))*mm;hem=cloth&(zone>.3)&old;hemd=nd.distance_transform_edt(~hem)*mm
    print('collar',int((shirt&(dc<15)).sum()),'cuffs',int(cuff.sum()),'hem',int(hem.sum()));trim=nd.gaussian_filter(((shirt&(dc<15))|cuff|hem).astype(np.float32),.8)
    # the creases pressed into the old shirt were so steep that a light one (the goalkeeper's yellow) had dark blots on its chest: they stay, but shallower, and no steeper than cloth hangs
    calm=nd.gaussian_filter((shirt).astype(np.float32),2)[...,None];v=r[...,:2]-.5;big=np.linalg.norm(v,axis=-1,keepdims=True);print('creases, steepest 1 %% of the shirt %.3f'%np.percentile(big[shirt],99));v=v*.075*np.tanh(big/.11)/np.maximum(big,1e-4);r[...,:2]=r[...,:2]*(1-calm)+(v+.5)*calm
    l_=c.mean(-1);wide=nd.gaussian_filter(l_*shirt,40)/np.maximum(nd.gaussian_filter(shirt.astype(np.float32),40),1e-3);c=c*(1+calm*((wide*(1+.16*np.tanh((l_/np.maximum(wide,.02)-1)/.16))/np.maximum(l_,.02))[...,None]-1))
    # seams: two rows of thread, 3 mm stitches
    H=np.zeros((N,N),np.float32);dash=st(-.35,.35,np.sin((xx+yy)*mm*2*np.pi/3.4))
    def row(d,at,where):return np.where(where,g(d,at,.75)*dash,0)
    for at in(19,24):H+=row(dc,at,shirt)
    for at in(2.5,6.5):H+=row(up,at,shirt&(x>.24))
    for at in(2.5,6.5):H+=row(hemd,at,cloth&(zone>.3))
    for y0,s_ in((150,1),(1738,-1)):H+=np.where(shirt&(x<.24),sum(g((yy-y0)*s_*mm,a,.75) for a in(1.5,6.5))*dash,0) # the hem of the shirt
    rib=np.where(shirt&(dc<15)|cuff,.5+.5*np.sin(np.where(cuff,yy*.9,np.arctan2(X,Z)*110)),0) # collar and cuffs are ribbed
    H=np.clip(H,0,1)+rib*.08;r[...,0]+=np.gradient(H,axis=1)*-.34;r[...,1]+=np.gradient(H,axis=0)*.34;r[...,2]=trim
    A=np.clip(A,0,1);shade=np.where(skin,.50+.50*st(.15,.80,A),.42+.58*st(.12,.80,A));shade=nd.gaussian_filter(shade,2);c=c*np.where(zone<.7,shade,.6+.4*shade)[...,None]*(1-.16*np.clip(H-rib*.08,0,1))[...,None]
    # Rocketbox's specular picture is how much light a place throws back, not metal: it becomes gloss, 0.5 = as the place would be anyway
    def rel(q):v=nd.gaussian_filter(sp,1);a=np.median(v[q]);b=max(np.percentile(v[q],95)-a,.01);return np.clip(.5+.35*(v-a)/b,0,1)
    gloss=np.where(skin,rel(skin),np.where(zone>.7,rel(on&(zone>.7)),.5))
    def save(n,*a):Image.fromarray((np.clip(np.dstack(a),0,1)*255+.5).astype(np.uint8)).save(D+n,optimize=True)
    save('athlete_color.png',c,nd.gaussian_filter(skin.astype(np.float32),.8));save('athlete_relief.png',r,gloss)
    # cloth from near: a jersey with small open diamonds, and the rib of a sock; both repeat without a seam
    K=256;v,u=np.mgrid[:K,:K]/K;n=16;a_=np.cos(2*np.pi*n*u)*np.cos(2*np.pi*n*v);jersey=st(-.75,.15,a_)+.12*np.sin(2*np.pi*n*4*v);ribs=abs(np.cos(np.pi*n*u))**.7+.16*np.sin(2*np.pi*n*2*v+np.pi*np.round(n*u*2))
    def bump(h,k):return [.5-(np.roll(h,-1,ax)-np.roll(h,1,ax))*k*s_ for ax,s_ in((1,1),(0,-1))]
    save('weave.png',*bump(jersey,.62),*bump(ribs,.62))
if __name__=='__main__':
    only=sys.argv[3] if len(sys.argv)>3 else '';out={};fine=None
    for name in('Body','Keeper'):
        m=dense(name+'_0');fine=fine or m
        for l,goal in enumerate(LODS[name]):out[f'{name}_{l}']=less(m,goal)
    write(D+'athlete.glb',out)
    if only!='mesh':pictures(fine)
