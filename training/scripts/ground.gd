class_name Ground extends Node3D
## What stands round the pitch in a match, the light over it, and the colours of the teams.
const KITS := {
	"home": {"shirt": Color(0.045, 0.105, 0.29), "shorts": Color(0.045, 0.105, 0.29), "socks": Color(0.045, 0.105, 0.29), "boots": Color(0.7, 0.7, 0.68), "tone": Vector3(1.0, 1.0, 1.0)}, "home_b": {"shirt": Color(0.045, 0.105, 0.29), "shorts": Color(0.045, 0.105, 0.29), "socks": Color(0.045, 0.105, 0.29), "boots": Color(0.04, 0.04, 0.045), "tone": Vector3(1.55, 1.6, 1.62)}, "home_c": {"shirt": Color(0.045, 0.105, 0.29), "shorts": Color(0.045, 0.105, 0.29), "socks": Color(0.045, 0.105, 0.29), "boots": Color(0.75, 0.25, 0.04), "tone": Vector3(0.7, 0.66, 0.64)},
	"away": {"shirt": Color(0.52, 0.045, 0.05), "shorts": Color(0.75, 0.75, 0.74), "socks": Color(0.52, 0.045, 0.05), "boots": Color(0.04, 0.04, 0.045), "tone": Vector3(1.6, 1.68, 1.7)}, "away_b": {"shirt": Color(0.52, 0.045, 0.05), "shorts": Color(0.75, 0.75, 0.74), "socks": Color(0.52, 0.045, 0.05), "boots": Color(0.7, 0.7, 0.68), "tone": Vector3(0.95, 0.95, 0.95)}, "away_c": {"shirt": Color(0.52, 0.045, 0.05), "shorts": Color(0.75, 0.75, 0.74), "socks": Color(0.52, 0.045, 0.05), "boots": Color(0.55, 0.7, 0.05), "tone": Vector3(1.3, 1.3, 1.3)},
	"referee": {"shirt": Color(0.028, 0.03, 0.034), "shorts": Color(0.028, 0.03, 0.034), "socks": Color(0.028, 0.03, 0.034), "boots": Color(0.03, 0.03, 0.034), "tone": Vector3(1.0, 1.0, 1.0)}, "keeper1": {"shirt": Color(0.75, 0.68, 0.05), "shorts": Color(0.04, 0.04, 0.045), "socks": Color(0.75, 0.68, 0.05), "boots": Color(0.04, 0.04, 0.045), "tone": Vector3(1.0, 1.0, 1.0), "gloves": Color(0.78, 0.78, 0.76), "palms": Color(0.60, 0.60, 0.58), "strap": Color(0.03, 0.03, 0.035)}, "keeper2": {"shirt": Color(0.08, 0.5, 0.2), "shorts": Color(0.08, 0.5, 0.2), "socks": Color(0.08, 0.5, 0.2), "boots": Color(0.7, 0.7, 0.68), "tone": Vector3(1.5, 1.55, 1.58), "gloves": Color(0.80, 0.24, 0.03), "palms": Color(0.70, 0.70, 0.68), "strap": Color(0.03, 0.03, 0.035)}}

static func light(on: Node3D) -> DirectionalLight3D:
	var e := Environment.new(); var sky := Sky.new(); var pm := PanoramaSkyMaterial.new(); pm.panorama = load("res://assets/sky.jpg"); sky.sky_material = pm; e.background_mode = Environment.BG_SKY; e.sky = sky; e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.68, 0.76, 0.9); e.ambient_light_energy = 0.70; e.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED; e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new(); we.environment = e; on.add_child(we)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-60, 38, 0); sun.light_color = Color(1, 0.95, 0.86); sun.light_energy = 0.72; sun.shadow_enabled = false; on.add_child(sun); return sun

var crowds: Array[ShaderMaterial] = [] ## the home crowd, the visitors
var joy := 0.0
var _sun := Vector3.UP
const TIERS := [[[0.0, 1.1], [21.6, 14.6], 27], [[19.2, 18.2], [36.8, 30.3], 22]] ## [out, up] of the lowest and the highest row, how many rows

## One block of a tier with its people and its stairway, the same mesh wherever it stands: every man in it draws his own lot from where the block is. bend 0 = straight, else how wide the corner's arc is, its radius r.
func _block(tier: int, from: int, to: int, wide: float, bend: float, r: float) -> Array:
	var t: Array = TIERS[tier]; var low := Vector2(t[0][0], t[0][1]); var high := Vector2(t[1][0], t[1][1]); var n: int = t[2]
	var spot := func(s: float, k: float) -> Vector3: var q := low.lerp(high, k / n); return Vector3(-sin(s / r) * (r + q.x), q.y, cos(s / r) * (r + q.x)) if bend > 0.0 else Vector3(s, q.y, q.x)
	var v := PackedVector3Array(); var uv := PackedVector2Array(); var c := PackedColorArray(); var ix := PackedInt32Array()
	for row in range(from, to):
		var q := low.lerp(high, (row + 0.35) / n); var long := bend * (r + q.x) if bend > 0.0 else wide; var each := 0.52; var many := int((long - 1.3) / each); each = (long - 1.3) / many
		for i in many:
			var s := 1.3 + (i + 0.5 + 0.25 * (row % 2)) * each; if bend > 0.0: s *= r / (r + q.x)
			var p: Vector3 = spot.call(s, row + 0.35); var b := v.size(); var col := Color(i / 255.0, row / 255.0, 0.0, 0.8 if tier == 1 else 1.0)
			for e in [Vector2(-0.5, 0), Vector2(0.5, 0), Vector2(0.5, 1), Vector2(-0.5, 1)]: v.append(p); uv.append(e); c.append(col)
			for k in [0, 1, 2, 0, 2, 3]: ix.append(b + k)
	var people := _made(v, uv, c, ix); v = PackedVector3Array(); uv = PackedVector2Array(); c = PackedColorArray(); ix = PackedInt32Array(); var parts := 6 if bend > 0.0 else 1; var full := bend * r if bend > 0.0 else wide
	var patch := func(a: float, b: float, up: float, stair: float) -> void:
		var o := v.size(); for e in [[a, from], [b, from], [b, to], [a, to]]: v.append(spot.call(e[0], e[1]) + Vector3(0, up, 0)); uv.append(Vector2(e[0], e[1])); c.append(Color((0.85 if tier == 0 else 0.6), stair, 0))
		for k in ([0, 2, 1, 0, 3, 2] if bend > 0.0 else [0, 1, 2, 0, 2, 3]): ix.append(o + k)
	for i in parts: patch.call(full * i / parts, full * (i + 1) / parts, 0.0, 0.0)
	patch.call(0.0, 1.15, 0.05, 1.0); return [people, _made(v, uv, c, ix)]

func _made(v: PackedVector3Array, uv: PackedVector2Array, c: PackedColorArray, ix: PackedInt32Array) -> ArrayMesh:
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_TEX_UV] = uv; a[Mesh.ARRAY_COLOR] = c; a[Mesh.ARRAY_INDEX] = ix; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); m.custom_aabb = m.get_aabb().grow(1.4); return m

func _stand(hx: float, hz: float, r: float) -> void:
	for col in [Color(0.045, 0.105, 0.36), Color(0.42, 0.03, 0.035)]: var m := ShaderMaterial.new(); m.shader = load("res://fans.gdshader"); m.set_shader_parameter("atlas", load("res://assets/ground/crowd.png")); m.set_shader_parameter("sun", _sun); m.set_shader_parameter("team", col); crowds.append(m)
	var floor_ := ShaderMaterial.new(); floor_.shader = load("res://stand.gdshader"); var bend := PI / 4; var cut := [[0, 0, 9], [0, 9, 18], [0, 18, 27], [1, 0, 22]]
	for q in cut:
		var long := _block(q[0], q[1], q[2], (hx - r) * 2 / 8, 0.0, 0.0); var short := _block(q[0], q[1], q[2], (hz - r) * 2 / 4, 0.0, 0.0); var bow := _block(q[0], q[1], q[2], 0.0, bend, r)
		for k in 4:
			var n := Vector2(0, -1).rotated(PI / 2 * k); var t := Vector2(-n.y, n.x); var far := hz if k % 2 == 0 else hx; var l := (hx if k % 2 == 0 else hz) - r; var many := 8 if k % 2 == 0 else 4
			for i in many: var p := n * far + t * (l - 2.0 * l * i / many); _place(long if k % 2 == 0 else short, p, n, floor_, crowds[1 if k == 1 else 0])
			var c := n * (far - r) + t * l; for i in 2: _place(bow, c, n.rotated(bend * i), floor_, crowds[0])

func _place(b: Array, at: Vector2, n: Vector2, floor_: Material, who: Material) -> void:
	for i in 2: var m := MeshInstance3D.new(); m.mesh = b[i]; m.material_override = who if i == 0 else floor_; m.transform = Transform3D(Basis(Vector3(n.y, 0, -n.x), Vector3.UP, Vector3(n.x, 0, n.y)), Vector3(at.x, 0, at.y)); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(m)

## Rail, banners, and the people who work between the boards and the stand.
func _front(hx: float, hz: float, r: float, rail: SurfaceTool, path: Array) -> void:
	for i in path.size() - 1: for y in [1.95, 1.55]: _slab(rail, path[i], path[i + 1], [0.02, y], [0.02, y + 0.05], Vector4(), Color(0.34, 0.35, 0.37))
	var cloth := SurfaceTool.new(); cloth.begin(Mesh.PRIMITIVE_TRIANGLES); var g := RandomNumberGenerator.new(); g.seed = 5; var v := PackedVector3Array(); var uv := PackedVector2Array(); var c := PackedColorArray(); var ix := PackedInt32Array()
	var man := func(p: Vector2, n: int, up := 0.0) -> void:
		var b := v.size(); for e in [Vector2(-0.5, 0), Vector2(0.5, 0), Vector2(0.5, 1), Vector2(-0.5, 1)]: v.append(Vector3(p.x, up, p.y)); uv.append(e); c.append(Color(0, 0, n / 255.0, 1))
		for k in [0, 1, 2, 0, 2, 3]: ix.append(b + k)
	for k in 4:
		var n := Vector2(0, -1).rotated(PI / 2 * k); var t := Vector2(-n.y, n.x); var far := hz if k % 2 == 0 else hx; var l := (hx if k % 2 == 0 else hz) - r; var s := -l + g.randf_range(0.5, 2.0); var last := -1
		while s < l - 6.0:
			var w := g.randf_range(4.6, 6.6); var which := (6 + g.randi() % 2) if k == 1 else g.randi() % 6; if which == last: which = (which + 1) % 6 if k != 1 else 13 - which
			last = which; var a := n * (far - 0.05) + t * (s + w); var b := n * (far - 0.05) + t * s; _slab(cloth, [a, n], [b, n], [0.0, 0.85], [0.0, 0.95 + w / 7.0], Vector4(1, 0, 1, 0), Color(which / 8.0 + 0.06, 0.80, 0)); s += w + g.randf_range(0.4, 3.5)
		var x := -l; while x < l and k != 2: man.call(n * (far - 1.3) + t * (x + g.randf_range(0, 3)), 94); x += 13.0
		if k % 2 == 1: for i in 11: var z := -19.0 + i * 3.8 + g.randf_range(-0.8, 0.8); if absf(z) > 4.5: man.call(n * (58.4 + g.randf_range(0, 0.5)) + t * z, 95 if i % 3 else 24 + g.randi() % 40)
	var m := MeshInstance3D.new(); m.mesh = _made(v, uv, c, ix); m.material_override = crowds[0]; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(m)
	var mt := ShaderMaterial.new(); mt.shader = load("res://cloth.gdshader"); mt.set_shader_parameter("tex", load("res://assets/ground/banners.png")); _show(cloth, mt)

## The front row follows a rectangle with round corners; behind it a lower tier, a balcony with a lit band, an upper tier, a wall and a roof.
func _ready() -> void:
	_sun = -Basis.from_euler(Vector3(deg_to_rad(-60), deg_to_rad(38), 0)).z * -1.0
	var path := []; var hx := 63.0; var hz := 42.5; var r := 14.0; var u := 0.0
	for k in 4:
		var n := Vector2(0, -1).rotated(PI / 2 * k); var t := Vector2(-n.y, n.x); var far := hz if k % 2 == 0 else hx; var l := (hx if k % 2 == 0 else hz) - r
		for i in 9: path.append([n * far + t * lerpf(-l, l, i / 8.0), n, k])
		var c := n * (far - r) + t * l
		for i in range(1, 8): var q := n.rotated(PI / 2 * i / 8.0); path.append([c + q * r, q, k])
	path.append(path[0]); var stone := SurfaceTool.new(); stone.begin(Mesh.PRIMITIVE_TRIANGLES); var led := SurfaceTool.new(); led.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in path.size() - 1:
		var a: Array = path[i]; var b: Array = path[i + 1]; var w: float = a[0].distance_to(b[0]); var near: bool = a[2] == 2; var n2: Vector2 = (a[1] + b[1]).normalized(); var lit := func(up: float) -> float: var n := Vector3(-n2.x, up, -n2.y).normalized(); return 0.42 + 0.75 * maxf(n.dot(_sun), 0.0)
		_slab(stone, a, b, [0.0, 0.0], [0.0, 1.1], Vector4(), Color(0.10, 0.12, 0.16) * lit.call(0.0)); _slab(stone, a, b, [21.6, 14.6], [21.6, 17.0], Vector4(), Color(0.05, 0.05, 0.06)); _slab(stone, a, b, [21.6, 17.0], [19.2, 17.0], Vector4(), Color(0.06, 0.06, 0.07)); _slab(led, a, b, [19.2, 17.0], [19.2, 18.2], Vector4(u / 10.0, (u + w) / 10.0, 1, 0), Color.WHITE)
		_slab(stone, a, b, [36.8, 30.3], [36.8, 35.5], Vector4(), Color(0.09, 0.10, 0.12))
		if not near: _slab(stone, a, b, [38.0, 36.5], [10.0, 33.5], Vector4(), Color(0.13, 0.14, 0.16)); _slab(stone, a, b, [10.0, 33.5], [10.0, 35.2], Vector4(), Color(0.62, 0.64, 0.66) * lit.call(0.0))
		u += w
	var x := 0.0
	for q in [[Vector2(-56, -38.2), Vector2(56, -38.2)], [Vector2(57.2, -37), Vector2(57.2, 37)], [Vector2(-57.2, 37), Vector2(-57.2, -37)], [Vector2(56, 38.4), Vector2(-56, 38.4)]]: # the boards
		var l: float = q[0].distance_to(q[1]); var t: Vector2 = (q[1] - q[0]) / l; var n := Vector2(t.y, -t.x); _slab(led, [q[0], n], [q[1], n], [0.0, 0.02], [0.10, 1.05], Vector4(x / 7.0, (x + l) / 7.0, 1, 0), Color.WHITE); x += l
	_stand(hx, hz, r); _front(hx, hz, r, stone, path)
	var mt := StandardMaterial3D.new(); mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mt.vertex_color_use_as_albedo = true; _show(stone, mt)
	var lm := ShaderMaterial.new(); lm.shader = load("res://board.gdshader"); lm.set_shader_parameter("ads", load("res://assets/ground/ads.png")); _show(led, lm)

func _show(st: SurfaceTool, mt: Material) -> void: st.index(); var m := MeshInstance3D.new(); m.mesh = st.commit(); m.material_override = mt; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(m)
## A strip between two stations of the path, from [out, up] to [out, up].
func _slab(st: SurfaceTool, a: Array, b: Array, low: Array, high: Array, uv: Vector4, c: Color) -> void:
	var at := func(s: Array, q: Array) -> Vector3: var p: Vector2 = s[0] + s[1] * q[0]; return Vector3(p.x, q[1], p.y)
	var v := [at.call(a, low), at.call(b, low), at.call(b, high), at.call(a, high)]; var t := [Vector2(uv.x, uv.z), Vector2(uv.y, uv.z), Vector2(uv.y, uv.w), Vector2(uv.x, uv.w)]
	for i in [0, 2, 1, 0, 3, 2]: st.set_color(c); st.set_uv(t[i]); st.add_vertex(v[i])

func _process(dt: float) -> void: joy = maxf(joy - dt * 0.12, 0.0); for m in crowds: m.set_shader_parameter("joy", minf(joy, 1.0))
