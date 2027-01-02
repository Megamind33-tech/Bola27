class_name Pitch extends Node3D
## The ground: grass, white lines, and the shadows on it. Made to cost a phone as little as possible.
static var shade: ShaderMaterial
static var masts: ShaderMaterial ## the same under lamps, for the men alone: four shadows
var lines := MeshInstance3D.new()
var grass: ShaderMaterial
var floor_ := MeshInstance3D.new()

func _init(sun: Vector3) -> void:
	shade = ShaderMaterial.new(); shade.shader = load("res://shade.gdshader"); shade.render_priority = 1; shade.set_shader_parameter("sun", sun); masts = shade.duplicate()
	var g := MeshInstance3D.new(); var pl := PlaneMesh.new(); pl.size = Vector2(240, 200); pl.subdivide_width = 23; pl.subdivide_depth = 19; g.mesh = pl; var gm := ShaderMaterial.new(); gm.shader = load("res://grass.gdshader"); grass = gm; floor_ = g; gm.set_shader_parameter("tex", Pic.of("res://assets/grass.jpg")); g.material_override = gm; g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(g)
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); _path(st, [Vector2(-52.5, -34), Vector2(52.5, -34), Vector2(52.5, 34), Vector2(-52.5, 34)], true); _path(st, [Vector2(0, -34), Vector2(0, 34)], false)
	var round := []; for i in 72: round.append(Vector2.from_angle(TAU * i / 72) * 9.15)
	_path(st, round, true)
	for s in [-1.0, 1.0]: _path(st, [Vector2(52.5 * s, -20.16), Vector2(36 * s, -20.16), Vector2(36 * s, 20.16), Vector2(52.5 * s, 20.16)], false); _path(st, [Vector2(52.5 * s, -9.16), Vector2(47 * s, -9.16), Vector2(47 * s, 9.16), Vector2(52.5 * s, 9.16)], false)
	for s in [-1.0, 1.0]:
		var bow := []; for i in 13: bow.append(Vector2(41.5 * s, 0) + Vector2(-s, 0).rotated(lerpf(-0.925, 0.925, i / 12.0)) * 9.15)
		_path(st, bow, false); _path(st, [Vector2(41.42 * s, 0), Vector2(41.58 * s, 0)], false)
		for z in [-1.0, 1.0]:
			var c := []; for i in 10: c.append(Vector2(52.5 * s, 34 * z) + Vector2(-s, 0).rotated(PI / 2 * i / 9.0 * (s * z)))
			_path(st, c, false)
	_path(st, [Vector2(-0.08, 0), Vector2(0.08, 0)], false)
	var m := lines; m.mesh = st.commit(); var lm := ShaderMaterial.new(); lm.shader = load("res://line.gdshader"); m.material_override = lm; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(m)

func _path(st: SurfaceTool, p: Array, closed: bool) -> void:
	var n := p.size(); var half := 0.3
	for i in (n if closed else n - 1):
		var a: Vector2 = p[i]; var b: Vector2 = p[(i + 1) % n]; var d := (b - a).normalized(); var o := d.orthogonal() * half
		if n < 9: a -= d * (0.06 if closed or i > 0 else 0.0); b += d * (0.06 if closed or i < n - 2 else 0.0)
		for q in [[a, -half], [b, -half], [a, half], [b, -half], [b, half], [a, half]]: st.set_uv(Vector2(q[1], 0)); var e: Vector2 = q[0] + o * signf(q[1]); st.add_vertex(Vector3(e.x, 0, e.y))

## Everything under this node throws its shadow on the ground.
static func cast(on: Node) -> void:
	for m: MeshInstance3D in on.find_children("*", "MeshInstance3D", true, false): if m.visible and not m.has_meta("small") and (m.material_override != null or m.skin != null): _casts.append(m); _throw(m)
## Under lamps the ball and the goals throw four shadows as well: the same shape four times, COLOR.r 0, 0.25, 0.5, 0.75 (see shade.gdshader).
static var _casts := []
static var _lit := false
static func lamps(on: bool) -> void:
	_lit = on; _casts = _casts.filter(func(m): return is_instance_valid(m)); for m in _casts: _throw(m)
static func _throw(m: MeshInstance3D) -> void:
	var f: MeshInstance3D = m.get_node_or_null("Lamps"); m.material_overlay = null if _lit else shade
	if _lit and f == null and m.mesh: f = MeshInstance3D.new(); f.name = "Lamps"; f.mesh = _four(m.mesh); f.material_override = masts; f.set_meta("small", true); f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; f.custom_aabb = m.mesh.get_aabb().grow(8.0); m.add_child(f)
	if f: f.visible = _lit
static func _four(from: Mesh) -> Mesh:
	var box := from.get_aabb(); if absf(box.size.x - box.size.y) < 0.02 * box.size.x and absf(box.size.x - box.size.z) < 0.02 * box.size.x: var s := SphereMesh.new(); s.radius = box.size.x * 0.5; s.height = box.size.x; s.radial_segments = 14; s.rings = 7; from = s
	var v := PackedVector3Array(); var c := PackedColorArray(); var x := PackedInt32Array()
	for i in from.get_surface_count():
		var a := from.surface_get_arrays(i); var p: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var ix := PackedInt32Array() if a[Mesh.ARRAY_INDEX] == null else a[Mesh.ARRAY_INDEX] as PackedInt32Array
		if ix.is_empty(): ix = PackedInt32Array(range(p.size()))
		for k in 4:
			var at := v.size(); v.append_array(p); for q in p.size(): c.append(Color(k * 0.25, 0, 0))
			for q in ix: x.append(at + q)
	var o := []; o.resize(Mesh.ARRAY_MAX); o[Mesh.ARRAY_VERTEX] = v; o[Mesh.ARRAY_COLOR] = c; o[Mesh.ARRAY_INDEX] = x; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, o); return m
