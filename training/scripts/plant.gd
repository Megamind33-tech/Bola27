extends SkeletonModifier3D
## A boot that has landed stays where it landed until the recording lifts it. Only the leg is adjusted, by a few centimetres, and never the timing.
var toes := [Vector3.ZERO, Vector3.ZERO] ## where the toes ended up, in the world
var down := [false, false]
var ball = null ## the ball, if there is one: a boot stops against it and never goes in
var any = null ## and any ball near him, whoever has it
var _back := [0.0, 0.0]
var _round := [0.0, 0.0]
var _raw := [Vector3.ZERO, Vector3.ZERO]
var _hold := [Vector3.ZERO, Vector3.ZERO]
var _off := [Vector3.ZERO, Vector3.ZERO]
var _ids: Array = []
var _new := true
var _stood := Vector3.ZERO
var _steps := [false, false] ## this boot has been pulled too far and is on its way to where it belongs
var ahead := Vector3(0, 0, 1) ## his front, in the skeleton's own directions
var kick := -1 ## the foot swinging at the ball, how far its path is moved to meet it, and how soon (seconds; below 0 = just struck)
var kick_off := Vector3.ZERO
var kick_in := 9.0
var quick := false ## the thumb has just asked for another way: the leg shoots out
var strike := false ## a real kick: this boot goes through the ball
var swing := false ## its last swing, when nothing may hold it back
var expect := Vector3.ZERO ## where the plan thinks this toe is now; leaning and blending put the real one a little off
const REACH := 0.2
const CLEAR := 0.065 ## a boot on its way through the air is that high at least: the recorded ones skim the floor as they leave it
# taking a pass with the inside of the foot:
var trap_on := false
var _slow := 0.0 ## 1: he stands to take it, 0: he takes it as he runs
var trap_foot := 1
var trap_at := Vector3.ZERO ## where the middle of that boot has to be
var sole := false ## his sole is on the ball, or just coming down on it
var sole_foot := 1
var sole_in := 0.0 ## seconds until it is there
var over := false ## that foot goes over the ball or round it: it must not be held back, only lifted enough
var follow := Vector3.ZERO ## the way the ball has just been sent; the boot that sent it stays behind it on that line
var follow_for := 0.0
var follow_foot := -1
var _line := [Vector3.ZERO, Vector3.ZERO]
var _high := 0.0
var _top := [0.0, 0.0]
var _lift := [0.0, 0.0]
var _aside := Vector3.ZERO ## to his standing side as he began to brake
var brace := false ## he turns on that foot: it stays where it is, however far he turns
var hard := false ## he throws himself round on a running foot: it bites, and the leg gives more before it lets go
var lead := Vector3.ZERO ## while he brakes for that: how far ahead the other foot has to reach
var _on := 0.0
var alert := 0.0 ## on his toes, feet apart, knees soft: 0..1
var _wide := 0.0
var standing := false
var crouch := 0.0 ## a goalkeeper who expects a shot, 0..1: hips low, feet wide, his chest over his knees, his hands out in front of them
var _deep := 0.0
var game := 0.0 ## 0..1: he is in a match: lower, arms away from his body, his weight going from one foot to the other
var _own := fmod(get_instance_id() * 0.618, 1.0) * TAU ## no two men sway together
var _beat := 0.0
var _trap_in := Vector3.ZERO
var trap := 0.0 ## how far he is into it, 0..1
var soft := 0.0 ## 0..1: he dances round the ball on the front of his feet: no heel first, no sole shown
var sink := 0.0 ## how far his weight pushes his hips down over his feet; the knees give, the boots stay on their paths
func reset() -> void: _new = true
func _process_modification_with_delta(dt: float) -> void:
	var sk := get_skeleton(); if dt <= 0.0: return
	if _ids.is_empty():
		for s in ["L", "R"]: _ids.append(["Thigh", "Calf", "Foot", "Toe0"].map(func(n): return sk.find_bone("Bip01 %s %s" % [s, n])))
	var to_world := sk.global_transform; var to_sk := to_world.affine_inverse()
	if trap_on: _trap_in = to_world.affine_inverse() * trap_at
	else: trap_at = to_world * _trap_in # let go: the foot stays with him
	trap = move_toward(trap, 1.0 if trap_on else 0.0, dt * (3.4 if trap_on else 2.8)); var open := smoothstep(0.0, 1.0, trap); _wide = move_toward(_wide, alert, dt * 2.2); if open > 0.0 or _wide > 0.0: _beat += dt; _balance(sk, to_world, to_sk, open, _wide)
	_deep = move_toward(_deep, crouch, dt * (3.2 if crouch > _deep else 5.5)); if _deep > 0.0: _beat += dt; _ready_low(sk, to_sk, smoothstep(0.0, 1.0, _deep))
	_on = minf(_on + (1.0 - _on) * dt / maxf(sole_in + dt, dt), 1.0) if sole and ball else move_toward(_on, 0.0, dt * 6.0); var press := smoothstep(0.0, 1.0, _on)
	if not brace and _aside != Vector3.ZERO: # he runs off: what that foot stood aside dies away from there
		_off[1 - sole_foot] += _aside * _round[1 - sole_foot]; _hold[1 - sole_foot] += _aside * _round[1 - sole_foot]; _round[1 - sole_foot] = 0.0; _aside = Vector3.ZERO
	var low := sink * (1.0 - maxf(open, press)); if low != 0.0: sk.set_bone_pose_position(0, sk.get_bone_pose_position(0) + to_sk.basis * Vector3(0, -low, 0))
	if trap_on and trap < 0.15: _slow = 1.0 if standing else 0.0
	follow_for -= dt
	var goes := 0.0 if _new else minf(Vector2(to_world.origin.x - _stood.x, to_world.origin.z - _stood.z).length() / dt, 9.0); var lim := minf(goes * 1.0 + 0.3, 5.5); _stood = to_world.origin # how fast he goes: while two movements are mixed his boot drifts along with him, and has to take hold all the same
	for i in 2:
		var id: Array = _ids[i]; var toe := to_world * sk.get_bone_global_pose(id[3]).origin; var far := lead.limit_length(0.36) if i != sole_foot else Vector3.ZERO; far.y += low; toe += far; var v: Vector3 = Vector3.ZERO if _new else (toe - _raw[i]) / dt; _raw[i] = toe
		var flat := Vector2(v.x, v.z).length(); var gone := goes > 0.5; var low_ := minf(toe.y, (to_world * sk.get_bone_global_pose(id[2]).origin).y + low - (0.105 if gone else 0.0)); var lone: bool = gone and not down[1 - i] and not brace and not (i == kick and kick_in < 0.35); var eases := lone and v.y < 0.15
		var on: bool = low_ < (0.055 if down[i] else 0.038 if gone else 0.03) and flat < (9.0 if brace and down[i] else maxf(5.5 if hard else 3.2, lim + 0.5 if lone else 0.0) if down[i] else maxf(4.0 if hard else 2.0, lim if eases else 0.0)) and v.y < (1.5 if down[i] else 0.7)
		if _steps[i]:
			if _off[i].length() < 0.03 or low_ > 0.055 or brace: _steps[i] = false
			else: on = false
		if i == kick and kick_in < 0.2 and kick_in > -0.04: on = false
		if on and not down[i]: _hold[i] = toe + _off[i]
		if on:
			var o: Vector3 = _hold[i] - toe; o.y = 0.0
			if o.length() > (0.42 if brace else 0.30 if hard else REACH): on = false; _steps[i] = not brace
			else: _off[i] = _off[i].lerp(o, 1.0 - exp(-45.0 * dt)) if brace else o
		if not on:
			if i == kick and kick_in < 0.2 and kick_in > -0.04:
				var to_ball: Vector3 = _off[i].lerp(kick_off + (expect - toe).limit_length(0.15 if strike else 0.34), clampf(dt / maxf(kick_in, dt), 0.0, 1.0)); _off[i] = to_ball if strike else _off[i].move_toward(to_ball, (5.0 if quick else 2.5) * dt) # in a dribble the leg reaches, it does not jump
			else: _off[i] *= exp(-(6.0 if follow_for > 0.0 and i == follow_foot and ball else 13.0 if _steps[i] or brace else lerpf(2.0, 13.0, smoothstep(0.03, 0.07, low_))) * dt) # a leg that reached out for the ball comes back behind it, not through it
		else: _off[i].y = 0.0
		_lift[i] = lerpf(_lift[i], clampf((flat - 1.5) / 5.0, 0.0, 1.0) * 0.08 if brace and not on and i != sole_foot else minf(_off[i].length() * 0.45, 0.07) if _steps[i] else 0.0 if on or i == kick and kick_in < 0.2 and kick_in > -0.3 or i == sole_foot and (brace or sole or over or press > 0.0) else clampf(CLEAR - low_, 0.0, ((0.06 if hard else 0.05) - minf(low_, 0.0)) * smoothstep(0.5, 2.0, goes) * (smoothstep(0.2, 0.45, Vector2(toe.x - any.position.x, toe.z - any.position.z).length()) if any else 1.0)) * smoothstep(0.3, 0.8, flat), 1.0 - exp(-(40.0 if _steps[i] else 22.0 if on or i == kick or i == sole_foot else 50 if hard else 35.0) * dt)); toe.y += _lift[i] # a step to brake is lifted, not dragged
		down[i] = on; var o: Vector3 = _off[i]; o.y = maxf(0.006 - toe.y, o.y)
		var f := to_world.basis.orthonormalized() * ahead; var line := follow if follow_for > 0.0 and i == follow_foot else f; if _line[i] == Vector3.ZERO or _back[i] < 0.005: _line[i] = line
		_line[i] = _line[i].lerp(line, 1.0 - exp(-30.0 * dt)); if _line[i].length() > 0.1: _line[i] = _line[i].normalized()
		var hold := _clear(toe + o, _line[i], _back[i] > 0.01) if ball and not brace and not (over and i == sole_foot) and not (strike and i == kick and swing) else 0.0; _back[i] = minf(lerpf(_back[i], hold, 1.0 - exp(-(70.0 if hold > _back[i] else 22.0) * dt)), _back[i] + 5.0 * dt); o -= _line[i] * _back[i]
		toe -= far; o += far; toe.y -= _lift[i]; o.y += _lift[i]
		if press > 0.0 and ball: strike = true
		if i == sole_foot: # his boot clears the top of the ball
			var e: Vector3 = toe + o; var near := Vector2(e.x - ball.position.x, e.z - ball.position.z).length() if ball and over else 9.0; _high = lerpf(_high, maxf(0.265 - e.y, 0.0) * (1.0 - smoothstep(0.12, 0.3, near)), 1.0 - exp(-30.0 * dt)); o.y += _high
		if ball and not (i == sole_foot and (over or sole)) and (i != kick or kick_in > 0.2): # any other boot passing over the ball does not brush through it
			var e: Vector3 = toe + o - ball.position; var flat_off := Vector2(e.x, e.z).length(); _top[i] = lerpf(_top[i], maxf(sqrt(maxf(0.0289 - flat_off * flat_off, 0.0)) - e.y, 0.0) if e.y > 0.05 else 0.0, 1.0 - exp(-60.0 * dt)); o.y += _top[i] * (1.0 - press if i == sole_foot else 1.0)
		var away := 0.0; var out := f.cross(Vector3.UP) * (1.0 if i == 1 else -1.0)
		if brace and i != sole_foot:
			if _aside == Vector3.ZERO: _aside = out
			out = _aside; away = _round[i]
			if ball and not on: var d: Vector3 = toe + o - ball.position; away = maxf(0.2 - d.dot(out), 0.0) * (1.0 - smoothstep(0.2, 0.6, absf(d.dot(out.cross(Vector3.UP))))) # steps past the ball, and stays where it lands
		if ball and strike and i != kick and not brace: # the standing foot steps round the ball, not through it
			var d: Vector3 = toe + o - ball.position; away = maxf(0.21 - d.dot(out), 0.0) * (1.0 - smoothstep(0.14, 0.55, absf(d.dot(f))))
		_round[i] = lerpf(_round[i], away, 1.0 - exp(-28.0 * dt)); o += out * _round[i]
		if _wide > 0.0: # one foot steps out, then the other
			var w := clampf(_wide * 2.0 - (1 - i if trap_foot == 0 else i), 0.0, 1.0); o += out * 0.075 * smoothstep(0.0, 1.0, w); o.y += 0.12 * w * (1.0 - w) if not is_equal_approx(_wide, alert) else 0.0
		if _deep > 0.0: o += out * 0.07 * smoothstep(0.0, 1.0, _deep)
		if open > 0.0 and game > 0.0 and i != trap_foot: # the standing foot goes out wide and a little back: he sits into it
			o += (out * 0.19 - f * 0.05) * open * game * _slow; o.y += 0.16 * open * (1.0 - open) * _slow if trap_on else 0.0
		if i == sole_foot and press > 0.0 and ball: _tread(sk, id, to_world, to_sk, i, press, o); _ankle(sk, id, i, to_world); continue
		if i == trap_foot and open > 0.0: _open(sk, id, to_world, to_sk, i, open, o * (1.0 - open)); _ankle(sk, id, i, to_world); continue # comes out of the stance and goes back into it without a jerk
		toes[i] = toe + o
		if o.length_squared() >= 0.000004: _bend(sk, id, to_sk.basis * o)
		_ankle(sk, id, i, to_world)
		_beside(sk, id, i, to_world, to_sk, dt)
	_new = false

## The whole shoe, heel to toe, goes round the ball: where it would be inside, the leg stands a little aside.
var _push := [Vector3.ZERO, Vector3.ZERO]
func _beside(sk: Skeleton3D, id: Array, i: int, to_world: Transform3D, to_sk: Transform3D, dt: float) -> void:
	var need := Vector3.ZERO
	if any and not (i == kick and kick_in < 0.1 and kick_in > -0.05) and not (i == sole_foot and (sole or _on > 0.0)):
		var a: Vector3 = to_world * sk.get_bone_global_pose(id[2]).origin; var b: Vector3 = to_world * sk.get_bone_global_pose(id[3]).origin; var d := b - a; d.y = 0.0; d = d.normalized(); var h := Vector3(a.x - d.x * 0.02, maxf(a.y - 0.06, 0.03), a.z - d.z * 0.02); var e := b + d * 0.05 + Vector3(0, 0.01, 0)
		var c: Vector3 = any.position; var l := e - h; var p := h + l * clampf((c - h).dot(l) / maxf(l.length_squared(), 0.0001), 0.0, 1.0); var o := p - c; var y := o.y; o.y = 0.0; var far := o.length(); var room := sqrt(maxf(0.0225 - y * y, 0.0)) - far
		if room > 0.0: need = (o / far if far > 0.02 else d.cross(Vector3.UP) * (1.0 if i == 1 else -1.0)) * minf(room, 0.16)
		var q := p - c; var off := q.length(); if soft > 0.5 and off < 0.15 and q.y > 0.02: need = q / off * (0.15 - off) # a foot on its way over the ball goes over it
	_push[i] = _push[i].lerp(need, 1.0 - exp(-(180.0 if need.length() > _push[i].length() else 16.0) * dt))
	if _push[i].length() > 0.002: _bend(sk, id, to_sk.basis * _push[i]); toes[i] += _push[i]

## What an ankle can do: toes up, toes down, the sole turned to a side, toes in or out. From three quarters of it on it gives less and less.
const ANKLE := [0.50, 0.95, 0.46, 0.62]
static func _give(v: float, most: float) -> float: var free := most * 0.72; var more := most - free; return v if absf(v) <= free else signf(v) * (free + more * (1.0 - exp(-(absf(v) - free) / more)))
## The toes stay where they are; what the ankle cannot do the heel, the knee and the shin have to.
func _ankle(sk: Skeleton3D, id: Array, i: int, to_world: Transform3D) -> void:
	var b0 := sk.get_bone_rest(id[2]).basis.orthonormalized(); var s := sk.get_bone_rest(id[2]).origin.normalized(); var x := (b0 * sk.get_bone_rest(id[3]).origin).cross(s).normalized(); var y := s.cross(x)
	if soft > 0.0:
		var a := sk.get_bone_global_pose(id[2]); var t := sk.get_bone_global_pose(id[3]); var d := (to_world.basis * (t.origin - a.origin)).normalized(); var f := to_world.basis.orthonormalized() * ahead; f.y = 0.0; f = f.normalized()
		if absf(d.y) < 0.95: # it points the way he faces, give or take, and hangs while it is in the air
			var e := Vector3(d.x, 0, d.z).normalized(); var off := f.signed_angle_to(e, Vector3.UP); e = f.rotated(Vector3.UP, _give(off, 0.5)); var high := minf(asin(d.y), -0.60 - 0.45 * smoothstep(0.03, 0.14, (to_world * t.origin).y)); var q := Quaternion(d, (e * cos(high) + Vector3.UP * sin(high)).normalized())
			if q.get_angle() > 0.01: var r := Basis((to_world.basis.orthonormalized().inverse() * q.get_axis()).normalized(), q.get_angle() * soft); var to := a.origin + r * (t.origin - a.origin); var shift := t.origin - to; a.basis = r * a.basis; t = Transform3D(r * t.basis, to); sk.set_bone_global_pose(id[2], a); sk.set_bone_global_pose(id[3], t); _bend(sk, id, shift)
	for n in 2:
		var calf := sk.get_bone_global_pose(id[1]); var a := sk.get_bone_global_pose(id[2]); var t := sk.get_bone_global_pose(id[3]); var c := calf.basis.orthonormalized(); var q := Quaternion((c.inverse() * a.basis.orthonormalized() * b0.inverse()).orthonormalized()); if q.w < 0.0: q = -q
		if q.get_angle() < 0.2: return
		var v := q.get_axis() * q.get_angle(); var up := -v.dot(x); var side := v.dot(y); var turn := v.dot(s); var up2 := _give(up, ANKLE[0] if up > 0.0 else ANKLE[1]); var side2 := _give(side, ANKLE[2]); var turn2 := _give(turn, lerpf(ANKLE[3], 0.24, soft)); var shin := (turn - turn2) * (1.0 - soft)
		if absf(shin) > 0.01: var r := Basis(c * s, shin); calf.basis = r * calf.basis; sk.set_bone_global_pose(id[1], calf); sk.set_bone_global_pose(id[2], a); sk.set_bone_global_pose(id[3], t); c = calf.basis.orthonormalized()
		if absf(up - up2) + absf(side - side2) + absf(turn - turn2 - shin) < 0.01: return
		var w := -x * up2 + y * side2 + s * turn2; var want := (c * Basis(w.normalized(), w.length()) * b0).orthonormalized() if w.length() > 0.001 else c * b0; var d := want * a.basis.orthonormalized().inverse(); var to := a.origin + d * (t.origin - a.origin); var shift := t.origin - to
		a.basis = d * a.basis; t = Transform3D(d * t.basis, to); sk.set_bone_global_pose(id[2], a); sk.set_bone_global_pose(id[3], t); _bend(sk, id, shift)
	toes[i] = to_world * sk.get_bone_global_pose(id[3]).origin

## Knees soft and elbows bent while he waits; at the touch his weight goes over the standing leg.
func _balance(sk: Skeleton3D, to_world: Transform3D, to_sk: Transform3D, w: float, wide: float) -> void:
	var a: Vector3 = to_world * sk.get_bone_global_pose(_ids[trap_foot][3]).origin; var b: Vector3 = to_world * sk.get_bone_global_pose(_ids[1 - trap_foot][3]).origin; var d := (b - a) * 0.5; d.y = 0.0; d = d.limit_length(0.09) * w * 0.8; var soft := smoothstep(0.0, 1.0, wide)
	d.y = -lerpf((0.055 + 0.04 * game) * soft, 0.07 + lerpf(0.045, 0.1, _slow) * game, w) + 0.007 * sin(_beat * 7.5) * soft * (1.0 - w); var over_ := sin(_beat * 2.1 + _own + 0.9 * sin(_beat * 0.63 + _own)) * game * soft * (1.0 - w)
	if game > 0.0: var right := to_world.basis.orthonormalized() * ahead.cross((to_sk.basis.orthonormalized() * Vector3.UP).normalized()); right.y = 0.0; d += right * 0.045 * over_
	sk.set_bone_pose_position(0, sk.get_bone_pose_position(0) + to_sk.basis * d)
	var across := ahead.cross((to_sk.basis.orthonormalized() * Vector3.UP).normalized()).normalized()
	for i in 2:
		var arm := sk.find_bone("Bip01 %s UpperArm" % ["L", "R"][i]); var g := sk.get_bone_global_pose(arm); g.basis = Basis(across, 0.22 * maxf(w, soft) + 0.1 * over_ * (1.0 if i == 0 else -1.0)) * Basis(ahead, maxf((0.24 if i == trap_foot else 0.16) * w, (0.13 + 0.07 * game) * soft) * (1.0 if i == 0 else -1.0)) * g.basis; sk.set_bone_global_pose(arm, g)
		var fore := sk.find_bone("Bip01 %s Forearm" % ["L", "R"][i]); g = sk.get_bone_global_pose(fore); g.basis = Basis(across, maxf((0.62 if i == trap_foot else 0.5) * w, (0.42 + 0.25 * game) * soft) + 0.12 * over_) * g.basis; sk.set_bone_global_pose(fore, g) # elbows bend

func _ready_low(sk: Skeleton3D, to_sk: Transform3D, w: float) -> void:
	sk.set_bone_pose_position(0, sk.get_bone_pose_position(0) + to_sk.basis * Vector3(0, -0.12 * w + 0.008 * sin(_beat * 6.5) * w, 0))
	var across := ahead.cross((to_sk.basis.orthonormalized() * Vector3.UP).normalized()).normalized()
	for i in 2:
		var arm := sk.find_bone("Bip01 %s UpperArm" % ["L", "R"][i]); var g := sk.get_bone_global_pose(arm); g.basis = Basis(across, 0.3 * w) * Basis(ahead, 0.2 * w * (1.0 if i == 0 else -1.0)) * g.basis; sk.set_bone_global_pose(arm, g)
		var fore := sk.find_bone("Bip01 %s Forearm" % ["L", "R"][i]); g = sk.get_bone_global_pose(fore); g.basis = Basis(across, 0.45 * w) * g.basis; sk.set_bone_global_pose(fore, g)

## The hip turns the boot outward and brings its inside to the ball.
func _open(sk: Skeleton3D, id: Array, to_world: Transform3D, to_sk: Transform3D, i: int, w: float, from: Vector3) -> void:
	var f := (to_world.basis.orthonormalized() * ahead); f.y = 0.0; f = f.normalized(); var turn := (-1.15 if i == 1 else 1.15) * w; var d := f.rotated(Vector3.UP, turn); var ankle := to_world * sk.get_bone_global_pose(id[2]).origin
	var goal := trap_at - d * 0.075; goal.y = 0.135; var out := f.cross(Vector3.UP) * (1.0 if i == 1 else -1.0)
	_bend(sk, id, to_sk.basis * ((goal - ankle) * w + from), to_sk.basis.orthonormalized() * out * 0.8 * w)
	var up := (to_sk.basis.orthonormalized() * Vector3.UP).normalized(); var r := Basis(up, turn); var a := sk.get_bone_global_pose(id[2]); var t := sk.get_bone_global_pose(id[3]); t = Transform3D(r * t.basis, a.origin + r * (t.origin - a.origin)); a.basis = r * a.basis; sk.set_bone_global_pose(id[2], a); sk.set_bone_global_pose(id[3], t)
	toes[i] = to_world * t.origin; down[i] = false

## The sole on top of the ball: the boot lies flat across it and goes where it goes.
func _tread(sk: Skeleton3D, id: Array, to_world: Transform3D, to_sk: Transform3D, i: int, w: float, from: Vector3) -> void:
	var ankle := to_world * sk.get_bone_global_pose(id[2]).origin; var f := to_world.basis.orthonormalized() * ahead; f.y = 0.0; f = f.normalized().rotated(Vector3.UP, -0.2 if i == 1 else 0.2)
	var goal: Vector3 = ball.position + Vector3(0, 0.215, 0) - f * 0.085; _bend(sk, id, to_sk.basis * ((goal - ankle) * w + from * (1.0 - w)))
	var a := sk.get_bone_global_pose(id[2]); var t := sk.get_bone_global_pose(id[3]); var now := (to_world.basis * (t.origin - a.origin)).normalized(); var flat := (f - Vector3(0, 0.42, 0)).normalized(); var r := Quaternion.IDENTITY.slerp(Quaternion(now, flat), w); var rb := Basis(Quaternion((to_sk.basis.orthonormalized() * r.get_axis()).normalized(), r.get_angle())) if r.get_angle() > 0.001 else Basis.IDENTITY
	t = Transform3D(rb * t.basis, a.origin + rb * (t.origin - a.origin)); a.basis = rb * a.basis; sk.set_bone_global_pose(id[2], a); sk.set_bone_global_pose(id[3], t); toes[i] = to_world * t.origin; down[i] = false; _off[i] = Vector3.ZERO

## How far back this boot must stay so as not to enter the ball.
func _clear(p: Vector3, f: Vector3, held: bool) -> float:
	var b: Vector3 = ball.position; var h := p.y + 0.02 - b.y; if absf(h) > 0.24: return 0.0
	var soon := 1.0 - smoothstep(0.1, 0.24, absf(h)); var need := (0.09 + sqrt(maxf(0.0121 - h * h, 0.0))) * soon # a boot coming down makes room in good time
	var d := Vector3(b.x - p.x, 0, b.z - p.z); var on := d.dot(f); var side := absf(d.cross(f).y)
	return 0.0 if side >= need or on < (-0.2 if held else -0.1) else clampf(sqrt(need * need - side * side) - on, 0.0, 0.3) * (1.0 if held and on > -0.02 else smoothstep(-0.12, 0.0, on))

## A leg comes to full stretch gently, or the knee would snap straight.
func _ease(want: float, full: float, was: float) -> float:
	var free := full * 0.965; var give := full * 0.034
	return maxf(free + give * (1.0 - exp(-(want - free) / give)), minf(want, was)) if want > free else want

func _bend(sk: Skeleton3D, id: Array, shift: Vector3, turned := Vector3.ZERO) -> void:
	var hip := sk.get_bone_global_pose(id[0]); var knee := sk.get_bone_global_pose(id[1]); var ankle := sk.get_bone_global_pose(id[2]); var toe := sk.get_bone_global_pose(id[3])
	var a := hip.origin; var b := knee.origin; var c := ankle.origin; var l1 := a.distance_to(b); var l2 := b.distance_to(c); var t := c + shift; var d := t - a; var len := _ease(d.length(), l1 + l2, a.distance_to(c)); d = d.normalized(); t = a + d * len
	var front: Vector3 = hip.basis.orthonormalized() * (sk.get_bone_global_rest(id[0]).basis.orthonormalized().inverse() * ahead) + turned # a nearly straight knee still knows which way it bends
	var was := (c - a).normalized(); var side := (b - a) - (b - a).dot(was) * was; side += front * (4.0 - minf(side.dot(front), 0.0)); # (the skeleton is in centimetres)
	side -= side.dot(d) * d; if side.length_squared() < 1e-8: return
	side = side.normalized(); var x := (l1 * l1 - l2 * l2 + len * len) / (2.0 * len); var b2 := a + d * x + side * sqrt(maxf(l1 * l1 - x * x, 0.0))
	hip.basis = Basis(Quaternion((b - a).normalized(), (b2 - a).normalized())) * hip.basis; knee.basis = Basis(Quaternion((c - b).normalized(), (t - b2).normalized())) * knee.basis
	knee.origin = b2; toe.origin += t - c; ankle.origin = t
	sk.set_bone_global_pose(id[0], hip); sk.set_bone_global_pose(id[1], knee); sk.set_bone_global_pose(id[2], ankle); sk.set_bone_global_pose(id[3], toe)
