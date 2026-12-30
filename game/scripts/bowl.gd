extends RefCounted
const City := preload("res://scripts/city.gd")
## Builds the stands of one ground from its description in data/grounds.json: the line the front row follows, the rows in each tier of each side, the roof,
## and what makes the place itself (towers, masts, pylons, a running track, the town outside). Everything is one low mesh for each side; the shader draws rows, seats and stairs.
## Sides go round from the main stand: 0 main (z-), 1 right (x+), 2 far (z+), 3 left (x-). Lengths are metres, all measured from the middle of the pitch.
const NAMES := ["main", "right", "far", "left"]
const DEEP := 0.80                              ## one row
const RISE := [0.34, 0.46, 0.55, 0.60]          ## a row's step, tier by tier
const MOST := 20500                             ## people drawn at once
const MID := Vector3(0, 0, 34)
var st: Node3D                                  ## stage.gd
var g := {}                                     ## the description
var box := false
var half := Vector2(64.0, 42.6)
var bend := 6.0
var sec: Array = []                             ## the runs of stands: each a list of stations {p, n, a, b, t, u, own}
var prof: Array = []                            ## for each side its tiers [first d, first h, rows, step, curve]
var tops: Array = []                            ## for each side [d, h] behind its last row
var over: Array = []                            ## for each side its roof [inner d, inner h, outer d, outer h] or []
var kind := "flat"
var _b: Array = []                              ## what each side's mesh is made of so far
var _lamps: Array = [[], [], [], []]
var _r := RandomNumberGenerator.new()

func _init(stage: Node3D, spec: Dictionary) -> void:
	st = stage; g = spec; box = g.shape == "box"; kind = g.roof; _r.seed = int(st.ground.get("seed", 1))
	half = Vector2(52.5 + float(g.back[1]), 34.0 + float(g.back[0])); bend = 0.1 if box else float(g.bend)
	for i in 4:
		var t: Array = []; var d := 0.0; var h := 1.05; var rows: Array = g.rows[i]
		for k in 4:
			var n := float(rows[k]) if k < rows.size() else 0.0; var c := 0.0024 if k == 0 else 0.0
			if k > 0 and n > 0.0: d -= 2.6; h += 3.0
			t.append([d, h, n, RISE[k], c]); d += n * DEEP; h += n * RISE[k] + c * n * n
		prof.append(t); tops.append([d, h])
		var a := PackedVector3Array(); _b.append([a, PackedVector3Array(), PackedColorArray(), PackedVector2Array(), PackedVector2Array()])
	var high := 0.0; for i in 4: high = maxf(high, float(tops[i][1]))
	for i in 4:
		if kind == "none" or not (i in _roofed()) or float(tops[i][0]) < 3.0: over.append([]); continue
		var out: float = float(tops[i][0]) + 2.0; var back: float = (high if kind in ["ring", "cable", "dish", "shut", "wave"] else float(tops[i][1])) + 3.6; var reach := minf(out - 1.5, 36.0)
		over.append([-14.0 if kind == "shut" else out - reach, back + float({flat = 1.8, posts = 1.0, ring = 0.6, cable = 4.0, dish = -2.6, barrel = 0.4, wave = 2.0, shut = 3.0}[kind]), out, back])
	_walk()
func _roofed() -> Array: return [0, 1, 2, 3] if not g.has("only") else (g.only as Array).map(func(x: float) -> int: return int(x))

## The front row, station by station.
func _walk() -> void:
	var out := [Vector2(0, -1), Vector2(1, 0), Vector2(0, 1), Vector2(-1, 0)]; var loop: Array = []; var u := 0.0
	for i in 4:
		var n: Vector2 = out[i]; var along := Vector2(-n.y, n.x); var l: float = (half.x if i % 2 == 0 else half.y) - bend; var far: float = half.y if i % 2 == 0 else half.x
		if box: l = minf(l, float(g.long[i]) * 0.5); u = 0.0; loop = []
		var parts := maxi(2, roundi(l / 4.0))
		for k in parts + 1: loop.append({p = n * far + along * lerpf(-l, l, float(k) / parts), n = n, a = i, b = i, t = 0.0, u = u + 2.0 * l * k / parts, own = i})
		u += 2.0 * l
		if box:
			if float(tops[i][0]) > 2.0: sec.append(loop)
			continue
		var c := n * (far - bend) + along * l; var m := maxi(4, roundi(bend / 3.0)); var arc := maxf(ceilf((bend + 14.0) * PI * 0.5 / 8.0) * 8.0, 8.0) # stairs keep their eight metres half way up
		for k in range(1, m):
			var q := n.rotated(PI * 0.5 * k / m); loop.append({p = c + q * bend, n = q, a = i, b = (i + 1) % 4, t = smoothstep(0.0, 1.0, float(k) / m), u = u + arc * k / m, own = i if i % 2 == 0 else (i + 1) % 4})
		u += arc
	if not box: loop.append(loop[0].duplicate()); loop[-1].u = u; sec.append(loop)

func _tier(s: Dictionary, k: int) -> Array:
	var x: Array = prof[s.a][k]; if s.t <= 0.0: return x
	var y: Array = prof[s.b][k]; var o := []; for i in 5: o.append(lerpf(x[i], y[i], s.t))
	return o
static func _up(t: Array, r: float) -> float: return t[1] + r * t[3] + t[4] * r * r
func _at(s: Dictionary, d: float, h: float) -> Vector3: var q: Vector2 = s.p + s.n * d; return Vector3(q.x, h, q.y) + MID
func _top(s: Dictionary) -> Array: return tops[s.a] if s.t <= 0.0 else [lerpf(tops[s.a][0], tops[s.b][0], s.t), lerpf(tops[s.a][1], tops[s.b][1], s.t)]
func _over(s: Dictionary) -> Array:
	var x: Array = over[s.a]; if s.t <= 0.0: return x
	var y: Array = over[s.b]
	if x.is_empty() or y.is_empty(): return []
	var o := []; for i in 4: o.append(lerpf(x[i], y[i], s.t))
	return o

func quad(own: int, a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color, uv := Rect2(0, 0, 1, 1), what := 0.0, more := 0.0) -> void: ## a b along the bottom, d c above them
	var x: Array = _b[own]; var n := (b - a).cross(d - a); if n.length_squared() < 1e-8: n = (c - b).cross(d - b)
	n = -n.normalized(); if what == 2.0 and n.y < 0.0: n = -n
	var p := [a, b, c, d]; var t := [uv.position, Vector2(uv.end.x, uv.position.y), uv.end, Vector2(uv.position.x, uv.end.y)]
	for i: int in [0, 1, 2, 0, 2, 3]: x[0].append(p[i]); x[1].append(n); x[2].append(col); x[3].append(t[i]); x[4].append(Vector2(what, more))
func rod(own: int, a: Vector3, b: Vector3, r: float, col: Color, sides := 6, r2 := -1.0) -> void:
	var y := (b - a).normalized(); var x := y.cross(Vector3(0.31, 0.2, 0.93)).normalized(); var z := x.cross(y); if r2 < 0.0: r2 = r
	for i in sides:
		var p := (x * cos(TAU * i / sides) + z * sin(TAU * i / sides)); var q := (x * cos(TAU * (i + 1) / sides) + z * sin(TAU * (i + 1) / sides)); quad(own, a + q * r, a + p * r, b + p * r2, b + q * r2, col)
func block(own: int, at: Vector3, size: Vector3, yaw: float, col: Color, what := 0.0, roof := Color(0, 0, 0, 0)) -> void: ## stands on `at`
	var e := Basis(Vector3.UP, yaw); var x := e.x * size.x * 0.5; var z := e.z * size.z * 0.5; var y := Vector3(0, size.y, 0); var p := [at - x - z, at + x - z, at + x + z, at - x + z]
	for i in 4: var l: float = (p[(i + 1) % 4] - p[i]).length(); quad(own, p[i], p[(i + 1) % 4], p[(i + 1) % 4] + y, p[i] + y, col, Rect2(0, 0, l, size.y), what)
	if roof.a <= 0.0: quad(own, p[0] + y, p[1] + y, p[2] + y, p[3] + y, Color(col.r * 0.7, col.g * 0.7, col.b * 0.7, col.a)); return
	var ridge := y + Vector3(0, size.x * 0.32, 0); quad(own, p[0] + y, p[3] + y, at + z + ridge, at - z + ridge, roof); quad(own, p[1] + y, p[2] + y, at + z + ridge, at - z + ridge, roof)
	quad(own, p[0] + y, p[1] + y, at - z + ridge, at - z + ridge, col); quad(own, p[2] + y, p[3] + y, at + z + ridge, at + z + ridge, col)
static func lin(c: String, a := 1.0) -> Color: var q := Color(c).srgb_to_linear(); q.a = a; return q

var _a: Color; var _c: Color; var _x: Color     ## seats, second seats, steel
func build() -> void:
	_a = lin(g.get("seat", st.club.get("a", "#04603f"))); _c = lin(g.get("seat2", st.club.get("b", "#ffffff"))); _x = lin(g.get("steel", "#d9dcde"))
	if _a.get_luminance() > 0.5: _a = Color(_a.r * 0.62, _a.g * 0.62, _a.b * 0.62)
	if _c.get_luminance() > 0.5: _c = Color(_c.r * 0.62, _c.g * 0.62, _c.b * 0.62)
	for s: Array in sec: _terraces(s); _roof(s); if box: _ends(s)
	if box: _corners()
	for e: String in g.get("extra", []): call("_" + e)
	_town(g.get("town", "city"))
	var m: ShaderMaterial = st.shader("bowl", {cast_tex = st.tex("cast_col.jpg"), stain_tex = st.tex("stain.png"), night = float(st.night), surf = load("res://assets/city/surfaces.jpg")})
	for i in 4:
		var x: Array = _b[i]; if x[0].is_empty(): continue
		var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = x[0]; a[Mesh.ARRAY_NORMAL] = x[1]; a[Mesh.ARRAY_COLOR] = x[2]; a[Mesh.ARRAY_TEX_UV] = x[3]; a[Mesh.ARRAY_TEX_UV2] = x[4]
		var mesh := ArrayMesh.new(); mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); _show(i, mesh, m)
	measure_roof(); _bands(); _people(); if st.night: _shine()
	_shade()
func _show(i: int, mesh: Mesh, m: Material) -> void: var n := MeshInstance3D.new(); n.mesh = mesh; n.material_override = m; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; st.sides[NAMES[i]].add_child(n)

func _seat(u: float, row: float, k: int, side: int, at: Vector2) -> Color: ## which seats are in the second colour
	var c := false
	match String(g.get("pattern", "plain")):
		"stripes": c = int(u / 16.0) % 2 == 1
		"bands": c = k % 2 == 1
		"checks": c = (int(u / 8.0) + int(row / 8.0)) % 2 == 1
		"halves": c = side in [1, 3] if box else absf(at.x) / half.x > absf(at.y) / half.y
		"edge": c = row >= 16.0 and k == 0 or row < 8.0 and k > 0
		"mixed": var x := absi(hash(Vector2i(int(u / 8.0), int(row / 8.0) + k * 9))) % 5; return _a if x < 2 else _c if x == 2 else _a.lerp(_c, 0.5) if x == 3 else Color(.30, .31, .32)
	return _c if c else _a
func _terraces(run: Array) -> void:
	var wall := lin(g.get("wall", "#8d8a84")); var front := Color(st._tint.x * 0.6 + .004, st._tint.y * 0.6 + .004, st._tint.z * 0.6 + .004)
	for i in run.size() - 1:
		var s: Dictionary = run[i]; var e: Dictionary = run[i + 1]; var own: int = s.own if s.t > 0.0 or e.t <= 0.0 else e.own; var last := 0
		for k in 4:
			var x := _tier(s, k); var y := _tier(e, k); var most := maxf(x[2], y[2])
			if most < 1.0: continue
			last = k; var r := 0.0
			if k == 0: quad(own, _at(s, -0.25, 0), _at(e, -0.25, 0), _at(e, -0.25, y[1] + 0.35), _at(s, -0.25, x[1] + 0.35), Color(front, 0.9)); quad(own, _at(s, -0.25, x[1] + 0.35), _at(e, -0.25, y[1] + 0.35), _at(e, 0, y[1]), _at(s, 0, x[1]), Color(.3, .3, .29, 0.9))
			else: # the balcony, its floor from below, and glass or a dark concourse under it
				var x0 := _tier(s, k - 1); var y0 := _tier(e, k - 1); var bs: float = x0[0] + x0[2] * DEEP; var be: float = y0[0] + y0[2] * DEEP; var hs := _up(x0, x0[2]); var he := _up(y0, y0[2]); var glass: bool = k == 1 and g.get("boxes", 1) or k > 1 and most <= 11.0
				quad(own, _at(s, x[0] - 0.2, x[1] - 1.0), _at(e, y[0] - 0.2, y[1] - 1.0), _at(e, y[0] - 0.2, y[1] + 0.5), _at(s, x[0] - 0.2, x[1] + 0.5), Color(.62, .62, .61, 0.6))
				quad(own, _at(s, x[0] - 0.2, x[1] - 1.0), _at(e, y[0] - 0.2, y[1] - 1.0), _at(e, be + 0.1, y[1] - 0.6), _at(s, bs + 0.1, x[1] - 0.6), Color(.10, .10, .10, 0.12))
				quad(own, _at(s, bs, hs), _at(e, be, he), _at(e, be, y[1] - 0.6), _at(s, bs, x[1] - 0.6), Color(.05, .05, .05, 0.15), Rect2(s.u, 0, e.u - s.u, 1), 4.0 if glass else 0.0)
			while r < most:
				var to := minf(r + 8.0, most); var a0 := minf(r, x[2]); var a1 := minf(to, x[2]); var b0 := minf(r, y[2]); var b1 := minf(to, y[2])
				var c := _seat((s.u + e.u) * 0.5, r, k, own, s.p); var roofed: bool = not over[s.a].is_empty(); var see := 0.9 - 0.65 * clampf((x[0] + r * DEEP) / 34.0, 0.0, 1.0) if roofed else 0.95
				quad(own, _at(s, x[0] + a0 * DEEP, _up(x, a0)), _at(e, y[0] + b0 * DEEP, _up(y, b0)), _at(e, y[0] + b1 * DEEP, _up(y, b1)), _at(s, x[0] + a1 * DEEP, _up(x, a1)), Color(c, see), Rect2(s.u, r, e.u - s.u, to - r), 1.0, float(k == 0 and most > 15.0)); r = to
		var ts := _top(s); var te := _top(e); if maxf(ts[0], te[0]) < 1.0: continue
		var os := _over(s); var oe := _over(e); var hs: float = ts[1] + 1.1; var he: float = te[1] + 1.1; if not os.is_empty() and not oe.is_empty() and kind != "posts": hs = lerpf(hs, os[3], 0.62); he = lerpf(he, oe[3], 0.62) # the back wall, then what the street sees
		quad(own, _at(s, ts[0], ts[1] - 0.4), _at(e, te[0], te[1] - 0.4), _at(e, te[0], he), _at(s, ts[0], hs), Color(wall, 0.45), Rect2(s.u, 0, e.u - s.u, 1), 8.0)
		quad(own, _at(e, te[0] + 0.5, 0), _at(s, ts[0] + 0.5, 0), _at(s, ts[0] + 0.5, hs), _at(e, te[0] + 0.5, he), Color(lin(g.glow), 0.8) if g.has("glow") else Color(wall, 0.8), Rect2(s.u, 0, e.u - s.u, hs), 6.0 if g.has("glow") else 7.0)

func _roof(run: Array) -> void:
	var skin := lin(g.get("roofing", "#8b9093")); var under := Color(.055, .058, .062, 0.35) if kind in ["flat", "posts", "barrel"] else Color(.34, .35, .36, 0.5); var rim := lin(g.get("rim", st.club.get("a", "#ffffff"))); var length: float = run[-1].u
	for i in run.size() - 1:
		var s: Dictionary = run[i]; var e: Dictionary = run[i + 1]; var x := _over(s); var y := _over(e)
		if x.is_empty() or y.is_empty(): continue
		var own: int = s.own if s.t > 0.0 or e.t <= 0.0 else e.own; x = x.duplicate(); y = y.duplicate()
		for q: Array in [[s, x], [e, y]]:
			if kind == "wave": var v := 3.4 * sin(q[0].u / length * TAU * 2.0 + 0.8); q[1][1] += v; q[1][3] += v
			if kind == "dish": var v := 2.8 * cos(q[0].u / length * TAU * 2.0 - 0.9); q[1][1] += v; q[1][3] += v
		var parts := 4 if kind == "barrel" else 1
		for k in parts:
			var f0 := float(k) / parts; var f1 := float(k + 1) / parts; var bow := func(o: Array, f: float) -> Vector2: return Vector2(lerpf(o[0], o[2], f), lerpf(o[1], o[3], f) + (sin(PI * f) * 3.6 if parts > 1 else 0.0))
			var p: Vector2 = bow.call(x, f0); var q: Vector2 = bow.call(x, f1); var p2: Vector2 = bow.call(y, f0); var q2: Vector2 = bow.call(y, f1); var uv := Rect2(s.u, p.x, e.u - s.u, q.x - p.x)
			quad(own, _at(s, p.x, p.y), _at(e, p2.x, p2.y), _at(e, q2.x, q2.y), _at(s, q.x, q.y), under, uv, 3.0); quad(own, _at(s, p.x, p.y + 0.45), _at(e, p2.x, p2.y + 0.45), _at(e, q2.x, q2.y + 0.45), _at(s, q.x, q.y + 0.45), skin, uv, 2.0)
			if k == 0 and kind != "shut": var m := 3.2 / maxf(x[2] - x[0], 4.0) * parts; quad(own, _at(s, p.x, p.y - 0.03), _at(e, p2.x, p2.y - 0.03), _at(e, lerpf(p2.x, q2.x, m), lerpf(p2.y, q2.y, m) - 0.03), _at(s, lerpf(p.x, q.x, m), lerpf(p.y, q.y, m) - 0.03), Color(.52, .56, .58, 0.8), uv, 3.0) # clear sheets along the front
		var tall := 0.9 if kind in ["ring", "cable", "dish", "wave", "shut"] else 1.5
		quad(own, _at(s, x[0] - 0.05, x[1] - 0.5), _at(e, y[0] - 0.05, y[1] - 0.5), _at(e, y[0] - 0.05, y[1] - 0.5 + tall), _at(s, x[0] - 0.05, x[1] - 0.5 + tall), Color(rim, 0.9))
		if kind in ["flat", "posts", "barrel"]: # rakers and the frames that carry them
			rod(own, _at(s, x[0] + 0.4, x[1] - 0.5), _at(s, x[2], x[3] - 0.6), 0.16, _x, 4); rod(own, _at(s, lerpf(x[0], x[2], 0.62), lerpf(x[1], x[3], 0.62) - 0.5), _at(s, x[2] - 0.2, _top(s)[1] - 0.2), 0.13, _x, 4)
			rod(own, _at(s, lerpf(x[0], x[2], 0.3), lerpf(x[1], x[3], 0.3) - 1.7), _at(s, x[2], x[3] - 2.4), 0.09, _x, 4)
			if s.t <= 0.0 and e.t <= 0.0: rod(own, _at(s, lerpf(x[0], x[2], 0.3), lerpf(x[1], x[3], 0.3) - 1.7), _at(e, lerpf(y[0], y[2], 0.3), lerpf(y[1], y[3], 0.3) - 1.7), 0.08, _x, 4)
		elif kind in ["cable", "ring", "wave"]: # spokes to a hoop, as on a bicycle wheel
			rod(own, _at(s, x[0] + 0.3, x[1] - 2.6 if kind == "cable" else x[1] - 0.4), _at(s, x[2], x[3] - 0.7), 0.07 if kind == "cable" else 0.15, _x, 4)
			if kind == "cable": rod(own, _at(s, x[0] + 0.3, x[1] - 2.6), _at(e, y[0] + 0.3, y[1] - 2.6), 0.16, _x, 4); rod(own, _at(s, x[0] + 0.3, x[1] - 2.6), _at(s, x[0] + 0.3, x[1]), 0.08, _x, 4)
		for f: float in [0.25, 0.75]: # lamps under the front edge
			var at := _at(s, x[0] + 0.5, x[1] - 0.75).lerp(_at(e, y[0] + 0.5, y[1] - 0.75), f); var a := (_at(e, 0, 0) - _at(s, 0, 0)).normalized() * 0.75; if _lamps[own].is_empty() or _lamps[own].all(func(q: Array) -> bool: return (q[0] as Vector3).distance_squared_to(at) > 36.0): _lamps[own].append([at, s.n.lerp(e.n, f)])
			quad(own, at - a, at + a, at + a + Vector3(0, 0.5, 0), at - a + Vector3(0, 0.5, 0), Color(.95, .97, 1.0) * 1.6, Rect2(0, 0, 1, 1), 5.0)
	if kind == "posts": _girder(run)
func _girder(run: Array) -> void: ## the old way: a lattice across the front held by a post at each end
	var s: Dictionary = run[0]; var e: Dictionary = run[-1]; var x := _over(s); if x.is_empty() or not box: return
	var own: int = s.own; var c := lin(g.get("rim", st.club.get("a", "#ffffff"))); var d := lerpf(x[0], x[2], 0.12); var a := _at(s, d, x[1] + 0.6); var b := _at(e, d, x[1] + 0.6); var n := maxi(6, roundi(a.distance_to(b) / 6.0)); var up := Vector3(0, 4.2, 0)
	rod(own, a, b, 0.22, c, 4); rod(own, a + up, b + up, 0.22, c, 4)
	for i in n: var p := a.lerp(b, float(i) / n); var q := a.lerp(b, float(i + 1) / n); rod(own, p, p.lerp(q, 0.5) + up, 0.12, c, 4); rod(own, p.lerp(q, 0.5) + up, q, 0.12, c, 4)
	for p: Vector3 in [a, b]: rod(own, Vector3(p.x, 0, p.z), p + up, 0.42, c, 6)

func _ends(run: Array) -> void: ## a stand that stops shows its side
	for s: Dictionary in [run[0], run[-1]]:
		var wall := lin(g.get("wall", "#8d8a84"), 0.85); var x := _over(s)
		for k in 4:
			var t := _tier(s, k); if t[2] < 1.0: continue
			var r := 0.0
			while r < t[2]: var to := minf(r + 8.0, t[2]); quad(s.own, _at(s, t[0] + r * DEEP, 0.0 if k == 0 else _up(t, r) - 2.0), _at(s, t[0] + to * DEEP, 0.0 if k == 0 else _up(t, to) - 2.0), _at(s, t[0] + to * DEEP, _up(t, to) + 1.0), _at(s, t[0] + r * DEEP, _up(t, r) + 1.0), wall, Rect2(r * DEEP, 0, (to - r) * DEEP, _up(t, r) + 1.0), 7.0); r = to
		if not x.is_empty(): var d: float = tops[s.a][0]; var h: float = tops[s.a][1]; quad(s.own, _at(s, d * 0.55, _side_h(s, d * 0.55) + 1.0), _at(s, d, h), _at(s, x[2], x[3]), _at(s, lerpf(x[0], x[2], 0.5), lerpf(x[1], x[3], 0.5)), Color(.42, .47, .50, 0.8), Rect2(0, 0, 14, 1), 3.0)
func _side_h(s: Dictionary, d: float) -> float:
	var h := 1.0; for k in 4: var t := _tier(s, k); if t[2] >= 1.0 and d >= t[0]: h = _up(t, minf((d - t[0]) / DEEP, t[2]))
	return h
func _corners() -> void: ## where two stands do not meet: a wall in club colours, a gate, and the police box or groundsman's shed
	var wall := lin(g.get("wall", "#8d8a84"), 0.9); var a := Color(st._tint.x * 0.55 + .004, st._tint.y * 0.55 + .004, st._tint.z * 0.55 + .004, 0.9)
	for i in 4:
		var n: Vector2 = [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)][i]; var own := 0 if n.y < 0 else 2; var lx := minf(half.x, float(g.long[own]) * 0.5); var lz := minf(half.y, float(g.long[1 if n.x > 0 else 3]) * 0.5)
		var p := Vector3(n.x * lx, 0, n.y * (half.y + 0.4)) + MID; var q := Vector3(n.x * (half.x + 9.0), 0, n.y * (half.y + 0.4)) + MID; var r := Vector3(n.x * (half.x + 9.0), 0, n.y * lz) + MID
		for w: Array in [[p, q], [q, r]]: quad(own, w[0], w[1], w[1] + Vector3(0, 2.7, 0), w[0] + Vector3(0, 2.7, 0), wall, Rect2(0, 0, w[0].distance_to(w[1]), 2.7), 7.0); quad(own, w[0] + Vector3(0, 2.7, 0), w[1] + Vector3(0, 2.7, 0), w[1] + Vector3(0, 3.1, 0), w[0] + Vector3(0, 3.1, 0), a)
		if (i + int(st.ground.get("seed", 1))) % 3 == 0: block(own, Vector3(n.x * (half.x + 5.0), 0, n.y * (half.y + 4.5)) + MID, Vector3(5, 3.6, 4), 0.0, Color(.46, .45, .42, 0.9), 0.0, Color(.12, .12, .13, 0.9))

# ---- what makes one place unlike another
func _corner(i: int, d: float) -> Vector3: ## i 0..3 from the corner of main and left, going round; d metres outside the front row
	var n: Vector2 = [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)][i]; var k := bend * 0.293; return Vector3(n.x * (half.x - k + d * 0.707), 0, n.y * (half.y - k + d * 0.707)) + MID
func _reach() -> Vector2:
	var o := Vector2.ZERO; for t: Array in tops: o = o.max(Vector2(t[0], t[1]))
	return o
func _pylons() -> void: ## four floodlight masts in the corners
	var h := maxf(34.0, _reach().y + 14.0); var c := lin("#b9bdc0", 0.9)
	for i in 4:
		var own := 0 if i < 2 else 2; var p := _corner(i, 17.0 if box else _reach().x + 6.0); var to := (MID - p); to.y = 0; to = to.normalized(); var side := to.cross(Vector3.UP)
		for q: Vector3 in [side * 1.5 + to, side * -1.5 + to, -side * 1.5 - to, side * 1.5 - to]: rod(own, p + q, p + q * 0.35 + Vector3(0, h, 0), 0.13, c, 4)
		for k in 7: var y := h * k / 7.0; var w := lerpf(1.0, 0.35, k / 7.0); rod(own, p + (side * 1.5 + to) * w + Vector3(0, y, 0), p + (side * -1.5 + to) * w + Vector3(0, y + h / 7.0, 0), 0.07, c, 4)
		var o := p + Vector3(0, h, 0) + to * 0.6; quad(own, o - side * 3.6 + Vector3(0, -1, 0), o + side * 3.6 + Vector3(0, -1, 0), o + side * 3.6 + Vector3(0, 5.0, 0), o - side * 3.6 + Vector3(0, 5.0, 0), Color(.10, .10, .11, 0.9))
		for k in 12: var at := o + to * 0.12 + side * (float(k % 4) - 1.5) * 1.7 + Vector3(0, 0.1 + float(k / 4) * 1.9, 0); quad(own, at - side * 0.6 + Vector3(0, -0.5, 0), at + side * 0.6 + Vector3(0, -0.5, 0), at + side * 0.6 + Vector3(0, 0.6, 0), at - side * 0.6 + Vector3(0, 0.6, 0), Color(1.5, 1.52, 1.6), Rect2(0, 0, 1, 1), 5.0)
		for k in 4: _lamps[own].append([o + side * (k - 1.5) * 1.8 + Vector3(0, 2.0, 0), Vector2(-to.x, -to.z)])
func _masts() -> void: ## the roof hangs on cables from masts all round
	var c := lin(g.get("mast", "#e6e8ea"), 0.95)
	for s: Array in sec:
		var last := -99.0
		for x: Dictionary in s:
			var o := _over(x); if o.is_empty() or x.u - last < 26.0: continue
			last = x.u; var foot := _at(x, o[2] + 3.0, 0); var head := _at(x, o[2] + 0.5, o[3] + 15.0); rod(x.own, foot, head, 0.55, c, 6, 0.3)
			for f: float in [0.12, 0.5]: rod(x.own, head, _at(x, lerpf(o[0], o[2], f), lerpf(o[1], o[3], f) + 0.4), 0.09, c, 4)
			rod(x.own, head, _at(x, o[2] + 11.0, 0), 0.09, c, 4)
func _giants() -> void: ## two great leaning frames, one over each end
	var c := lin(g.get("mast", "#e6e8ea"), 0.95)
	for e: float in [-1.0, 1.0]:
		var i := 1 if e > 0 else 3; var o: Array = over[i]; if o.is_empty(): continue
		var x: float = e * (half.x + o[2]); var head := Vector3(x + e * 8.0, o[3] + 34.0, 34)
		for z: float in [-1.0, 1.0]: rod(i, Vector3(x + e * 1.0, 0, 34 + z * 17.0), head, 0.9, c, 6, 0.6); for k in 3: rod(i, head, Vector3(e * (half.x + lerpf(o[0], o[2], 0.1)), o[1], 34 + z * (8.0 + k * 12.0)), 0.1, c, 4)
func _towers() -> void: ## ramps wound round concrete towers, with red girders across the top
	var o := _reach(); var h := o.y + 9.0; var c := lin("#c9c4ba", 0.85); var red := lin(g.get("mast", "#b3261f"), 0.95); var p := []
	for i in 4: p.append(_corner(i, o.x + 5.0))
	for i in 8:
		var at: Vector3 = p[i] if i < 4 else MID + [Vector3(0, 0, -half.y - o.x - 8.0), Vector3(0, 0, half.y + o.x + 8.0), Vector3(-half.x - o.x - 8.0, 0, 0), Vector3(half.x + o.x + 8.0, 0, 0)][i - 4]; var own: int = [0, 0, 2, 2, 0, 2, 3, 1][i]; var top := h if i < 4 else h * 0.80
		rod(own, at, at + Vector3(0, top, 0), 5.2, c, 14); for k in int(top / 3.4): rod(own, at + Vector3(0, k * 3.4 + 1.2, 0), at + Vector3(0, k * 3.4 + 1.9, 0), 5.5, Color(.30, .29, .27, 0.6), 14)
	for w: Array in [[0, 1, 0], [3, 2, 2], [0, 3, 3], [1, 2, 1]]:
		var a: Vector3 = p[w[0]] + Vector3(0, h, 0); var b: Vector3 = p[w[1]] + Vector3(0, h, 0); var n := maxi(8, roundi(a.distance_to(b) / 9.0)); var up := Vector3(0, 5.0, 0)
		for y: Vector3 in [Vector3.ZERO, up]: rod(w[2], a + y, b + y, 0.5, red, 4)
		for i in n: var q := a.lerp(b, float(i) / n); var r := a.lerp(b, float(i + 1) / n); rod(w[2], q, q.lerp(r, 0.5) + up, 0.25, red, 4); rod(w[2], q.lerp(r, 0.5) + up, r, 0.25, red, 4)
func _keeps() -> void: ## square corner towers, of brick or of light
	var o := _reach(); var h := o.y + float(g.get("keep", 6.0)); var c := lin(g.get("mast", "#8e3b2c"), 0.9); var glass: bool = g.has("lantern")
	for i in 4:
		var at := _corner(i, 13.0 if box else o.x + 4.0); var own := 0 if i < 2 else 2
		if glass: # open steel lanterns that shine after dark
			for q: Vector3 in [Vector3(3, 0, 3), Vector3(-3, 0, 3), Vector3(3, 0, -3), Vector3(-3, 0, -3)]: rod(own, at + q, at + q + Vector3(0, h + 16.0, 0), 0.35, c, 4)
			block(own, at + Vector3(0, 2, 0), Vector3(5, h + 13.0, 5), 0.0, Color(.55, .62, .70, 0.9), 6.0)
		else:
			block(own, at, Vector3(11, h, 11), 0.0, c); block(own, at + Vector3(0, h, 0), Vector3(11.8, 0.8, 11.8), 0.0, Color(.55, .54, .50, 0.9))
			for k in int(h / 5.0): for e: float in [-1.0, 1.0]: var y := 2.0 + k * 5.0; var x := at.x - signf(at.x) * 5.55; quad(own, Vector3(x, y, at.z + e * 2.8 - 1.1), Vector3(x, y, at.z + e * 2.8 + 1.1), Vector3(x, y + 3.0, at.z + e * 2.8 + 1.1), Vector3(x, y + 3.0, at.z + e * 2.8 - 1.1), Color(.05, .06, .08, 0.6), Rect2(0, 0, 2.2, 1), 4.0)
func _spire() -> void: ## one slender tower behind the far side, where the marathon used to finish
	var p := Vector3(0, 0, half.y + float(tops[0][0]) + 5.0) * Vector3(1, 1, -1) + MID; var c := lin(g.get("mast", "#b98d6b"), 0.9); var h := 52.0; block(0, p, Vector3(5.5, h, 4.0), 0.0, c); for k in 8: block(0, p + Vector3(0, 6.0 + k * 5.6, 2.1), Vector3(2.2, 3.4, 0.3), 0.0, Color(.05, .05, .06, 0.5))
	block(0, p + Vector3(0, h, 0), Vector3(7.0, 1.2, 5.5), 0.0, Color(c.r * 0.7, c.g * 0.7, c.b * 0.7, 0.9)); rod(0, p + Vector3(0, h, 0), p + Vector3(0, h + 12.0, 0), 0.2, _x, 4)
func _cottage() -> void: ## the old clubhouse in the corner by the river
	var p := _corner(0, 9.0); block(0, p, Vector3(12, 7.5, 9), PI * 0.25, lin("#a5553c", 0.95), 0.0, Color(.13, .11, .10, 0.95)); var f := Basis(Vector3.UP, PI * 0.25)
	for k in 4: for y: float in [1.2, 4.6]: var o := p + f * Vector3(6.06, y, -3.2 + k * 2.1); quad(0, o, o + f * Vector3(0, 0, 1.3), o + f * Vector3(0, 1.9, 1.3), o + f * Vector3(0, 1.9, 0), Color(.75, .78, .80, 0.9), Rect2(0, 0, 1.2, 1), 4.0)
	quad(0, p + f * Vector3(7.6, 3.6, -4.5), p + f * Vector3(7.6, 3.6, 4.5), p + f * Vector3(6.0, 3.8, 4.5), p + f * Vector3(6.0, 3.8, -4.5), Color(.85, .85, .83, 0.95))
func _arches() -> void: ## tall white arches behind one goal
	for e: float in [1.0]:
		var x := e * (half.x + float(tops[1][0]) + 3.0); var c := Color(.80, .76, .68, 0.95)
		for k in 9:
			var z := 34.0 + (k - 4) * 11.0; rod(1, Vector3(x, 0, z - 5.5), Vector3(x, 17, z - 5.5), 0.9, c, 6)
			for i in 6: var a := PI * i / 6.0; var b := PI * (i + 1) / 6.0; quad(1, Vector3(x, 17 + sin(a) * 5.0, z - cos(a) * 5.5), Vector3(x, 17 + sin(b) * 5.0, z - cos(b) * 5.5), Vector3(x, 24, z - cos(b) * 5.5), Vector3(x, 24, z - cos(a) * 5.5), c)
		rod(1, Vector3(x, 0, 34 + 5 * 11.0 - 5.5), Vector3(x, 17, 34 + 5 * 11.0 - 5.5), 0.9, c, 6)
const STREETS := { ## three streets deep: what stands in the first, the second and behind
	"houses": [["592cc5", "65523e", "21818e", "592cc5", "8bf9f7", "9a6bbc"], ["65523e", "e6e105", "592cc5", "21818e"], ["9e8917", "4407c6", "e6e105", "4407c6"]],
	"flats": [["cde0ef", "bbed1d", "8bf9f7", "d390f8", "ec891e", "cde0ef", "8fb848"], ["4407c6", "d390f8", "dcf171", "4407c6"], ["1f341f", "4407c6", "6488ad", "4d2c3f"]],
	"city": [["dcf171", "d390f8", "1f341f", "4407c6"], ["4d2c3f", "6488ad", "1f341f", "9e8917"], ["1f341f", "4d2c3f", "f8c0a5", "6488ad"]],
	"trees": [[], ["592cc5", "8fb848", "65523e", "d390f8", "ec891e"], ["4407c6", "9e8917", "e6e105"]]}
func _town(what: String) -> void: ## what shows over the walls and through the open corners: real streets, house by house (city.gd)
	if what == "flats" and absi(hash(st.club.get("name", ""))) % 3 == 0: what = "city"
	var o := _reach(); var rows: Array = STREETS.get(what, STREETS.trees); var made := [City.empty(), City.empty(), City.empty(), City.empty()]; var leaves := []
	for ring in 3:
		var out: float = [20.0, 62.0, 118.0][ring]; var far := Vector2(half.x + o.x + out, half.y + o.x + out); var pick: Array = rows[ring]; if pick.is_empty(): continue
		for i in 4:
			var n: Vector2 = [Vector2(0, -1), Vector2(1, 0), Vector2(0, 1), Vector2(-1, 0)][i]; var along := Vector2(-n.y, n.x); var l: float = far.x if i % 2 == 0 else far.y; var d: float = far.y if i % 2 == 0 else far.x; var u := -l; var k := _r.randi() % pick.size()
			while u < l:
				var name_: String = pick[k % pick.size()]; k += 1 + _r.randi() % 2; var z: Vector3 = City.size(name_); u += z.x * 0.5; var p := n * (d + z.z * 0.5) + along * u
				City.put(made[i], name_, Vector3(p.x, 0, p.y) + MID, atan2(-n.x, -n.y), _r.randf_range(0.94, 1.08)); u += z.x * 0.5 + (0.0 if _r.randf() < 0.75 and ring == 0 else _r.randf_range(4.0, 12.0) * (1 + ring))
	var ring_ := Vector2(half.x + o.x + 13.0, half.y + o.x + 13.0); var many := 260 if what == "trees" else 90 # trees along the pavement, or a park
	for i in many:
		var a := TAU * (i + _r.randf() * 0.7) / many; var q := Vector2(cos(a), sin(a)); var k := 1.0 / maxf(absf(q.x) / ring_.x, absf(q.y) / ring_.y); var p := q * k + q * (_r.randf_range(0.0, 42.0) if what == "trees" else 0.0); leaves.append([Vector3(p.x, 0, p.y) + MID, _r.randf_range(9.0, 16.0)])
	var m: ShaderMaterial = st.shader("town", {fronts = load("res://assets/city/fronts.jpg"), night = float(st.night), to_sun = st.sun(), haze = Vector3(.030, .038, .060) if st.night else Vector3(.42, .52, .66)})
	for i in 4: if not made[i][0].is_empty(): _show(i, City.mesh(made[i]), m)
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; var c := QuadMesh.new(); c.size = Vector2(1, 1); c.center_offset = Vector3(0, 0.49, 0); mm.mesh = c; mm.instance_count = leaves.size() * 2
	for i in leaves.size() * 2: var t: Array = leaves[i / 2]; mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, atan2(-(t[0].x), 34.0 - t[0].z) + (i % 2) * 1.5) * Basis.from_scale(Vector3.ONE * t[1]), t[0])); mm.set_instance_custom_data(i, Color(float(_r.randi() % 3), _r.randf_range(0.7, 1.15), float(_r.randf() < 0.5), 0))
	var x := MultiMeshInstance3D.new(); x.multimesh = mm; x.material_override = st.shader("tree", {pic = load("res://assets/city/trees.png"), night = float(st.night)}); x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; st.add_child(x)

## The lit band along the balcony, and flags on the rails behind both goals.
func _bands() -> void:
	var glow: Material = st._surface("ribbon", null); var made := [[], [], [], []]
	for i in 4: made[i] = [PackedVector3Array(), PackedVector2Array()]
	for run: Array in sec:
		for i in run.size() - 1:
			var s: Dictionary = run[i]; var e: Dictionary = run[i + 1]; var x := _tier(s, 1); var y := _tier(e, 1); if minf(x[2], y[2]) < 1.0: continue
			var own: int = s.own if s.t > 0.0 or e.t <= 0.0 else e.own; var p := [_at(s, x[0] - 0.24, x[1] - 0.75), _at(e, y[0] - 0.24, y[1] - 0.75), _at(e, y[0] - 0.24, y[1] + 0.10), _at(s, x[0] - 0.24, x[1] + 0.10)]; var t := [Vector2(s.u, 1), Vector2(e.u, 1), Vector2(e.u, 0), Vector2(s.u, 0)]
			for k: int in [0, 2, 1, 0, 3, 2]: made[own][0].append(p[k]); made[own][1].append(t[k])
	for i in 4:
		if made[i][0].is_empty(): continue
		var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = made[i][0]; a[Mesh.ARRAY_TEX_UV] = made[i][1]; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); _show(i, m, glow)

## The same sum as shaders/sunshade.gdshaderinc, for people and seats.
func lit(w: Vector3) -> float:
	if st.night: return 1.0
	var sun: Vector3 = st.SUN_DIR; var h := _line.w; var p := Vector2(w.x, w.z - 34.0) + Vector2(sun.x, sun.z) / sun.y * maxf(h - w.y, 0.0); var q := p.abs() - half + Vector2(bend, bend); var d := q.max(Vector2.ZERO).length() + minf(maxf(q.x, q.y), 0.0) - bend
	var deep := (_deep.z if p.x < 0 else _deep.w) if q.x > q.y else (_deep.x if p.y < 0 else _deep.y)
	return 0.0 if deep > 1.0 and d > _open.x and d < deep and not (box and minf(q.x, q.y) > 1.0) else 1.0
var _line := Vector4(64, 42.6, 6, 27)
var _deep := Vector4.ZERO
var _open := Vector4(2, 0, 0, 0)
func measure_roof() -> void:
	var h := 0.0; var n := 0; var near := 99.0; for o: Array in over: if not o.is_empty(): h += (o[1] + o[3]) * 0.5; n += 1; near = minf(near, o[0])
	if n > 0:
		var d := [0.0, 0.0, 0.0, 0.0]; for i in 4: if not over[i].is_empty(): d[i] = over[i][2]
		_line = Vector4(half.x, half.y, bend, h / n); _deep = Vector4(d[0], d[2], d[3], d[1]); _open = Vector4(near, float(box), 0, 0)
func _shade() -> void: st.roof_now = [_line, _deep, _open]; st.turned(false)

## People and the seats they leave empty. Everyone is one card; colours by who he follows. The visitors have one end of the right-hand stand.
func _people() -> void:
	var sp := [0.54, 0.66, 0.78, 0.84]; var count := 0.0
	for run: Array in sec: for i in run.size() - 1: for k in 4: count += minf(_tier(run[i], k)[2], _tier(run[i + 1], k)[2]) * (run[i].p + run[i].n * _tier(run[i], k)[0]).distance_to(run[i + 1].p + run[i + 1].n * _tier(run[i + 1], k)[0]) / sp[k]
	var thin := maxf(1.0, count * 0.8 / MOST); var quad_ := QuadMesh.new(); quad_.size = Vector2(1.2, 2.4); quad_.center_offset = Vector3(0, 1.2, 0)
	var poles: Array = []; var fan: ShaderMaterial = st.shader("crowd", {atlas = st.tex("crowd.png"), level = 0.50 if st.night else 0.80}); var paint: ShaderMaterial = st.shader("seat", {sun_dir = st.sun(), level = 0.34 if st.night else 0.55}); st.fans = fan; var chair: Mesh = st.model("seat1")
	for i in chair.get_surface_count(): chair.surface_set_material(i, paint if chair.surface_get_material(i).resource_name == "seat" else st._surface("steeldark", st._flat(0.6)))
	var ta: Vector3 = st._tint; var tb: Vector3 = st._tint2; var ga: Vector3 = st._lin(st.guest.get("a", "#dddddd")); var gb: Vector3 = st._lin(st.guest.get("b", "#222222")); var tiny := Vector3(.004, .004, .004); var gate: float = g.get("gate", 0.92)
	for run: Array in sec:
		var from := 0
		while from < run.size() - 1:
			var to := mini(from + 3, run.size() - 1); var own: int = run[from].own if run[from].t > 0.0 or run[from + 1].t <= 0.0 else run[from + 1].own
			for k in range(from, to): if (run[k].own if run[k].t > 0.0 or run[k + 1].t <= 0.0 else run[k + 1].own) != own: to = k; break
			for tier in 4:
				var f := PackedFloat32Array(); var e := PackedFloat32Array(); var home := Vector3.INF
				for i in range(from, to):
					var s: Dictionary = run[i]; var z: Dictionary = run[i + 1]; var x := _tier(s, tier); var y := _tier(z, tier); var n := int(minf(x[2], y[2]))
					for r in n:
						var ds: float = x[0] + (r + 0.62) * DEEP; var dz: float = y[0] + (r + 0.62) * DEEP; var p := _at(s, ds, _up(x, r)); var q := _at(z, dz, _up(y, r)); var m := maxi(1, int(p.distance_to(q) / (sp[tier] * thin)))
						for c in m:
							var w := (c + 0.5) / m; var u := lerpf(s.u, z.u, w); if fmod(u, 8.0) < 1.25: continue
							if tier == 0 and r >= 8 and r <= 13 and x[2] > 15.0 and fmod(u, 16.0) < 4.4: continue
							var at := p.lerp(q, w); if home == Vector3.INF: home = at
							var nn: Vector2 = s.n.lerp(z.n, w); var sun := lit(at); var deep := clampf(ds / 36.0, 0.0, 1.0); var l: Vector3
							if st.night: var v := lerpf(0.74, 0.40, deep); l = Vector3(v, v * 0.98, v * 0.92)
							elif sun > 0.5: l = Vector3(1.64, 1.72, 1.80) * (1.0 if deep < 0.9 else 0.92)
							else: var v := lerpf(0.34, 0.17, deep) if not over[s.a].is_empty() else 0.36; l = Vector3(v * 0.86, v, v * 1.32)
							var away: bool = own == 1 and s.t <= 0.0 and at.z > 34.0 + half.y * 0.30 and tier == 0; var fence: bool = own == 1 and s.t <= 0.0 and tier == 0 and absf(at.z - 34.0 - half.y * 0.30) < 2.6
							if fence or _r.randf() > gate:
								if r < 26 or fence: var a := _seat(u, floorf(r / 8.0) * 8.0, tier, own, s.p); e.append_array([-nn.y, 0, -nn.x, at.x - home.x, 0, 1, 0, at.y - home.y, nn.x, 0, -nn.y, at.z - home.z, a.r, a.g, a.b, 1, l.x, l.y, l.z, 0])
								continue
							if r > 2 and (away and _r.randf() < 0.022 or own == 3 and tier == 0 and absf(at.z - 34.0) < 24.0 and _r.randf() < 0.008): poles.append([at, away, own])
							var o := _r.randf(); var one := ga if away else ta; var two := gb if away else tb; var t: Vector3
							if o < (0.52 if away else 0.36): t = one * _r.randf_range(.45, .95) + tiny
							elif o < (0.66 if away else 0.46): t = two * _r.randf_range(.4, .8) + tiny
							elif o < 0.72: t = Vector3(.022, .024, .032) * _r.randf_range(.5, 2.4)
							elif o < 0.82: t = Vector3(.40, .39, .36) * _r.randf_range(.5, 1.1)
							else: var hue := Color.from_hsv(_r.randf(), _r.randf_range(.2, .55), _r.randf_range(.05, .22)); t = Vector3(hue.r, hue.g, hue.b)
							var tall := _r.randf_range(0.93, 1.08); f.append_array([-nn.y * tall, 0, -nn.x, at.x - home.x - nn.x * 0.22, 0, tall, 0, at.y - home.y, nn.x * tall, 0, -nn.y, at.z - home.z - nn.y * 0.22, t.x, t.y, t.z, _r.randf(), l.x, l.y, l.z, _r.randf() * 0.999])
				for v: Array in [[f, quad_, fan, 0.0], [e, chair, null, 62.0]]:
					var b: PackedFloat32Array = v[0]; if b.is_empty(): continue
					var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true; mm.mesh = v[1]; mm.instance_count = b.size() / 20; mm.buffer = b
					var nd := MultiMeshInstance3D.new(); nd.multimesh = mm; nd.position = home; nd.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; if v[2] != null: nd.material_override = v[2]
					if v[3] > 0.0: nd.visibility_range_end = v[3]
					st.sides[NAMES[own]].add_child(nd)
			from = to
	_flags(poles); _names()

## The club's name in tall letters on the wall in front of the seats, where every picture of the match shows it.
func _names() -> void:
	var word := (st.club.get("name", "") as String).to_upper(); if word.is_empty(): return
	var front := Color(st._tint.x * 0.6 + .004, st._tint.y * 0.6 + .004, st._tint.z * 0.6 + .004).linear_to_srgb(); var ink := Color("#e9e7df") if front.get_luminance() < 0.5 else Color("#16181d"); if st.night: ink = ink.darkened(0.12)
	for run: Array in sec: for i in run.size() - 1:
		var s: Dictionary = run[i]; var e: Dictionary = run[i + 1]; if s.t > 0.0 or e.t > 0.0: continue
		var t := _tier(s, 0); if t[2] < 1.0: continue
		var a := _at(s, -0.27, 0.0); var b := _at(e, -0.27, 0.0); var long_: bool = s.own in [0, 2]; var u := (a.x if long_ else a.z - 34.0); var v := (b.x if long_ else b.z - 34.0)
		for want: float in ([-34.0, 0.0, 34.0] if long_ else [0.0]):
			if (want - u) * (want - v) > 0.0 or want == v: continue
			var k := inverse_lerp(u, v, want); var h: float = t[1] + 0.35; var tall := clampf(h * 0.62, 0.35, 1.0); var n: Vector2 = (s.n as Vector2).lerp(e.n, k).normalized()
			var l := Label3D.new(); l.text = word; l.font = load("res://assets/ui/BarlowCondensed-Bold.ttf"); l.font_size = 128; l.pixel_size = tall / 90.0; l.outline_size = 0; l.modulate = ink; l.double_sided = false; l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			var at := a.lerp(b, k); l.position = Vector3(at.x, h * 0.5, at.z) - Vector3(n.x, 0, n.y) * 0.03; l.rotation.y = atan2(-n.x, -n.y); st.sides[NAMES[s.own]].add_child(l)

## Flags on their sticks: the travelling fans' in their block, and the home end's behind the other goal.
func _flags(poles: Array) -> void:
	var gear := load("res://scripts/gear.gd"); var stick := CylinderMesh.new(); stick.top_radius = 0.018; stick.bottom_radius = 0.022; stick.height = 2.6; stick.radial_segments = 6; stick.rings = 0; var n := {true: 0, false: 0}
	for q: Array in poles:
		if n[q[1]] >= 12: continue
		n[q[1]] += 1; var c: Dictionary = st.guest if q[1] else st.club; var one := Color(c.get("a", "#dddddd") as String).darkened(0.25); var two := Color(c.get("b", "#222222") as String).darkened(0.25); var p := Node3D.new(); p.position = q[0] + Vector3(0, 1.5, 0); p.rotation = Vector3(_r.randf_range(-0.2, 0.2), _r.randf_range(0.9, 2.2), _r.randf_range(-0.25, 0.25)); st.sides[NAMES[q[2]]].add_child(p)
		var x := MeshInstance3D.new(); x.mesh = stick; x.position.y = 0.6; x.material_override = st._surface("steeldark", st._flat(0.6)); p.add_child(x); var f: MeshInstance3D = gear.flag(one, two, _r.randf_range(1.4, 2.1), _r.randf_range(0.9, 1.25), _r.randf() < 0.3); f.position.y = 0.75; f.layers = 1; p.add_child(f); f.set_instance_shader_parameter("at", _r.randf() * 20.0)

func _shine() -> void: ## a star on every lamp, and haze under the banks of them
	var q := QuadMesh.new(); q.size = Vector2(2, 2); var b := QuadMesh.new(); b.size = Vector2(15, 24); b.center_offset = Vector3(0, -12, 0)
	for i in 4:
		var l: Array = _lamps[i]; if l.is_empty(): continue
		for v: Array in [[q, "flare", 1, 0.0], [b, "beam", 2, -0.72]]:
			var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = v[0]; mm.instance_count = l.size() / v[2]
			for k in mm.instance_count: var x: Array = l[k * v[2]]; var n := Vector3(x[1].x, 0, x[1].y).normalized(); mm.set_instance_transform(k, Transform3D(Basis(Vector3.UP.cross(-n), Vector3.UP, -n) * Basis(Vector3.RIGHT, v[3]), x[0])); mm.set_instance_custom_data(k, Color(fmod(k * 0.618, 1.0), 0, 0))
			var n_ := MultiMeshInstance3D.new(); n_.multimesh = mm; n_.material_override = st.shader(v[1], {}); n_.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n_.extra_cull_margin = 20.0; st.sides[NAMES[i]].add_child(n_)

## Where a big screen goes: hung under the roof in the corner, or on posts where the corner is open. e is -1 or 1; always on the main stand's side.
func screen_at(e: float) -> Transform3D:
	var i := 0 if e < 0 else 1; var p := _corner(i, 6.5); var yaw := -0.72 * e
	if not box: var o: Array = over[0]; var d: float = tops[0][0]; p = _corner(i, d * 0.55); p.y = (float(o[1]) - 11.5) if not o.is_empty() else float(tops[0][1]) - 1.0; if o.is_empty(): p = _corner(i, d + 1.0) + Vector3(0, tops[0][1] - 1.0, 0)
	return Transform3D(Basis(Vector3.UP, yaw), p)
