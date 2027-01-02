class_name Ball extends Node3D
## A size 5 ball on grass. Nothing carries it: it moves only when a boot has struck it, slides a moment, then rolls and slows down.
static var R := 0.11
static var ROLL := 1.2 ## m/s lost each second on short grass
static var GRASS := 0.04 ## and this times the square of its speed: PES 2019's ball loses 7 to 10 m/s a second at 10 to 18 m/s (31 balls on its radar), the FIFA ramp test lets it roll 4 to 10 m from 3.7 m/s
const LIFT := 0.011 ## backspin holds it up in the air and topspin pulls it down: at most this times the square of its speed. In the wind tunnel the lift coefficient of a football is about 0.25 (Goff and Carre), times half the air's density, the face of the ball and its weight
## What its spin does to it, upwards: a little spin does much already, more and more of it adds less and less.
static func _lift(v: float, back: float) -> float: return 0.0 if v < 1.0 else LIFT * v * v * (1.0 - exp(-absf(back) / v / 0.12)) * signf(back)
const SLIDE := 4.4 ## while it still skids
var spot := Vector3(0, R, 0)
var vel := Vector3.ZERO
var skid := 0.0 ## how much faster it moves than it turns
var _hop := 0.0 ## upward speed
var sway := 0.0 ## hit without any spin: it swerves one way and the other, radians a second
var sly := 0 ## ticks in which nobody can read yet that it will bend or swerve
var trail := 0.0 ## seconds for which it still draws a line behind it
var curl := 0.0 ## how fast its spin bends its flight, radians a second
var goal = null
var _was := Vector3.ZERO
var _mesh: Node3D

func _ready() -> void:
	_mesh = load("res://assets/ball.glb").instantiate(); add_child(_mesh); _was = spot
	var mt := StandardMaterial3D.new(); _coat = mt; mt.albedo_texture = Pic.of("res://assets/ball_col.jpg"); mt.normal_enabled = true; mt.normal_texture = Pic.of("res://assets/ball_nor.jpg"); mt.roughness = 0.45
	for m: MeshInstance3D in _mesh.find_children("*", "MeshInstance3D", true, false): m.material_override = mt; m.lod_bias = 2.0

func put(p: Vector3) -> void:
	_road_key = []
	out = false; spot = Vector3(p.x, R, p.z); _was = spot; vel = Vector3.ZERO; skid = 0.0; _hop = 0.0; curl = 0.0; position = _was
	shift = Vector3.ZERO
	if _mesh: _mesh.position = Vector3.ZERO

const GRIP := 0.33 ## how hard the court holds on to it
static var HOP := 0.55 ## what is left of its speed when it bounces
## On a hard court: the small, heavy ball of futsal (size 4, 62 to 64 cm round; dropped from 2 m it comes up 50 to 65 cm), which rolls much further. Or back to the big one on grass.
## On the street they play with an ordinary ball: on asphalt and boards it comes up to about a metre from 2 m.
static func court(on: bool, sand := false, street := false) -> void:
	R = 0.1 if on else 0.11; ROLL = 0.62 if on else 1.2; GRASS = 0.018 if on else 0.04; HOP = 0.72 if on and street else 0.55
	if sand: ROLL = 1.7; GRASS = 0.034; HOP = 0.36 # it digs in
func size() -> void: _mesh.scale = Vector3.ONE * R / 0.11
## The harder it comes down, the more of it the ball swallows.
static func _up(down: float) -> float: return down * HOP * clampf(1.05 - 0.014 * down, 0.8, 1.05)
## The air holds a slow ball back more than twice as much as a fast one, for its size: round a fast one the air is whirled up and closes behind it (at about 12 m/s with this ball; Asai and others, 2007).
static func _air(v: float) -> float: return lerpf(0.021, 0.0115, smoothstep(9.0, 15.0, v))
## Off the boards: some of its way along them rubs off, and it begins to turn with it.
func _hears(what: String, hard: float) -> void:
	if _real and heard.size() < 8: heard.append([what, hard])
func _off_boards() -> void: curl *= -0.3; sway = 0.0; skid *= 0.5
static func _loses(v: float) -> float: return minf(ROLL + GRASS * v * v, 13.0)
static func _slow(v: float, s: float) -> float: return maxf(v - maxf(SLIDE if s > 0.0 else 0.0, _loses(v)) * Mover.TICK, 0.0)
## How hard to play it along the grass so that it still has this speed when it has gone so far.
static func weight(far: float, left: float) -> float:
	var v := maxf(left, 0.3); var n := ceili(far / 0.5)
	for i in n: v = sqrt(v * v + 2.0 * _loses(v) * far / n)
	return v * 1.02
## How far it rolls before it lies still.
static func rolls(v: float) -> float: var x := minf(v, 17.0); return log(1.0 + GRASS * x * x / ROLL) / (2.0 * GRASS) + (v * v - x * x) / 26.0

const BOX := Vector2(58.9, 40.9)
var box := BOX ## how far it can go
var boards := false ## a small pitch with boards round it, open where the goals are
var held := false ## in somebody's hands
## How high what stands round the place is: on the far side, before the camera, at the ends. Over it the ball flies out: there is no wall in the sky.
var tops := Vector3(INF, INF, INF)
var gap := false ## at the ends there is nothing over the goals
var out := false ## it has gone over
var hall := Vector2(INF, INF) ## the walls of the house itself, if they play in one
var ground := Callable() ## how high the ground is out there, if it is not flat
var heard := [] ## what it has met since somebody listened: [what, how hard] (Sounds.watch)
var _real := false ## it is moving, not only being reckoned
func tick() -> void:
	if held: return
	var on := _true and not _road_key.is_empty() and _road_key == _now()
	sly = maxi(sly - 1, 0); trail = maxf(trail - Mover.TICK, 0.0); _real = true; _move(); _real = false
	if on and _road_at < _road.size(): _road_at += 1; _road_key = _now() # it has gone one step along the way already worked out
	if goal: goal.meet(self)

var _sways := 0
func _move() -> void:
	var deep := R
	if out:
		if ground.is_valid(): deep = R + ground.call(spot)
		if absf(spot.x) > hall.x - R and spot.x * vel.x > 0.0: vel.x *= -0.5
		if absf(spot.z) > hall.y - R and spot.z * vel.z > 0.0: vel.z *= -0.5
	elif absf(spot.z) > box.y - R or absf(spot.x) > box.x - R:
		var in_goal := boards and absf(spot.z) < Goal.W + 0.12 and spot.y < Goal.H + 0.1
		if absf(spot.z) > box.y - R and spot.z * vel.z > 0.0:
			if spot.y > (tops.x if spot.z < 0.0 else tops.y): out = true
			elif boards: _hears("board", absf(vel.z)); vel.z *= -0.6; vel.x *= 0.88; _off_boards()
			else: vel.z *= -0.35 # the edge of the training ground gives it back
		if absf(spot.x) > box.x - R and spot.x * vel.x > 0.0 and not in_goal:
			if spot.y > tops.z or gap and absf(spot.z) < Goal.W + 0.12: out = true
			elif boards: _hears("board", absf(vel.x)); vel.x *= -0.6; vel.z *= 0.88; _off_boards()
			else: vel.x *= -0.35
	_was = spot; var v := vel.length(); var up := spot.y > deep + 0.03; var n := maxf(v - _air(Vector2(v, _hop).length()) * v * v * Mover.TICK, 0.0) if up else _slow(v, skid)
	if not up: skid = maxf(skid - 3.5 * SLIDE * Mover.TICK, 0.0) if skid >= 0.0 else minf(skid + 3.5 * SLIDE * Mover.TICK, 0.0)
	else: skid -= v - n # in the air nothing slows its spin
	vel = vel * (n / v) if v > 0.001 else Vector3.ZERO
	if curl != 0.0: vel = vel.rotated(Vector3.UP, curl * Mover.TICK); curl *= (0.995 if trail > 0.0 else 0.985) if up else 0.93
	if sway != 0.0: vel = vel.rotated(Vector3.UP, sway * sin(_sways * 0.16) * Mover.TICK); _sways += 1; if not up: sway = 0.0
	spot += Vector3(vel.x, 0, vel.z) * Mover.TICK; _hop -= (9.8 + _air(Vector2(v, _hop).length()) * Vector2(v, _hop).length() * _hop - (_lift(v, skid - v) if up else 0.0)) * Mover.TICK; spot.y += _hop * Mover.TICK
	if spot.y <= deep:
		if deep > R + 0.3 and _was.y > deep - 0.3: vel *= 0.3 # into the people
		elif spot.y < deep - 0.3: vel *= -0.2 # against the wall of a stand
		spot.y = deep
		if _hop < -0.6: # the ground grips it: what slides is slowed and begins to roll, what rolls already keeps its speed, backspin holds it up
			_hears("bounce", -_hop); var w := vel.length(); var rise_ := _up(-_hop); var grip := clampf(0.4 * skid, -GRIP * (rise_ - _hop), GRIP * (rise_ - _hop)); if w > 0.01: vel *= maxf(w - grip, 0.1) / w * 0.97
			skid -= 2.5 * grip; _hop = rise_
		else: _hop = 0.0

## Where it will be in each of the next n ticks if nobody touches it.
func _now() -> Array: return [spot, vel, skid, _hop, curl, _was, out, sway, _sways, sly, trail]
func _as(w: Array) -> void: spot = w[0]; vel = w[1]; skid = w[2]; _hop = w[3]; curl = w[4]; _was = w[5]; out = w[6]; sway = w[7]; _sways = w[8]; sly = w[9]; trail = w[10]
## Many ask in the same moment, and for as long as nobody touches it its way stays the same: it is worked out once, and only what is missing at the end is added. On a phone this was the dearest thing in the game.
func flight(n: int) -> PackedVector3Array:
	var was := _now()
	if _road_key.is_empty() or _road_key != was:
		_road = PackedVector3Array(); _road_at = 0; _road_key = was; _true = (sly <= 0 or curl == 0.0 and sway == 0.0) and (trail <= 0.0 or curl == 0.0)
		if sly > 0: curl = 0.0; sway = 0.0
		_road_end = _now()
	elif _road_at > 240: _road = _road.slice(_road_at); _road_at = 0
	var left := n - (_road.size() - _road_at)
	if left > 0:
		_as(_road_end)
		for i in left: _move(); _road.append(spot)
		_road_end = _now()
	_as(was); return _road.slice(_road_at, _road_at + n)
var _road := PackedVector3Array()
var _road_at := 0 ## how far along it the ball is
var _road_key := [] ## as the ball was when it was asked
var _road_end := [] ## and as it is at the end of it
var _true := false ## nothing hidden in it: this is how it will really go

## How hard to hit it, at this lift, so that it comes down through the height of p just there.
func lob(p: Vector3, lift: float, back := NAN) -> float:
	var far := Vector2(p.x - spot.x, p.z - spot.z).length(); var a := 5.0; var b := 30.0; var was := _now()
	for i in 12:
		var v := (a + b) / 2.0; spot = Vector3(0, was[0].y, -40.0); kick(0.0, v, lift, 0.0, back); var k := 0
		while k < 260 and (_hop > 0.0 or spot.y > p.y): _move(); k += 1
		if spot.z + 40.0 < far: a = v
		else: b = v
	_as(was); return b

## The lift that takes it, hit this hard, through height h so far away; if it cannot get up there, the best it can do.
func rise(speed: float, far: float, h: float, back := NAN) -> float:
	var a := -0.35; var b := 0.75; var was := _now()
	for i in 11:
		var l := (a + b) / 2.0; spot = Vector3(0, was[0].y, -40.0); kick(0.0, speed, l, 0.0, back); var k := 0; var y0 := spot.y
		while spot.z + 40.0 < far and k < 200 and not (_hop < 0.0 and spot.y <= R + 0.13): y0 = spot.y; _move(); k += 1
		if spot.z + 40.0 < far or spot.y < h: a = l
		else: b = l
	_as(was); return a

## A real kick: speed along the ground way, and lift. back: how fast its skin turns backwards, as a part of its speed (under 0: topspin, it dips); if nothing is said, as such a kick usually turns: along the grass it half rolls already, a drive hardly turns, what goes high was cut under.
func kick(way: float, speed: float, lift: float, bend: float, back := NAN) -> void: vel = Vector3(sin(way), 0, cos(way)) * speed * cos(lift); _hop = speed * sin(lift); skid = speed * (lerpf(0.4, 1.0, smoothstep(0.02, 0.1, lift)) + 0.15 * smoothstep(0.15, 0.6, lift) if is_nan(back) else 1.0 + back); curl = bend; sway = 0.0; sly = 0; trail = 0.0; spot.y = maxf(spot.y, R)

## The whole pitch turned half round, for whoever works things out at one end only.
func about() -> void:
	var h := Vector3(-1, 1, -1); var on := not _road_key.is_empty() and _road_key == _now(); spot *= h; vel *= h; _was *= h
	if on: _road_end[0] *= h; _road_end[1] *= h; _road_end[5] *= h; _road = ROUND * _road; _road_key = _now() # what has been worked out is turned with it
const ROUND := Transform3D(Vector3(-1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, -1), Vector3.ZERO)
func end() -> float: return signf(goal.position.x) if goal else 1.0

## A push with the boot gives it speed but no spin: it leaves quicker than the man, slides, bites, and then rolls on slower than he runs, until he is at it again. live: how much of that (1 = a push in a match).
const SPINLESS := 0.8
var live := 0.5
func _slides(v: Vector3) -> float: return (v - vel).length() * 0.5 if live <= 0.5 else v.length() * live * smoothstep(0.0, 0.8, (v - vel).length())
func strike(v: Vector3) -> void: var d := (v - vel).length(); skid = _slides(v); vel = v; curl = 0.0; sway = 0.0; sly = 0; _hop = clampf(d * 0.12, 0.0, 0.55)

## How far it gets in n ticks if struck to v0.
func _reach(v0: float, dir: Vector3, n: int) -> float:
	var v := v0; var s := _slides(dir * v0); var d := 0.0
	for i in n: v = _slow(v, s); s -= 3.5 * SLIDE * Mover.TICK; d += v * Mover.TICK
	return d

## The strike that brings it to a point in exactly n ticks.
func strike_for(p: Vector3, n: int) -> Vector3:
	var d := Vector3(p.x - spot.x, 0, p.z - spot.z); var far := d.length(); if far < 0.01: return Vector3.ZERO
	d /= far; var a := 0.0; var b := 14.0
	for i in 11:
		var m := (a + b) / 2.0
		if _reach(m, d, n) < far: a = m
		else: b = m
	return d * b

var glow := Color(1.0, 0.97, 0.88) ## its colour
var _coat: StandardMaterial3D
func dye(c: Color, shine := 0.0) -> void: _coat.albedo_color = c; _coat.metallic = shine; _coat.roughness = lerpf(0.45, 0.3, shine)
var _line: MeshInstance3D ## the streak behind a special shot
var _past: PackedVector3Array = []
func _streak() -> void:
	if _line == null: _line = MeshInstance3D.new(); _line.mesh = ImmediateMesh.new(); _line.top_level = true; _line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.vertex_color_use_as_albedo = true; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.cull_mode = BaseMaterial3D.CULL_DISABLED; _line.material_override = m; add_child(_line); _line.global_transform = Transform3D.IDENTITY
	_past.append(position); if _past.size() > 16: _past.remove_at(0)
	var q: ImmediateMesh = _line.mesh; q.clear_surfaces(); if _past.size() < 3: return
	for side in [Vector3.UP, Vector3.RIGHT.cross(Vector3.UP)]:
		q.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for i in _past.size(): var u := float(i) / (_past.size() - 1); q.surface_set_color(Color(glow, 0.40 * u * u * minf(trail * 3.0, 1.0))); var w: Vector3 = side * R * 0.85 * u; q.surface_add_vertex(_past[i] + w); q.surface_set_color(Color(glow, 0.40 * u * u * minf(trail * 3.0, 1.0))); q.surface_add_vertex(_past[i] - w)
		q.surface_end()
var shift := Vector3.ZERO ## it is laid down somewhere else for a kick: so far it still has to roll there, for the eye
func show_at(k: float) -> void:
	var p := _was.lerp(spot, k) + shift; var d := p - position; position = p; d.y = 0.0
	if trail > 0.0 and not held: _streak()
	elif _past: _past = []; (_line.mesh as ImmediateMesh).clear_surfaces()
	var fast := vel.length(); var roll := clampf((fast - skid) / fast, -0.6, 1.5) if fast > 0.5 else 1.0; if spot.y > R + 0.12: roll = clampf((fast - skid) / maxf(fast, 0.5), -0.6, 1.0) # it turns as its spin has it, not as if it rolled on the air
	if d.length() > 0.0005 and d.length() < 1.0 and not held: _mesh.basis = Basis(Vector3.UP, clampf(curl * 50.0, -40.0, 40.0) * d.length() / maxf(fast, 1.0)) * Basis(Vector3.UP.cross(d).normalized(), d.length() / R * roll) * _mesh.basis.orthonormalized() * Basis.from_scale(Vector3.ONE * R / 0.11)
