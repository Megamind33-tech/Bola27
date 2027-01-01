class_name Fans extends Node3D
## The stands of a big match: rows all round the court, a photographed person on nearly every seat, lit boards along the lines and the flags of both countries over the last row. A side the camera stands behind is left out.
const DEEP := 0.86 ## metres from row to row, and how much higher the next one sits
const RISE := 0.46
const SEAT := 0.57
const AISLE := 9.5
const REAL := 4 ## so many rows from the front are real people (Folk), not pictures of them
const STEP := 0.68 ## how far the front step reaches out before the first row, for their feet
const HOLE := Tunnel.W + 0.2
const MID := 10 ## the piece of the far side between the walls of the tunnel
const LOTS := [14, 12, 9] ## so many seats in a row of a block of real people
const ROUND := 3.0 ## the corners of the first row
var joy := 0.0 ## how glad those on the left are, and those on the right
var woe := 0.0
var _who := ShaderMaterial.new()
var _sides := [] ## [what stands there, which way out, how far]
var _out := 0.0
static func _new() -> SurfaceTool: var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); return st

func _init(hx: float, hz: float, rows: int, light: float, seat: Color, room: Dictionary, toward: Vector3) -> void: # hx, hz: where the boards stand
	Folk._read(); Folk.dye(_skin, room, toward); _skin.set_shader_parameter("stands", 1.0); _skin.set_shader_parameter("dim", 0.72); var lots := LOTS.map(func(n): return _block(n))
	_who.shader = load("res://fans.gdshader"); _who.set_shader_parameter("atlas", Pic.of("res://assets/venue/crowd.png")); _who.set_shader_parameter("light", light)
	var bare := ShaderMaterial.new(); bare.shader = load("res://stand.gdshader"); bare.set_shader_parameter("seat", seat); var wall := StandardMaterial3D.new(); wall.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; wall.vertex_color_use_as_albedo = true
	var lit := Led.board(); var fx := hx + 1.5; var fz := hz + 1.5; var n := 0; _edge = Vector2(fx, fz); _rows = rows
	for k in 4: # far, right, near, left
		var out := Vector2(0, -1).rotated(PI / 2 * k); var box := Node3D.new(); add_child(box); _sides.append([box, out, fz if k % 2 == 0 else fx]); var v := PackedVector3Array(); var uv := PackedVector2Array(); var c := PackedColorArray(); var ix := PackedInt32Array(); var floor_ := _new(); var stone := _new()
		var half_ := (fx if k % 2 == 0 else fz) - ROUND; var t := Vector2(-out.y, out.x); var spans := []; var where_ := [[], [], []]; var front := fz if k % 2 == 0 else fx
		for q in range(-4, 4): # between two aisles; what is left of one at the ends of the long sides
			var from := maxf(q * AISLE + 1.1, -half_); var to := minf((q + 1) * AISLE, half_)
			if k == 0 and q == 0: from = HOLE + 0.15
			elif k == 0 and q == -1: to = -HOLE - 0.15
			var which := 0 if to - from > 8.3 else 1 if to - from > 6.9 else 2 if to - from > 5.3 else -1
			if which < 0: continue
			var mid := (from + to) / 2.0; var wide: float = LOTS[which] * SEAT / 2.0; spans.append([mid - wide, mid + wide]); var on := out * front + t * mid; where_[which].append(Transform3D(Basis(Vector3.UP, atan2(-out.x, -out.y)), Vector3(on.x, 0.55, on.y)))
		_steps(stone, spans, out, front, light, seat)
		for i in LOTS.size():
			if where_[i].is_empty(): continue
			var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = lots[i]; mm.instance_count = where_[i].size()
			for j in where_[i].size(): mm.set_instance_transform(j, where_[i][j])
			var q := MultiMeshInstance3D.new(); q.multimesh = mm; q.material_override = _skin; q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; box.add_child(q)
		for r in rows + 1:
			var road := _road(k, fx, fz, r * DEEP); var high := 1.0 + r * RISE; var shade := lerpf(1.0, 0.72, float(r) / rows); var next := _road(k, fx, fz, (r + 1) * DEEP)
			if r < rows:
				for i in road.size() - 1: # the steps under them: along an aisle a stairway
					if k == 0 and i == MID and r < Tunnel.CUT: continue
					var a: Vector2 = road[i]; var b: Vector2 = road[i + 1]; var p: Vector2 = next[i]; var q: Vector2 = next[i + 1]
					var d0 := 0.80 if r < REAL else 0.45; var d1 := 0.80 if r < REAL - 1 else 0.45
					for e in [[a, high - d0, 0], [p, high + RISE - d1, 1], [b, high - d0, 0], [b, high - d0, 0], [p, high + RISE - d1, 1], [q, high + RISE - d1, 1]]: floor_.set_uv(Vector2(0, r + e[2] * 0.999)); floor_.set_color(Color(light * shade * 0.8, 0, 0)); floor_.add_vertex(Vector3(e[0].x, e[1], e[0].y))
				var s := SEAT * 0.5; var gone := 0.0; n = r * 17 + k * 61
				for i in road.size() - 1:
					if k == 0 and i == MID and r < Tunnel.CUT: s = SEAT * 0.5; continue
					var a: Vector2 = road[i]; var l := a.distance_to(road[i + 1]); var way: Vector2 = (road[i + 1] - a) / l
					while s < l:
						var at := a + way * s; var on := fposmod(at.dot(Vector2(-out.y, out.x)), AISLE); s += SEAT; n += 1
						if r < REAL:
							var x := at.dot(t); var near := absf(at.dot(out) - front - r * DEEP) < 0.01
							if near and k == 0 and absf(x) < AISLE: gone = 0.0; continue
							if near and spans.any(func(q): return x > q[0] - 0.2 and x < q[1] + 0.2):
								gone = 0.0; continue
						if on < 1.1 and not (k == 0 and i == MID):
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
		if room.has("hall"):
			var top := Vector2(rows * DEEP, _out); _upper(k, fx, fz, top, Hall.TIER[room.hall], light, v, uv, c, ix, floor_, out); var hall := Hall.new(room.hall)
			var way_ := func(d: float) -> Array: return _road(k, fx, fz, d)
			hall.side(way_, out, front, top, half_ + 1.0); _put(box, hall.solid(), _stone); if room.hall == "open": _put(box, hall.lamps(), _lamp)
			var strip := _new(); var b := Hall.tier(top); var way: Array = way_.call(b.x - 1.33); var s := k * 31.0
			for i in way.size() - 1:
				var l: float = (way[i] as Vector2).distance_to(way[i + 1]) / 7.0
				for e in [[0, 0], [1, 0], [0, 1], [1, 0], [1, 1], [0, 1]]: var w: Vector2 = way[i + e[0]]; strip.set_uv(Vector2(s + l * e[0], 1.0 - e[1])); strip.add_vertex(Vector3(w.x, b.y - 0.95 + e[1] * 0.95, w.y))
				s += l
			_put(box, strip.commit(), lit)
		var first := _road(k, fx, fz, 0.0)
		for i in first.size() - 1: if k != 0 or i != MID: for e in [[i, 0.0], [i, 0.95], [i + 1, 0.0], [i + 1, 0.0], [i, 0.95], [i + 1, 0.95]]: var w: Vector2 = first[e[0]] - out * STEP * (1.0 if absf(first[e[0]].dot(out) - front) < 0.01 else 0.0); stone.set_color(Color(0.10, 0.11, 0.14) * light * (0.55 + 0.45 * e[1])); stone.add_vertex(Vector3(w.x, e[1], w.y))
		var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_TEX_UV] = uv; a[Mesh.ARRAY_COLOR] = c; a[Mesh.ARRAY_INDEX] = ix; var people := ArrayMesh.new(); people.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); people.custom_aabb = people.get_aabb().grow(1.5)
		wall.cull_mode = BaseMaterial3D.CULL_DISABLED; _put(box, people, _who); _put(box, floor_.commit(), bare); _put(box, stone.commit(), wall)

var _skin := ShaderMaterial.new()
var _t := 0.0
var _edge := Vector2.ZERO
var _rows := 0
## How high a ball comes to rest that falls among them: on the steps, a little above them, for it lands on people.
func ground(at: Vector3) -> float:
	var d := maxf(absf(at.x) - _edge.x, absf(at.z) - _edge.y) + STEP; return 0.0 if d < 0.0 else 0.9 + minf(floorf(d / DEEP), _rows) * RISE
var _stone := Hall.stone()
var _lamp := Hall.light()
## The second tier: pictures of people on steeper steps.
func _upper(k: int, fx: float, fz: float, top: Vector2, rows: int, light: float, v: PackedVector3Array, uv: PackedVector2Array, c: PackedColorArray, ix: PackedInt32Array, floor_: SurfaceTool, out: Vector2) -> void:
	var base := Hall.tier(top)
	for r in rows:
		var back := base.x + r * DEEP; var road := _road(k, fx, fz, back); var next := _road(k, fx, fz, back + DEEP); var high := base.y + 0.45 + r * Hall.RISE; var shade := lerpf(0.86, 0.5, float(r) / rows); var s := SEAT * 0.5; var gone := 0.0; var n := r * 23 + k * 71 + 900
		for i in road.size() - 1:
			var a: Vector2 = road[i]; var b: Vector2 = road[i + 1]; var p: Vector2 = next[i]; var q: Vector2 = next[i + 1]; var l := a.distance_to(b); var way := (b - a) / l
			for e in [[a, high - 0.45, 0], [p, high + Hall.RISE - 0.45, 1], [b, high - 0.45, 0], [b, high - 0.45, 0], [p, high + Hall.RISE - 0.45, 1], [q, high + Hall.RISE - 0.45, 1]]: floor_.set_uv(Vector2(0, r + e[2] * 0.999)); floor_.set_color(Color(light * shade * 0.8, 0, 0)); floor_.add_vertex(Vector3(e[0].x, e[1], e[0].y))
			while s < l:
				var at := a + way * s; var on := fposmod(at.dot(Vector2(-out.y, out.x)), AISLE); s += SEAT; n += 1
				if on < 1.1:
					if gone <= 0.0: gone = 1.0; _stair(floor_, at, out, high, light * shade, Hall.RISE)
					continue
				gone = 0.0; var o := v.size()
				for e in [Vector2(-0.5, 0), Vector2(0.5, 0), Vector2(0.5, 1), Vector2(-0.5, 1)]: v.append(Vector3(at.x, high - 0.45, at.y)); uv.append(e); c.append(Color((n % 256) / 255.0, ((n / 256) * 7 + r * 11 + k * 53) % 256 / 255.0, 0, shade))
				for e in [0, 1, 2, 0, 2, 3]: ix.append(o + e)
			s -= l
func look(at: Vector3) -> void: _skin.set_shader_parameter("ball", at)
## So many seats of every real row, with people on nearly all of them: made once, put there many times. They look along +z.
func _block(seats: int) -> ArrayMesh:
	var d := RandomNumberGenerator.new(); d.seed = seats; var who := []; var last := [-1, -1, -1, -1, -1, -1, -1]
	for r in REAL: for i in seats:
		if d.randf() < 0.04: continue
		var k := d.randi() % 24; while k in last or k in who.slice(maxi(who.size() - seats - 2, 0), maxi(who.size() - seats + 2, 0)).map(func(w): return w[2]): k = d.randi() % 24
		last.pop_front(); last.append(k); who.append([Vector3((i - (seats - 1) / 2.0) * SEAT + d.randf_range(-0.05, 0.05), r * RISE, -r * DEEP), d.randf_range(-0.12, 0.12), k, 0.5 if d.randf() < 0.52 else 0.0, Folk.SITS])
	var m := Folk._crowd(who, true); m.custom_aabb = AABB(Vector3(-seats * SEAT / 2.0 - 0.5, -0.1, -REAL * DEEP), Vector3(seats * SEAT + 1.0, REAL * RISE + 2.3, REAL * DEEP + 1.0)); return m
## Under them real steps, and on every step a row of seats.
func _steps(st: SurfaceTool, spans: Array, out: Vector2, front: float, light: float, seat: Color) -> void:
	var t := Vector2(-out.y, out.x); var wall := Color(0.13, 0.13, 0.135) * light; var flat_ := Color(0.22, 0.22, 0.22) * light; var dye := seat * light
	var lay := func(a: float, b: float, d0: float, y0: float, d1: float, y1: float, c: Color) -> void: # from a to b along the row, from so far out and high to there
		for e in [[a, d0, y0], [a, d1, y1], [b, d0, y0], [b, d0, y0], [a, d1, y1], [b, d1, y1]]: var w: Vector2 = t * e[0] + out * (front + e[1]); st.set_color(c); st.add_vertex(Vector3(w.x, e[2], w.y))
	for q in spans:
		for r in REAL:
			var z := r * DEEP; var y := 0.55 + r * RISE; lay.call(q[0], q[1], z - STEP, y, z + DEEP - STEP, y, flat_); lay.call(q[0], q[1], z + DEEP - STEP, y, z + DEEP - STEP, y + RISE, wall); var n := roundi((q[1] - q[0]) / SEAT)
			for i in n:
				var a: float = q[0] + i * SEAT + 0.04; var b: float = a + SEAT - 0.08; lay.call(a, b, z - 0.20, y + 0.40, z + 0.20, y + 0.38, dye); lay.call(a, b, z - 0.20, y + 0.32, z - 0.20, y + 0.40, dye * 0.7); lay.call(a, b, z + 0.20, y + 0.38, z + 0.27, y + 0.76, dye * 0.85)

## The way one row goes along one side, with half of the corner at each end.
func _road(k: int, fx: float, fz: float, back: float) -> Array:
	var out := Vector2(0, -1).rotated(PI / 2 * k); var t := Vector2(-out.y, out.x); var far := (fz if k % 2 == 0 else fx) + back; var l := (fx if k % 2 == 0 else fz) - ROUND; var r := ROUND + back; var o := []
	for i in 7: o.append(out * (far - r) - t * l + out.rotated(-PI / 4 * (1.0 - i / 6.0)) * r)
	for i in range(1, 8): # on the far side the tunnel has its own piece
		if k == 0 and i == 4: for x in [-HOLE, HOLE]: o.append(out * far + t * x)
		else: o.append(out * far + t * lerpf(-l, l, i / 8.0))
	for i in 7: o.append(out * (far - r) + t * l + out.rotated(PI / 4 * i / 6.0) * r)
	return o
func _stair(st: SurfaceTool, at: Vector2, out: Vector2, high: float, light: float, rise := RISE) -> void:
	var t := Vector2(-out.y, out.x); for e in [[0.0, 0], [0.0, 1], [1.1, 0], [1.1, 0], [0.0, 1], [1.1, 1]]: var p: Vector2 = at + t * e[0] + out * DEEP * e[1]; st.set_uv(Vector2(0, e[1] * 0.999)); st.set_color(Color(light, 1, 0)); st.add_vertex(Vector3(p.x, high - 0.42 + rise * e[1], p.y))
func _put(on: Node3D, m: Mesh, mt: Material) -> MeshInstance3D: var q := MeshInstance3D.new(); q.mesh = m; q.material_override = mt; q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; on.add_child(q); return q

var _cloth: Node3D
## Whose people they are: two shirts, and the flags of two countries ("" = none).
func dress(a: Color, b: Color, fa: String, fb: String) -> void:
	for m in [_skin, _who]: m.set_shader_parameter("tan", Vector3(Nations.tan(fa), Nations.tan(fb), 0.35))
	_skin.set_shader_parameter("team", a); _skin.set_shader_parameter("other", b); _who.set_shader_parameter("team", a); _who.set_shader_parameter("other", b); if _cloth: _cloth.queue_free()
	_cloth = Node3D.new(); add_child(_cloth)
	for s in _sides:
		var out: Vector2 = s[1]; var t := Vector2(-out.y, out.x); var far: float = s[2] + (_out - 1.0) / RISE * DEEP - 0.12; var many := 7 if absf(out.y) > 0.5 else 3
		for i in many:
			var at := out * far + t * (i - (many - 1) / 2.0) * 7.6; var f := fa if (at.x < 0.0 if absf(at.x) > 0.1 else i % 2 == 0) else fb; if f == "": continue
			var q := QuadMesh.new(); q.size = Vector2(3.3, 2.2); var mt := StandardMaterial3D.new(); mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mt.albedo_texture = Ui.flag(f); mt.albedo_color = Color(0.82, 0.82, 0.84); mt.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS; var m := _put(_cloth, q, mt); m.position = Vector3(at.x, _out + 1.15, at.y); m.rotation.y = atan2(-out.x, -out.y)
var _mood := [[0.0, 0.0, 9.0], [0.0, 0.0, 9.0]]
func _process(dt: float) -> void:
	_t += dt; var stir := Folk.stir(_mood, dt, joy, woe); _skin.set_shader_parameter("stir", stir); _who.set_shader_parameter("stir", stir); _skin.set_shader_parameter("clock", _t); _skin.set_shader_parameter("joy", minf(joy, 1.0)); _skin.set_shader_parameter("woe", minf(woe, 1.0)); joy = maxf(joy - dt * 0.13, 0.0); woe = maxf(woe - dt * 0.13, 0.0); _who.set_shader_parameter("joy", minf(joy, 1.0)); _who.set_shader_parameter("woe", minf(woe, 1.0)); var cam := get_viewport().get_camera_3d()
	if cam: for s in _sides: (s[0] as Node3D).visible = Vector2(cam.global_position.x, cam.global_position.z).dot(s[1]) < s[2] - 0.5
