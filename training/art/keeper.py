# The goalkeeper's kit, made out of the footballer's (rocket.py): long sleeves that grow out of the short ones, and gloves over his own hands.
# Adds Keeper_0..2 to men.glb; can be run again. python keeper.py <men.glb>
import json,struct,sys,numpy as np
F=sys.argv[1];b=open(F,'rb').read();n=struct.unpack('<I',b[12:16])[0];j=json.loads(b[20:20+n]);B=bytearray(b[28+n:])
if 'keeper' in j.get('extras',{}): # as it was before
    a,v,m,k,z=j['extras']['keeper'];gone=set(range(k,len(j['nodes'])));del j['accessors'][a:],j['bufferViews'][v:],j['meshes'][m:],j['nodes'][k:],B[z:]
    for q in j['nodes']+j['scenes']:
        for w in('children','nodes'):
            if w in q:q[w]=[i for i in q[w] if i not in gone]
j.setdefault('extras',{})['keeper']=[len(j['accessors']),len(j['bufferViews']),len(j['meshes']),len(j['nodes']),len(B)]
TY={5126:'f4',5123:'u2',5125:'u4',5121:'u1'};CN=dict(SCALAR=1,VEC2=2,VEC3=3,VEC4=4,MAT4=16)
def get(i):
    a=j['accessors'][i];v=j['bufferViews'][a['bufferView']];c=CN[a['type']];return np.frombuffer(bytes(B),TY[a['componentType']],a['count']*c,v.get('byteOffset',0)+a.get('byteOffset',0)).reshape(-1,c).copy()
SK=j['skins'][0];NAME=[j['nodes'][i]['name'] for i in SK['joints']];IB=get(SK['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1);AT={k:np.linalg.inv(m)[:3,3] for k,m in zip(NAME,IB)}
node={q['name']:i for i,q in enumerate(j['nodes'])};st=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1));unit=lambda v:v/np.maximum(np.linalg.norm(v,axis=-1,keepdims=True),1e-9)
def load(name):
    p=j['meshes'][j['nodes'][node[name]]['mesh']]['primitives'][0];a=p['attributes'];W=np.zeros((len(get(a['POSITION'])),len(NAME)));w,J=get(a['WEIGHTS_0']).astype(float),get(a['JOINTS_0'])
    if w.max()>1.5:w/=w.max()
    for k in range(4):np.add.at(W,(np.arange(len(W)),J[:,k]),w[:,k])
    c=get(a['COLOR_0']).astype(float);c=c/{255:255,65535:65535}.get(np.iinfo(get(a['COLOR_0']).dtype).max if get(a['COLOR_0']).dtype.kind=='u' else 0,1)
    if c.shape[1]==3:c=np.c_[c,np.ones(len(c))]
    return dict(P=get(a['POSITION']).astype(float),N=get(a['NORMAL']).astype(float),U=get(a['TEXCOORD_0']).astype(float),V=get(a['TEXCOORD_1']).astype(float),C=c,W=W,T=get(p['indices']).reshape(-1,3).astype(int))
def pick(m,keep):
    T=m['T'][keep];u,i=np.unique(T,return_inverse=True);return {**{k:m[k][u] for k in 'PNUVCW'},'T':i.reshape(-1,3)}
def join(*ms):
    o=0;T=[]
    for m in ms:T.append(m['T']+o);o+=len(m['P'])
    return {**{k:np.concatenate([m[k] for m in ms]) for k in 'PNUVCW'},'T':np.concatenate(T)}
def weld(P):return np.unique(np.round(P,5),axis=0,return_inverse=True)[1].ravel()
def normals(P,T,w=None):
    w=weld(P) if w is None else w;f=np.cross(P[T[:,1]]-P[T[:,0]],P[T[:,2]]-P[T[:,0]]);N=np.zeros((w.max()+1,3))
    for k in range(3):np.add.at(N,w[T[:,k]],f)
    return unit(N[w])
full=load('Body_0')
def arm_axis(s): # shoulder, elbow, wrist, with the corner at the elbow rounded; t in metres from the shoulder
    a,e,h=(AT[f'Bip01 {s} {q}'] for q in('UpperArm','Forearm','Hand'));t=np.linspace(0,1,60)[:,None];m=.05;u,v=unit(e-a),unit(h-e);c=np.concatenate([np.linspace(a,e-u*m,20),(1-t)**2*(e-u*m)+2*t*(1-t)*e+t*t*(e+v*m),np.linspace(e+v*m,h+v*.12,30)]);d=np.r_[0,np.cumsum(np.linalg.norm(np.diff(c,axis=0),axis=1))];elbow=np.linalg.norm(e-a)-.01
    X=lambda x:np.stack([np.interp(x,d,c[:,k]) for k in range(3)],-1);wrist=d[np.argmin(np.linalg.norm(c-h,axis=1))];return X,wrist,elbow,d,c
def cast(o,d,m): # how far out his skin is
    a,b_,c=(m['P'][m['T'][:,k]] for k in range(3));e1,e2=b_-a,c-a;out=np.zeros(len(o))
    for i in range(len(o)):
        h=np.cross(d[i],e2);q=(e1*h).sum(1);ok=np.abs(q)>1e-12;f=1/np.where(ok,q,1);s=o[i]-a;u=f*(s*h).sum(1);r=np.cross(s,e1);v=f*(r@d[i]);t=f*(e2*r).sum(1);t=t[ok&(u>=-1e-6)&(v>=-1e-6)&(u+v<=1+1e-6)&(t>.004)&(t<.13)];out[i]=t.min() if len(t) else np.nan
    return out
def far(o,d,m): # the outermost layer of cloth there
    a,b_,c=(m['P'][m['T'][:,k]] for k in range(3));e1,e2=b_-a,c-a;r_=np.full(len(o),np.nan)
    for i in range(len(o)):
        h=np.cross(d[i],e2);q=(e1*h).sum(1);ok=np.abs(q)>1e-12;f=1/np.where(ok,q,1);s=o[i]-a;u=f*(s*h).sum(1);r=np.cross(s,e1);v=f*(r@d[i]);t=f*(e2*r).sum(1);t=t[ok&(u>=-1e-6)&(v>=-1e-6)&(u+v<=1+1e-6)&(t>.01)&(t<.14)];r_[i]=t.max() if len(t) else np.nan
    return r_
def near(m,Q,sm=.018): # carried by the bones that carry his skin there
    d=((m['P'][None]-Q[:,None])**2).sum(-1);k=np.exp(-(d-d.min(1,keepdims=True))/(2*sm*sm));k/=k.sum(1,keepdims=True);return k@m['W']
def tube(R,U,V,C,skin):
    K,M=R.shape[:2];P=R.reshape(-1,3);T=[]
    for k in range(K-1):
        for i in range(M-1):a=k*M+i;T+=[[a,a+1,a+M],[a+1,a+M+1,a+M]]
    return dict(P=P,N=None,U=U.reshape(-1,2),V=V.reshape(-1,2),C=np.tile(C,(len(P),1)).astype(float) if np.ndim(C)==1 else C.reshape(-1,4),W=near(skin,P),T=np.array(T))
def out(t,X): # turned the right way round
    c=X(t['s'].ravel());f=t['T'];q=np.cross(t['P'][f[:,1]]-t['P'][f[:,0]],t['P'][f[:,2]]-t['P'][f[:,0]])
    if ((t['P'][f[:,0]]-c[f[:,0]])*q).sum(1).mean()<0:t['T']=f[:,::-1]
    t['N']=normals(t['P'],t['T']);t.pop('s');return t
def shrink(m,ratio): # fewer triangles for a distance: near points fall together, on a grid that grows until there are few enough
    if ratio>=1:return m
    lo,hi=.001,.03
    for _ in range(18):
        g=(lo+hi)/2;c=np.unique(np.floor(m['P']/g).astype(int),axis=0,return_inverse=True)[1].ravel();T=c[m['T']];good=(T[:,0]!=T[:,1])&(T[:,1]!=T[:,2])&(T[:,0]!=T[:,2])
        if good.sum()>ratio*len(T):lo=g
        else:hi=g
    n=c.max()+1;w=np.bincount(c,minlength=n)[:,None];r={k:np.stack([np.bincount(c,m[k][:,q],n) for q in range(m[k].shape[1])],1)/w for k in 'PNUVCW'};T=T[good];_,u=np.unique(np.sort(T,1),axis=0,return_index=True);r['T']=T[u];r['N']=normals(r['P'],r['T']);return r
def dress(l):
    m=load(f'Body_{l}');e=np.minimum(m['U'][:,0],1-m['U'][:,0]);v=m['U'][:,1];zone=np.round(m['C'][:,0],1);arm=np.zeros(len(e),bool);parts=[]
    low=(zone==.2)&(((v>.30)&(v<.66)&(e<.292))|((v>=.57)&(e<.32))) # his bare arms and hands, and the hem of the short sleeve
    hem=(zone==.2)&(v>.30)&(v<.66)&(e<.30);left=m['U'][:,0]<.5;m['U'][hem,0]=np.where(left[hem],.30,.70) # no hem and no trim on what lies under a long sleeve
    cutT=((zone==.2)&(v>=.57)&(e<.29))[m['T']].any(1);rest=pick(m,~cutT);parts.append(rest)
    for s,sign in(('L',1),('R',-1)):
        X,wrist,elbow,d,c=arm_axis(s);skin=pick(full,((full['U'][:,1]>=.57)&(np.minimum(full['U'][:,0],1-full['U'][:,0])<.32)&(full['P'][:,0]*sign>.2)&(np.round(full['C'][:,0],1)==.2))[full['T']].all(1))
        ref=np.array([0,1.,0])
        def frame(x):t=unit(X(x+.004)-X(x-.004));u=unit(ref-(t@ref)[...,None]*t);return u,np.cross(t,u)
        # it begins at the armhole, a finger's breadth of cloth over the short sleeve, and goes on where that ends
        bare=[i for i in range(len(rest['P'])) if rest['P'][i,0]*sign>.2 and np.round(rest['C'][i,0],1)==.2 and min(rest['U'][i,0],1-rest['U'][i,0])<.41];cloth=pick(rest,np.isin(rest['T'],bare).all(1));S0=load('Body_0');bare=[i for i in range(len(S0['P'])) if S0['P'][i,0]*sign>.2 and np.round(S0['C'][i,0],1)==.2 and min(S0['U'][i,0],1-S0['U'][i,0])<.41 and S0['U'][i,1]<.63];thick=pick(S0,np.isin(S0['T'],bare).all(1))
        M=[22,14,9][l];th=np.linspace(0,2*np.pi,M+1);fine=np.arange(-.01,.30,.004);cov=[]
        for x in fine:u,v_=frame(x+0*th);D=np.cos(th)[:,None]*u+np.sin(th)[:,None]*v_;cov.append(np.nanmax([far(X(x+0*th),D,q) if len(q['T']) else np.full(M+1,np.nan) for q in(thick,cloth)],0))
        cov=np.array(cov);full_=np.isfinite(cov).mean(1);on_=np.nonzero(full_>.7)[0];s0=fine[on_.min()];cut=fine[on_.max()];print('LOD',l,s,'short sleeve from %.3f to %.3f m from the shoulder'%(s0,cut))
        for q in range(M+1):ok=np.isfinite(cov[:,q]);cov[:,q]=np.interp(fine,fine[ok],cov[ok,q])
        cov[:,-1]=cov[:,0];under=lambda x:np.array([np.interp(x,fine,cov[:,q]) for q in range(M+1)])
        end=wrist-.012;K=[30,15,8][l];R=[];SS=[];UV=[]
        # the creases of a sleeve: many short ones in the bend of the elbow, slack under the arm, a gather above the cuff
        for k in range(K+1):
            f=k/K;x=s0+(end-s0)*f+0*th;u,v_=frame(x);D=np.cos(th)[:,None]*u+np.sin(th)[:,None]*v_;h=cast(X(x),D,skin);h=np.where(np.isnan(h),np.nanmean(h) if np.isfinite(h).any() else .045,h);h=(h+np.roll(h[:-1],1)[np.r_[0:len(h)-1,0]]+np.roll(h[:-1],-1)[np.r_[0:len(h)-1,0]])/3;h[-1]=h[0]
            loose=.0105-.0045*st(.55,1.,f)+.004*np.exp(-((x-elbow)/.05)**2);cr=.0030*np.sin(x*150+1.6*np.sin(th+1)+sign)*np.exp(-((x-elbow)/.075)**2)+.0024*np.sin(x*118-1.3*np.cos(th))*st(.72,.86,f)+.0020*np.sin(2*th+x*46)+.0014*np.sin(3*th-x*83+1);cr=cr*[1,1,.3][l]
            g_=float(np.median(x));c0=under(min(g_,cut-.006));c0=(c0+np.roll(c0[:-1],1)[np.r_[0:M,0]]+np.roll(c0[:-1],-1)[np.r_[0:M,0]])/3;z=st(cut-.01,cut+.13,g_);r=(c0+.003)*(1-z)+(h+loose)*z+cr*st(cut-.04,cut+.04,g_);r=np.maximum(r,h+.003);r=np.maximum(r,under(g_)+.002) if g_<cut-.004 else r;r=under(g_)-.008 if k==0 else r;R.append(X(x)+D*r[:,None]);SS.append(x);q=(th-th[0])/(2*np.pi);UV.append(np.c_[.355+.29*(1-np.abs(2*q-1)),.63+.205*np.full(len(th),f)])
        R,SS,UV=map(np.array,(R,SS,UV));t=tube(R,UV,np.tile([9.,-.3],UV.shape[:2]+(1,)),[.2,0,0,1],skin);t['s']=SS;W0=near(cloth if l==0 else thick,t['P']);z=(1-st(cut-.02,cut+.05,SS.ravel()))[:,None];t['W']=W0*z+t['W']*(1-z)
        t=out(t,X);parts.append(t)
        # the glove: his hand, padded. Thick over the back and the palm, the fingers square and a little longer
        hand=[i for i,x in enumerate(NAME) if x.startswith(f'Bip01 {s} ') and ('Hand' in x or 'Finger' in x)];own=skin['W'][:,hand].sum(1);g=pick(skin,(own>.93)[skin['T']].all(1));H=AT[f'Bip01 {s} Hand'];tip=AT[f'Bip01 {s} Finger2'];ahead=unit(tip-H);row=unit(AT[f'Bip01 {s} Finger1']-AT[f'Bip01 {s} Finger4']);pal=unit(np.cross(ahead,row))
        th_=AT[f'Bip01 {s} Finger02']-H;pal=pal if pal@th_>0 else -pal # his thumb lies on the side of the palm
        N=normals(g['P'],g['T']);fi=np.stack([g['W'][:,[i for i,x in enumerate(NAME) if x.startswith(f'Bip01 {s} Finger{q}')]].sum(1) for q in range(5)],1);finger=fi.sum(1);face=N@pal;P=g['P']+N*(.0056-.0012*np.clip(face,0,1)-.0009*finger)[:,None];along=np.zeros(len(P));across=(g['P']-H)@row
        for q in range(5):
            js=[x for x in(f'Bip01 {s} Finger{q}',f'Bip01 {s} Finger{q}1',f'Bip01 {s} Finger{q}2') if x in AT];r_=AT[js[0]];di=unit(AT[js[-1]]-r_);on=fi[:,q]>.5;x=(g['P'][on]-r_)@di;top=x.max();along[on]=np.clip(x/top,0,1);P[on]+=di*(.006*np.clip(x/top,0,1)**2)[:,None]
        w=weld(g['P'])
        for k in range(1): # where fingers meet the padding fills up
            A=np.zeros((w.max()+1,3));c_=np.zeros(w.max()+1);TT=w[g['T']];PW=np.zeros((w.max()+1,3));PW[w]=P
            for a,b_ in((0,1),(1,2),(2,0)):
                for p,q in((a,b_),(b_,a)):np.add.at(A,TT[:,p],PW[TT[:,q]]);np.add.at(c_,TT[:,p],1)
            k_=.35*(finger<.6);P=P*(1-k_[:,None])+(A/np.maximum(c_,1)[:,None])[w]*k_[:,None]
        fw=np.bincount(w,face)/np.bincount(w);TT=w[g['T']] # palm and back meet in one clean line
        for _ in range(5):
            A=fw*2;c_=np.full(len(fw),2.)
            for a,b_ in((0,1),(1,2),(2,0),(1,0),(2,1),(0,2)):np.add.at(A,TT[:,a],fw[TT[:,b_]]);np.add.at(c_,TT[:,a],1)
            fw=A/c_
        soft=np.clip(fw[w]*1.6,-1,1)
        # its seams: 1 along the sides of the fingers, 0 on back and palm
        g.update(P=P,U=np.c_[across/.11+.5,((g['P']-H)@ahead)/.2],V=np.c_[along,1-np.abs(face)],C=np.c_[np.ones(len(P)),.5+.5*soft,finger,np.ones(len(P))]);g['N']=normals(P,g['T'],w);parts.append(shrink(g,[1,.75,.36][l]))
        # the cuff with its strap, over the end of the sleeve and the root of the hand
        M=[18,12,8][l]+1;th=np.linspace(0,2*np.pi,M);rows=[(-.052,-.004),(-.050,.0065),(-.040,.0085),(-.0385,.0110),(-.012,.0110),(-.0105,.0085),(.012,.0075),(.026,.0060),(.034,.0010)];rows=rows if l==0 else [rows[k] for k in(0,1,4,7,8)] if l==1 else [rows[k] for k in(1,4,8)];R=[];SS=[];CO=[]
        hs=pick(skin,(skin['P'][:,1]<9)[skin['T']].all(1))
        for y,e_ in rows:
            x=np.full(M,wrist+y);u,v_=frame(x);D=np.cos(th)[:,None]*u+np.sin(th)[:,None]*v_;h=cast(X(x),D,hs);bad=np.isnan(h)|(h>.055);h[bad]=np.interp(th[bad],th[~bad],h[~bad]) if (~bad).any() else .03;h[-1]=h[0];h=np.maximum(h,.021);base=h+.006*st(.0,-.03,y);R.append(X(x)+D*(base+e_)[:,None]);SS.append(x);CO.append(np.c_[np.ones(M),.5+.5*(D@pal),np.full(M,-1. if y<-.011 and y>-.04 else -.5),np.ones(M)])
        CO=np.array(CO);CO[...,2]=np.where(CO[...,2]<-.7,0,0);Vs=np.stack([np.full((len(rows),M),2.)+np.array([[y] for y,_ in rows])*10,np.zeros((len(rows),M))],-1);t=tube(np.array(R),np.stack([np.tile(th/2/np.pi,(len(rows),1)),np.array(SS)],-1),Vs,CO,skin);t['s']=np.array(SS);parts.append(out(t,X))
    return join(*parts)
def put(x,t,c,target):
    while len(B)%4:B.append(0)
    o=len(B);B.extend(x.tobytes());j['bufferViews'].append(dict(buffer=0,byteOffset=o,byteLength=x.nbytes,target=target));a=dict(bufferView=len(j['bufferViews'])-1,componentType=t,count=len(x),type=c)
    if c=='VEC3' and t==5126:a.update(min=[float(q) for q in x.min(0)],max=[float(q) for q in x.max(0)])
    j['accessors'].append(a);return len(j['accessors'])-1
like=j['nodes'][node['Body_0']];home=next(q for q in j['nodes']+j['scenes'] if node['Body_0'] in q.get('children',q.get('nodes',[])))
for l in range(3):
    m=dress(l);k=np.argsort(-m['W'],1)[:,:4];w=np.take_along_axis(m['W'],k,1);w/=w.sum(1,keepdims=True);f=np.float32;at=dict(POSITION=put(m['P'].astype(f),5126,'VEC3',34962),NORMAL=put(unit(m['N']).astype(f),5126,'VEC3',34962),TEXCOORD_0=put(m['U'].astype(f),5126,'VEC2',34962),TEXCOORD_1=put(m['V'].astype(f),5126,'VEC2',34962),COLOR_0=put(m['C'].astype(f),5126,'VEC4',34962),JOINTS_0=put(k.astype(np.uint8),5121,'VEC4',34962),WEIGHTS_0=put(w.astype(f),5126,'VEC4',34962))
    ix=put(m['T'].astype(np.uint16).ravel(),5123,'SCALAR',34963);j['meshes'].append(dict(name=f'Keeper_{l}',primitives=[dict(attributes=at,indices=ix)]));j['nodes'].append({**like,'name':f'Keeper_{l}','mesh':len(j['meshes'])-1});home.setdefault('children' if 'children' in home else 'nodes',[]).append(len(j['nodes'])-1);print(f'Keeper_{l}',len(m['P']),'points',len(m['T']),'triangles')
while len(B)%4:B.append(0)
j['buffers'][0]['byteLength']=len(B);J=json.dumps(j,separators=(',',':')).encode();J+=b' '*(-len(J)%4);open(F,'wb').write(struct.pack('<4sII',b'glTF',2,28+len(J)+len(B))+struct.pack('<I4s',len(J),b'JSON')+J+struct.pack('<I4s',len(B),b'BIN\0')+bytes(B))
