# Parts of the towns round the courts, out of Poly Haven models (CC0). <python with bpy> parts.py <folder of downloaded models> <out> windows|leaves|props|tree
# windows: sixteen windows and doors seen from straight ahead; leaves: clumps, bushes, a palm leaf with alpha; props and tree: meshes cut down, as npz.
import bpy,sys,math,numpy as np
from mathutils import Vector,Matrix
from PIL import Image
IN,OUT,WHAT=sys.argv[1:4];D=bpy.data
def start(sky=1.0,samples=32):
    bpy.ops.wm.read_factory_settings(use_empty=True);s=bpy.context.scene;s.render.engine='CYCLES';s.cycles.samples=samples;s.cycles.use_denoising=True;s.render.film_transparent=True;s.view_settings.view_transform='Standard';s.render.image_settings.color_mode='RGBA'
    W=D.worlds.new('w');s.world=W;W.use_nodes=True;b=W.node_tree.nodes['Background'];b.inputs[1].default_value=sky;b.inputs[0].default_value=(1,1,1,1);return s
def load(a):was=set(D.objects);bpy.ops.import_scene.gltf(filepath=f'{IN}/{a}/{a}.gltf');return [o for o in D.objects if o not in was]
def shot(s,c,w,h,name,px,py,back=30):
    cam=D.cameras.get('c') or D.cameras.new('c');cam.type='ORTHO';cam.ortho_scale=max(w,h);o=D.objects.get('c') or D.objects.new('c',cam)
    if o.name not in s.collection.objects:s.collection.objects.link(o)
    o.location=(c[0],c[1]-back,c[2]);o.rotation_euler=(math.pi/2,0,0);s.camera=o;k=max(px/w,py/h);s.render.resolution_x=max(int(w*k),4);s.render.resolution_y=max(int(h*k),4);s.render.filepath=f'{OUT}/{name}.png';bpy.ops.render.render(write_still=True);return Image.open(s.render.filepath).convert('RGBA').resize((px,py),Image.LANCZOS)
def flat(name,col,rough=.6):
    m=D.materials.new(name);m.use_nodes=True;b=m.node_tree.nodes['Principled BSDF'];b.inputs['Base Color'].default_value=(*col,1);b.inputs['Roughness'].default_value=rough;return m
def plane(x0,x1,z0,z1,y,m):
    me=D.meshes.new('p');me.from_pydata([(x0,y,z0),(x1,y,z0),(x1,y,z1),(x0,y,z1)],[],[(0,1,2,3)]);me.materials.append(m);o=D.objects.new('p',me);bpy.context.scene.collection.objects.link(o);return o
if WHAT=='windows':
    s=start(1.0);ob={o.name:o for o in load('modular_urban_apartments_facade')};W=s.world.node_tree;env=W.nodes.new('ShaderNodeTexEnvironment');env.image=D.images.load(f'{IN}/kloofendal_48d_partly_cloudy_puresky.hdr');lp=W.nodes.new('ShaderNodeLightPath');mx=W.nodes.new('ShaderNodeMixRGB');mx.inputs[1].default_value=(1,1,1,1);W.links.new(lp.outputs['Is Glossy Ray'],mx.inputs[0]);W.links.new(env.outputs[0],mx.inputs[2]);W.links.new(mx.outputs[0],W.nodes['Background'].inputs[0])
    g=D.materials['modular_urban_apartments_facade_glass'];g.use_nodes=True;n=g.node_tree;n.nodes.clear();o_=n.nodes.new('ShaderNodeOutputMaterial');mi=n.nodes.new('ShaderNodeMixShader');mi.inputs[0].default_value=.30;t=n.nodes.new('ShaderNodeBsdfTransparent');t.inputs[0].default_value=(.8,.86,.86,1);gl=n.nodes.new('ShaderNodeBsdfGlossy');gl.inputs['Roughness'].default_value=.03;no=n.nodes.new('ShaderNodeTexNoise');no.inputs['Scale'].default_value=1.3;bu=n.nodes.new('ShaderNodeBump');bu.inputs['Strength'].default_value=.5;bu.inputs['Distance'].default_value=.25
    tc=n.nodes.new('ShaderNodeNewGeometry');n.links.new(tc.outputs['Position'],no.inputs['Vector']);n.links.new(no.outputs[0],bu.inputs['Height']);n.links.new(bu.outputs[0],gl.inputs['Normal']);n.links.new(t.outputs[0],mi.inputs[1]);n.links.new(gl.outputs[0],mi.inputs[2]);n.links.new(mi.outputs[0],o_.inputs[0])
    trims=[m for m in D.materials if 'trim' in m.name or 'objects' in m.name];white=flat('white',(.80,.79,.75));dark=flat('dark',(.05,.055,.06));room=flat('room',(.012,.013,.016));keep={o.name:[q.material for q in o.material_slots] for o in ob.values()}
    cur=flat('cur',(.7,.66,.58));q=cur.node_tree;wv=q.nodes.new('ShaderNodeTexWave');wv.inputs['Scale'].default_value=3.2;wv.inputs['Distortion'].default_value=1.5;rp=q.nodes.new('ShaderNodeValToRGB');rp.color_ramp.elements[0].color=(.34,.31,.27,1);rp.color_ramp.elements[1].color=(.80,.76,.68,1);ge=q.nodes.new('ShaderNodeNewGeometry');q.links.new(ge.outputs['Position'],wv.inputs['Vector']);q.links.new(wv.outputs[0],rp.inputs[0]);q.links.new(rp.outputs[0],q.nodes['Principled BSDF'].inputs['Base Color'])
    lit=flat('lit',(1,.7,.35));lit.node_tree.nodes['Principled BSDF'].inputs['Emission Color'].default_value=(1,.62,.28,1);lit.node_tree.nodes['Principled BSDF'].inputs['Emission Strength'].default_value=1.1
    def paint(o,m):
        for sl in o.material_slots:
            if sl.material is not g:sl.material=m
    sheet=Image.new('RGBA',(1024,1024));size={}
    A=[('window_centered_large_01',white,'c'),('window_centered_large_01',white,'d'),('window_centered_small_01',white,'c'),('window_centered_small_01',white,'d'),('window_centered_double_01',white,'h'),('window_centered_large_02',dark,'h'),('window_centered_small_02',dark,'c'),('window_centered_large_03',white,'h'),
       ('door_centered_small_01',flat('g',(.05,.16,.11)),'d'),('door_centered_large_01',flat('r',(.30,.035,.03)),'d'),('door_centered_small_02',flat('b',(.07,.15,.28)),'d'),('door_offset_small_01',flat('w',(.22,.11,.05)),'d'),None,None,('window_centered_large_02',flat('k',(.16,.20,.22)),'l'),('window_centered_small_02',white,'l')]
    for i,a in enumerate(A):
        for o in list(D.objects):
            if o.type=='MESH':o.hide_render=True
        cell=None
        if a:
            o=ob[a[0]];o.hide_render=False;paint(o,a[1]);P=[o.matrix_world@Vector(c) for c in o.bound_box];x0,x1=min(p.x for p in P),max(p.x for p in P);z0,z1=min(p.z for p in P),max(p.z for p in P);y=max(p.y for p in P);w=x1-x0;ex=[plane(x0,x1,z0,z1,y+.9,lit if a[2]=='l' else room)]
            if a[2] in 'ch':
                k=.30 if a[2]=='h' else .46
                ex+=[plane(x0,x0+w*k,z0,z1,y+.10,cur),plane(x1-w*k,x1,z0,z1,y+.10,cur)]
            cell=shot(s,((x0+x1)/2,0,(z0+z1)/2),w-.02,z1-z0-.02,f'w{i}',256,256);size[i]=(w,z1-z0)
            for e in ex:D.objects.remove(e)
        elif i==12:
            d=load('rollershutter_door') if __import__('os').path.exists(f'{IN}/rollershutter_door') else []
            steel=flat('st',(.34,.36,.37),.4);ex=[]
            for k in range(26):ex.append(plane(0,2.6,k*.1,k*.1+.085,0,steel));ex.append(plane(0,2.6,k*.1+.085,(k+1)*.1,.05,dark))
            cell=shot(s,(1.3,0,1.3),2.58,2.58,'w12',256,256);size[i]=(2.6,2.6)
            for e in ex:D.objects.remove(e)
        else:
            fr=flat('fr',(.07,.09,.10),.4);ex=[plane(0,3.4,0,2.7,1.6,room)]
            for x in(0,1.1,2.25,3.32):ex.append(plane(x,x+.08,0,2.7,-.02,fr))
            for z in(0,.42,2.62):ex.append(plane(0,3.4,z,z+(.40 if z==0 else .08),-.01,fr))
            rng=np.random.default_rng(4)
            for r in range(4):
                ex.append(plane(.1,3.3,.5+r*.52,.53+r*.52,1.2,white))
                for b in range(15):
                    h=rng.uniform(.14,.36);x=.14+b*.21;ex.append(plane(x,x+rng.uniform(.10,.19),.53+r*.52,.53+r*.52+h,1.1,flat('b%d%d'%(r,b),tuple(rng.uniform(.05,.75,3)))))
            ex.append(plane(0,3.4,.42,2.7,0,g));cell=shot(s,(1.7,0,1.35),3.38,2.68,'w13',256,256);size[i]=(3.4,2.7)
            for e in ex:D.objects.remove(e)
        sheet.paste(cell,(i%4*256,i//4*256))
    sheet.save(f'{OUT}/windows.png');print(size)
elif WHAT=='leaves':
    s=start(1.5,24);big=Image.new('RGBA',(2048,1024));o=load('jacaranda_tree')[0]
    me=o.data;n=len(me.vertices);V=np.empty(n*3,np.float32);me.vertices.foreach_get('co',V);V=V.reshape(-1,3)@np.array(o.matrix_world.to_3x3()).T+np.array(o.matrix_world.translation);m=np.empty(len(me.polygons),np.int32);me.polygons.foreach_get('material_index',m);ls=np.empty(len(me.polygons),np.int32);me.polygons.foreach_get('loop_start',ls);lv=np.empty(len(me.loops),np.int32);me.loops.foreach_get('vertex_index',lv);first=lv[ls];k=[q.name for q in me.materials];leaf=[i for i,q in enumerate(k) if 'leaves' in q][0];L=V[first[m==leaf]];print(len(L),L.min(0),L.max(0))
    from scipy.cluster.vq import kmeans2
    rng=np.random.default_rng(3);C,_=kmeans2(L[rng.choice(len(L),30000)],130,seed=5,minit='++');from scipy.spatial import cKDTree as KT
    sub=L[rng.choice(len(L),60000)];d,a=KT(C).query(sub);R=np.array([np.sqrt((d[a==i]**2).mean())*1.5 if (a==i).any() else 1 for i in range(len(C))]);np.savez(f'{OUT}/crown.npz',C=C,R=R)
    D.objects.remove(o);b=load('searsia_lucida')
    for q in b:q.hide_render=True
    for j,nme in enumerate('cdef'): # the upper half of four of them: what a tree is hung with
        q=D.objects[f'searsia_lucida_{nme}_LOD0'];q.hide_render=False;P=[q.matrix_world@Vector(c) for c in q.bound_box];x0,x1=min(p.x for p in P),max(p.x for p in P);z1=max(p.z for p in P);w=min(x1-x0,z1*.62);big.paste(shot(s,((x0+x1)/2,0,z1-w/2),w,w,f'leaf{j}',512,512),(j%2*512,j//2*512));q.hide_render=True
    for j,nme in enumerate(['searsia_lucida_a_LOD0','searsia_lucida_b_LOD0']):
        q=D.objects[nme];q.hide_render=False;P=[q.matrix_world@Vector(c) for c in q.bound_box];x0,x1=min(p.x for p in P),max(p.x for p in P);z1=max(p.z for p in P);im=shot(s,((x0+x1)/2,0,z1/2),x1-x0,z1,f'bush{j}',512,512);big.paste(im,(1024+j*512,0));q.hide_render=True;print('bush',j,x1-x0,z1)
    # a palm leaf: a bent rib with narrow leaves hanging from it
    gr=flat('palm',(.10,.17,.045),.5);rb=flat('rib',(.20,.19,.07),.5);vs=[];fs=[];rng=np.random.default_rng(1)
    for i in range(84):
        u=i/84;x=u*4;z=1.1*math.sin(u*2.3)-.9*u*u
        for sd in(-1,1):
            l=(.95*math.sin(min(u*1.15+.12,1)*math.pi)**.6+.08)*rng.uniform(.85,1.1);k=len(vs);a=math.radians(58-30*u+rng.uniform(-5,5));dx,dz=math.cos(a)*l,sd*math.sin(a)*l;w=.032;vs+=[(x-w,0,z),(x+w,0,z),(x+dx*.6+w*.8,.0,z+dz*.6-.02),(x+dx,0,z+dz-.10*l)];fs.append((k,k+1,k+2,k+3))
    for i in range(40):
        u=i/40;v=(i+1)/40;f=lambda u:(u*4,-.01,1.1*math.sin(u*2.3)-.9*u*u);a,b2=f(u),f(v);k=len(vs);w=.035*(1-u)+.008;vs+=[(a[0],a[1],a[2]-w),(b2[0],b2[1],b2[2]-w),(b2[0],b2[1],b2[2]+w),(a[0],a[1],a[2]+w)];fs.append((k,k+1,k+2,k+3))
    N=D.meshes.new('palm');N.from_pydata(vs,[],fs);N.materials.append(gr);N.materials.append(rb);N.polygons.foreach_set('material_index',[0]*168+[1]*40);c=D.objects.new('palm',N);s.collection.objects.link(c);big.paste(shot(s,(2.2,0,.35),4.6,2.3,'palm',512,256),(1024,512));D.objects.remove(c)
    # iron fence, balcony rail
    ir=flat('iron',(.03,.032,.035),.4);ex=[plane(i*.125,i*.125+.02,.0,1.9,0,ir) for i in range(16)]+[plane(0,2,z,z+.035,-.01,ir) for z in(.18,1.62)];big.paste(shot(s,(1,0,1),2,2,'fence',512,512),(1536,512))
    for e in ex:D.objects.remove(e)
    ex=[plane(i*.11,i*.11+.018,0,1,0,ir) for i in range(18)]+[plane(0,2,.96,1.0,-.01,ir),plane(0,2,.06,.09,-.01,ir)];big.paste(shot(s,(1,0,.5),2,1,'rail',512,256),(1024,768))
    big.save(f'{OUT}/leaves.png')
else:
    def mesh(obs,tris,cell):
        V=[];U=[];K=[];T=[];dg=bpy.context.evaluated_depsgraph_get;tot=sum(sum(len(p.vertices)-2 for p in o.data.polygons) for o in obs);mats=[]
        for o in obs:
            bpy.context.view_layer.objects.active=o
            d=o.modifiers.new('d','DECIMATE');d.ratio=min(1,max(tris/tot,24/max(len(o.data.polygons),1)));d.use_collapse_triangulate=True
        g=dg()
        for o in obs:
            e=o.evaluated_get(g);me=e.to_mesh();uv=me.uv_layers.active.data if me.uv_layers.active else None
            for p in me.polygons:
                mt=me.materials[p.material_index];
                if mt not in mats:mats.append(mt)
                t=[]
                for li in p.loop_indices:
                    v=o.matrix_world@me.vertices[me.loops[li].vertex_index].co;nn=(o.matrix_world.to_3x3()@me.corner_normals[li].vector).normalized();t.append(len(V));V.append((*v,*nn));U.append(tuple(uv[li].uv) if uv else (0,0));K.append(mats.index(mt))
                T.append(t)
        return np.array(V,np.float32),np.array(U,np.float32),np.array(K),np.array(T),mats
    if WHAT=='tree':
        start();o=load('jacaranda_tree')[0];me=o.data;k=[i for i,q in enumerate(me.materials) if 'leaves' not in q.name];m=np.empty(len(me.polygons),np.int32);me.polygons.foreach_get('material_index',m);import bmesh;b=bmesh.new();b.from_mesh(me);tr=[i for i,q in enumerate(me.materials) if 'trunk' in q.name][0];bmesh.ops.delete(b,geom=[f for f in b.faces if f.material_index!=tr],context='FACES');b.to_mesh(me);b.free();V,U,K,T,mt=mesh([o],900,0);np.savez(f'{OUT}/trunk.npz',V=V,U=U,T=T);print('trunk',len(T),V[:,:3].min(0),V[:,:3].max(0));print([n.image.filepath for n in mt[0].node_tree.nodes if n.type=='TEX_IMAGE'])
    else:
        sheet=Image.new('RGB',(1024,1024),(128,128,128));c=0
        for a,tris in(('covered_car',700),('street_lamp_01',420),('utility_box_01',90),('metal_trash_can',260),('exterior_aircon_unit',160),('wooden_picnic_table',170)):
            start();ob=[o for o in load(a) if o.type=='MESH']
            if a in('metal_trash_can','exterior_aircon_unit'):ob=sorted(ob,key=lambda o:o.name)[:2] if a=='metal_trash_can' else ob[:1]
            V,U,K,T,mt=mesh(ob,tris,c);cell=[]
            for q in mt:
                ims=[n.image for n in q.node_tree.nodes if n.type=='TEX_IMAGE' and n.image and 'diff' in n.image.name.lower()] if q else []
                if ims:sheet.paste(Image.open(bpy.path.abspath(ims[0].filepath)).convert('RGB').resize((256,256),Image.LANCZOS),(c%4*256,c//4*256));cell.append(c);c+=1
                else:cell.append(-1)
            uv=np.array([((u%1*252+2+cell[k]%4*256)/1024,((1-v)%1*252+2+cell[k]//4*256)/1024) if cell[k]>=0 else (.99,.99) for (u,v),k in zip(U,K)],np.float32);P=V[:,:3];V[:,:3]-=[(P[:,0].min()+P[:,0].max())/2,(P[:,1].min()+P[:,1].max())/2,P[:,2].min()];np.savez(f'{OUT}/{a}.npz',V=V,U=uv,T=T);print(a,len(T),V[:,:3].min(0).round(2),V[:,:3].max(0).round(2),cell)
        sheet.paste((200,200,200),(960,960,1024,1024));sheet.save(f'{OUT}/props.png')
