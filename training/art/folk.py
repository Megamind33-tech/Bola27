# The people round the court, in three dimensions, from Microsoft Rocketbox (MIT): sixteen in everyday clothes, each cut down to a few hundred corners, with five recorded movements kept as
# the place of every corner in every picture (the game reads them from a texture). <python with bpy> folk.py bake <folder with a/ and m/> <work> <which>   then   folk.py pack <work> <assets/folk>
# folk.bin: corners of each person, then their UV + dye, triangles; folk_moves.bin: half floats, x y z and the way the corner looks.
import sys,os,glob,math,json
import numpy as np
WHO=['Male_Adult_%02d'%i for i in (1,2,3,7,9,12,16,18)]+['Female_Adult_%02d'%i for i in (1,2,3,4,8,9,12,13)]
FRAMES=32;TRIS=820
MOVES=[('idle_neutral_02',4.2),('idle_waiting_01',4.2),('claphands_0',1.5),('cheer_0',2.6),('sit_chair_',4.2)] # seconds of each
if sys.argv[1]=='bake':
    import bpy
    from mathutils import Matrix
    from PIL import Image
    IN,OUT,K=sys.argv[2],sys.argv[3],int(sys.argv[4]);p=WHO[K];g='f' if p[0]=='F' else 'm';bpy.ops.wm.read_factory_settings(use_empty=True);D=bpy.data;sc=bpy.context.scene
    def bring(f):was=set(D.objects);bpy.ops.import_scene.fbx(filepath=f);return [o for o in D.objects if o not in was]
    new=bring(f'{IN}/a/{p}__{p}.fbx');arm=[o for o in new if o.type=='ARMATURE'][0];arm.animation_data_clear()
    for b in arm.pose.bones:b.matrix_basis=Matrix()
    bpy.context.view_layer.update();G=arm.matrix_world.copy();tx={k:(glob.glob(f'{IN}/a/{p}__*{k}_color.tga')+[None])[0] for k in('body','head','opacity')}
    V=[];U=[];M=[];T=[];W=[];names=[b.name for b in arm.data.bones];ni={n:i for i,n in enumerate(names)};body=[o for o in new if o.type=='MESH'];total=sum(sum(len(q.vertices)-2 for q in m.data.polygons) for m in body)
    for m in body:
        m.modifiers.clear();hv=m.vertex_groups.new(name='less');hz=max(v.co[2] for v in m.data.vertices);hd={q.index for q in m.vertex_groups if 'Head' in q.name or 'Neck' in q.name};[hv.add([v.index],.35 if any(x.group in hd and x.weight>.5 for x in v.groups) else 1.,'REPLACE') for v in m.data.vertices];bpy.context.view_layer.objects.active=m;d=m.modifiers.new('d','DECIMATE');d.ratio=min(TRIS/total,1);d.use_collapse_triangulate=True;d.vertex_group='less'
        e=m.evaluated_get(bpy.context.evaluated_depsgraph_get());me=e.to_mesh();gn={q.index:ni.get(q.name,-1) for q in m.vertex_groups};uv=me.uv_layers.active.data;seen={}
        for q in me.polygons:
            k=me.materials[q.material_index].name.lower() if me.materials else 'body';k=2 if 'opac' in k else 1 if 'head' in k else 0;t=[]
            for li in q.loop_indices:
                vi=me.loops[li].vertex_index;u=uv[li].uv;key=(vi,round(u[0],4),round(u[1],4),k)
                if key not in seen:
                    seen[key]=len(V);v=me.vertices[vi];V.append(m.matrix_world@v.co);U.append((u[0]%1 if not .999<u[0]<1.001 else .999,u[1]%1 if not .999<u[1]<1.001 else .999));M.append(k);w=np.zeros(len(names))
                    for x in v.groups:
                        if gn.get(x.group,-1)>=0:w[gn[x.group]]+=x.weight
                    W.append(w/max(w.sum(),1e-6))
                t.append(seen[key])
            T.append(t)
    V=np.array(V);U=np.array(U);M=np.array(M);T=np.array(T);W=np.array(W)
    def rigid(x):q=x.to_quaternion();return np.array(q.to_matrix()),np.array(x.translation)
    rest=[rigid(G@b.matrix_local) for b in arm.data.bones];par=[ni[b.parent.name] if b.parent else -1 for b in arm.data.bones]
    top={n:rest[i][1][2] for n,i in ni.items()};neck=[v for k,v in top.items() if k.endswith('Neck')][0];hip=[v for k,v in top.items() if k.endswith('Pelvis')][0]
    def skin(R):
        o=np.zeros_like(V)
        for i in range(len(names)):
            w=W[:,i]
            if w.max()<=0:continue
            o+=w[:,None]*((V-rest[i][1])@rest[i][0]@R[i][0].T+R[i][1])
        return o
    n3=lambda P:(lambda f:(lambda N:N/np.maximum(np.linalg.norm(N,axis=1),1e-9)[:,None])(np.stack([sum(np.bincount(wl,np.repeat(f[:,c],3),len(wl) and wl.max()+1) for _ in (0,)) for c in range(3)],1)[wl_of]))(np.cross(P[T[:,1]]-P[T[:,0]],P[T[:,2]]-P[T[:,0]]))
    key=np.round(V,4);_,wl_of=np.unique(key,axis=0,return_inverse=True);wl_of=wl_of.ravel();wl=wl_of[T].ravel() # corners split by the picture still share one normal
    out=[]
    for mv,(stem,secs) in enumerate(MOVES):
        have=sorted(glob.glob(f'{IN}/m/{g}_{stem}*.fbx'))
        if mv==0 and K%2:have=sorted(glob.glob(f'{IN}/m/{g}_idle_look_around_01.fbx'))
        if mv==1 and K%3==2:have=sorted(glob.glob(f'{IN}/m/{g}_idle_nervous_01.fbx'))
        if mv==4:have=[f for f in have if 'clap' not in f]
        nw=bring(have[(K*3+mv)%len(have)]);ar=[o for o in nw if o.type=='ARMATURE'][0];r=ar.animation_data.action.frame_range;fps=30.0;long=(r[1]-r[0])/fps;go=min(secs,long);at=max((long-go)*(.25+.05*(K%8)),0);P=[];A=[];H=[]
        for k in range(FRAMES):
            f=r[0]+(at+go*k/(FRAMES-1))*fps;sc.frame_set(int(f),subframe=f-int(f));bpy.context.view_layer.update();R=[None]*len(names);X=ar.matrix_world
            for i,nme in enumerate(names):
                b=ar.pose.bones.get(nme);p0=par[i]
                if p0<0:loc=rest[i][1];rot=rest[i][0]
                else:loc=R[p0][0]@(rest[p0][0].T@(rest[i][1]-rest[p0][1]))+R[p0][1];rot=R[p0][0]@rest[p0][0].T@rest[i][0]
                if b:rot=np.array((X@b.matrix).to_quaternion().to_matrix())
                if b and nme.endswith('Pelvis'):loc=np.array((X@b.head))
                R[i]=(rot,loc)
            q=skin(R);L,Rr=[R[[i for n,i in ni.items() if n.endswith(s+' Thigh')][0]][1] for s in('L','R')];ac=L-Rr;P.append(q);A.append((ac[1],-ac[0]));H.append(R[[i for n,i in ni.items() if n.endswith('Pelvis')][0]][1])
        for o in nw:D.objects.remove(o)
        P=np.array(P);a=np.mean(A,0);a/=np.linalg.norm(a);h=np.mean(H,0);P-=np.array([h[0],h[1],np.median(P[:,:,2].min(1))]);x=P[...,0]*(-a[1])+P[...,1]*a[0];z=P[...,0]*a[0]+P[...,1]*a[1]
        Q=np.stack([x,P[...,2],z],-1);N=np.stack([n3(q) for q in Q]);out.append((Q,N)) # he looks along +z, y is up
        print(p,mv,round(long,1),'high',Q[...,1].max().round(2),'wide',np.abs(Q[...,0]).max().round(2),flush=True)
    # handedness: triangles must look outwards
    Q,N=out[0];c=Q[0].mean(0)
    if ((Q[0]-c)*N[0]).sum()<0:
        T=T[:,::-1];out=[(q,-n) for q,n in out]
    body_=np.asarray(Image.open(tx['body']).convert('RGB').resize((512,512)))/255.;ix=np.clip((U[:,0]*512).astype(int),0,511);iy=np.clip(((1-U[:,1])*512).astype(int),0,511);c=body_[iy,ix];skinny=(c[:,0]>.3)&(c[:,0]>c[:,2]*1.35)&(c[:,0]>c[:,1]*1.1);far=[any(w in names[i] for w in('Hand','Finger','Thigh','Calf','Head','Foot','Toe')) for i in W.argmax(1)];dye=(M==0)&(V[:,2]>hip+.03)&(V[:,2]<neck+.1)&~np.array(far)&~skinny
    from scipy.sparse import coo_matrix;from scipy.sparse.csgraph import connected_components # a shirt is dyed down to its hem: whole pieces of the picture, not by height
    e=np.concatenate([T[:,[0,1]],T[:,[1,2]]]);_,lab=connected_components(coo_matrix((np.ones(len(e)),(e[:,0],e[:,1])),(len(V),len(V))),directed=False);share=np.bincount(lab,dye)/np.bincount(lab);dye=(share[lab]>.45)&(M==0)&~skinny|dye&(share[lab]>.2)
    cell=Image.new('RGBA',(512,512));put=lambda k,box:cell.paste(Image.open(tx[k]).convert('RGBA' if k=='opacity' else 'RGB').convert('RGBA').resize((box[2],box[3]),Image.LANCZOS),(box[0],box[1]))
    put('body',(0,0,320,512));put('head',(320,0,192,288))
    if tx['opacity']:put('opacity',(320,288,192,224))
    BX=np.array([(0,0,320,512),(320,0,192,288),(320,288,192,224)],float)[M];uv=np.stack([BX[:,0]+U[:,0]*(BX[:,2]-2)+1,BX[:,1]+(1-U[:,1])*(BX[:,3]-2)+1],1)/512;lum=float(np.percentile(body_[iy,ix][dye]@[.3,.59,.11],75)) if dye.any() else .5
    cell.save(f'{OUT}/{K:02d}.png');np.savez(f'{OUT}/{K:02d}.npz',T=T,uv=uv,dye=dye,P=np.stack([q for q,_ in out]),N=np.stack([n for _,n in out]),lum=lum);print(p,'corners',len(V),'triangles',len(T),'dyed',int(dye.sum()),'from',total)
else:
    from PIL import Image
    IN,OUT=sys.argv[2:4];os.makedirs(OUT,exist_ok=True);im=Image.new('RGBA',(2048,2048));W=0;parts=[json.dumps({})];idx=[];V=[];F=[];ds=[np.load(f'{IN}/{k:02d}.npz') for k in range(16)];wide=max(len(d['uv']) for d in ds);wide+=wide%2;print('widest',wide)
    tex=np.zeros((4*len(MOVES)*FRAMES,4*wide,4),np.float16);head=np.array([16,wide,len(MOVES),FRAMES],np.int32).tobytes();tail=b''
    for k,d in enumerate(ds):
        im.paste(Image.open(f'{IN}/{k:02d}.png'),(k%4*512,k//4*512));n=len(d['uv']);uv=(d['uv']+[k%4,k//4])/4;head+=np.array([n,len(d['T'])],np.int32).tobytes()+np.float32(d['lum']).tobytes();tail+=np.concatenate([uv,d['dye'][:,None]],1).astype(np.float32).tobytes()+d['T'].astype(np.int32).tobytes()
        N=d['N'];s=np.abs(N).sum(-1,keepdims=True)+1e-9;o=N/s;q=np.where(o[...,1:2]>=0,o[...,[0,2]],(1-np.abs(o[...,[2,0]]))*np.where(o[...,[0,2]]>=0,1,-1));e=np.clip(np.round((q*.5+.5)*44),0,44);code=e[...,0]*45+e[...,1] # 45 x 45 ways to look fit into a half float whole
        b=np.concatenate([d['P'],code[...,None]],-1).reshape(len(MOVES)*FRAMES,n,4);y=k//4*len(MOVES)*FRAMES;x=k%4*wide;tex[y:y+len(b),x:x+n]=b
    a=np.asarray(im).copy()
    from scipy.ndimage import distance_transform_edt
    bad=a[...,3]<100;i=distance_transform_edt(bad,return_distances=False,return_indices=True);a[...,:3]=a[i[0],i[1],:3]
    Image.fromarray(a).save(f'{OUT}/folk.png',optimize=True);open(f'{OUT}/folk.bin','wb').write(head+tail);open(f'{OUT}/folk_moves.bin','wb').write(tex.tobytes());print(tex.shape,tex.nbytes/1e6,'MB')
