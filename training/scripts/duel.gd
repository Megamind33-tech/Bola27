class_name Duel extends RefCounted
## One against one: the team mate runs with the ball, the other man goes to ground for it.
var main
var won := 0
var tries := 0
var missed := 0.0 ## how near the last slide came
var told := ""
var _goes := 1.0 ## which way the runner runs, along the pitch
var _lane := 0.0
var _look := 0
var _behind := false
var _dodge := 0.0 ## the angle at which the runner goes past him
var _seen := false
var _late := 2.8
var _nerve := 0.14 ## how sure he must be of the ball before he goes down
var _met := true
var _over := false ## the runner has already hopped over him, or gone down
var ends := {"hop": 0, "down": 0, "flail": 0}
const REACH := {"slide": [0.2, 0.8, 0.62], "poke": [0.18, 0.62, 0.55], "block": [0.24, 0.72, 0.62], "hook": [0.12, 0.42, 0.38]} ## when each tackle can play the ball: from, till, and till when it is planned for
var kinds := {} ## how often each was used, and how often it won the ball
var _plan := "stand" ## what the man who defends by himself means to do this time
var beside := 0.0 ## seconds they have been shoulder to shoulder
var _rest := 0.0

func _init(m) -> void: main = m
static func _flat(v: Vector3) -> Vector2: return Vector2(v.x, v.z)
static func ready(r: Runner) -> bool: return r.state in ["idle", "rest", "move", "turn", "run_stop", "run_start"]

## Tries both feet: which way must he slide so that his boot comes to the ball? Returns [how far it misses by, foot, way, does he reach the ball before the man].
static func plan(me: Runner, spot: Vector3, vel: Vector3, him := Vector3.INF, with := "slide") -> Array:
	var best := [99.0, 1, 0.0, true]
	for foot in 2:
		var d := spot + vel * 0.4 - me.mind.pos; var way := atan2(d.x, d.z)
		for go in 3:
			var c := me.mind.copy(); c.tackle(foot, way, with); var least := 99.0; var at := Vector3.ZERO; var there := Vector3.ZERO; var clean := true; var hit := false
			for i in 40:
				c.tick(); if c.t < REACH[with][0] or c.t > REACH[with][2]: continue
				var toe := c.toe(foot); var b := spot + vel * ((i + 1) * Mover.TICK); var gap := _flat(toe).distance_to(_flat(b)); hit = hit or him != Vector3.INF and _near(_flat(him + vel * ((i + 1) * Mover.TICK)), _flat(c.pos), _flat(toe)) < 0.3
				if gap < least: clean = not hit
				if gap < least: least = gap; at = toe; there = b
			if least < best[0] and absf(wrapf(way - me.mind.facing, -PI, PI)) < 1.0: best = [least, foot, way, clean]
			var a := _flat(at - me.mind.pos); var z := _flat(there - me.mind.pos); way = wrapf(way + wrapf(atan2(z.x, z.y) - atan2(a.x, a.y), -PI, PI), -PI, PI)
	return best

static func _near(p: Vector2, a: Vector2, b: Vector2) -> float: return p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b))

## He goes down for it now, as well as it can be done from here.
func slide() -> void: go("slide")
## A standing tackle: of the three the one that comes nearest the ball.
func stand() -> void: go("stand")
func go(with: String, sure := []) -> void:
	var me: Runner = main.man; if not ready(me) or me.pace < 2.0 and with == "slide" or me.ball: return
	var b: Ball = main.ball; var p := sure
	if sure.is_empty(): for k: String in (["poke", "block", "hook"] if with == "stand" else ["slide"]): var q := plan(me, b.spot, _speed(b), Vector3.INF, k); if p.is_empty() or q[0] < p[0] - 0.03: p = q; with = k
	if p[0] > 1.5: var w: Vector2 = me.want; p[1] = 1; p[2] = atan2(w.x, w.y) if w.length() > 0.12 else me.facing
	me.mind.tackle(p[1], me.facing + clampf(wrapf(p[2] - me.facing, -PI, PI), -0.9, 0.9), with); tries += 1; if not kinds.has(with): kinds[with] = [0, 0]
	kinds[with][0] += 1; _met = false; missed = 99.0; told = ""

## His leg goes where the ball goes, a boot's length at most: he does not kick at the place where it was.
func _stretch(me: Runner) -> void:
	var m: Mover = me.mind; var r: Array = REACH[me.state]; if m.t < r[0] - 0.1 or m.t > r[1]: return
	var b: Ball = main.ball; var d := b.spot - m.toe(1 if m.act.ends_with("_m") == (me.state == "hook") else 0); d.y = 0.0; var l := d.length();
	if l > 0.12 and l < 0.75: m.pos += d / l * minf(l - 0.1, 1.1 * Mover.TICK)

func _speed(b: Ball) -> Vector3: # a ball at a man's feet goes as fast as he does
	var r: Runner = main.mate; return r.mind.velocity() if r.ball == b and r.touch.mine() else b.vel

## Does the sliding boot meet the ball?
func meet() -> void:
	var me: Runner = main.man; if not REACH.has(me.state): _over = false; _shoulder(); return
	if me.state == "slide": _legs(me, main.mate)
	if _met: return
	_stretch(me)
	var m: Mover = me.mind; if m.t < REACH[me.state][0] or m.t > REACH[me.state][1]: return
	var b: Ball = main.ball; var foot := 1 if m.act.ends_with("_m") == (me.state == "hook") else 0; var toe := m.toe(foot); var d := b.spot - toe; var up := d.y; d.y = 0.0; missed = minf(missed, d.length())
	var drawn: Vector3 = me.plant.toes[foot]; if drawn.distance_to(me.position) < 1.6: # the boot as it is seen counts as well: what the eye sees reach the ball has reached it
		var e := b.spot - drawn; e.y = 0.0; if e.length() < 0.19 and drawn.y < 0.35 and e.length() < d.length(): d = e; up = 0.0
	if d.length() > 0.23 or up > 0.35: return
	_met = true; var ahead := Vector3(sin(m.facing), 0, cos(m.facing)); var hard := maxf(m.glide.length() + 2.5, 3.0); var out := (ahead + d.normalized() * 0.5).normalized()
	var r: Runner = main.mate; if r.ball == b: r.touch.reset(); r.ball = null
	won += 1; kinds[me.state][1] += 1; told = "WON IT"; main._free = 0.0; _rest = 2.2
	if me.state == "slide": b.strike(out * minf(hard + 2.0, 9.0) + _speed(b) * 0.15); return
	m.early = true; r.stumble(0.55); if r.job: r.job.beat = 0.6 # the other one is wrong-footed
	var aside := Vector3(cos(m.facing), 0, -sin(m.facing)) * (1.0 if _flat(r.position - me.position).dot(Vector2(cos(m.facing), -sin(m.facing))) < 0.0 else -1.0) # played past the man, on the side he is not
	b.strike((ahead * 0.9 + aside * (0.7 if me.state != "hook" else 1.2)).normalized() * (3.0 if me.state == "poke" else 2.6)); if ready(r) and r.pace > 2.0 and me.position.distance_to(r.position) < 1.3: _end(r, "flail"); r.mind.glide -= aside * 1.3 # his legs run into nothing: he stumbles past

## The other man meets a man lying across his way: he hops over him if he sees it in time; if not, his legs are taken.
func _legs(me: Runner, r: Runner) -> void:
	if _over or me.mind.t < 0.22 or me.mind.t > 1.2 or not (ready(r) or r.state == "cut") or r.pace < 0.4: return
	var a := _flat(me.position) - Vector2(sin(me.facing), cos(me.facing)) * 0.35; var b := _flat(me.mind.toe(1 if me.mind.act == "slide" else 0)); var p := _flat(r.position); var v := _flat(r.mind.velocity()); var slip := _flat(me.mind.glide)
	var soon := -1.0
	for i in range(0, 14):
		var t := i * 0.04; var q := p + v * t; var s := slip * t * 0.7; if q.distance_to(Geometry2D.get_closest_point_to_segment(q, a + s, b + s)) < 0.24: soon = t; break
	if soon < 0.0: return
	if soon > 0.2 and soon < 0.36 and randf() < 0.12: _over = true; _end(r, "hop", clampf(0.34 - soon, 0.0, 0.2)); return
	if soon > 0.08: return
	_over = true
	if not _met: told = "FOUL"; _met = true; _end(r, "down") # man before ball
	else: _end(r, "down" if randf() > 0.55 else ("flail" if randf() < 0.5 else "flailb"))

## Side by side after the same ball: they lean into each other, and the stronger one, or the one who times it, moves the other off his line.
func _shoulder() -> void:
	var me: Runner = main.man; var r: Runner = main.mate; me.push = 0.0; r.push = 0.0
	if me.state != "move" or r.state != "move" or minf(me.pace, r.pace) < 2.4 or absf(wrapf(me.facing - r.facing, -PI, PI)) > 0.6: beside = 0.0; return
	var d := _flat(r.position - me.position); var ahead := Vector2(sin(me.facing), cos(me.facing)); var left := Vector2(cos(me.facing), -sin(me.facing)); var side := d.dot(left); var along := d.dot(ahead)
	if absf(along) > 0.5 or absf(side) > 0.95: beside = 0.0; return
	var near := smoothstep(0.95, 0.6, absf(side)); me.push = 0.1 * near * signf(side); r.push = -0.1 * near * signf(side)
	if absf(side) > 0.68: return
	beside += Mover.TICK; if beside < 0.45 or main.ball != r.ball and main.ball != me.ball: return
	beside = -0.9; var mine := me.able.of("strength") + randf_range(-0.3, 0.3) + 0.04 * (me.pace - r.pace) - 0.25 * along; var his := r.able.of("strength") + randf_range(-0.3, 0.3)
	var loser: Runner = r if mine > his else me; var to := signf(side) * (1.0 if loser == r else -1.0) # to his left, or his right
	if not kinds.has("shoulder"): kinds["shoulder"] = [0, 0]
	kinds["shoulder"][0] += 1; loser.push = 0.0
	if loser == r and r.ball: # the ball runs on without him
		var b: Ball = r.ball; r.touch.reset(); r.ball = null; main._free = 0.0; _rest = 2.2; won += 1; tries += 1; kinds["shoulder"][1] += 1
		if _flat(b.spot - r.position).length() < 0.8: b.strike(Vector3(ahead.x, 0, ahead.y) * (r.pace + 0.8)) # a ball further off runs on by itself
		told = "SHOULDER"
	var c := "flailb" if absf(mine - his) > 0.3 else "flail"; loser.mind.upset(c + ("_m" if to > 0.0 else "")); loser.mind.glide += Vector3(left.x, 0, left.y) * to * 1.1 # knocked off his line, he saves himself
	_next()

func _end(r: Runner, clip: String, at := -1.0) -> void:
	if r.ball: r.touch.reset(); r.ball = null; main._free = 0.0; _rest = 2.2
	r.mind.upset(clip, at); ends[clip.trim_suffix("b")] += 1

func tick(dt: float, led: bool) -> void: # led = a thumb leads the man who tackles
	var r: Runner = main.mate; var me: Runner = main.man; _rest = maxf(_rest - dt, 0.0); r.mind.still = 0.0; r.want = Vector2.ZERO; r.sprint = false
	if r.ball and r.touch.mine():
		var p := r.position; if absf(p.x) > 36.0 and p.x * _goes > 0.0: _goes = -_goes; _lane = randf_range(-8.0, 8.0)
		r.want = Vector2(_goes, clampf((_lane - p.z) * 0.12, -0.5, 0.5)).normalized() * 0.82
		var e := _flat(me.position - p); var run := Vector2(sin(r.facing), cos(r.facing)) # a man in his way: he tries to go past him, late, to one side or the other
		if e.length() > 6.0 or e.dot(run) < 0.0 and e.length() > 1.5: _dodge = 0.0; _seen = false
		elif not _seen and e.length() < _late and e.dot(run) > 0.0:
			_seen = true; _late = randf_range(1.9, 3.6); _dodge = 0.0 if randf() > r.able.of("dribbling") else (1.0 if e.dot(run.orthogonal()) < 0.0 else -1.0) * (1.0 if randf() < 0.75 else -1.0)
			_dodge *= randf_range(0.6, 1.1)
		if _dodge != 0.0: r.want = r.want.rotated(_dodge); r.sprint = e.dot(run) < 0.6
	elif _rest <= 1.2 and not r.ball: # fetches the nearest ball
		var best := 99.0; var b: Ball = null
		for x: Ball in main.balls: if x != me.ball and x.visible and absf(x.spot.x) < 50.0 and r.position.distance_to(x.spot) < best: best = r.position.distance_to(x.spot); b = x
		if b:
			if best < 1.5 and b.vel.length() < 5.0 and not REACH.has(me.state): r.ball = b; main.ball = b; r.touch.reset(); _rest = 0.0
			else: var d := _flat(b.spot + b.vel * 0.4 - r.position); r.want = d.normalized() * clampf(d.length() * 0.35, 0.4, 0.8)
	if led or REACH.has(me.state): return
	# the man who tackles, by himself
	me.want = Vector2.ZERO; me.sprint = false; if me.ball: me.touch.reset(); me.ball = null
	if r.ball == null or not r.touch.mine() or r.pace < 2.0 and _flat(r.position - me.position).length() > 3.0: # gets back between him and the goal first
		var post: Vector3 = main.ball.spot + Vector3(_goes * 12.0, 0, 5.0 if me.position.z > main.ball.spot.z else -5.0); var go := _flat(post - me.position)
		if go.length() > (5.0 if me.pace < 0.5 else 1.5): me.want = go.normalized() * clampf(go.length() * 0.25, 0.4, 0.85)
		else: _turn(me, main.ball.spot)
		return
	var b: Ball = main.ball; var v := _speed(b); var d := _flat(b.spot - me.position); var far := d.length(); var t := clampf(far / 6.5, 0.3, 2.5)
	var on := _flat(v).normalized(); var lead := -d.dot(on); _behind = lead < (8.0 if _behind else -0.8) # left behind, he first runs past him, a little to the side
	var level := _flat(r.position - me.position); if _plan == "shoulder" and lead < 1.0: # catches him up and runs at his shoulder
		var across := on.orthogonal() * (0.58 if (-level).dot(on.orthogonal()) > 0.0 else -0.58); var to := level + across + on * (1.2 if lead < -0.6 else 0.9); me.want = to.normalized() * clampf(0.55 + 0.5 * level.dot(on) + to.length() * 0.12, 0.6, 1.0); me.sprint = level.dot(on) > 0.9; if beside < 0.0: _next()
		return
	if _behind:
		var side := on.orthogonal() * (5.0 if (-d).dot(on.orthogonal()) > 0.0 else -5.0); me.want = (d + on * 12.0 + side).normalized(); me.sprint = true; return
	for i in 3: t = clampf(_flat(b.spot + v * t - me.position).length() / 5.6, 0.2, 3.0)
	var at := _flat(b.spot + v * t - me.position); me.want = at.normalized(); me.sprint = true
	_look -= 1; if _look > 0 or not ready(me): return
	_look = 2; var p: Array
	if _plan == "stand":
		if far < 4.5: me.sprint = false; me.want *= clampf(0.45 + 0.12 * far, 0.5, 0.9) # he slows down before he goes in: a man at full speed is easily passed
		if far < 2.4 and me.state != "run_stop":
			for k: String in ["poke", "block", "hook"]: var q := plan(me, b.spot, v, r.position, k); if p.is_empty() or q[0] < p[0] - 0.03: p = q
			if p[0] < _nerve + 0.02: go("stand"); _next()
		return
	if _plan == "slide" and far < 5.0 and me.pace > 3.5: p = plan(me, b.spot, v, r.position); if p[0] < _nerve and (p[3] or _nerve > 0.2): slide(); _next()

func _next() -> void: _nerve = 0.14 if randf() < main.man.able.of("sliding") else randf_range(0.4, 0.8); _plan = ["stand", "stand", "slide", "shoulder"].pick_random() # now and then he goes in too soon

func _turn(me: Runner, p: Vector3) -> void:
	var d := _flat(p - me.position); if absf(wrapf(atan2(d.x, d.y) - me.facing, -PI, PI)) > (0.35 if me.state == "turn" else 0.7): me.want = d.normalized() * 0.2
