class_name Ground extends Node3D
## What stands round the pitch in a match, the light over it, and the colours of the teams.
const KITS := {
	"home": {"shirt": Color(0.045, 0.105, 0.29), "shorts": Color(0.045, 0.105, 0.29), "socks": Color(0.045, 0.105, 0.29), "boots": Color(0.7, 0.7, 0.68), "tone": Vector3(1.0, 1.0, 1.0)}, "home_b": {"shirt": Color(0.045, 0.105, 0.29), "shorts": Color(0.045, 0.105, 0.29), "socks": Color(0.045, 0.105, 0.29), "boots": Color(0.04, 0.04, 0.045), "tone": Vector3(1.55, 1.6, 1.62)}, "home_c": {"shirt": Color(0.045, 0.105, 0.29), "shorts": Color(0.045, 0.105, 0.29), "socks": Color(0.045, 0.105, 0.29), "boots": Color(0.75, 0.25, 0.04), "tone": Vector3(0.7, 0.66, 0.64)},
	"away": {"shirt": Color(0.52, 0.045, 0.05), "shorts": Color(0.75, 0.75, 0.74), "socks": Color(0.52, 0.045, 0.05), "boots": Color(0.04, 0.04, 0.045), "tone": Vector3(1.6, 1.68, 1.7)}, "away_b": {"shirt": Color(0.52, 0.045, 0.05), "shorts": Color(0.75, 0.75, 0.74), "socks": Color(0.52, 0.045, 0.05), "boots": Color(0.7, 0.7, 0.68), "tone": Vector3(0.95, 0.95, 0.95)}, "away_c": {"shirt": Color(0.52, 0.045, 0.05), "shorts": Color(0.75, 0.75, 0.74), "socks": Color(0.52, 0.045, 0.05), "boots": Color(0.55, 0.7, 0.05), "tone": Vector3(1.3, 1.3, 1.3)},
	"referee": {"shirt": Color(0.028, 0.03, 0.034), "shorts": Color(0.028, 0.03, 0.034), "socks": Color(0.028, 0.03, 0.034), "boots": Color(0.03, 0.03, 0.034), "tone": Vector3(1.0, 1.0, 1.0)}, "keeper1": {"shirt": Color(0.75, 0.68, 0.05), "shorts": Color(0.04, 0.04, 0.045), "socks": Color(0.75, 0.68, 0.05), "boots": Color(0.04, 0.04, 0.045), "tone": Vector3(1.0, 1.0, 1.0)}, "keeper2": {"shirt": Color(0.08, 0.5, 0.2), "shorts": Color(0.08, 0.5, 0.2), "socks": Color(0.08, 0.5, 0.2), "boots": Color(0.7, 0.7, 0.68), "tone": Vector3(1.5, 1.55, 1.58)}}

static func light(on: Node3D) -> DirectionalLight3D:
	var e := Environment.new(); var sky := Sky.new(); var pm := PanoramaSkyMaterial.new(); pm.panorama = load("res://assets/sky.jpg"); sky.sky_material = pm; e.background_mode = Environment.BG_SKY; e.sky = sky; e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.68, 0.76, 0.9); e.ambient_light_energy = 0.70; e.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED; e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new(); we.environment = e; on.add_child(we)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-60, 38, 0); sun.light_color = Color(1, 0.95, 0.86); sun.light_energy = 0.72; sun.shadow_enabled = false; on.add_child(sun); return sun

var crowd: ShaderMaterial
var joy := 0.0
var _sun := Vector3.UP

## The front row follows a rectangle with round corners; behind it a lower tier, a balcony with a lit band, an upper tier, a wall and a roof. Three draws for all of it.
func _ready() -> void:
	_sun = -Basis.from_euler(Vector3(deg_to_rad(-60), deg_to_rad(38), 0)).z * -1.0
	var path := []; var hx := 63.0; var hz := 42.5; var r := 14.0; var u := 0.0
	for k in 4:
		var n := Vector2(0, -1).rotated(PI / 2 * k); var t := Vector2(-n.y, n.x); var far := hz if k % 2 == 0 else hx; var l := (hx if k % 2 == 0 else hz) - r
		for i in 9: path.append([n * far + t * lerpf(-l, l, i / 8.0), n, k])
		var c := n * (far - r) + t * l
		for i in range(1, 8): var q := n.rotated(PI / 2 * i / 8.0); path.append([c + q * r, q, k])
	path.append(path[0]); var seats := SurfaceTool.new(); seats.begin(Mesh.PRIMITIVE_TRIANGLES); var stone := SurfaceTool.new(); stone.begin(Mesh.PRIMITIVE_TRIANGLES); var led := SurfaceTool.new(); led.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in path.size() - 1:
		var a: Array = path[i]; var b: Array = path[i + 1]; var w: float = a[0].distance_to(b[0]); var near: bool = a[2] == 2; var away := 1.0 if a[2] == 1 else 0.0; var n2: Vector2 = (a[1] + b[1]).normalized(); var lit := func(up: float) -> float: var n := Vector3(-n2.x, up, -n2.y).normalized(); return 0.42 + 0.75 * maxf(n.dot(_sun), 0.0)
		_slab(seats, a, b, [0.0, 1.1], [21.6, 14.6], Vector4(u, u + w, 0, 27), Color(lit.call(1.6), away, 0)); _slab(seats, a, b, [19.2, 18.2], [36.8, 30.3], Vector4(u, u + w, 0, 22), Color(lit.call(1.4) * 0.72, away, 0))
		_slab(stone, a, b, [0.0, 0.0], [0.0, 1.1], Vector4(), Color(0.10, 0.12, 0.16) * lit.call(0.0)); _slab(stone, a, b, [21.6, 14.6], [21.6, 17.0], Vector4(), Color(0.05, 0.05, 0.06)); _slab(stone, a, b, [21.6, 17.0], [19.2, 17.0], Vector4(), Color(0.06, 0.06, 0.07)); _slab(led, a, b, [19.2, 17.0], [19.2, 18.2], Vector4(u / 10.0, (u + w) / 10.0, 1, 0), Color.WHITE)
		_slab(stone, a, b, [36.8, 30.3], [36.8, 35.5], Vector4(), Color(0.09, 0.10, 0.12))
		if not near: _slab(stone, a, b, [38.0, 36.5], [10.0, 33.5], Vector4(), Color(0.13, 0.14, 0.16)); _slab(stone, a, b, [10.0, 33.5], [10.0, 35.2], Vector4(), Color(0.62, 0.64, 0.66) * lit.call(0.0))
		u += w
	var x := 0.0
	for q in [[Vector2(-56, -38.2), Vector2(56, -38.2)], [Vector2(57.2, -37), Vector2(57.2, 37)], [Vector2(-57.2, 37), Vector2(-57.2, -37)], [Vector2(56, 38.4), Vector2(-56, 38.4)]]: # the boards
		var l: float = q[0].distance_to(q[1]); var t: Vector2 = (q[1] - q[0]) / l; var n := Vector2(t.y, -t.x); _slab(led, [q[0], n], [q[1], n], [0.0, 0.02], [0.10, 1.05], Vector4(x / 7.0, (x + l) / 7.0, 1, 0), Color.WHITE); x += l
	crowd = ShaderMaterial.new(); crowd.shader = load("res://stand.gdshader"); crowd.set_shader_parameter("atlas", load("res://assets/ground/crowd.png")); _show(seats, crowd)
	var mt := StandardMaterial3D.new(); mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mt.vertex_color_use_as_albedo = true; _show(stone, mt)
	var lm := ShaderMaterial.new(); lm.shader = load("res://board.gdshader"); lm.set_shader_parameter("ads", load("res://assets/ground/ads.png")); _show(led, lm)

func _show(st: SurfaceTool, mt: Material) -> void: st.index(); var m := MeshInstance3D.new(); m.mesh = st.commit(); m.material_override = mt; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(m)
## A strip between two stations of the path, from [out, up] to [out, up].
func _slab(st: SurfaceTool, a: Array, b: Array, low: Array, high: Array, uv: Vector4, c: Color) -> void:
	var at := func(s: Array, q: Array) -> Vector3: var p: Vector2 = s[0] + s[1] * q[0]; return Vector3(p.x, q[1], p.y)
	var v := [at.call(a, low), at.call(b, low), at.call(b, high), at.call(a, high)]; var t := [Vector2(uv.x, uv.z), Vector2(uv.y, uv.z), Vector2(uv.y, uv.w), Vector2(uv.x, uv.w)]
	for i in [0, 2, 1, 0, 3, 2]: st.set_color(c); st.set_uv(t[i]); st.add_vertex(v[i])

func _process(dt: float) -> void: joy = maxf(joy - dt * 0.12, 0.0); crowd.set_shader_parameter("joy", minf(joy, 1.0))
