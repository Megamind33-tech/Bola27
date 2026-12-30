# Puts every recorded movement of the training man on to the master skeleton and tests each one. python3 moves.py master.npz ../../assets/runner.glb [out.npz clip,clip,...]
import sys,json,struct,re,numpy as np
from pose import *
from master import FINGERS
CT={5126:np.float32,5123:np.uint16,5125:np.uint32,5121:np.uint8,5122:np.int16,5120:np.int8};NC=dict(SCALAR=1,VEC2=2,VEC3=3,VEC4=4,MAT4=16)
def mat(q):
    x,y,z,w=np.moveaxis(q/np.linalg.norm(q,axis=-1,keepdims=True),-1,0);return np.stack([1-2*(y*y+z*z),2*(x*y-z*w),2*(x*z+y*w),2*(x*y+z*w),1-2*(x*x+z*z),2*(y*z-x*w),2*(x*z-y*w),2*(y*z+x*w),1-2*(x*x+y*y)],-1).reshape(q.shape[:-1]+(3,3))
class Old: # the training man: bones and clips straight from the file
    def __init__(s,f):
        b=open(f,'rb').read();n=struct.unpack('<I',b[12:16])[0];s.j=json.loads(b[20:20+n]);s.b=b[28+n:];N=s.j['nodes'];s.par=[-1]*len(N)
        for i,k in enumerate(N):
            for c in k.get('children',[]):s.par[c]=i
        s.order=[];todo=[i for i,p in enumerate(s.par) if p<0]
        while todo:i=todo.pop(0);s.order.append(i);todo+=N[i].get('children',[])
        s.name={re.sub(r'[_.]',' ',k.get('name','')):i for i,k in enumerate(N)};sk=s.j['skins'][0];ib=s.acc(sk['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1);s.rest={j:np.linalg.inv(m) for j,m in zip(sk['joints'],ib)};s.clips={a['name']:a for a in s.j['animations']}
    def acc(s,i):
        a=s.j['accessors'][i];v=s.j['bufferViews'][a['bufferView']];t=CT[a['componentType']];n=NC[a['type']];o=v.get('byteOffset',0)+a.get('byteOffset',0);x=np.frombuffer(s.b,t,a['count']*n,o).reshape(-1,n)
        return x/np.iinfo(t).max if a.get('normalized') else x.astype(float)
    def world(s,clip,fps=30):
        an=s.clips[clip];end=max(s.acc(x['input'])[-1,0] for x in an['samplers']);T=np.arange(0,end,1/fps);N=s.j['nodes'];loc={}
        for c in an['channels']:
            x=an['samplers'][c['sampler']];t=s.acc(x['input'])[:,0];v=s.acc(x['output']);i=np.clip(np.searchsorted(t,T,side='right')-1,0,max(len(t)-2,0));k=np.minimum(i+1,len(t)-1);w=np.clip((T-t[i])/np.maximum(t[k]-t[i],1e-9),0,1)[:,None];a,b=v[i],v[k]
            if c['target']['path']=='rotation':b=np.where((a*b).sum(1,keepdims=True)<0,-b,b)
            loc[c['target']['node'],c['target']['path']]=a*(1-w)+b*w
        G={}
        for i in s.order:
            k=N[i];F=len(T);m=np.tile(np.eye(4),(F,1,1));q=loc.get((i,'rotation'),np.tile(k.get('rotation',[0,0,0,1.]),(F,1)));sc=loc.get((i,'scale'),np.tile(k.get('scale',[1.,1,1]),(F,1)));m[:,:3,:3]=mat(q)*sc[:,None];m[:,:3,3]=loc.get((i,'translation'),np.tile(k.get('translation',[0,0,0.]),(F,1)));G[i]=G[s.par[i]]@m if s.par[i]>=0 else m
        return T,G
SRC={'Hips':'Pelvis','Spine':'Spine','Chest':'Spine1','UpperChest':'Spine2','Neck':'Neck','Head':'Head'}
FN=dict(Thumb=0,Index=1,Middle=2,Ring=3,Little=4)
for S in('Left','Right'):
    c=S[0]+' ';SRC.update({S+a:c+b for a,b in dict(Shoulder='Clavicle',UpperArm='UpperArm',LowerArm='Forearm',Hand='Hand',UpperLeg='Thigh',LowerLeg='Calf',Foot='Foot',Toes='Toe0').items()})
    for f,parts in FINGERS.items():
        for q,p in enumerate(parts):SRC[S+f+p]=c+'Finger%d'%FN[f]+('' if q==0 else str(q))
LIMB={S+a:(S+a,S+b) for S in('Left','Right') for a,b in(('UpperArm','LowerArm'),('LowerArm','Hand'),('UpperLeg','LowerLeg'),('LowerLeg','Foot'),('Foot','Toes'))}
class Mover:
    def __init__(s,M,O):
        s.M,s.O=M,O;s.n={t:O.name['Bip01 '+b] for t,b in SRC.items()};u=lambda a:a/np.linalg.norm(a);s.pos=lambda t:O.rest[s.n[t]][:3,3];s.fix={}
        un=lambda m:m[:3,:3]/np.linalg.norm(m[:3,:3],axis=0)
        for t in SRC:
            A=M.A[M.ix[t]]
            if t in LIMB: # the two men do not stand alike at rest: bone goes to bone
                a,b=LIMB[t];d=u(s.pos(b)-s.pos(a));e=u(M.H[M.ix[b]]-M.H[M.ix[a]])
                if t.endswith('Foot'):d,e=u(d*[1,0,1]),u(e*[1,0,1]) # the soles lie flat on the ground in both
                A=between(e,d)@A
            elif 'Hand' in t or any(f in t for f in FINGERS):
                S='Left' if t[0]=='L' else 'Right';fr=lambda p:(lambda y,x:np.stack([u(x-y*x.dot(y)),y,np.cross(u(x-y*x.dot(y)),y)],1))(u(p('MiddleProximal')-p('Hand')),p('LittleProximal')-p('IndexProximal'))
                A=fr(lambda b:s.pos(S+b))@fr(lambda b:M.H[M.ix[S+b]]).T@A
            s.fix[t]=un(O.rest[s.n[t]]).T@A
        leg=lambda p:np.linalg.norm(p('LeftUpperLeg')-p('LeftLowerLeg'))+np.linalg.norm(p('LeftLowerLeg')-p('LeftFoot'));s.k=leg(lambda b:M.H[M.ix[b]])/leg(s.pos);s.up=M.H[M.ix['LeftFoot']][1]-s.k*s.pos('LeftFoot')[1]
        s.hip=(M.H[M.ix['LeftUpperLeg']]+M.H[M.ix['RightUpperLeg']])/2-M.H[M.ix['Hips']]
    def chain(s,want,mid):
        M=s.M;F=len(mid);nb=len(M.names);G=np.zeros((F,nb,3,3));P=np.zeros((F,nb,3));Q={}
        for i,b in enumerate(M.names):
            p=M.par[i];g=G[:,p]@M.L[i] if p>=0 else np.tile(M.L[i],(F,1,1));P[:,i]=P[:,p]+G[:,p]@M.O[i] if p>=0 else M.O[i]
            if b in want:q=np.swapaxes(g,1,2)@want[b];G[:,i]=want[b]
            else:
                q=np.tile(np.eye(3),(F,1,1));S='Left' if b[0]=='L' else 'Right'
                if b.endswith('Half'):q=np.array([part(swing(x) if 'Hip' in b else x,-.5) for x in Q[M.names[p]]])
                elif 'Twist' in b:
                    low='LowerArm' in b;src=np.swapaxes(G[:,p]@M.L[M.ix[S+'Hand']],1,2)@want[S+'Hand'] if low else Q[M.names[p]]
                    a=np.unwrap([along(x) for x in src],period=360);q=np.array([turn([0,1,0],x) for x in (1 if low else -1)*a*(.5 if b[-1]=='2' else 1)])
                G[:,i]=g@q
            Q[b]=q
            if b=='Hips':P[:,i]=mid-np.einsum('fij,j->fi',G[:,i]@M.A[i].T,s.hip)
        return G,P,Q
    def hinge(s,want,up,low): # the whole limb rolls so that its hinge is square to the bend, as in a real elbow or knee; a straight limb keeps the roll it was recorded with
        u=want[up][:,:,1];l=want[low][:,:,1];x=np.cross(u,l)+.2*want[up][:,:,0]
        for b,y in ((up,u),(low,l)):e=x-y*(x*y).sum(1,keepdims=True);e/=np.linalg.norm(e,axis=1,keepdims=True);want[b]=np.stack([e,y,np.cross(e,y)],2)
    def reach(s,want,P,up,low,end,to): # upper and lower bone turn in their own plane so that the end comes to a place
        M=s.M;h=P[:,M.ix[up]];l1=np.linalg.norm(M.H[M.ix[low]]-M.H[M.ix[up]]);l2=np.linalg.norm(M.H[M.ix[end]]-M.H[M.ix[low]]);d=to-h;r=np.clip(np.linalg.norm(d,axis=1,keepdims=True),abs(l1-l2)+.02,(l1+l2)*.9995);d=d/np.linalg.norm(d,axis=1,keepdims=True)
        x=want[up][:,:,0];f=np.cross(d,x);f/=np.linalg.norm(f,axis=1,keepdims=True);c=np.clip((l1*l1+r*r-l2*l2)/(2*l1*r),-1,1);knee=h+l1*(c*d+np.sqrt(1-c*c)*f);end_=h+d*r
        for b,y in ((up,knee-h),(low,end_-knee)):y=y/np.linalg.norm(y,axis=1,keepdims=True);want[b]=np.einsum('fij,fjk->fik',np.array([between(p,q) for p,q in zip(want[b][:,:,1],y)]),want[b])
    def play(s,clip):
        """the master's bones for every frame: rotations F x bones x 3 x 3, places F x bones x 3; and the old man's joints, grown to his size"""
        M=s.M;T,W=s.O.world(clip);ix=M.ix;want={}
        for t,i in s.n.items():r=W[i][:,:3,:3];want[t]=(r/np.linalg.norm(r,axis=1,keepdims=True))@s.fix[t]
        old={t:W[i][:,:3,3]*s.k for t,i in s.n.items()};own=M.W.argmax(1);of=lambda k:np.where(np.isin(own,[i for b,i in ix.items() if re.search(k,b)]))[0]
        for S in('Left','Right'):s.hinge(want,S+'UpperLeg',S+'LowerLeg');s.hinge(want,S+'UpperArm',S+'LowerArm')
        mid=(old['LeftUpperLeg']+old['RightUpperLeg'])/2+[0,s.up,0];G,P,_=s.chain(want,mid)
        low=lambda k,G,P:skin(M,G,P,k)[:,:,1].min(1)
        trunk=of('Hips|Spine|Chest|Head|Neck|UpperLeg|HipHalf|Shoulder')[::6];limbs=of('UpperArm|LowerArm|Elbow|LowerLeg|Knee')[::6];up=np.maximum(np.maximum(-low(trunk,G,P)-.004,-low(limbs,G,P)-.006),0) # lying on the grass his body holds him up
        if up.max()>0:
            n=len(up);up=np.array([up[max(0,i-3):i+4].max() for i in range(n)]);w=np.hanning(9)[1:-1];w/=w.sum();up=np.convolve(np.pad(up,3,'edge'),w,'valid');mid=mid+up[:,None]*[0,1,0];G,P,_=s.chain(want,mid)
        to={S+f:old[S+f]+[0,s.up,0] for S in('Left','Right') for f in('Foot',)};to.update({S+'Hand':P[:,ix[S+'Hand']].copy() for S in('Left','Right')})
        for b,k in ((S+x,S+y) for S in('Left','Right') for x,y in(('Foot','(Foot|Toes)'),('Hand','(Hand|Thumb|Index|Middle|Ring|Little)'))):
            lo=low(of(k),G,P)-P[:,ix[b],1]+to[b][:,1];to[b][:,1]+=np.maximum(-.003-lo,0) # neither his feet nor his hands go into the ground
        for S in('Left','Right'):s.reach(want,P,S+'UpperLeg',S+'LowerLeg',S+'Foot',to[S+'Foot']);s.reach(want,P,S+'UpperArm',S+'LowerArm',S+'Hand',to[S+'Hand']);s.hinge(want,S+'UpperLeg',S+'LowerLeg');s.hinge(want,S+'UpperArm',S+'LowerArm')
        G,P,Q=s.chain(want,mid);s.to=to;return T,G,P,Q,old
def skin(M,G,P,sub=None):
    k=slice(None) if sub is None else sub;V=M.V[k];W=M.W[k];o=np.zeros((len(G),len(V),3))
    for i in range(len(M.names)):
        w=W[:,i];j=np.where(w>0)[0]
        if len(j):o[:,j]+=w[j,None]*(np.einsum('fab,vb->fva',G[:,i]@M.A[i].T,V[j]-M.H[i])+P[:,i,None])
    return o
if __name__=='__main__':
    M=Master(sys.argv[1]);O=Old(sys.argv[2]);R=Mover(M,O);ix=M.ix;bad=[];keep={};pick=sys.argv[4].split(',') if len(sys.argv)>4 else [];sole=np.where(M.V[:,1]<.03)[0];body=np.arange(0,len(M.V),12);rows=[];bent=lambda a,b:np.degrees(np.arctan2(*(lambda q:(q[2,1],q[1,1]))(M.A[ix[a]].T@M.A[ix[b]])));RB={j:bent('Left'+u,'Left'+j) for j,u in(('LowerLeg','UpperLeg'),('LowerArm','UpperArm'))}
    print('grown by %.3f, ankles raised %.1f cm'%(R.k,R.up*100))
    names=[c for c in O.clips if not c.endswith('_m')]
    for c in names:
        T,G,P,Q,old=R.play(c);r={}
        r['foot']=max(np.linalg.norm(P[:,ix[f]]-R.to[f],axis=1).max() for f in('LeftFoot','RightFoot'))*100
        lo=skin(M,G,P,np.union1d(sole,body))[:,:,1].min(1);r['in']=-lo.min()*100;r['off']=np.percentile(lo,20)*100
        kn=[];side=[]
        for S in('Left','Right'):
            for j in('LowerLeg','LowerArm'):
                q=Q[S+j];y=q[:,:,1];y=y@np.eye(3);b=np.degrees(np.arctan2(y[:,2],y[:,1]))+RB[j];o=np.degrees(np.arcsin(np.clip(y[:,0],-1,1)));kn.append((j,b.min(),b.max()));side.append((j,np.abs(o[np.abs(b)>25]).max(initial=0)))
        r['knee']=min(a for j,a,_ in kn if j=='LowerLeg');r['kneemax']=max(a for j,_,a in kn if j=='LowerLeg');r['elbow']=min(a for j,a,_ in kn if j=='LowerArm');r['kside']=max(a for j,a in side if j=='LowerLeg');r['eside']=max(a for j,a in side if j=='LowerArm')
        d=np.swapaxes(G[:-1],2,3)@G[1:];r['jump']=np.degrees(np.arccos(np.clip((np.trace(d,axis1=2,axis2=3)-1)/2,-1,1))).max(0);r['jump'][[i for n,i in ix.items() if any(f in n for f in FINGERS)]]=0;b=int(r['jump'].argmax());r['jb']=M.names[b];r['jump']=r['jump'][b];rows.append((c,r))
        if c in pick:keep[c]=skin(M,G,P);keep['G_'+c],keep['P_'+c]=G,P
    LIM=(('foot',2.,'feet off their place, cm'),('in',2.,'into the grass, cm'),('kside',4.,'knee bends sideways'),('eside',6.,'elbow bends sideways'),('knee',-8.,'knee over straight'),('elbow',-10.,'elbow over straight'),('kneemax',150.,'knee folded'),('jump',60.,'turn in one frame'))
    for c,r in rows:
        w=[f'{n} {r[k]:.1f}'+(' '+r['jb'] if k=='jump' else '') for k,l,n in LIM if (r[k]<l if l<0 else r[k]>l)]
        if w:bad.append(c);print('LOOK',c,'; '.join(w))
    for k,l,n in LIM:x=sorted(((r[k],c) for c,r in rows),reverse=l>0)[0];print('worst %-26s %.1f (limit %.0f) in %s'%(n,x[0],l,x[1]))
    print('%d of %d recorded movements pass'%(len(rows)-len(bad),len(rows)))
    if pick:np.savez_compressed(sys.argv[3],tri=M.tri,W=M.W.argmax(1),names=M.names,rest=M.V,**keep)
