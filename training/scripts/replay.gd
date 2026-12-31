class_name Replay extends RefCounted
## The last seconds of play, kept as the men were really posed, and shown again after a goal from two cameras on the grass. Nothing is worked out a second time.
const KEEP := 5.0
const SHOTS := [[-2.7, 0.9, 0.6], [-0.8, 1.05, 0.4]] ## from, to (seconds round the goal), speed
var game
var now := 0.0
var on := false ## being shown
var _tapes: Array[Tape] = []
var _balls := [] ## [time, place, turn, net]
var _goal := 0.0
var _end: Goal
var _shot := 0
var _at := 0.0
var _aim := Vector3.ZERO
var _spot := Vector3.ZERO

## On every man's skeleton twice: last of all it writes down the finished pose, first of all it gives one back.
class Tape extends SkeletonModifier3D:
	var man: Runner
	var tape ## the one that writes; null = this is it
	var log := [] ## [time, place, facing, lean, places of the first bones, turns]
	var every := 0.03
	var clock: Replay
	var want := 0.0
	var _i := 0
	func _process_modification_with_delta(_d: float) -> void:
		var sk := get_skeleton()
		if tape == null:
			if clock.on or not log.is_empty() and clock.now - log[-1][0] < every: return
			var q: Array[Quaternion] = []; q.resize(sk.get_bone_count()); for i in q.size(): q[i] = sk.get_bone_pose_rotation(i)
			log.append([clock.now, man.position, man.rotation.y, man.body.basis, [sk.get_bone_pose_position(0), sk.get_bone_pose_position(1), sk.get_bone_pose_position(2)], q])
			while log.size() > 2 and log[1][0] < clock.now - KEEP: log.pop_front()
			return
		var l: Array = tape.log; if l.size() < 2: return
		var f := find(); var a: Array = l[_i]; var b: Array = l[_i + 1]; var qa: Array[Quaternion] = a[5]; var qb: Array[Quaternion] = b[5]
		for i in qa.size(): sk.set_bone_pose_rotation(i, qa[i].slerp(qb[i], f) if qa[i].dot(qb[i]) < 0.99999 else qb[i])
		for i in 3: sk.set_bone_pose_position(i, (a[4][i] as Vector3).lerp(b[4][i], f))
	func find() -> float:
		var l: Array = tape.log; _i = clampi(_i, 0, l.size() - 2)
		while _i > 0 and l[_i][0] > want: _i -= 1
		while _i < l.size() - 2 and l[_i + 1][0] <= want: _i += 1
		return clampf((want - l[_i][0]) / maxf(l[_i + 1][0] - l[_i][0], 0.001), 0.0, 1.0)
	func place() -> void:
		var l: Array = tape.log; if l.size() < 2: return
		var f := find(); var a: Array = l[_i]; var b: Array = l[_i + 1]
		man.position = (a[1] as Vector3).lerp(b[1], f) if (a[1] as Vector3).distance_to(b[1]) < 3.0 else b[1]; man.rotation.y = lerp_angle(a[2], b[2], f); man.body.basis = (a[3] as Basis).orthonormalized().slerp((b[3] as Basis).orthonormalized(), f)

var _back: Array[Tape] = []
func _init(g) -> void:
	game = g
	for r: Runner in g.everyone():
		var t := Tape.new(); t.man = r; t.clock = self; r.skel.add_child(t); _tapes.append(t)
		var p := Tape.new(); p.man = r; p.clock = self; p.tape = t; p.active = false; r.skel.add_child(p); r.skel.move_child(p, r.settle.get_index()); _back.append(p)

## Called while the match is going on.
func keep(dt: float) -> void:
	now += dt
	for t in _tapes: t.active = true; t.every = 0.03 if t.man.position.distance_squared_to(game.ball.spot) < 225.0 or t.man == game._scorer else 0.09
	_balls.append([now, game.ball.position, game.ball._mesh.quaternion, game.goals[0]._push if game.ball.spot.x > 0.0 else game.goals[1]._push])
	while _balls.size() > 2 and _balls[1][0] < now - KEEP: _balls.pop_front()
func rest() -> void: for t in _tapes: t.active = false
func wipe() -> void: _balls.clear(); for t in _tapes: t.log.clear()

func ready() -> bool: return _balls.size() > 60 and _balls[0][0] < _goal - 1.0
func mark(end: Goal) -> void: _goal = now; _end = end

func start() -> void:
	on = true; _shot = 0; _begin()
	for r: Runner in game.everyone(): r.taped = true; r.near = -1; for m in [r.settle, r.gaze, r.swing, r.plant, r.grab]: m.active = false
	for p in _back: p.active = true
	rest()
func _begin() -> void:
	_at = maxf(_goal + SHOTS[_shot][0], _balls[0][0] + 0.05); _aim = Vector3.ZERO
	var s := signf(_end.global_position.x); var z := 0.0; for b in _balls: if b[0] <= _at: z = b[1].z
	z = (-signf(z) if absf(z) > 13.0 else signf(z)) if absf(z) > 0.5 else 1.0 # a cross comes toward it
	_spot = Vector3(s * 45.5, 1.5, z * 25.0) if _shot == 0 else Vector3(s * 57.6, 2.3, -z * 5.6) # low beside the box on the ball's side; then behind the net

func stop() -> void:
	on = false
	for r: Runner in game.everyone(): r.taped = false; r.near = -1; r.position = r._shown; for m in [r.settle, r.gaze, r.swing, r.plant, r.grab]: m.active = true
	for p in _back: p.active = false
	_end.net.set_shader_parameter("push", 0.0); wipe()

## One picture of it. False when it is over.
func show(dt: float, cam: Camera3D) -> bool:
	_at += dt * SHOTS[_shot][2]
	if _at > minf(_goal + SHOTS[_shot][1], now):
		_shot += 1; if _shot >= SHOTS.size(): return false
		_begin()
	var i := 0; while i < _balls.size() - 2 and _balls[i + 1][0] <= _at: i += 1
	var a: Array = _balls[i]; var b: Array = _balls[i + 1]; var f := clampf((_at - a[0]) / maxf(b[0] - a[0], 0.001), 0.0, 1.0); var p := (a[1] as Vector3).lerp(b[1], f)
	game.ball.position = p; game.ball._mesh.quaternion = (a[2] as Quaternion).slerp(b[2], f); _end.net.set_shader_parameter("push", lerpf(a[3], b[3], f))
	var to := Vector3(p.x, clampf(p.y * 0.6 + 0.4, 0.8, 2.0), clampf(p.z, -15.0, 15.0)); if _shot == 1: to = to.lerp(Vector3(_end.global_position.x, 1.0, 0), 0.35)
	_aim = to if _aim == Vector3.ZERO else _aim.lerp(to, 1.0 - exp(-7.0 * dt)); cam.position = _spot; cam.look_at(_aim); cam.fov = clampf(rad_to_deg(2.0 * atan(2.9 / _spot.distance_to(_aim))), 11.0, 38.0) if _shot == 0 else 42.0
	for t in _back: t.want = _at; t.place()
	for r: Runner in game.everyone(): r.seen_from(cam); r.skel.advance(dt)
	return true
