class_name Folk extends Node3D
## People who have come to watch, standing close round the court or sitting on a few boards: real ones in everyday clothes (art/folk.py), all of one side in a single mesh. They follow the ball, clap and cheer.
static var _all := [] ## of every person: [uv, dye, triangles]
static var _wide := 0
static var _moves: ImageTexture
var joy := 0.0
var woe := 0.0
var skin := ShaderMaterial.new()
var _sides := [] ## [mesh, which way out, how far]
var _t := 0.0
var _dark: MeshInstance3D
static func _read() -> void:
	if _moves: return
	var f := FileAccess.open("res://assets/folk/folk.bin", FileAccess.READ); var many := f.get_32(); _wide = f.get_32(); var kinds := f.get_32(); var pics := f.get_32(); var sizes := []
	for k in many: var n := f.get_32(); var t := f.get_32(); sizes.append([n, t, f.get_float()])
	for q in sizes: _all.append([f.get_buffer(q[0] * 12).to_float32_array(), f.get_buffer(q[1] * 12).to_int32_array(), q[0]])
	var raw := FileAccess.get_file_as_bytes("res://assets/folk/folk_moves.bin"); _moves = ImageTexture.create_from_image(Image.create_from_data(_wide * 4, kinds * pics * 4, false, Image.FORMAT_RGBAH, raw))

## who: [Vector3 where, which way he looks, which person 0..15, whose (0, 0.5, 1), sits], put on the side of the court he is nearest to.
func _init(who: Array, half: Vector2, p: Dictionary, toward: Vector3) -> void:
	_read(); skin.shader = load("res://folk.gdshader"); skin.set_shader_parameter("atlas", load("res://assets/folk/folk.png")); skin.set_shader_parameter("moves", _moves); skin.set_shader_parameter("sun", toward)
	var s: Color = p.sunlight.srgb_to_linear() * p.power; var g: float = p.sky.get_luminance(); var k: Color = p.sky.lerp(Color(g, g, g), 0.7).srgb_to_linear() * p.fill; skin.set_shader_parameter("bright", Vector3(s.r, s.g, s.b)); skin.set_shader_parameter("sky", Vector3(k.r, k.g, k.b)); var lots := [[], [], [], []]; var ground := SurfaceTool.new(); ground.begin(Mesh.PRIMITIVE_TRIANGLES)
	for w in who:
		var at: Vector3 = w[0]; var far := [-at.z - half.y, at.x - half.x, at.z - half.y, -at.x - half.x]; lots[far.find(far.max())].append(w)
		if not w[4] and far.find(far.max()) != 2: _blot(ground, at, toward)
	for i in 4:
		if lots[i].is_empty(): continue
		var v := PackedVector3Array(); var uv := PackedVector2Array(); var u2 := PackedVector2Array(); var c := PackedColorArray(); var cu := PackedFloat32Array(); var ix := PackedInt32Array()
		for w in lots[i]:
			var q: Array = _all[w[2]]; var a: PackedFloat32Array = q[0]; var at: Vector3 = w[0]; var o := v.size(); var x: int = (w[2] % 4) * _wide; var y: int = (w[2] / 4) * 160; var own := fposmod(at.x * 0.371 + at.z * 0.593 + w[2] * 0.137, 1.0)
			for n in q[2]: v.append(at + Vector3(0, 0.9, 0)); uv.append(Vector2(a[n * 3], a[n * 3 + 1])); u2.append(Vector2(x + n, y)); c.append(Color(own, w[3], a[n * 3 + 2], 1.0 if w[4] else 0.0)); cu.append_array([at.x, at.y, at.z, w[1]])
			for t: int in q[1]: ix.append(o + t)
		var r := []; r.resize(Mesh.ARRAY_MAX); r[Mesh.ARRAY_VERTEX] = v; r[Mesh.ARRAY_TEX_UV] = uv; r[Mesh.ARRAY_TEX_UV2] = u2; r[Mesh.ARRAY_COLOR] = c; r[Mesh.ARRAY_CUSTOM0] = cu; r[Mesh.ARRAY_INDEX] = ix
		var mesh := ArrayMesh.new(); mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, r, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT); mesh.custom_aabb = mesh.get_aabb().grow(1.6); var out := Vector2(0, -1).rotated(PI / 2 * i); _sides.append([_put(mesh, skin), out, half.y if i % 2 == 0 else half.x])
	var shade := StandardMaterial3D.new(); shade.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; shade.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; shade.vertex_color_use_as_albedo = true; shade.cull_mode = BaseMaterial3D.CULL_DISABLED; shade.no_depth_test = false; _put(ground.commit(), shade)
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
func _process(dt: float) -> void:
	_t += dt; joy = maxf(joy - dt * 0.16, 0.0); woe = maxf(woe - dt * 0.16, 0.0); skin.set_shader_parameter("clock", _t); skin.set_shader_parameter("joy", minf(joy, 1.0)); skin.set_shader_parameter("woe", minf(woe, 1.0)); var cam := get_viewport().get_camera_3d()
	if cam: for s in _sides: (s[0] as Node3D).visible = Vector2(cam.global_position.x, cam.global_position.z).dot(s[1]) < s[2] - 0.5
