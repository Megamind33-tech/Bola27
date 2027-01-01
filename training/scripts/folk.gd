class_name Folk extends Node3D
## People who have come to watch, standing close round the court or sitting on a few boards: real ones in everyday clothes (art/folk.py), all of one side in a single mesh. They follow the ball, clap and cheer, chat, and some film it with a telephone. Others only pass by in the street.
static var _all := [] ## of every person: [uv, dye, triangles]
static var _moves: ImageTexture
var joy := 0.0
var woe := 0.0
var skin := ShaderMaterial.new()
var _sides := [] ## [mesh, which way out, how far]
var _t := 0.0
var _dark: MeshInstance3D
static var _wide := 0
static var _rows := 0
static func _read() -> void:
	if _moves: return
	var f := FileAccess.open("res://assets/folk/folk.bin", FileAccess.READ); var many := f.get_32(); _wide = f.get_32(); _rows = f.get_32(); var kinds := f.get_32(); var sizes := []
	for k in kinds: f.get_32()
	for k in many: sizes.append([f.get_32(), f.get_32(), f.get_32(), f.get_32(), f.get_32(), f.get_float(), f.get_float(), f.get_float()])
	for q in sizes: _all.append([f.get_buffer(q[0] * 36).to_float32_array(), f.get_buffer(q[2] * 12).to_int32_array(), f.get_buffer(q[3] * 12).to_int32_array(), q[0], q[1], q[6], q[7], f.get_buffer(q[4] * 12).to_int32_array()])
	var raw := FileAccess.get_file_as_bytes("res://assets/folk/folk_moves.bin"); _moves = ImageTexture.create_from_image(Image.create_from_data(_wide * 4, ceili(many / 4.0) * _rows, false, Image.FORMAT_RGBAH, raw))
enum {STANDS, SITS, FILMS, TALKS, WALKS}
const FAR := 0.021
const NEAR := 0.009 ## metres: when a thing this big is smaller than a dot of the screen, fewer corners will do
var _walkers := [] ## [people, their shadows]
var _dusk := ShaderMaterial.new()

## The cloth and skin of people, in the light of a place.
static func dye(skin: ShaderMaterial, p: Dictionary, toward: Vector3) -> void:
	skin.shader = load("res://folk.gdshader"); skin.set_shader_parameter("atlas", load("res://assets/folk/folk.png")); skin.set_shader_parameter("faces", load("res://assets/folk/folk_heads.jpg")); skin.set_shader_parameter("moves", _moves); skin.set_shader_parameter("wide", _wide); skin.set_shader_parameter("sun", toward)
	var s: Color = p.sunlight.srgb_to_linear() * p.power; var g: float = p.sky.get_luminance(); var k: Color = p.sky.lerp(Color(g, g, g), 0.7).srgb_to_linear() * p.fill; skin.set_shader_parameter("bright", Vector3(s.r, s.g, s.b)); skin.set_shader_parameter("sky", Vector3(k.r, k.g, k.b))
## who: [Vector3 where, which way he looks, which person 0..23, whose (0, 0.5, 1), what he does], put on the side of the court he is nearest to. roads: [from, to, which persons], who walk there and back.
func _init(who: Array, half: Vector2, p: Dictionary, toward: Vector3, roads := [], air := {}) -> void:
	_read(); dye(skin, p, toward); var lots := [[], [], [], []]; var ground := SurfaceTool.new(); ground.begin(Mesh.PRIMITIVE_TRIANGLES)
	if air: skin.set_shader_parameter("haze", air.haze); skin.set_shader_parameter("thick", air.thick)
	for w in who:
		var at: Vector3 = w[0]; var far := [-at.z - half.y, at.x - half.x, at.z - half.y, -at.x - half.x]; lots[far.find(far.max())].append(w)
		if w[4] != SITS and far.find(far.max()) != 2: _blot(ground, at, toward)
	for i in 4:
		if lots[i].is_empty(): continue
		var mesh := _crowd(lots[i]); mesh.custom_aabb = _round(lots[i].map(func(w): return w[0])); var out := Vector2(0, -1).rotated(PI / 2 * i); _sides.append([_put(mesh, skin), out, half.y if i % 2 == 0 else half.x])
	var shade := StandardMaterial3D.new(); shade.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; shade.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; shade.vertex_color_use_as_albedo = true; shade.cull_mode = BaseMaterial3D.CULL_DISABLED; shade.no_depth_test = false; _put(ground.commit(), shade)
	_dusk.shader = load("res://folk_shadow.gdshader")
	for r in roads: _road(r, toward)
func _round(at: Array) -> AABB:
	var b := AABB(at[0], Vector3.ZERO); for v in at: b = b.expand(v + Vector3(0, 1.9, 0)).expand(v)
	return b.grow(0.7)
## All these in one mesh, with other lists of triangles for when they are far away. coarse: only what is seen from some metres.
static func _crowd(who: Array, coarse := false) -> ArrayMesh:
	var v := PackedVector3Array(); var nn := PackedVector3Array(); var uv := PackedVector2Array(); var u2 := PackedVector2Array(); var c := PackedColorArray(); var cu := PackedFloat32Array(); var c1 := PackedFloat32Array(); var ix := PackedInt32Array(); var less := PackedInt32Array(); var least := PackedInt32Array()
	for w in who:
		var q: Array = _all[w[2]]; var a: PackedFloat32Array = q[0]; var at: Vector3 = w[0]; var o := v.size(); var x: int = (w[2] % 4) * _wide; var y: int = (w[2] / 4) * _rows; var own := fposmod(at.x * 0.371 + at.z * 0.593 + w[2] * 0.137, 1.0); var road: Array = w[5] if w.size() > 5 else []; if road: own = w[6]
		var some: PackedInt32Array = _few(q) if coarse else PackedInt32Array(range(q[3]))
		for n: int in some:
			var e := n * 9; var stiff: bool = n >= q[4]; v.append(Vector3(a[e + 3], a[e + 4], a[e + 5])); nn.append(Vector3(a[e + 6], a[e + 7], a[e + 8])); uv.append(Vector2(a[e], a[e + 1])); u2.append(Vector2(x + _wide - 2, -y - 1) if stiff else Vector2(x + n, y)); c.append(Color(own, w[3], a[e + 2] / 3.0, w[4] / 8.0)); cu.append_array([at.x, at.y, at.z, w[1]])
			if road: c1.append_array(road)
		if coarse:
			for t: int in q[9]: ix.append(o + t)
		else:
			for t: int in q[1]: ix.append(o + t)
			for t: int in q[2]: less.append(o + t)
		for t: int in (q[10] if coarse else q[7]): least.append(o + t)
	var r := []; r.resize(Mesh.ARRAY_MAX); r[Mesh.ARRAY_VERTEX] = v; r[Mesh.ARRAY_NORMAL] = nn; r[Mesh.ARRAY_TEX_UV] = uv; r[Mesh.ARRAY_TEX_UV2] = u2; r[Mesh.ARRAY_COLOR] = c; r[Mesh.ARRAY_CUSTOM0] = cu; r[Mesh.ARRAY_INDEX] = ix; var kind := Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
	if not c1.is_empty(): r[Mesh.ARRAY_CUSTOM1] = c1; kind |= Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT
	var mesh := ArrayMesh.new(); mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, r, [], {FAR * 0.6: least} if coarse else {NEAR: less, FAR: least}, kind); return mesh
## The corners of one person that his coarse pictures need; his lists count only those.
static func _few(q: Array) -> PackedInt32Array:
	if q.size() > 8: return q[8]
	var to := {}; var some := PackedInt32Array(); var lists := []
	for l: PackedInt32Array in [q[2], q[7]]:
		var o := PackedInt32Array()
		for t in l:
			if not to.has(t): to[t] = some.size(); some.append(t)
			o.append(to[t])
		lists.append(o)
	q.append_array([some, lists[0], lists[1]]); return some
## Those who only pass by. Two who go together keep step with each other.
## They go out on one side and come back on the other, all at one pace and with room between them: nobody meets anybody, nobody overtakes.
const GAP := 2.2 ## the least there is from one to the next, along the way
func _road(r: Array, toward: Vector3) -> void:
	var from: Vector3 = r[0]; var d: Vector3 = r[1] - from; var l := roundf(d.length()); d = d.normalized(); var side := Vector3(d.z, 0, -d.x); var dice := RandomNumberGenerator.new(); dice.seed = int(from.z * 7.0) + r[2].size(); var who := []; var i := 0; var n: int = r[2].size(); var half: float = r[3]; var groups := []; var fast := 0.0
	while i < n: var two: bool = r[4] and i + 1 < n and dice.randf() < 0.45; groups.append([r[2][i], r[2][i + 1]] if two else [r[2][i]]); i += 2 if two else 1
	for k in r[2]: fast += _all[k][5] / _all[k][6] / n
	var all := 2.0 * l + TAU * half; var free := all - GAP * groups.size(); var sum := 0.0; var s := dice.randf() * 9.0; var gaps := groups.map(func(_g): return dice.randf_range(0.25, 1.75))
	for g in gaps: sum += g
	for q in groups.size():
		for j in groups[q].size(): var k: int = groups[q][j]; who.append([from + side * ((j - 0.5) * 0.74 if groups[q].size() > 1 else 0.0), atan2(d.x, d.z), k, 0.0, WALKS, [l + half * 0.1, _all[k][5], fast, s], dice.randf()])
		s += GAP + free * gaps[q] / sum
	walks_.append(who); var mesh := _crowd(who); mesh.custom_aabb = _round([from, r[1]]).grow(half); _walkers.append(_put(mesh, skin)); var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.set_custom_format(0, SurfaceTool.CUSTOM_RGBA_FLOAT); st.set_custom_format(1, SurfaceTool.CUSTOM_RGBA_FLOAT)
	for w in who: st.set_custom(0, Color(w[0].x, w[0].y, w[0].z, w[1])); st.set_custom(1, Color(w[5][0], w[5][1], w[5][2], w[5][3])); _blot(st, Vector3.ZERO, toward)
	var dark := st.commit(); dark.custom_aabb = mesh.custom_aabb; _put(dark, _dusk)
var walks_ := [] ## road by road, for the checks
## The same as stroll() in folk_moves.gdshaderinc: where he is now.
static func where(w: Array, clock: float) -> Vector3:
	var r: Array = w[5]; var d := floorf(r[0]); var h: float = (r[0] - d) * 10.0; var b := h * PI; var u := fposmod(r[3] + r[2] * clock, 2.0 * (d + b)); var on := Vector2(-h * sin((u - 2.0 * d - b) / h), -h * cos((u - 2.0 * d - b) / h))
	if u < d: on = Vector2(u, h)
	elif u < d + b: on = Vector2(d + h * sin((u - d) / h), h * cos((u - d) / h))
	elif u < 2.0 * d + b: on = Vector2(d - (u - d - b), -h)
	return w[0] + Vector3(sin(w[1]), 0, cos(w[1])) * on.x + Vector3(cos(w[1]), 0, -sin(w[1])) * on.y

func _put(m: Mesh, mt: Material) -> MeshInstance3D: var q := MeshInstance3D.new(); q.mesh = m; q.material_override = mt; q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(q); return q
func _blot(st: SurfaceTool, at: Vector3, toward: Vector3) -> void: # his shadow: dark under the feet, long and soft away from the light
	var go := Vector3(-toward.x, 0, -toward.z); var l := clampf(go.length() / maxf(toward.y, 0.2), 0.25, 2.2) * 1.5; go = go.normalized(); var side := go.cross(Vector3.UP) * 0.24; var o := at + Vector3(0, 0.02, 0)
	var lay := func(mid: Vector3, x: Vector3, z: Vector3, a: float) -> void: # a full middle and a soft edge
		for k in 10:
			var u := Vector2.from_angle(TAU * k / 10); var v := Vector2.from_angle(TAU * (k + 1) / 10); var at_ := func(w: Vector2, big: float) -> Vector3: return mid + (x * w.x + z * w.y) * big
			for q in [[mid, a], [at_.call(u, 0.55), a * 0.85], [at_.call(v, 0.55), a * 0.85], [at_.call(u, 0.55), a * 0.85], [at_.call(u, 1.0), 0.0], [at_.call(v, 1.0), 0.0], [at_.call(u, 0.55), a * 0.85], [at_.call(v, 1.0), 0.0], [at_.call(v, 0.55), a * 0.85]]: st.set_color(Color(0.02, 0.02, 0.03, q[1])); st.add_vertex(q[0])
	lay.call(o + go * (l * 0.5), side * 1.25, go * (l * 0.5 + 0.2), 0.36); lay.call(o + Vector3(0, 0.005, 0), side * 1.5, go * 0.30, 0.45)
func dress(a: Color, b: Color) -> void: skin.set_shader_parameter("team", a); skin.set_shader_parameter("other", b)
func look(at: Vector3) -> void: skin.set_shader_parameter("ball", at)
## What their shader has to know to let them rise one by one. mood: [how glad last time, before the last thing that happened, how long ago that was], of the left and of the right.
static func stir(mood: Array, dt: float, left: float, right: float) -> Vector4:
	for i in 2:
		var m: Array = mood[i]; var now := minf([left, right][i], 1.0); m[1] = maxf(m[1] - dt * 0.16, 0.0); m[2] += dt
		if now > m[0] + 0.05: m[1] = m[0]; m[2] = 0.0
		m[0] = now
	return Vector4(mood[0][1], mood[0][2], mood[1][1], mood[1][2])
var _mood := [[0.0, 0.0, 9.0], [0.0, 0.0, 9.0]]
func _process(dt: float) -> void:
	_t += dt; joy = maxf(joy - dt * 0.16, 0.0); woe = maxf(woe - dt * 0.16, 0.0); skin.set_shader_parameter("clock", _t); _dusk.set_shader_parameter("clock", _t); skin.set_shader_parameter("stir", stir(_mood, dt, joy, woe)); skin.set_shader_parameter("joy", minf(joy, 1.0)); skin.set_shader_parameter("woe", minf(woe, 1.0)); var cam := get_viewport().get_camera_3d()
	if cam: for s in _sides: (s[0] as Node3D).visible = Vector2(cam.global_position.x, cam.global_position.z).dot(s[1]) < s[2] - 0.5
