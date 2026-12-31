# The keys and the stick, modelled and rendered with real light (Blender's Cycles). python keys.py STUDIO.hdr OUT names...
import bpy, sys, math
from mathutils import Vector
hdr, out, names = sys.argv[1], sys.argv[2], sys.argv[3:]
def mat(n, c, metal, rough, coat=0.0, glow=0.0):
    m = bpy.data.materials.new(n); m.use_nodes = True; b = m.node_tree.nodes['Principled BSDF']; b.inputs['Base Color'].default_value = (*c, 1); b.inputs['Metallic'].default_value = metal; b.inputs['Roughness'].default_value = rough; b.inputs['Coat Weight'].default_value = coat; b.inputs['Coat Roughness'].default_value = 0.05
    if glow: b.inputs['Emission Color'].default_value = (*c, 1); b.inputs['Emission Strength'].default_value = glow
    return m
def lathe(n, p, m, seg=128): # a profile [(r, z)...] turned round
    v = [(r * math.cos(2 * math.pi * i / seg), r * math.sin(2 * math.pi * i / seg), z) for r, z in p for i in range(seg)]; f = [(k * seg + i, k * seg + (i + 1) % seg, (k + 1) * seg + (i + 1) % seg, (k + 1) * seg + i) for k in range(len(p) - 1) for i in range(seg)]
    me = bpy.data.meshes.new(n); me.from_pydata(v, [], f); o = bpy.data.objects.new(n, me); bpy.context.collection.objects.link(o); me.materials.append(m)
    for q in me.polygons: q.use_smooth = True
    return o
def tube(pts, r, m, closed): # a lit line lying in the glass
    c = bpy.data.curves.new('s', 'CURVE'); c.dimensions = '3D'; c.bevel_depth = r; c.bevel_resolution = 6; s = c.splines.new('POLY'); s.points.add(len(pts) - 1); s.use_cyclic_u = closed; c.use_fill_caps = True
    for i, p in enumerate(pts): s.points[i].co = (*p, 0.12, 1)
    o = bpy.data.objects.new('s', c); bpy.context.collection.objects.link(o); c.materials.append(m); o.scale.z = 0.5; o.location.z = 0.075
SIGN = {'PASS': (0.12, 0.32, 1.0), 'LOB': (1.0, 0.10, 0.07), 'SHOOT': (1.0, 0.16, 0.55), 'THROUGH': (0.03, 0.75, 0.32)}
for n in names:
    bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene; sc.render.engine = 'CYCLES'; sc.cycles.samples = 96; sc.cycles.use_denoising = False; sc.render.film_transparent = True; sc.render.resolution_x = sc.render.resolution_y = 320; sc.view_settings.view_transform = 'Standard'; sc.render.threads_mode = 'FIXED'; sc.render.threads = 2
    w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True; t = w.node_tree; e = t.nodes.new('ShaderNodeTexEnvironment'); e.image = bpy.data.images.load(hdr); t.links.new(e.outputs[0], t.nodes['Background'].inputs[0]); t.nodes['Background'].inputs[1].default_value = 0.75
    steel = mat('steel', (0.42, 0.44, 0.47), 1.0, 0.24); glass = mat('glass', (0.012, 0.014, 0.018), 0.0, 0.18, 1.0); rubber = mat('rubber', (0.030, 0.031, 0.034), 0.0, 0.55); deep = mat('deep', (0.008, 0.009, 0.011), 0.0, 0.42, 0.4)
    if n == 'base':
        lathe('rim', [(0.985, -0.1), (0.995, 0.02), (0.98, 0.07), (0.955, 0.085), (0.93, 0.07), (0.915, 0.02), (0.91, -0.08)], steel); lathe('bowl', [(0.91, -0.02), (0.80, -0.10), (0.50, -0.20), (0.0001, -0.24)], deep)
    elif n == 'cap':
        k = [(0.97, -0.30), (0.99, -0.05), (0.975, 0.06), (0.93, 0.13), (0.87, 0.155), (0.80, 0.14), (0.60, 0.075), (0.30, 0.035), (0.0001, 0.025)]; lathe('cap', k, rubber)
        for i in range(48): # grip round the edge
            a = 2 * math.pi * i / 48; bpy.ops.mesh.primitive_uv_sphere_add(radius=0.030, location=(0.935 * math.cos(a), 0.935 * math.sin(a), 0.125), segments=12, ring_count=8); bpy.context.object.data.materials.append(rubber)
        lathe('ring', [(0.72, 0.112), (0.70, 0.122), (0.68, 0.104)], steel)
    else:
        lathe('rim', [(0.985, -0.1), (0.995, 0.03), (0.98, 0.09), (0.95, 0.11), (0.915, 0.10), (0.90, 0.05)], steel); lathe('face', [(0.905, 0.03), (0.88, 0.075), (0.80, 0.098), (0.60, 0.118), (0.30, 0.13), (0.0001, 0.133)], glass)
        if n in SIGN:
            m = mat('lit', SIGN[n], 0.0, 0.3, 0.6, 1.6); r = 0.30; y = 0.18
            if n == 'PASS': tube([(-r * .85, y - r * .85), (r * .85, y + r * .85)], 0.042, m, False); tube([(-r * .85, y + r * .85), (r * .85, y - r * .85)], 0.042, m, False)
            if n == 'LOB': tube([(r * math.cos(a * math.pi / 32), y + r * math.sin(a * math.pi / 32)) for a in range(64)], 0.042, m, True)
            if n == 'SHOOT': q = r * .86; tube([(-q, y - q), (q, y - q), (q, y + q), (-q, y + q)], 0.042, m, True)
            if n == 'THROUGH': tube([(r * 1.12 * math.cos(math.pi / 2 + a * 2 * math.pi / 3), y - 0.05 + r * 1.12 * math.sin(math.pi / 2 + a * 2 * math.pi / 3)) for a in range(3)], 0.042, m, True)
    bpy.ops.object.light_add(type='AREA', location=(-1.6, 2.2, 3.0)); l = bpy.context.object; l.data.energy = 90; l.data.size = 1.6; l.rotation_euler = (Vector((0, 0, 0)) - l.location).to_track_quat('-Z', 'Y').to_euler()
    c = bpy.data.cameras.new('c'); c.type = 'ORTHO'; c.ortho_scale = 2.04; o = bpy.data.objects.new('c', c); bpy.context.collection.objects.link(o); o.location = (0, 0, 5); sc.camera = o; sc.render.filepath = '%s/%s.png' % (out, n); sc.render.image_settings.color_mode = 'RGBA'; bpy.ops.render.render(write_still=True)
