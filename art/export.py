# Modules -> GLB with baked light, plus the turf reflectance tile and light constants.
from scene import *
from mathutils import Matrix
G=os.path.abspath('../../../../..') if 0 else os.path.abspath('g');os.makedirs(G,exist_ok=True)
what=sys.argv[1]
def sel(o):
    bpy.ops.object.select_all(action='DESELECT');o.select_set(True);bpy.context.view_layer.objects.active=o
def glb(o,n):
    sel(o);o.location=(0,0,0);bpy.ops.export_scene.gltf(filepath=f'{G}/{n}.glb',use_selection=True,export_materials='PLACEHOLDER',export_tangents=False,export_yup=True,export_normals=True,export_texcoords=True)
def cyc(spp):
    s=bpy.context.scene;s.render.engine='CYCLES';s.cycles.samples=spp;s.cycles.use_denoising=False;s.cycles.max_bounces=6;s.cycles.transparent_max_bounces=16;return s
def save(i,n):
    from scipy.ndimage import distance_transform_edt,gaussian_filter
    a=np.empty(i.size[0]*i.size[1]*4,'f4');i.pixels.foreach_get(a);return a.reshape(i.size[1],i.size[0],4)[::-1]
NIGHT=what[0]=='n'
if NIGHT:what=what[1:]
def night():
    s=bpy.context.scene;w=bpy.data.worlds.new('w');s.world=w;w.use_nodes=True;b=w.node_tree.nodes['Background'];b.inputs[0].default_value=(.10,.17,.42,1);b.inputs[1].default_value=.07
    def area(loc,to,sx,sy,p,c=(1,.965,.90)):
        l=bpy.data.lights.new('f','AREA');l.shape='RECTANGLE';l.size=sx;l.size_y=sy;l.energy=p;l.color=c;l.spread=math.radians(110);o=bpy.data.objects.new('f',l);s.collection.objects.link(o);o.location=loc;o.rotation_euler=(V(to)-V(loc)).to_track_quat('-Z','Y').to_euler()
    P=float(os.environ.get('FLOOD','26000'))
    area((0,-82,31),(0,-22,0),110,1.2,P);area((0,9.6,27.3),(0,-40,0),128,1.0,P)
    for sx in(-1,1):area((sx*74,-60,30),(sx*10,-20,0),1.5,40,P*.35)
    p=next(o for o in bpy.data.objects if o.type=='MESH' and o.data.materials and o.data.materials[0].name=='soil');p.data.materials[0].node_tree.nodes['Principled BSDF'].inputs[0].default_value=(.045,.085,.022,1)
if what in('0','1'):
    v=int(what);M,lay=assemble(turf=False)
    if NIGHT:
        night();M['flood'].node_tree.nodes['Principled BSDF'].inputs['Emission Strength'].default_value=0;M['ribbon'].node_tree.nodes['Principled BSDF'].inputs['Emission Strength'].default_value=4;M['lamp'].node_tree.nodes['Principled BSDF'].inputs['Emission Strength'].default_value=9
    else:sky()
    idx=8 if v==0 else 9
    o=bpy.data.objects[f'bay{idx}'];o.data=o.data.copy();sel(o)
    o.data.uv_layers.new(name='LM');o.data.uv_layers.active=o.data.uv_layers['LM']
    bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT');bpy.ops.uv.lightmap_pack(PREF_CONTEXT='ALL_FACES',PREF_PACK_IN_ONE=True,PREF_BOX_DIV=24,PREF_MARGIN_DIV=.08);bpy.ops.object.mode_set(mode='OBJECT')
    im=bpy.data.images.new('lm',1536 if NIGHT else 2048,1536 if NIGHT else 2048,float_buffer=True,alpha=True);im.colorspace_settings.name='Non-Color'
    for sl in o.material_slots:
        m=sl.material=sl.material.copy();n=m.node_tree.nodes.new('ShaderNodeTexImage');n.image=im;m.node_tree.nodes.active=n;n.select=True
    s=cyc(64 if NIGHT else 48);b=s.render.bake;b.use_pass_direct=b.use_pass_indirect=True;b.use_pass_color=False;b.margin=6;t=time.time()
    bpy.ops.object.bake(type='DIFFUSE',pass_filter={'DIRECT','INDIRECT'});print('bake',time.time()-t,flush=True)
    a=save(im,'x')[...,:3]
    # seam-safe light denoise: median of 3x3
    from scipy.ndimage import median_filter
    a=median_filter(a,size=(3,3,1));np.save(f'{G}/{"n" if NIGHT else ""}lm{v}.npy',a.astype('f2'));print('mean',a[a.sum(-1)>0].mean(0),np.percentile(a,99.5))
    # per-seat light
    b=B('p');S=bay(v)[1];X=-NB*BAY/2+idx*BAY
    for (x,y,z,r,k) in S:b.poly([(X+x-.15,y-.02,z+.84),(X+x+.15,y-.02,z+.84),(X+x+.15,y+.14,z+.98),(X+x-.15,y+.14,z+.98)],'white')
    p=b.obj(M);bpy.context.scene.collection.objects.link(p);p.visible_shadow=False;p.visible_diffuse=False;at=p.data.color_attributes.new('L','FLOAT_COLOR','CORNER');p.data.color_attributes.active_color=at;sel(p);s.cycles.samples=160
    s.render.bake.target='VERTEX_COLORS';bpy.ops.object.bake(type='DIFFUSE',pass_filter={'DIRECT','INDIRECT'},target='VERTEX_COLORS')
    c=np.empty(len(at.data)*4,'f4');at.data.foreach_get('color',c);c=c.reshape(-1,4,4).mean(1)[:,:3]
    json.dump([[*q,*map(float,l)] for q,l in zip(S,c)],open(f'{G}/{"n" if NIGHT else ""}seats{v}.json','w'));print('seat light',c.min(0),c.max(0))
    if not NIGHT:o.location=(0,0,0);glb(o,['bay','bay_vom'][v])
    print('done',flush=True)
else:
    clear();M=materials(False);C=bpy.context.scene.collection
    for l in(0,1,2):
        o=seat(l).obj(M);weld(o,1e-4);smooth(o,50);C.objects.link(o);glb(o,f'seat{l}');C.objects.unlink(o)
    for f,n,a in((board,'board',30),(dugout,'dugout',40),(end,'end',30)):
        o=f().obj(M);smooth(o,a);C.objects.link(o);glb(o,n);C.objects.unlink(o)
    for n,d in((24,'ball'),(8,'ball_lod1')):
        o=ball(M,n,d);C.objects.link(o);glb(o,d);C.objects.unlink(o)
    # near-camera blades for the phone build: fewer, wider
    m=turf_mesh('blades',5,M['green'],nb=15000,size=1.,lean=.45);o=bpy.data.objects.new('blades',m);C.objects.link(o)
    co=np.empty(len(m.vertices)*3,'f4');m.vertices.foreach_get('co',co);co=co.reshape(-1,5,3);mid=co[:,:2].mean(1,keepdims=True);mm=co[:,2:4].mean(1,keepdims=True)
    co[:,:2]=mid+(co[:,:2]-mid)*1.25;co[:,2:4]=mm+(co[:,2:4]-mm)*1.25;m.vertices.foreach_set('co',co.ravel())
    q=np.empty(len(m.vertices)*4,'f4');m.attributes['blade'].data.foreach_get('color',q);q=q.reshape(-1,4)
    uv=m.uv_layers.new(name='UVMap');li=np.empty(len(m.loops),'i4');m.loops.foreach_get('vertex_index',li);uv.data.foreach_set('uv',q[li][:,:2].ravel());glb(o,'blades');C.objects.unlink(o)
    # turf tile: straight-down reflectance and normal under a white sky
    clear();s=cyc(96);w=bpy.data.worlds.new('w');s.world=w;w.use_nodes=True;w.node_tree.nodes['Background'].inputs[0].default_value=(1,1,1,1)
    tm=turf_mat()
    for n in tm.node_tree.nodes:
        if n.type=='TEX_NOISE':n.inputs['Scale'].default_value=0
    t=turf_mesh('t',3,tm)
    for i in(-1,0,1):
        for j in(-1,0,1):
            o=bpy.data.objects.new('t',t);o.location=(20+i,-20+j,0);s.collection.objects.link(o)
    bpy.ops.mesh.primitive_plane_add(size=4,location=(20.5,-19.5,0));m=bpy.data.materials.new('soil');m.use_nodes=True;m.node_tree.nodes['Principled BSDF'].inputs[0].default_value=(.022,.045,.01,1);bpy.context.object.data.materials.append(m)
    c=bpy.data.cameras.new('c');c.type='ORTHO';c.ortho_scale=1;o=bpy.data.objects.new('c',c);o.location=(20.5,-19.5,3);s.collection.objects.link(o);s.camera=o
    s.render.resolution_x=s.render.resolution_y=1024;s.view_settings.view_transform='Raw';s.render.image_settings.file_format='OPEN_EXR';s.render.filepath=f'{G}/turf.exr';bpy.ops.render.render(write_still=True)
    i=bpy.data.images.load(f'{G}/turf.exr');a=save(i,'')[...,:3];print('turf mean',a.mean((0,1)));np.save(f'{G}/turf.npy',a)
    # sun and sky constants
    i=bpy.data.images.load(os.path.abspath('src/sky.hdr'));h=save(i,'')[...,:3].astype('f8');H,W=h.shape[:2]
    th=(np.arange(H)+.5)/H*np.pi;dw=np.sin(th)*(np.pi/H)*(2*np.pi/W);L=h.sum(-1);y,x=np.unravel_index(L.argmax(),L.shape)
    yy,xx=np.mgrid[:H,:W];near=((yy-y)**2+((xx-x)*np.sin(th[y]))**2)<(W*2.2/360)**2
    sun=(h*near[...,None]*dw[:,None,None]).sum((0,1))/np.pi;sk=(h*(~near)[...,None]*(dw*np.clip(np.cos(th),0,1))[:,None,None]).sum((0,1))/np.pi
    json.dump(dict(sun=sun.tolist(),sky=sk.tolist(),elev=90-float(np.degrees(th[y])),u=float((x+.5)/W)),open(f'{G}/light.json','w'));print(open(f'{G}/light.json').read())
