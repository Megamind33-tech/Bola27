class_name Place extends Node3D
## Where they play: a real place, photographed all round and thrown on walls far enough away, with a court of its own ground in the middle of it. Nobody watches.
## mid = the part of the photograph behind the far line; eye = where it was taken (its height sets how large everything in it looks); room = half its size and how high its walls go; low = how far they go down.
const LIST := {
	"roof": {"name": "ROOFTOP", "town": "City centre, sunset", "lift": 0.80, "mid": 0.43, "eye": Vector3(0, -0.6, 0), "room": Vector3(70, 45, 52), "low": -45.0, "floor": Vector2(25.0, 14.6), "photo": Vector2(-1, 0), "tex": "concrete", "tile": 4.0, "tint": Color(0.62, 0.63, 0.70), "inside": Color(0.17, 0.33, 0.40, 0.85), "marked": Color(0.62, 0.32, 0.20, 0.85), "round": Color(0, 0, 0, 0), "ink": Vector3(0.62, 0.62, 0.64), "sun": Vector2(0.60, 34), "sunlight": Color(1.0, 0.80, 0.66), "power": 0.5, "sky": Color(0.70, 0.74, 0.92), "fill": 0.52, "dark": 0.24, "wall": "concrete", "paint": Color(1.05, 1.0, 1.0), "cap": Color(1.2, 1.14, 1.12), "wire": Color(0.2, 0.2, 0.22)},
	"beach": {"name": "BEACH", "town": "By the sea, afternoon", "lift": 0.95, "mid": 0.90, "eye": Vector3(0, 1.7, 0), "room": Vector3(90, 45, 60), "low": -0.2, "floor": Vector2(90, 60), "photo": Vector2(6.0, 26.0), "tex": "sand", "tile": 3.2, "tint": Color(1.02, 1.0, 0.98), "inside": Color(0, 0, 0, 0), "marked": Color(0, 0, 0, 0), "round": Color(0, 0, 0, 0), "ink": Vector3(0.03, 0.12, 0.34), "sun": Vector2(0.60, 40), "sunlight": Color(1.0, 0.95, 0.85), "power": 0.74, "sky": Color(0.80, 0.84, 0.95), "fill": 0.46, "dark": 0.42, "wall": "planks", "paint": Color(1.7, 1.62, 1.5), "cap": Color(1.9, 1.8, 1.6), "wire": Color(0.75, 0.75, 0.75)},
	"estate": {"name": "ESTATE", "town": "Between the blocks", "lift": 0.74, "mid": 0.36, "eye": Vector3(0, 2.8, 0), "room": Vector3(23, 45, 13.8), "low": -0.2, "floor": Vector2(23, 13.8), "photo": Vector2(1.4, 3.6), "tex": "tar", "tile": 3.6, "tint": Color(1.35, 1.36, 1.38), "inside": Color(0, 0, 0, 0), "marked": Color(0.52, 0.17, 0.12, 0.6), "round": Color(0, 0, 0, 0), "ink": Vector3(0.72, 0.72, 0.68), "sun": Vector2(0.70, 62), "sunlight": Color(1.0, 0.98, 0.95), "power": 0.45, "sky": Color(0.86, 0.88, 0.92), "fill": 0.62, "dark": 0.26, "wall": "concrete", "paint": Color(0.95, 1.0, 0.96), "cap": Color(1.15, 1.15, 1.1), "wire": Color(0.24, 0.26, 0.25)},
	"school": {"name": "SCHOOL HALL", "town": "Under the roof", "lift": 0.95, "mid": 0.27, "eye": Vector3(0, 2.0, 0), "room": Vector3(24.5, 45, 15.6), "low": -0.2, "floor": Vector2(24.5, 15.6), "photo": Vector2(1.0, 4.0), "tex": "concrete", "tile": 3.0, "tint": Color(0.86, 0.80, 0.70), "inside": Color(0.10, 0.36, 0.26, 0.9), "marked": Color(0.72, 0.50, 0.16, 0.9), "round": Color(0, 0, 0, 0), "ink": Vector3(0.75, 0.74, 0.70), "sun": Vector2(0.10, 70), "sunlight": Color(1.0, 0.94, 0.82), "power": 0.45, "sky": Color(0.95, 0.90, 0.80), "fill": 0.62, "dark": 0.22, "wall": "planks", "paint": Color(1.8, 1.55, 1.2), "cap": Color(1.9, 1.6, 1.25), "wire": Color(0.16, 0.24, 0.20)},
	"field": {"name": "TRAINING FIELD", "town": "Grass", "lift": 0.72, "mid": 0.27, "eye": Vector3(30, 1.7, 0), "room": Vector3(110, 45, 90), "low": -0.2, "sun": Vector2(0.55, 48), "sunlight": Color(1, 0.96, 0.90), "power": 0.62, "sky": Color(0.80, 0.84, 0.92), "fill": 0.55, "dark": 0.30},
}
const COURTS := ["roof", "beach", "estate", "school"]
var here := ""
var walls := MeshInstance3D.new()
var ground := MeshInstance3D.new()
var rim: Node3D
var lines: ShaderMaterial
var env: Environment
var sun: DirectionalLight3D
var toward := Vector3.UP ## where the light comes from
var _around := ShaderMaterial.new()
var _floor := ShaderMaterial.new()

func _init(e: Environment, s: DirectionalLight3D) -> void: env = e; sun = s
func _ready() -> void:
	_around.shader = load("res://around.gdshader"); _floor.shader = load("res://court.gdshader"); _floor.set_shader_parameter("wear", load("res://assets/places/wear.jpg")); lines = ShaderMaterial.new(); lines.shader = load("res://line.gdshader"); lines.set_shader_parameter("wear", load("res://assets/places/wear.jpg"))
	for m in [walls, ground]: m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(m)
	walls.material_override = _around; ground.material_override = _floor

func go(where: String) -> void:
	if where == here: return
	here = where; var p: Dictionary = LIST[where]; var photo: Texture2D = load("res://assets/places/%s.jpg" % where)
	for m: ShaderMaterial in [_around, _floor]: m.set_shader_parameter("pano", photo); m.set_shader_parameter("eye", p.eye); m.set_shader_parameter("mid", p.mid); m.set_shader_parameter("lift", p.lift)
	var turn: float = (p.sun.x - p.mid) * TAU; var up := deg_to_rad(p.sun.y); toward = Vector3(sin(turn) * cos(up), sin(up), -cos(turn) * cos(up)); sun.basis = Basis.looking_at(-toward); sun.light_color = p.sunlight; sun.light_energy = p.power; env.ambient_light_color = p.sky; env.ambient_light_energy = p.fill
	Pitch.shade.set_shader_parameter("sun", -toward); Pitch.shade.set_shader_parameter("dark", p.dark)
	walls.mesh = _shell(p); ground.visible = p.has("floor"); if rim: rim.queue_free(); rim = null
	if not p.has("floor"): return
	var pl := PlaneMesh.new(); pl.size = p.floor * 2.0; ground.mesh = pl
	for k in ["tile", "tint", "inside", "marked", "photo"]: _floor.set_shader_parameter(k, p[k])
	_floor.set_shader_parameter("round_", p.round); _floor.set_shader_parameter("tex", load("res://assets/places/%s.jpg" % p.tex)); lines.set_shader_parameter("ink", p.ink); _rim(p)

## A room with round corners, open at the top but for a lid far above.
func _shell(p: Dictionary) -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var r: Vector3 = p.room; var n := 72; var rings := [[1.0, p.low], [1.0, 3.0], [1.0, r.y], [0.0, r.y * 1.4]]
	var at := func(i: int, k: int) -> Vector3: var a := TAU * i / n; var c := cos(a); var s := sin(a); return Vector3(signf(c) * pow(absf(c), 0.45) * r.x * rings[k][0] + p.eye.x, rings[k][1], signf(s) * pow(absf(s), 0.45) * r.z * rings[k][0])
	for k in rings.size() - 1:
		for i in n: for q in [[0, 0], [1, 0], [0, 1], [1, 0], [1, 1], [0, 1]]: st.add_vertex(at.call(i + q[0], k + q[1]))
	st.index(); return st.commit()

## The boards round the court and the wire over them; on a roof also the wall at its edge.
func _rim(p: Dictionary) -> void:
	rim = Node3D.new(); add_child(rim); var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var L := Fives.L; var B := Fives.B; var e := 0.14; var end := B - Goal.W - 0.2; var cap: Color = p.cap / p.paint
	for q in [[Vector3(0, 0, -B - e), Vector3(L * 2 + 0.5, 1.0, 0.12)], [Vector3(0, 0, B + e), Vector3(L * 2 + 0.5, 0.35, 0.12)], [Vector3(L + e, 0, B - end / 2), Vector3(0.12, 1.0, end)], [Vector3(L + e, 0, -B + end / 2), Vector3(0.12, 1.0, end)], [Vector3(-L - e, 0, B - end / 2), Vector3(0.12, 1.0, end)], [Vector3(-L - e, 0, -B + end / 2), Vector3(0.12, 1.0, end)]]: _box(st, q[0], q[1], Color.WHITE, cap)
	if p.photo.x < 0.0:
		var f: Vector2 = p.floor
		for q in [[Vector3(0, 0, -f.y), Vector3(f.x * 2, 0.95, 0.3)], [Vector3(0, 0, f.y), Vector3(f.x * 2, 0.5, 0.3)], [Vector3(f.x, 0, 0), Vector3(0.3, 0.95, f.y * 2)], [Vector3(-f.x, 0, 0), Vector3(0.3, 0.95, f.y * 2)]]: _box(st, q[0], q[1], Color(0.92, 0.90, 0.90), Color(1.1, 1.08, 1.06))
	var m := MeshInstance3D.new(); m.mesh = st.commit(); var mt := StandardMaterial3D.new(); mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mt.vertex_color_use_as_albedo = true; mt.albedo_texture = load("res://assets/places/%s.jpg" % p.wall); mt.albedo_color = p.paint; mt.cull_mode = BaseMaterial3D.CULL_DISABLED; m.material_override = mt; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; rim.add_child(m); _cage(p)

## A long box, darker at its foot, each side in its own light.
func _box(st: SurfaceTool, at: Vector3, big: Vector3, c: Color, cap: Color) -> void:
	var h := big / 2.0; var o := at + Vector3(0, h.y, 0)
	for n: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK, Vector3.UP]:
		var u := Vector3(0, 0, 1) if absf(n.x) > 0.5 else Vector3(1, 0, 0); var v := n.cross(u); if absf(v.y) > 0.5: v = Vector3.UP
		var lit := 0.62 + 0.55 * maxf(n.dot(toward), 0.0); var long := (big * u).length(); var high := (big * v).length(); var bits := maxi(int(long / 4.0), 1)
		for i in bits: for q in [[0, 0], [1, 0], [0, 1], [1, 0], [1, 1], [0, 1]]:
			var s: float = (float(i + q[0]) / bits - 0.5) * long; var t: float = (q[1] - 0.5) * high; var k: Color = (cap if n.y > 0.5 else c) * lit * (1.0 if n.y > 0.5 or q[1] == 1 else 0.62); k.a = 1.0
			st.set_color(k); st.set_uv(Vector2(s, -t) / 1.6); st.add_vertex(o + n * (h * n.abs()).length() + u * s + v * t)

func _cage(p: Dictionary) -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var x := Fives.L + 0.2; var z := Fives.B + 0.2; var top := 3.2; var steel := StandardMaterial3D.new(); steel.albedo_color = p.wire; steel.metallic = 0.3; steel.roughness = 0.5; var posts := SurfaceTool.new(); posts.begin(Mesh.PRIMITIVE_TRIANGLES)
	for w in [[Vector3(-x, 0, -z), Vector3(x, 0, -z)], [Vector3(x, 0, -z), Vector3(x, 0, z)], [Vector3(-x, 0, z), Vector3(-x, 0, -z)]]:
		var l: float = w[0].distance_to(w[1]); var low := 1.0
		for q in [[0, low], [1, low], [0, top], [1, low], [1, top], [0, top]]: st.set_uv(Vector2(q[0] * l, q[1])); st.add_vertex((w[0] as Vector3).lerp(w[1], q[0]) + Vector3(0, q[1], 0))
		var many := roundi(l / 4.0); for i in many + 1: _pole(posts, (w[0] as Vector3).lerp(w[1], float(i) / many), Vector3(0, top, 0), 0.035)
		_pole(posts, w[0] + Vector3(0, top, 0), w[1] - w[0], 0.03)
	var m := MeshInstance3D.new(); m.mesh = st.commit(); var wire := ShaderMaterial.new(); wire.shader = load("res://wire.gdshader"); wire.set_shader_parameter("ink", p.wire); m.material_override = wire; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; rim.add_child(m)
	posts.generate_normals(); var b := MeshInstance3D.new(); b.mesh = posts.commit(); b.material_override = steel; b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; rim.add_child(b)
func _pole(st: SurfaceTool, at: Vector3, long: Vector3, r: float) -> void:
	var a := long.normalized(); var u := a.cross(Vector3.UP if absf(a.y) < 0.9 else Vector3.RIGHT).normalized() * r; var v := a.cross(u)
	for i in 6: for q in [[0, 0], [0, 1], [1, 0], [1, 0], [0, 1], [1, 1]]: var t: float = TAU * (i + q[0]) / 6.0; st.add_vertex(at + u * cos(t) + v * sin(t) + long * q[1])
