import sys,os;sys.path.insert(0,os.getcwd())
from stand import *
import random
FONT={'B':"11110 10001 11110 10001 10001 10001 11110",'O':"01110 10001 10001 10001 10001 10001 01110",'L':"10000 10000 10000 10000 10000 10000 11111",'A':"01110 10001 10001 11111 10001 10001 10001",'2':"01110 10001 00001 00110 01000 10000 11111",'7':"11111 00001 00010 00010 00100 00100 00100"}
def clear(): bpy.ops.wm.read_factory_settings(use_empty=True)
def img(p,nc=False):
    i=bpy.data.images.load(os.path.abspath(p),check_existing=True)
    if nc:i.colorspace_settings.name='Non-Color'
    return i
def materials(beauty=True):
    M={}
    def mk(n,col,rough=.5,metal=0,tex=None,scale=2.,tint=(1,1,1),em=0,alpha=1,trans=0):
        m=bpy.data.materials.new(n);m.use_nodes=True;nt=m.node_tree;p=nt.nodes['Principled BSDF'];I=p.inputs
        I['Base Color'].default_value=(*col,1);I['Roughness'].default_value=rough;I['Metallic'].default_value=metal
        if tex:
            uv=nt.nodes.new('ShaderNodeUVMap');uv.uv_map='UVMap';mp=nt.nodes.new('ShaderNodeMapping');mp.inputs['Scale'].default_value=(1/scale,)*3;nt.links.new(uv.outputs[0],mp.inputs[0])
            def t(s,nc):
                x=nt.nodes.new('ShaderNodeTexImage');x.image=img(f'src/{tex}_{s}.jpg',nc);nt.links.new(mp.outputs[0],x.inputs[0]);return x
            c=t('col',0);mx=nt.nodes.new('ShaderNodeMix');mx.data_type='RGBA';mx.blend_type='MULTIPLY';mx.inputs[0].default_value=1;mx.inputs[7].default_value=(*tint,1);nt.links.new(c.outputs[0],mx.inputs[6]);out=mx.outputs[2]
            if beauty: # rain streaks and stains, long scale
                g=nt.nodes.new('ShaderNodeNewGeometry');mm=nt.nodes.new('ShaderNodeMapping');mm.inputs['Scale'].default_value=(1.3,.5,.16);nt.links.new(g.outputs['Position'],mm.inputs[0])
                no=nt.nodes.new('ShaderNodeTexNoise');no.inputs['Scale'].default_value=1.2;no.inputs['Detail'].default_value=8;nt.links.new(mm.outputs[0],no.inputs[0])
                r=nt.nodes.new('ShaderNodeMapRange');r.inputs[1].default_value=.35;r.inputs[2].default_value=.7;r.inputs[3].default_value=.62;r.inputs[4].default_value=1.08;nt.links.new(no.outputs[0],r.inputs[0])
                m2=nt.nodes.new('ShaderNodeVectorMath');m2.operation='SCALE';nt.links.new(out,m2.inputs[0]);nt.links.new(r.outputs[0],m2.inputs['Scale']);out=m2.outputs[0]
            nt.links.new(out,I['Base Color']);nt.links.new(t('rgh',1).outputs[0],I['Roughness'])
            nm=nt.nodes.new('ShaderNodeNormalMap');nt.links.new(t('nor',1).outputs[0],nm.inputs[1]);nt.links.new(nm.outputs[0],I['Normal'])
        if em:I['Emission Color'].default_value=(*col,1);I['Emission Strength'].default_value=em
        if trans:I['Transmission Weight'].default_value=trans;I['IOR'].default_value=1.05
        I['Alpha'].default_value=alpha;M[n]=m;return m
    mk('tread',(.4,.4,.4),tex='tread',scale=2.4,tint=(.9,.9,.88));mk('cast',(.5,.5,.5),tex='cast',scale=2.2,tint=(.86,.86,.84));mk('wall',(.5,.5,.5),tex='wall',scale=3.,tint=(.95,.94,.9))
    mk('yellow',(.72,.42,.02),.7);mk('steel',(.62,.63,.64),.32,1);mk('steeldark',(.022,.024,.027),.45,.3);mk('steelwhite',(.72,.73,.72),.42)
    mk('green',(.008,.07,.038),.42);mk('white',(.78,.78,.76),.45);mk('panel',(.33,.32,.30),.6);mk('dark',(.03,.03,.032),.7);mk('turfmat',(.014,.055,.02),.95)
    mk('sign',(.02,.45,.16),.5,em=.7);mk('lamp',(1,.86,.66),em=14);mk('flood',(1,.97,.92),em=25);mk('leather',(.012,.05,.03),.4)
    mk('deck',(.55,.57,.57),.4,.0);mk('poly',(.86,.9,.9),.35,trans=.75);mk('glass',(.75,.86,.84),.03,alpha=.22);mk('ribbon',(.008,.09,.045),.3,em=1.2)
    s=mk('seat',(1,1,1),.38)
    nt=s.node_tree;oi=nt.nodes.new('ShaderNodeObjectInfo');nt.links.new(oi.outputs['Color'],nt.nodes['Principled BSDF'].inputs['Base Color'])
    l=mk('led',(0,0,0),.25);nt=l.node_tree;p=nt.nodes['Principled BSDF'];x=nt.nodes.new('ShaderNodeTexImage');x.image=img('src/ads.png');uv=nt.nodes.new('ShaderNodeUVMap');uv.uv_map='UVMap';oi=nt.nodes.new('ShaderNodeObjectInfo')
    sc=nt.nodes.new('ShaderNodeMapping');sc.inputs['Scale'].default_value=(1,1/6,1);nt.links.new(uv.outputs[0],sc.inputs[0]);ad=nt.nodes.new('ShaderNodeVectorMath');nt.links.new(sc.outputs[0],ad.inputs[0]);co=nt.nodes.new('ShaderNodeCombineXYZ');nt.links.new(oi.outputs['Alpha'],co.inputs[1]);nt.links.new(co.outputs[0],ad.inputs[1]);nt.links.new(ad.outputs[0],x.inputs[0]);nt.links.new(x.outputs[0],p.inputs['Emission Color']);p.inputs['Emission Strength'].default_value=1.6
    b=mk('ball',(1,1,1));nt=b.node_tree;p=nt.nodes['Principled BSDF']
    c=nt.nodes.new('ShaderNodeTexImage');c.image=img('src/ball_col.png');nt.links.new(c.outputs[0],p.inputs['Base Color'])
    o=nt.nodes.new('ShaderNodeTexImage');o.image=img('src/ball_orm.png',1);se=nt.nodes.new('ShaderNodeSeparateColor');nt.links.new(o.outputs[0],se.inputs[0]);nt.links.new(se.outputs[1],p.inputs['Roughness'])
    n=nt.nodes.new('ShaderNodeTexImage');n.image=img('src/ball_nor.png',1);nm=nt.nodes.new('ShaderNodeNormalMap');nm.uv_map='UVMap';nt.links.new(n.outputs[0],nm.inputs[1]);nt.links.new(nm.outputs[0],p.inputs['Normal'])
    return M
FACES=[((1,0,0),(0,1,0),(0,0,1)),((0,1,0),(-1,0,0),(0,0,1)),((-1,0,0),(0,-1,0),(0,0,1)),((0,-1,0),(1,0,0),(0,0,1)),((0,0,1),(0,1,0),(-1,0,0)),((0,0,-1),(0,1,0),(1,0,0))]
def ball(M,n=24,name='ball',R=.1098):
    b=B(name);pad=10/1024
    for k,(a,u,w) in enumerate(FACES):
        a,u,w=V(a),V(u),V(w);cy,cx=divmod(k,4);t=lambda i:math.tan((i/n*2-1)*math.pi/4)
        P=lambda i,j:(a+u*t(i)+w*t(j)).normalized()*R
        T=lambda i,j:((cx+pad+(1-2*pad)*i/n)/4,1-(cy+1-pad-(1-2*pad)*j/n)/2)
        for j in range(n):
            for i in range(n):
                q=[(i,j),(i+1,j),(i+1,j+1),(i,j+1)];b.poly([P(*c) for c in q],'ball',[T(*c) for c in q])
    o=b.obj(M);weld(o);smooth(o,180);return o
def weld(o,d=1e-5):
    import bmesh;m=bmesh.new();m.from_mesh(o.data);bmesh.ops.remove_doubles(m,verts=m.verts,dist=d);m.to_mesh(o.data);m.free()
def smooth(o,ang):
    o.data.shade_smooth()
    if ang<180:
        o.data.set_sharp_from_angle(angle=math.radians(ang))
def text_mask():
    lit=set();x0=-(6*6-1)*3/2
    for c,ch in enumerate('BOLA27'):
        for r,row in enumerate(FONT[ch].split()):
            for q,on in enumerate(row):
                if on=='1':lit.add((c*6+q,6-r))
    return lit,x0
LIT,_=text_mask()
def seat_col(x,row,upper,rng):
    g=(.010,.115,.055);w=(.74,.75,.72);c=g
    if upper:
        px=math.floor((x+35*1.56/2)/1.56);py=(row-7)//2 if row>=7 else -1
        if (px,py) in LIT:c=w
    elif row in(0,1):c=(.70,.10,.012)
    f=rng.uniform(.86,1.08);return tuple(min(1,a*f) for a in c)
