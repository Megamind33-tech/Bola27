class_name Fans extends Node3D
## The stands of a big match: rows all round the court, a photographed person on nearly every seat, lit boards along the lines and the flags of both countries over the last row. A side the camera stands behind is left out.
const DEEP := 0.86 ## metres from row to row, and how much higher the next one sits
const RISE := 0.46
const SEAT := 0.57
const AISLE := 9.5
const ROUND := 3.0 ## the corners of the first row
var joy := 0.0 ## how glad those on the left are, and those on the right
var woe := 0.0
var _who := ShaderMaterial.new()
var _sides := [] ## [what stands there, which way out, how far]
var _out := 0.0
static func _new() -> SurfaceTool: var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); return st

func _init(hx: float, hz: float, rows: int, light: float, seat: Color) -> void: # hx, hz: where the boards stand
	_who.shader = load("res://fans.gdshader"); _who.set_shader_parameter("atlas", load("res://assets/venue/crowd.png")); _who.set_shader_parameter("light", light)
	var bare := ShaderMaterial.new(); bare.shader = load("res://stand.gdshader"); bare.set_shader_parameter("seat", seat); var wall := StandardMaterial3D.new(); wall.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; wall.vertex_color_use_as_albedo = true
	var lit := ShaderMaterial.new(); lit.shader = load("res://board.gdshader"); lit.set_shader_parameter("ads", load("res://assets/venue/ads.png")); var fx := hx + 1.5; var fz := hz + 1.5; var n := 0
	for k in 4: # far, right, near, left
		var out := Vector2(0, -1).rotated(PI / 2 * k); var box := Node3D.new(); add_child(box); _sides.append([box, out, fz if k % 2 == 0 else fx]); var v := PackedVector3Array(); var uv := PackedVector2Array(); var c := PackedColorArray(); var ix := PackedInt32Array(); var floor_ := _new(); var stone := _new()
		for r in rows + 1:
			var road := _road(k, fx, fz, r * DEEP); var high := 1.0 + r * RISE; var shade := lerpf(1.0, 0.72, float(r) / rows); var next := _road(k, fx, fz, (r + 1) * DEEP)
			if r < rows:
				for i in road.size() - 1: # the steps under them: along an aisle a stairway
					var a: Vector2 = road[i]; var b: Vector2 = road[i + 1]; var p: Vector2 = next[i]; var q: Vector2 = next[i + 1]
					for e in [[a, high - 0.45, 0], [p, high + RISE - 0.45, 1], [b, high - 0.45, 0], [b, high - 0.45, 0], [p, high + RISE - 0.45, 1], [q, high + RISE - 0.45, 1]]: floor_.set_uv(Vector2(0, r + e[2] * 0.999)); floor_.set_color(Color(light * shade * 0.8, 0, 0)); floor_.add_vertex(Vector3(e[0].x, e[1], e[0].y))
				var s := SEAT * 0.5; var gone := 0.0; n = r * 17 + k * 61
				for i in road.size() - 1:
					var a: Vector2 = road[i]; var l := a.distance_to(road[i + 1]); var way: Vector2 = (road[i + 1] - a) / l
					while s < l:
						var at := a + way * s; var on := fposmod(at.dot(Vector2(-out.y, out.x)), AISLE); s += SEAT; n += 1
						if on < 1.1:
							if gone <= 0.0: gone = 1.0; _stair(floor_, at, out, high, light * shade)
							continue
						gone = 0.0; var o := v.size()
						for e in [Vector2(-0.5, 0), Vector2(0.5, 0), Vector2(0.5, 1), Vector2(-0.5, 1)]: v.append(Vector3(at.x, high - 0.45, at.y)); uv.append(e); c.append(Color((n % 256) / 255.0, ((n / 256) * 7 + r * 11 + k * 53) % 256 / 255.0, 0, shade))
						for q in [0, 1, 2, 0, 2, 3]: ix.append(o + q)
					s -= l
			else: # behind the last row a wall
				for i in road.size() - 1:
					for e in [[i, -0.4, 0.5], [i, 2.6, 1.0], [i + 1, -0.4, 0.5], [i + 1, -0.4, 0.5], [i, 2.6, 1.0], [i + 1, 2.6, 1.0]]: var w: Vector2 = road[e[0]]; stone.set_color(Color(0.075, 0.08, 0.10) * e[2] * light); stone.add_vertex(Vector3(w.x, high + e[1], w.y))
				_out = high
		var first := _road(k, fx, fz, 0.0)
		for i in first.size() - 1: for e in [[i, 0.0], [i, 0.95], [i + 1, 0.0], [i + 1, 0.0], [i, 0.95], [i + 1, 0.95]]: var w: Vector2 = first[e[0]]; stone.set_color(Color(0.10, 0.11, 0.14) * light * (0.55 + 0.45 * e[1])); stone.add_vertex(Vector3(w.x, e[1], w.y))
		var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_TEX_UV] = uv; a[Mesh.ARRAY_COLOR] = c; a[Mesh.ARRAY_INDEX] = ix; var people := ArrayMesh.new(); people.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); people.custom_aabb = people.get_aabb().grow(1.5)
		wall.cull_mode = BaseMaterial3D.CULL_DISABLED; _put(box, people, _who); _put(box, floor_.commit(), bare); _put(box, stone.commit(), wall)

## The way one row goes along one side, with half of the corner at each end.
func _road(k: int, fx: float, fz: float, back: float) -> Array:
	var out := Vector2(0, -1).rotated(PI / 2 * k); var t := Vector2(-out.y, out.x); var far := (fz if k % 2 == 0 else fx) + back; var l := (fx if k % 2 == 0 else fz) - ROUND; var r := ROUND + back; var o := []
	for i in 7: o.append(out * (far - r) - t * l + out.rotated(-PI / 4 * (1.0 - i / 6.0)) * r)
	for i in range(1, 8): o.append(out * far + t * lerpf(-l, l, i / 8.0))
	for i in 7: o.append(out * (far - r) + t * l + out.rotated(PI / 4 * i / 6.0) * r)
	return o
func _stair(st: SurfaceTool, at: Vector2, out: Vector2, high: float, light: float) -> void:
	var t := Vector2(-out.y, out.x); for e in [[0.0, 0], [0.0, 1], [1.1, 0], [1.1, 0], [0.0, 1], [1.1, 1]]: var p: Vector2 = at + t * e[0] + out * DEEP * e[1]; st.set_uv(Vector2(0, e[1] * 0.999)); st.set_color(Color(light, 1, 0)); st.add_vertex(Vector3(p.x, high - 0.42 + RISE * e[1], p.y))
func _put(on: Node3D, m: Mesh, mt: Material) -> MeshInstance3D: var q := MeshInstance3D.new(); q.mesh = m; q.material_override = mt; q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; on.add_child(q); return q

var _cloth: Node3D
## Whose people they are: two shirts, and the flags of two countries ("" = none).
func dress(a: Color, b: Color, fa: String, fb: String) -> void:
	_who.set_shader_parameter("team", a); _who.set_shader_parameter("other", b); if _cloth: _cloth.queue_free()
	_cloth = Node3D.new(); add_child(_cloth)
	for s in _sides:
		var out: Vector2 = s[1]; var t := Vector2(-out.y, out.x); var far: float = s[2] + (_out - 1.0) / RISE * DEEP - 0.12; var many := 7 if absf(out.y) > 0.5 else 3
		for i in many:
			var at := out * far + t * (i - (many - 1) / 2.0) * 7.6; var f := fa if (at.x < 0.0 if absf(at.x) > 0.1 else i % 2 == 0) else fb; if f == "": continue
			var q := QuadMesh.new(); q.size = Vector2(3.3, 2.2); var mt := StandardMaterial3D.new(); mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mt.albedo_texture = Ui.flag(f); mt.albedo_color = Color(0.82, 0.82, 0.84); mt.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS; var m := _put(_cloth, q, mt); m.position = Vector3(at.x, _out + 1.15, at.y); m.rotation.y = atan2(-out.x, -out.y)
func _process(dt: float) -> void:
	joy = maxf(joy - dt * 0.13, 0.0); woe = maxf(woe - dt * 0.13, 0.0); _who.set_shader_parameter("joy", minf(joy, 1.0)); _who.set_shader_parameter("woe", minf(woe, 1.0)); var cam := get_viewport().get_camera_3d()
	if cam: for s in _sides: (s[0] as Node3D).visible = Vector2(cam.global_position.x, cam.global_position.z).dot(s[1]) < s[2] - 0.5
