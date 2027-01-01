class_name Trade extends RefCounted
## Who sells something beside a street court: stalls under tents in the colours of a firm, flags of it, printed adverts on the boards, and the screen in the middle of the far side.
const ROWS := 16.0
const WIDE := 3.0
const AT := {"beach": {"wall": 1.2, "stalls": [[-7.4, 1], [14.8, 8]], "flags": [[4.6, 2], [-5.4, 1]]}} ## where on the far side: [x, which firm]
const ELSE := {"wall": -0.2, "stalls": [[-5.9, 1], [14.2, 2], [18.4, 6]], "flags": [[-19.0, 4], [22.0, 10], [-22.5, 3]]}
static func plan(where: String) -> Dictionary: return AT.get(where, ELSE)
static func taken(where: String, x: float) -> bool: # nobody stands there
	var p := plan(where); if absf(x - p.wall) < 3.3: return true
	for q in p.stalls: if absf(x - q[0]) < WIDE / 2.0 + 0.45: return true
	return false
static func inks(row: int) -> Array: var b: Array = Brand.ALL.values()[row - 1]; return [b[2], b[3]]

var place: Place
var _st: SurfaceTool
var _ad: SurfaceTool
var _pipe: SurfaceTool
func _init(p: Place) -> void: place = p; _st = Place._new(); _ad = Place._new(); _pipe = Place._new()
## The stands; returns the people who serve there, as _people wants them.
func build(on: Node3D, p: Dictionary) -> Array:
	var z := -(Fives.B + place.out) - 1.35; var q := plan(place.here); var who := []; var k := 0
	for s in q.stalls: _stall(p, Vector3(s[0], 0, z), s[1]); who.append([Vector3(s[0] - 0.55 + 0.9 * (k % 2), 0, z - 1.05), 0.1 - 0.2 * (k % 2), [8, 15, 20][k % 3] if place.here != "beach" else [12, 23][k % 2], 0.0, Folk.STANDS]); k += 1
	for s in q.flags: _flag(p, Vector3(s[0], 0, z + 0.45), s[1])
	if not p.has("sand"): _prints(p)
	_tower(p, Vector3(q.wall, 0, z - 0.75))
	var print_ := ShaderMaterial.new(); print_.shader = load("res://banner.gdshader"); print_.set_shader_parameter("ads", Pic.of("res://assets/venue/ads.png")); print_.set_shader_parameter("dirt", Pic.of("res://assets/places/panel.jpg")); place._paint(on, _ad, print_)
	var plain := StandardMaterial3D.new(); plain.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; plain.vertex_color_use_as_albedo = true; plain.cull_mode = BaseMaterial3D.CULL_DISABLED; place._paint(on, _st, plain)
	var steel := StandardMaterial3D.new(); steel.albedo_color = Color(0.55, 0.57, 0.60); steel.metallic = 0.4; steel.roughness = 0.45; _pipe.generate_normals(); place._paint(on, _pipe, steel)
	var black := StandardMaterial3D.new(); black.albedo_color = Color(0.03, 0.03, 0.035); black.roughness = 0.6; place.led.screen(on, Vector3(q.wall, 2.62, z - 0.55), 0.0, Vector2(4.9, 2.76), black); return who

func _tri(a: Vector3, b: Vector3, c: Vector3, ink: Color, p: Dictionary, soft := 0.0) -> void: # cloth: some light comes through it from the other side
	var n := (b - a).cross(c - a).normalized(); var l := place._light(p, n); var m := place._light(p, -n); var k := l if l.get_luminance() > m.get_luminance() else m; k = l.lerp(k, soft); var t := Color(ink.r * k.r, ink.g * k.g, ink.b * k.b); for v in [a, b, c]: _st.set_color(t); _st.set_uv(Vector2.ZERO); _st.add_vertex(v)
func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, ink: Color, p: Dictionary, soft := 0.0) -> void: _tri(a, b, c, ink, p, soft); _tri(a, c, d, ink, p, soft)
## An advert on a plane: its lower left corner, to the right, up; u0..u1 = how much of its length is shown.
func _sign(row: int, a: Vector3, right: Vector3, up: Vector3, p: Dictionary, u0 := 0.0, u1 := 1.0, k := 1.0) -> void:
	var l := place._light(p, right.cross(up).normalized()) * k; l.a = 1.0
	for q in [[0, 0], [1, 0], [0, 1], [1, 0], [1, 1], [0, 1]]: _ad.set_color(l); _ad.set_uv(Vector2(lerpf(u0, u1, q[0]), (row + lerpf(0.97, 0.03, q[1])) / ROWS)); _ad.add_vertex(a + right * q[0] + up * q[1])
func _stall(p: Dictionary, at: Vector3, row: int) -> void:
	var h := WIDE / 2.0; var d := 0.95; var o := at + Vector3(0, 0, -d); var ink: Color = inks(row)[0]; var other: Color = inks(row)[1]; var top := 2.25; var c := []
	for q in [[-1, 1], [1, 1], [1, -1], [-1, -1]]: var f := o + Vector3(q[0] * h, 0, q[1] * d); c.append(f + Vector3(0, top, 0)); place._pole(_pipe, f, Vector3(0, top, 0), 0.022)
	var peak := o + Vector3(0, 3.05, 0)
	for i in 4: _tri(c[i], c[(i + 1) % 4], peak, ink if i % 2 == 0 else ink.lerp(Color.WHITE, 0.10), p, 0.45)
	_sign(row, c[0] + Vector3(0, -0.34, 0.01), Vector3(WIDE, 0, 0), Vector3(0, 0.36, 0), p) # the cloth that hangs from its edge, with the name
	for i in [1, 3]: _quad(c[i] + Vector3(0, -0.34, 0), c[(i + 1) % 4] + Vector3(0, -0.34, 0), c[(i + 1) % 4], c[i], ink, p, 0.45)
	_quad(c[3] + Vector3(0, -0.02, 0.02), c[2] + Vector3(0, -0.02, 0.02), c[2] + Vector3(0, -top + 0.25, 0.02), c[3] + Vector3(0, -top + 0.25, 0.02), ink.darkened(0.45), p); _sign(row, c[3] + Vector3(0.35, -0.95, 0.04), Vector3(WIDE - 0.7, 0, 0), Vector3(0, 0.34, 0), p, 0.0, 1.0, 0.6) # the wall at the back, in the shade
	var f := at + Vector3(-h + 0.12, 0, -0.10); _quad(f, f + Vector3(WIDE - 0.24, 0, 0), f + Vector3(WIDE - 0.24, 1.0, 0), f + Vector3(0, 1.0, 0), ink, p); _sign(row, f + Vector3(0.05, 0.38, 0.01), Vector3(WIDE - 0.34, 0, 0), Vector3(0, 0.36, 0), p) # the counter
	place._box(_st, at + Vector3(0, 1.0, -0.36), Vector3(WIDE - 0.16, 0.04, 0.56), Color(0.75, 0.74, 0.72), Color(0.82, 0.81, 0.78))
	var dice := RandomNumberGenerator.new(); dice.seed = row * 7 + int(at.x)
	for i in 13: # what is for sale
		var x := at.x - h + 0.35 + i * 0.19; if i in [4, 5, 8]: continue
		var b := Vector3(x, 1.04, at.z - 0.30 - 0.12 * (i % 2)); var tall := 0.17 if row in [1, 2] else 0.11
		if row == 6 or row == 2: place._box(_st, b, Vector3(0.15, tall, 0.12), ink.lerp(other, 0.5 * (i % 2)), other)
		else: place._round(_st, b, b + Vector3(0, tall, 0), 0.032, 0.032, 7, ink, ink); place._round(_st, b + Vector3(0, tall, 0), b + Vector3(0, tall + 0.04, 0), 0.030, 0.014, 7, other, other)
	for i in 3: place._box(_st, o + Vector3(-h + 0.35 + 0.52 * i, 0, -d + 0.32), Vector3(0.46, 0.34 + 0.34 * float(i == 1), 0.34), ink.darkened(0.2), ink)
## A tall flag that bends in the wind, on a stick in a foot.
func _flag(p: Dictionary, at: Vector3, row: int) -> void:
	place._pole(_pipe, at, Vector3(0, 3.5, 0), 0.016); place._box(_st, at, Vector3(0.42, 0.05, 0.42), Color(0.12, 0.12, 0.13), Color(0.16, 0.16, 0.17)); var l := place._light(p, Vector3.BACK); var n := 8
	for i in n: for q in [[0, 0], [1, 0], [0, 1], [1, 0], [1, 1], [0, 1]]: # the writing runs upwards
		var v: float = (i + q[1]) / float(n); var w: float = 0.68 * (1.0 - 0.55 * pow(v, 5.0)); var x: float = q[0] * w; l.a = 1.0
		_ad.set_color(l * (0.92 + 0.12 * sin(v * 9.0 + x * 5.0))); _ad.set_uv(Vector2(lerpf(0.02, 0.98, v), (row + lerpf(0.04, 0.96, q[0])) / ROWS)); _ad.add_vertex(at + Vector3(x, 0.75 + v * 2.7, 0.07 * sin(v * 6.0 + x * 4.0) * q[0]))
## Cloths tied to the boards on the far side and behind the goals.
func _prints(p: Dictionary) -> void:
	var B := Fives.B + place.out; var L := Fives.L + place.out; var k := 0
	for x in [-20.5, -11.5, -3.2, 5.0, 13.2, 21.0]: _sign([3, 7, 1, 11, 9, 13][k], Vector3(x - 2.1, 0.20, -B + 0.10), Vector3(4.2, 0, 0), Vector3(0, 0.62, 0), p); k += 1
	for z in [-9.0, 8.0]: _sign([5, 10][0 if z < 0 else 1], Vector3(L - 0.10, 0.20, z - 1.9), Vector3(0, 0, 3.8), Vector3(0, 0.60, 0), p); _sign([14, 6][0 if z < 0 else 1], Vector3(-L + 0.10, 0.20, z + 1.9), Vector3(0, 0, -3.8), Vector3(0, 0.60, 0), p)
## Two lattice masts that carry the screen.
func _tower(_p: Dictionary, at: Vector3) -> void:
	for s in [-1, 1]:
		var o := at + Vector3(s * 2.72, 0, 0); var a := 0.15
		for x in [-a, a]: for z in [-a, a]: place._pole(_pipe, o + Vector3(x, 0, z), Vector3(0, 4.3, 0), 0.022)
		for i in 9: var y := i * 0.47; var f := 1.0 if i % 2 == 0 else -1.0; place._pole(_pipe, o + Vector3(-a * f, y, a), Vector3(2 * a * f, 0.47, 0), 0.012); place._pole(_pipe, o + Vector3(a * s, y, -a * f), Vector3(0, 0.47, 2 * a * f), 0.012)
		place._box(_st, o, Vector3(0.9, 0.16, 0.9), Color(0.14, 0.14, 0.15), Color(0.2, 0.2, 0.21))
	place._pole(_pipe, at + Vector3(-2.9, 4.22, 0), Vector3(5.8, 0, 0), 0.03)
