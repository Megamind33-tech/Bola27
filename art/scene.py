from build import *
import numpy as np,time
def turf_mesh(name,seed,mat,nb=34000,size=1.,lean=.45):
    r=np.random.default_rng(seed);x=r.uniform(0,size,nb);y=r.uniform(0,size,nb)
    h=r.normal(.027,.0045,nb).clip(.013,.042);w=r.uniform(.0011,.0021,nb);a=r.uniform(0,6.283,nb)
    dx=r.normal(0,.42,nb);dy=r.normal(lean,.38,nb);c,s=np.cos(a)*w,np.sin(a)*w
    P=np.zeros((nb,5,3));lx=dx*h;ly=dy*h
    for j,(t,ww) in enumerate([(0,1),(0,-1),(.55,.85),(.55,-.85),(1,0)]):
        P[:,j,0]=x+lx*t**1.7+c*ww;P[:,j,1]=y+ly*t**1.7+s*ww;P[:,j,2]=h*(t-.18*t*t*np.hypot(dx,dy))
    me=bpy.data.meshes.new(name);me.vertices.add(nb*5);me.vertices.foreach_set('co',P.ravel())
    b=np.arange(nb)[:,None]*5;L=(b+np.array([0,1,3,0,3,2,2,3,4])).ravel()
    me.loops.add(len(L));me.loops.foreach_set('vertex_index',L);me.polygons.add(nb*3);me.polygons.foreach_set('loop_start',np.arange(nb*3)*3)
    at=me.attributes.new('blade','FLOAT_COLOR','POINT');q=r.uniform(0,1,nb);v=np.zeros((nb,5,4));v[:,:,0]=q[:,None];v[:,:,1]=np.array([0,0,.55,.55,1]);v[:,:,3]=1;at.data.foreach_set('color',v.ravel())
    me.materials.append(mat);me.update();return me
def turf_mat():
    m=bpy.data.materials.new('turf');m.use_nodes=True;nt=m.node_tree;N=nt.nodes;K=nt.links.new;p=N['Principled BSDF']
    def ma(op,a,b=None,c=None):
        n=N.new('ShaderNodeMath');n.operation=op
        for i,v in enumerate((a,b,c)):
            if v is None:continue
            if isinstance(v,(int,float)):n.inputs[i].default_value=v
            else:K(v,n.inputs[i])
        return n.outputs[0]
    g=N.new('ShaderNodeNewGeometry');s=N.new('ShaderNodeSeparateXYZ');K(g.outputs['Position'],s.inputs[0]);x,y=s.outputs[0],s.outputs[1]
    w=lambda e,h=.06:ma('LESS_THAN',ma('ABSOLUTE',e),h)
    ax=ma('ABSOLUTE',x);inp=ma('MULTIPLY',ma('LESS_THAN',ax,52.5),ma('LESS_THAN',ma('ABSOLUTE',ma('ADD',y,34)),34.))
    rad=ma('SQRT',ma('ADD',ma('MULTIPLY',x,x),ma('MULTIPLY',ma('ADD',y,34),ma('ADD',y,34))))
    L=[w(ma('ADD',y,.06)),w(ma('ADD',y,67.94)),w(x),w(ma('SUBTRACT',rad,9.15)),ma('LESS_THAN',rad,.11),w(ma('SUBTRACT',ax,52.44))]
    yc=ma('ABSOLUTE',ma('ADD',y,34))
    for d,hw in((16.5,20.16),(5.5,9.16)):
        L.append(ma('MULTIPLY',w(ma('SUBTRACT',ax,52.5-d)),ma('LESS_THAN',yc,hw+.06)));L.append(ma('MULTIPLY',w(ma('SUBTRACT',yc,hw)),ma('GREATER_THAN',ax,52.5-d)))
    o=L[0]
    for q in L[1:]:o=ma('MAXIMUM',o,q)
    line=ma('MULTIPLY',o,inp)
    a=N.new('ShaderNodeAttribute');a.attribute_name='blade';sp=N.new('ShaderNodeSeparateColor');K(a.outputs['Color'],sp.inputs[0])
    r=N.new('ShaderNodeValToRGB');e=r.color_ramp.elements;e[0].color=(.028,.085,.010,1);e[1].color=(.105,.185,.032,1);e.new(.6).color=(.058,.140,.016,1);e.new(.95).color=(.17,.19,.055,1);K(sp.outputs[0],r.inputs[0])
    no=N.new('ShaderNodeTexNoise');no.inputs['Scale'].default_value=.35;no.inputs['Detail'].default_value=7;K(g.outputs['Position'],no.inputs[0])
    f=ma('MULTIPLY',ma('ADD',ma('MULTIPLY',sp.outputs[1],.75),.35),ma('ADD',ma('MULTIPLY',no.outputs[0],.9),.55))
    sc=N.new('ShaderNodeVectorMath');sc.operation='SCALE';K(r.outputs[0],sc.inputs[0]);K(f,sc.inputs['Scale'])
    mx=N.new('ShaderNodeMix');mx.data_type='RGBA';mx.inputs[7].default_value=(.74,.76,.72,1);K(sc.outputs[0],mx.inputs[6])
    K(ma('MULTIPLY',line,ma('ADD',ma('MULTIPLY',sp.outputs[1],.35),.62)),mx.inputs[0]);K(mx.outputs[2],p.inputs['Base Color'])
    p.inputs['Roughness'].default_value=.48;p.inputs['Specular IOR Level'].default_value=.35
    tr=N.new('ShaderNodeBsdfTranslucent');K(mx.outputs[2],tr.inputs[0]);ms=N.new('ShaderNodeMixShader');ms.inputs[0].default_value=.32;K(p.outputs[0],ms.inputs[1]);K(tr.outputs[0],ms.inputs[2]);K(ms.outputs[0],N['Material Output'].inputs[0]);return m
def assemble(turf=True,seats=True,lod=0):
    clear();M=materials();C=bpy.context.scene.collection;add=C.objects.link;rng=random.Random(27)
    b0,s0=bay(0);b1,s1=bay(1);o=[b0.obj(M),b1.obj(M)];[smooth(x,35) for x in o]
    se=seat(lod).obj(M);weld(se,1e-4);smooth(se,50);X0=-NB*BAY/2;layout=[]
    for i in range(NB):
        v=i%2;q=bpy.data.objects.new(f'bay{i}',o[v].data);q.location=(X0+i*BAY,0,0);add(q)
        for (x,y,z,row,k) in (s1 if v else s0):
            up=z>UPP['z0']-.01;wx=X0+i*BAY+x;c=seat_col(wx,row,up,rng);layout.append((wx,y,z,*c))
            if seats:
                t=bpy.data.objects.new('s',se.data);t.location=(wx,y,z);t.rotation_euler=(rng.gauss(0,.012),0,rng.gauss(0,.008));t.color=(*c,1);add(t)
    e=end().obj(M);add(e);e.location.x=X0-.3
    e2=bpy.data.objects.new('e2',e.data);e2.location.x=-X0;add(e2)
    bd=board().obj(M);dg=dugout().obj(M);smooth(dg,40)
    for i in range(NB):
        xx=X0+i*BAY
        if abs(xx+4)<18 and abs(xx+4)>5:continue
        t=bpy.data.objects.new('ad',bd.data);t.location.x=xx;t.color=(1,1,1,(5-(i*5)%6)/6);add(t)
    for x in(-18.5,11.5):
        t=bpy.data.objects.new('dug',dg.data);t.location=(x,0,0);add(t)
    bpy.ops.mesh.primitive_plane_add(size=1,location=(0,-34,-.0005));p=bpy.context.object;p.scale=(136,75,1)
    m=bpy.data.materials.new('soil');m.use_nodes=True;m.node_tree.nodes['Principled BSDF'].inputs[0].default_value=(.022,.045,.010,1);m.node_tree.nodes['Principled BSDF'].inputs['Roughness'].default_value=1;p.data.materials.append(m)
    if turf:
        tm=turf_mat();T=[turf_mesh(f't{i}',i,tm) for i in range(4)]
        for i in range(-66,66):
            up=(math.floor(i/5.25)%2)  # stripes 5.25 m wide, true lean direction
            for j in range(-70,3):
                t=bpy.data.objects.new('t',T[rng.randrange(4)]);
                if up:t.location=(i+1,j+1,0);t.rotation_euler.z=math.pi
                else:t.location=(i,j,0)
                add(t)
    return M,layout
def sky(az_from=(-.62,-.72),strength=1.):
    s=bpy.context.scene;w=bpy.data.worlds.new('w');s.world=w;w.use_nodes=True;nt=w.node_tree
    i=bpy.data.images.load(os.path.abspath('src/sky.hdr'));a=np.empty(i.size[0]*i.size[1]*4,'f4');i.pixels.foreach_get(a);a=a.reshape(i.size[1],i.size[0],4)[...,:3].sum(-1)
    y,x=np.unravel_index(a.argmax(),a.shape);u=x/a.shape[1];el=(y/a.shape[0]-.5)*180;sun=-(u-.5)*2*math.pi+math.pi # blender equirect: u=.5 is -Y..; verified by render
    ang=math.atan2(-math.cos(0),0)
    e=nt.nodes.new('ShaderNodeTexEnvironment');e.image=i;c=nt.nodes.new('ShaderNodeTexCoord');mp=nt.nodes.new('ShaderNodeMapping');nt.links.new(c.outputs['Generated'],mp.inputs[0]);nt.links.new(mp.outputs[0],e.inputs[0]);nt.links.new(e.outputs[0],nt.nodes['Background'].inputs[0])
    # Cycles: u = atan2(d.y,-d.x)/2pi + .5  -> direction angle in image space
    t=(u-.5)*2*math.pi;d=(-math.cos(t),math.sin(t));have=math.atan2(d[1],d[0]);want=math.atan2(az_from[1],az_from[0]);mp.inputs['Rotation'].default_value[2]=have-want+math.pi
    nt.nodes['Background'].inputs[1].default_value=strength;print('sun elevation',el,flush=True);return el
def cam(loc,look,lens,f=None,focus=None):
    s=bpy.context.scene;c=bpy.data.cameras.new('c');o=bpy.data.objects.new('c',c);s.collection.objects.link(o);o.location=loc;o.rotation_euler=(V(look)-V(loc)).to_track_quat('-Z','Y').to_euler();c.lens=lens;s.camera=o;c.clip_start=.01;c.clip_end=1000
    if f:c.dof.use_dof=True;c.dof.aperture_fstop=f;c.dof.focus_distance=(V(focus)-V(loc)).length
def render(out,w,h,spp,exp=0):
    s=bpy.context.scene;s.render.engine='CYCLES';c=s.cycles;c.samples=spp;c.use_denoising=True;c.denoiser='OPENIMAGEDENOISE';c.max_bounces=8;c.transparent_max_bounces=24;c.sample_clamp_indirect=6;c.adaptive_threshold=.03
    s.render.resolution_x=w;s.render.resolution_y=h;s.view_settings.view_transform='AgX';s.view_settings.look='AgX - Punchy';s.view_settings.exposure=exp;s.render.use_persistent_data=True;s.render.image_settings.file_format='PNG';s.render.filepath=os.path.abspath(out);t=time.time();bpy.ops.render.render(write_still=True);print(out,round(time.time()-t),'s',flush=True)
SHOTS={'ball':((-.40,-3.32,.15),(.03,-2.2,.185),42,5.6,(0,-2.2,.12)),'tv':((-6,-78,17),(0,0,8.5),30,None,None),'low':((-41,-7,1.65),(4,15,10.5),24,None,None),'seats':((13.2,14.2,6.2),(-14,26,12.5),26,None,None)}
def put_ball(M,loc=(0,-2.2,.1098+.010),rot=(.4,.3,.6)):
    b=ball(M);bpy.context.scene.collection.objects.link(b);b.location=loc;b.rotation_euler=rot;return b
if __name__=='__main__':
    names,w,h,spp=sys.argv[1].split(','),int(sys.argv[2]),int(sys.argv[3]),int(sys.argv[4]);t=time.time()
    M,_=assemble();sky();b=put_ball(M);print('built',time.time()-t,flush=True)
    # turn a print panel to the lens
    q=[V(v).normalized() for v in((0,1,1.618),)][0];d=(V(SHOTS['ball'][0])-b.location).normalized()+V((.35,0,.15));b.rotation_mode='QUATERNION';b.rotation_quaternion=q.rotation_difference(d.normalized())
    for n in names:cam(*SHOTS[n]);render(f'out/{n}_{w}.png',w,h,spp,float(sys.argv[5]) if len(sys.argv)>5 else 0)
