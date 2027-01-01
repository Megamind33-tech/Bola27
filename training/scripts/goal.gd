class_name Goal extends Node3D
## A goal, 7.32 by 2.44 m, or 3 by 2 on the court; its mouth facing -x. Posts knock the ball away; the net gives, takes its speed and lets it drop.
static var W := 3.66 ## half its width
static var H := 2.44
static var DEEP := 2.0 ## at the ground; the roof is half as deep
const POST := 0.06
static func court(on: bool, laws := false) -> void: W = (1.5 if laws else 2.0) if on else 3.66; H = (2.0 if laws else 2.2) if on else 2.44; DEEP = 1.2 if on else 2.0; ROOF = 0.8 if on else 1.0
static var ROOF := 1.0
var net := ShaderMaterial.new()
var web: MeshInstance3D
var hit := 0 ## goals so far
var _push := 0.0
var _speed := 0.0
var _in := {}
var side := 1.0 ## the end it stands at: 1 = x above 0. The other one is worked out as if it stood there too.

var wide := 0.0
func _ready() -> void:
	wide = W
	var white := StandardMaterial3D.new(); white.albedo_color = Color(0.9, 0.9, 0.9); white.roughness = 0.35
	for s in [-1.0, 1.0]: _bar(Vector3(0, H / 2, s * (W + POST)), Vector3(0, H, 0), POST, white); _bar(Vector3(DEEP * 0.5, 0.02, s * (W + POST)), Vector3(DEEP, 0, 0), 0.025, white); _bar(Vector3(ROOF / 2, H, s * (W + POST)), Vector3(ROOF, 0, 0), 0.02, white)
	_bar(Vector3(0, H + POST, 0), Vector3(0, 0, 2 * W + 4 * POST), POST, white); _bar(Vector3(DEEP, 0.02, 0), Vector3(0, 0, 2 * W), 0.025, white)
	net.shader = load("res://net.gdshader"); var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var w := W + POST; var top := H + POST
	_sheet(st, Vector3(ROOF, top, -w), Vector3(ROOF, top, w), Vector3(DEEP, 0, -w), Vector3(DEEP, 0, w), 24, 10) # back
	_sheet(st, Vector3(0, top, -w), Vector3(0, top, w), Vector3(ROOF, top, -w), Vector3(ROOF, top, w), 24, 4) # roof
	for s in [-1.0, 1.0]: _sheet(st, Vector3(0, top, s * w), Vector3(ROOF, top, s * w), Vector3(0, 0, s * w), Vector3(DEEP, 0, s * w), 6, 10)
	var m := MeshInstance3D.new(); web = m; m.mesh = st.commit(); m.material_override = net; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.set_meta("small", true); add_child(m)

func _bar(at: Vector3, long: Vector3, r: float, mt: Material) -> void:
	var m := MeshInstance3D.new(); var c := CylinderMesh.new(); c.top_radius = r; c.bottom_radius = r; c.height = long.length(); c.radial_segments = 16; c.rings = 1; m.mesh = c; m.material_override = mt; m.position = at
	if absf(long.x) > 0.0: m.rotation.z = PI / 2
	elif absf(long.z) > 0.0: m.rotation.x = PI / 2
	add_child(m); if long.y == 0.0: _top.append(m)
## Seen from inside: only the posts stay in the picture.
func open_(on: bool) -> void:
	if web.visible != on: return
	web.visible = not on; for m in _top: m.visible = not on
var _top := []

func _sheet(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, nx: int, ny: int) -> void:
	var at := func(i: int, j: int) -> void:
		var u := float(i) / nx; var v := float(j) / ny; var p := a.lerp(b, u).lerp(c.lerp(d, u), v); st.set_uv(Vector2(u * a.distance_to(b), v * (a.distance_to(c) + b.distance_to(d)) / 2)); st.add_vertex(p)
	for i in nx:
		for j in ny:
			for q in [[0, 0], [1, 0], [0, 1], [1, 0], [1, 1], [0, 1]]: at.call(i + q[0], j + q[1])

func _process(dt: float) -> void:
	if absf(_push) < 0.002 and absf(_speed) < 0.02: return
	_speed += (-90.0 * _push - 9.0 * _speed) * dt; _push += _speed * dt; net.set_shader_parameter("push", _push)

func _poke(p: Vector3, v: float) -> void: net.set_shader_parameter("at", p); _speed = maxf(_speed, minf(v * 0.32, 8.0))

static func _bounce(b: Ball, n: Vector3, gap: float, keep: float) -> void:
	var v := Vector3(b.vel.x, b._hop, b.vel.z); var into := v.dot(n); b.spot += n * gap
	if into < 0.0: v -= n * into * (1.0 + keep); b.vel = Vector3(v.x, 0, v.z); b._hop = v.y; b.curl = 0.0

const BODY := 0.27 ## a man's half width
## A man goes round the net, not through it: posts, sides and back keep him on the side he came from.
func block(was: Vector3, now: Vector3) -> Vector3:
	if side < 0.0: var r := _block(Vector3(-was.x, was.y, -was.z), Vector3(-now.x, now.y, -now.z)); return Vector3(-r.x, r.y, -r.z)
	return _block(was, now)
func _place() -> Vector3: return global_position * Vector3(side, 1, side)
func _block(was: Vector3, now: Vector3) -> Vector3:
	var o := _place(); var p := Vector2(now.x - o.x, now.z - o.z); var q := Vector2(was.x - o.x, was.z - o.z)
	if maxf(p.x, q.x) < -BODY or minf(p.x, q.x) > DEEP + BODY or minf(absf(p.y), absf(q.y)) > W + 1.0: return now
	var w := W + POST; var moved := false
	for again in 2:
		for l in [[Vector2(0, -w), Vector2(DEEP, -w)], [Vector2(0, w), Vector2(DEEP, w)], [Vector2(DEEP, -w), Vector2(DEEP, w)]]:
			var n: Vector2 = (l[1] - l[0]).orthogonal().normalized(); var s := 1.0 if (q - l[0]).dot(n) >= 0.0 else -1.0; var c := Geometry2D.get_closest_point_to_segment(p, l[0], l[1])
			if Geometry2D.segment_intersects_segment(q, p, l[0], l[1]) != null: p = c + n * s * BODY; moved = true
			if p.distance_to(c) < BODY - 0.001: p = p.move_toward(c + ((p - c).normalized() if p.distance_to(c) > 0.001 else n * s) * BODY, 0.06); moved = true
	return Vector3(p.x + o.x, now.y, p.y + o.z) if moved else now

## Called by a ball in every tick after it has moved.
func meet(b: Ball) -> void:
	if side < 0.0: b.about()
	_meet(b); if side < 0.0: b.about()
func _meet(b: Ball) -> void:
	var o := _place(); var p := b.spot - o; var was := b._was - o; var id := b.get_instance_id()
	if maxf(p.x, was.x) < -0.3 or p.x > DEEP + 1.0 and was.x > DEEP + 0.3 or absf(p.z) > W + 1.5: _in.erase(id); return
	var near := clampf(-was.x / maxf(p.x - was.x, 0.001), 0.0, 1.0) if p.x > was.x else 1.0; var c := was.lerp(p, near); var r := Ball.R + POST
	if not _in.has(id):
		for s in [-1.0, 1.0]: # posts
			var d := Vector3(c.x, 0, c.z - s * (W + POST))
			if d.length() < r and c.y < H + POST: b.spot = o + c; _bounce(b, d.normalized() if d.length() > 0.001 else Vector3.LEFT, r - d.length(), 0.6); return
		var e := Vector3(c.x, c.y - H - POST, 0)
		if e.length() < r and absf(c.z) < W + POST: b.spot = o + c; _bounce(b, e.normalized() if e.length() > 0.001 else Vector3.LEFT, r - e.length(), 0.6); return
	if was.x <= 0.0 and p.x > 0.0 and absf(c.z) < W and c.y < H: _in[id] = true; hit += 1
	if _in.has(id):
		var v := Vector3(b.vel.x, b._hop, b.vel.z).length(); var back := lerpf(DEEP, ROOF, clampf(p.y / H, 0.0, 1.0)) - Ball.R * 0.5
		if p.x > back:
			if b.vel.x > 1.0: _poke(Vector3(back, p.y, p.z), v)
			b.spot.x = o.x + back; b.vel = Vector3(-absf(b.vel.x) * 0.07, 0, b.vel.z * 0.25); b._hop *= 0.3; b.curl = 0.0
		if absf(p.z) > W - Ball.R * 0.5: b.spot.z = o.z + signf(p.z) * (W - Ball.R * 0.5); b.vel.z *= -0.1; b.vel.x *= 0.6
		if p.y > H - Ball.R and p.x > 0.1: b.spot.y = H - Ball.R; b._hop = minf(b._hop, 0.0) * 0.3
		if p.x < 0.0: _in.erase(id)
	elif p.x > 0.0 and p.x < DEEP + Ball.R and p.y < H: # it hits the net from outside
		if absf(p.z) < W + POST + Ball.R and was.x > DEEP: _bounce(b, Vector3.RIGHT, 0.0, 0.1); b.spot.x = o.x + DEEP + Ball.R
		elif absf(p.z) < W + POST + Ball.R and absf(was.z) >= W: b.spot.z = o.z + signf(p.z) * (W + POST + Ball.R); b.vel.z *= -0.1; b.vel.x *= 0.7
