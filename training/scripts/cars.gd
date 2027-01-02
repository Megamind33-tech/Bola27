class_name Cars extends Node3D
## The cars that drive along the streets beside a court (art/town.py cars). Every lane has its own pace, so that nobody runs into anybody; at its end a car goes, and after a while another one comes.
const ROADS := {"estate": [[-118.0, 118.0, -25.9, -0.12, 9.5, 3], [118.0, -118.0, -28.9, -0.12, 8.4, 3], [118.0, -118.0, 28.2, -0.12, 8.8, 2]], "beach": [[150.0, -150.0, 56.2, 1.0, 10.5, 3], [-150.0, 150.0, 58.6, 1.0, 9.5, 3]]} ## x from, to, z, height, metres a second, how many
const PAINT := [Color(0.62, 0.64, 0.66), Color(0.03, 0.03, 0.035), Color(0.36, 0.02, 0.02), Color(0.02, 0.07, 0.24), Color(0.74, 0.74, 0.72), Color(0.09, 0.14, 0.11), Color(0.22, 0.23, 0.25), Color(0.50, 0.36, 0.20)]
var _all := [] ## [road, how far, which shape, place in its list, paint]
var _lots := [] ## the two shapes
var _dark := MultiMesh.new()
var _dice := RandomNumberGenerator.new()

func _init(where: String, toward: Vector3, haze: Color, thick: float) -> void:
	_dice.seed = 11; var f := FileAccess.open("res://assets/town/cars.bin", FileAccess.READ); var skin := ShaderMaterial.new(); skin.shader = load("res://car.gdshader"); skin.set_shader_parameter("sun", toward); skin.set_shader_parameter("haze", haze); skin.set_shader_parameter("thick", thick); var many := [0, 0]
	for r in ROADS[where]:
		var l := absf(r[1] - r[0]); for i in r[5]:
			var kind := 1 if _all.size() % 4 == 2 else 0; _all.append([r, l * (i + _dice.randf_range(0.1, 0.75)) / r[5], kind, many[kind], PAINT[(_all.size() * 3 + 1) % PAINT.size()]]); many[kind] += 1
	for k in 2:
		var n := f.get_32(); var t := f.get_32(); var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = f.get_buffer(n * 12).to_vector3_array(); a[Mesh.ARRAY_NORMAL] = f.get_buffer(n * 12).to_vector3_array(); a[Mesh.ARRAY_COLOR] = f.get_buffer(n * 16).to_color_array(); a[Mesh.ARRAY_TEX_UV] = f.get_buffer(n * 8).to_vector2_array(); a[Mesh.ARRAY_INDEX] = f.get_buffer(t * 4).to_int32_array()
		var mesh := ArrayMesh.new(); mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.use_colors = true; mm.mesh = mesh; mm.instance_count = many[k]
		for i in many[k]: mm.set_instance_color(i, Color.WHITE)
		_lots.append(mm); var own := skin.duplicate() as ShaderMaterial; own.set_shader_parameter("seat", [Vector3(0.10, 1.20, 0.38), Vector3(-0.50, 1.56, 0.42)][k]); _put(mm, own)
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES) # the dark under them, soft at its edge
	for i in 20:
		var u := Vector2.from_angle(TAU * i / 20); var v := Vector2.from_angle(TAU * (i + 1) / 20); var at := func(w: Vector2, big: float) -> Vector3: return Vector3(signf(w.x) * pow(absf(w.x), 0.5) * 2.25, 0, signf(w.y) * pow(absf(w.y), 0.5) * 1.0) * big
		for q in [[Vector3.ZERO, 0.62], [at.call(u, 0.8), 0.62], [at.call(v, 0.8), 0.62], [at.call(u, 0.8), 0.62], [at.call(u, 1.15), 0.0], [at.call(v, 1.15), 0.0], [at.call(u, 0.8), 0.62], [at.call(v, 1.15), 0.0], [at.call(v, 0.8), 0.62]]: st.set_color(Color(0.01, 0.01, 0.015, q[1])); st.add_vertex(q[0])
	var mt := StandardMaterial3D.new(); mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; mt.vertex_color_use_as_albedo = true; mt.cull_mode = BaseMaterial3D.CULL_DISABLED; _dark.transform_format = MultiMesh.TRANSFORM_3D; _dark.mesh = st.commit(); _dark.instance_count = _all.size(); _put(_dark, mt); _process(0.0)
func _put(m: MultiMesh, mt: Material) -> void: var q := MultiMeshInstance3D.new(); q.multimesh = m; q.material_override = mt; q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; q.custom_aabb = AABB(Vector3(-155, -1, -40), Vector3(310, 5, 110)); add_child(q)
func _process(dt: float) -> void:
	for i in _all.size():
		var c: Array = _all[i]; var r: Array = c[0]; var l := absf(r[1] - r[0]); c[1] += r[4] * dt
		if c[1] > l: # never closer to the one before than a good gap
			var last := l; for o in _all: if o[0] == r and o != c: last = minf(last, o[1])
			c[1] = minf(0.0, last - _dice.randf_range(16.0, 50.0)); c[4] = PAINT[_dice.randi() % PAINT.size()]
		var way := signf(r[1] - r[0]); var on := Transform3D(Basis(Vector3.UP, PI if way > 0.0 else 0.0), Vector3(r[0] + way * c[1], r[3] if c[1] >= 0.0 else -50.0, r[2])); var mm: MultiMesh = _lots[c[2]]
		mm.set_instance_transform(c[3], on); mm.set_instance_custom_data(c[3], Color(c[4].r, c[4].g, c[4].b, fposmod(c[1], TAU * 0.32))); _dark.set_instance_transform(i, on.translated(Vector3(0, 0.02, 0)))
