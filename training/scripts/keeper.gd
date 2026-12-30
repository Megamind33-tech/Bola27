class_name Keeper extends RefCounted
## The goalkeeper: narrows the angle, watches the shot, and with what is left of its flight chooses the recorded save whose hands come nearest the ball.
## What he cannot reach goes in. A ball he holds he rolls out and plays to his team mate.
const LINE := 52.5
## when each save can meet the ball (seconds of the recording), how far it can be carried to the side for that, and with what: hands or a foot
const SAVES := { "gk_dive": [0.24, 0.92, 0.95, "hands"], "gk_leap": [0.45, 0.85, 0.65, "hands"], "gk_jump": [0.55, 1.05, 0.35, "hands"], "gk_catch": [0.24, 0.6, 0.3, "hands"], "gk_scoop": [0.55, 0.95, 0.3, "hands"], "gk_kick": [0.6, 0.95, 0.35, "foot"], "gk_low": [0.45, 1.0, 0.45, "hands"]}
var main
var me: Runner
var saves := 0
var caught := 0
var beaten := 0
var shots := 0
var told := ""
var log := []
var _saw := -1 ## ticks since the shot left the boot
var _slow := 9 ## his reaction to this one, in ticks
var _plan := [] ## the save he is making: [miss, clip, moment, ticks, on, hand]
var _left := 0
var _goals := 0
var holds := false
var _since := 0.0
var _task := "" ## what he does with a ball he has: "", "hold", "roll", "play"
var _at := Vector3.ZERO

func _init(m) -> void: main = m
static func _s(u: float) -> float: return u * u * (3.0 - 2.0 * u)

func start(r: Runner) -> void: me = r; me.mind.gloves = true; _saw = -1; _plan = []; holds = false; _task = ""; _goals = main.goal.hit; me.mind.keep("gk_ready", 0.0, 0.3)
func stop() -> void:
	if holds: main.ball.held = false; holds = false
	me.mind.gloves = false; me.grab.hands = [0.0, 0.0]; me = null; _task = ""

## Where he stands for a ball at p: on the line from it to the middle of the goal, further out the further away it is, but never so far that it can go over him.
static func stand(p: Vector3) -> Vector3:
	var g := Vector3(LINE, 0, 0); var d := Vector3(p.x, 0, p.z) - g; var out := clampf(d.length() * 0.075, 0.5, 2.0); var at := g + d.normalized() * out; at.z = clampf(at.z, -2.9, 2.9); at.x = minf(at.x, LINE - 0.45); return at

## The flight of the shot at him: [ticks until it reaches the plane this far in front of him, where it is then].
static func _cross(way: PackedVector3Array, x: float) -> int: # the first moment it is past x; later it may come back off the edge of the ground
	for i in way.size(): if way[i].x >= x: return i
	return -1

func _choose(way: PackedVector3Array) -> Array:
	var best := []; var m := me.mind; var face := Basis(Vector3.UP, m.facing); var spring: float = me.able.of("reach")
	for base: String in SAVES:
		var c: Array = SAVES[base]
		for mir in 2:
			var clip := base + ("_m" if mir else ""); var k: float = c[0]
			while k <= c[1]:
				for w in (3 if c[3] == "hands" else 1): # both hands, the left, the right
					var h := m.hand_at(clip, w - 1, k) if c[3] == "hands" else m.foot_at(clip, 0 if mir else 1, k)
					var p: Vector3 = m.pos + face * h[0]; if w == 0 and h[1] > 0.5: continue
					var i := _cross(way, p.x); if i < 1: continue
					var t := i * Mover.TICK; var quick := k / t; if quick > 1.55: continue # no longer to be done in time
					var need: Vector3 = way[i] - p; var far := absf(need.z); var can: float = c[2] * lerpf(0.75, 1.1, spring) * clampf(t / 0.55, 0.35, 1.0)
					var give := 0.32 if base == "gk_catch" else 0.0 # standing, his arms reach up or down for it
					var miss := Vector2(maxf(far - can, 0.0), maxf(absf(need.y) - give, 0.0)).length(); var cost := miss + 0.2 * minf(absf(need.y), give) + (0.12 if base == "gk_jump" else 0.0) + 0.1 * far + 0.12 * maxf(quick - 1.15, 0.0) + (0.0 if w == 0 else 0.05) + (0.4 * smoothstep(0.75, 0.35, absf(way[i].z - m.pos.z)) if base in ["gk_dive", "gk_leap"] else 0.0)
					if best.is_empty() or cost < best[0]: best = [cost, clip, k, i, signf(need.z) * minf(far, can), w, miss, way[i], quick]
				k += 0.04
	return best

func tick(dt: float) -> void:
	var b: Ball = main.ball; var m := me.mind; _since += dt; me.want = Vector2.ZERO; me.sprint = false; m.pos.x = minf(m.pos.x, LINE - 0.25)
	if main.goal.hit != _goals: _goals = main.goal.hit; beaten += 1; told = "GOAL"; _saw = -1
	if holds: _hold(dt); return
	if _task == "play": _play(); return
	var on: bool = b.vel.x > 5.0 and b.spot.x < LINE and not b.held and _since > 0.4 and (main.man.ball != b or main.man.touch.away >= 0.0)
	if not on:
		if _plan.is_empty(): _saw = -1
	elif _saw < 0 and _plan.is_empty():
		var w := b.flight(150); var i := _cross(w, LINE); if i > 0 and absf(w[i].z) < Goal.W + 0.35 and w[i].y < Goal.H + 0.3: _saw = 0; shots += 1; _slow = roundi(lerpf(17.0, 7.0, me.able.of("reflexes")) + randf_range(-1.5, 2.5)); told = ""
	if not _plan.is_empty(): _saving(b); return
	if not me.state.begins_with("gk"):
		if (me.state in ["idle", "rest"] or me.state == "move" and me.pace < 1.4) and _home(b).length() < 0.8 and _faces(b) < 0.6: m.keep("gk_ready", 0.0, 0.35)
		else: _walk_home(b); return
	var o := b.spot - me.position; m.way1 = atan2(o.x, o.z)
	if _saw >= 0:
		_saw += 1
		if _saw < _slow: return
		var w := b.flight(110); var p := _choose(w); if p.is_empty(): _saw = -1; return
		if p[8] >= 0.97 or p[3] <= 4: _go(p); return # now, or it will be too late
		_step(clampf(p[7].z - me.position.z, -1.5, 1.5), 0.45); return # there is time: a quick step to the side first
	var h := _home(b)
	if h.length() > 1.8: m._go("idle", 0.3); return
	_step(h.z, 0.6); if me.state == "gk_ready" and absf(h.x) > 0.05: m.pos.x += clampf(h.x, -0.5, 0.5) * dt # shuffles out or back

func _home(b: Ball) -> Vector3: var h := stand(b.spot) - me.position; h.y = 0.0; return h
func _faces(b: Ball) -> float: var o := b.spot - me.position; return absf(wrapf(atan2(o.x, o.z) - me.facing, -PI, PI))

func _step(z: float, least: float) -> void:
	var m := me.mind; var left := z * cos(m.facing + PI / 2.0) # to his own left
	if m.state == "gk_side": m.until = 1.0 if absf(z) > 0.15 and (left > 0.0) == (m.act == "gk_side") else 0.0; return
	if absf(z) > least: m.keep("gk_side" if left > 0.0 else "gk_side_m", 0.0, 0.12, clampf(0.75 + absf(z) * 0.4, 0.8, 1.35)); m.until = 1.0

func _go(p: Array) -> void:
	_plan = p; _left = p[3]; me.mind.save(p[1], p[2], p[3], Vector3(0, 0, p[4])); log = p
	var face := me.facing

func _saving(b: Ball) -> void:
	if _left > 0:
		_left -= 1; var w: int = _plan[5]; var foot: bool = SAVES[(_plan[1] as String).trim_suffix("_m")][3] == "foot"
		if _left < 9 and not foot and _plan[6] < 0.32: me.grab.at = _plan[7]; me.grab.hands = [1.0 if w != 2 else 0.0, 1.0 if w != 1 else 0.0]
		if _left > 0: return
		_meet(b, w, foot); return
	if _saw >= 0 and not holds: _saw = -1
	if not holds: me.grab.hands = [0.0, 0.0]
	if me.state == "gk_ready" or not me.state.begins_with("gk"): _plan = []; _since = 0.0

## The ball is where he planned to be: does he have it?
func _meet(b: Ball, w: int, foot: bool) -> void:
	var miss: float = _plan[6] + Geometry3D.get_closest_point_to_segment(_plan[7], b._was, b.spot + Vector3(b.vel.x, b._hop, b.vel.z) * Mover.TICK).distance_to(_plan[7]); var v := Vector3(b.vel.x, b._hop, b.vel.z).length(); _saw = -1; if b.held or b.vel.x < 2.0: return
	if miss > (0.3 if not foot else 0.24) * (1.0 if randf() < me.able.of("handling") + 0.12 else 0.4): told = "BEATEN"; return
	saves += 1; var man: Runner = main.man; if man.ball == b: man.touch.reset(); man.ball = null
	main._free = 0.0
	if w == 0 and not foot and miss < 0.2 and randf() < lerpf(1.25, 0.35, smoothstep(13.0, 27.0, v)) * me.able.of("handling") + 0.1:
		b.held = true; holds = true; caught += 1; told = "CAUGHT"; _task = "hold"; _since = 0.0; _at = b.spot; return
	told = "SAVED"; var side := signf(b.spot.z - me.position.z); if absf(b.spot.z - me.position.z) < 0.15: side = 1.0 if b.spot.z > 0.0 else -1.0
	var keep := randf_range(0.18, 0.32); b.curl = 0.0; b.spot = _plan[7]; b._was = b.spot; b._hop = maxf(b._hop, 0.0) * 0.3 + randf_range(0.3, 1.8); b.vel = Vector3(-v * keep * randf_range(0.2, 0.9), 0, side * v * (keep + 0.12)); b.skid = 1.0

func _hold(dt: float) -> void:
	var b: Ball = main.ball; var m := me.mind; var mid: Vector3 = m.pos + Basis(Vector3.UP, m.facing) * (m.hand_at(m.act, -1, m.t)[0] if Mover.clips[m.act].has("hand") else Vector3(0, 1.05, 0.35)); if m.state == "gk_ready": mid = mid.lerp(m.pos + Basis(Vector3.UP, m.facing) * Vector3(0, 1.0, 0.36), 0.8)
	mid.y = maxf(mid.y, Ball.R); _at = _at.lerp(mid, 1.0 - exp(-(9.0 if _since > 0.1 else 3.0) * dt)); b._was = b.spot; b.spot = _at; b.vel = Vector3.ZERO; b._hop = 0.0; me.grab.at = b.spot; me.grab.hands = [1.0, 1.0]
	if not _plan.is_empty() and me.state == "gk_ready": _plan = []; _since = 0.0
	if _task == "hold" and _plan.is_empty() and _since > 0.7:
		var o: Vector3 = main.man.position - me.position; m.way1 = atan2(o.x, o.z); if _since > 1.3: _task = "roll"; m.keep("gk_scoop", 1.5, 0.4, -1.0) # the same bend, the other way round: he sets it down
	if _task == "roll" and m.state == "gk_scoop" and b.spot.y < Ball.R + 0.1 and m.t < 1.0 or _task == "roll" and m.state != "gk_scoop":
		b.held = false; holds = false; me.grab.hands = [0.0, 0.0]; b.put(Vector3(b.spot.x, 0, b.spot.z)); b.strike(Vector3(sin(m.facing), 0, cos(m.facing)) * 0.7); _task = "play"; _since = 0.0

## Plays it to his team mate like anyone else, and goes back to his goal.
func _play() -> void:
	var b: Ball = main.ball; if me.state.begins_with("gk") and me.state == "gk_scoop": return
	if me.state == "gk_ready": me.mind._go("idle", 0.35)
	if me.ball == null and _since < 1.5 and (main.man.ball != b): me.ball = b; me.touch.reset()
	main.pals[1].tick(Mover.TICK, null)
	if me.ball != b and _since > 1.5 or _since > 14.0: _task = ""; if me.ball and me.touch.mine(): me.touch.reset(); me.ball = null

func _walk_home(b: Ball) -> void:
	var h := _home(b); var d := Vector2(h.x, h.z); if d.length() > 0.7: me.want = d.normalized() * clampf(d.length() * 0.3, 0.35, 0.75)
	elif _faces(b) > 0.5: var o := b.spot - me.position; me.want = Vector2(o.x, o.z).normalized() * 0.2
