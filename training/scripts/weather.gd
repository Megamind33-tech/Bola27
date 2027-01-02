class_name Weather extends Node3D
## What the day is like over a street court: as the place was built, late and golden, grey, in the rain, or at night under lamps. It changes from match to match, and the same match always has the same.
## Everything round the court is drawn by shaders that read one number of the whole game, `day` (grey, golden, night, wet); players and people get their light from the place as before, which `on` changes.
const CHANCE := { ## how often, by place
	"estate": {"clear": 32, "golden": 18, "grey": 14, "rain": 14, "night": 22}, "roof": {"clear": 42, "grey": 12, "rain": 12, "night": 34}, "beach": {"clear": 52, "golden": 32, "grey": 16}}
const HIGH := 7.4 ## the lamps
const SAYS := {"clear": "", "golden": "LATE SUN", "grey": "CLOUDY", "rain": "RAIN", "night": "UNDER THE LAMPS"}
const DAY := {"clear": Vector4(0, 0, 0, 0), "golden": Vector4(0, 1, 0, 0), "grey": Vector4(1, 0, 0, 0), "rain": Vector4(1, 0, 0, 1), "night": Vector4(0, 0, 1, 0)}

static func pick(where: String, what: String) -> String:
	if not CHANCE.has(where): return "clear"
	var some: Dictionary = CHANCE[where]; var all := 0; for k in some: all += some[k]
	var n: int = absi(hash("sky " + where + what)) % all
	for k in some: n -= some[k]; if n < 0: return k
	return "clear"
## The place with the light of such a day.
static func on(p: Dictionary, kind: String) -> Dictionary:
	if kind == "clear": return p
	var q := p.duplicate(); var i: Vector3 = p.ink
	match kind:
		"golden": q.sunlight = Color(1.0, 0.74, 0.48); q.sky = Color(0.84, 0.76, 0.80); q.ink = i * Vector3(1.0, 0.92, 0.80)
		"grey", "rain": q.sunlight = Color(0.88, 0.92, 0.97); q.power = p.power * 0.22; q.sky = Color(0.80, 0.85, 0.92); q.fill = p.fill * (2.0 if kind == "rain" else 1.5); q.dark = p.dark * 0.35; q.ink = i * Vector3(0.84, 0.87, 0.90)
		"night": q.sunlight = Color(0.94, 0.97, 1.0); q.power = 0.48; q.sky = Color(0.66, 0.74, 0.96); q.fill = 0.42; q.dark = 0.32
	return q
static func tell(kind: String) -> void: RenderingServer.global_shader_parameter_set("day", DAY[kind])
## A colour far from the lamps, as the shaders make it.
static func far(c: Color, kind: String) -> Color:
	var l := c.r * 0.3 + c.g * 0.59 + c.b * 0.11; var g := Color(l, l, l)
	match kind:
		"golden": return Color(c.r * 1.06, c.g * 0.86, c.b * 0.64)
		"grey", "rain": return c.lerp(g, 0.5) * 0.9
		"night": return Color(l * 0.05, l * 0.07, l * 0.13)
	return c

func _init(kind: String, place: Place, wide: Vector2) -> void:
	if kind == "night": _lamps(place, wide)
	if kind == "rain": _rain()
## Four posts behind the corners, each with two lamps that look at the court.
func _lamps(place: Place, wide: Vector2) -> void:
	var posts := Place._new(); var light := Place._new(); var high := HIGH
	for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var at := Vector3(c.x * wide.x, 0, c.y * wide.y); place._pole(posts, at, Vector3(0, high, 0), 0.07); var to := (Vector3(c.x * 5.0, 0, 0) - at - Vector3(0, high, 0)).normalized(); var side := to.cross(Vector3.UP).normalized(); var up := side.cross(to); place._pole(posts, at + Vector3(0, high, 0) - side * 0.75, side * 1.5, 0.05)
		for s in [-0.45, 0.45]:
			var m: Vector3 = at + Vector3(0, high + 0.05, 0) + side * s + to * 0.10
			for q in [[0.30, 0.17, 1.0, Color(1.0, 0.98, 0.92)], [1.7, 1.7, 0.0, Color(0.50, 0.56, 0.66)]]:
				for e in [[-1, -1], [1, -1], [1, 1], [-1, -1], [1, 1], [-1, 1]]: light.set_color(Color(q[3], q[2])); light.set_uv(Vector2(e[0], e[1])); light.add_vertex(m + side * (e[0] * q[0]) + up * (e[1] * q[1]) + to * (0.02 if q[2] > 0.5 else 0.05))
	posts.generate_normals(); var steel := StandardMaterial3D.new(); steel.albedo_color = Color(0.16, 0.17, 0.19); steel.roughness = 0.6; place._paint(self, posts, steel); var glow := ShaderMaterial.new(); glow.shader = load("res://lamp.gdshader"); place._paint(self, light, glow)
## Drops in a box that goes with the camera: one mesh, moved by the shader alone.
func _rain() -> void:
	var st := Place._new(); var d := RandomNumberGenerator.new(); d.seed = 3
	for i in 420: var c := Color(d.randf(), d.randf(), d.randf(), d.randf()); for e in [[-1, 0], [1, 0], [0, 1]]: st.set_color(c); st.set_uv(Vector2(e[0], e[1])); st.add_vertex(Vector3.ZERO)
	var m := ShaderMaterial.new(); m.shader = load("res://rain.gdshader"); var q := MeshInstance3D.new(); q.mesh = st.commit(); q.material_override = m; q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; q.custom_aabb = AABB(Vector3(-500, -50, -500), Vector3(1000, 100, 1000)); add_child(q)
