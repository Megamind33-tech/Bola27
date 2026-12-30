class_name Duel extends RefCounted
## One against one: the team mate runs with the ball, the other man goes to ground for it.
const FROM := 0.2 ## the part of the slide in which his boot can play the ball
const TILL := 0.8
var main
var won := 0
var tries := 0
var missed := 0.0 ## how near the last slide came
var told := ""
var _goes := 1.0 ## which way the runner runs, along the pitch
var _lane := 0.0
var _look := 0
var _behind := false
var _nerve := 0.14 ## how sure he must be of the ball before he goes down
var _met := true
var _over := false ## the runner has already hopped over him, or gone down
var ends := {"hop": 0, "down": 0, "flail": 0}
var _rest := 0.0

func _init(m) -> void: main = m
static func _flat(v: Vector3) -> Vector2: return Vector2(v.x, v.z)
static func ready(r: Runner) -> bool: return r.state in ["idle", "rest", "move", "turn", "run_stop", "run_start"]

## Tries both feet: which way must he slide so that his boot comes to the ball? Returns [how far it misses by, foot, way, does he reach the ball before the man].
static func plan(me: Runner, spot: Vector3, vel: Vector3, him := Vector3.INF) -> Array:
	var best := [99.0, 1, 0.0, true]
	for foot in 2:
		var d := spot + vel * 0.4 - me.mind.pos; var way := atan2(d.x, d.z)
		for go in 3:
			var c := me.mind.copy(); c.tackle(foot, way); var least := 99.0; var at := Vector3.ZERO; var there := Vector3.ZERO; var clean := true; var hit := false
			for i in 40:
				c.tick(); if c.t < FROM or c.t > 0.62: continue
				var toe := c.toe(foot); var b := spot + vel * ((i + 1) * Mover.TICK); var gap := _flat(toe).distance_to(_flat(b)); hit = hit or him != Vector3.INF and _near(_flat(him + vel * ((i + 1) * Mover.TICK)), _flat(c.pos), _flat(toe)) < 0.3
				if gap < least: clean = not hit
				if gap < least: least = gap; at = toe; there = b
			if least < best[0] and absf(wrapf(way - me.mind.facing, -PI, PI)) < 1.0: best = [least, foot, way, clean]
			var a := _flat(at - me.mind.pos); var z := _flat(there - me.mind.pos); way = wrapf(way + wrapf(atan2(z.x, z.y) - atan2(a.x, a.y), -PI, PI), -PI, PI)
	return best

static func _near(p: Vector2, a: Vector2, b: Vector2) -> float: return p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b))

## He goes down for it now, as well as it can be done from here.
func slide() -> void:
	var me: Runner = main.man; if not ready(me) or me.pace < 2.0 or me.ball: return
	var b: Ball = main.ball; var p := plan(me, b.spot, _speed(b)); if p[0] > 1.5: var w: Vector2 = me.want; p[1] = 1; p[2] = atan2(w.x, w.y) if w.length() > 0.12 else me.facing
	me.mind.tackle(p[1], me.facing + clampf(wrapf(p[2] - me.facing, -PI, PI), -0.9, 0.9)); tries += 1; _met = false; missed = 99.0; told = ""

func _speed(b: Ball) -> Vector3: # a ball at a man's feet goes as fast as he does
	var r: Runner = main.mate; return r.mind.velocity() if r.ball == b and r.touch.mine() else b.vel

## Does the sliding boot meet the ball?
func meet() -> void:
	var me: Runner = main.man; if me.state != "slide": _over = false; return
	_legs(me, main.mate); if _met: return
	var m: Mover = me.mind; if m.t < FROM or m.t > TILL: return
	var b: Ball = main.ball; var foot := 1 if m.act == "slide" else 0; var toe := m.toe(foot); var d := b.spot - toe; var up := d.y; d.y = 0.0; missed = minf(missed, d.length())
	if d.length() > 0.23 or up > 0.35: return
	_met = true; var ahead := Vector3(sin(m.facing), 0, cos(m.facing)); var hard := maxf(m.glide.length() + 2.5, 3.0); var out := (ahead + d.normalized() * 0.5).normalized()
	var r: Runner = main.mate; if r.ball == b: r.touch.reset(); r.ball = null
	b.strike(out * minf(hard + 2.0, 9.0) + _speed(b) * 0.15); won += 1; told = "WON IT"; main._free = 0.0; _rest = 2.2

## The other man meets a man lying across his way: he hops over him if he sees it in time; if not, his legs are taken.
func _legs(me: Runner, r: Runner) -> void:
	if _over or me.mind.t < 0.22 or me.mind.t > 1.2 or not (ready(r) or r.state == "cut") or r.pace < 1.6: return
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

func _end(r: Runner, clip: String, at := -1.0) -> void:
	if r.ball: r.touch.reset(); r.ball = null; main._free = 0.0; _rest = 2.2
	r.mind.upset(clip, at); ends[clip.trim_suffix("b")] += 1

func tick(dt: float, led: bool) -> void: # led = a thumb leads the man who tackles
	var r: Runner = main.mate; var me: Runner = main.man; _rest = maxf(_rest - dt, 0.0); r.mind.still = 0.0; r.want = Vector2.ZERO; r.sprint = false
	if r.ball and r.touch.mine():
		var p := r.position; if absf(p.x) > 36.0 and p.x * _goes > 0.0: _goes = -_goes; _lane = randf_range(-8.0, 8.0)
		r.want = Vector2(_goes, clampf((_lane - p.z) * 0.12, -0.5, 0.5)).normalized() * 0.82
	elif _rest <= 1.2 and not r.ball: # fetches the nearest ball
		var best := 99.0; var b: Ball = null
		for x: Ball in main.balls: if x != me.ball and x.visible and absf(x.spot.x) < 50.0 and r.position.distance_to(x.spot) < best: best = r.position.distance_to(x.spot); b = x
		if b:
			if best < 1.5 and b.vel.length() < 5.0 and me.state != "slide": r.ball = b; main.ball = b; r.touch.reset(); _rest = 0.0
			else: var d := _flat(b.spot + b.vel * 0.4 - r.position); r.want = d.normalized() * clampf(d.length() * 0.35, 0.4, 0.8)
	if led or me.state == "slide": return
	# the man who tackles, by himself
	me.want = Vector2.ZERO; me.sprint = false; if me.ball: me.touch.reset(); me.ball = null
	if r.ball == null or not r.touch.mine() or r.pace < 2.0 and _flat(r.position - me.position).length() > 3.0: # gets back between him and the goal first
		var post: Vector3 = main.ball.spot + Vector3(_goes * 12.0, 0, 5.0 if me.position.z > main.ball.spot.z else -5.0); var go := _flat(post - me.position)
		if go.length() > (5.0 if me.pace < 0.5 else 1.5): me.want = go.normalized() * clampf(go.length() * 0.25, 0.4, 0.85)
		else: _turn(me, main.ball.spot)
		return
	var b: Ball = main.ball; var v := _speed(b); var d := _flat(b.spot - me.position); var far := d.length(); var t := clampf(far / 6.5, 0.3, 2.5)
	var on := _flat(v).normalized(); var lead := -d.dot(on); _behind = lead < (8.0 if _behind else -0.8) # left behind, he first runs past him, a little to the side
	if _behind:
		var side := on.orthogonal() * (5.0 if (-d).dot(on.orthogonal()) > 0.0 else -5.0); me.want = (d + on * 12.0 + side).normalized(); me.sprint = true; return
	for i in 3: t = clampf(_flat(b.spot + v * t - me.position).length() / 5.6, 0.2, 3.0)
	var at := _flat(b.spot + v * t - me.position); me.want = at.normalized(); me.sprint = true
	_look -= 1
	if far < 5.0 and ready(me) and me.pace > 3.5 and _look <= 0: _look = 2; var p := plan(me, b.spot, v, r.position); if p[0] < _nerve and (p[3] or _nerve > 0.2): slide(); _nerve = 0.14 if randf() < me.able.of("sliding") else randf_range(0.4, 0.8) # now and then he goes in too soon

func _turn(me: Runner, p: Vector3) -> void:
	var d := _flat(p - me.position); if absf(wrapf(atan2(d.x, d.y) - me.facing, -PI, PI)) > (0.35 if me.state == "turn" else 0.7): me.want = d.normalized() * 0.2
