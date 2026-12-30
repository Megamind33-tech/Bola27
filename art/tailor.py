# Fits the kit to men who play. The garment comes sewn on a man with his arms held out; hung on plain bone weights it puffs at the shoulder, tears at the cuff and creases white
# at the crotch as soon as he runs. Here it is laid over poses taken from real matches (bone matrices written by tests/poses.gd), relaxed in each as cloth would be, kept off arms and thighs,
# and then the one shape and the one set of weights are solved that come closest to all of them at once.
#   python3 tailor.py source.glb poses.bin[,poses.bin] out.glb
import sys,os,subprocess,json,struct,numpy as np,glb
from collections import defaultdict
from scipy.spatial import cKDTree
from scipy.optimize import nnls
from scipy.sparse import csr_matrix,diags
src,pf,dst=sys.argv[1:4];j,B=glb.load(src);B=bytearray(B)
GD=['hips','spine','chest','neck','head','clav_L','uparm_L','loarm_L','hand_L','clav_R','uparm_R','loarm_R','hand_R','thigh_L','shin_L','foot_L','toe_L','thigh_R','shin_R','foot_R','toe_R'] # the order Godot has them in
NM=[j['nodes'][k]['name'] for k in j['skins'][0]['joints']];BI=[GD.index(n) for n in NM]
def prim(n):return [m for m in j['meshes'] if m['name']==n][0]['primitives'][0]
def get(n):
    m=prim(n);A={k:np.array(glb.acc(j,bytes(B),v)) for k,v in m['attributes'].items()};A['F']=np.array(glb.acc(j,bytes(B),m['indices'])).reshape(-1,3).astype(int);return A
def put(n,key,d):
    a=j['accessors'][prim(n)['attributes'][key]];v=j['bufferViews'][a['bufferView']];o=v.get('byteOffset',0)+a.get('byteOffset',0);b=d.astype(glb.CT[a['componentType']]).tobytes();B[o:o+len(b)]=b
    if key=='POSITION':a['min']=[float(x) for x in d.min(0)];a['max']=[float(x) for x in d.max(0)]
# ---- the poses: as unlike each other as can be found
X=np.concatenate([np.fromfile(f,'<f4').reshape(-1,21,12) for f in pf.split(',')])[:,BI];R=X[:,:,:9].reshape(-1,len(BI),3,3).transpose(0,1,3,2);T=X[:,:,9:]
use=[NM.index(n) for n in('hips','chest','uparm_L','uparm_R','thigh_L','thigh_R','loarm_L','loarm_R')];rel=np.einsum('nji,nbjk->nbik',R[:,0],R[:,use]).reshape(len(R),-1)
pick=[0];d=np.linalg.norm(rel-rel[0],axis=1)
rng=np.random.default_rng(1);common=list(rng.choice(len(R),28,replace=False)) # what he mostly does
while len(pick)<16:k=int(d.argmax());pick.append(k);d=np.minimum(d,np.linalg.norm(rel-rel[k],axis=1)) # and the furthest he goes
pick=common+pick;wt=np.array([1.0]*28+[0.4]*16);h=R[pick,0].copy();R=np.einsum('nji,nbjk->nbik',h,R[pick]);T=np.einsum('nji,nbj->nbi',h,T[pick]);K=len(pick)
skin=lambda p,w:np.einsum('vb,kbij,vj->kvi',w,R,p,optimize=True)+np.einsum('vb,kbi->kvi',w,T,optimize=True)
def dense(J,W):
    w=np.zeros((len(J),len(NM)));np.add.at(w,(np.arange(len(J))[:,None],J.astype(int)),W);return w/w.sum(1,keepdims=True)
def normals(p,F,n):
    a,b,c=(p[...,F[:,i],:] for i in range(3));f=np.cross(b-a,c-a);o=np.zeros(p.shape)
    for i in range(3):
        if p.ndim==2:np.add.at(o,F[:,i],f)
        else:
            for k in range(len(p)):np.add.at(o[k],F[:,i],f[k])
    return o/np.maximum(np.linalg.norm(o,axis=-1,keepdims=True),1e-12)
body=get('Body');bw=dense(body['JOINTS_0'],body['WEIGHTS_0']);bp=skin(body['POSITION'].astype(float),bw);bn=np.einsum('vb,kbij,vj->kvi',bw,R,body['NORMAL'].astype(float),optimize=True);trees=[cKDTree(b) for b in bp]
REST=np.linalg.inv(np.array(glb.acc(j,bytes(B),j['skins'][0]['inverseBindMatrices'])).reshape(-1,4,4).transpose(0,2,1))[:,:3,3]
_inc={}
def INC(e,n): # what each thread pulls on
    k=(len(e),n)
    if k not in _inc:m=len(e);_inc[k]=csr_matrix((np.r_[np.ones(m),-np.ones(m)],(e.T.ravel(),np.r_[np.arange(m),np.arange(m)])),(n,m))
    return _inc[k]
from scipy.sparse.linalg import spsolve
def inpaint(p,w0,pt,F,n,e,name): # after Abdrashitov and others, 2023: weights are copied from the limb only where the cloth surely lies on it; between arm and trunk, and between the thighs, they are the smoothest filling
    I=NM.index;b=body['POSITION'].astype(float);N=normals(p,F,n);dd,ii=cKDTree(b).query(p);same=(N*body['NORMAL'][ii]).sum(1)>.55;w=w0.copy();sure=np.zeros(n,bool);arm=(pt>.35)&(pt<.5);short=(pt>.55)&(pt<.7) if name=='Kit' else np.zeros(n,bool)
    for s in 'LR':
        for a,c,lo,m in(('uparm_','loarm_',.075,arm),('thigh_','shin_',.13,short)):
            o,q=REST[I(a+s)],REST[I(c+s)];u=(q-o)/np.linalg.norm(q-o);t=(p-o)@u;k=m&(np.sign(p[:,0])==np.sign(o[0]))&(t>lo)&(dd<.07)&same;w[k]=bw[ii[k]];sure|=k
    trunk=(w0[:,[I(x+s) for x in('uparm_','loarm_') for s in 'LR']].sum(1)<.02)&(pt<.35)|(pt>.75)|short&(p[:,1]>.93);sure|=trunk
    l=np.maximum(np.linalg.norm(p[e[:,0]]-p[e[:,1]],axis=1),.002);A_=csr_matrix((np.r_[1/l,1/l],(np.r_[e[:,0],e[:,1]],np.r_[e[:,1],e[:,0]])),(n,n));Lp=diags(np.asarray(A_.sum(1)).ravel())-A_;k=np.where(~sure)[0];q=np.where(sure)[0];Lp=Lp.tocsr()
    w[k]=spsolve((Lp[k][:,k]+1e-9*diags(np.ones(len(k)))).tocsc(),-(Lp[k][:,q]@w[q]));w=np.clip(w,0,1);return w/w.sum(1,keepdims=True)
def fit(name):
    A=get(name);P0=A['POSITION'].astype(float);W0=dense(A['JOINTS_0'],A['WEIGHTS_0']);part=A['COLOR_0'][:,2] if name=='Kit' else np.full(len(P0),.4)
    q=np.round(P0,4);key=np.c_[q,(part>.55)&(part<.7)];_,first,inv=np.unique(key,axis=0,return_index=True,return_inverse=True);inv=inv.ravel();p=P0[first];w=np.zeros((len(p),len(NM)));np.add.at(w,inv,W0);w/=w.sum(1,keepdims=True);F=inv[A['F']];F=F[(F[:,0]!=F[:,1])&(F[:,1]!=F[:,2])&(F[:,0]!=F[:,2])];pt=part[first];n=len(p)
    lining=(pt>.62)&(pt<.7) if name=='Kit' else np.zeros(n,bool)
    # ---- the cut: a match shirt ends at the hip, shorts well above the knee, and neither is a tent
    if name=='Kit':
        shorts=(pt>.55)&(pt<.7);shirt=~shorts&(pt<.3);y=p[:,1].copy()
        t=np.clip((1.17-y)/.30,0,1)*shirt;p[:,1]+=.050*t;slim=np.clip((1.36-y)/.16,0,1)*shirt;slim*=np.where(y<1.36,1,0);p[:,0]*=1-.075*slim-.03*t;p[:,2]=(p[:,2]-.012)*(1-.05*slim-.05*t)+.012
        t=np.clip((.80-y)/.22,0,1)*shorts;p[:,1]+=.050*t;up=np.clip((y-.87)/.075,0,1)*shorts;p[:,1]+=.060*up;p[:,0]*=1-.05*up-.03*shorts;p[:,2]=p[:,2]*(1-.05*up)
    E=defaultdict(int)
    for f in F:
        for a in range(3):E[tuple(sorted((f[a],f[(a+1)%3])))]+=1
    e=np.array(list(E));open_=np.array([v==1 for v in E.values()]);bd=np.zeros(n,bool);bd[e[open_].ravel()]=True;k=np.where(open_,True,~bd[e[:,0]]);k2=np.where(open_,True,~bd[e[:,1]]) # an edge of the cloth is smoothed only along itself
    r=np.r_[e[k,0],e[k2,1]];c=np.r_[e[k,1],e[k2,0]];M=csr_matrix((np.ones(len(r)),(r,c)),(n,n));M=diags(1/np.maximum(np.asarray(M.sum(1)).ravel(),1))@M;L=.5*csr_matrix(np.eye(n))+.5*M;alone=np.asarray(M.sum(1)).ravel()==0;L=L+diags(np.where(alone,.5,0))
    def smooth(x,m):
        s=x.shape;x=x.reshape(n,-1)
        for _ in range(m):x=L@x
        return x.reshape(s)
    w0=w.copy();w=inpaint(p,w0,pt,F,n,e,name)
    # ---- in every pose the cloth hangs: threads keep their length, bend little, and slide over the arms, the shoulders and the thighs (XPBD, all poses at once)
    old=skin(p,w0);G=skin(p,w);es=e;l0=np.linalg.norm(p[es[:,0]]-p[es[:,1]],axis=1);deg=np.bincount(es.ravel(),minlength=n)[None,:,None]
    I=NM.index;H0=REST;caps=[]
    if name=='Kit':
        # a trunk's cloth is already right: only what hangs between arm and trunk, or between the thighs, is let go
        aw=w0[:,[I('uparm_L'),I('uparm_R')]].sum(1);free=np.where(shorts,np.clip((.93-p[:,1])/.05,0,1),np.clip(smooth((aw>.03)*1.,8)*1.6-.15,0,1));free[(pt>.75)&(pt<.83)]=0
    else:free=np.clip((np.abs(p[:,0])-.13)/.05,0,1)
    for s_ in 'LR':
        o,m,h_=I('uparm_'+s_),I('loarm_'+s_),I('hand_'+s_);caps+=[(o,o,H0[o],H0[m],.053,.054),(m,m,H0[m],H0[h_],.049,.036),(I('thigh_'+s_),)*2+(H0[I('thigh_'+s_)]-[0,.04,0],H0[I('shin_'+s_)],.092,.082)]
        caps.append((I('chest'),I('clav_'+s_),H0[I('neck')]*[1,1,1]-[0,.07,0],H0[o]-[0,.012,0],.045,.050)) # the muscle from neck to shoulder
    if os.environ.get('HANG')!='blender':
        cp=[(R[:,x]@q0+T[:,x],R[:,y]@q1+T[:,y],r0,r1) for x,y,q0,q1,r0,r1 in caps];X=G.copy();fr=free[None,:,None];l0=np.linalg.norm(p[e[:,0]]-p[e[:,1]],axis=1);deg=np.bincount(e.ravel(),minlength=n)[None,:,None]
        for it in range(60):
            X=X+(G-X)*.018*fr
            for sub in range(2):
                d=X[:,e[:,0]]-X[:,e[:,1]];l=np.linalg.norm(d,axis=2)+1e-9;g=d*((l-l0)/l*np.where(l>l0,.5,.25))[...,None];C=np.stack([(INC(e,n)@g[:,:,q].T).T for q in range(3)],-1);X=X-C/deg*1.6*fr
            S=smooth(X.transpose(1,0,2),1).transpose(1,0,2);X=X+(S-X)*fr*.18
            for a_,b_,r0,r1 in cp:
                ab=(b_-a_)[:,None];u=np.clip(((X-a_[:,None])*ab).sum(-1)/(ab*ab).sum(-1),0,1);c=X-(a_[:,None]+ab*u[...,None]);l=np.linalg.norm(c,axis=2)+1e-9;rr=r0+(r1-r0)*u;X=X+c/l[...,None]*np.clip(rr+.004-l,0,.05)[...,None]*fr
        Q=X;print(name,'let go %d of %d'%((free>.5).sum(),n))
    else:
        # what is under the cloth: rounded limbs and the trunk itself, a finger's width inside the shirt
        cv=[];cw=[];cf=[]
        def limb(x,y,q0,q1,r0,r1):
            u=(q1-q0)/np.linalg.norm(q1-q0);a=np.cross(u,[0,0,1.]);a/=np.linalg.norm(a);c=np.cross(u,a);o=sum(map(len,cv));N_=14;rows=[(q0-u*r0*np.cos(t),r0*np.sin(t),0) for t in(.25,.8,1.3)]+[(q0+(q1-q0)*z,r0+(r1-r0)*z,z) for z in np.linspace(0,1,8)]+[(q1+u*r1*np.cos(t),r1*np.sin(t),1) for t in(1.3,.8,.25)]
            for q_,r_,z in rows:
                an=np.arange(N_)/N_*2*np.pi;cv.append(q_+r_*(np.cos(an)[:,None]*a+np.sin(an)[:,None]*c));w_=np.zeros((N_,len(NM)));w_[:,x]+=1-z if x!=y else 1;w_[:,y]+=z if x!=y else 0;cw.append(w_)
            for i in range(len(rows)-1):
                for q in range(N_):A_,B_=o+i*N_+q,o+i*N_+(q+1)%N_;cf.extend([[A_,B_,B_+N_],[A_,B_+N_,A_+N_]])
        for c in caps:limb(*c)
        k=(w0[:,[I(x+s) for x in('uparm_','loarm_') for s in 'LR']].sum(1)<.12)&(pt<.35) if name=='Kit' else np.zeros(n,bool)
        if k.any():
            o=sum(map(len,cv));ix=np.full(n,-1);ix[k]=np.arange(k.sum());f=F[k[F].all(1)];cv.append(p[k]-normals(p,F,n)[k]*.016);cw.append(w0[k]);cf.extend((ix[f]+o).tolist())
        cv=np.concatenate(cv);cw=np.concatenate(cw);cf=np.array(cf);cn=normals(cv,cf,len(cv))
        # from the way he was measured into the first pose, then from one to the next: a tenth of a second each, and time to settle
        seq=[];left=set(range(K));cur=int(np.argmin(np.abs(R[:,I('uparm_L')]-np.eye(3)).sum((1,2))+np.abs(R[:,I('uparm_R')]-np.eye(3)).sum((1,2))))
        while left:seq.append(cur);left.discard(cur);cur=min(left,key=lambda z:np.abs(R[z]-R[cur]).sum()) if left else 0
        H0=REST;def_=lambda r,t:np.einsum('bij,bj->bi',r,H0)+t;FR=[];FT=[];take=[];pr=np.tile(np.eye(3),(len(NM),1,1));pj=H0.copy()
        for z in seq:
            j1=def_(R[z],T[z])
            for u in np.linspace(0,1,9)[1:]:u=u*u*(3-2*u);m=pr*(1-u)+R[z]*u;U,_,Vt=np.linalg.svd(m);r=U@Vt;FR.append(r);FT.append(pj*(1-u)+j1*u-np.einsum('bij,bj->bi',r,H0))
            for _ in range(3):FR.append(R[z]);FT.append(T[z])
            take.append(len(FR)-1);pr=R[z];pj=j1
        FR=np.array(FR);FT=np.array(FT);lay=lambda q,v:np.einsum('vb,kbij,vj->kvi',v,FR,q,optimize=True)+np.einsum('vb,kbi->kvi',v,FT,optimize=True)
        here=os.path.dirname(os.path.abspath(dst));np.savez(here+'/hang.npz',p=p,F=F,G=lay(p,w),free=free,cv=cv,cf=cf,soft=.25,CV=lay(cv,cw),take=np.array(take));subprocess.run([os.environ.get('BLENDER_PYTHON','python3'),os.path.join(os.path.dirname(os.path.abspath(__file__)),'hang.py'),here+'/hang.npz',here+'/hung.npy'],check=True,stdout=subprocess.DEVNULL)
        X=np.load(here+'/hung.npy').astype(float);Q=np.empty_like(X);Q[seq]=X;l0=np.linalg.norm(p[e[:,0]]-p[e[:,1]],axis=1);print(name,'let go %d of %d'%((free>.5).sum(),n),'mean stretch %.3f'%(np.linalg.norm(Q[:,e[:,0]]-Q[:,e[:,1]],axis=2)/np.maximum(l0,.004)).mean())
    # ---- one shape, one set of weights
    r=p.copy();sw=np.sqrt(wt)
    def say(what,r,w):
        h=skin(r,w);er=np.linalg.norm(h-Q,axis=2);sk=100*np.mean([((lambda dd,ii:((dd<.04)&(((h[k]-bp[k][ii])*bn[k][ii]).sum(1)<-.002)&(pt<.75)).mean())(*trees[k].query(h[k]))) for k in range(K)]);sx=np.linalg.norm(h[:,e[:,0]]-h[:,e[:,1]],axis=2)/np.maximum(np.linalg.norm(p[e[:,0]]-p[e[:,1]],axis=1),.004);print('   %-14s off %.1f mm (99%% %.0f)  skin %.2f%%  stretched %.2f%%'%(what,er.mean()*1e3,np.percentile(er,99)*1e3,sk,(sx>1.6).mean()*100))
    say('as it came',p,w0);say('inpainted',p,w);print('    simulated: skin %.2f%%'%(100*np.mean([((lambda dd,ii:((dd<.04)&(((Q[k]-bp[k][ii])*bn[k][ii]).sum(1)<-.002)&(pt<.75)).mean())(*trees[k].query(Q[k]))) for k in range(K)])))
    for it in range(4):
        Y=np.einsum('kbij,vj->kvbi',R,r,optimize=True)+T[:,None]
        nw=np.zeros_like(w)
        for v in range(n):
            c=np.argsort(-w[v])[:7];c=c[w[v,c]>1e-4]
            for go in range(2):
                a=(Y[:,v,c]*sw[:,None,None]).transpose(0,2,1).reshape(-1,len(c));b=(Q[:,v]*sw[:,None]).ravel();z=np.eye(len(c))*.35;a=np.r_[a,z,np.full((1,len(c)),30.)];b=np.r_[b,z@w[v,c],30.];x=nnls(a,b)[0]
                if go==0 and (x>1e-4).sum()>4:c=c[np.argsort(-x)[:4]]
                else:break
            nw[v,c]=x/x.sum()
        nw=.5*nw+.5*smooth(nw,1);keep=np.argsort(-nw,1)[:,:4];z=np.zeros_like(nw);np.put_along_axis(z,keep,np.take_along_axis(nw,keep,1),1);nw=z/z.sum(1,keepdims=True)
        MM=np.einsum('vb,kbij->kvij',nw,R,optimize=True);tt=np.einsum('vb,kbi->kvi',nw,T,optimize=True);lam=8.0;AA=np.einsum('k,kvji,kvjl->vil',wt,MM,MM)+lam*np.eye(3);bb=np.einsum('k,kvji,kvj->vi',wt,MM,Q-tt)+lam*p;r=np.linalg.solve(AA,bb[...,None])[...,0];w=nw if it==3 else np.maximum(nw,0)+1e-3*(w>1e-4)
        if it<3:w/=w.sum(1,keepdims=True)
        say('solve %d'%it,r,w/w.sum(1,keepdims=True))
    k=smooth(free,2)[:,None];r=p+(r-p)*k;w=w0+(w-w0)*k;z=np.zeros_like(w);keep=np.argsort(-w,1)[:,:4];np.put_along_axis(z,keep,np.take_along_axis(w,keep,1),1);w=z/z.sum(1,keepdims=True) # print and trunk as they were
    if lining.any():o=np.where((pt>.55)&(pt<=.62))[0];f=o[cKDTree(p[o]).query(p[lining])[1]];r[lining]=r[f]+(p[lining]-p[f]);w[lining]=w[f]
    say('finished',r,w);H=skin(r,w);err=np.linalg.norm(H-Q,axis=2);old=np.linalg.norm(old-Q,axis=2);print(name,n,'mm off the relaxed cloth: before %.1f / 99%% %.0f  after %.1f / 99%% %.0f'%(old.mean()*1e3,np.percentile(old,99)*1e3,err.mean()*1e3,np.percentile(err,99)*1e3),'moved at rest %.0f mm'%(np.linalg.norm(r-p,axis=1).max()*1e3))
    st=lambda g:np.linalg.norm(g[:,e[:,0]]-g[:,e[:,1]],axis=2)/np.maximum(np.linalg.norm(p[e[:,0]]-p[e[:,1]],axis=1),.004);a,b=st(skin(P0[first],np.array([W0[inv==i].mean(0) for i in range(n)]))),st(H);print('  threads stretched past 1.6: before %.2f%% after %.2f%%'%((a>1.6).mean()*100,(b>1.6).mean()*100))
    NN=normals(H,F,n);nr=np.einsum('k,vb,kbji,kvj->vi',wt,w,R,NN,optimize=True);nr/=np.linalg.norm(nr,axis=1,keepdims=True);out=np.argsort(-w,1)[:,:4];put(name,'POSITION',r[inv]);put(name,'NORMAL',nr[inv]);put(name,'JOINTS_0',out[inv]);ww=np.take_along_axis(w,out,1);put(name,'WEIGHTS_0',(ww/ww.sum(1,keepdims=True))[inv])
for n in sys.argv[4].split(',') if len(sys.argv)>4 else ('Kit','Long'):fit(n)
def tuck():
    p=body['POSITION'].astype(float).copy();J=body['JOINTS_0'];W=body['WEIGHTS_0'];I=NM.index
    for s in 'LR':
        for a,b,lo,hi,k in(('uparm_'+s,'loarm_'+s,-.10,.150,.80),('thigh_'+s,'shin_'+s,-.12,.300,.80)):
            o,e=REST[I(a)],REST[I(b)];u=(e-o)/np.linalg.norm(e-o);d=p-o;t=d@u;c=d-t[:,None]*u;m=(np.sign(p[:,0])==np.sign(o[0]))&(np.linalg.norm(c,axis=1)<.16)&(t>lo)&(t<hi+.05)&((p[:,1]>1.0) if a[0]=='u' else (p[:,1]<1.0));g=1-(1-k)*np.clip((hi+.05-t)/.05,0,1);p[m]=(o+t[:,None]*u+c*g[:,None])[m]
    put('Body','POSITION',p)
tuck()
def add(d,ct,ty,target):
    while len(B)%4:B.append(0)
    b=d.astype(glb.CT[ct]).tobytes();j['bufferViews'].append({'buffer':0,'byteOffset':len(B),'byteLength':len(b),'target':target});B.extend(b);j['accessors'].append({'bufferView':len(j['bufferViews'])-1,'componentType':ct,'count':len(d),'type':ty});return len(j['accessors'])-1
def rounder(name,lo,hi): # knees and sock tops had eight corners: every thread between lo and hi is halved and its middle lifted onto the curve
    m=prim(name);A=get(name);P=A['POSITION'].astype(float);F=A['F'];q,inv=np.unique(P.round(4),axis=0,return_inverse=True);inv=inv.ravel();N=np.zeros((len(q),3));np.add.at(N,inv,A['NORMAL']);N/=np.maximum(np.linalg.norm(N,axis=1,keepdims=True),1e-9);N=N[inv];on=(P[:,1]>lo)&(P[:,1]<hi)&(np.abs(P[:,0])<.35);mid={};new={k:[A[k]] for k in m['attributes']};c=[len(P)];G=[]
    def half(a,b):
        k=(min(a,b),max(a,b))
        if k not in mid:
            x=(P[a]+P[b])/2;lift=sum((P[v]-x)@N[v]*N[v] for v in(a,b))/2;w=np.zeros(len(NM));np.add.at(w,A['JOINTS_0'][a].astype(int),A['WEIGHTS_0'][a]/2);np.add.at(w,A['JOINTS_0'][b].astype(int),A['WEIGHTS_0'][b]/2);i=np.argsort(-w)[:4]
            v={k_:(A[k_][a]+A[k_][b])/2 for k_ in m['attributes']};v['POSITION']=x+lift*.9;v['NORMAL']=v['NORMAL']/np.linalg.norm(v['NORMAL']);v['JOINTS_0']=i;v['WEIGHTS_0']=w[i]/w[i].sum()
            for k_ in new:new[k_].append(np.asarray(v[k_])[None])
            mid[k]=c[0];c[0]+=1
        return mid[k]
    for f in F:
        h=[half(f[i],f[(i+1)%3]) if on[f[i]] and on[f[(i+1)%3]] else -1 for i in range(3)];s=sum(x>=0 for x in h)
        if s==0:G.append(f)
        elif s==3:G+=[[f[0],h[0],h[2]],[h[0],f[1],h[1]],[h[2],h[1],f[2]],h]
        elif s==1:i=[x>=0 for x in h].index(True);a,b,d=f[i],f[(i+1)%3],f[(i+2)%3];G+=[[a,h[i],d],[h[i],b,d]]
        else:i=[x<0 for x in h].index(True);a,b,d=f[i],f[(i+1)%3],f[(i+2)%3];x,y=h[(i+1)%3],h[(i+2)%3];G+=[[a,b,x],[a,x,y],[y,x,d]]
    for k in m['attributes']:
        a=j['accessors'][m['attributes'][k]];d=np.concatenate(new[k]);m['attributes'][k]=add(d,a['componentType'],a['type'],34962)
        if k=='POSITION':z=j['accessors'][-1];z['min']=[float(x) for x in d.min(0)];z['max']=[float(x) for x in d.max(0)]
    m['indices']=add(np.array(G).ravel(),5125,'SCALAR',34963);print(name,'rounder: %d -> %d triangles'%(len(F),len(G)));j['buffers'][0]['byteLength']=len(B)
rounder('Body',.40,.62)
def fingers():
    import fingers as fg
    sk=j['skins'][0];m=prim('Body');A=get('Body');n=len(A['POSITION']);nj=len(NM);W=np.zeros((n,nj))
    for c in range(4):W[np.arange(n),A['JOINTS_0'][:,c].astype(int)]+=A['WEIGHTS_0'][:,c]
    W=fg.share(A['POSITION'].astype(float),A['F'],None,W,[NM.index('hand_L'),NM.index('hand_R')],nj);i=np.argsort(-W,1)[:,:4];w=np.take_along_axis(W,i,1);w/=w.sum(1,keepdims=True)
    for k,d in(('JOINTS_0',i),('WEIGHTS_0',w)):a=j['accessors'][m['attributes'][k]];m['attributes'][k]=add(d,a['componentType'],a['type'],34962)
    ib=np.array(glb.acc(j,B,sk['inverseBindMatrices'])).reshape(-1,16);new=[];hip=sk['joints'][NM.index('hips')]
    for s in 'LR':
        for name,M in zip(fg.names(s),fg.joints(s)):j['nodes'].append({'name':name,'translation':[float(x) for x in M[:3,3]-fg.HIPS],'rotation':[float(x) for x in fg.quat(M[:3,:3])]});sk['joints'].append(len(j['nodes'])-1);j['nodes'][hip]['children'].append(len(j['nodes'])-1);new.append(np.linalg.inv(M).T.ravel())
    sk['inverseBindMatrices']=add(np.vstack([ib,new]),5126,'MAT4',None);j['bufferViews'][-1].pop('target');j['buffers'][0]['byteLength']=len(B);print('fingers: %d vertices move with them'%((W[:,nj:].sum(1)>.5).sum()))
if 'thumb1_L' not in NM:fingers()
s=json.dumps(j,separators=(',',':')).encode();s+=b' '*(-len(s)%4);b=bytes(B);open(dst,'wb').write(struct.pack('<III',0x46546C67,2,28+len(s)+len(b))+struct.pack('<II',len(s),0x4E4F534A)+s+struct.pack('<II',len(b),0x004E4942)+b)
