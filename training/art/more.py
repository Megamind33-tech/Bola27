# Sixteen more men beside the twenty-four of rocket.py and faces.py (Microsoft Rocketbox, MIT). Every head of Rocketbox has its picture laid out alike, so the face of one (its shape and its photograph) can be set on the skull and the hair of another:
# those who came with a helmet or a cap get a head of hair. Also says where hair grows (blue of heads_normal: the strands of short hair, see locks.gdshader).
# 1 <python with bpy> more.py shapes <Microsoft-Rocketbox> <work>    2 <python> more.py make <Microsoft-Rocketbox> <work> <assets/men>   3 import, tools/heads.gd -- <work>/more.json more, then <python> more.py order - <work> <assets/men>
# <work> is the folder of faces.py, which has to have run.
import sys,os,glob,json,struct,numpy as np
what,R,W=sys.argv[1:4];folder=lambda h:os.path.dirname(os.path.dirname(sorted(glob.glob(R+f'/Assets/Avatars/*/*/Textures/{h}_head_color.tga'))[0]))
# name, whose face, whose skull (one of the twenty-four), whose scalp in the picture, the whole head is his own, another skin (cheeks)
MEN=[('n24','m015','m016','m015',1,0),('n25','m010','m025','m010',1,0),('n26','sm005','m016','sm005',1,0),('n27','sm004','m016','sm004',0,0),('n28','sm002','m007','sm002',0,0),('n29','m173','m005','m005',0,0),('n30','m220','m176','m220',0,0),('n31','m112','m006','m112',1,0),
 ('n32','m022','m008','m008',0,0),('n33','m204','m007','m007',0,0),('n34','m023','m007','sm002',0,0),('n35','m251','m013','m013',0,0),('n36','m250','m016','m015',0,0),('n37','m024','m016','sm005',0,(104,68,50)),('n38','m020','m025','m300',0,(122,82,61)),('n39','m002','m025','sm004',0,0)]
OLD='m007 m301 m016 m019 m300 m026 m006 m027 m008 m176 m013 m001 m025 m011 m021 m024 m175 m014 m005 m017 m020 m003 m002 m106'.split();LIGHT={'m019','m106'} # fair or grey hair is no darker than skin
def dense(a,b,much):
    x=np.linspace(0,1,2049);d=np.where((x>a)&(x<b),much,(1-much*(b-a))/(1-b+a));k=np.exp(-.5*(np.arange(-160,161)/45)**2);d=np.convolve(np.pad(d,160,'edge'),k/k.sum(),'valid');c=np.concatenate([[0],np.cumsum((d[1:]+d[:-1])/2)]);return x,c/c[-1]
U,V=dense(.32,.68,1.55),dense(.13,.50,1.5);to=lambda uv:np.stack([np.interp(uv[:,0],*U),np.interp(uv[:,1],*V)],1);fro=lambda uv:np.stack([np.interp(uv[:,0],U[1],U[0]),np.interp(uv[:,1],V[1],V[0])],1) # as in faces.py
lin=lambda x:np.where(x<.04045,x/12.92,((x+.055)/1.055)**2.4);gam=lambda x:np.where(x<.0031308,x*12.92,1.055*np.maximum(x,1e-9)**(1/2.4)-.055)
st=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
head_hair=lambda P:np.maximum(st(1.700,1.722,P[:,1]+np.maximum(0,.05-P[:,2])*.6),st(.01,-.02,P[:,2])*st(1.60,1.63,P[:,1])) # by the shape of his head: up, towards his face
def shapes():
    import bpy
    for h in dict.fromkeys(q[1] for q in MEN):
        bpy.ops.wm.read_factory_settings(use_empty=True);d=folder(h);bpy.ops.import_scene.fbx(filepath=d+'/Export/'+os.path.basename(d)+'.fbx');o=max((o for o in bpy.data.objects if o.type=='MESH'),key=lambda q:len(q.data.vertices));me=o.data;M=np.array(o.matrix_world);uv=me.uv_layers[0].data
        seen=dict.fromkeys((me.loops[l].vertex_index,tuple(np.round(uv[l].uv,5))) for p in me.polygons if 'head' in me.materials[p.material_index].name for l in p.loop_indices);ix=np.array([k[0] for k in seen]);P=np.array([v.co for v in me.vertices]);np.savez(W+f'/{h}.npz',p=(np.c_[P,np.ones(len(P))]@M.T)[ix][:,:3],uv=np.array([k[1] for k in seen]));print(h,len(ix))
def read(path):
    b=open(path,'rb').read();n=struct.unpack('<I',b[12:16])[0];return json.loads(b[20:20+n]),b[28+n:]
KIND={5126:('<f4',4),5123:('<u2',2),5121:('<u1',1),5125:('<u4',4)};WIDE={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}
def take(g,b,i):
    a=g['accessors'][i];v=g['bufferViews'][a['bufferView']];assert 'byteStride' not in v;t,_=KIND[a['componentType']];return np.frombuffer(b,t,a['count']*WIDE[a['type']],v.get('byteOffset',0)+a.get('byteOffset',0)).reshape(a['count'],-1)
def face_mask(u,v,whole): # 1 where the picture is his own: brow to neck, between the ears
    half=np.interp(v,[0,.20,.27,.35,.39,.45,1],[.16,.165,.155,.155,.24,.5,.5]);side=1-st(half-.022,half+.022,np.abs(u-.5));return side*st(.195,.235,v) if not whole else np.ones_like(u)
def call(q):return work(q)
def make():
    from PIL import Image;import scipy.ndimage as nd;from scipy.interpolate import LinearNDInterpolator;from scipy.spatial import cKDTree
    OUT=sys.argv[4];pic=lambda p:np.asarray(Image.open(p).convert('RGB')).astype(np.float32)/255
    def bend(c,n):
        m=n*2;t=(np.arange(m)+.5)/m;u=np.interp(t,U[1],U[0])*c.shape[1]-.5;v=np.interp(t,V[1],V[0])*c.shape[0]-.5;g_=np.meshgrid(v,u,indexing='ij');o=np.stack([nd.map_coordinates(c[...,k],g_,order=1,mode='nearest') for k in range(c.shape[2])],-1);return o.reshape(n,2,n,2,-1).mean((1,3))
    lum=lambda x:x@np.array([.3,.59,.11],np.float32);K=pic(OUT+'/kit_color.png');sk=(K[...,0]-K[...,2])/np.maximum(K[...,0],.02)>.34;base=np.median(lin(K[sk]),0);part=lambda L,a,b,d,e:L[int(a*len(L)):int(b*len(L)),int(d*len(L)):int(e*len(L))].reshape(-1,3)
    g,b=read(OUT+'/men.glb');mesh={m['name']:m for m in g['meshes']};moves=dict(np.load(W+'/moves.npz'));cols=[];nors=[];tones=[];tint=[];news={};keep={};out={}
    y,x=(np.mgrid[:2048,:2048]+.5)/2048
    def grows(uv,hair,c,light,n=512): # where on the picture hair is: the region by the shape of his head, the amount by the colour
        m=cKDTree(uv[uv[:,1]<.6]);gy,gx=(np.mgrid[:n,:n]+.5)/n;q=np.c_[gx.ravel(),gy.ravel()];d,j=m.query(q,k=3);w=1/(d+1e-4)**2;r=((hair[uv[:,1]<.6][j]*w).sum(1)/w.sum(1)).reshape(n,n);q=lin(np.asarray(Image.fromarray((np.clip(c,0,1)*255).astype(np.uint8)).resize((n,n),Image.BOX)).astype(np.float32)/255);l=lum(q)
        skin=np.median(l[int(.34*n):int(.44*n),int(.44*n):int(.56*n)]);a=1-st(.25,.85,l/skin)
        if light:z=gam(nd.gaussian_filter(q,(2,2,0)));a=np.maximum(st(.84,.74,z[...,2]/np.maximum(z[...,1],.01)),1-st(.12,.24,(z[...,0]-z[...,2])/np.maximum(z[...,0],.01)))*(1-st(.22,.34,gy-.2*st(.20,.38,abs(gx-.5))))
        return r,nd.gaussian_filter(a,3.)
    def dye(C,z,light): # the colour of his hair
        q=C.reshape(512,2,512,2,3).mean((1,3))[z>.8];q=q if len(q)>50 else np.full((60,3),.1);l=lum(q);a,b_=np.percentile(l,(15,50) if light else (12,45));return q[(l>=a)&(l<=b_)].mean(0)
    fine=lambda x:np.asarray(x,np.float32)
    def one(spec):
        name,a,body,scalp,whole,skin=spec;cols,nors,tones,tint,news,keep,out=[],[],[],[],{},{},{}
        T=lambda h:folder(h)+'/Textures/'+h;c=pic(T(a)+'_head_color.tga');n=pic(T(a)+'_head_normal.tga');s=pic(T(a)+'_head_specular.tga') if os.path.exists(T(a)+'_head_specular.tga') else np.full_like(c,.1);L=lin(c)
        cheek=np.median(np.concatenate([part(L,.30,.34,.40,.44),part(L,.30,.34,.56,.60)]),0)
        if a=='m112': # he has been at work: washed
            w=nd.gaussian_filter(((y>.19)&(y<.345)&(abs(x-.5)<.145)&~((abs(y-.283)<.02)&(abs(abs(x-.5)-.065)<.045))).astype(np.float32),14)[...,None];far=np.stack([nd.gaussian_filter(L[...,k],22) for k in range(3)],-1);L=fine(L*(1-w)+w*L*np.clip(np.array([.47,.25,.17])*.95/far,.6,2.6))
        def dyed(L,cheek,t): # another skin, with every pore and hair of his own (faces.py)
            w=np.ones((2048,2048),np.float32);w[int(.60*2048):,:int(.15*2048)]=0;w[int(.78*2048):,:int(.36*2048)]=0;w=nd.gaussian_filter(w,3)[...,None];q=np.log(np.maximum(L,.002)/cheek);l=(q*[.3,.59,.11]).sum(-1,keepdims=True);far=np.where(l>0,l*.95,l*1.05);return fine(L*(1-w)+t*np.exp(np.clip(far+(q-l)*.5,-6,.9))*w)
        if skin:t=lin(np.array(skin)/255.);L=dyed(L,cheek,t);cheek=t
        if scalp!=a or not whole:
            c2=pic(T(scalp)+'_head_color.tga');n2=pic(T(scalp)+'_head_normal.tga');L2=lin(c2);s2=pic(T(scalp)+'_head_specular.tga');M=face_mask(x,y,False) if scalp!=a else np.ones_like(x);none=np.asarray(Image.fromarray((nd.binary_dilation(nd.binary_opening(c[::4,::4].sum(-1)<.03,iterations=7),iterations=9)*255).astype(np.uint8)).resize((2048,2048),Image.BILINEAR))/255.;M=np.where(y>.60,0,M*(1-nd.gaussian_filter(none,8)*(y>.2)*(abs(x-.5)>.1))*(1-st(.455,.485,y)*(a in('m023','m204'))))
            f1,f2=np.median(part(L,.235,.262,.44,.56),0),np.median(part(L2,.235,.262,.44,.56),0);l2=lum(L2)/lum(f2);w=st(.10,.5,l2)[...,None];L2=L2*(f1/f2*w+(1-w)*np.clip(f1/f2,.5,1.)**.6);M=fine(M)[...,None];L=L*M+L2*(1-M);n=n*M+n2*(1-M);s=s*M+s2*(1-M)
        low=pic(T(body)+'_head_color.tga');w=((y>.62)&(x<.15)|(y>.80)&(x<.40)).astype(np.float32)[...,None];L=fine(L*(1-w)+lin(low)*w) # eyes and mouth as his mesh wants them
        c=fine(gam(L));d=gam(nd.gaussian_filter(L,(1.2,1.2,0)));c=np.clip(c+(c-d)*.35,0,1);neck=np.concatenate([part(L,.335,.365,.42,.455),part(L,.335,.365,.545,.58)]);tones.append((np.median(neck,0)/base).round(3).tolist())
        C=bend(c,1024);m=bend(np.concatenate([n[...,:2],s.mean(-1,keepdims=True)],-1),512);m[...,2]=np.clip(m[...,2]*2.2,0,1);cols.append(C)
        # the shape: the skull of the one, moved to where the face of the other is at the same place of the picture
        A=dict(np.load(W+f'/{a}.npz'));D=dict(np.load(W+f'/{body}.npz'));pu=lambda q:q['uv']*[1,-1]+[0,1]
        fa,fd=[LinearNDInterpolator(pu(q)[pu(q)[:,1]<.56],q['p'][pu(q)[:,1]<.56]) for q in(A,D)]
        for lod in '012':
            k=f'Head_{body}_{lod}';p=mesh[k]['primitives'][0];at=p['attributes'];P=take(g,b,at['POSITION']);N=take(g,b,at['NORMAL']);uv=fro(take(g,b,at['TEXCOORD_0']));I=take(g,b,p['indices']).ravel();col=head_hair(take(g,b,at['POSITION']))
            du=pu(D);d,j=cKDTree(du).query(uv);ok=(d<1e-3)&(D['p'][j][:,2]>1.60);X=np.linalg.lstsq(np.c_[D['p'][j][ok],np.ones(ok.sum())],P[ok],rcond=None)[0][:3]
            on=uv[:,1]<.56;mv=np.nan_to_num(fa(uv)-fd(uv));w=face_mask(uv[:,0],uv[:,1],False);high=D['p'][j][:,2]
            if whole:w=np.maximum(w,st(1.60,1.66,high))
            else:w=w*st(1.585,1.63,high)
            mv=mv*(w*on)[:,None];far=np.linalg.norm(mv,axis=1);mv*=(np.minimum(far,.02)/np.maximum(far,1e-9))[:,None]
            i=np.nonzero(on)[0];tr=cKDTree(P[i]);d,jj=tr.query(P,k=12);ww=np.exp(-(d/.004)**2)+1e-9;ww/=ww.sum(1,keepdims=True);soft=(mv[i][jj]*ww[...,None]).sum(1);mv=soft # smooth, and the eyes, the teeth and the tongue go along with what is round them
            e=uv[:,1]>.80;ex=e&(uv[:,0]>.15)&(uv[:,0]<.40)
            for side in(-1,1):
                q=ex&(np.sign(P[:,0])==side)
                if q.any():near=np.argsort(np.linalg.norm(P[i]-P[q].mean(0),axis=1))[:60 if lod=='0' else 30];mv[q]=mv[i][near].mean(0) # an eyeball stays round
            in_=(~on)&~ex
            if in_.any():near=np.argsort(np.linalg.norm(P[i]-P[in_].mean(0),axis=1))[:80 if lod=='0' else 40];mv[in_]=mv[i][near].mean(0)
            Q=(P+mv@X).astype('<f4');key={};ids=np.array([key.setdefault(tuple(r),len(key)) for r in P.round(6)])
            def normals(Z):
                t=np.cross(Z[I[1::3]]-Z[I[0::3]],Z[I[2::3]]-Z[I[0::3]]);o=np.zeros((len(key),3))
                for h_ in range(3):np.add.at(o,ids[I[h_::3]],t)
                return (o/np.maximum(np.linalg.norm(o,axis=1,keepdims=True),1e-20))[ids]
            N2=N+normals(Q)-normals(P);N2=(N2/np.linalg.norm(N2,axis=1,keepdims=True)).astype('<f4');nm=f'Head_{name}_{lod}';news[nm]=(k,Q,N2);keep['p_'+nm]=Q;keep['u_'+nm]=take(g,b,at['TEXCOORD_0']);out[nm]=moves[k]
            if lod=='0':r,hm=grows(take(g,b,at['TEXCOORD_0']),col,C,False);print(name,a,'on',body,'moved up to mm',round(float(np.linalg.norm(mv,axis=1).max()*1000),1),'tone',tones[-1],flush=True)
        tint.append(dye(C,r*hm,False));m[...,2]=r*hm*(name not in('n24','n31','n36'));nors.append(m);return cols,nors,tones,tint,news,keep,out
    global work;work=one
    with __import__('multiprocessing').get_context('fork').Pool(4) as pool:
        for c_,n_,t_,d_,w_,k_,o_ in pool.map(call,MEN):cols+=c_;nors+=n_;tones+=t_;tint+=d_;news.update(w_);keep.update(k_);out.update(o_)
    sheet=lambda a:np.concatenate([np.concatenate(a[i*4:i*4+4],1) for i in range(4)],0);save=lambda f,x:Image.fromarray((np.clip(x,0,1)*255+.5).astype(np.uint8)).save(OUT+'/'+f,quality=94,subsampling=0);save('more_color.jpg',sheet(cols));save('more_normal.jpg',sheet(nors))
    print('const MORE := ['+', '.join('Vector3(%g, %g, %g)'%tuple(t) for t in tones)+']')
    N=pic(OUT+'/heads_normal.jpg');C=pic(OUT+'/heads_color.jpg')
    old=[]
    for i,h in enumerate(OLD):
        at=mesh[f'Head_{h}_0']['primitives'][0]['attributes'];yy,xx=i//6,i%6;r,hm=grows(take(g,b,at['TEXCOORD_0']),head_hair(take(g,b,at['POSITION'])),C[yy*1024:yy*1024+1024,xx*1024:xx*1024+1024],h in LIGHT);z=N[yy*512:yy*512+512,xx*512:xx*512+512,2];z[:]=r*hm;old.append(dye(C[yy*1024:yy*1024+1024,xx*1024:xx*1024+1024],z,h in LIGHT))
    save('heads_normal.jpg',N);print('const DYE := ['+', '.join('Color(%.3f, %.3f, %.3f)'%tuple(t) for t in old+tint)+']')
    # the new heads in a file of their own, on the same skeleton
    h=json.loads(json.dumps(g));blob=bytearray();acc=[];views=[];seen={}
    def put(x,like):
        while len(blob)%4:blob.append(0)
        a=dict(like);a.pop('byteOffset',0);a['bufferView']=len(views);a['count']=len(x)
        if 'min' in a:a['min'],a['max']=x.min(0).tolist(),x.max(0).tolist()
        v={'buffer':0,'byteLength':x.nbytes,'byteOffset':len(blob)};blob.extend(x.tobytes());views.append(v);acc.append(a);return len(acc)-1
    def same(i):
        if i not in seen:seen[i]=put(take(g,b,i),g['accessors'][i])
        return seen[i]
    h['meshes']=[];node=next(q for q in g['nodes'] if q.get('mesh')==next(i for i,m in enumerate(g['meshes']) if m['name']=='Head_m016_0'));gone={i for i,q in enumerate(g['nodes']) if 'mesh' in q};new={};h['nodes']=[]
    for i,q in enumerate(g['nodes']):
        if i not in gone:new[i]=len(h['nodes']);h['nodes'].append(dict(q))
    for q in h['nodes']:
        if 'children' in q:
            q['children']=[new[i] for i in q['children'] if i not in gone]
            if not q['children']:del q['children']
    root=next((i for i,q in enumerate(g['nodes']) if gone&set(q.get('children',[]))),None);extra=[]
    for nm,(k,Q,N2) in news.items():
        p=json.loads(json.dumps(mesh[k]['primitives'][0]));at=p['attributes'];p['attributes']={q:put(Q,g['accessors'][i]) if q=='POSITION' else put(N2,g['accessors'][i]) if q=='NORMAL' else same(i) for q,i in at.items()};p['indices']=same(p['indices']);p.pop('material',0);h['meshes'].append({'name':nm,'primitives':[p]});n_=dict(node,name=nm,mesh=len(h['meshes'])-1);h['nodes'].append(n_);extra.append(len(h['nodes'])-1)
    if root is not None:h['nodes'][new[root]].setdefault('children',[]).extend(extra)
    for s_ in h['scenes']:s_['nodes']=[new[i] for i in s_['nodes'] if i not in gone]+(extra if root is None else [])
    s_=h['skins'][0];s_['joints']=[new[i] for i in s_['joints']];s_['inverseBindMatrices']=same(s_['inverseBindMatrices'])
    if 'skeleton' in s_:s_['skeleton']=new[s_['skeleton']]
    h['accessors']=acc;h['bufferViews']=views;h['buffers']=[{'byteLength':len(blob)}];j=json.dumps(h,separators=(',',':')).encode();j+=b' '*(-len(j)%4)
    while len(blob)%4:blob.append(0)
    open(OUT+'/more.glb','wb').write(struct.pack('<III',0x46546C67,2,28+len(j)+len(blob))+struct.pack('<II',len(j),0x4E4F534A)+j+struct.pack('<II',len(blob),0x004E4942)+blob);np.savez(W+'/moves2.npz',step=moves['step'],**out,**keep);print('MB %.1f'%(len(blob)/1e6))
def order(): # see faces.py
    from scipy.spatial import cKDTree
    OUT=sys.argv[4];f=dict(np.load(W+'/moves2.npz'));g=json.load(open(W+'/more.json'));names=sorted(g);far=0;out=[]
    for k in names:
        q=np.c_[np.array(g[k][0])*20,np.array(g[k][1])];d,j=cKDTree(np.c_[f['p_'+k]*20,f['u_'+k]]).query(q);far=max(far,d.max());D=f[k][j].transpose(1,0,2);out.append(np.concatenate([D,np.zeros((4,D.shape[1],1),np.int8)],-1).tobytes())
    head=json.dumps({'step':float(f['step']),'heads':{k:len(g[k][0]) for k in names}},separators=(',',':')).encode();head+=b' '*(-len(head)%4);open(OUT+'/more.bin','wb').write(struct.pack('<I',len(head))+head+b''.join(out));print('furthest from its like',far)
{'shapes':shapes,'make':make,'order':order}[what]()
