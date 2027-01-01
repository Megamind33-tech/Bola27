# The trophies and the coin, modelled and lit in Cycles. python cups.py STUDIO.hdr OUT name...
import bpy,sys,math,os
hdr,out=sys.argv[1:3];names=sys.argv[3:]
METAL={'gold':((1.0,.62,.17),.16),'silver':((.82,.84,.88),.15),'bronze':((.72,.36,.16),.24)}
def start(w,h,samples=72):
    bpy.ops.wm.read_factory_settings(use_empty=True);s=bpy.context.scene;s.render.engine='CYCLES';s.cycles.samples=samples;s.cycles.use_denoising=True;s.cycles.max_bounces=8;s.render.film_transparent=True;s.render.resolution_x=w;s.render.resolution_y=h;s.view_settings.view_transform='AgX';s.view_settings.look='AgX - Medium High Contrast';s.render.threads_mode='FIXED';s.render.threads=2
    W=bpy.data.worlds.new('w');s.world=W;W.use_nodes=True;n=W.node_tree;e=n.nodes.new('ShaderNodeTexEnvironment');e.image=bpy.data.images.load(hdr);n.links.new(e.outputs[0],n.nodes['Background'].inputs[0]);n.nodes['Background'].inputs[1].default_value=1.15;return s
def mat(name,c,r,metal=1.0,bump=0.0):
    m=bpy.data.materials.new(name);m.use_nodes=True;b=m.node_tree.nodes['Principled BSDF'];b.inputs['Base Color'].default_value=(*c,1);b.inputs['Roughness'].default_value=r;b.inputs['Metallic'].default_value=metal
    if bump:
        t=m.node_tree;n=t.nodes.new('ShaderNodeTexNoise');n.inputs['Scale'].default_value=34;q=t.nodes.new('ShaderNodeBump');q.inputs['Strength'].default_value=bump;q.inputs['Distance'].default_value=.02;t.links.new(n.outputs[0],q.inputs['Height']);t.links.new(q.outputs[0],b.inputs['Normal'])
    return m
def spin(prof,m,seg=128,flute=0,deep=0.0,a=0,b=0): # a profile turned on the lathe
    import bmesh;me=bpy.data.meshes.new('o');v=[];f=[];n=len(prof)
    for i in range(seg):
        t=2*math.pi*i/seg
        for k,(r,z) in enumerate(prof):q=r*(1+deep*(abs(math.cos(t*flute/2))-.5) if flute and a<=k<=b else r/r if r else 1) if r else 0;q=r*(1+deep*(abs(math.cos(t*flute/2))-.5)) if flute and a<=k<=b else r;v.append((q*math.cos(t),q*math.sin(t),z))
    for i in range(seg):
        for k in range(n-1):j=(i+1)%seg;f.append((i*n+k,j*n+k,j*n+k+1,i*n+k+1))
    me.from_pydata(v,[],f);o=bpy.data.objects.new('o',me);bpy.context.collection.objects.link(o);me.materials.append(m)
    for p in me.polygons:p.use_smooth=True
    s=o.modifiers.new('s','SUBSURF');s.levels=s.render_levels=2;return o
def tube(pts,r,m):
    c=bpy.data.curves.new('c','CURVE');c.dimensions='3D';c.bevel_depth=r;c.bevel_resolution=6;s=c.splines.new('NURBS');s.points.add(len(pts)-1)
    for i,p in enumerate(pts):s.points[i].co=(*p[:3],1);s.points[i].radius=p[3] if len(p)>3 else 1
    s.use_endpoint_u=True;s.order_u=4;s.resolution_u=16;o=bpy.data.objects.new('c',c);bpy.context.collection.objects.link(o);c.materials.append(m);return o
def ball(z,r,m,dark):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1,radius=1);o=bpy.context.object;import bmesh # an icosahedron with its corners cut off: a real football
    b=bmesh.new();b.from_mesh(o.data);bmesh.ops.delete(b,geom=[],context='VERTS');bmesh.ops.bevel(b,geom=b.verts[:],offset_type='PERCENT',offset=33.33,segments=1,affect='VERTICES');b.normal_update();fs=b.faces[:]
    for f in fs:f.material_index=1 if len(f.verts)==5 else 0
    bmesh.ops.inset_individual(b,faces=fs,thickness=.018,depth=.0);r_=bmesh.ops.triangulate(b,faces=b.faces[:]);bmesh.ops.subdivide_edges(b,edges=b.edges[:],cuts=3,use_grid_fill=True)
    for v in b.verts:v.co=v.co.normalized()
    b.to_mesh(o.data);b.free();o.data.materials.append(m);o.data.materials.append(dark);o.location=(0,0,z);o.scale=(r,r,r);o.rotation_euler=(.3,.2,.4)
    for p in o.data.polygons:p.use_smooth=True
    return o
def base(h,r,dark,m,plate):
    spin([(0,0),(r,0),(r,.03),(r*.97,h-.03),(r*.93,h),(0,h)],dark);spin([(0,h),(r*.80,h),(r*.80,h+.03),(0,h+.03)],m)
    bpy.ops.mesh.primitive_cube_add(size=1,location=(0,-r*.97,h*.48),scale=(r*.9,.03,h*.42));o=bpy.context.object;o.data.materials.append(plate);w=o.modifiers.new('b','BEVEL');w.width=.01;w.segments=3
def cam(z,d,lens=85,up=.35):
    c=bpy.data.cameras.new('c');c.lens=lens;o=bpy.data.objects.new('c',c);bpy.context.collection.objects.link(o);o.location=(0,-d,z+up);t=bpy.data.objects.new('t',None);bpy.context.collection.objects.link(t);t.location=(0,0,z);k=o.constraints.new('TRACK_TO');k.target=t;k.track_axis='TRACK_NEGATIVE_Z';k.up_axis='UP_Y';bpy.context.scene.camera=o
    for p,e,s in(((-3,-3,4),260,2),((3.5,-2,2.5),120,1.2),((0,3,4),200,2)):l=bpy.data.lights.new('l','AREA');l.energy=e;l.size=s;q=bpy.data.objects.new('l',l);bpy.context.collection.objects.link(q);q.location=p;k=q.constraints.new('TRACK_TO');k.target=t;k.track_axis='TRACK_NEGATIVE_Z';k.up_axis='UP_Y'
def done(s,name):s.render.image_settings.file_format='PNG';s.render.filepath=f'{out}/{name}.png';bpy.ops.render.render(write_still=True)
def cup(name,kind,metal):
    s=start(600,720);c,r=METAL[metal];m=mat('m',c,r);rough=mat('q',c,r+.22,1,.25);dark=mat('d',(.016,.012,.010),.28,0);plate=mat('p',METAL['gold' if metal!='silver' else 'silver'][0],.3)
    if kind=='ears': # two big handles
        base(.34,.40,dark,m,plate);spin([(0,.37),(.30,.37),(.28,.42),(.12,.48),(.07,.58),(.09,.64),(.13,.67),(.08,.70),(.10,.76),(.30,.86),(.44,1.05),(.48,1.30),(.50,1.55),(.55,1.66),(.56,1.69),(.53,1.69),(.47,1.55),(.44,1.2),(.2,.95),(0,.92)],m,128,24,.05,10,11)
        for x in(-1,1):tube([(x*.50,0,1.56,.8),(x*.72,0,1.66,1),(x*.92,0,1.48,1.1),(x*.84,0,1.20,1),(x*.60,0,1.06,.9),(x*.40,0,1.00,.8)],.035,m)
        cam(.86,6.1)
    elif kind=='tall': # slim, with a lid and a ball on top
        base(.30,.34,dark,m,plate);spin([(0,.33),(.25,.33),(.23,.38),(.07,.46),(.05,.60),(.10,.66),(.05,.72),(.07,.80),(.22,.92),(.30,1.12),(.33,1.42),(.37,1.55),(.38,1.57),(.35,1.60),(.33,1.62),(.24,1.72),(.08,1.80),(.05,1.86),(0,1.86)],m,128,16,.07,8,10);ball(2.00,.15,m,dark)
        for x in(-1,1):tube([(x*.33,0,1.46,.8),(x*.50,0,1.52,1),(x*.56,0,1.34,1),(x*.46,0,1.14,1),(x*.30,0,1.08,.8)],.024,m)
        cam(1.07,7.2)
    elif kind=='globe': # strips of metal that carry a football
        base(.28,.42,dark,m,plate);o=ball(1.52,.36,m,rough)
        for i in range(5):
            a=2*math.pi*i/5;P=[]
            for t in range(9):u=t/8;q=a+u*1.9;R=.30*(1-u)**1.2+.10+.24*u**2.4;P.append((R*math.cos(q),R*math.sin(q),.31+u*1.12,1.5-.7*abs(u-.4)))
            tube(P,.048,m)
        spin([(0,.31),(.40,.31),(.38,.36),(.15,.42),(.06,.60),(.05,.95),(.10,1.10),(0,1.16)],rough);cam(.98,6.3)
    elif kind=='urn': # a wide bowl on a tall foot, a ring of small handles, a ball resting in it
        base(.30,.40,dark,m,plate);spin([(0,.33),(.29,.33),(.27,.38),(.10,.45),(.06,.58),(.06,.72),(.11,.79),(.07,.84),(.12,.92),(.34,1.00),(.52,1.14),(.60,1.34),(.61,1.48),(.64,1.53),(.62,1.55),(.57,1.48),(.52,1.28),(.30,1.10),(0,1.06)],m,128,20,.06,9,11);ball(1.52,.40,rough,dark)
        for i in range(4):
            a=math.pi/4+math.pi*i/2;q=lambda r_,z,w:(r_*math.cos(a),r_*math.sin(a),z,w);tube([q(.60,1.42,.8),q(.76,1.46,1),q(.80,1.30,1),q(.70,1.16,1),q(.50,1.13,.8)],.026,m)
        cam(.98,6.4)
    elif kind=='wings': # two wings that close round a ball
        base(.26,.36,dark,m,plate);spin([(0,.29),(.24,.29),(.22,.34),(.09,.40),(.06,.52),(.10,.62),(0,.66)],m);ball(1.34,.27,rough,dark)
        for x in(-1,1):
            for j in range(4):
                u=j*.085;tube([(x*.04,0,.56,1.3),(x*(.34-u*.3),.02*j,.78,1.2),(x*(.60-u),.03*j,1.14,1.1),(x*(.56-u),.03*j,1.60-u*.6,.8),(x*(.34-u*.7),.02*j,2.02-u*1.2,.25)],.046,m if j%2==0 else rough)
        cam(1.02,7.0)
    elif kind=='ball': # the best of them: a ball on a stand
        base(.42,.34,dark,m,plate);spin([(0,.45),(.25,.45),(.20,.52),(.06,.62),(.05,.82),(.12,.94),(.20,1.0),(.17,1.0),(0,.95)],m);ball(1.30,.38,m,rough);cam(.86,5.9)
    elif kind=='shield':
        import bmesh;me=bpy.data.meshes.new('s');P=[]
        for t in range(49):u=t/48;a=math.pi*u;P.append((-.62+1.24*u,1.72+.06*math.sin(math.pi*u*2)**2))
        for t in range(1,48):u=t/48;P.append((.62*math.cos(u*math.pi)*(1-.25*math.sin(u*math.pi)**4),1.72-1.30*math.sin(u*math.pi)**.8))
        def plate_(k,y,d,mm):
            b=bmesh.new();vs=[b.verts.new((x*k,y,1.15+(z-1.15)*k)) for x,z in P];b.faces.new(vs);q=bpy.data.meshes.new('q');b.to_mesh(q);b.free();o=bpy.data.objects.new('q',q);bpy.context.collection.objects.link(o);q.materials.append(mm);w=o.modifiers.new('s','SOLIDIFY');w.thickness=d;v=o.modifiers.new('b','BEVEL');v.width=.022;v.segments=4;v.limit_method='ANGLE'
        plate_(1.0,.02,.07,dark);plate_(.90,-.03,.05,m);plate_(.74,-.07,.03,rough);o=ball(1.22,.30,m,dark);o.location.y=-.10;base(.40,.44,dark,m,plate);cam(.93,6.0)
    done(s,name)
def coin():
    s=start(160,160,160);m=mat('m',(1.0,.74,.24),.24);q=mat('q',(1.0,.66,.16),.48,1,.1);spin([(0,.10),(.78,.10),(.80,.13),(.96,.13),(1.0,.10),(1.0,-.10),(.96,-.13),(0,-.13)],m);ball(.06,.52,m,q).scale=(.56,.56,.13)
    for o in list(bpy.data.objects):o.rotation_euler=(math.radians(74),0,math.radians(0)) if o.type=='MESH' else o.rotation_euler
    for o in bpy.data.objects:
        if o.type=='MESH':o.location=(0,0,0) if len(o.data.materials)==1 else (0,-.08,0)
    cam(0,6.2,85,0.0);done(s,'coin')
ALL={'league0':('ears','bronze'),'league1':('ears','silver'),'league2':('ears','gold'),'league3':('tall','silver'),'league4':('tall','gold'),'league5':('globe','gold'),'street':('shield','silver'),'cup0':('shield','bronze'),'cup1':('shield','gold'),'cup2':('tall','bronze'),'cup3':('globe','silver'),'world':('globe','gold'),'cont':('urn','silver'),'champ':('wings','gold'),'player':('ball','gold'),'boot':('ball','silver')}
for n in names:
    if n=='coin':coin()
    else:cup(n,*ALL[n])
