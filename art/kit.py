# Dresses the player in a real garment: fits the CC0 "Blank Football Kit" (mint.gg) to the body in athlete.glb, gives it collar, cuffs and hems with
# thickness, takes the old painted kit off the body, and carries neck, arm and thigh skin on under the cloth so no edge ever shows.
# python3 art/kit.py <pristine athlete.glb> <meshoptimizer folder> <work folder>
import sys,os,json,struct,subprocess;import numpy as np;from PIL import Image
from glb import load,acc
SRC,MO,TMP=sys.argv[1:4];HERE=os.path.dirname(os.path.abspath(__file__));OUT=HERE+'/../game/assets/athlete/';nrm=lambda v:v/(np.linalg.norm(v,axis=-1,keepdims=True)+1e-12);ss=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
j,B=load(SRC);BN=[j['nodes'][i]['name'] for i in j['skins'][0]['joints']];H=np.zeros((21,3))
par={c:i for i,n in enumerate(j['nodes']) for c in n.get('children',[])};JI=j['skins'][0]['joints']
for k,i in enumerate(JI):H[k]=np.array(j['nodes'][i].get('translation',[0]*3))+(H[JI.index(par[i])] if par.get(i) in JI else 0)
JT=lambda n:H[BN.index(n)]
def prim(n):return [m for m in j['meshes'] if m['name']==n][0]['primitives'][0]
def mesh(n):
    m=prim(n);g=lambda k:acc(j,B,m['attributes'][k]);W=np.zeros((len(g('POSITION')),21));w=g('WEIGHTS_0');J=g('JOINTS_0')
    for c in range(4):np.add.at(W,(np.arange(len(W)),J[:,c]),w[:,c])
    return dict(P=g('POSITION').astype(float),N=g('NORMAL').astype(float),UV=g('TEXCOORD_0').astype(float),W=W,C=g('COLOR_0').astype(float),F=acc(j,B,m['indices']).reshape(-1,3).astype(int),T=[acc(j,B,t['POSITION']).astype(float) for t in m.get('targets',[])],TN=[acc(j,B,t['NORMAL']).astype(float) for t in m.get('targets',[]) if 'NORMAL' in t])
def weld(P,F,d=4):
    _,a,ix=np.unique(np.round(P,d),axis=0,return_index=True,return_inverse=True);ix=ix.ravel();f=ix[F];f=f[(f[:,0]!=f[:,1])&(f[:,1]!=f[:,2])&(f[:,2]!=f[:,0])];return P[a],f,ix
def normals(P,F):
    n=np.cross(P[F[:,1]]-P[F[:,0]],P[F[:,2]]-P[F[:,0]]);N=np.zeros_like(P)
    for k in range(3):np.add.at(N,F[:,k],n)
    return nrm(N)
def clip(P,F,f): # keep f>0, splitting triangles on the line
    P=list(map(tuple,P));f=list(f);new={};out=[]
    def cut(a,b):
        k=(min(a,b),max(a,b))
        if k not in new:t=f[k[0]]/(f[k[0]]-f[k[1]]);new[k]=len(P);P.append(tuple(np.array(P[k[0]])*(1-t)+np.array(P[k[1]])*t));f.append(0.)
        return new[k]
    for t in F:
        s=[f[i]>0 for i in t]
        if all(s):out.append(tuple(t));continue
        if not any(s):continue
        q=[]
        for a,b in((0,1),(1,2),(2,0)):
            if s[a]:q.append(t[a])
            if s[a]!=s[b]:q.append(cut(t[a],t[b]))
        for i in range(1,len(q)-1):out.append((q[0],q[i],q[i+1]))
    P=np.array(P);F=np.array(out);u=np.unique(F);m=np.full(len(P),-1);m[u]=np.arange(len(u));P,F,_=weld(P[u],m[F],5);return P,F
def biggest(P,F):
    l=np.arange(len(P))
    while 1:
        m=l[F].min(1);q=l.copy()
        for k in range(3):np.minimum.at(q,F[:,k],m)
        q=q[q]
        if (q==l).all():break
        l=q
    c=l[F[:,0]];v,n=np.unique(c,return_counts=True);F=F[c==v[n.argmax()]];u=np.unique(F);m=np.full(len(P),-1);m[u]=np.arange(len(u));return P[u],m[F]
def border(F): # directed edges with no twin
    E=np.concatenate([F[:,[0,1]],F[:,[1,2]],F[:,[2,0]]]);s=set(map(tuple,E));return [e for e in map(tuple,E) if (e[1],e[0]) not in s]
def loops(E):
    nx={a:b for a,b in E};L=[]
    while nx:
        a=next(iter(nx));l=[a];b=nx.pop(a)
        while b in nx:l.append(b);b=nx.pop(b)
        if len(l)>5:L.append(l)
    return L
def lap(P,F,X,n,k=.5): # an open edge only follows itself, or smoothing would drag it into the cloth
    E=np.unique(np.sort(np.concatenate([F[:,[0,1]],F[:,[1,2]],F[:,[2,0]]]),1),axis=0);b=np.zeros(len(P),bool);B_={tuple(sorted(e)) for e in border(F)};b[[i for e in B_ for i in e]]=True;eb=np.array([tuple(e) in B_ for e in E.tolist()]);u=(~b[E[:,0]]|eb)*1.;v=(~b[E[:,1]]|eb)*1.;c=np.zeros(len(P));np.add.at(c,E[:,0],u);np.add.at(c,E[:,1],v);X=X.copy()
    for _ in range(n):
        s=np.zeros_like(X);np.add.at(s,E[:,0],X[E[:,1]]*u[:,None]);np.add.at(s,E[:,1],X[E[:,0]]*v[:,None]);X+=np.where(c[:,None]>0,s/np.maximum(c,1)[:,None]-X,0)*k
    return X
def near(p,Q,k=1):
    I=[];D=[]
    for i in range(0,len(p),1500):
        d=((p[i:i+1500,None]-Q[None])**2).sum(-1);q=np.argpartition(d,k-1,1)[:,:k];I.append(q);D.append(np.take_along_axis(d,q,1))
    return np.sqrt(np.concatenate(D)),np.concatenate(I)
def simplify(P,F,n):
    open(TMP+'/a.bin','wb').write(np.array([len(P),F.size],'<u4').tobytes()+P.astype('<f4').tobytes()+F.astype('<u4').tobytes());print(subprocess.run(['node',HERE+'/simplify.mjs',MO,TMP+'/a.bin',TMP+'/b.bin',str(n)],capture_output=True,text=True).stdout.strip());F=np.fromfile(TMP+'/b.bin','<u4').reshape(-1,3).astype(int);u=np.unique(F);m=np.full(len(P),-1);m[u]=np.arange(len(u));return u,m[F]

# ---- the body, and which of it is cloth
body=mesh('Body')
def muscle(b): # an athlete's limbs: fuller calf behind, thigh in front, upper arm and forearm, narrow at knee, ankle and wrist
    P=b['P'];N0=b['N'].copy()
    for s_ in 'LR':
        for a,c,own,at,wide,amp,face in(('thigh_','shin_',('thigh_',),.42,.22,.09,[0,0,.45]),('shin_','foot_',('shin_',),.27,.15,.13,[0,0,-.8]),('uparm_','loarm_',('uparm_',),.52,.20,.09,[0,0,.3]),('loarm_','hand_',('loarm_',),.24,.18,.12,[0,0,.2])):
            A=JT(a+s_);d=JT(c+s_)-A;L=np.linalg.norm(d);d=d/L;q=P-A;l=q@d/L;rv=q-(q@d)[:,None]*d;w=sum(b['W'][:,BN.index(o+s_)] for o in own);n=nrm(rv);k=amp*np.exp(-((l-at)/wide)**2)*(1+(n@np.array(face)))*w;P+=rv*k[:,None]
muscle(body);M=np.array(Image.open(OUT+'body_mask.png').convert('RGB'))/255.;q=np.clip((body['UV']*M.shape[0]).astype(int),0,M.shape[0]-1);mk=M[q[:,1],q[:,0]];cl=(mk[:,0]<.5)&(mk[:,1]<.5)&(body['P'][:,1]>.45);OP,ON=body['P'][cl],body['N'][cl];OW=body['W'][cl]
# ---- fit: heights by landmark, width by the shoulders, depth centred on his own trunk, sleeves swung out to his arms
gj,gB=load(HERE+'/kit_src/blank-football-kit.glb');gp=gj['meshes'][0]['primitives'][0];P,F,_=weld(acc(gj,gB,gp['attributes']['POSITION']).astype(float),acc(gj,gB,gp['indices']).reshape(-1,3).astype(int),5)
if (np.cross(P[F[:,1]]-P[F[:,0]],P[F[:,2]]-P[F[:,0]])*P[F[:,0]]).sum()<0:F=F[:,::-1]
G0=P.copy();yk=np.array([-1.0,-.95,-.32,.64,.94,1.]);yo=np.array([.505,.53,.835,1.415,1.54,1.565]);t=np.linspace(-1.1,1.1,441);v=np.interp(t,yk,yo);v[:5]=v[5];v=np.convolve(np.pad(v,12,mode='edge'),np.ones(25)/25,'valid');Y=np.interp(P[:,1],t,v)
ys=np.linspace(.6,1.5,19);trunk=np.abs(OP[:,0])<.10;zc=np.array([ (lambda s:(s.max()+s.min())/2 if len(s) else 0)(OP[trunk&(np.abs(OP[:,1]-y)<.05)][:,2]) for y in ys]);gz=(P[:,2].max()+P[:,2].min())/2
P=np.stack([P[:,0]*.548,Y,(P[:,2]-gz)*.545+np.interp(Y,ys,np.convolve(np.pad(zc,2,mode='edge'),np.ones(5)/5,'valid'))],1)
SL=np.zeros(len(P))
for sg,s in((1,'L'),(-1,'R')):
    a=np.array([.362*.548,np.interp(.37,t,v)]);b=np.array([.27*.548,np.interp(.85,t,v)]);d=b-a;d/=np.linalg.norm(d);x=P[:,0]*sg;r=np.stack([x,P[:,1]],1)-a;w=ss(-.012,.050,r@np.array([d[1],-d[0]]))*(P[:,1]>1.1)*(x>0);SL+=w
    S=JT('uparm_'+s);el=JT('loarm_'+s)-S;tip=w>.99;f=P[tip];far=f[f[:,1]<np.quantile(f[:,1],.12)].mean(0);u0=nrm(far-S);u1=nrm(el);ax=np.cross(u0,u1);an=np.arctan2(np.linalg.norm(ax),u0@u1);ax=nrm(ax);print('sleeve',s,'swing',round(np.degrees(an),1),'reach',round(np.linalg.norm(far-S)/np.linalg.norm(el),2))
    q=P-S;h=an*w;c,k=np.cos(h)[:,None],np.sin(h)[:,None];q=q*c+np.cross(ax,q)*k+ax*(q@ax)[:,None]*(1-c);l=q@u1;q+=u1*(np.clip(l,0,1)*w*.32)[:,None];P=np.where(w[:,None]>0,q+S,P)
SL=np.clip(SL,0,1);P=np.where((ss(.02,.3,SL)*(1-ss(.7,.98,SL)))[:,None]>0,P+(lap(P,F,P,6)-P)*(ss(.02,.3,SL)*(1-ss(.7,.98,SL)))[:,None],P)
# cut the openings first: the source closes each one with a cap just inside
arm=lambda P,s:((P-JT('uparm_'+s))@nrm(JT('loarm_'+s)-JT('uparm_'+s)))/np.linalg.norm(JT('loarm_'+s)-JT('uparm_'+s))
c=P[F].mean(1);n=nrm(np.cross(P[F[:,1]]-P[F[:,0]],P[F[:,2]]-P[F[:,0]]));bad=np.zeros(len(F),bool)
for sg,s in((1,'L'),(-1,'R')): # the source folds a wall back inside each opening: take it away, ours are sewn on below
    e=nrm(JT('loarm_'+s)-JT('uparm_'+s));m=(c[:,0]*sg>.22)&(arm(c,s)>.45);o=c[m&(arm(c,s)<.74)].mean(0);r=c-o;r-=(r@e)[:,None]*e;bad|=m&((n*nrm(r)).sum(1)<.25)
    m=(c[:,1]<.66)&(c[:,0]*sg>0);o=c[m].mean(0);r=(c-o)*[1,0,1];bad|=m&((n*nrm(r)).sum(1)<.25)
P,F=(lambda u:(P[u],np.searchsorted(u,F[~bad]),SL.__setitem__(slice(0,len(u)),SL[u])))(np.unique(F[~bad]))[:2];SL=SL[:len(P)]
f=np.minimum.reduce([P[:,1]-.615]+[np.where(P[:,0]*sg>.22,.66-arm(P,s),1) for sg,s in((1,'L'),(-1,'R'))]);print('caps',[len(l) for l in loops(border(biggest(*clip(P,F,f))[1]))])
Q=np.c_[P,SL];SLP=P.copy();P,F=biggest(*clip(P,F,f));SL=np.concatenate([(lambda d,i:(SL[i]/(d+1e-4)).sum(1)/(1/(d+1e-4)).sum(1))(*near(P[a:a+1500],SLP,3)) for a in range(0,len(P),1500)])
# his shoulders carry it: the yoke lies on them; everywhere else it hangs free and is only kept from sinking deep into him
for it in range(5):
    N=normals(P,F);d,i=near(P,OP,5);w=1/(d+.006)**2;w/=w.sum(1,keepdims=True);n=nrm((ON[i]*w[...,None]).sum(1));c=(OP[i]*w[...,None]).sum(1);sd=((P-c)*n).sum(1);same=((N*n).sum(1)>.5)*(1-ss(.6,.95,SL))*ss(.62,.70,P[:,1])
    yoke=ss(1.33,1.42,P[:,1])*(1-ss(.27,.36,np.abs(P[:,0])))*same;D=n*(np.clip(.003-sd,-.05,.05)*yoke*.7+np.clip(-.022-sd,0,.04)*same*(1-yoke))[:,None];P=P+lap(P,F,D,10)
    k=(ss(1.30,1.40,P[:,1])*(1-ss(.30,.40,np.abs(P[:,0]))))[:,None];P=P+(lap(P,F,P,6)-P)*k
P=lap(P,F,P,1,.3)
# each sleeve hangs round its arm: centred on the skin, with room all the way round
for sg,s in((1,'L'),(-1,'R')):
    S=JT('uparm_'+s);e=JT('loarm_'+s)-S;L=np.linalg.norm(e);e=e/L;e1=nrm(np.cross(e,[0,0,1.]));e2=np.cross(e,e1);sk=body['P'][(mk[:,0]>.5)&(body['P'][:,0]*sg>.2)];l=(sk-S)@e/L;sk=sk[(l>.70)&(l<.95)]-S;mc=lambda x:(x.max(0)+x.min(0))/2;ca=mc(np.stack([sk@e1,sk@e2],1));ra=np.linalg.norm(np.stack([sk@e1,sk@e2],1)-ca,axis=1).max()
    q=P-S;l=(q@e)/L;k=ss(.4,.95,SL)*(P[:,0]*sg>.2);xy=np.stack([q@e1,q@e2],1);cs=np.array([mc(xy[(k>.9)&(np.abs(l-b)<.05)]) for b in np.linspace(.35,.64,8)]);c=np.stack([np.interp(l,np.linspace(.35,.64,8),cs[:,i]) for i in(0,1)],1);r=xy-c;m=np.linalg.norm(r,axis=1);want=np.maximum(m,ra+.010+.006*np.clip(l,0,1));print('arm centre',ca.round(3),'radius',ra.round(3),'sleeve was',cs[-1].round(3))
    f=ss(.10,.55,l)*k;new=c+(ca-c)*f[:,None]+r*(1+(want/np.maximum(m,1e-6)-1)*f)[:,None];P=P+((new-xy)[:,:1]*e1+(new-xy)[:,1:]*e2)+e*(L*.12*ss(.15,.66,l)*k)[:,None]
k=(ss(.2,.5,SL)*(1-ss(.9,1.,SL)))[:,None];P=P+(lap(P,F,P,8)-P)*k
# ---- openings
neck=np.array([0,0,JT('neck')[2]+.006]);hem_=np.interp(-.30,t,v);wst=np.interp(-.345,t,v)
f=np.minimum(P[:,1]-hem_,np.where(P[:,1]>1.40,(P[:,0]/.086)**2+((P[:,2]-neck[2])/(.086+.034*np.clip(1-np.abs(P[:,0])/.062,0,1)*(P[:,2]>0)))**2-1,1))
shirt=biggest(*clip(P,F,f));f=wst-P[:,1];shorts=biggest(*clip(P,F,f));# the shirt hangs outside the shorts
for M_,g in((shorts,lambda y:-.017*ss(.72,.80,y)),(shirt,lambda y:.007*(1-ss(.84,.95,y)))):
    q=M_[0];c=np.array([0,0,(q[:,2][q[:,1]<.95].max()+q[:,2][q[:,1]<.95].min())/2]);q+=nrm((q-c)*[1,0,1])*g(q[:,1])[:,None]
# ---- charts: every vertex can say where it is on the folds picture (UV) and where on the shirt's design (UV2)
def chart(P,F,part): # -> per corner uv, design, region
    c=P[F].mean(1);n=nrm(np.cross(P[F[:,1]]-P[F[:,0]],P[F[:,2]]-P[F[:,0]]));Q=P[F];uv=np.zeros((len(F),3,2));de=np.zeros((len(F),3,2));rg=np.zeros((len(F),3))
    def ang(x,z,cx,cz):
        a=np.arctan2(x,z);a0=np.arctan2(cx,cz)[:,None];return a0+(a-a0+np.pi)%(2*np.pi)-np.pi
    if part=='shirt':
        slv=np.zeros(len(F),int)
        for k,(sg,s) in enumerate(((1,'L'),(-1,'R'))):
            S=JT('uparm_'+s);el=JT('loarm_'+s)-S;L=np.linalg.norm(el);el=el/L;m=((c-S)@el>.012)&(c[:,0]*sg>.20);slv[m]=k+1;e1=nrm(np.cross(el,[0,0,1.]))*sg;e2=np.cross(el,e1);r=Q-S;l=(r@el)/L;cc=c-S;a=ang(r@e1,r@e2,cc@e1,cc@e2)
            uv[m]=np.stack([.65+(a/(2*np.pi)+.5)*.34*.96,(.01 if k==0 else .37)+np.clip(l,0,1)/.9*.33],-1)[m];de[m]=np.stack([a,l],-1)[m];rg[m]=.4;print('sleeve end',(l.max(1)[m]).max().round(3))
        m=slv==0;a=ang(Q[...,0],Q[...,2],c[:,0],c[:,2]);uv[m]=np.stack([.31+a/(2*np.pi)*.56,.01+(1.56-Q[...,1])/.78*.70],-1)[m];de[m]=np.stack([Q[...,0],Q[...,1]],-1)[m];rg[m]=(.1+.1*np.clip((neck[2]-.008-Q[...,2])/.05,-1,1))[m]
    else:
        k=(c[:,0]<0).astype(int);sg=1-2*k;cx=.10*sg;a=ang((Q[...,0]-cx[:,None])*sg[:,None],Q[...,2],(c[:,0]-cx)*sg,c[:,2]);uv=np.stack([np.where(k,.75,.25)[:,None]+a/(2*np.pi)*.44,.755+(.93-Q[...,1])/.40*.235],-1);de=np.stack([a-np.pi/2,Q[...,1]],-1);rg[:]=.6
    return uv,de,rg
def pack(P,F,N,uv,de,rg,X): # corners -> shared vertices
    k=np.concatenate([F.reshape(-1,1),np.round(uv.reshape(-1,2),5),np.round(de.reshape(-1,2),5),rg.reshape(-1,1)],1);_,a,ix=np.unique(k,axis=0,return_index=True,return_inverse=True);v=F.ravel()[a];return dict(P=P[v],N=N[v],UV=uv.reshape(-1,2)[a],U2=de.reshape(-1,2)[a],R=rg.ravel()[a],F=ix.reshape(-1,3),X=[x[v] for x in X])
def cloth_w(p):
    d,i=near(p,OP,40);ok=(np.sign(OP[i][...,0])==np.sign(p[:,0])[:,None])|(np.abs(p[:,0])[:,None]<.03);w=(ok+1e-6)/(d+.012)**3;w/=w.sum(1,keepdims=True);return (OW[i]*w[...,None]).sum(1)
def swept(E,P,N,rows): # bands: rows of (fn(points, normals) -> points)
    V=[P[[a for a,b in E]]];
    return V
kit=[];lk=lambda W:W/W.sum(1,keepdims=True)
# ---- the cloth is let go: it hangs on him with his arms down, and gravity makes the folds (art/drape.cpp). Colours and pattern stay with the cut, so stripes bend with the cloth.
def tool(*a):print(subprocess.run([TMP+'/drape',*map(str,a)],capture_output=True,text=True).stdout.strip(),flush=True)
def even(P,F,h):
    open(TMP+'/m.bin','wb').write(np.array([len(P),len(F)],'<u4').tobytes()+P.astype('<f4').tobytes()+F.astype('<u4').tobytes());tool('mesh',TMP+'/m.bin',TMP+'/n.bin',h);b=open(TMP+'/n.bin','rb').read();n,m=np.frombuffer(b,'<u4',2);return np.frombuffer(b,'<f4',n*3,8).reshape(-1,3).astype(float),np.frombuffer(b,'<u4',m*3,8+n*12).reshape(-1,3).astype(int)
def grow(P,F,sel,rows): # more cloth below or above an opening
    for l in loops(border(F)):
        if not sel(P[l].mean(0)):continue
        n=len(l);p=P[l];prev=np.array(l)
        for fn in rows:
            cur=np.arange(len(P),len(P)+n);P=np.r_[P,fn(p)];q=np.roll(cur,-1);z=np.roll(prev,-1);F=np.r_[F,np.stack([z,prev,cur],1),np.stack([z,cur,q],1)];prev=cur
    return P,F
def pose(k): # bone turns with his arms at his sides, k 0..1
    M=np.tile(np.eye(3),(21,1,1));t=np.zeros((21,3))
    for sg,s in((1,'L'),(-1,'R')):
        S=JT('uparm_'+s);a=nrm(JT('loarm_'+s)-S);b=nrm(np.array([.27*sg,-.96,.06]));x=np.cross(a,b);an=np.arctan2(np.linalg.norm(x),a@b)*k;x=nrm(x);K_=np.array([[0,-x[2],x[1]],[x[2],0,-x[0]],[-x[1],x[0],0]]);Q=np.eye(3)+np.sin(an)*K_+(1-np.cos(an))*K_@K_
        for n in('uparm_','loarm_','hand_'):i=BN.index(n+s);M[i]=Q;t[i]=S-Q@S
    return M,t
def bend(P,W,k,N=None):
    M,t=pose(k);A=np.einsum('vb,bij->vij',W,M);X=np.einsum('vij,vj->vi',A,P)+W@t;return X if N is None else np.c_[X,np.einsum('vij,vj->vi',A,N)]
def unbend(X,W):M,t=pose(1.);return np.linalg.solve(np.einsum('vb,bij->vij',W,M),(X-W@t)[...,None])[...,0]
def skin_points(P,N,W,F,n): # a tight cover of points over a surface
    P,N,W=P[F],N[F],W[F]
    for _ in range(n):m=lambda x:(lambda a,b,c:np.concatenate([np.stack(q,1) for q in((a,(a+b)/2,(a+c)/2),((a+b)/2,b,(b+c)/2),((a+c)/2,(b+c)/2,c),((a+b)/2,(b+c)/2,(a+c)/2))]))(x[:,0],x[:,1],x[:,2]);P,N,W=m(P),m(N),m(W)
    return P.mean(1),nrm(N.mean(1)),W.mean(1)
def hang(R0,F,W,pin,cover,secs,stiff,ease):
    ks=np.linspace(0,1,9);bp,bn,bw=cover
    open(TMP+'/h.bin','wb').write(np.array([len(R0),len(F),len(bp),len(ks)],'<u4').tobytes()+R0.astype('<f4').tobytes()+F.astype('<u4').tobytes()+pin.astype('<f4').tobytes()+b''.join(bend(R0,W,k).astype('<f4').tobytes() for k in ks)+b''.join(bend(bp,bw,k,bn).astype('<f4').tobytes() for k in ks))
    tool('hang',TMP+'/h.bin',TMP+'/x.bin',secs,stiff,ease);return np.fromfile(TMP+'/x.bin','<f4').reshape(-1,3).astype(float)
shirt=grow(*shirt,lambda c:c[1]<1.,[lambda p,k=k:p-[0,k,0] for k in(.022,.045)])
for s_ in 'LR':shirt=grow(*shirt,lambda c:c[1]>1. and c[0]*(1 if s_=='L' else -1)>.15,[lambda p,k=k:p+nrm(JT('loarm_'+s_)-JT('uparm_'+s_))*k for k in(.009,.018)])
shorts=grow(*shorts,lambda c:c[1]<.7,[lambda p,k=k:p-[0,k,0] for k in(.018,.036,.054,.070)]);shorts=grow(*shorts,lambda c:c[1]>.7,[lambda p,k=k:p+[0,k,0]-nrm((p-[0,0,p[:,2].mean()])*[1,0,1])*k*.3 for k in(.025,.05)])
bP,bF,ix=weld(body['P'],body['F'],4);bC=np.zeros(len(bP),bool);bC[ix]=cl;bW=np.zeros((len(bP),21));bW[ix]=body['W'];bP=np.where(bC[:,None],lap(bP,bF,bP,8),bP);
# under the cloth his arms and thighs are plain limbs, as thick as the bare part that shows: the old painted sleeves and shorts end in a rim that would catch the cloth
gone=np.zeros(len(bP),bool);limb=[]
for a,b,l0,k0,k1 in(('uparm_L','loarm_L',-.02,1.12,1.50),('uparm_R','loarm_R',-.02,1.12,1.50),('thigh_L','shin_L',.10,1.0,1.36),('thigh_R','shin_R',.10,1.0,1.36)):
    A=JT(a);d=JT(b)-A;L=np.linalg.norm(d);d/=L;own=bW[:,BN.index(a)]+bW[:,BN.index(b)]+bW[:,BN.index(('hand_' if 'arm' in a else 'foot_')+a[-1])];q=bP-A;l=q@d/L;sk=(~bC)&(own>.6)&(l>.6)&(l<.98);rv=q-(q@d)[:,None]*d;c=(rv[sk].max(0)+rv[sk].min(0))/2;rk=np.linalg.norm(rv[sk]-c,axis=1).mean();gone|=(own>.6)&(l>.28)
    e1=nrm(np.cross(d,[0,0,1.]));e2=np.cross(d,e1);ll,an=np.meshgrid(np.arange(l0,1.25,.006/L),np.linspace(0,2*np.pi,88)[:-1]);ll,an=ll.ravel(),an.ravel();o=np.cos(an)[:,None]*e1+np.sin(an)[:,None]*e2;u=np.clip(1-ll/.8,0,1);w=np.zeros((len(ll),21));w[:,BN.index(a)]=1;limb.append((A+d*(ll*L)[:,None]+c*(1-u)[:,None]+o*(rk*(k0+(k1-k0)*u)*(np.sqrt(np.clip(1-((.24-ll)/.27).clip(0)**2,.02,1)) if 'arm' in a else 1))[:,None],o,w));print(a,'limb radius',rk.round(3))
bN=normals(bP,bF);inset=np.where(bC&(bP[:,1]>.85)&(np.abs(bP[:,0])<.19),.009,.001);cover=skin_points(bP-bN*inset[:,None],bN,bW,bF[(bP[bF][...,1].mean(1)>.40)&~gone[bF].any(1)],2);cover=tuple(np.concatenate(x) for x in zip(cover,*limb));print('cover',len(cover[0]))
def own_(P,W,n): # elbows and knees never pull the cloth, and a sleeve belongs to its upper arm from the seam out
    W=W.copy()
    for s in 'LR':
        for a,b in((('uparm_',('loarm_','hand_'))),('thigh_',('shin_','foot_','toe_'))):
            for c in b:W[:,BN.index(a+s)]+=W[:,BN.index(c+s)];W[:,BN.index(c+s)]=0
        else: # each leg of the shorts follows its own leg only
            o='R' if s=='L' else 'L';k=ss(.775,.700,P[:,1])*(P[:,0]*np.sign(JT('thigh_'+s)[0])>0);g=W[:,BN.index('thigh_'+o)]*k;W[:,BN.index('thigh_'+o)]-=g;W[:,BN.index('thigh_'+s)]+=g
        if n=='shirt':
            S=JT('uparm_'+s);d=JT('loarm_'+s)-S;l=(P-S)@d/(d@d);k=ss(.02,.42,l)*ss(.185,.215,P[:,0]*np.sign(S[0]))*ss(1.10,1.16,P[:,1]);W=W*(1-k)[:,None];W[:,BN.index('uparm_'+s)]+=k
    return lk(W)
def taper(X): # cut for an athlete: full over the chest, closer at the waist
    X=X.copy();y=X[:,1];k=(-.055*np.exp(-((y-1.03)/.10)**2)+.022*np.exp(-((y-1.30)/.09)**2))*ss(.235,.19,np.abs(X[:,0]));X[:,0]*=1+k;z=X[:,2];c=np.interp(y,[.8,1.,1.2,1.4],[z[(y>a-.03)&(y<a+.03)&(np.abs(X[:,0])<.2)].mean() for a in(.8,1.,1.2,1.38)]);X[:,2]=c+(z-c)*(1+k*.5);return X
def calm_(X,R,F): # the open end of a sleeve is held by its hem: no deep flutes, an even edge, clear of the arm
    X=X.copy();bd=np.unique(np.concatenate([l for l in loops(border(F))]))
    for sg,s in((1,'L'),(-1,'R')):
        S=JT('uparm_'+s);e=JT('loarm_'+s)-S;L=np.linalg.norm(e);e=e/L;e1=nrm(np.cross(e,[0,0,1.]));e2=np.cross(e,e1);lr=(R-S)@e/L;m=np.where((lr>.12)&(R[:,0]*sg>.2))[0];q=X[m]-S;l=q@e/L;xy=np.stack([q@e1,q@e2],1);end=l>np.quantile(l,.7);c=(xy[end].max(0)+xy[end].min(0))/2;v=xy-c;rad=np.linalg.norm(v,axis=1);t=np.arctan2(v[:,1],v[:,0])
        rq=R[m]-S;rl=rq@e/L;rx=np.stack([rq@e1,rq@e2],1);rc=(rx[end].max(0)+rx[end].min(0))/2;rt=np.arctan2(*(rx-rc).T[::-1]) # every thread keeps its place round the arm as it was cut, so nothing folds over itself
        H=np.stack([np.ones_like(rt),np.cos(rt),np.sin(rt),np.cos(2*rt),np.sin(2*rt)],1);A=np.concatenate([H,H*rl[:,None],H*rl[:,None]**2],1);fit=lambda y:A@np.linalg.lstsq(A,y,rcond=None)[0]
        turn=np.angle(np.exp(1j*(t-rt)));to=c+np.stack([np.cos(rt+fit(turn)),np.sin(rt+fit(turn))],1)*fit(rad)[:,None];k=.92*ss(.20,.46,rl);nl=l+(fit(l)-l)*k;nx=xy+(to-xy)*k[:,None]
        X[m]=S+(nl*L)[:,None]*e+nx@np.stack([e1,e2])
    return X
def calm_legs(X,R): # where the legs of the shorts rubbed together the cloth is bunched: laid smooth again on the inside of each thigh
    X=X.copy()
    for sg,s in((1,'L'),(-1,'R')):
        m=np.where((R[:,1]<.735)&(R[:,0]*sg>0))[0];rx=R[m][:,[0,2]];rc=(rx.max(0)+rx.min(0))/2;rt=np.arctan2(*(rx-rc).T[::-1]);y=(R[m][:,1]-.63)/.1;xx=X[m][:,[0,2]];c=np.median(xx,0);v=xx-c;t=np.arctan2(v[:,1],v[:,0]);rad=np.linalg.norm(v,axis=1)
        H=np.stack([np.ones_like(rt)]+[f(h*rt) for h in(1,2,3) for f in(np.cos,np.sin)],1);A=np.concatenate([H,H*y[:,None],H*y[:,None]**2],1);fit=lambda q:A@np.linalg.lstsq(A,q,rcond=None)[0];tt=rt+fit(np.angle(np.exp(1j*(t-rt))));to=np.c_[c+np.stack([np.cos(tt),np.sin(tt)],1)*(fit(rad)+.008)[:,None],fit(X[m][:,1])]
        k=.95*ss(.728,.665,R[m][:,1])*ss(.115,.060,np.abs(R[m][:,0]));X[m]+=(to[:,[0,2,1]]-X[m])*k[:,None]
    return X
HI={};RS={};WT={};SIM={}
for n,(P,F),h,sec,st in(('shorts',shorts,.0075,2.5,2e-5),('shirt',shirt,.0068,3.,2e-6)):
    P,F=even(P,F,h);W=lk(np.concatenate([cloth_w(P[i:i+3000]) for i in range(0,len(P),3000)]));W=lk(lap(P,F,W,24));W=own_(P,W,n);pin=np.zeros(len(P))
    if n=='shorts':pin[P[:,1]>P[:,1].max()-.055]=.6
    else:pin[[i for l in loops(border(F)) if P[l].mean(0)[1]>1.38 and abs(P[l].mean(0)[0])<.05 for i in l if P[i,2]<neck[2]+.035]]=.25
    X=hang(P,F,W,pin,cover,sec,st,.975 if n=='shirt' else 1.);SIM[n]=(X,F)
    if n=='shorts':m=F[X[F][...,1].min(1)>.60];cover=tuple(np.r_[a,b] for a,b in zip(cover,skin_points(X,normals(X,F),W,m,1)))
    X=unbend(X,W);X=taper(X) if n=='shirt' else X;X=calm_(X,P,F) if n=='shirt' else calm_legs(X,P);HI[n]=(X,F);RS[n]=P;WT[n]=W
LO={};IDX={}
for n,c in(('shirt',4600),('shorts',1500)):u,F=simplify(*HI[n],c);LO[n]=(HI[n][0][u],F);IDX[n]=u;print(n,len(F),'tris, openings',[len(l) for l in loops(border(F))])
def band(part,loop,P,N,rows,region,loose,ao): # collar, cuff, hem: rings swept from an opening
    p=P[loop];n=len(p);R=[p]+[r(p) for r in rows];V=np.concatenate(R);F=[]
    for r in range(len(R)-1):
        for i in range(n):a,b=r*n+i,r*n+(i+1)%n;F+=[(b,a,a+n),(b,a+n,b+n)]
    F=np.array(F);s=np.r_[0,np.cumsum(np.linalg.norm(np.roll(p,-1,0)-p,axis=1))][:-1];U2=np.stack([np.tile(s,len(R)),np.repeat(np.arange(len(R)),n)/(len(R)-1)],1)
    kit.append(dict(P=V,N=normals(V,F),UV=np.tile([[.985,.725]],(len(V),1)),U2=U2,R=np.full(len(V),region),F=F,W=cloth_w(np.tile(p,(len(R),1))),A=np.repeat(ao,n),L=np.repeat(loose,n)))
S_=lambda s:JT('uparm_'+s);E_=lambda s:nrm(JT('loarm_'+s)-JT('uparm_'+s))
hiN={k:normals(*v) for k,v in HI.items()}
for part,(P,F) in LO.items():
    L=loops(border(F))
    for l in L: # an opening is sewn to a smooth line
        c=P[l].mean(0)
        if not(part=='shirt' and c[1]>1.38 and abs(c[0])<.05):continue
        r0=np.linalg.norm(P[l]-c,axis=1).mean()
        for _ in range(2):P[l]=P[l]*.4+.3*(np.roll(P[l],1,0)+np.roll(P[l],-1,0))
        P[l]=c+(P[l]-c)*r0/np.linalg.norm(P[l]-c,axis=1).mean()
    W=WT[part][IDX[part]];N=hiN[part][IDX[part]]
    for l in L:
        c=P[l].mean(0);l=list(l)
        if part=='shirt' and c[1]>1.38 and abs(c[0])<.05:
            ctr=np.array([0,0,neck[2]]);o=lambda up,inn,p:p+np.array([0,1.,0])*up-nrm((p-ctr)*[1,0,1])*inn
            band(part,l,P,N,[lambda p:o(.006,.0005,p),lambda p:o(.014,.004,p),lambda p:o(.0165,.0065,p),lambda p:o(.013,.0085,p),lambda p:o(-.014,.004,p)],.8,[.1,.05,0,0,0,0],[.9,1,1,.8,.5,.2])
    hem=np.clip((1.25-P[:,1])/.4,0,1);lo=(.15+.75*hem) if part=='shirt' else .35+.5*np.clip((.82-P[:,1])/.25,0,1)
    if part=='shirt':
        for sg,s in((1,'L'),(-1,'R')):m=((P-S_(s))@E_(s)>.03)&(P[:,0]*sg>.2);lo=np.where(m,.55,lo)
    # shade: how open the sky is, from the folds of the garment itself
    hp,hf=HI[part];A=np.ones(len(hp));x=hp
    for it,g in((6,60),(24,26),(70,11)):x=lap(hp,hf,x,it);A*=np.clip(1-((x-hp)*hiN[part]).sum(1)*g,.62,1.1)
    if part=='shirt' or 1:AOH=globals().setdefault('AOH',{});AOH[part]=np.clip(A,.3,1.1)
    A=np.clip(A[IDX[part]]*0+1,0,1)
    for s in 'LR':pit=JT('uparm_'+s)+[-.035*np.sign(JT('uparm_'+s)[0]),-.10,0];A*=1-.4*np.exp(-(np.linalg.norm(P-pit,axis=1)/.055)**2)
    if part=='shorts':A*=1-.35*np.exp(-(np.linalg.norm((P-[0,.74,0])*[1,1,.6],axis=1)/.07)**2);A*=1-.35*ss(wst-.05,wst,P[:,1])
    q=pack(P,F,N,*chart(RS[part][IDX[part]],F,part),[W,A,lo]);q['W'],q['A'],q['L']=q.pop('X');kit.append(q)
o=0;K={k:[] for k in('P','N','UV','U2','R','W','A','L','F')}
for q in kit:
    for k in K:K[k].append(q[k]+(o if k=='F' else 0))
    o+=len(q['P'])
K={k:np.concatenate(v) for k,v in K.items()};print('kit',len(K['P']),'verts',len(K['F']),'tris')
# ---- folds picture: the full garment's shape seen from the light one, in the light one's own frame
R=1024
def paint(uv,F,X,img,done):
    for t in range(len(F)):
        a=uv[t]*R-.5;x0,y0=np.floor(a.min(0)).astype(int);x1,y1=np.ceil(a.max(0)).astype(int);x0,y0=max(x0,0),max(y0,0);x1,y1=min(x1,R-1),min(y1,R-1)
        D=(a[1,0]-a[0,0])*(a[2,1]-a[0,1])-(a[2,0]-a[0,0])*(a[1,1]-a[0,1])
        if abs(D)<1e-9 or x1<x0 or y1<y0:continue
        yy,xx=np.mgrid[y0:y1+1,x0:x1+1];u=((a[1,0]-xx)*(a[2,1]-yy)-(a[2,0]-xx)*(a[1,1]-yy))/D;v=((a[2,0]-xx)*(a[0,1]-yy)-(a[0,0]-xx)*(a[2,1]-yy))/D;w=1-u-v;m=(u>-.02)&(v>-.02)&(w>-.02);x=X[F[t]] if X.ndim==2 else X[t]
        img[y0:y1+1,x0:x1+1][m]=(u[...,None]*x[0]+v[...,None]*x[1]+w[...,None]*x[2])[m];done[y0:y1+1,x0:x1+1][m]=1
HA=np.zeros((R,R,1));HN=np.zeros((R,R,3));LNt=np.zeros((R,R,3));LT=np.zeros((R,R,3));dh=np.zeros((R,R));dl=np.zeros((R,R))
for part in HI:
    P,F=HI[part];uv,_,_=chart(RS[part],F,part);paint(uv,F,hiN[part],HN,dh);paint(uv,F,AOH[part][:,None],HA,dh)
    P,F=LO[part];N=normals(P,F);N=hiN[part][IDX[part]];uv,_,_=chart(RS[part][IDX[part]],F,part);e1,e2=P[F[:,1]]-P[F[:,0]],P[F[:,2]]-P[F[:,0]];a,b=uv[:,1]-uv[:,0],uv[:,2]-uv[:,0];T=nrm((e1*b[:,1:]-e2*a[:,1:])*np.sign(a[:,:1]*b[:,1:]-b[:,:1]*a[:,1:]));Tv=np.zeros_like(P)
    for k in range(3):np.add.at(Tv,F[:,k],T)
    paint(uv,F,N,LNt,dl);paint(uv,F,Tv,LT,dl*0)
n=nrm(LNt);tt=nrm(LT-n*(LT*n).sum(-1,keepdims=True));bb=np.cross(n,tt);h=nrm(HN);g=np.stack([(h*tt).sum(-1),(h*bb).sum(-1),(h*n).sum(-1)],-1);ok=(dh>0)&(dl>0)&(g[...,2]>.3);g[~ok]=[0,0,1]
g=nrm(g);g=np.clip(g*.5+.5,0,1);g[...,2]=np.where(dh>0,np.clip(HA[...,0]/1.1,0,1),1/1.1);Image.fromarray((g*255).astype('u1')).save(OUT+'kit_nor.png')
# ---- skin carried on under the cloth
def extend(m,E,rows): # E: boundary edges; rows: (fn(p)->p, weight fn, shade)
    vs=sorted({a for e in E for a in e});ix={a:i for i,a in enumerate(vs)};n=len(vs);v=np.array(vs);b0=len(m['P']);prev=v;F=[]
    for r,(fn,wf,sh) in enumerate(rows):
        cur=np.arange(len(m['P']),len(m['P'])+n);m['P']=np.r_[m['P'],fn(m['P'][v])];m['N']=np.r_[m['N'],m['N'][v]];m['UV']=np.r_[m['UV'],m['UV'][v]];c=m['C'][v].copy();c[:,0]*=sh;c[:,1]=0;c[:,3]=0;m['C']=np.r_[m['C'],c];m['W']=np.r_[m['W'],wf(m['W'][v])]
        for k in('T','TN'):m[k]=[np.r_[x,x[v]*(1-(r+1)/len(rows))*.6] for x in m[k]]
        for a,b in E:i,k=ix[a],ix[b];F+=[(b if r==0 else prev[k],a if r==0 else prev[i],cur[i]),(b if r==0 else prev[k],cur[i],cur[k])]
        prev=cur
    m['F']=np.r_[m['F'],np.array(F)]
def edges(m,sel): # boundary by place, not by picture seam
    _,_,ix=weld(m['P'],m['F'],4);f=ix[m['F']];E=np.concatenate([f[:,[0,1]],f[:,[1,2]],f[:,[2,0]]]);D=np.concatenate([m['F'][:,[0,1]],m['F'][:,[1,2]],m['F'][:,[2,0]]]);s=set(map(tuple,E));return [tuple(d) for e,d in zip(map(tuple,E),D) if e[0]!=e[1] and (e[1],e[0]) not in s and sel(m['P'][d[0]]) and sel(m['P'][d[1]])]
def drop(m,keep):
    m['F']=m['F'][keep];u=np.unique(m['F']);k=np.full(len(m['P']),-1);k[u]=np.arange(len(u));m['F']=k[m['F']]
    for a in('P','N','UV','C','W'):m[a]=m[a][u]
    m['T']=[x[u] for x in m['T']];m['TN']=[x[u] for x in m['TN']]
drop(body,~cl[body['F']].any(1));one=lambda n:(lambda W:np.eye(21)[np.full(len(W),BN.index(n))])
for sg,s in((1,'L'),(-1,'R')):
    e=E_(s);E=edges(body,lambda p:p[1]>1.0 and p[0]*sg>.2 and (p-S_(s))@e<.6*np.linalg.norm(JT('loarm_'+s)-S_(s))+.12);print('arm edge',s,len(E))
    extend(body,E,[(lambda p,e=e:p-e*.035,one('uparm_'+s),.6),(lambda p,e=e:p-e*.12,one('uparm_'+s),.3)])
    E=edges(body,lambda p:p[1]>.5 and p[1]<.9 and p[0]*sg>0 and abs(p[0])<.25);print('leg edge',s,len(E));ax=JT('thigh_'+s)-JT('shin_'+s);ax=ax/ax[1];mid=body['P'][[a for a,b in E]].mean(0)
    extend(body,E,[(lambda p,ax=ax,c=mid:c+(p-c)*[.86,1,.80]+ax*.035-[0,0,.004],one('thigh_'+s),.7),(lambda p,ax=ax,c=mid:c+(p-c)*[.62,1,.55]+ax*.09-[0,0,.012],one('thigh_'+s),.45)])
heads={}
COL=np.concatenate([HI['shirt'][0][l] for l in loops(border(HI['shirt'][1])) if HI['shirt'][0][l].mean(0)[1]>1.38 and abs(HI['shirt'][0][l].mean(0)[0])<.05])
CA=COL.mean(0);cth=lambda p:np.arctan2(p[:,0]-CA[0],p[:,2]-CA[2]);o_=np.argsort(cth(COL));CT,CY=cth(COL)[o_],COL[o_][:,1]
above=lambda p:p[:,1]-np.interp(cth(p),np.r_[CT-2*np.pi,CT,CT+2*np.pi],np.tile(CY,3)) # height over the collar on that side of the neck
def bare_off(h): # chest skin that no collar could ever show is taken away
    P=h['P'];up=above(P);d,i=near(P,HI['shirt'][0],1);under=(up<-.003)&(d[:,0]<.05);h['C'][under,3]=np.minimum(h['C'][under,3],.5);drop(h,~(under&(up<-.030))[h['F']].all(1))
def tuck(h,n0): # the photograph's own neck runs on down, mirrored; and it is held just inside the shirt, moving with it
    o=np.arange(n0);up=above(h['P'][o]);z=ss(.006,-.008,up);zw=ss(.040,-.004,up)*ss(-.05,.0,h['P'][o][:,2]) # some heads were scanned with more chest
    d,i=near(h['P'][o],HI['shirt'][0],1);d,i=d[:,0],i[:,0];N=hiN['shirt'][i];s_=((h['P'][o]-HI['shirt'][0][i])*N).sum(1);z=z*(d<.05);zw=np.maximum(z,zw*(d<.07));h['P'][o]+=N*(np.minimum(0,-.014-s_)*z)[:,None];h['W'][o]=h['W'][o]*(1-zw)[:,None]+WT['shirt'][i]*zw[:,None];h['C'][o,3]=np.where(up<.002,.5,h['C'][o,3])
    n=(len(h['P'])-n0)//3;q=h['P'][n0:];base=h['UV'][n0:n0+n].copy()
    for r_,dv in enumerate((.040,.075,.115)):h['UV'][n0+r_*n:n0+(r_+1)*n,1]=base[:,1]-dv
    d,i=near(q,HI['shirt'][0],1);i=i[:,0];N=hiN['shirt'][i];s_=((q-HI['shirt'][0][i])*N).sum(1);row=np.repeat(np.arange(3),n);w=np.array([.0,.75,1.])[row]*(q[:,1]<1.52);h['P'][n0:]=q+N*(np.minimum(0,-.010-s_)*w)[:,None];h['W'][n0:]=h['W'][n0:]*(1-w)[:,None]+WT['shirt'][i]*w[:,None];h['C'][n0:,0]=np.array([1.,.9,.7])[row]*h['C'][n0:,0]/np.array([.8,.55,.3])[row];h['C'][n0:,3]=1-np.array([.25,.6,1.])[row]
for m in j['meshes']:
    if m['name'].startswith('Head'):
        h=mesh(m['name']);E=edges(h,lambda p:p[1]<1.60 and abs(p[0])<.10 and abs(p[2])<.10);c=h['P'][[a for a,b in E]].mean(0) if E else 0;n0=len(h['P']);mix=lambda f:(lambda W:W*(1-f)+one('chest')(W)*f)
        extend(h,E,[(lambda p,c=c:p+(p-c)*[.10,0,.08]-[0,.022,0]+[0,0,.003],mix(.35),.8),(lambda p,c=c:p+(p-c)*[.34,0,.25]-[0,.050,0]+[0,0,.008],mix(.75),.55),(lambda p,c=c:p+(p-c)*[.75,0,.45]-[0,.095,0]+[0,0,.012],mix(1.),.3)]);tuck(h,n0);bare_off(h);heads[m['name']]=h;print(m['name'],'neck edge',len(E),end='; ')
print()
# ---- write
BINS=[B[v.get('byteOffset',0):v.get('byteOffset',0)+v['byteLength']] for v in j['bufferViews']];views=[dict(v) for v in j['bufferViews']]
def add(x,ct,ty,mm=False,tg=34962):
    b=x.tobytes();BINS.append(b);views.append(dict(buffer=0,byteLength=len(b),target=tg));a=dict(bufferView=len(views)-1,componentType=ct,count=len(x),type=ty)
    if mm:a['min'],a['max']=[float(v) for v in x.min(0)],[float(v) for v in x.max(0)]
    j['accessors'].append(a);return len(j['accessors'])-1
def top4(W):
    J=np.argsort(-W,1)[:,:4];w=np.take_along_axis(W,J,1);w/=w.sum(1,keepdims=True);J=np.where(w>0,J,0);return J.astype('u1'),w.astype('<f4')
def attrs(m):
    J,w=top4(m['W']);a=dict(POSITION=add(m['P'].astype('<f4'),5126,'VEC3',True),NORMAL=add(nrm(m['N']).astype('<f4'),5126,'VEC3'),TEXCOORD_0=add(m['UV'].astype('<f4'),5126,'VEC2'),JOINTS_0=add(J,5121,'VEC4'),WEIGHTS_0=add(w,5126,'VEC4'),COLOR_0=add(m['C'].astype('<f4'),5126,'VEC4'))
    if 'U2' in m:a['TEXCOORD_1']=add(m['U2'].astype('<f4'),5126,'VEC2')
    return a
def put(p,m):
    p['attributes']=attrs(m);p['indices']=add(m['F'].astype('<u2').ravel(),5123,'SCALAR',tg=34963)
    if m.get('T'):p['targets']=[dict(POSITION=add(x.astype('<f4'),5126,'VEC3',True),**({'NORMAL':add(m['TN'][i].astype('<f4'),5126,'VEC3')} if m['TN'] else {})) for i,x in enumerate(m['T'])]
# ---- the keeper: long sleeves that carry on from the short ones, and where his gloves begin and which side is the palm
LS=dict(P=[],F=[],UV=[],U2=[],W=[],A=[],L=[],R=[]);off=0
for sg,s in((1,'L'),(-1,'R')):
    S,E,Hd=JT('uparm_'+s),JT('loarm_'+s),JT('hand_'+s);X=HI['shirt'][0];M=RS['shirt'];u=E-S;Lu=np.linalg.norm(u);u=u/Lu;f=Hd-E;Lf=np.linalg.norm(f);f=f/Lf;m=(X[:,0]*sg>.2);l=(X-S)@u/Lu
    ba=body['W'][:,[BN.index(x+s) for x in('uparm_','loarm_','hand_')]].sum(1)>.8;bp=body['P'][ba];NA=48;NR=46;th=np.linspace(-np.pi,np.pi,NA+1)
    def fit(p,c,ax,h=.018): # an even oval round the points near this height
        e1=nrm(np.cross(ax,[0,0,1.]))*sg;e2=np.cross(ax,e1);q=p-c;k=np.abs(q@ax)<h
        if k.sum()<8:k=np.argsort(np.abs(q@ax))[:14]
        xy=np.stack([q[k]@e1,q[k]@e2],1);o=(xy.max(0)+xy.min(0))/2;v=xy-o;t=np.arctan2(v[:,0],v[:,1]);H_=np.stack([np.ones_like(t),np.cos(2*t),np.sin(2*t)],1);return o,np.linalg.lstsq(H_,np.linalg.norm(v,axis=1),rcond=1e-3)[0]
    l0=.66;path=np.linspace(0,1,NR);tot=(1-l0)*Lu+Lf-.022;lm=.735;sl=fit(X[m],S+u*lm*Lu,u,.012)
    for r_,t in enumerate(path):
        g=t*tot;up=g<(1-l0)*Lu;c=S+u*(l0*Lu+g) if up else E+f*(g-(1-l0)*Lu);b=ss((1-l0)*Lu-.05,(1-l0)*Lu+.05,g);ax=nrm(u*(1-b)+f*b);e1=nrm(np.cross(ax,[0,0,1.]))*sg;e2=np.cross(ax,e1);lu=(c-S)@u/Lu
        fo,fc=fit(bp,c,ax);k=ss(.76,1.45,l0+g/Lu);fc=fc+np.array([.0125-.0100*ss(.55,1,t),0,0]);so=fit(X[m],c,ax,.012) if lu<lm-.01 else sl;o=so[0]*(1-k)+fo*k;co=(so[1]+[.0004,0,0])*(1-k)+fc*k;rad=co[0]+co[1]*np.cos(2*th)+co[2]*np.sin(2*th)
        el=np.exp(-((g-(1-l0)*Lu)/.055)**2);wr=ss(.72,.97,t);rad=rad+(.0010*el+.0009*wr*(1-ss(.95,1,t))+.0008*ss(.2,.4,t))*np.sin(g*140+1.1*np.sin(th+sg)+.6*np.sin(2*th+1.+sg))
        ring=c+(o[0]+rad*np.sin(th))[:,None]*e1+(o[1]+rad*np.cos(th))[:,None]*e2;W_=np.zeros((NA+1,21));W_[:,BN.index('uparm_'+s)]=1-b;W_[:,BN.index('loarm_'+s)]=b;W_[:,BN.index('hand_'+s)]=0;LS['P'].append(ring);LS['W'].append(W_);LS['U2'].append(np.stack([th,np.full(NA+1,.30+.43*t)],1));LS['A'].append(np.full(NA+1,1-.12*el));LS['L'].append(np.full(NA+1,.12))
    ix=off+np.arange(NR*(NA+1)).reshape(NR,NA+1);a,b_,c_,d_=ix[:-1,:-1].ravel(),ix[:-1,1:].ravel(),ix[1:,:-1].ravel(),ix[1:,1:].ravel();Fq=np.r_[np.stack([a,b_,c_],1),np.stack([b_,d_,c_],1)];P_=np.concatenate(LS['P']);t0=Fq[len(Fq)//4];cx=(S+E)/2
    n_=np.cross(P_[Fq[:,1]]-P_[Fq[:,0]],P_[Fq[:,2]]-P_[Fq[:,0]]);ce=P_[Fq].mean(1);ax_=S+np.clip((ce-S)@u,0,Lu)[:,None]*u;out=((ce-ax_)*n_).sum(1)[:NA].mean()
    LS['F'].append(Fq if out>0 else Fq[:,::-1]);off+=NR*(NA+1)
    d=(body['P']-Hd)@f;arm_=body['W'][:,[BN.index(x+s) for x in('loarm_','hand_')]].sum(1)>.5;body['C'][:,2]=np.where(arm_,np.clip((d+.10)/.30,.02,1),body['C'][:,2]*(np.abs(body['P'][:,0])<.2) if sg==1 else body['C'][:,2]);pd=np.array([-sg,-.25,0.]);pd=nrm(pd-(pd@f)*f);body['C'][arm_,1]=np.clip(.5+.5*(body['N'][arm_]@pd),0,1)
for s in 'LR':u_=(body['W'][:,BN.index('uparm_'+s)]>.5)&(np.abs(body['P'][:,0])>.2);body['C'][u_,2]=.02
low=~((body['C'][:,2]>0)&(np.abs(body['P'][:,0])>.2)&(body['P'][:,1]>.8));body['C'][low,2]=0
LS={k:np.concatenate(v) for k,v in LS.items() if len(v)};nl=len(LS['P']);N_=normals(LS['P'],LS['F'])
for q in range(0,nl,49):N_[q]=N_[q+48]=nrm(N_[q]+N_[q+48]) # no seam
LS=dict(P=LS['P'],N=N_,UV=np.tile([[.985,.725]],(nl,1)),U2=LS['U2'],W=LS['W'],F=LS['F'],C=np.stack([LS['A'],LS['L'],np.full(nl,.4),np.ones(nl)],1));print('long sleeves',nl,len(LS['F']))
put(prim('Body'),body)
for n,h in heads.items():put(prim(n),h)
al=np.zeros(len(K['A']))
for s_,g_ in(('L',1),('R',-1)):S,E=JT('uparm_'+s_),JT('loarm_'+s_);m_=K['P'][:,0]*g_>.12;al[m_]=np.clip((K['P'][m_]-S)@(E-S)/((E-S)@(E-S))/2,0,1)
K['C']=np.stack([K['A'],K['L'],K['R'],al],1);bi=[i for i,m in enumerate(j['meshes']) if m['name']=='Body'][0];p=json.loads(json.dumps(prim('Body')));p.pop('targets',None);bn=[i for i,n in enumerate(j['nodes']) if n.get('mesh')==bi][0]
for nm,ob in(('Kit',K),('Long',LS)):
    p=json.loads(json.dumps(p));put(p,ob);j['meshes'].append(dict(name=nm,primitives=[p]));j['nodes'].append(dict(name=nm,mesh=len(j['meshes'])-1,skin=j['nodes'][bn]['skin']))
    if bn in par:j['nodes'][par[bn]]['children'].append(len(j['nodes'])-1)
    else:j['scenes'][0]['nodes'].append(len(j['nodes'])-1)
used={a for m in j['meshes'] for p in m['primitives'] for a in [*p['attributes'].values(),p['indices'],*[v for t in p.get('targets',[]) for v in t.values()]]}|{s['inverseBindMatrices'] for s in j['skins']}|{a for n in j.get('animations',[]) for s in n['samplers'] for a in(s['input'],s['output'])};ua=sorted(used);am={a:i for i,a in enumerate(ua)};uv_=sorted({j['accessors'][a]['bufferView'] for a in ua}|{i['bufferView'] for i in j.get('images',[]) if 'bufferView' in i});vm={v:i for i,v in enumerate(uv_)}
j['accessors']=[dict(j['accessors'][a],bufferView=vm[j['accessors'][a]['bufferView']]) for a in ua]
for m in j['meshes']:
    for p in m['primitives']:
        p['attributes']={k:am[v] for k,v in p['attributes'].items()};p['indices']=am[p['indices']]
        if 'targets' in p:p['targets']=[{k:am[v] for k,v in t.items()} for t in p['targets']]
for s in j['skins']:s['inverseBindMatrices']=am[s['inverseBindMatrices']]
for n in j.get('animations',[]):
    for s in n['samplers']:s['input'],s['output']=am[s['input']],am[s['output']]
for i in j.get('images',[]):
    if 'bufferView' in i:i['bufferView']=vm[i['bufferView']]
D=b'';VV=[]
for v in uv_:
    D+=b'\0'*(-len(D)%4);w=dict(views[v],byteOffset=len(D));VV.append(w);D+=BINS[v]
D+=b'\0'*(-len(D)%4);j['bufferViews']=VV;j['buffers']=[dict(byteLength=len(D))];s=json.dumps(j,separators=(',',':')).encode();s+=b' '*(-len(s)%4);open(OUT+'athlete.glb','wb').write(struct.pack('<III',0x46546C67,2,28+len(s)+len(D))+struct.pack('<II',len(s),0x4E4F534A)+s+struct.pack('<II',len(D),0x4E4942)+D);print('athlete.glb',len(D)//1024,'KB')
from raster import rast
for n,(P,F) in SIM.items():pass
X0,F0=SIM['shirt'];X1,F1=SIM['shorts'];P=np.r_[X0,X1];F=np.r_[F0,F1+len(X0)];N=np.r_[normals(X0,F0),normals(X1,F1)];col=np.r_[np.tile([[.5,.7,1.]],(len(X0),1)),np.ones((len(X1),3))];W=Image.new('RGB',(2700,900))
for i,v in enumerate([0,.8,np.pi]):W.paste(rast(P,F,N,v,900,840,np.array([0,1.02,0]),col),(i*900,0))
W.save(TMP+'/hang.png')
W=Image.new('RGB',(2400,1200));vy=.95
hh=heads['Head3'];P=np.r_[K['P'],body['P'],hh['P']];F=np.r_[K['F'],body['F']+len(K['P']),hh['F']+len(K['P'])+len(body['P'])];N=np.r_[K['N'],body['N'],hh['N']];col=np.r_[np.where((K['R']>.7)[:,None],[[1,.8,.3]],np.where((K['R']>.55)[:,None],[[.9,.9,.9]],[[.5,.7,1.]])),np.tile([[1,.65,.5]],(len(body['P'])+len(hh['P']),1))]
for i,v in enumerate([0,.8,np.pi,-1.57]):W.paste(rast(P,F,N,v,600,560,np.array([0,1.02,0]),col),(i*600,0));W.paste(rast(P,F,N,v,600,1500,np.array([0,1.50,0]),col),(i*600,600))
W.save(TMP+'/fit.png')
