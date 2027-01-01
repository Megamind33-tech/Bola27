# The people round the court and in the streets, in three dimensions, from Microsoft Rocketbox (MIT): twenty-four in everyday clothes, three of them children, with eight recorded movements.
# A head is one stiff piece with many corners (only its place and turn are kept for every picture); of the body the place of every corner is kept, and the game reads both from a texture.
# From far away only some of the corners are used (the second list of triangles). <python with bpy> folk.py bake <folder with a/ and m/> <work> <which>   then   folk.py pack <work> <assets/folk>
# folk.bin: for each person corners, triangles near, far and very far, how light his clothes are, how far he gets with two steps and how long they take; then his corners (picture, dye, stiff, place, way it looks) and triangles.
# folk_moves.bin: half floats, x y z and the way the corner looks; the last two columns of a person are his head: where it is, and its turn.
import sys,os,glob,math
import numpy as np
WHO=['Male_Adult_02','Male_Adult_03','Male_Adult_05','Male_Adult_09','Male_Adult_14','Male_Adult_18','Delivery_Male_01','Business_Male_07','Wood_Male_01','Male_Child_01','Male_Child_02','Female_Child_01']+['Female_Adult_%02d'%i for i in (1,2,3,4,5,6,7,8,9,12,13,17)]
TRIS,FAR,DOT=2100,620,190
MOVES=[('idle_neutral_02',4.2,8),('idle_waiting_01',4.2,8),('claphands_0',1.0,20),('cheer_0',2.6,24),('sit_chair_',4.2,8),('walk_neutral',0,20),('cell_phone_textmessage',3.0,4),('gestic_talk_',4.5,12)] # seconds and pictures of each
ROWS=sum(q[2] for q in MOVES);COLS=4;CELL=512
if sys.argv[1]=='bake':
    import bpy
    from mathutils import Matrix
    from PIL import Image
    from scipy.spatial import cKDTree
    IN,OUT,K=sys.argv[2],sys.argv[3],int(sys.argv[4]);p=WHO[K];g='f' if p[0]=='F' else 'm';bpy.ops.wm.read_factory_settings(use_empty=True);D=bpy.data;sc=bpy.context.scene
    def bring(f):was=set(D.objects);bpy.ops.import_scene.fbx(filepath=f);return [o for o in D.objects if o not in was]
    new=bring(f'{IN}/a/{p}__{p}.fbx');arm=[o for o in new if o.type=='ARMATURE'][0];arm.animation_data_clear()
    for b in arm.pose.bones:b.matrix_basis=Matrix()
    bpy.context.view_layer.update();G=arm.matrix_world.copy();tx={k:(glob.glob(f'{IN}/a/{p}__*{k}_color.tga')+[None])[0] for k in('body','head','opacity')}
    names=[b.name for b in arm.data.bones];ni={n:i for i,n in enumerate(names)};par=[ni[b.parent.name] if b.parent else -1 for b in arm.data.bones];body=[o for o in new if o.type=='MESH'];total=sum(sum(len(q.vertices)-2 for q in m.data.polygons) for m in body)
    under=lambda s:[i for i in range(len(names)) if any(names[j].endswith(s) for j in chain(i))]
    def chain(i):
        o=[]
        while i>=0:o.append(i);i=par[i]
        return o
    HEAD=ni[[n for n in names if n.endswith(' Head')][0]];stiff=under(' Head');hands=[i for s in(' L Hand',' R Hand') for i in under(s)]
    def cut(goal):
        V=[];U=[];M=[];T=[];W=[]
        for m in body:
            m.modifiers.clear();old=m.vertex_groups.get('less');old and m.vertex_groups.remove(old);hv=m.vertex_groups.new(name='less');hd={q.index:ni.get(q.name,-1) for q in m.vertex_groups}
            for v in m.data.vertices:
                h=sum(x.weight for x in v.groups if hd[x.group] in stiff);a=sum(x.weight for x in v.groups if hd[x.group] in hands);hv.add([v.index],.16 if h>.5 else .55 if a>.5 else 1.,'REPLACE')
            bpy.context.view_layer.objects.active=m;d=m.modifiers.new('d','DECIMATE');d.ratio=min(goal/total,1);d.use_collapse_triangulate=True;d.vertex_group='less'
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
            e.to_mesh_clear()
        return np.array(V),np.array(U),np.array(M),np.array(T),np.array(W)
    V,U,M,T,W=cut(TRIS);
    import ctypes as c;from meshoptimizer._loader import lib # its own python call lacks the kinds of the numbers
    less=lib.meshopt_simplifyWithAttributes;less.restype=c.c_size_t;less.argtypes=[c.c_void_p,c.c_void_p,c.c_size_t,c.c_void_p,c.c_size_t,c.c_size_t,c.c_void_p,c.c_size_t,c.c_void_p,c.c_size_t,c.c_void_p,c.c_size_t,c.c_float,c.c_uint,c.c_void_p]
    def on(T,goal): # the far ones stand on corners of the near one, and no seam opens; the head counts more
        h=W[:,stiff].sum(1)[:,None];P=V+h*(V-V[h[:,0]>.5].mean(0))*1.6;P=np.ascontiguousarray(P,np.float32);o=np.zeros(T.size,np.uint32);I=np.ascontiguousarray(T.ravel(),np.uint32);A=np.ascontiguousarray(np.c_[U,(M==1)*1.],np.float32);w=np.float32([1,1,1]);A[:,:2]*=np.where(h>.5,3.,.5)
        n=less(o.ctypes.data,I.ctypes.data,I.size,P.ctypes.data,len(P),12,A.ctypes.data,12,w.ctypes.data,3,None,goal*3,.2,8,None);return o[:n].reshape(-1,3).astype(int) # 8: small loose pieces may go
    T2=on(T,FAR);T3=on(T2,DOT)
    def rigid(x):q=x.to_quaternion();return np.array(q.to_matrix()),np.array(x.translation)
    rest=[rigid(G@b.matrix_local) for b in arm.data.bones]
    top={n:rest[i][1][2] for n,i in ni.items()};neck=[v for k,v in top.items() if k.endswith('Neck')][0];PEL=ni[[n for n in names if n.endswith('Pelvis')][0]];hip=rest[PEL][1][2]
    hard=(W[:,stiff].sum(1)>.97)
    # the telephone: eight corners in his right hand, there only when he films
    n0=len(V);box_=np.array([(x,y,z) for x in(-1,1) for y in(-1,1) for z in(-1,1)],float)*(.037,.076,.005);V=np.r_[V,np.tile(rest[ni[[n for n in names if n.endswith('R Hand')][0]]][1],(8,1))];U=np.r_[U,np.zeros((8,2))];M=np.r_[M,np.full(8,3)];wh=np.zeros((8,len(names)));wh[:,ni[[n for n in names if n.endswith('R Hand')][0]]]=1;W=np.r_[W,wh];hard=np.r_[hard,np.zeros(8,bool)]
    FT=np.array([(0,1,3),(0,3,2),(4,6,7),(4,7,5),(0,4,5),(0,5,1),(2,3,7),(2,7,6),(0,2,6),(0,6,4),(1,5,7),(1,7,3)])+n0;T=np.r_[T,FT]
    def skin(R):
        o=np.zeros_like(V)
        for i in range(len(names)):
            w=W[:,i]
            if w.max()<=0:continue
            o+=w[:,None]*((V-rest[i][1])@rest[i][0]@R[i][0].T+R[i][1])
        return o
    key=np.round(V,4);key[n0:]+=np.arange(8)[:,None];_,of=np.unique(key,axis=0,return_inverse=True);of=of.ravel();wl=of[T].ravel() # corners split by the picture still share one way to look
    def n3(P):
        f=np.cross(P[T[:,1]]-P[T[:,0]],P[T[:,2]]-P[T[:,0]]);N=np.stack([np.bincount(wl,np.repeat(f[:,c],3),of.max()+1) for c in range(3)],1)[of];return N/np.maximum(np.linalg.norm(N,axis=1),1e-9)[:,None]
    def between(a,b): # the shortest turn from a to b
        a=a/np.linalg.norm(a);b=b/np.linalg.norm(b);v=np.cross(a,b);c=a@b;X=np.array([[0,-v[2],v[1]],[v[2],0,-v[0]],[-v[1],v[0],0]]);return np.eye(3)+X+X@X/(1+c)
    bone=lambda s:ni[[n for n in names if n.endswith(s)][0]]
    def raise_(R,front): # the hands with the telephone up before the face
        eye=R[HEAD][1]+np.array([0,0,.09]);R=list(R)
        for s,aside in(('R',0.),('L',.0)):
            sh,el,ha=bone(s+' UpperArm'),bone(s+' Forearm'),bone(s+' Hand');S0,E0,H0=R[sh][1],R[el][1],R[ha][1]
            if s=='L' and np.linalg.norm(H0-R[bone('R Hand')][1])>9:continue
            if s=='L':continue
            goal=eye+(front*.43+np.array([0,0,-.11]))*min(hip/.95,1);a=np.linalg.norm(E0-S0);b=np.linalg.norm(H0-E0);d=goal-S0;l=min(np.linalg.norm(d),a+b-.01);d/=np.linalg.norm(d);goal=S0+d*l;x=(a*a-b*b+l*l)/(2*l);h=math.sqrt(max(a*a-x*x,0));side=S0-R[bone('L UpperArm')][1];side/=np.linalg.norm(side);down=np.array([0,0,-1.])+side*.35;down-=d*(down@d);down/=np.linalg.norm(down);E1=S0+d*x+down*h
            q=between(E0-S0,E1-S0);q2=between(q@(H0-E0),goal-E1)@q
            for i in range(len(names)):
                c=chain(i)
                if el in c:R[i]=(q2@R[i][0],E1+q2@(R[i][1]-E0))
                elif sh in c:R[i]=(q@R[i][0],S0+q@(R[i][1]-S0))
        return R
    out=[];step=0.;time_=1.
    for mv,(stem,secs,F) in enumerate(MOVES):
        have=sorted(glob.glob(f'{IN}/m/{g}_{stem}*.fbx'))
        if mv==0 and K%2:have=sorted(glob.glob(f'{IN}/m/{g}_idle_look_around_01.fbx'))
        if mv==1 and K%3==2:have=sorted(glob.glob(f'{IN}/m/{g}_idle_nervous_01.fbx'))
        if mv==4:have=[f for f in have if 'clap' not in f]
        pick=have[((K+K//3) if stem=='walk_neutral' else K*3+mv)%len(have)];nw=bring(pick);ar=[o for o in nw if o.type=='ARMATURE'][0];r=ar.animation_data.action.frame_range;fps=30.0;long=(r[1]-r[0])/fps;X=ar.matrix_world.copy();big=hip/(X@[b for b in ar.data.bones if b.name.endswith('Pelvis')][0].head_local).z
        def at_(f):
            sc.frame_set(int(f),subframe=f-int(f));bpy.context.view_layer.update();R=[None]*len(names);X=ar.matrix_world
            for i,nme in enumerate(names):
                b=ar.pose.bones.get('Bip01'+nme[5:]);p0=par[i]
                if p0<0:loc=rest[i][1];rot=rest[i][0]
                else:loc=R[p0][0]@(rest[p0][0].T@(rest[i][1]-rest[p0][1]))+R[p0][1];rot=R[p0][0]@rest[p0][0].T@rest[i][0]
                if b:rot=np.array((X@b.matrix).to_quaternion().to_matrix())
                if b and nme.endswith('Pelvis'):loc=np.array((X@b.head))*big
                R[i]=(rot,loc)
            return R
        if stem=='walk_neutral': # two steps of it, on the spot, beginning where they end
            fs=np.arange(int(r[0]),int(r[1])+1);Rs=[at_(float(f)) for f in fs];J=np.array([[R[i][1]-R[PEL][1] for i in (bone('L Foot'),bone('R Foot'),bone('L Hand'),bone('R Hand'))] for R in Rs]);J=J.reshape(len(fs),-1);best=(9e9,0,0)
            for n in range(24,min(50,len(fs)-3)):
                for a in range(0,len(fs)-n,2):
                    e=np.linalg.norm(J[a]-J[a+n])+np.linalg.norm(J[a+1]-J[a+n-1])*.0
                    if e<best[0]:best=(e,a,n)
            e,a,n=best;A0,A1=Rs[a][PEL][1],Rs[a+n][PEL][1];go=(A1-A0)*(1,1,0);step=float(np.linalg.norm(go));time_=n/fps;R_=[]
            if step<.3:raise SystemExit('he does not get on: %s %s'%(pick,step))
            for k in range(F+1):
                R=at_(fs[0]+a+n*k/F);R_.append([(q,t-go*k/F) for q,t in R])
            back=[(Rs[a+n][i][0]@Rs[a][i][0].T) for i in range(len(names))];print('walk',os.path.basename(pick),'two steps %.2f m in %.2f s, ends %.3f off'%(step,time_,e))
        else:
            go=min(secs,long);at=max((long-go)*(.25+.05*(K%8)),0);R_=[at_(r[0]+(at+go*k/(F-1))*fps) for k in range(F)]
        across=np.mean([R[bone('L Thigh')][1]-R[bone('R Thigh')][1] for R in R_],0);a=np.array((across[1],-across[0]));a/=np.linalg.norm(a);Y=np.array([[-a[1],a[0],0],[0,0,1],[a[0],a[1],0]]);front=np.array([a[0],a[1],0])
        if stem=='walk_neutral' and front[:2]@(A1-A0)[:2]<0:raise SystemExit('backwards')
        if stem.startswith('cell'):R_=[raise_(R,front) for R in R_]
        P=[];H=[]
        for R in R_:
            q=skin(R);h=R[bone('R Hand')][1]
            if stem.startswith('cell'):
                f=np.mean([R[i][1] for i in under('R Hand') if 'Finger' in names[i]],0) if any('Finger' in names[i] for i in under('R Hand')) else h;c=(h*.35+f*.65)+(np.array([0,0,.045])+front*.012)*min(hip/.95,1)**2;z=R[HEAD][1]+np.array([0,0,.1])-c;z/=np.linalg.norm(z);x=np.cross([0,0,1.],z);x/=np.linalg.norm(x);y=np.cross(z,x);q[n0:]=c+box_@np.stack([x,y,z])
            P.append(q);H.append(R[PEL][1])
        for o in nw:D.objects.remove(o)
        P=np.array(P);h=np.mean(H,0);off=np.array([h[0],h[1],np.median(P[:,:n0,2].min(1))]);Q=(P-off)@Y.T;N=np.stack([n3(q) for q in Q]);B=[]
        for R in R_:
            m=Matrix(((Y@R[HEAD][0]@rest[HEAD][0].T)).tolist()).to_quaternion();B.append([*(Y@(R[HEAD][1]-off)),0,m.x,m.y,m.z,m.w])
        if len(Q)>F: # so that the end runs into the beginning
            k=(np.arange(F)/F)[:,None];B=np.array(B);B[:,4:]*=np.sign(B[:,4:]@B[0,4:])[:,None];Q=Q[:F]+(Q[0]-Q[F])*k[...,None];N=N[:F];B=B[:F]+(B[0]-B[F])*k;B[:,4:]/=np.linalg.norm(B[:,4:],axis=1)[:,None]
        out.append((Q,N,np.array(B))) # he looks along +z, y is up
        print(p,mv,round(long,1),'high',Q[...,1].max().round(2),'wide',np.abs(Q[...,0]).max().round(2),'hand',(Y@(R_[0][bone('R Hand')][1]-off)).round(2),flush=True)
    Q,N,_=out[0];c=Q[0].mean(0);turned=((Q[0][:n0]-c)*N[0][:n0]).sum()<0 # triangles must look outwards
    if turned:T=T[:,::-1];T2=T2[:,::-1];T3=T3[:,::-1];out=[(q,-n,b) for q,n,b in out]
    still=n3(V);loc=V-rest[HEAD][1]
    body_=np.asarray(Image.open(tx['body']).convert('RGB').resize((512,512)))/255.;ix=np.clip((U[:,0]*512).astype(int),0,511);iy=np.clip(((1-U[:,1])*512).astype(int),0,511);c=body_[iy,ix];skinny=(c[:,0]>.3)&(c[:,0]>c[:,2]*1.35)&(c[:,0]>c[:,1]*1.1);far=[any(w in names[i] for w in('Hand','Finger','Thigh','Calf','Head','Foot','Toe')) for i in W.argmax(1)];top_=(M==0)&(V[:,2]>hip+.03)&(V[:,2]<neck)&~np.array(far);like=float(skinny[top_].mean());skinny&=like<.25 or like>.999;print('like skin',round(like,2));dye=(M==0)&(V[:,2]>hip+.03)&(V[:,2]<neck+.1)&~np.array(far)&~skinny
    from scipy.sparse import coo_matrix;from scipy.sparse.csgraph import connected_components # a shirt is dyed down to its hem: whole pieces of the picture, not by height
    e=np.concatenate([T[:,[0,1]],T[:,[1,2]]]);_,lab=connected_components(coo_matrix((np.ones(len(e)),(e[:,0],e[:,1])),(len(V),len(V))),directed=False);share=np.bincount(lab,dye)/np.bincount(lab);dye=(share[lab]>.45)&(M==0)&~skinny|dye&(share[lab]>.2)
    cell=Image.new('RGBA',(CELL,CELL),(12,12,14,255));put=lambda k,box:cell.paste(Image.open(tx[k]).convert('RGBA' if k=='opacity' else 'RGB').convert('RGBA').resize((box[2],box[3]),Image.LANCZOS),(box[0],box[1]))
    put('body',(0,0,368,512))
    if tx['opacity']:put('opacity',(368,0,144,400))
    Image.open(tx['head']).convert('RGB').resize((CELL,CELL),Image.LANCZOS).save(f'{OUT}/{K:02d}_head.png')
    BX=np.array([(0,0,368,512),(0,0,512,512),(368,0,144,400),(430,440,20,20)],float)[M];uv=np.stack([BX[:,0]+U[:,0]*(BX[:,2]-2)+1,BX[:,1]+(1-U[:,1])*(BX[:,3]-2)+1],1)/CELL;lum=float(np.percentile(body_[iy,ix][dye]@[.3,.59,.11],75)) if dye.any() else .5
    cell.save(f'{OUT}/{K:02d}.png');order=np.argsort(hard,kind='stable');to=np.argsort(order);T=to[T];T2=to[T2];T3=to[T3];n=int((~hard).sum())
    loc=loc[order];nn=still[order] # a stiff corner: its place and its way to look in the head's own frame
    np.savez(f'{OUT}/{K:02d}.npz',T=T,T2=T2,T3=T3,uv=uv[order],dye=dye[order],face=(M==1)[order],soft=n,loc=loc,nn=nn,P=np.concatenate([q[:,order[:n]] for q,_,_ in out]),N=np.concatenate([v[:,order[:n]] for _,v,_ in out]),B=np.concatenate([b for _,_,b in out]),lum=lum,step=step,time=time_)
    print(p,'corners',len(V),'of them stiff',int(hard.sum()),'triangles',len(T),'far',len(T2),len(T3),'dyed',int(dye.sum()),'from',total,'turned',turned)
else:
    from PIL import Image
    from scipy.ndimage import distance_transform_edt
    IN,OUT=sys.argv[2:4];os.makedirs(OUT,exist_ok=True);n=len(WHO);R=-(-n//COLS);im=Image.new('RGBA',(COLS*CELL,R*CELL));hd=Image.new('RGB',(COLS*CELL,R*CELL));ds=[np.load(f'{IN}/{k:02d}.npz') for k in range(n)];wide=max(int(d['soft']) for d in ds)+2;wide+=wide%2
    tex=np.zeros((R*ROWS,COLS*wide,4),np.float16);head=np.array([n,wide,ROWS,len(MOVES)]+[q[2] for q in MOVES],np.int32).tobytes();tail=b''
    for k,d in enumerate(ds):
        im.paste(Image.open(f'{IN}/{k:02d}.png'),(k%COLS*CELL,k//COLS*CELL));hd.paste(Image.open(f'{IN}/{k:02d}_head.png'),(k%COLS*CELL,k//COLS*CELL));m=len(d['uv']);s=int(d['soft']);uv=(d['uv']+[k%COLS,k//COLS])/[COLS,R];kind=d['dye']*1.+d['face']*2.
        head+=np.array([m,s,len(d['T']),len(d['T2']),len(d['T3'])],np.int32).tobytes()+np.float32([d['lum'],d['step'],d['time']]).tobytes();tail+=np.concatenate([uv,kind[:,None],d['loc'],d['nn']],1).astype(np.float32).tobytes()+d['T'].astype(np.int32).tobytes()+d['T2'].astype(np.int32).tobytes()+d['T3'].astype(np.int32).tobytes()
        N=d['N'];q=np.abs(N).sum(-1,keepdims=True)+1e-9;o=N/q;q=np.where(o[...,1:2]>=0,o[...,[0,2]],(1-np.abs(o[...,[2,0]]))*np.where(o[...,[0,2]]>=0,1,-1));e=np.clip(np.round((q*.5+.5)*44),0,44);code=e[...,0]*45+e[...,1] # 45 x 45 ways to look fit into a half float whole
        y=k//COLS*ROWS;x=k%COLS*wide;tex[y:y+ROWS,x:x+s]=np.concatenate([d['P'],code[...,None]],-1);tex[y:y+ROWS,x+wide-2:x+wide]=d['B'].reshape(ROWS,2,4)
    a=np.asarray(im).copy();bad=a[...,3]<100;i=distance_transform_edt(bad,return_distances=False,return_indices=True);a[...,:3]=a[i[0],i[1],:3]
    Image.fromarray(a).save(f'{OUT}/folk.png',optimize=True);hd.save(f'{OUT}/folk_heads.jpg',quality=92);open(f'{OUT}/folk.bin','wb').write(head+tail);open(f'{OUT}/folk_moves.bin','wb').write(tex.tobytes());print(tex.shape,round(tex.nbytes/1e6,1),'MB, widest',wide)
