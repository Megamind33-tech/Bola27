# Tailors the kit: a jersey, shorts and socks cut wider than the man, hung on him and left to fall. What the cloth does is kept as it falls: that is where the folds come from.
# <blender python> tailor.py master.npz builds.npz out.npz [part]
import bpy,sys,numpy as np
from scipy import ndimage as nd
from scipy.spatial import cKDTree
from skimage import measure
MAN,BU,OUT=sys.argv[1:4];ONLY=sys.argv[4] if len(sys.argv)>4 else ''
d=np.load(MAN);V=d['V']+np.load(BU)['standard'];T=d['tri'];W=d['W'];names=[str(x) for x in d['names']];J=dict(zip(names,d['head']));grp=lambda *q:W[:,[i for i,b in enumerate(names) if any(x in b for x in q)]].sum(1)
st=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
TB=cKDTree(V);H=.004;lo=np.array([-.50,.50,-.26]);sh=(np.array([1.0,1.10,.54])/H).astype(int);gx=[lo[i]+H*np.arange(sh[i]) for i in range(3)];X,Y,Z=np.meshgrid(*gx,indexing='ij')
def block(v,t): # a hollow shell as a block
    p=np.concatenate([v[t[:,0]]*(1-a-b)+v[t[:,1]]*a+v[t[:,2]]*b for a in np.linspace(0,1,7) for b in np.linspace(0,1-a,7)]);k=((p-lo)/H).round().astype(int);k=k[((k>=0)&(k<sh)).all(1)];g=np.zeros(sh,bool);g[tuple(k.T)]=True;g=nd.binary_dilation(g,iterations=1)
    for j in range(sh[1]):g[:,j]=nd.binary_fill_holes(g[:,j])
    return g
def loops(q): # its open edges, each in order
    e={}
    for f in q:
        for a in range(len(f)):
            x,y=f[a],f[(a+1)%len(f)];e[(x,y)]=1
    nx={}
    for x,y in e:
        if (y,x) not in e:nx[x]=y
    o=[];
    while nx:
        a=next(iter(nx));l=[a];b=nx.pop(a)
        while b!=a and b in nx:l.append(b);b=nx.pop(b)
        o.append(np.array(l))
    return [l for l in o if len(l)>12]
def ironed(v,q,n=14): # an even edge
    v=v.copy()
    for l in loops(q):
        for _ in range(n):v[l]=v[l]*.5+(np.roll(v[l],1,0)+np.roll(v[l],-1,0))*.25
    return v
def solid(keep): # the part of him made of these points, as a block of small cubes: 1 inside
    t=T[keep[T].all(1)];p=[]
    for a in np.linspace(0,1,9):
        for b in np.linspace(0,1-a,9):p.append(V[t[:,0]]*(1-a-b)+V[t[:,1]]*a+V[t[:,2]]*b)
    p=np.concatenate(p);k=((p-lo)/H).round().astype(int);k=k[((k>=0)&(k<sh)).all(1)];g=np.zeros(sh,bool);g[tuple(k.T)]=True;g=nd.binary_dilation(g,iterations=2)
    for ax in(0,1,2):
        pad=nd.binary_fill_holes(g.any(ax)) # noqa: only to keep the picture closed
    out=g.copy()
    for j in range(sh[1]):out[:,j]=nd.binary_fill_holes(g[:,j])
    return nd.binary_erosion(out,iterations=2)|g
far=lambda s:nd.distance_transform_edt(~s)*H-nd.distance_transform_edt(s)*H # metres outside (+) or inside (-)
def body(ob,v,t):
    me=bpy.data.meshes.new(ob);me.from_pydata(v.tolist(),[],[list(map(int,x)) for x in t]);o=bpy.data.objects.new(ob,me);bpy.context.scene.collection.objects.link(o);return o
def surface(f): # f<0 is inside
    f=nd.gaussian_filter(f,1.6);v,t,_,_=measure.marching_cubes(f,0,spacing=(H,)*3);return v+lo,t[:,::-1]
def cut(v,t,g): # keeps g<0, the edge moved on to the line
    ed=np.concatenate([t[:,[0,1]],t[:,[1,2]],t[:,[2,0]]]);import scipy.sparse as sp;AA=sp.coo_matrix((np.ones(len(ed)),(ed[:,0],ed[:,1])),(len(v),)*2).tocsr();AA=((AA+AA.T)>0).astype(float);dg=np.asarray(AA.sum(1)).ravel()
    for _ in range(4):g=np.where((abs(g)<.012)&(g>-8),.5*g+.5*(AA@np.clip(g,-.05,.05))/dg,g) # a line without teeth
    s=g<0;k=s[t].sum(1);on=t[k>=2].copy();e=np.unique(on[~s[on]])
    nb=cKDTree(v[s]);_,j=nb.query(v[e]);a=v[e];b=v[s][j];ga=g[e];gb=g[s][j];w=np.clip(ga/(ga-gb),0,1)[:,None];v=v.copy();v[e]=a+(b-a)*w;
    while True: # no two pieces may hang together by one point
        ed=np.sort(np.concatenate([on[:,[0,1]],on[:,[1,2]],on[:,[2,0]]]),1);uq,c=np.unique(ed,axis=0,return_counts=True);b=np.bincount(uq[c==1].ravel(),minlength=len(v));bad=b>2
        if not bad.any():break
        on=on[~bad[on].any(1)]
    u,i=np.unique(on,return_inverse=True);return v[u],i.reshape(-1,3)
def even(v,t,size): # woven afresh in even squares: cloth on a crooked net creases along the net
    o=body('e',v,t);m=o.modifiers.new('s','SMOOTH');m.iterations=20;m.factor=.5;bpy.context.view_layer.objects.active=o;o.select_set(True);bpy.ops.object.modifier_apply(modifier='s')
    bpy.ops.object.quadriflow_remesh(target_faces=size,use_mesh_symmetry=False,use_preserve_boundary=True,seed=1);me=o.data;vv=np.array([x.co[:] for x in me.vertices]);q=[list(x.vertices) for x in me.polygons];bpy.data.objects.remove(o);
    t=tris(q);w=body('w',vv,q);bpy.context.view_layer.objects.active=w;w.select_set(True);bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT');bpy.ops.mesh.normals_make_consistent(inside=False);bpy.ops.object.mode_set(mode='OBJECT');q=[list(x.vertices) for x in w.data.polygons];bpy.data.objects.remove(w)
    t=tris(q);n=np.cross(vv[t[:,1]]-vv[t[:,0]],vv[t[:,2]]-vv[t[:,0]]);D,j=TB.query(vv[t].mean(1));o=((vv[t].mean(1)-V[j])*n).sum()
    if o<0:q=[x[::-1] for x in q];print('turned inside out')
    return vv,q
def tris(q):return np.array([[f[0],f[a],f[a+1]] for f in q for a in range(1,len(f)-1)])
def fall(name,v,t,pin,frames,grow,bend,mass=.16,on=None):
    """hung on him: gravity, friction, a little too much cloth"""
    for o in list(bpy.data.objects):bpy.data.objects.remove(o)
    sc=bpy.context.scene;sc.gravity=(0,-9.81,0);sc.use_gravity=True;sc.frame_start=1;sc.frame_end=frames
    b=body('man',V,T);b.modifiers.new('c','COLLISION');b.collision.thickness_outer=.003;b.collision.cloth_friction=18;b.collision.damping=.6
    if on is not None:c_=body('under',*on);c_.modifiers.new('c','COLLISION');c_.collision.thickness_outer=.003;c_.collision.cloth_friction=6
    o=body(name,v,t);g=o.vertex_groups.new(name='pin')
    for i in np.where(pin>0)[0]:g.add([int(i)],float(pin[i]),'REPLACE')
    m=o.modifiers.new('cloth','CLOTH');s=m.settings;s.quality=6;s.mass=mass;s.tension_stiffness=18;s.compression_stiffness=9;s.shear_stiffness=5;s.bending_stiffness=bend;s.tension_damping=8;s.compression_damping=8;s.shear_damping=8;s.bending_damping=1.5;s.air_damping=2.5;s.shrink_min=-grow;s.shrink_max=-grow
    if pin.max()>0:s.vertex_group_mass='pin';s.pin_stiffness=20
    c=m.collision_settings;c.collision_quality=3;c.distance_min=.0035;c.use_self_collision=True;c.self_distance_min=.003;c.self_friction=4;m.point_cache.frame_end=frames
    for f in range(1,frames+1):sc.frame_set(f)
    e=o.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh();r=np.array([x.co[:] for x in e.vertices]);r=ironed(r,t);print(name,len(r),'points, moved %.0f mm on average'%(np.linalg.norm(r-v,axis=1).mean()*1000),flush=True);return r
R={}
arm=grp('Arm','Elbow','Hand','Thumb','Index','Middle','Ring','Little')
if ONLY in('','shirt'):
    A,E=J['LeftUpperArm'],J['LeftLowerArm'];ax=(E-A)/np.linalg.norm(E-A);L=np.linalg.norm(E-A);Q=np.stack([abs(X),Y,Z],-1)-A;al=Q@ax/L;ra=np.linalg.norm(Q-(al*L)[...,None]*ax,axis=-1)
    s=solid((V[:,1]>.80)&(V[:,1]<1.565)&(arm<2)&~((arm>.9)&(((np.stack([abs(V[:,0]),V[:,1],V[:,2]],1)-A)@ax/L)>1.05))&~((arm<.1)&(V[:,1]<.80)))
    t_=solid((arm<.35)&(V[:,1]>.80)&(V[:,1]<1.56));t_&=(abs(X)<.215)
    curtain=t_.copy()
    for j in range(sh[1]-2,-1,-1): # hangs straight down from his chest and shoulder blades, a little narrower at the waist
        k=curtain[:,j+1]
        if 1.02<gx[1][j]<1.24 and j%9==0:k=nd.binary_erosion(k)
        curtain[:,j]|=k
    curtain&=(Y>.78)&(Y<1.44)
    K=np.load(OUT.replace('shirt','shorts'));low=block(K['shorts'],K['shorts_t'])&(Y>.76);f=np.minimum.reduce([far(s)-.014-.018*st(.15,.75,al)*(abs(X)>.16),far(curtain)-.013,far(low)-.012]) # wider in the sleeve towards the cuff
    f=nd.gaussian_filter(f,2.5);v,t=surface(f);a=np.stack([abs(v[:,0]),v[:,1],v[:,2]],1)-A;q=a@ax/L
    n0=J['Neck'];neck=np.where(v[:,1]>1.36,(1-np.sqrt((v[:,0]/.081)**2+((v[:,2]-n0[2]-.012)/np.where(v[:,2]>n0[2]+.012,.088,.070))**2)/(1+.45*st(1.465,1.525,v[:,1])+1.5*st(1.525,1.57,v[:,1])))*.08,-9) # a round neck
    hem=.835+.012*np.cos(np.arctan2(v[:,0],v[:,2])*2) # a little longer in front and behind than at the sides
    g=np.maximum.reduce([hem-v[:,1],neck,np.where((abs(v[:,0])>.2)&(v[:,1]>1.12),(q-.74)*L,-9)]);v,t=cut(v,t,g)
    import scipy.sparse as sp;import scipy.sparse.csgraph as cg
    e=np.concatenate([t[:,[0,1]],t[:,[1,2]]]);c=cg.connected_components(sp.coo_matrix((np.ones(len(e)),(e[:,0],e[:,1])),(len(v),)*2))[1];big=np.bincount(c).argmax();k=c[t[:,0]]==big;t=t[k];u,i=np.unique(t,return_inverse=True);v,t=v[u],i.reshape(-1,3);v,q_=even(v,t,7600);t=tris(q_)
    ne=np.sort(np.array([[f[a],f[(a+1)%len(f)]] for f in q_ for a in range(len(f))]),1);uq,cn=np.unique(ne,axis=0,return_counts=True);rim=np.unique(uq[cn==1]);col=rim[(v[rim,1]>1.38)&(abs(v[rim,0])<.12)];pin=np.zeros(len(v));D=cKDTree(v[col]).query(v)[0];pin=np.clip(1.6-D/.014,0,1)
    R['shirt_v0']=v;R['shirt_t']=t;R['shirt_q']=np.array(q_,dtype=object);R['shirt']=fall('shirt',v,q_,pin,60,.012,2.2,on=(K['shorts'],K['shorts_t']))
if ONLY in('','shorts'):
    s=solid((V[:,1]>.55)&(V[:,1]<1.06)&(arm<.3));h,k=J['LeftUpperLeg'],J['LeftLowerLeg'];sl=(k[0]-h[0])/(h[1]-k[1]);c=s.copy();step=0.
    for j in range(sh[1]-2,-1,-1):
        y=gx[1][j]
        if y>.93:continue
        step+=sl*H;sft=0
        if step>=H:step-=H;sft=1
        for half in(1,-1):
            a=c[:,j+1]&((X[:,j]*half)>.012);a=np.roll(a,sft*half,0);
            if y<.86:c[:,j]|=a&((X[:,j]*half)>.014)
    for j in range(sh[1]):
        y=gx[1][j]
        if y<.835:c[abs(gx[0])<.004+.10*(.835-y),j]=False # room between the legs
    f=far(c)-.010-.012*st(.95,.62,Y);f=nd.gaussian_filter(f,2.);f=np.where((Y<.80)&(abs(X)<.003+.09*np.clip(.82-Y,0,1)),.01,f);v,t=surface(f)
    g=np.maximum(v[:,1]-.995,.605+.012*np.cos(np.arctan2(v[:,2],abs(v[:,0])-.13))-v[:,1]);v,t=cut(v,t,g);v,q_=even(v,t,5600);t=tris(q_);pin=st(.965,.985,v[:,1]);dn=np.stack([v[:,0],v[:,2]],1);v[:,[0,2]]=dn*(1-.07*st(.94,.985,v[:,1]))[:,None]
    R['shorts_v0']=v;R['shorts_t']=t;R['shorts_q']=np.array(q_,dtype=object);R['shorts']=fall('shorts',v,q_,pin,55,.012,2.6)
if ONLY in('','socks'): # pulled tight over the calf and a shin pad, a turned-down band under the knee
    v_=[];q_=[]
    for S,sg in(('Left',1),('Right',-1)):
        k,a=J[S+'LowerLeg'],J[S+'Foot'];top=k+(a-k)*.13;bot=a-[0,.006,0];u=(bot-top)/np.linalg.norm(bot-top);x=np.array([1.,0,0]);x-=u*x.dot(u);x/=np.linalg.norm(x);z=np.cross(x,u);N=44;hs=np.r_[-.004,0,.004,.012,.026,.036,.040,.044,np.linspace(.056,1,40)*np.linalg.norm(bot-top)];w=W[:,[i for i,b in enumerate(names) if b.startswith(S) and any(c in b for c in('Leg','Knee','Foot'))]].sum(1)>.5;t=T[w[T].all(1)];P=np.concatenate([V[t[:,0]]*(1-aa-bb)+V[t[:,1]]*aa+V[t[:,2]]*bb for aa in np.linspace(0,1,6) for bb in np.linspace(0,1-aa,6)]);l=(P-top)@u;px=(P-top)@x;pz=(P-top)@z;an=np.arctan2(px,pz);ra=np.hypot(px,pz);th=np.linspace(-np.pi,np.pi,N,endpoint=False);rows=[]
        for h in hs:
            g=abs(l-h)<.016;r=np.zeros(N)
            for i,t in enumerate(th):e=np.exp(-.5*(np.angle(np.exp(1j*(an[g]-t)))/.10)**2-.5*((l[g]-h)/.006)**2);r[i]=(e*ra[g]).sum()/max(e.sum(),1e-9)
            r=nd.gaussian_filter1d(r,1.0,mode='wrap');H_=np.linalg.norm(bot-top);f=h/H_;band=st(.0,.004,h)*st(.044,.038,h);pad=.0065*st(.95,.55,abs(np.angle(np.exp(1j*th))))*st(.24,.34,f)*st(.80,.68,f);turn=.004*(h<=-.001);soft_=.0012*np.sin(f*70+2.2*np.sin(th))*st(.76,.9,f)
            rows.append(top+u*max(h,.0)+np.outer((r+.0035+.0025*band+pad+soft_-turn)*np.sin(th),x)+np.outer((r+.0035+.0025*band+pad+soft_-turn)*np.cos(th),z))
        b=len(v_)*len(hs)*N;v_.append(np.concatenate(rows));m_=len(hs)
        for i in range(m_-1):
            for j in range(N):q_.append([b+i*N+j,b+(i+1)*N+j,b+(i+1)*N+(j+1)%N,b+i*N+(j+1)%N])
    v_=np.concatenate(v_);n=np.cross(V[T[:,1]]-V[T[:,0]],V[T[:,2]]-V[T[:,0]]);N_=np.zeros_like(V)
    for k in range(3):np.add.at(N_,T[:,k],n)
    N_/=np.linalg.norm(N_,axis=1,keepdims=True);C=v_.reshape(-1,N,3).mean(1).repeat(N,0);o=v_-C;o/=np.linalg.norm(o,axis=1,keepdims=True)+1e-9;grow=np.zeros(len(v_))
    for _ in range(12): # never inside him
        D,j=TB.query(v_+o*grow[:,None],k=3);gap=(((v_+o*grow[:,None])[:,None]-V[j])*N_[j]).sum(2).mean(1);grow+=np.clip(.0025-gap,0,.002)
        g=grow.reshape(-1,N);grow=nd.gaussian_filter(g,(1.2,1.2),mode=('nearest','wrap')).ravel()
    v_=v_+o*grow[:,None];R['socks']=v_;R['socks_t']=tris(q_);R['socks_q']=np.array(q_)
if ONLY in('','boots'): # a football boot moulded round his own foot: closed over the toes, a collar round the ankle, a plate that sticks out a little, studs
    v_=[];q_=[];part=[];uv=[];n0=0;H=.0025;lo=np.array([.10,-.004,-.10]);sh=(np.array([.25,.16,.40])/H).astype(int);gx=[lo[i]+H*np.arange(sh[i]) for i in range(3)];X,Y,Z=np.meshgrid(*gx,indexing='ij')
    a,b=J['LeftFoot'],J['LeftToes'];f=(b-a)*[1,0,1];f/=np.linalg.norm(f);r=np.array([f[2],0,-f[0]])
    foot=(V[:,0]>.05)&(V[:,1]<.16);t=T[foot[T].all(1)];p=np.concatenate([V[t[:,0]]*(1-aa-bb)+V[t[:,1]]*aa+V[t[:,2]]*bb for aa in np.linspace(0,1,9) for bb in np.linspace(0,1-aa,9)]);k=((p-lo)/H).round().astype(int);k=k[((k>=0)&(k<sh)).all(1)];g=np.zeros(sh,bool);g[tuple(k.T)]=True;g=nd.binary_dilation(g,iterations=1)
    for _ in(0,):
        for q in range(sh[1]):g[:,q]=nd.binary_fill_holes(g[:,q])
        for q in range(sh[2]):g[:,:,q]=nd.binary_fill_holes(g[:,:,q])
    g=far(g)<.010;g=far(g)<-.010 # the toes together
    u=(X-a[0])*f[0]+(Z-a[2])*f[2];lo_,hi=(p-a)@f@np.array(1.) if False else ((p-a*[1,0,1])@f).min(),((p-a*[1,0,1])@f).max();Lb=hi-lo_;t_=(u-lo_)/Lb;up=.011+.007*st(.80,1.02,t_);F=far(g)-.0042
    shadow=(F<.0008)&(Y>.012)&(Y<.034);foot_print=shadow.any(1)[:,None,:]&(Y>up-.0085)&(Y<up+.0045);F=np.where(Y<up,.01,F);F=np.minimum(F,far(foot_print)-.0008);v,t=surface(nd.gaussian_filter(F,.8));tt=((v-a*[1,0,1])@f-lo_)/Lb
    col=v[:,1]-(.096-.020*np.exp(-((tt-.20)/.10)**2)+.010*st(.32,.46,tt));v,t=cut(v,t,np.where(v[:,1]>.05,col,-9))
    import scipy.sparse as sp;import scipy.sparse.csgraph as cg
    e=np.concatenate([t[:,[0,1]],t[:,[1,2]]]);c=cg.connected_components(sp.coo_matrix((np.ones(len(e)),(e[:,0],e[:,1])),(len(v),)*2))[1];t=t[c[t[:,0]]==np.bincount(c).argmax()];un,i=np.unique(t,return_inverse=True);v,t=v[un],i.reshape(-1,3);v,q0=even(v,t,2600);v=ironed(v,q0,8)
    cy=.04
    for sg in(1,-1):
        vv=v*[sg,1,1];qq=[x if sg>0 else x[::-1] for x in q0];v_.append(vv);q_+=[[n0+z for z in x] for x in qq];part+=[0]*len(qq);n0+=len(vv);tu=((v-a*[1,0,1])@f-lo_)/Lb;uv+=np.stack([tu,v[:,1]],1).tolist()
        for t0,c_ in((.10,-.020),(.10,.018),(.24,-.021),(.24,.021),(.60,-.030),(.63,.028),(.74,-.036),(.78,.030),(.87,-.018),(.89,.012)):
            pp=a*[1,0,1]+f*(lo_+Lb*t0)+r*c_;h0=.011+.007*st(.80,1.02,t0)-.0065;ring=[];kk=8
            for h,rd in((h0,.0085),(max(h0-.0125,.0005) if h0>.013 else -.006,.0055)):ring+=[(pp*[1,0,1]+f*rd*np.cos(w_)*1.25+r*rd*np.sin(w_)+[0,h,0])*[sg,1,1] for w_ in np.linspace(0,2*np.pi,kk,endpoint=False)]
            q2=[[n0+j,n0+(j+1)%kk,n0+kk+(j+1)%kk,n0+kk+j] for j in range(kk)]+[[n0+kk+j for j in range(kk)]];w3=np.array(ring);c0=w3.mean(0);x=np.array(q2[0])-n0;nn=np.cross(w3[x[1]]-w3[x[0]],w3[x[2]]-w3[x[0]])
            if nn@(w3[x].mean(0)-c0)<0:q2=[z[::-1] for z in q2]
            v_.append(w3);q_+=q2;part+=[1]*len(q2);n0+=len(w3);uv+=[[t0,.0]]*len(w3)
    R['boots']=np.concatenate(v_);R['boots_t']=tris(q_);R['boots_q']=np.array(q_,dtype=object);R['boots_part']=np.array(part);R['boots_uv']=np.array(uv);print('boots',len(R['boots_t']),R['boots'].min(0),R['boots'].max(0))
np.savez_compressed(OUT,**R)
