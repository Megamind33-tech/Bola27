class_name Touch extends RefCounted
## Running with the ball. At every touch he runs himself ahead in his mind, picks a step on which a boot will come through in front of him,
## and strikes the ball so that it is there at that moment. A new order from the stick takes effect on his next touch, as it must with a real ball.
const FRONT := 0.19 ## from the ball of his foot to the middle of the ball
var man
var foot := -1 ## the foot that plays it next
var left := -1 ## ticks until then; -1 = no touch planned, he has to go and get it
var spot := Vector3.ZERO ## where the ball will be then
var toe := Vector3.ZERO ## and where his foot would be without reaching
var last := 0
var count := 0 ## touches so far
var lost := 0 ## ticks spent without a planned touch while moving
var why := ""
var was_toe := Vector3.ZERO
var now_toe := Vector3.ZERO
var _look_at := 0
var _go := Vector2.ZERO
var _turn := false
var _was_want := Vector2.ZERO
var _was_sprint := false

func _init(m) -> void: man = m

func look() -> float:
	if man.mind.want.length() < 0.12 and man.pace < 0.5: return 0.35 if man.state == "idle" else 0.0
	return 0.75 if left >= 0 and left < 16 else 0.4

func _front(m: Mover) -> Vector3: return Vector3(sin(m.facing), 0, cos(m.facing))

func _plan(n: int, f: int, at: Vector3, where: Vector3, tag: String) -> void: left = n; foot = f; toe = at; spot = Vector3(where.x, Ball.R, where.z); why = tag

func tick() -> void:
	var m: Mover = man.mind; var b: Ball = man.ball; var news: bool = man.want.distance_to(_was_want) > 0.15 or man.sprint != _was_sprint
	if left < 0: # nothing planned: he does as he is told if the ball is still, or goes after it
		m.want = man.want; m.sprint = man.sprint; _chase()
	elif news and left > 8 and _look_at <= 0: _look_at = 6; _sooner()
	_look_at -= 1; was_toe = m.toe(maxi(foot, 0)); m.tick(); b.tick(); now_toe = m.toe(maxi(foot, 0))
	if left >= 0: left -= 1
	if left == 0: _strike()
	_aim()

func _strike() -> void:
	var b: Ball = man.ball; last = foot; count += 1; left = -1; man.plant.kick_in = 0.0; man.mind.want = man.want; man.mind.sprint = man.sprint; _was_want = man.want; _was_sprint = man.sprint
	var m: Mover = man.mind.copy(); var from := m.facing; var aim := atan2(m.want.x, m.want.y) if m.want.length() > 0.12 else m.facing; var bend := absf(wrapf(aim - m.facing, -PI, PI)); var stop := m.want.length() <= 0.12
	if bend > 1.9 and m.pace < 1.3 and not stop and why != "roll": # he wants to go back the way he came: first he rolls it round to his side
		var a := from + signf(wrapf(aim - from, -PI, PI)) * 1.45; for i in 26: m.tick()
		var p := m.pos + Vector3(sin(a), 0, cos(a)) * 0.5; var f := 0 if m.toe(0).distance_to(p) < m.toe(1).distance_to(p) else 1; b.strike(b.strike_for(p, 26)); _plan(26, f, m.toe(f), p, "roll"); return
	var swing := (now_toe - was_toe) / Mover.TICK # the ball has to leave faster than the boot that struck it, or he would tread on it
	var often := 0.36 if stop or bend > 0.3 else lerpf(0.5, 1.0, clampf((m.pace - 2.0) / 3.4, 0.0, 1.0)); var best := 9.0; var pick := []; var boots := PackedVector3Array()
	for i in 100:
		m.tick(); var s := (i + 1) * Mover.TICK; if i % 3 == 0: boots.append(m.toe(0)); boots.append(m.toe(1))
		if stop and m.state == "idle" and m.pace < 0.3: # the last touch: it rolls out in front of him and stops there
			var p := m.pos + _front(m) * (0.42 + m.pace * 0.15); var d := Vector3(p.x - b.spot.x, 0, p.z - b.spot.z); var v := sqrt(2.0 * Ball.ROLL * d.length()) * 1.08; var e := _through(boots, b.spot, p, int(v / Ball.ROLL * 60.0)) + maxf(v - 1.7, 0.0) * 2.0
			if e < best or pick.is_empty(): pick = [-1, -1, Vector3.ZERO, p, d.normalized() * v]
			break
		if m.tap < 0 or s < 0.2: continue
		var at := m.toe(m.tap); var p := at + _front(m) * FRONT; var go := Vector3(p.x - b.spot.x, 0, p.z - b.spot.z)
		var e := absf(s - often) + _through(boots, b.spot, p, i + 1) + (0.12 if m.tap == 0 else 0.0) + (0.4 if m.state == "cut" else 0.0) + maxf(go.length() / s - 7.5, 0.0) + maxf(minf(swing.dot(go.normalized()), 4.0 if m.pace < 2.5 else 0.0) - go.length() / s - 0.5 * s - 0.4, 0.0) * 1.5 + absf(wrapf(m.facing - aim, -PI, PI)) * 0.25
		if e < best: best = e; pick = [i + 1, m.tap, at, p]
		if s > often + 0.3 and best < 0.4: break
	if pick.is_empty(): return
	if pick[0] < 0: b.strike(pick[4]); return
	b.strike(b.strike_for(pick[3], pick[0])); _plan(pick[0], pick[1], pick[2], pick[3], "stride")

## How badly the ball would run into his own boots on its way. boots: left and right, every third tick.
func _through(boots: PackedVector3Array, a: Vector3, z: Vector3, n: int) -> float:
	var bad := 0.0; var i := 2
	while i * 3 + 2 < n - 5 and i * 2 + 1 < boots.size():
		var p := a.lerp(z, float(i * 3 + 1) / n)
		for k in 2: var d := boots[i * 2 + k] - p; d.y *= 0.8; bad += maxf(0.24 - d.length(), 0.0) * 2.5
		i += 1
	return bad

## The stick has moved: can an earlier step already reach the ball?
func _sooner() -> void:
	var m: Mover = man.mind.copy(); var b: Ball = man.ball; var p := b.spot; var v := b.vel
	for i in left - 1:
		m.tick(); v *= 1.0 - Ball.ROLL * Mover.TICK / maxf(v.length(), 1.0); p += v * Mover.TICK
		if m.tap >= 0 and i >= 7:
			var at := m.toe(m.tap); var need := p - (at + _front(m) * FRONT); need.y = 0.0
			if need.length() < 0.27: _plan(i + 1, m.tap, at, p, "sooner"); return

## No touch planned: find the first moment a boot can get to the ball on the way he wants to go; failing that, turn to it and fetch it.
func _chase() -> void:
	var m: Mover = man.mind; var b: Ball = man.ball; var gap := Vector3(b.spot.x - m.pos.x, 0, b.spot.z - m.pos.z); var pushing: bool = man.want.length() > 0.12
	if not pushing and gap.length() < 0.9: return
	lost += 1; var near := gap.length() < 1.0 and pushing
	var lead := gap + b.vel * 0.4; var side := absf(wrapf(atan2(lead.x, lead.z) - m.facing, -PI, PI)); var fetch := Vector2(lead.x, lead.z).normalized() * (0.35 if side > 0.6 and gap.length() < 1.6 else clampf(gap.length() / 1.5, 0.45, 1.0))
	if _look_at > 0: m.want = _go; return
	_look_at = 3; _turn = not _turn; _go = man.want if near and _turn else fetch; m.want = _go; m.sprint = m.sprint and near
	var c := m.copy(); var p := b.spot; var v := b.vel; var least := 9.0; var got := []
	for i in 60:
		c.tick(); v *= 1.0 - Ball.ROLL * Mover.TICK / maxf(v.length(), 1.0); p += v * Mover.TICK
		if i < 6: continue
		for k in 2:
			var at := c.toe(k); var d := Vector2(p.x - at.x, p.z - at.z).length()
			if d < 0.42 and (at.y > 0.03 or c.pace < 1.0) and (p - at).dot(_front(c)) > (0.12 if c.state != "turn" else -1.0) and absf(d - FRONT) < least: least = absf(d - FRONT); got = [i + 1, k, at, p]
		if c.tap >= 0: # best of all is the end of a step: the boot is slowing there and the ball runs clear of it
			var at := c.toe(c.tap); var w := p - at; w.y = 0.0; if w.length() < 0.4 and w.dot(_front(c)) > 0.12: got = [i + 1, c.tap, at, p]; break
		if not got.is_empty() and i > got[0] + 20: break
	if got.is_empty(): _go = fetch; m.want = fetch
	else: _plan(got[0], got[1], got[2], got[3], "reach")

func _aim() -> void: # moves the swinging boot onto the ball, from the side it has to be struck
	var pl = man.plant; if left < 0: pl.kick_in -= Mover.TICK; return
	if left > 13: pl.kick_in = 9.0; return
	var f := _front(man.mind); var to: Vector3 = Vector3(man.want.x, 0, man.want.y) if man.want.length() > 0.12 else f; var u := (f * 1.2 + to.normalized() * 0.8).normalized()
	pl.kick = foot; pl.kick_in = left * Mover.TICK; pl.kick_off = (spot - u * FRONT - toe).limit_length(0.24); pl.kick_off.y = clampf(0.085 - toe.y, -0.06, 0.08)
