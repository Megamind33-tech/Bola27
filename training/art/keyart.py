# Our footballers photographed with real light for the pages. python keyart.py body.json hdr out.png WIDTH HEIGHT samples cam_angle cam_height lens_frame [ball 0/1] [head_turn]
import bpy, sys, json, math, os
import numpy as np
from PIL import Image
from mathutils import Vector
src, hdr, out = sys.argv[1:4]; W, H, N = map(int, sys.argv[4:7]); turned = sys.argv[7].startswith('f'); ang, high, frame = float(sys.argv[7].lstrip('f')), float(sys.argv[8]), float(sys.argv[9]); withball = len(sys.argv) > 10 and sys.argv[10] == '1'
M = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'assets', 'men') + '/'; tmp = out + '_'
d = json.load(open(src)); near = next(p for p in d['parts'] if p['name'] == 'Near'); hair = [p for p in d['parts'] if p['name'] == 'Hair'][:1]; P = near['par']
st = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
mix = lambda a, b, t: a + (b - a) * t
def arr(n): return np.asarray(Image.open(M + n).convert('RGB'), np.float32) / 255
# the kit's cloth is dyed as man.gdshader does it, over its own unwrapping
R = 2048; kit = np.asarray(Image.open(M + 'kit_color.png').convert('RGB').resize((R, R), Image.LANCZOS), np.float32) / 255; rel = np.asarray(Image.open(M + 'kit_normal.png').convert('RGB').resize((R, R), Image.LANCZOS), np.float32) / 255
uv = np.array(near['uv'], np.float32).reshape(-1, 2); u2 = np.array(near['uv2'], np.float32).reshape(-1, 2); col = np.array(near['col'], np.float32).reshape(-1, 3); ix = np.array(near['ix'], int).reshape(-1, 3)
zone = np.zeros((R, R), np.float32); back = np.zeros((R, R), np.float32); pl = np.zeros((R, R, 2), np.float32); set_ = np.zeros((R, R), bool)
for t in ix:
    z = col[t[0], 0]
    if z < 0.1 or z > 0.9: continue
    q = uv[t] * R; a = np.floor(q.min(0) - 2).astype(int); b = np.ceil(q.max(0) + 2).astype(int); a = np.clip(a, 0, R - 1); b = np.clip(b, 1, R); X, Y = np.meshgrid(np.arange(a[0], b[0]) + .5, np.arange(a[1], b[1]) + .5)
    e = (q[1, 1] - q[2, 1]) * (q[0, 0] - q[2, 0]) + (q[2, 0] - q[1, 0]) * (q[0, 1] - q[2, 1])
    if abs(e) < 1e-9: continue
    l0 = ((q[1, 1] - q[2, 1]) * (X - q[2, 0]) + (q[2, 0] - q[1, 0]) * (Y - q[2, 1])) / e; l1 = ((q[2, 1] - q[0, 1]) * (X - q[2, 0]) + (q[0, 0] - q[2, 0]) * (Y - q[2, 1])) / e; l2 = 1 - l0 - l1; e0 = np.minimum(np.minimum(l0, l1), l2); size = max(abs(e) ** .5, 1); on = e0 > -1.5 / size * 1.5
    s = (slice(a[1], b[1]), slice(a[0], b[0])); on &= ~(set_[s] & (e0 < 0)); w = np.stack([l0, l1, l2], -1); zone[s][on] = z; back[s][on] = (w @ col[t, 1])[on]; pl[s][on] = (w @ u2[t])[on]; set_[s] |= on & (e0 >= 0)
dig = arr('digits.png')[..., 0]; badge = arr('print.png') if os.path.exists(M + 'print.png') else np.zeros((8, 8, 3), np.float32)
def look(im, x, y): h, w = im.shape[:2]; fx = np.clip(x * w - .5, 0, w - 1.001); fy = np.clip(y * h - .5, 0, h - 1.001); i = fx.astype(int); j = fy.astype(int); u = fx - i; v = fy - j; u, v = (u, v) if im.ndim == 2 else (u[..., None], v[..., None]); i2 = np.minimum(i + 1, w - 1); j2 = np.minimum(j + 1, h - 1); return (im[j, i] * (1 - u) + im[j, i2] * u) * (1 - v) + (im[j2, i] * (1 - u) + im[j2, i2] * u) * v
def fig(px, py, n): return np.where((px >= 0) & (px <= 1) & (py >= 0) & (py <= 1), look(dig, (n + np.clip(px, 0, 1)) / 10, np.clip(py, 0, 1)), 0)
def two(px, py, n): return fig(px + .5, py, n) if n < 10 else np.maximum(fig(px + .96, py, n // 10), fig(px + .04, py, n % 10))
c = lambda k, z=(.8, .8, .8): np.array(P.get(k, z), np.float32); num = int(P.get('number', 0)); x, y = pl[..., 0], pl[..., 1]
D = np.where((zone < .3)[..., None], c('shirt'), np.where((zone < .5)[..., None], c('shorts'), c('socks'))); sh = zone < .3; bk = back > .5
D = mix(D, c('print'), (two(-x / .14, (1.385 - y) / .25, num) * (sh & bk))[..., None])
px, py = x / .25 + .5, (1.262 - y) / .055; o = sh & ~bk & (px > 0) & (px < 1) & (py > 0) & (py < 1); D = mix(D, c('print'), (look(badge[..., 0], .02 + np.clip(px, 0, 1) * .96, .04 + np.clip(py, 0, 1) * .42) * o)[..., None])
px, py = (x - .088) / .062 + .5, (1.395 - y) / .062; o = sh & ~bk & (px > 0) & (px < 1) & (py > 0) & (py < 1); b = look(badge, np.clip(px, 0, 1) * .234, .508 + np.clip(py, 0, 1) * .468); D = mix(D, mix(c('print'), c('trim') * .6 + c('shirt') * .4, b[..., 2:3]), (b[..., 1] * o)[..., None])
D = mix(D, c('print'), (two((x + .125) / .05, (.735 - y) / .085, num) * ((zone > .3) & (zone < .5) & ~bk))[..., None]); D = mix(D, c('trim'), ((zone > .5) & (y > .427) & (y < .445))[..., None].astype(np.float32)); D = mix(D, c('trim'), rel[..., 2:3])
skin = st(.16, .34, (kit[..., 0] - kit[..., 2]) / np.maximum(kit[..., 0], .02)); fold = np.power(kit[..., 1:2] / .40, 1.15); cloth = D * fold; A = mix(cloth, kit * c('tone', (1, 1, 1)), skin[..., None])
g = kit[..., 1:2]; boot = mix(c('boots') * (.45 + 1.1 * st(0, .05, g)), np.float32(.72), st(.25, .6, g)); isb = (zone > .7)[..., None]; A = np.where(isb, boot, A); ro = np.where(isb[..., 0], .35, mix(.82, .50, skin)); 
def save(n, a): Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8)).save(tmp + n)
save('kit.png', A); save('skin.png', np.where(isb[..., 0], 0, skin)); save('rough.png', ro); nr = rel.copy(); nr[..., 2] = 1.0; nr[..., :2] = .5 + (nr[..., :2] - .5); save('kn.png', nr)
layer = int(P['head'])
def cut(n, mode='RGB'): i = Image.open(M + n); h, v = GRID; w, t = i.size[0] // h, i.size[1] // v; return i.convert(mode).crop((layer % h * w, layer // h * t, layer % h * w + w, layer // h * t + t))
GRID = (6, 4)
f = np.asarray(cut('heads_color.jpg'), np.float32) / 255 * c('face', (1, 1, 1)); save('head.png', f); hn = np.asarray(cut('heads_normal.jpg'), np.float32) / 255; hn[..., 2] = 1; save('hn.png', hn); cut('heads_hair.png', 'RGBA').save(tmp + 'hair.png')
# --- the scene
bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene; sc.render.engine = 'CYCLES'; sc.cycles.samples = N; sc.cycles.use_denoising = os.environ.get('RAW') is None; sc.cycles.denoiser = 'OPENIMAGEDENOISE'; sc.render.film_transparent = True; sc.render.resolution_x = W; sc.render.resolution_y = H; sc.view_settings.view_transform = 'AgX'; sc.view_settings.look = 'AgX - Medium High Contrast'; sc.view_settings.exposure = 0.35; sc.render.threads_mode = 'FIXED'; sc.render.threads = int(os.environ.get('T', '2')); sc.cycles.transparent_max_bounces = 24
fix = lambda v: np.array(v, np.float64).reshape(-1, 3)[:, [0, 2, 1]] * [1, -1, 1]
def tex(t, n, raw=False, loc=(0, 0)): e = t.nodes.new('ShaderNodeTexImage'); e.image = bpy.data.images.load(tmp + n); e.image.colorspace_settings.name = 'Non-Color' if raw else 'sRGB'; e.interpolation = 'Cubic'; return e
def mat(n): m = bpy.data.materials.new(n); m.use_nodes = True; return m, m.node_tree, m.node_tree.nodes['Principled BSDF']
def bump(t, b, n, k): x = tex(t, n, True); q = t.nodes.new('ShaderNodeNormalMap'); q.inputs[0].default_value = k; inv = t.nodes.new('ShaderNodeRGBCurve'); t.links.new(x.outputs[0], q.inputs[1]); t.nodes.remove(inv); t.links.new(q.outputs[0], b.inputs['Normal'])
mh, t, b = mat('head'); a = tex(t, 'head.png'); t.links.new(a.outputs[0], b.inputs['Base Color']); b.inputs['Roughness'].default_value = .5; b.inputs['Specular IOR Level'].default_value = .32; b.subsurface_method = 'RANDOM_WALK'; b.inputs['Subsurface Weight'].default_value = .18; b.inputs['Subsurface Radius'].default_value = (1, .3, .15); b.inputs['Subsurface Scale'].default_value = .008; bump(t, b, 'hn.png', .9)
mk, t, b = mat('kit'); a = tex(t, 'kit.png'); t.links.new(a.outputs[0], b.inputs['Base Color']); r = tex(t, 'rough.png', True); t.links.new(r.outputs[0], b.inputs['Roughness']); b.inputs['Sheen Weight'].default_value = .12; b.inputs['Specular IOR Level'].default_value = .3; bump(t, b, 'kn.png', 1.5)
mg, t, b = mat('gloves'); b.inputs['Base Color'].default_value = (.75, .76, .74, 1); b.inputs['Roughness'].default_value = .8
def mesh(n, v, ix, uv, ms, which=None):
    me = bpy.data.meshes.new(n); me.from_pydata(fix(v).tolist(), [], [tuple(q[::-1]) for q in ix.tolist()]); l = me.uv_layers.new(); vi = np.array([p.vertex_index for p in me.loops]); q = uv[vi].copy(); q[:, 1] = 1 - q[:, 1]; l.data.foreach_set('uv', q.ravel())
    for m in ms: me.materials.append(m)
    if which is not None: me.polygons.foreach_set('material_index', which)
    me.polygons.foreach_set('use_smooth', [True] * len(me.polygons)); o = bpy.data.objects.new(n, me); bpy.context.collection.objects.link(o); return o
body = mesh('body', near['v'], ix, uv, [mh, mk, mg], np.where(col[ix[:, 0], 0] < .1, 0, np.where(col[ix[:, 0], 0] > .9, 2, 1)))
import bmesh
bm = bmesh.new(); bm.from_mesh(body.data); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=.0004); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(body.data)
s = body.modifiers.new('s', 'SUBSURF'); s.render_levels = 2; s.levels = 0; s.boundary_smooth = 'PRESERVE_CORNERS'
for p in hair:
    m, t, b = mat('hair'); a = tex(t, 'hair.png'); dim = t.nodes.new('ShaderNodeHueSaturation'); dim.inputs['Value'].default_value = float(os.environ.get('HAIR', '1')); t.links.new(a.outputs[0], dim.inputs['Color']); t.links.new(dim.outputs[0], b.inputs['Base Color']); t.links.new(a.outputs[1], b.inputs['Alpha']); b.inputs['Roughness'].default_value = .85; b.inputs['Specular IOR Level'].default_value = .04; mesh('hair', p['v'], np.array(p['ix'], int).reshape(-1, 3), np.array(p['uv'], np.float32).reshape(-1, 2), [m])
if withball:
    n0 = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=M + '../ball.glb'); new = [o for o in bpy.data.objects if o not in n0]
    pts = [o.matrix_world @ Vector(q) for o in new if o.type == 'MESH' for q in o.bound_box]; mid = sum(pts, Vector()) / len(pts); rad = max((q - mid)[2] for q in pts); g = fix(d['ball'])[0]
    bm_, t, b = mat('ball'); e = t.nodes.new('ShaderNodeTexImage'); e.image = bpy.data.images.load(M + '../ball_col.jpg'); t.links.new(e.outputs[0], b.inputs['Base Color']); b.inputs['Roughness'].default_value = .38
    for o in new:
        if o.type == 'MESH': o.data.materials.clear(); o.data.materials.append(bm_)
        if o.parent is None: k = .11 / rad; o.scale = o.scale * k; o.location = Vector(g) + (o.location - mid) * k
w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True; t = w.node_tree; e = t.nodes.new('ShaderNodeTexEnvironment'); e.image = bpy.data.images.load(hdr); t.links.new(e.outputs[0], t.nodes['Background'].inputs[0]); t.nodes['Background'].inputs[1].default_value = float(os.environ.get('SKY', '.55'))
allv = fix(near['v']); mid = Vector(((allv[:, 0].min() + allv[:, 0].max()) / 2, (allv[:, 1].min() + allv[:, 1].max()) / 2, float(os.environ.get('MID', '.92')))); f = d['face'] # 0 = he looks along x
if turned: # seen from the front of his chest, turned by so many degrees
    b_ = near and col[:, 0]; s_ = (b_ > .1) & (b_ < .3); q = allv[s_ & (col[:, 1] < .5)].mean(0) - allv[s_ & (col[:, 1] > .5)].mean(0); ang += math.degrees(math.atan2(q[1], q[0]))
    h_ = allv[b_ < .1]; mid = Vector(((h_[:, 0].min() + h_[:, 0].max()) / 2, (h_[:, 1].min() + h_[:, 1].max()) / 2, h_[:, 2].max() - float(os.environ.get('DOWN', '.30'))))
view = Vector((math.cos(math.radians(ang)), math.sin(math.radians(ang)), 0))
def light(deg, up, far, size, en, colr): l = bpy.data.lights.new('l', 'AREA'); l.energy = en; l.size = size; l.color = colr; o = bpy.data.objects.new('l', l); bpy.context.collection.objects.link(o); a = math.radians(ang + deg); o.location = mid + Vector((math.cos(a) * far, math.sin(a) * far, up)); o.rotation_euler = (mid - o.location).to_track_quat('-Z', 'Y').to_euler()
light(-48, 1.9, 3.4, 1.0, 210, (1, .95, .88)); light(150, 1.7, 3.0, .7, 330, (.75, .87, 1)); light(-140, 1.2, 3.0, .6, 230, (1, .86, .7))
cam = bpy.data.cameras.new('c'); cam.lens = 85; cam.sensor_fit = 'VERTICAL'; cam.sensor_height = 24; o = bpy.data.objects.new('c', cam); bpy.context.collection.objects.link(o); dist = frame / 24 * 85; o.location = mid + view * dist + Vector((0, 0, high)); o.rotation_euler = (mid - o.location).to_track_quat('-Z', 'Y').to_euler(); sc.camera = o
sc.render.image_settings.color_mode = 'RGBA'; sc.render.filepath = out; bpy.ops.render.render(write_still=True)
