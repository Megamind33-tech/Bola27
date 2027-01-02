# The footballers of a match, from Microsoft Rocketbox (MIT): one man in full kit, and twenty-four heads with photographed skin and hair, each set into the same collar.
# The printed design is taken off the kit; what stays is cloth: weave, seams, hems, folds. The game dyes it.
# <python with bpy> rocket.py <Microsoft-Rocketbox folder> <output folder> [mesh|pictures|wear|kit]
# kit: only the two pictures of the kit, at their full 2048, for art/athlete.py
# wear: what they have on in the street (T-shirt, track top, hoodie, each with joggers and trainers) -> wear.glb, wear0..2_color.png, wear0..2_normal.png; kit_color.png must be there already
import sys,os,glob,re,numpy as np
from PIL import Image
import scipy.ndimage as nd
R,OUT=sys.argv[1:3];ONLY=sys.argv[3] if len(sys.argv)>3 else '';os.makedirs(OUT,exist_ok=True)
WEAR='m019 m022 m027'.split()
HEADS='m007 m301 m016 m019 m300 m026 m006 m027 m008 m176 m013 m001 m025 m011 m021 m024 m175 m014 m005 m017 m020 m003 m002 m106'.split()
def folder(h):return os.path.dirname(os.path.dirname(sorted(glob.glob(R+f'/Assets/Avatars/*/*/Textures/{h}_head_color.tga'))[0]))
def pic(p,mode='RGB'):return np.asarray(Image.open(p).convert(mode)).astype(np.float32)/255
def save(n,x):Image.fromarray((np.clip(x,0,1)*255+.5).astype(np.uint8)).save(OUT+'/'+n,quality=93)
def half(x,k=2):h=x.shape[0]//k;return x.reshape(h,k,h,k,-1).mean((1,3))
def kit(down=2): # down: how much smaller than the original 2048
    B=folder('m300')+'/Textures/m300_body_';c=pic(B+'color.tga');n=pic(B+'normal.tga')
    r,g,b=c[...,0],c[...,1],c[...,2];trim=(r>.3)&(r>g*2.6)&(b<g*1.2);trim[1190:1380,740:1310]=False;trim=nd.binary_closing(trim,iterations=2);skin=(r>.22)&(r>b*1.32)&(g>r*.36)&(r>g*1.08)&~trim;skin=nd.binary_opening(nd.binary_closing(skin,iterations=3),iterations=2);y,x=np.mgrid[:2048,:2048];wide=np.minimum(x,2047-x);skin&=wide<606
    # its boots are kept as they are, in grey
    boot=(y>1420)&(wide>400)&(wide<690)&~((wide>1000-330)&(y<1880));boot[:,:]&=~skin
    # folds: how the cloth's own relief shades it, learnt from the white parts of the photographed kit
    # the edges of the old stripes, number and badge are pressed into the relief too: out with them, the folds stay
    flat=(wide>640)&(y>150)&(y<1690)&~nd.binary_dilation(trim,iterations=26)&~((abs(y-960)<130)&(wide>880));w=nd.gaussian_filter(flat.astype(np.float32),6)[...,None];calm=np.stack([nd.gaussian_filter(nd.median_filter(n[...,k],15),2) for k in(0,1)],-1);n=n.copy();n[...,:2]=n[...,:2]*(1-w)+calm*w
    nx,ny=n[...,0]*2-1,n[...,1]*2-1;f=[]
    for s in(1.5,4,10,24):f+=[nd.gaussian_filter(np.gradient(nx,axis=1),s)*s,nd.gaussian_filter(np.gradient(ny,axis=0),s)*s,nd.gaussian_filter(ny,s),nd.gaussian_filter(nx,s)]
    f=np.stack(f+[np.ones_like(nx)],-1);l=c.mean(-1);white=nd.binary_erosion((l>.42)&(np.ptp(c,axis=-1)<.05)&~boot,iterations=7);L=np.log(np.maximum(l,.02));k=np.linalg.lstsq(f[white][::7],L[white][::7],rcond=None)[0];sh=f@k;print('folds: explains',round(float(np.corrcoef(sh[white],L[white])[0,1]),2),'of the photographed shading')
    sh=np.exp((sh-np.median(sh[white]))*3.2);sh=np.clip(sh,.4,1.4)*.62
    out=np.repeat(sh[...,None],3,-1);bl=l.copy();out[boot]=np.clip(bl[boot]**.8*1.05+.05,0,1)[:,None]
    c3=pic(folder('m301')+'/Textures/m301_body_color.tga');r3,g3,b3=c3[...,0],c3[...,1],c3[...,2];good=nd.binary_erosion(skin&(r3>.35)&(r3>b3*1.15)&(g3>r3*.5)&(r3>g3*1.08),iterations=4);far,ix=nd.distance_transform_edt(~good,return_indices=True);c=c3[tuple(ix)];skin=skin|((far<16)&(l<.012));s=nd.gaussian_filter(skin.astype(np.float32),.8)[...,None];out=out*(1-s)+c*s;save('kit_color.png',half(out,down))
    N=half(n,down);t=half(nd.gaussian_filter(trim.astype(np.float32),.7)[...,None],down);N[...,2]=t[...,0];save('kit_normal.png',N);print('skin',c[skin].mean(0).round(3),'trim',trim.mean().round(4))
    to=lambda x:np.where(x<.04045,x/12.92,((x+.055)/1.055)**2.4)
    return np.median(to(c[skin]),0),to
def pictures():
    base,to=kit();cols=[];nors=[];hairs=[];tones=[]
    for h in HEADS:
        T=folder(h)+'/Textures/'+h;c1=pic(T+'_head_color.tga');n1=pic(T+'_head_normal.tga');neck=np.concatenate([c1[int(.335*c1.shape[0]):int(.365*c1.shape[0]),int(a*c1.shape[1]):int((a+.035)*c1.shape[1])] for a in(.42,.545)]);tones.append((np.median(to(neck.reshape(-1,3)),0)/base).round(3).tolist())
        if h=='m011': # no chain round a footballer's neck
            k=c1.shape[0];a=int(.655*k);c1=c1.copy();c1[a:int(.76*k),int(.22*k):int(.78*k)]=nd.gaussian_filter(c1[int(.6*k):a,int(.22*k):int(.78*k)],(6,6,0)).mean(0)
        cols.append(half(c1,c1.shape[0]//1024));nors.append(half(n1,n1.shape[0]//512));o=T+'_opacity_color.tga';o=pic(o,'RGBA') if os.path.exists(o) else np.zeros((512,512,4),np.float32);small=lambda x:np.stack([np.asarray(Image.fromarray(x[...,k]).resize((512,512),Image.BOX)) for k in range(x.shape[-1])],-1);al=o[...,3:];q=small(o);q2=small(o[...,:3]*al);q[...,:3]=np.where(q[...,3:]>.02,q2/np.maximum(q[...,3:],.02),q[...,:3]);hairs.append(q)
    def sheet(a):return np.concatenate([np.concatenate(a[i*6:i*6+6],1) for i in range(4)],0)
    save('heads_color.jpg',sheet(cols));save('heads_normal.jpg',sheet(nors));save('heads_hair.png',sheet(hairs))
    open(OUT+'/tones.txt','w').write('\n'.join(f'{h} {t}' for h,t in zip(HEADS,tones)));print(open(OUT+'/tones.txt').read())
def worn(): # the clothes of the street, without their dye: R G B = folds in grey (skin and shoes in their own colour), A = 1 where the second colour of a track top goes; relief x, y, and the trim in blue
    K=pic(OUT+'/kit_color.png');sk=(K[...,0]-K[...,2])/np.maximum(K[...,0],.02)>.34;to=lambda x:np.where(x<.04045,x/12.92,((x+.055)/1.055)**2.4);un=lambda x:np.where(x<.0031308,x*12.92,1.055*np.maximum(x,1e-9)**(1/2.4)-.055)
    base=np.median(to(K[sk]),0);h_,w_=K.shape[:2];cloth=K[int(.2*h_):int(.4*h_),int(.42*w_):int(.58*w_)][...,1];mid=np.median(cloth);print('skin of the kit',base.round(3),'grey of its shirt',mid);C=[];N=[]
    for h in WEAR:
        T=folder(h)+'/Textures/'+h;c=pic(T+'_body_color.tga');n=pic(T+'_body_normal.tga');y,x=np.mgrid[:2048,:2048];m=np.minimum(x,2047-x);l=c@np.array([.3,.59,.11],np.float32);a=np.zeros_like(l);trim=np.zeros_like(l)
        r,g,b=c[...,0],c[...,1],c[...,2];arm=(m<645)&(y>890)&(y<2048);shoe=(y>1400)&(m>430)&((m<662)|(y>1790)&(m<868))&~((m<560)&(r>b*1.25)&(r>.3));skin=arm&(r>b*1.22)&(r>.38)&~shoe
        if h=='m027':skin&=(y>1420)
        if h=='m022':skin&=(y>1690)
        if h=='m019':skin&=(y>1180)
        skin=nd.binary_opening(nd.binary_closing(skin,iterations=4),iterations=3);hand=arm&~shoe&(y>dict(m019=1195,m022=1745,m027=1445)[h]);watch=hand&~skin # no watch: skin from round about
        far,ix=nd.distance_transform_edt(~nd.binary_erosion(skin,iterations=9),return_indices=True);watch=nd.binary_dilation(watch,iterations=7)&hand;c=np.where(watch[...,None]&(far[...,None]<90),c[tuple(ix)],c);skin=skin|(watch&(far<90))
        def folds(mask,wide,k,l_=l): # the light and dark of the cloth itself, without the wear and the colour of the piece
            w=(mask&nd.binary_erosion(l>.018,iterations=3)).astype(np.float32);L=np.log(np.maximum(l,.015))*w;big=lambda s:nd.gaussian_filter(L,s)/np.maximum(nd.gaussian_filter(w,s),1e-3);return np.exp(np.clip((np.log(np.maximum(l_,.015))-big(wide))*k,-.9,.55))
        legs=(m<645)&(y<965);out=np.ones_like(l)*mid;out=np.where(legs,np.clip(mid*folds(legs,46,.8,nd.gaussian_filter(l,2.2)),0,1),out);top=~legs&~skin&~shoe
        if h=='m022': # a track top: shoulders and sleeves one colour, the body the second, dark bands and the zip
            blue=top&(b>r*1.7)&(b>.25);dark=top&(l<.13)&~blue;grey=top&~blue&~dark;dark=nd.binary_opening(dark,iterations=3);out2=np.where(blue,folds(blue,40,.75),np.where(grey,folds(grey,40,1.1),folds(dark,40,.3)))
            zipp=(abs(x-1023)<17)&(y>850)&(y<1640);a=nd.gaussian_filter((grey&~zipp).astype(np.float32),1.2);trim=nd.gaussian_filter((dark|zipp&grey).astype(np.float32),1.)
            tag=(x>1060)&(x<1230)&(y>1005)&(y<1065);out2=np.where(tag,1,out2)
        elif h=='m019': # his T-shirt without its picture
            pict=(x>870)&(x<1175)&(y>1075)&(y<1515);q=nd.gaussian_filter(pict.astype(np.float32),9);o=folds(top&~pict,60,1.5);relief=n[...,1]*2-1;out2=o*(1-q)+np.exp(-nd.gaussian_filter(relief,3)*.5)*q
        else:out2=folds(top,60,1.5)
        out=np.where(top,np.clip(mid*out2,0,1),out);rgb=np.repeat(out[...,None],3,-1);lin=to(c);s_=base/np.maximum(np.median(lin[skin],0),1e-4);rgb=np.where(skin[...,None],un(np.clip(lin*s_,0,1)),rgb);rgb=np.where(shoe[...,None]&~skin[...,None],np.repeat(l[...,None],3,-1),rgb);edge=nd.gaussian_filter(skin.astype(np.float32),.8)
        C.append(half(np.concatenate([rgb,a[...,None]],-1)));N.append(half(np.concatenate([n[...,:2],trim[...,None]],-1)));print(h,'skin share',skin.mean().round(3),'trim',trim.mean().round(3),'second',a.mean().round(3))
    for i in range(len(C)):save(f'wear{i}_color.png',C[i]);save(f'wear{i}_normal.png',N[i])
def mesh():
    import bpy;from mathutils import Vector
    bpy.ops.wm.read_factory_settings(use_empty=True);keep=lambda n:not re.search(r'Nub|Eye|Lid|Brow|Cheek|Lip|Mouth|Jaw|Nose|Tongue|Teeth|Pony|Footsteps',n,re.I)
    def take(h):
        was=set(bpy.data.objects);d=folder(h);bpy.ops.import_scene.fbx(filepath=d+'/Export/'+os.path.basename(d)+'.fbx');new=set(bpy.data.objects)-was;return [o for o in new if o.type=='MESH'][0],[o for o in new if o.type=='ARMATURE'][0]
    def on(o):bpy.ops.object.select_all(action='DESELECT');bpy.context.view_layer.objects.active=o;o.select_set(True)
    def part(o,word):
        n=o.copy();n.data=o.data.copy();bpy.context.scene.collection.objects.link(n);on(n)
        for p in n.data.polygons:p.select=word not in n.data.materials[p.material_index].name
        bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_mode(type='FACE');bpy.ops.object.mode_set(mode='OBJECT')
        for p in n.data.polygons:p.select=word not in n.data.materials[p.material_index].name
        bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.delete(type='FACE');bpy.ops.object.mode_set(mode='OBJECT');n.data.materials.clear();return n
    def at(o):return np.array([o.matrix_world@v.co for v in o.data.vertices])
    def put(o,P):
        i=o.matrix_world.inverted()
        for v,p in zip(o.data.vertices,P):v.co=i@Vector(p)
    def ring(o,P):
        e={}
        for p in o.data.polygons:
            for q in p.edge_keys:e[q]=e.get(q,0)+1
        A={}
        for (a,b),c in e.items():
            if c==1:A.setdefault(a,[]).append(b);A.setdefault(b,[]).append(a)
        best=[];seen=set()
        for a in A:
            if a in seen:continue
            q=[a];s={a}
            while q:
                for z in A[q.pop()]:
                    if z not in s:s.add(z);q.append(z)
            seen|=s;s=list(s)
            if P[s][:,2].mean()<1.60 and np.ptp(P[s][:,0])>.07 and len(s)>len(best):best=s
        return best
    man,arm=take('m300');body=part(man,'body');first=part(man,'head');P0=at(first);r0=P0[ring(first,P0)];cen=r0.mean(0);ang=lambda p:np.arctan2(p[:,0]-cen[0],p[:,1]-cen[1]);a0=ang(r0);print('collar ring',len(r0),cen.round(3),np.ptp(r0,axis=0).round(3))
    def weights(o,src):
        names=[g.name for g in o.vertex_groups];par={b.name:(b.parent.name if b.parent else None) for b in src.data.bones}
        def up(n):
            while n and not keep(n):n=par[n]
            return n
        W=[]
        for v in o.data.vertices:
            w={}
            for g in v.groups:
                n=names[g.group]
                if n in par and g.weight>0:n=up(n);w[n]=w.get(n,0)+g.weight
            W.append(w)
        return W
    J={b.name:np.array(arm.matrix_world@b.head_local) for b in arm.data.bones}
    def twist(W,P): # a forearm turns bit by bit from the elbow to the wrist, an upper arm from the shoulder down
        st=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
        for w,p in zip(W,P):
            for s in 'LR':
                fo,ha,ua=f'Bip01 {s} Forearm',f'Bip01 {s} Hand',f'Bip01 {s} UpperArm'
                if fo in w:
                    d=J[ha]-J[fo];t=(p-J[fo])@d/(d@d);a=w[fo];k=st(.05,.55,t);h=st(.6,1.02,t)*.8;w[fo]=a*(1-k);w[f'Bip01 {s} ForeTwist']=a*k*(1-h);w[ha]=w.get(ha,0)+a*k*h
                if ua in w:
                    d=J[fo]-J[ua];t=(p-J[ua])@d/(d@d);a=w[ua];k=1-st(.25,.8,t);w[ua]=a*(1-k);w[f'Bip01 {s} UpTwist']=a*k
        for w,p in zip(W,P): # the waistband stays on the hips when a thigh comes up
            k=st(.93,1.02,p[2]);u=1-st(.98,1.10,p[2])
            for n in('Bip01 Spine','Bip01 Spine1'): # and so does the hem of the shirt
                if n in w and u>0:w['Bip01 Pelvis']=w.get('Bip01 Pelvis',0)+w[n]*u;w[n]*=1-u
            for s in 'LR':
                n=f'Bip01 {s} Thigh'
                if n in w and k>0:w['Bip01 Pelvis']=w.get('Bip01 Pelvis',0)+w[n]*k;w[n]*=1-k
        for w,p in zip(W,P): # and round each big joint half of it goes with a bone that turns half as far
            for s in 'LR':
                b=lambda *n:[f'Bip01 {s} {x}' for x in n]
                for h,A,B in(('HipHalf',['Bip01 Pelvis','Bip01 Spine'],b('Thigh')),('KneeHalf',b('Thigh'),b('Calf')),('ShoulderHalf',['Bip01 Spine2','Bip01 Spine1','Bip01 Neck']+b('Clavicle'),b('UpperArm','UpTwist')),('ElbowHalf',b('UpperArm','UpTwist'),b('Forearm','ForeTwist'))):
                    x,y=sum(w.get(n,0) for n in A),sum(w.get(n,0) for n in B);m=min(x,y)
                    if m<.01:continue
                    if h=='HipHalf':m*=(1-np.clip((p[2]-.90)/.09,0,1))*np.clip((abs(p[0])-.02)/.05,0,1) # the waistband stays on the hips
                    for n in A:
                        if n in w:w[n]*=1-m/x
                    for n in B:
                        if n in w:w[n]*=1-m/y
                    w[f'Bip01 {s} {h}']=2*m
        # hem and shorts lie on each other: layers in the same place move as one
        P=np.asarray(P);I=[i for i in range(len(W)) if .80<P[i][2]<1.04 and abs(P[i][0])<.26]
        for _ in range(2):
            N={}
            for i in I:
                d2=((P[I]-P[i])**2*[1,1,1.6]).sum(1);t={}
                for j in np.nonzero(d2<.0049)[0]:
                    k=np.exp(-d2[j]/(2*.024**2));s_=sum(W[I[j]].values()) or 1
                    for n,q in W[I[j]].items():t[n]=t.get(n,0)+q/s_*k
                a=st(.80,.84,P[i][2])*(1-st(1.0,1.04,P[i][2]));z=sum(t.values());o=sum(W[i].values()) or 1;N[i]={n:t.get(n,0)/z*a+W[i].get(n,0)/o*(1-a) for n in {*t,*W[i]}}
            for i in I:W[i]=N[i]
        return W
    def dress(o,W):
        o.vertex_groups.clear();G={}
        for i,w in enumerate(W):
            w=sorted(w.items(),key=lambda q:-q[1])[:4];s=sum(q for _,q in w)
            for n,q in w:
                if q/s>.004:G.setdefault(n,o.vertex_groups.new(name=n) if n not in G else G[n]).add([i],q/s,'REPLACE')
    dress(body,twist(weights(body,arm),at(body)));done=[('Body',body,(1,.56,.30))]
    if ONLY=='wear':
        done=[]
        for h in WEAR:
            o,a=take(h);b=part(o,'body');W=weights(b,a);P=at(b);b.data.update();e={}
            for p in b.data.polygons:
                for q in p.edge_keys:e[q]=e.get(q,0)+1
            A=[[] for _ in P]
            for x,y in e:A[x].append(y);A[y].append(x)
            twins={}
            for i,q in enumerate(P):twins.setdefault(tuple(q.round(4)),[]).append(i)
            for t in twins.values():
                for i in t:A[i]+=[j for j in t if j!=i]
            edge={x for q,c in e.items() if c==1 for x in q if len(twins[tuple(P[x].round(4))])==1 or sum(1 for z in twins[tuple(P[x].round(4))])<2}
            edge={x for x in edge if P[x][2]>1.38 and np.hypot(*(P[x]-cen)[:2])<.16};seen=set();loops=[]
            for x in edge:
                if x in seen:continue
                q=[x];l={x}
                while q:
                    for z in A[q.pop()]:
                        if z in edge and z not in l:l.add(z);q.append(z)
                seen|=l;loops.append(list(l))
            loops=[l for l in loops if len(l)>7];print(h,'openings near the neck',[(len(l),P[l].mean(0).round(3).tolist(),np.ptp(P[l],axis=0).round(3).tolist()) for l in loops])
            if loops: # the opening closes round the same neck as the kit's collar does
                rg=max(loops,key=len);far=np.full(len(P),9.);import heapq;H=[]
                for v in rg:far[v]=0;heapq.heappush(H,(0.,v))
                while H:
                    d,v=heapq.heappop(H)
                    if d>far[v] or d>.12:continue
                    for z in A[v]:
                        k=d+np.linalg.norm(P[z]-P[v])
                        if k<far[z]:far[z]=k;heapq.heappush(H,(k,z))
                ar=ang(P[rg]);mv=np.zeros((len(rg),3))
                for i,(v,t) in enumerate(zip(rg,ar)):
                    w=np.exp(-.5*(np.angle(np.exp(1j*(a0-t)))/.12)**2);q=(r0*w[:,None]).sum(0)/w.sum();mv[i]=q-P[v]
                aa=ang(P);reach=.10 if h=='m019' else .05
                for i in range(len(P)):
                    if far[i]<reach:
                        w=np.exp(-.5*(np.angle(np.exp(1j*(ar-aa[i])))/.2)**2);t=1-far[i]/reach;P[i]=P[i]+(mv*w[:,None]).sum(0)/w.sum()*t*t*(3-2*t)
                print(h,'neck moved up to %.3f'%np.linalg.norm(mv,axis=1).max())
            st=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1));uv=b.data.uv_layers[0];leg=np.zeros(len(P),bool)
            for l in b.data.loops:
                q=uv.data[l.index].uv;leg[l.vertex_index]|=min(q[0],1-q[0])<.315 and q[1]>.525
            for i in np.nonzero(leg)[0]: # joggers: wide at the thigh, close at the ankle, pulled up a little so that the shoe shows
                s='L' if P[i][0]>0 else 'R';k,f=J[f'Bip01 {s} Calf'],J[f'Bip01 {s} Foot'];z=P[i][2]
                if z<k[2]:
                    t=np.clip((k[2]-z)/(k[2]-f[2]),0,1.2);c=k+(f-k)*min(t,1);g=1-.30*st(.25,1.,t);P[i][0]=c[0]+(P[i][0]-c[0])*g;P[i][1]=c[1]+.012+(P[i][1]-c[1]-.012)*g
                    if z<.16:P[i][2]=.085+(z-.02)*.55 if z>.02 else .085
            put(b,P);dress(b,twist(W,P));b['wear']=1;done.append(('Wear_'+h,b,(1,.56,.30)))
            for k in(o,a):bpy.data.objects.remove(k)
    for h in HEADS if ONLY!='wear' else []:
        o,a=take(h);hd=part(o,'head');
        if h=='m021': # he came with a bare chest: only his neck is wanted
            P=at(hd);on(hd)
            for p in hd.data.polygons:p.select=max(P[v][2] for v in p.vertices)<1.515
            bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.delete(type='FACE');bpy.ops.object.mode_set(mode='OBJECT')
        W=weights(hd,a);P=at(hd);rg=ring(hd,P);z=P[rg][:,2].mean();ar=ang(P[rg]);D=np.zeros_like(P);move=np.zeros((len(rg),3))
        for i,(v,t) in enumerate(zip(rg,ar)):
            e=np.exp(-.5*(np.angle(np.exp(1j*(a0-t)))/.12)**2);q=(r0*e[:,None]).sum(0)/e.sum();o_=(q-cen)*[1,1,0];move[i]=q+o_/np.linalg.norm(o_)*.003-[0,0,.010]-P[v]
        aa=ang(P);reach=min(.075,1.587-z)
        for i,p in enumerate(P):
            up=p[2]-z
            if up<reach and i not in rg:
                e=np.exp(-.5*(np.angle(np.exp(1j*(ar-aa[i])))/.2)**2);t=np.clip(1-max(up,0)/reach,0,1)*np.clip((.098+p[1])/.028,0,1);D[i]=(move*e[:,None]).sum(0)/e.sum()*t*t*(3-2*t)
        for i,v in enumerate(rg):D[v]=move[i]
        print(h,'neck ring',len(rg),'at %.3f'%z,'moved up to %.3f'%np.linalg.norm(move,axis=1).max());put(hd,P+D);dress(hd,W);done.append(('Head_'+h,hd,(1,.55,.26)))
        if any('opac' in m.name for m in o.data.materials):hr=part(o,'opac');dress(hr,weights(hr,a));done.append(('Hair_'+h,hr,(1,)))
        for k in(o,a):bpy.data.objects.remove(k)
    h='';bpy.data.objects.remove(man) if h!='m300' and man.name in bpy.data.objects else None;bpy.data.objects.remove(first)
    # the skeleton: only what the game moves, and the four that share out a twist
    bpy.context.view_layer.objects.active=arm;arm.name='Armature' if False else arm.name;on(arm);bpy.ops.object.mode_set(mode='EDIT');E=arm.data.edit_bones
    for b in list(E):
        if not keep(b.name):E.remove(b)
    for s in 'LR':
        for n,q in(('Forearm','ForeTwist'),('UpperArm','UpTwist')):
            b=E[f'Bip01 {s} {n}'];t=E.new(f'Bip01 {s} {q}');t.head,t.tail,t.roll=b.head,b.tail,b.roll;t.parent=b
        for q,p_,c in(('HipHalf','Bip01 Pelvis','Thigh'),('KneeHalf',f'Bip01 {s} Thigh','Calf'),('ShoulderHalf','Bip01 Spine2','UpperArm'),('ElbowHalf',f'Bip01 {s} UpperArm','Forearm')):
            b=E[f'Bip01 {s} {c}'];t=E.new(f'Bip01 {s} {q}');t.head,t.tail,t.roll=b.head,b.tail,b.roll;t.parent=E[p_]
    bpy.ops.object.mode_set(mode='OBJECT')
    if arm.animation_data:arm.animation_data_clear()
    final=[]
    for n,o,cuts in done:
        for l,c in enumerate(cuts):
            q=o.copy();q.data=o.data.copy();bpy.context.scene.collection.objects.link(q);q.name=n+(f'_{l}' if len(cuts)>1 else '');q.data.name=q.name;on(q)
            for m in list(q.modifiers):q.modifiers.remove(m)
            if c<1:m=q.modifiers.new('d','DECIMATE');m.ratio=c;bpy.ops.object.modifier_apply(modifier='d')
            q.parent=arm;bpy.context.view_layer.update();P=at(q);turned=q.matrix_world.to_3x3()
            if n=='Body' or 'Wear' in n: # where on the kit a point is, and what it belongs to
                me=q.data;me.uv_layers.new(name='place');[me.color_attributes.remove(z) for z in list(me.color_attributes)];me.color_attributes.new('zone','FLOAT_COLOR','CORNER');uv=me.uv_layers[0];u2=me.uv_layers['place'];me.uv_layers.active_index=0;co=me.color_attributes['zone'];gn=[g.name for g in q.vertex_groups];W=[{gn[g.group]:g.weight for g in v.groups} for v in me.vertices]
                for p in me.polygons:
                    cu=np.mean([uv.data[i].uv for i in p.loop_indices],0);x,y=min(cu[0],1-cu[0])*2048,(1-cu[1])*2048;torso=x>585 and (y<1870 and (x>700 or 30<y<1300)) or (x>470 and 620<y<1290);hi=np.mean([P[v][2] for v in p.vertices]);boot=hi<.22 and y>1170;inner=535<x<=725 and y<640
                    zone=.2
                    if boot:zone=.8
                    elif x<585 and y<440 or inner:zone=.4
                    elif x<535 and 640<=y<1170:zone=.6
                    elif x<585 and 415<=y<650:zone=.4
                    elif x<640 and y>1170:zone=.2
                    if n!='Body':zone=.8 if y>1400 and 430<x<870 and hi<.16 else .4 if x<645 and y<970 and hi<1.15 and not(hi>.9 and abs(np.mean([P[v][0] for v in p.vertices]))>.34) else .2
                    for i in p.loop_indices:
                        v=me.loops[i].vertex_index;u2.data[i].uv=(P[v][0],1-P[v][2]);co.data[i].color=(zone,1. if (p.normal.y if n=='Body' else (turned@p.normal).y)>0 else 0.,0,1)
            else: # where his hair grows: it does not shine like skin
                me=q.data;[me.color_attributes.remove(z) for z in list(me.color_attributes)];me.color_attributes.new('zone','FLOAT_COLOR','CORNER');co=me.color_attributes['zone'];st=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
                for l_ in me.loops:v=P[l_.vertex_index];f_=-v[1];co.data[l_.index].color=(0,0,max(st(1.722,1.748,v[2]+max(0,.05-f_)*.6),st(.0,-.03,f_)*st(1.60,1.63,v[2])),1)
            q.parent=arm;m=q.modifiers.new('a','ARMATURE');m.object=arm;final.append(q);
            if n in('Body','Head_m300','Head_m301'):print(q.name,sum(len(p.vertices)-2 for p in q.data.polygons))
    keepers=set(final)|{arm}
    for o in list(bpy.data.objects):
        if o not in keepers:bpy.data.objects.remove(o)
    bpy.ops.export_scene.gltf(filepath=OUT+('/wear.glb' if ONLY=='wear' else '/men.glb'),export_format='GLB',export_animations=False,export_materials='NONE',export_yup=True,export_vertex_color='ACTIVE',export_all_vertex_colors=True)
    print('MB %.1f'%(os.path.getsize(OUT+('/wear.glb' if ONLY=='wear' else '/men.glb'))/1e6))
if ONLY=='wear':worn()
elif ONLY=='kit':kit(1)
elif ONLY!='mesh':pictures()
if ONLY not in('pictures','kit'):mesh()
