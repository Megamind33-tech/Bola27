# The trophies of art/cups.py as models for the game, to stand in the ground before a match. python -I ar.py OUT_DIR
# (Only some: python ar.py OUT_DIR name...) Each: one mesh, the colour of its metal in the vertex colours, alpha = how rough it is (dark wood: blue above red).
import bpy,sys,os
out=sys.argv[1];here=os.path.dirname(os.path.abspath(__file__));src=open(here+'/cups.py').read()
i=src.index('for n in names:');g={'__name__':'cups'};tmp=out+'/_grey.hdr'
im=bpy.data.images.new('g',4,4,float_buffer=True);im.filepath_raw=tmp;im.file_format='HDR';im.save()
argv=sys.argv;only=argv[2:];sys.argv=['cups.py',tmp,out];exec(compile(src[:i],'cups.py','exec'),g);sys.argv=argv
MOST=3600
def done(s,name):
    dg=bpy.context.evaluated_depsgraph_get();V=[];F=[];C=[]
    for o in list(bpy.data.objects):
        if o.type not in('MESH','CURVE'):continue
        for m in o.modifiers:
            if m.type=='SUBSURF':m.levels=m.render_levels=1
        if o.type=='CURVE':o.data.bevel_resolution=2;o.data.splines[0].resolution_u=5
    bpy.context.view_layer.update();dg=bpy.context.evaluated_depsgraph_get()
    for o in list(bpy.data.objects):
        if o.type not in('MESH','CURVE'):continue
        e=o.evaluated_get(dg);me=e.to_mesh();me.calc_loop_triangles();k=len(V);V+=[tuple(o.matrix_world@v.co) for v in me.vertices];mats=o.data.materials
        for t in me.loop_triangles:
            F.append(tuple(k+j for j in t.vertices));b=mats[min(t.material_index,len(mats)-1)].node_tree.nodes['Principled BSDF'];c=b.inputs['Base Color'].default_value;C.append((c[0],c[1],c[2],b.inputs['Roughness'].default_value))
        e.to_mesh_clear()
    me=bpy.data.meshes.new(name);me.from_pydata(V,[],F);a=me.color_attributes.new('Col','BYTE_COLOR','CORNER')
    for p,c in zip(me.polygons,C):
        p.use_smooth=True
        for l in p.loop_indices:a.data[l].color=c
    o=bpy.data.objects.new(name,me);bpy.context.collection.objects.link(o)
    for q in list(bpy.data.objects):
        if q!=o:bpy.data.objects.remove(q)
    bpy.context.view_layer.objects.active=o;o.select_set(True)
    bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT');bpy.ops.mesh.remove_doubles(threshold=.0005);bpy.ops.object.mode_set(mode='OBJECT')
    n=len(o.data.polygons);d=o.modifiers.new('d','DECIMATE');d.ratio=min(1.0,MOST/n);d.use_collapse_triangulate=True;bpy.ops.object.modifier_apply(modifier='d')
    w=o.modifiers.new('e','EDGE_SPLIT');w.split_angle=.75;bpy.ops.object.modifier_apply(modifier='e')
    bpy.ops.export_scene.gltf(filepath=f'{out}/{name}.glb',export_format='GLB',use_selection=True,export_materials='NONE',export_vertex_color='ACTIVE',export_all_vertex_colors=True,export_animations=False)
    print(name,n,len(o.data.polygons),[round(v,2) for v in o.dimensions],flush=True)
g['done']=done
for n,a in g['ALL'].items():
    if not only or n in only:g['cup'](n,*a)
os.remove(tmp)
