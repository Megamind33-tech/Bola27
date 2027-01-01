class_name Replay extends RefCounted
## A goal shown again. The bones of the eight men are written down as they were seen, two men in each picture, so that it costs next to nothing; then the last seconds are played back slowly from beside the goal.
const LONG := 4.7 ## seconds kept
const SPEED := 0.6
var main
var on := false
var tape := {} ## man -> [[when, where he stands, his bones]...]
var balls := [] ## [when, where the ball is]
var now := 0.0
var _turn := 0
var _at := 0.0
var _end := 0.0
var _goal := 0.0
var _gone := 0.0 ## since the goal, in what was kept
var _was := {}
var _cam := Vector3.ZERO
var _aim := Vector3.ZERO

func _init(m) -> void: main = m
func wipe() -> void: tape = {}; balls = []
## After each picture of play.
func keep(dt: float) -> void:
	var f: Fives = main.fives; if f.phase == "goal" and f._t > 0.8: return # the celebration is not shown again
	_gone = f._t if f.phase == "goal" else 0.0; now += dt; balls.append([now, f.ball._mesh.global_transform]); while balls[0][0] < now - LONG: balls.pop_front()
	for i in 2:
		_turn = (_turn + 1) % f.men.size(); var r: Runner = f.men[_turn]; if not r.has_meta("tape"): r.set_meta("tape", true); r.skel.skeleton_updated.connect(_read.bind(r))
		r.set_meta("due", now)
func _read(r: Runner) -> void: # his bones as they are drawn
	if on or not r.has_meta("due"): return
	var t: float = r.get_meta("due"); r.remove_meta("due"); var b := []; var s := r.skel; for i in s.get_bone_count(): b.append(s.get_bone_pose(i))
	if not tape.has(r): tape[r] = []
	var q: Array = tape[r]; q.append([t, r.transform, b]); while q[0][0] < now - LONG: q.pop_front()

func begin() -> bool:
	var f: Fives = main.fives; if tape.size() < f.men.size() or balls.size() < 40 or balls[-1][0] - balls[0][0] < 3.0: return false
	on = true; var side: float = f.sides[f._won].dir; _goal = now - _gone; _at = maxf(balls[0][0] + 0.1, _goal - 1.5); for r in tape: _at = maxf(_at, tape[r][0][0])
	_end = minf(_goal + 0.6, now); if _end - _at < 0.7: on = false; return false
	for r: Runner in tape:
		r.taped = true; _was[r] = [r.transform, []]; for c in r.skel.get_children(): if c is SkeletonModifier3D: _was[r][1].append([c, c.active]); c.active = false
	var b: Vector3 = _ball(_goal).origin; _cam = Vector3((Fives.L - 5.2) * side, 1.55, (8.6 if b.z < 0.0 else -8.6)); _aim = _ball(_at).origin; f.mark.visible = false; _was.ball = f.ball._mesh.global_transform; return true
func _ball(t: float) -> Transform3D:
	var i := 0
	while i < balls.size() - 2 and balls[i + 1][0] < t: i += 1
	var a: Array = balls[i]; var b: Array = balls[i + 1]; return (a[1] as Transform3D).interpolate_with(b[1], clampf((t - a[0]) / maxf(b[0] - a[0], 0.001), 0.0, 1.0))
func tick(dt: float) -> void:
	_at += dt * (SPEED if _at > _goal - 0.7 else 0.85); if _end - _at < Tv.LONG * Tv.HID * SPEED and not main.tv.busy(): main.tv.wipe()
	if _at >= _end: stop(); return
	var f: Fives = main.fives; f.ball._mesh.global_transform = _ball(_at); var b: Vector3 = f.ball._mesh.global_position; _aim = _aim.lerp(b + Vector3(0, 0.45, 0), 1.0 - exp(-7.0 * dt)); main.cam.position = _cam; main.cam.look_at(_aim)
	for r: Runner in tape:
		var q: Array = tape[r]; var i := 0
		while i < q.size() - 2 and q[i + 1][0] < _at: i += 1
		if q.size() < 2: continue
		var x: Array = q[i]; var y: Array = q[i + 1]; var k := clampf((_at - x[0]) / maxf(y[0] - x[0], 0.001), 0.0, 1.0); r.transform = (x[1] as Transform3D).interpolate_with(y[1], k); var s := r.skel; var p: Array = x[2]; var n: Array = y[2]
		for j in p.size(): s.set_bone_pose(j, (p[j] as Transform3D).interpolate_with(n[j], k))
		r.seen_from(main.cam)
func stop() -> void:
	if not on: return
	on = false
	for r in _was:
		if r is Runner: r.taped = false; r.transform = _was[r][0]; for c in _was[r][1]: c[0].active = c[1]
	main.fives.ball._mesh.transform = Transform3D(_was.ball.basis, Vector3.ZERO) # it is drawn where it is, wherever that is by now
	_was = {}; wipe()
