class_name Tunnel extends Node3D
## The way the sides come in a big place: a passage under the stand in the middle of the far side, open above where the first rows are cut away, with lamps in its ceiling, the names of both sides on its walls and a lit frame at its mouth.
const W := 2.1 ## half of its width
const H := 2.7
const LONG := 14.5
const CUT := 5 ## so many rows are cut away over it
const LAMPS := 2.4 ## from one to the next
var mouth := 0.0 ## where it opens, along z
var gates := [] ## the boards before it, two wings on hinges: open while they come out
var open := false
var _h := Hall.new("closed")
var _lid := 0.0 ## where its ceiling begins
var _day := 1.0

func _init(fz: float, light: float, prints: Material) -> void:
	mouth = -(fz - Fans.STEP) + 0.06; _lid = -(fz + CUT * Fans.DEEP); _day = light; var end := mouth - LONG; var st := Fans._new()
	var wall := Color(0.86, 0.87, 0.88); var dado := Color(0.035, 0.075, 0.24); var n := 30
	for s: float in [-1.0, 1.0]:
		var x := s * W; var to := Vector3(-s, 0, 0)
		for i in n:
			var a := lerpf(mouth, end, float(i) / n); var b := lerpf(mouth, end, float(i + 1) / n)
			for q in [[0.0, 0.95, dado], [0.95, 1.0, Color(0.9, 0.66, 0.08)], [1.0, 1.85, wall], [1.85, H, wall]]: _face([Vector3(x, q[0], a), Vector3(x, q[0], b), Vector3(x, q[1], b), Vector3(x, q[1], a)], to, q[2], Hall.PLAIN if q[2] != wall else Hall.PANELS, 3.0)
		var back := Color(0.30, 0.31, 0.34) * light; var o := s * (W + 0.18) # its other side and its top, where the rows are cut
		_h._quad([Vector3(o, 0.3, mouth), Vector3(o, 0.3, _lid), Vector3(o, H, _lid), Vector3(o, H, mouth)], -to, [back, back, back, back], [Vector2(0, 1), Vector2(1.5, 1), Vector2(1.5, 0), Vector2(0, 0)], Hall.PANELS); _h._quad([Vector3(x, H, mouth), Vector3(x, H, _lid), Vector3(o, H, _lid), Vector3(o, H, mouth)], Vector3.UP, [back * 1.5, back * 1.5, back * 1.5, back * 1.5], [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO], Hall.PLAIN)
		for z in [mouth - 0.05, _lid]: for y in [H, H + 0.55, H + 1.02]: if z == _lid and y > H: _h._bar(Vector3(-W, y, z + 0.1), Vector3(W, y, z + 0.1), 0.025, Color(0.5, 0.52, 0.56) * light) # a rail over the lid
		for k in 2: # the name and the emblem: on one wall ours, on the other theirs
			var z0 := mouth - 1.6 - 6.1 * k; var z1 := z0 - 5.4; var row := 0.0 if s < 0.0 else 1.0
			for i in 6:
				var u0 := i / 6.0; var u1 := (i + 1) / 6.0
				for e in [[u0, 0], [u1, 0], [u1, 1], [u0, 0], [u1, 1], [u0, 1]]: var at := Vector3(x - s * 0.012, 1.18 + 0.68 * e[1], lerpf(z1, z0, e[0]) if s > 0.0 else lerpf(z0, z1, e[0])); var k_ := lit(at, to); st.set_color(Color(k_, k_, k_) * 1.15); st.set_uv(Vector2(e[0], (row + 1.0 - lerpf(0.02, 0.98, e[1])) / 4.0)); st.add_vertex(at)
	for i in n: # the floor with its carpet; the ceiling
		var a := lerpf(mouth + 0.9, end, float(i) / n); var b := lerpf(mouth + 0.9, end, float(i + 1) / n)
		for q in [[-W, -1.35, Color(0.10, 0.10, 0.11)], [-1.35, -1.27, Color(0.75, 0.75, 0.74)], [-1.27, 1.27, Color(0.05, 0.13, 0.34)], [1.27, 1.35, Color(0.75, 0.75, 0.74)], [1.35, W, Color(0.10, 0.10, 0.11)]]: _face([Vector3(q[0], 0.018, a), Vector3(q[1], 0.018, a), Vector3(q[1], 0.018, b), Vector3(q[0], 0.018, b)], Vector3.UP, q[2], Hall.PLAIN, 3.0)
		if a <= _lid + 0.46: _face([Vector3(-W, H, a), Vector3(W, H, a), Vector3(W, H, b), Vector3(-W, H, b)], Vector3.DOWN, Color(0.55, 0.56, 0.58), Hall.SHEET, 3.0)
	var z := _lid - 0.9
	while z > end + 0.4:
		for x in [-1.05, 1.05]: _h._lamp(Vector3(x, H - 0.03, z), Vector3(0.11, 0, 0), Vector3(0, 0, 0.62), Color(1.5, 1.46, 1.35), 2.2)
		z -= LAMPS
	_face([Vector3(-W, 0, end), Vector3(W, 0, end), Vector3(W, H, end), Vector3(-W, H, end)], Vector3.BACK, Color(0.42, 0.44, 0.48), Hall.PANELS, 3.0) # at its end a door with two wings
	for s in [-1.0, 1.0]: _face([Vector3(s * 0.02, 0, end + 0.02), Vector3(s * 0.95, 0, end + 0.02), Vector3(s * 0.95, 2.15, end + 0.02), Vector3(s * 0.02, 2.15, end + 0.02)], Vector3.BACK, Color(0.06, 0.07, 0.10), Hall.PLAIN, 3.0); _face([Vector3(s * 0.30, 1.25, end + 0.03), Vector3(s * 0.65, 1.25, end + 0.03), Vector3(s * 0.65, 1.85, end + 0.03), Vector3(s * 0.30, 1.85, end + 0.03)], Vector3.BACK, Color(0.75, 0.82, 0.90), Hall.PLAIN, 3.0)
	var c := Color(0.045, 0.06, 0.115) * light; var high := 0.55 + CUT * Fans.RISE + 0.72; _h._quad([Vector3(-W - 0.2, H, _lid + 0.45), Vector3(W + 0.2, H, _lid + 0.45), Vector3(W + 0.2, high, _lid + 0.45), Vector3(-W - 0.2, high, _lid + 0.45)], Vector3.BACK, [c, c, c * 1.4, c * 1.4], [Vector2(0, 0.5), Vector2(1.5, 0.5), Vector2(1.5, 0), Vector2(0, 0)], Hall.PANELS) # under the row over it
	# the frame at its mouth, and the lit words in it
	var f := Color(0.03, 0.035, 0.05); var head := Fans._new()
	for s in [-1.0, 1.0]: _box(Vector3(s * (W + 0.14), 0, mouth + 0.10), Vector3(0.34, H + 0.62, 0.34), f)
	_box(Vector3(0, H, mouth + 0.10), Vector3(W * 2 - 0.06, 0.62, 0.34), f)
	for q in [[Vector3(-W - 0.31, H, mouth + 0.275), Vector3(W + 0.31, 0, 0), 0.62, 0, 0.03, 0.68], [Vector3(0, H, mouth + 0.275), Vector3(W + 0.31, 0, 0), 0.62, 1, 0.03, 0.68], [Vector3(-W - 0.28, 0.1, mouth + 0.275), Vector3(0.28, 0, 0), H - 0.1, 0, 0.95, 0.96], [Vector3(W, 0.1, mouth + 0.275), Vector3(0.28, 0, 0), H - 0.1, 1, 0.95, 0.96]]: # each half in the colours of one side, with its name
		for e in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]: head.set_color(Color.WHITE); head.set_uv(Vector2(lerpf(q[4], q[5], e[0]), (q[3] + 1.0 - lerpf(0.02, 0.98, e[1])) / 4.0)); head.add_vertex(q[0] + q[1] * e[0] + Vector3(0, q[2] * e[1], 0))
	for q in [[_h.solid(), Hall.stone()], [_h.lamps(), Hall.light()], [st.commit(), prints], [head.commit(), prints]]: var m := MeshInstance3D.new(); m.mesh = q[0]; m.material_override = q[1]; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(m)
func wing(i: int, at: Vector3, st: SurfaceTool) -> void:
	var n := Node3D.new(); n.position = at; add_child(n); var m := MeshInstance3D.new(); m.mesh = st.commit(); m.material_override = Led.board(); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.add_child(m); n.set_meta("way", 1.0 if i == 0 else -1.0); gates.append(n)
func now(o: bool) -> void: # without the time it takes
	open = o; for g: Node3D in gates: g.rotation.y = (1.62 if o else 0.0) * float(g.get_meta("way"))
func _process(dt: float) -> void:
	for g: Node3D in gates: var to: float = (1.62 if open else 0.0) * float(g.get_meta("way")); if g.rotation.y != to: g.rotation.y = move_toward(g.rotation.y, to, 1.5 * dt)
## How much light comes to a wall that looks that way: from the lamps over it, and from the bright place outside.
func lit(at: Vector3, to: Vector3) -> float:
	var o := 0.17 + 0.75 * _day * exp(-maxf(mouth - at.z, 0.0) / 2.6) * (0.75 + 0.25 * absf(to.y)); var z := _lid - 0.9
	while z > mouth - LONG + 0.4:
		z -= LAMPS
		for x in [-1.05, 1.05]: var d := Vector3(x, H + 0.05, z + LAMPS) - at; o += 0.75 * maxf(d.normalized().dot(to) * 0.8 + 0.2, 0.0) / (0.6 + d.length_squared())
	return o
func _face(p: Array, to: Vector3, c: Color, what: float, size: float) -> void:
	var k := p.map(func(v): var l := lit(v, to); return Color(c.r * l, c.g * l, c.b * l)); var u: Vector3 = p[1] - p[0]; _h._quad(p, to, k, p.map(func(v): return Vector2((v as Vector3).dot(u.normalized()), -(v as Vector3).dot(((p[3] - p[0]) as Vector3).normalized())) / size), what)
func _box(at: Vector3, big: Vector3, c: Color) -> void:
	var h := big / 2.0; var o := at + Vector3(0, h.y, 0)
	for q in [[Vector3.BACK, Vector3.RIGHT], [Vector3.RIGHT, Vector3.BACK], [Vector3.LEFT, Vector3.BACK], [Vector3.FORWARD, Vector3.RIGHT], [Vector3.UP, Vector3.RIGHT], [Vector3.DOWN, Vector3.RIGHT]]:
		var n: Vector3 = q[0]; var u: Vector3 = q[1] * h; var v: Vector3 = (Vector3.UP if absf(n.y) < 0.5 else Vector3.BACK) * h; var m := o + n * h; var k := c * (1.0 + 0.6 * maxf(n.y, 0.0)) * _day; _h._quad([m - u - v, m + u - v, m + u + v, m - u + v], n, [k, k, k, k], [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO], Hall.PLAIN)
