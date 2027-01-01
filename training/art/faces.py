# Faces that live: real face shapes (the 52 of Rocketbox's own facial models) carried to every head, more of the picture given to the face, the oil of the skin, brown men from their own photograph instead of a tint.
# 1 <python with bpy> faces.py shapes <Microsoft-Rocketbox> <work>     2 <python> faces.py make <Microsoft-Rocketbox> <work> <assets/men> [men.glb before]     3 import, tools/heads.gd -- <work>/heads.json, then <python> faces.py order - <work> <assets/men>
import sys,os,glob,json,struct,numpy as np
HEADS='m007 m301 m016 m019 m300 m026 m006 m027 m008 m176 m013 m001 m025 m011 m021 m024 m175 m014 m005 m017 m020 m003 m002 m106'.split()
what,R,W=sys.argv[1:4];folder=lambda h:os.path.dirname(os.path.dirname(sorted(glob.glob(R+f'/Assets/Avatars/*/*/Textures/{h}_head_color.tga'))[0]))
def shapes():
    import bpy;bpy.ops.wm.read_factory_settings(use_empty=True)
    def grab(path):
        was=set(bpy.data.objects);bpy.ops.import_scene.fbx(filepath=path);new=set(bpy.data.objects)-was;o=max((o for o in new if o.type=='MESH'),key=lambda q:len(q.data.vertices));me=o.data;M=np.array(o.matrix_world);uv=me.uv_layers[0].data
        seen=dict.fromkeys((me.loops[l].vertex_index,tuple(np.round(uv[l].uv,5))) for p in me.polygons if 'head' in me.materials[p.material_index].name for l in p.loop_indices);ix=np.array([k[0] for k in seen]);P=np.array([v.co for v in me.vertices]);r=dict(uv=np.array([k[1] for k in seen]),p=(P@M[:3,:3].T+M[:3,3])[ix])
        if me.shape_keys:
            for k in me.shape_keys.key_blocks[1:]:
                if k.name.startswith(('AK','AU_12_Lip','HB_07','AU_06_Ch','AU_10','AU_25','AU_27','AU_20','AU_13_Ch')):q=np.empty(P.size);k.data.foreach_get('co',q);r[k.name.split('_')[2]]=((q.reshape(-1,3)-P)@M[:3,:3].T)[ix]
        for x in new:bpy.data.objects.remove(x)
        return r
    d=folder('m301')+'/Export/';np.savez(W+'/shapes.npz',**grab(glob.glob(d+'*_facial.fbx')[0]))
    for h in HEADS:d=folder(h);np.savez(W+f'/{h}.npz',**grab(d+'/Export/'+os.path.basename(d)+'.fbx'))
# What he can do with his face, each made of the real ones. Moved by at most 127 steps of STEP metres.
DO=[{'EyeBlinkLeft':1,'EyeBlinkRight':1},
    {'MouthSmile':1.25,'LipCornerPuller':.45,'JawOpen':.62,'CheekRaiser':.55,'CheekSquintLeft':.3,'CheekSquintRight':.3,'BrowInnerUp':.25,'BrowOuterUpLeft':.35,'BrowOuterUpRight':.35,'EyeSquintLeft':.3,'EyeSquintRight':.3},
    {'MouthSmile':.95,'LipCornerPuller':.4,'CheekRaiser':.3,'CheekSquintLeft':.3,'CheekSquintRight':.3,'EyeSquintLeft':.25,'EyeSquintRight':.25},
    {'BrowDownLeft':1,'BrowDownRight':1,'NoseSneerLeft':.55,'NoseSneerRight':.55,'EyeSquintLeft':.45,'EyeSquintRight':.45,'MouthPressLeft':.5,'MouthPressRight':.5,'MouthFrownLeft':.3,'MouthFrownRight':.3,'JawForward':.3}]
STEP=.00036
# The face gets more of the picture, hair and neck less. u, v from the top left.
def dense(a,b,much):
    x=np.linspace(0,1,2049);d=np.where((x>a)&(x<b),much,(1-much*(b-a))/(1-b+a));k=np.exp(-.5*(np.arange(-160,161)/45)**2);d=np.convolve(np.pad(d,160,'edge'),k/k.sum(),'valid');c=np.concatenate([[0],np.cumsum((d[1:]+d[:-1])/2)]);return x,c/c[-1]
U,V=dense(.32,.68,1.55),dense(.13,.50,1.5);to=lambda uv:np.stack([np.interp(uv[:,0],*U),np.interp(uv[:,1],*V)],1)
lin=lambda x:np.where(x<.04045,x/12.92,((x+.055)/1.055)**2.4);gam=lambda x:np.where(x<.0031308,x*12.92,1.055*np.maximum(x,1e-9)**(1/2.4)-.055)
BROWN={'m301':(128,86,65),'m175':(108,74,58),'m176':(156,110,84),'m001':(158,113,86),'m026':(140,95,72),'m007':(112,77,58)} # the cheeks of these
def make():
    from PIL import Image;import scipy.ndimage as nd;from scipy.spatial import cKDTree
    OUT=sys.argv[4];src=sys.argv[5] if len(sys.argv)>5 else OUT+'/men.glb'
    def bend(c,n): # picture (2048) as the new layout wants it, n wide, averaged
        m=n*2;t=(np.arange(m)+.5)/m;u=np.interp(t,U[1],U[0])*c.shape[1]-.5;v=np.interp(t,V[1],V[0])*c.shape[0]-.5;g=np.meshgrid(v,u,indexing='ij');o=np.stack([nd.map_coordinates(c[...,k],g,order=1,mode='nearest') for k in range(c.shape[2])],-1);return o.reshape(n,2,n,2,-1).mean((1,3))
    pic=lambda p:np.asarray(Image.open(p).convert('RGB')).astype(np.float32)/255;cols=[];nors=[];tones=[];K=np.asarray(Image.open(OUT+'/kit_color.png').convert('RGB')).astype(np.float32)/255;sk=(K[...,0]-K[...,2])/np.maximum(K[...,0],.02)>.34;base=np.median(lin(K[sk]),0)
    for h in HEADS:
        T=folder(h)+'/Textures/'+h;c=pic(T+'_head_color.tga');n=pic(T+'_head_normal.tga');s=pic(T+'_head_specular.tga')
        if h=='m011':k=c.shape[0];a=int(.655*k);c=c.copy();c[a:int(.76*k),int(.22*k):int(.78*k)]=nd.gaussian_filter(c[int(.6*k):a,int(.22*k):int(.78*k)],(6,6,0)).mean(0)
        k=c.shape[0];L=lin(c);part=lambda a,b,d,e:L[int(a*k):int(b*k),int(d*k):int(e*k)].reshape(-1,3);cheek=np.median(np.concatenate([part(.30,.34,.40,.44),part(.30,.34,.56,.60)]),0)
        if h in BROWN:
            w=np.ones((k,k),np.float32);w[int(.60*k):,:int(.15*k)]=0;w[int(.78*k):,:int(.36*k)]=0;w=nd.gaussian_filter(w,3)[...,None];t=lin(np.array(BROWN[h])/255.);q=np.log(np.maximum(L,.002)/cheek);l=(q*[.3,.59,.11]).sum(-1,keepdims=True);far=np.where(l>0,l*.95,l*1.05);L=L*(1-w)+t*np.exp(np.clip(far+(q-l)*.5,-6,.9))*w;c=gam(L).astype(np.float32)
        d=gam(nd.gaussian_filter(lin(c),(1.2,1.2,0)));c=np.clip(c+(c-d)*.35,0,1) # what the lens softened
        neck=np.concatenate([part(.335,.365,.42,.455),part(.335,.365,.545,.58)]);tones.append((np.median(neck,0)/base).round(3).tolist());cols.append(bend(c,1024));m=bend(np.concatenate([n[...,:2],s.mean(-1,keepdims=True)],-1),512);m[...,2]=np.clip(m[...,2]*2.2,0,1);nors.append(m);print(h,'cheek',(gam(np.median(np.concatenate([part(.30,.34,.40,.44),part(.30,.34,.56,.60)]),0))*255).round(),'oil',round(float(m[150:330,330:700,2].mean()),2),flush=True)
    sheet=lambda a:np.concatenate([np.concatenate(a[i*6:i*6+6],1) for i in range(4)],0)
    for f,x in(('heads_color.jpg',sheet(cols)),('heads_normal.jpg',sheet(nors))):Image.fromarray((np.clip(x,0,1)*255+.5).astype(np.uint8)).save(OUT+'/'+f,quality=94,subsampling=0)
    print('const TONES := ['+', '.join('Vector3(%g, %g, %g)'%tuple(t) for t in tones)+']')
    b=open(src,'rb').read();n=struct.unpack('<I',b[12:16])[0];g=json.loads(b[20:20+n]);at=28+n;B=bytearray(b);keep={};f=dict(np.load(W+'/shapes.npz'));out={};fu=f['uv']*[1,-1]+[0,1]
    sh=np.stack([sum(f[k]*v for k,v in d.items()) for d in DO],1);tree=cKDTree(fu)
    for m in g['meshes']:
        if not m['name'].startswith('Head_'):continue
        _,h,lod=m['name'].split('_');A=m['primitives'][0]['attributes'];get=lambda i:(lambda a,v:(np.frombuffer(b,'<f4',a['count']*(3 if a['type']=='VEC3' else 2),at+v.get('byteOffset',0)+a.get('byteOffset',0)).reshape(a['count'],-1),at+v.get('byteOffset',0)+a.get('byteOffset',0),v.get('byteStride')))(g['accessors'][i],g['bufferViews'][g['accessors'][i]['bufferView']])
        P,_,_=get(A['POSITION']);uv,o,st=get(A['TEXCOORD_0']);assert not st or st==8;q=np.load(W+f'/{h}.npz');qu=q['uv']*[1,-1]+[0,1];hp=q['p'] # he himself, for the size and turn of things
        d,j=cKDTree(qu).query(uv);ok=(d<1e-3)&(hp[j][:,2]>1.60);X=np.c_[hp[j][ok],np.ones(ok.sum())];M=np.linalg.lstsq(X,P[ok],rcond=None)[0];
        d,j=tree.query(uv,k=4);w=1/(d+2e-4)**2;w*=(d<.03);z=w.sum(1,keepdims=True);w=np.where(z>0,w/np.maximum(z,1e-9),0);D=(sh[j]*w[...,None,None]).sum(1);D[uv[:,1]>.62]=sh[j[uv[:,1]>.62,0]]
        hi=np.linalg.norm(D,axis=-1).max(0);D=D@M[:3];scale=np.linalg.norm(M[0]);out[m['name']]=np.clip(np.round(D/scale/STEP),-127,127).astype(np.int8)
        if lod=='0':print(m['name'],'fits',np.abs(X@M-P[ok]).max().round(5),'of',scale.round(3),'moves mm',(hi*1000).round(1))
        keep['p_'+m['name']]=P;keep['u_'+m['name']]=to(uv);B[o:o+uv.nbytes]=to(uv).astype('<f4').tobytes()
    open(OUT+'/men.glb','wb').write(B);np.savez(W+'/moves.npz',step=STEP*float(scale),**out,**keep)
    e=lambda u,v:to(np.array([[u,v]]))[0].round(4);print('eyes from',e(.195,.83),'to',e(.36,1),'middle',e(.262,.931),'iris edge',e(.2795,.931),e(.262,.9485),'teeth end',e(.14,.62))
def order(): # the engine splits some corners when it reads the heads: the same list in its own order
    from scipy.spatial import cKDTree
    OUT=sys.argv[4];f=dict(np.load(W+'/moves.npz'));g=json.load(open(W+'/heads.json'));names=sorted(g);far=0;out=[]
    for k in names:
        q=np.c_[np.array(g[k][0])*20,np.array(g[k][1])];d,j=cKDTree(np.c_[f['p_'+k]*20,f['u_'+k]]).query(q);far=max(far,d.max());D=f[k][j].transpose(1,0,2);out.append(np.concatenate([D,np.zeros((4,D.shape[1],1),np.int8)],-1).tobytes())
    head=json.dumps({'step':float(f['step']),'heads':{k:len(g[k][0]) for k in names}},separators=(',',':')).encode();head+=b' '*(-len(head)%4);open(OUT+'/faces.bin','wb').write(struct.pack('<I',len(head))+head+b''.join(out));print('furthest from its like',far)
{'shapes':shapes,'make':make,'order':order}[what]()
