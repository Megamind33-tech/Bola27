# The television studio, built and lit in Blender: what is behind the analysts (wide, and close with the wall out of focus) and the desk in front of them as a picture of its own. The big screen is left dark: the game draws its graphics there.
# <python with bpy> studio.py <out> wide|close|desk <samples>
import bpy,sys,math
from mathutils import Vector
OUT,WHAT,N=sys.argv[1],sys.argv[2],int(sys.argv[3]);bpy.ops.wm.read_factory_settings(use_empty=True);sc=bpy.context.scene;D=bpy.data
def mat(n,c,r=.5,m=0.,e=None,es=0.,coat=0.):
    k=D.materials.new(n);k.use_nodes=True;b=k.node_tree.nodes['Principled BSDF'];b.inputs['Base Color'].default_value=(*c,1);b.inputs['Roughness'].default_value=r;b.inputs['Specular IOR Level'].default_value=.12 if n=='screen' else .5;b.inputs['Metallic'].default_value=m
    if coat:b.inputs['Coat Weight'].default_value=coat;b.inputs['Coat Roughness'].default_value=.06
    if e:b.inputs['Emission Color'].default_value=(*e,1);b.inputs['Emission Strength'].default_value=es
    return k
NAVY=mat('navy',(.010,.022,.075),.35,.1);DARK=mat('dark',(.008,.010,.018),.28,.3);FLOOR=mat('floor',(.006,.010,.025),.10,.0,coat=1.);STEEL=mat('steel',(.35,.38,.45),.28,1.);WOOD=mat('wood',(.10,.045,.018),.35,coat=.5)
BLUE=mat('blue',(0,0,0),.5,0,(.05,.22,1.),7.);GOLD=mat('gold',(0,0,0),.5,0,(1.,.52,.06),8.);ICE=mat('ice',(0,0,0),.5,0,(.55,.75,1.),9.);SCREEN=mat('screen',(.004,.007,.02),.6,0,(.010,.030,.12),1.3);SIDE=mat('side',(.004,.007,.02),.2,0,(.02,.09,.42),1.5)
def box(at,size,m,rot=0.,bev=.012):
    bpy.ops.mesh.primitive_cube_add(size=1,location=at,rotation=(0,0,rot));o=bpy.context.object;o.scale=size;bpy.ops.object.transform_apply(location=False,rotation=False,scale=True);o.data.materials.append(m)
    if bev:b=o.modifiers.new('b','BEVEL');b.width=min(bev,min(size)*.4);b.segments=3
    return o
def arc(r0,r1,z0,z1,a0,a1,m,c=(0,0),n=72):
    v=[];f=[]
    for i in range(n+1):
        a=math.radians(a0+(a1-a0)*i/n);s,k=math.sin(a),math.cos(a)
        for r,z in((r0,z0),(r1,z0),(r1,z1),(r0,z1)):v.append((c[0]+r*s,c[1]+r*k,z))
    for i in range(n):
        for j in range(4):a=i*4+j;b=i*4+(j+1)%4;f.append((a,b,b+4,a+4))
    f+=[(3,2,1,0),(n*4,n*4+1,n*4+2,n*4+3)];me=D.meshes.new('a');me.from_pydata(v,[],f);me.materials.append(m);o=D.objects.new('a',me);sc.collection.objects.link(o);b=o.modifiers.new('b','BEVEL');b.width=.008;b.segments=2;b.limit_method='ANGLE';return o
desk=WHAT=='desk';Y=2.3 # the wall
floor=box((0,0,-.05),(16,14,.1),FLOOR,bev=0)
if not desk:
    box((0,Y+.25,1.9),(14,.2,3.8),NAVY,bev=0)
    box((0,Y+.06,1.58),(3.56,.12,2.06),STEEL);box((0,Y-.01,1.58),(3.44,.06,1.94),SCREEN,bev=0) # the big screen: 3.44 by 1.94 metres
    for s in(-1,1):
        box((s*1.95,Y-.02,1.6),(.035,.05,3.0),GOLD,bev=0)
        for i in range(9):
            x=s*(2.15+.17*i);box((x,Y-.02-.05*i*.6,1.7),(.045,.22,3.4),DARK,s*-.25);box((x+s*.05,Y+.02-.05*i*.6,1.7),(.012,.03,3.2),BLUE,bev=0)
        box((s*4.05,Y-.75,1.5),(1.05,.06,1.9),STEEL,s*-.55);box((s*4.03,Y-.80,1.5),(.98,.04,1.82),SIDE,s*-.55,0)
    for z in(.10,3.05):box((0,Y-.03,z),(3.9,.05,.022),ICE,bev=0)
    arc(3.2,3.34,0,.13,-62,62,DARK,(0,-1.6));arc(3.17,3.20,.05,.075,-62,62,BLUE,(0,-1.6)) # a step
else:
    for o in(floor,):o.is_shadow_catcher=True
    o=box((0,0,0),(.01,.01,.01),DARK)
if desk:
    C=(0,-3.0);arc(1.86,2.62,.742,.785,-52,52,WOOD,C);arc(1.84,1.865,.735,.79,-52,52,STEEL,C);arc(1.94,2.0,.04,.742,-50,50,NAVY,C);arc(1.925,1.94,.60,.625,-50,50,GOLD,C);arc(1.925,1.94,.10,.116,-50,50,BLUE,C)
    for a in range(-48,49,12):box((C[0]+1.93*math.sin(math.radians(a)),C[1]+1.93*math.cos(math.radians(a)),.36),(.012,.03,.46),STEEL,-math.radians(a))
    for x,k in((-1.12,.4),(.02,-.3),(1.2,.2)): # papers, a glass each, a tablet
        r=math.sqrt(max(2.2**2-x*x,0));y=C[1]+r;box((x,y,.788),(.21,.297,.004),mat('p',(.8,.8,.78),.7),k,0);box((x+.02,y+.01,.792),(.21,.297,.003),mat('p2',(.85,.85,.83),.7),k-.15,0)
        bpy.ops.mesh.primitive_cylinder_add(radius=.034,depth=.12,location=(x+.33,y+.06,.846));g=bpy.context.object;q=D.materials.new('g');q.use_nodes=True;b=q.node_tree.nodes['Principled BSDF'];b.inputs['Transmission Weight'].default_value=1;b.inputs['Roughness'].default_value=.02;b.inputs['IOR'].default_value=1.33;g.data.materials.append(q);bpy.ops.object.shade_smooth()
def lamp(at,to,size,power,c=(1,1,1)):
    l=D.lights.new('l','AREA');l.size=size;l.energy=power;l.color=c;o=D.objects.new('l',l);o.location=at;o.rotation_euler=(Vector(to)-Vector(at)).to_track_quat('-Z','Y').to_euler();sc.collection.objects.link(o);o.visible_camera=False
lamp((-3,-4.5,3.6),(0,0,1),1.6,150,(1.,.95,.88));lamp((3,-4.5,3.6),(0,0,1),1.6,150,(.92,.96,1.));lamp((0,.6,3.9),(0,2.3,1.4),2.2,60,(.45,.6,1.));lamp((0,-1,4),(0,-1.4,.8),1.5,60)
w=D.worlds.new('w');sc.world=w;w.use_nodes=True;w.node_tree.nodes['Background'].inputs[0].default_value=(.02,.03,.06,1);w.node_tree.nodes['Background'].inputs[1].default_value=.5
W,H=1680,756;cam=D.cameras.new('c');c=D.objects.new('c',cam);sc.collection.objects.link(c);sc.camera=c;cam.sensor_fit='VERTICAL'
V,at,to=(15.,(-1.35,-3.4,1.30),(-1.35,0,1.24)) if WHAT=='close' else (22.,(0,-6.4,1.42),(0,0,1.16)) # the same numbers as in scripts/show.gd
cam.angle_y=2*math.atan(math.tan(math.radians(V)/2)*H/720);c.location=at;c.rotation_euler=(Vector(to)-Vector(at)).to_track_quat('-Z','Y').to_euler()
if WHAT=='close':cam.dof.use_dof=True;cam.dof.focus_distance=3.4;cam.dof.aperture_fstop=1.1
r=sc.render;r.engine='CYCLES';sc.cycles.samples=N;sc.cycles.use_denoising=True;sc.cycles.device='CPU';r.resolution_x=W;r.resolution_y=H;r.film_transparent=desk;sc.view_settings.view_transform='AgX';sc.view_settings.look='AgX - Medium High Contrast';sc.view_settings.exposure=.35
r.image_settings.file_format='PNG';r.image_settings.color_mode='RGBA' if desk else 'RGB';r.filepath=f'{OUT}/studio_{WHAT}.png';bpy.ops.render.render(write_still=True)
