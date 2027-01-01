class_name Hall extends RefCounted
## What stands over the people in the big places: a second tier, and the roof with its girders and its lamps. All of it solid; the light is worked out once, corner by corner.
## "open" = a stadium: a roof over the stands only, sky over the court. "closed" = a hall: girders from wall to wall, lamps in rows, the score hung up in the middle.
const TIER := {"open": 10, "closed": 7} ## rows of the upper tier
const RISE := 0.62 ## how much higher each of them sits
const PLAIN := 0.0
const PANELS := 4.0
const SHEET := 7.0
const BLOCKS := 6.0

var _st := SurfaceTool.new()
var _shine := SurfaceTool.new() ## lamps and their glow: added to what is behind them
var kind := "open"
func _init(what: String) -> void:
	kind = what; _st.begin(Mesh.PRIMITIVE_TRIANGLES); _st.set_custom_format(0, SurfaceTool.CUSTOM_RGBA8_UNORM); _shine.begin(Mesh.PRIMITIVE_TRIANGLES)

## Four corners, seen from where `to` points; c in linear light at each of them.
func _quad(p: Array, to: Vector3, c: Array, uv: Array, what: float) -> void:
	var o := [0, 1, 2, 0, 2, 3]; if ((p[1] - p[0]) as Vector3).cross(p[2] - p[0]).dot(to) > 0.0 or ((p[1] - p[0]) as Vector3).cross(p[2] - p[0]).length() < 1e-6 and ((p[2] - p[0]) as Vector3).cross(p[3] - p[0]).dot(to) > 0.0: o = [0, 2, 1, 0, 3, 2]
	for i: int in o:
		var k: Color = c[i]; _st.set_custom(0, Color(sqrt(clampf(k.r / 2.0, 0.0, 1.0)), sqrt(clampf(k.g / 2.0, 0.0, 1.0)), sqrt(clampf(k.b / 2.0, 0.0, 1.0)), what / 255.0)); _st.set_uv(uv[i]); _st.set_uv2(Vector2(-1, 0)); _st.add_vertex(p[i])
## A band along one side and round its corners, from so far back and high to there. to = -1: seen from the court, 1: from below or above (the sign of `up`).
func _band(road: Callable, d0: float, y0: float, d1: float, y1: float, c0: Color, c1: Color, what: float, size: float, up := 0.0) -> void:
	var a: Array = road.call(d0); var b: Array = road.call(d1); var s := 0.0; var wide := Vector2(d1 - d0, y1 - y0).length() / size
	for i in a.size() - 1:
		var l: float = (b[i] as Vector2).distance_to(b[i + 1]); var in_ := -((a[i] + a[i + 1]) as Vector2).normalized(); var to := Vector3(in_.x, up, in_.y) if up == 0.0 else Vector3(0, up, 0)
		_quad([_up(a[i], y0), _up(a[i + 1], y0), _up(b[i + 1], y1), _up(b[i], y1)], to, [c0, c0, c1, c1], [Vector2(s, wide), Vector2(s + l / size, wide), Vector2(s + l / size, 0), Vector2(s, 0)], what); s += l / size
static func _up(p: Vector2, y: float) -> Vector3: return Vector3(p.x, y, p.y)
## A steel bar from a to b, square; lit from below by the bright court, from the side by the open roof.
func _bar(a: Vector3, b: Vector3, r: float, c: Color) -> void:
	var w := (b - a).normalized(); var u := w.cross(Vector3.UP if absf(w.y) < 0.9 else Vector3.RIGHT).normalized(); var v := w.cross(u)
	for n: Vector3 in [u, -u, v, -v]:
		var s := n.cross(w) * r; var f := 0.55 + 0.45 * maxf(-n.y, 0.0) + 0.25 * maxf(-n.dot(Vector3(a.x, 0, a.z).normalized()), 0.0); var k := Color(c.r * f, c.g * f, c.b * f)
		_quad([a + n * r - s, b + n * r - s, b + n * r + s, a + n * r + s], n, [k, k, k, k], [Vector2.ZERO, Vector2(0, 0.1), Vector2(0.02, 0.1), Vector2(0.02, 0)], PLAIN)
## A girder: two chords and the bars between them.
func _girder(a0: Vector3, a1: Vector3, b0: Vector3, b1: Vector3, n: int, r: float, c: Color) -> void: # a = the lower chord, b = the upper one
	_bar(a0, a1, r, c); _bar(b0, b1, r, c)
	for i in n: var p := a0.lerp(a1, float(i) / n); var q := b0.lerp(b1, (i + 0.5) / n); _bar(p, q, r * 0.55, c); _bar(q, a0.lerp(a1, float(i + 1) / n), r * 0.55, c)
## A bright face, and light spilling round it. Seen from `to`.
func _lamp(at: Vector3, u: Vector3, v: Vector3, c: Color, glow: float) -> void:
	for q in [[1.0, 1.0, 0.0], [glow, 0.20, 1.0]]:
		var g := 1.0 if q[2] == 0.0 else 0.0; var w: float = 0.0 if q[2] == 0.0 else maxf(u.length(), v.length()) * (glow - 1.0); var uu := u + u.normalized() * w; var vv := v + v.normalized() * w
		for e in [[-1, -1], [1, -1], [1, 1], [-1, -1], [1, 1], [-1, 1]]: _shine.set_color(Color(c.r * q[1], c.g * q[1], c.b * q[1], g)); _shine.set_uv(Vector2(e[0], e[1])); _shine.add_vertex(at + uu * e[0] + vv * e[1])

## One side of the place. road = the way round at so many metres behind the first row; top = [how far back, how high] the lower tier ends. Returns the front edge of the second tier's first row.
func side(road: Callable, out: Vector2, front: float, top: Vector2, half: float) -> void:
	var rows: int = TIER[kind]; var open := kind == "open"; var dim := 1.0 if open else 0.42; var base := tier(top); var pale := Color(0.62, 0.64, 0.68) * dim; var dark := Color(0.055, 0.06, 0.07)
	# the edge of the second tier over the last rows of the first, and its dark underside
	_band(road, base.x - 1.3, base.y - 1.55, base.x + 1.5, base.y - 1.35, Color(0.20, 0.20, 0.21) * dim, dark, PANELS, 4.0, -1.0)
	_band(road, base.x - 1.3, base.y - 1.55, base.x - 1.3, base.y + 0.45, pale * 0.55, pale, PANELS, 4.0); _band(road, base.x - 1.3, base.y + 0.45, base.x - 1.1, base.y + 0.45, pale, pale, PLAIN, 4.0, 1.0)
	var back := base.x + rows * Fans.DEEP; var high := base.y + rows * RISE
	if open:
		_band(road, back, high - 0.4, back, high + 2.4, Color(0.10, 0.105, 0.115), Color(0.16, 0.165, 0.18), PANELS, 4.0) # the wall behind the last row
		_band(road, back, high + 2.4, back, high + 4.2, Color(0.50, 0.58, 0.68), Color(0.36, 0.42, 0.50), PANELS, 4.0) # daylight comes in through a long window under the roof
		var ys := high + 4.2; var ye := high + 6.6; var edge := 1.4
		_band(road, back + 1.0, ys, lerpf(back, edge, 0.72), lerpf(ys, ye, 0.72), Color(0.17, 0.175, 0.185), Color(0.33, 0.34, 0.36), SHEET, 3.0, -1.0) # the roof from below, lighter towards the open
		_band(road, lerpf(back, edge, 0.72), lerpf(ys, ye, 0.72), edge, ye, Color(0.95, 1.0, 1.06), Color(1.25, 1.3, 1.36), SHEET, 3.0, -1.0) # its last metres let the light through
		_band(road, edge, ye - 0.35, edge, ye + 0.95, Color(0.85, 0.87, 0.9), Color(1.25, 1.26, 1.28), PLAIN, 4.0); _band(road, back + 1.0, ys + 0.5, edge, ye + 0.95, Color(0.9, 0.9, 0.9), Color(1.0, 1.0, 1.0), SHEET, 3.0, 1.0)
		var t := Vector2(-out.y, out.x); var steel := Color(0.50, 0.52, 0.56); var many := roundi(half * 2.0 / 7.2)
		for i in many + 1:
			var x := lerpf(-half, half, float(i) / many); var at := func(d: float, y: float) -> Vector3: var w := out * (front + d) + t * x; return Vector3(w.x, y, w.y)
			_girder(at.call(back + 0.4, ys - 1.9), at.call(edge + 0.5, ye - 0.55), at.call(back + 0.4, ys - 0.15), at.call(edge + 0.5, ye - 0.16), 9, 0.10, steel)
		for d: float in [0.25, 0.5, 0.74]: _ring(road, lerpf(back, edge, d), lerpf(ys, ye, d) - 0.18, 0.07, steel)
		_ring(road, edge + 1.0, ye - 0.95, 0.09, steel)
		for i in int(half * 2.0 / 2.4): # the lamps along the edge look down on to the court
			if i % 5 == 4: continue
			var x := -half + 1.2 + i * 2.4; var w := out * (front + edge + 0.8) + t * x; var v := Vector3(-out.x * 0.34, -0.55, -out.y * 0.34).normalized() # where it looks
			_box(Vector3(w.x, ye - 1.15, w.y), Vector3(t.x, 0, t.y) * 0.62, v.cross(Vector3(t.x, 0, t.y)) * 0.30, v * 0.10, Color(0.10, 0.10, 0.11)); _lamp(Vector3(w.x, ye - 1.15, w.y) + v * 0.12, Vector3(t.x, 0, t.y) * 0.55, v.cross(Vector3(t.x, 0, t.y)) * 0.24, Color(1.0, 1.0, 0.98), 2.2)
	else:
		_band(road, back, high - 0.4, back, high + 2.2, Color(0.030, 0.032, 0.040), Color(0.045, 0.047, 0.055), BLOCKS, 3.0); _band(road, back, high + 2.2, back, HALL_Y + 0.5, Color(0.045, 0.047, 0.055), Color(0.022, 0.023, 0.028), PANELS, 4.0)
		_band(road, back - 0.03, high + 2.2, back - 0.03, high + 2.45, Color(0.9, 1.1, 1.6), Color(0.9, 1.1, 1.6), PLAIN, 4.0) # a line of light along the wall
## A bar that goes round with the stands.
func _ring(road: Callable, d: float, y: float, r: float, c: Color) -> void: var p: Array = road.call(d); for i in p.size() - 1: _bar(_up(p[i], y), _up(p[i + 1], y), r, c)
func _box(at: Vector3, u: Vector3, v: Vector3, w: Vector3, c: Color) -> void:
	for q in [[u, v, w], [v, w, u], [w, u, v]]: for s: float in [-1.0, 1.0]: var n: Vector3 = q[2] * s; var k := Color(c.r, c.g, c.b) * (0.7 + 0.5 * maxf(n.normalized().y, 0.0)); _quad([at + n - q[0] - q[1], at + n + q[0] - q[1], at + n + q[0] + q[1], at + n - q[0] + q[1]], n, [k, k, k, k], [Vector2.ZERO, Vector2(0.2, 0), Vector2(0.2, 0.2), Vector2(0, 0.2)], PLAIN)
## Where the first row of the second tier sits: how far back and how high.
static func tier(top: Vector2) -> Vector2: return Vector2(top.x - 0.9, top.y + 3.9)

const HALL_Y := 19.5 ## under the girders of the hall
## The ceiling of the hall, from wall to wall.
func ceiling(x: float, z: float) -> void:
	var n := 20; var m := 12; var lights := []
	for i in 12: for k: float in [-10.0, -3.4, 3.4, 10.0]: lights.append(Vector3(-27.5 + i * 5.0, HALL_Y - 0.25, k))
	var glow := func(p: Vector3) -> float:
		var g := 0.0
		for l: Vector3 in lights: g += 1.0 / (6.0 + p.distance_squared_to(l))
		return g
	var at := func(i: int, k: int) -> Vector3: var w := Vector3((float(i) / n * 2.0 - 1.0) * x, 0, (float(k) / m * 2.0 - 1.0) * z); w.y = HALL_Y + 2.1 + 1.6 * (1.0 - pow(absf(w.z) / z, 2.0)); return w
	for i in n: for k in m:
		var p := [at.call(i, k), at.call(i + 1, k), at.call(i + 1, k + 1), at.call(i, k + 1)]; var c := []; var uv := []
		for q: Vector3 in p: var g: float = 0.035 + 0.085 * glow.call(q); c.append(Color(g, g * 1.02, g * 1.12)); uv.append(Vector2(q.z / 3.0, q.x / 3.0))
		_quad(p, Vector3.DOWN, c, uv, SHEET)
	var steel := Color(0.30, 0.31, 0.34); var many := 11
	for i in many:
		var a := lerpf(-x + 3.0, x - 3.0, float(i) / (many - 1)); var n2 := 10
		for s: float in [-1.0, 1.0]: # two halves, each rising to the middle
			_girder(Vector3(a, HALL_Y, s * (z - 0.5)), Vector3(a, HALL_Y + 0.9, 0), Vector3(a, HALL_Y + 2.0, s * (z - 0.5)), Vector3(a, HALL_Y + 3.5, 0), n2, 0.11, steel)
	for k: float in [-0.8, -0.55, -0.28, 0.0, 0.28, 0.55, 0.8]: _bar(Vector3(-x, HALL_Y + 2.0 + 1.5 * (1.0 - k * k), k * z), Vector3(x, HALL_Y + 2.0 + 1.5 * (1.0 - k * k), k * z), 0.07, steel)
	for k: float in [-6.7, 6.7]: # the way for those who look after the lamps
		_bar(Vector3(-31, HALL_Y - 0.1, k), Vector3(31, HALL_Y - 0.1, k), 0.35, Color(0.05, 0.05, 0.055)); for h: float in [-0.5, 0.5]: _bar(Vector3(-31, HALL_Y + 0.9, k + h), Vector3(31, HALL_Y + 0.9, k + h), 0.03, steel)
	for k: float in [-15.0, 15.0]: # air comes out of these
		for i in 8: var a0 := TAU * i / 8; var a1 := TAU * (i + 1) / 8; var r := 0.55; var o := Vector3(0, HALL_Y + 0.3, k); var p0 := Vector3(0, sin(a0), cos(a0)) * r; var p1 := Vector3(0, sin(a1), cos(a1)) * r; var f0 := 0.10 - 0.06 * sin(a0); var f1 := 0.10 - 0.06 * sin(a1); _quad([o + p0 - Vector3(33, 0, 0), o + p0 + Vector3(33, 0, 0), o + p1 + Vector3(33, 0, 0), o + p1 - Vector3(33, 0, 0)], p0 + p1, [Color(f0, f0, f0 * 1.05), Color(f0, f0, f0 * 1.05), Color(f1, f1, f1 * 1.05), Color(f1, f1, f1 * 1.05)], [Vector2(0, 0), Vector2(0, 12), Vector2(0.3, 12), Vector2(0.3, 0)], SHEET)
	for l: Vector3 in lights: _box(l + Vector3(0, 0.10, 0), Vector3(1.05, 0, 0), Vector3(0, 0, 0.22), Vector3(0, 0.08, 0), Color(0.12, 0.12, 0.13)); _lamp(l, Vector3(0.95, 0, 0), Vector3(0, 0, 0.16), Color(1.0, 0.98, 0.95), 2.0); for s: float in [-0.8, 0.8]: _bar(l + Vector3(s, 0.15, 0), l + Vector3(s, 1.3, 0), 0.015, steel)
	# the score hangs in the middle
	for s in [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 0, -1)]: var t := Vector3(s.z, 0, -s.x); _quad([CUBE + s * 2.7 - t * 2.7 + Vector3(0, -1.7, 0), CUBE + s * 2.7 + t * 2.7 + Vector3(0, -1.7, 0), CUBE + s * 2.7 + t * 2.7 + Vector3(0, 1.7, 0), CUBE + s * 2.7 - t * 2.7 + Vector3(0, 1.7, 0)], s, [Color(0.05, 0.05, 0.055), Color(0.05, 0.05, 0.055), Color(0.07, 0.07, 0.075), Color(0.07, 0.07, 0.075)], [Vector2.ZERO, Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)], PLAIN)
	_quad([CUBE + Vector3(-2.7, -1.7, -2.7), CUBE + Vector3(2.7, -1.7, -2.7), CUBE + Vector3(2.7, -1.7, 2.7), CUBE + Vector3(-2.7, -1.7, 2.7)], Vector3.DOWN, [Color(0.16, 0.16, 0.17), Color(0.16, 0.16, 0.17), Color(0.16, 0.16, 0.17), Color(0.16, 0.16, 0.17)], [Vector2.ZERO, Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)], SHEET)
	for a: float in [-2.2, 2.2]: for b: float in [-2.2, 2.2]: _bar(CUBE + Vector3(a, 1.7, b), Vector3(a, HALL_Y + 1.0, b), 0.025, steel)
const CUBE := Vector3(0, 13.2, 0)

func solid() -> ArrayMesh: _st.index(); return _st.commit()
func lamps() -> ArrayMesh: return _shine.commit()
static func stone() -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://town.gdshader"); m.set_shader_parameter("surfaces", Pic.of("res://assets/town/surfaces.jpg")); return m
static func light() -> ShaderMaterial: var m := ShaderMaterial.new(); m.shader = load("res://lamp.gdshader"); return m
