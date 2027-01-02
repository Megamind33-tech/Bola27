class_name Touch extends RefCounted
## Running with the ball, and kicking it. At every touch he runs himself ahead in his mind, picks a step on which a boot will come through in front of him,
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

# turning with the ball is a skill: his, and that of the thumb
var graded := "" ## how the last turn was timed, for the screen
var grades := 0
var _bent := false
var heavy := 0.0 ## 0..1: this turn was asked at a sprint, and the ball will run away from him

# the drag-back: his sole stops the ball and pulls it back the way he came, and he turns after it
var drags := 0
var _set := -1 ## ticks left in which he may still get his sole on it, once he has begun to brake for that out of a sprint
var _pull := -1 ## ticks since his sole came down on it, or below that until it does
var _bed := [] ## where the pull begins

var asked := "" ## the kick he has been told to make: "side" or "hard"
var power := 0.0
var straight := Vector2.ZERO ## for a pass to the side or behind he does not turn: he runs on this way and plays it as he goes
var _asked_for := 0 ## ticks
enum {SAFE = -1, MIXED = 0, FLAIR = 1}
## The moves he has. Every one stands beside the plain way of doing the same thing, which he always keeps: without the quick side-foot or the heel
## he turns and faces his pass, without the drag-back he takes the ball round with small touches. New moves are added here, none is taken away for another.
const MOVES := {"quick": "Quick side-foot pass", "heel": "Heel pass", "drag": "Drag-back", "drag_sprint": "Drag-back at a sprint", "step": "Step-over", "double": "Double step-over", "roll": "Sole roll", "thigh": "Thigh control", "chest": "Chest control", "head": "Head control", "nod": "Headers", "volley": "Volley", "power": "Power shot", "bike": "Bicycle kick"}
var has := {"quick": true, "heel": true, "drag": true, "drag_sprint": true, "step": true, "double": true, "roll": true, "thigh": true, "chest": true, "head": true, "nod": true, "volley": true, "bike": true, "power": true}
var blast := false ## the kick he has been told to make is a power shot: a longer swing, low and as hard as he can, but less exact
var blew := false ## his last kick was one: his body still shows it
var _blast_then := false ## the same, for a ball he has not got under control yet
func drive() -> void: # right after ask("hard")
	if not has.power: return
	if asked == "hard": blast = true
	elif coming and not _then.is_empty() and _then[0] == "hard": _blast_then = true
# --- his own special shot: see Trait.SHOTS and Flair
var wonder := "" ## the one he has been told to make
var _bike := false
var _grand := false ## he has flicked the ball up for himself
func show_off(what: String, at: Vector3) -> void: # right after ask("hard")
	if asked != "hard" or what == "": return
	wonder = what; goal_at = at
	if what == "sky": asked = "side"; power = 0.3; way = man.facing; straight = Vector2.ZERO; _turns = false; _sky = at
var _sky := Vector3.ZERO
func _wonder(m: Mover, b: Ball) -> void:
	var what := wonder; wonder = ""; var inward := 1.0 if foot == 1 else -1.0; var at: Vector3 = goal_at if goal_at != null else (b.goal.position if b.goal else b.spot + _front(m) * 15.0); goal_at = null; var name_: String = Trait.SHOTS[what][0]
	var c := able(); var off := clampf(m.strain(), 0.0, 1.0); var d := Vector2(at.x - b.spot.x, at.z - b.spot.z); var far := maxf(d.length(), 3.0); way = atan2(d.x, d.y); var miss := randfn(0.0, 1.0) * (c.spread("finishing") * 0.55 + 0.05 * off); m.flow = 0.9; graded = name_; grades += 1; var speed := 0.0
	match what:
		"sky": # straight up, and he is under it
			var bike: bool = has.bike and absf(wrapf(way - m.facing, -PI, PI)) > 1.7; var up := 7.1 if bike else 6.1; var k := ("bike" if bike else "volley") + ("" if c.foot == 1 else "_m"); var spot_: Array = Mover.clips[k].spot; var need: float = Mover.clips[k].hit / QUICK["bike" if bike else "volley"]; var t := (up + sqrt(maxf(up * up - 19.6 * (spot_[1] - Ball.R), 0.0))) / 9.8
			var q := m.copy(); q.want = Vector2.ZERO; for i in roundi((t - need) / Mover.TICK): q.tick() # where he will be by then
			var turned: float = way - Mover.clips[k].aim; var p := q.pos + Basis(Vector3.UP, turned) * Vector3(spot_[0] + Mover._at(k, "side", Mover.clips[k].hit), 0, spot_[2] + Mover._at(k, "road", Mover.clips[k].hit)); var g := Vector2(p.x - b.spot.x, p.z - b.spot.z).limit_length(4.5) / t * 1.02
			b.spot.y = Ball.R; b.kick(atan2(g.x, g.y), sqrt(g.length_squared() + up * up), atan2(up, maxf(g.length(), 0.01)), 0.0); _bike = bike; _grand = true; passed = man; early = ["hard", 0.85, null, false, _sky]; graded = ""; grades -= 1; told = "FLICKS IT UP"; return
		"thunder": speed = lerpf(36.0, 41.0, c.of("power")); b.kick(way + miss, speed, b.rise(speed, far, randf_range(0.35, 1.5)), 0.0)
		"ghost": speed = lerpf(30.0, 34.0, c.of("power")); b.kick(way + miss * 0.3, speed, b.rise(speed, far, randf_range(0.7, 1.7)), 0.0); b.sway = randf_range(1.5, 2.3) * (1.0 if randf() < 0.5 else -1.0); b._sways = randi() % 10
		"moon": # over him, and under the bar
			var l := deg_to_rad(clampf(lerpf(41.0, 30.0, (far - 6.0) / 14.0), 28.0, 44.0)); speed = b.lob(Vector3(at.x, Goal.H - 0.45, at.z), l) * (1.0 + randfn(0.0, 0.012)); b.kick(way + miss * 0.5, speed, l, 0.0)
		"banana": # it starts outside the post: how far outside is worked out by trying
			speed = lerpf(23.0, 26.5, c.of("power")); var bend := inward * clampf(1.5 - far * 0.02, 0.9, 1.5) * (1.0 if absf(at.z) < 0.2 else 1.0); var aim := way; var lift := b.rise(speed, far * 1.03, randf_range(0.6, 1.5))
			for i in 5:
				b.kick(aim, speed, lift, bend); b.trail = 1.2; var got := way; for p in b.flight(110): if Vector2(p.x - b.spot.x, p.z - b.spot.z).length() >= far: got = atan2(p.x - b.spot.x, p.z - b.spot.z); break
				aim += wrapf(way - got, -PI, PI)
			b.kick(aim + miss * 0.6, speed, lift, bend)
	b.trail = 1.2; b.sly = roundi(clampf(far / maxf(speed, 1.0) * 0.55, 0.12, 0.45) / Mover.TICK) if what in ["banana", "ghost"] else 0; told = "%s %d km/h" % [name_, roundi(speed * 3.6)]
var _turns := false ## he has made up his mind to turn and face this pass
var style := MIXED ## his habit: SAFE turns and faces his pass, FLAIR plays it as he runs, MIXED does what suits the moment
var way := 0.0
var rushed := false ## he is to strike it at once, however he stands
var off_balance := 0.0 ## how far out of position the last kick was, 0..1
var prefer := -1 ## a foot he should use, or -1 for whichever comes right
var away := -1.0 ## seconds since he kicked it away; -1 = it is his
var kicks := 0
var told := "" ## the last kick, for the panel
var _snap_at := 0
var missed := 0.0 ## how far the ball was from where the boot struck, at the last kick
var _due := -1 ## ticks until a kick that is already lined up begins
var _next := []

# a pass to a team mate, and taking one:
const CATCH := 0.6 ## how far in front of him the waiting boot meets the ball
var to = null ## who the pass is for
var passed = null ## it has just left for him
var coming := false ## a pass is on its way to this man
var trap := -99 ## ticks until his boot meets it; below 0: he gives with it
var traps := 0
var _then := []
var _roll := Vector3.ZERO
var _came := 0.0 ## how fast it came
var _lead_at := 0

## A pass to the side or behind him: does he play it as he goes, or turn and face it first? The thumb comes first: at a sprint there is no time to
## turn, and a gentle push means take your time. Otherwise it is his own habit, and then how fast he goes, how far round it is and how hard it has to be hit.
func on_the_run(off: float, rush: bool) -> bool:
	if not has["quick" if absf(off) < 1.9 else "heel"]: return false
	if rush or man.mind.pace > 4.6: return true
	if man.want.length() > 0.12 and man.want.length() < 0.5: return false
	var u: float = 0.4 * style + (clampf(man.mind.pace / 3.0, 0.0, 1.0) - 0.5) * 0.3 + (0.05 if absf(off) < 1.9 else -0.2) + (man.mind.skill - 0.5) * 0.15
	return u - smoothstep(0.55, 0.9, power) * 0.3 > 0.0

# a step-over or a sole roll, asked for with the thumb
const ONE := 0.92 ## in the recording: after one step-over he can run on, or after the second
const TWO := 1.2
const PUSH := 0.86 ## after one, the other boot is already sweeping past the ball: it takes it away
const SOLE := 0.28 ## his sole is on the ball, and lets it go
const LET := 0.64
var next := "" ## the one he does at his next touch: "step", or "roll" with the side it goes to (1 = his left)
var _next_side := 0.0
var _next_for := 0
var _line := Vector2.ZERO
var tricks := 0

## Stick to the side: he rolls it there under his sole. Otherwise he steps over it, and once more if he is asked again while he does.
func trick() -> void:
	if man.state == "step":
		if has.double and man.mind.t < PUSH - 0.02 and man.mind.until < TWO: man.mind.until = TWO; graded = "DOUBLE STEP-OVER"; grades += 1
		return
	if not mine() or asked != "" or next != "" or man.state not in ["idle", "rest", "move", "run_start"]: return
	var o := wrapf(atan2(man.want.x, man.want.y) - man.mind.facing, -PI, PI) if man.want.length() > 0.12 else 0.0; var side := absf(o) > 0.6 and absf(o) < 2.5
	next = "roll" if has.roll and (side or not has.step) else "step" if has.step else ""
	if next == "": return
	_next_side = signf(o) if side else (1.0 if last == 0 else -1.0); _next_for = 0; _line = Vector2(sin(man.mind.facing), cos(man.mind.facing)); _was_want = Vector2(9, 9); _look_at = 0
	if left > 14 and man.state == "move" and man.mind.pace > 4.4: _hurry()

## The foot that has to touch it before a roll: the other one goes on top.
func _need() -> int: return -1 if next != "roll" else (0 if _next_side > 0.0 else 1)

## At a touch: the ball is played to where the move will find it, and he begins.
func _begin(m: Mover, b: Ball) -> bool:
	if m.state == "move" and m.pace > 4.3: return _slow(m, b)
	if m.state != "move" or _need() >= 0 and foot != _need(): return false
	var roll := next == "roll"; var clip := next + ("" if (_next_side > 0.0 if roll else foot == 1) else "_m"); var o := wrapf(atan2(man.want.x, man.want.y) - m.facing, -PI, PI) if man.want.length() > 0.12 else _next_side * 0.5
	_second = foot; m.trick(clip, 0.9 if roll else ONE, clampf(o, -1.1, 1.1) if roll else 0.0); foot = 1 - foot; var c := m.copy(); var i := 0
	while c.t < (SOLE if roll else 0.5): c.tick(); i += 1
	b.strike(b.strike_for(c.toe(foot) + _front(c) * 0.04 if roll else _middle(c), i)); graded = "SOLE ROLL" if roll else "STEP-OVER"; grades += 1; tricks += 1; next = ""; left = -1; _let = false; _under = 0; heavy = 0.0; return true
## Out of a sprint: one soft touch, and he brakes until the right foot is in front.
func _slow(m: Mover, b: Ball) -> bool:
	var straight_on := _front(m); m.brake = true; m.want = Vector2(straight_on.x, straight_on.z); m.sprint = false; var c := m.copy()
	for i in 60:
		c.tick(); if i < 8 or c.pace > 3.7: continue
		for k in 2:
			if (_need() < 0 or _need() == k) and (c.toe(k) - c.pos).dot(straight_on) > 0.2: b.strike(b.strike_for(c.pos + straight_on * 0.55, i + 1)); _ease = i + 1; foot = k; left = -1; return true
	m.brake = false; return false

func _easing(m: Mover, b: Ball) -> void:
	_ease -= 1; m.tick(); b.tick(); _nudge(m, b); man.plant.kick_in = 9.0
	if _ease == 0:
		m.brake = false
		if not _begin(m, b): next = ""
var _ease := -1
var _second := 0 ## the foot that is not first over the ball
var _let := false
var _was_at := Vector3.ZERO
func _middle(m: Mover) -> Vector3: var f := _front(m); return m.pos + f * 0.43 + Vector3(f.z, 0, -f.x) * (0.08 if foot == 0 else -0.08)
var _under := 0

func _tricking(m: Mover, b: Ball) -> void:
	var pl = man.plant; pl.kick_in = 9.0; was_toe = m.toe(foot); m.want = man.want; m.sprint = man.sprint; var roll := m.state == "roll"; _was_at = m.pos; m.tick(); now_toe = m.toe(foot); pl.sole_foot = 1 - _second
	if not roll: # it rolls along in the middle of the circles his boots make
		var way_to := _middle(m) - b.spot; way_to.y = 0.0; var go := (m.pos - _was_at) / Mover.TICK + way_to * 4.0; b.vel = b.vel.move_toward(go, 3.5 * Mover.TICK); b.tick(); pl.over = m.state == "step"; _was_want = Vector2(9, 9)
		if m.t > 0.78: pl.sole_foot = _second
		if m.until < TWO and m.t >= PUSH and not _let: _let = true; foot = _second; now_toe = m.toe(foot); was_toe = now_toe; pl.over = false; _strike(); pl.kick_in = 9.0
		elif _let:
			pl.over = false
			if left > 0:
				left -= 1
				if left == 0: _strike()
		return
	pl.over = true; var soon := (SOLE - m.t) / m.fast; pl.sole = soon < 0.2 and m.t < LET; pl.sole_in = maxf(soon, 0.0)
	if soon > 0.0: b.vel *= SOFT if soon < 0.06 else 1.0; b.tick()
	elif m.t < LET: # it goes where his boot goes
		_under += 1; var p: Vector3 = now_toe + _front(m) * 0.04; p.y = Ball.R; p = (b.spot + b.vel * Mover.TICK * 0.8).lerp(p, minf(_under / 9.0, 1.0)); p.y = Ball.R; b.skid = 0.0; b.curl = 0.0; b._hop = 0.0; b._was = b.spot; b.vel = (p - b.spot) / Mover.TICK; b.spot = p
	else:
		b.tick()
		if left > 0:
			left -= 1
			if left == 0: _strike()
		if not _let: _let = true; now_toe = b.spot; was_toe = b.spot; _strike(); pl.kick_in = 9.0
	if m.state != "roll": pl.sole = false; pl.over = false

## Kick where the stick points, or straight on, or to a team mate.
func ask(kind: String, p: float, mate = null, rush := false, at = null) -> void:
	if coming: _then = [kind, p, mate, rush, at]; _blast_then = false; return # as soon as he has it under control
	if away >= 0.0 or man.state == "kick" or _ease > 0: return
	wonder = ""; _grand = false; goal_at = null; into = at if mate and kind == "side" and at is Vector3 else null; rushed = rush; next = ""; asked = kind; blast = _blast_then and kind == "hard"; _blast_then = false; blew = false; power = clampf(p, 0.0, 1.0 if _plain() or kind == "hard" else 1.35); way = atan2(man.want.x, man.want.y) if man.want.length() > 0.12 else man.facing; to = mate; _lead_at = 0; if to: way = _lead(man.ball)[0]
	elif at != null: way = atan2(at.x - man.ball.spot.x, at.z - man.ball.spot.z) if at is Vector3 else at
	_asked_for = 0; straight = Vector2(sin(man.mind.facing), cos(man.mind.facing)) if kind == "side" and absf(wrapf(way - man.mind.facing, -PI, PI)) > 1.1 and man.state in ["idle", "rest", "move", "run_start"] and on_the_run(wrapf(way - man.mind.facing, -PI, PI), rush) else Vector2.ZERO
	_turns = kind == "side" and straight == Vector2.ZERO
	_due = -1; _was_want = Vector2(9, 9); if left < 0 or left > 8: _look_at = 0
	if left > 24 and man.state == "move" and man.mind.pace > 4.6: _hurry()

## He has pushed it a long way and now he is to kick it: running flat out, which step gets a boot to it first?
func _hurry() -> void:
	var c: Mover = man.mind.copy(); c.hurry = true; var p: Vector3 = man.ball.spot; var v: Vector3 = man.ball.vel; var least := 0.34; var got := []
	for i in left - 6:
		c.tick(); v = v.normalized() * Ball._slow(v.length(), 0.0); p += v * Mover.TICK
		if c.tap < 0 or i < 6: continue
		var at := c.toe(c.tap); var need := p - (at + _front(c) * FRONT); need.y = 0.0
		if need.length() < least: got = [i + 1, c.tap, at, p]; break
	if not got.is_empty(): man.mind.hurry = true; _plan(got[0], got[1], got[2], got[3], "hurry")

func mine() -> bool: return away < 0.0 and not coming

func reset() -> void: man.mind.cap = 99.0; _pulls = 0; blast = false; _blast_then = false; still = false; _runs = 0; _stride = false; next = ""; _ease = -1; man.plant.over = false; _pull = -1; _set = -1; man.mind.brake = false; man.mind.hurry = false; man.plant.sole = false; left = -1; asked = ""; straight = Vector2.ZERO; away = -1.0; coming = false; trap = -99; high = false; _then = []; to = null; into = null; passed = null; man.plant.trap_on = false; _due = -1; man.plant.kick_in = 9.0; man.mind.calm = false

var foe := Vector2.ZERO ## in a match: from him to the opponent next to him, zero if there is none
## 0..1: how much he has to keep his body between that man and the ball.
func shield() -> float: return smoothstep(2.6, 1.3, foe.length()) if foe.length() > 0.1 else 0.0
func _wish() -> Vector2:
	if asked == "" and next == "" and man.want.length() <= 0.12 and foe.length() > 0.1 and foe.length() < 2.3 and not _calmly(): # nobody tells him where to go and somebody is at him: he turns his back on him and keeps the ball in front of himself
		var back_ := foe.normalized().dot(Vector2(sin(man.mind.facing), cos(man.mind.facing))); return -foe.normalized() * (0.38 if back_ > -0.75 or foe.length() < 1.3 else 0.0)
	if asked == "": return man.want if next == "" else _line * (0.95 if man.mind.pace > 4.0 else 0.75 if man.mind.pace > 2.0 else 0.4)
	if straight != Vector2.ZERO: return straight * (0.45 if man.mind.pace < 1.9 and _near() else 0.7)
	if asked == "hard" and not _calmly() and man.mind.pace > 1.9 and absf(wrapf(way - man.mind.facing, -PI, PI)) > 1.3: return Vector2(sin(way), cos(way)) * 0.4 # first the speed out, then round
	return Vector2(sin(way), cos(way)) * (0.34 if asked != "hard" and man.mind.pace < 1.9 and _near() else 0.85) # he strolls into a pass from standing

func _near() -> bool: var d: Vector3 = man.ball.spot - man.mind.pos; return Vector2(d.x, d.z).length() < 1.6

## Is he to play as in training? In training always; in a match when this is set.
static var training := false
func _plain() -> bool: return training or man.job == null
## May he take his time? In the drills. With opponents about, a kick comes as soon as a foot can get to the ball, his touches are shorter, and he turns to a ball behind him instead of running round it.
func _calmly() -> bool: return _plain() and not man.brisk
func _init(m) -> void: man = m

func look() -> float:
	if man.state == "drag": var d: Vector3 = man.ball.spot - man.mind.pos; return 0.12 * clampf(1.6 - absf(wrapf(atan2(d.x, d.z) - man.mind.facing, -PI, PI)), 0.0, 1.0) # the recorded player looks down at it himself
	if man.state == "step" or man.state == "roll": return 0.45
	if man.state == "thigh": return 0.5
	if man.state in ["chest", "head", "nod"]: return 0.45 if _took > 6 else 0.0
	if man.state == "bike" or man.state == "rise": return 0.0
	if man.state == "kick": return 0.95 if man.mind.run_up > 0 else 0.0
	if away >= 0.0 or coming: return 0.0
	if man.mind.want.length() < 0.12 and man.pace < 0.5: return 0.35 if man.state == "idle" else 0.0
	if man.mind.pace < 1.6: return 0.55
	return 0.8 if left >= 0 and left < 20 else 0.1 # down for the touch, then up to see where he is going

func _front(m: Mover) -> Vector3: return Vector3(sin(m.facing), 0, cos(m.facing))

func _plan(n: int, f: int, at: Vector3, where: Vector3, tag: String) -> void: left = n; foot = f; toe = at; spot = Vector3(where.x, Ball.R, where.z); why = tag; man.plant.quick = tag == "turn"

func tick() -> void:
	var m: Mover = man.mind; var b: Ball = man.ball
	if m.back and not (coming and high): m.want = Vector2.ZERO; m.tick(); b.tick(); return # first he stops
	if m.state == "drag": _dragging(m, b); return
	if m.state == "step" or m.state == "roll": _tricking(m, b); return
	man.plant.sole = false; man.plant.over = false
	if _ease > 0: _easing(m, b); return
	if next != "":
		_next_for += 1
		if _next_for > 220: next = "" # it did not come right
	if _set > 0:
		if _setting(m, b): return
		if m.state == "drag": _dragging(m, b); return
	if away >= 0.0: # it is gone; he runs on without it
		away += Mover.TICK; man.plant.kick_in = 9.0; m.want = man.want; m.sprint = man.sprint; m.tick(); b.tick(); return
	if coming:
		if high: _under_it(m, b)
		else: _receive(m, b)
		return
	if m.state == "kick":
		if not _calmly() and not still and m.run_up > 2 and m.run_up % 5 == 0: _home_in(m, b)
		foot = Mover.clips[m.act].foot; was_toe = m.toe(foot); m.want = man.want; m.sprint = man.sprint; m.tick(); b.tick(); now_toe = m.toe(foot); left = -1
		if m.run_up > 0 or m.struck: man.plant.kick = foot; man.plant.kick_in = m.run_up * Mover.TICK if m.run_up < 9 else 9.0; man.plant.kick_off = Vector3.ZERO
		else: man.plant.kick_in -= Mover.TICK
		if still and not m.struck: b.vel = Vector3.ZERO; b._hop = 0.0
		if m.struck and not _calmly() and Vector2(b.spot.x - m.spot().x, b.spot.z - m.spot().z).length() > 0.42: still = false; asked = "hard" if asked == "hard" and _asked_for < 75 else ""; to = null; straight = Vector2.ZERO; _snap_at = 0; missed_it += 1; graded = "MISSED IT"; return # he swings and it is not there: no ball flies without a boot
		if m.struck: still = false; _shoot(m, b)
		return
	if still: _run_up(m, b); return
	if m.hurry and (asked == "" and next == "" or b.vel.length() < 4.0): m.hurry = false
	_rests -= 1
	if _pulls > 0:
		if asked == "" and next == "" or _pulls < 4: _gathering(m, b); return
		_pulls = 0; man.plant.trap_on = false
	if asked == "hard" and goal_at != null and _due < 0 and b.spot.distance_to(goal_at) > 4.0: way = _to_goal(b)
	if asked != "" and to and _due < 0: _lead_at -= 1; if _lead_at < 0: _lead_at = 8; way = _lead(b)[0]
	if asked != "": _asked_for += 1; if _asked_for > 150: straight = Vector2.ZERO # it will not come right: he turns to it after all
	var wish := _wish(); var fast: bool = man.sprint and asked == "" and next == "" or (asked != "" and b.spot.distance_to(m.pos) > 2.2) or (next != "" and (m.hurry or b.spot.distance_to(m.pos) > 1.0 and m.pace > 3.0)); var news: bool = wish.distance_to(_was_want) > 0.15 or fast != _was_sprint; m.calm = next != "" and not m.hurry and b.spot.distance_to(m.pos) < 1.0 or asked != "" and b.spot.distance_to(m.pos) < 2.2 and b.vel.length() < 3.6 # a ball he pushed at a sprint has to be run down first: slowing now would let it get away
	if asked == "" and next == "" and _due < 0: _grade(m, wish)
	if asked == "" and next == "" and _due < 0 and _drag(m, b, wish): _dragging(m, b); return
	if not _calmly():
		if left >= 0 and _due < 0 and why in ["stride", "reach", "sooner", "turn"] and not _still_on(m, b): left = -1; _look_at = 0
		_mind(m, b.spot, b.vel)
	else: m.cap = 99.0
	if _due >= 0:
		if not _calmly(): m.calm = true
		if _due == 0 and not _open(): asked = ""; to = null; straight = Vector2.ZERO; _due = -1; left = -1; m.tick(); b.tick(); return # somebody has stepped into its way: he keeps it
		if _due == 0 and not _calmly() and _wide_of(m, b) > 0.32: _due = -1; left = -1; _snap_at = 6; _look_at = 0; missed_it += 1; m.tick(); b.tick(); return # it has come off his boot since: he sets himself again
		if _due == 0: m.kick(_next[0], _next[1], _next[2], way); left = -1; man.plant.kick_in = 9.0
		_due -= 1
	elif asked != "" and _snap_at <= 0 and _snap(m, b): pass
	elif left < 0: # nothing planned: he does as he is told if the ball is still, or goes after it
		m.want = wish; m.sprint = fast; _chase()
	elif not _calmly() and asked == "" and next == "" and news and _look_at <= 0 and _turn_now(m, b, wish, fast): pass
	elif news and left > (8 if _calmly() else 5) and _look_at <= 0: _look_at = 6 if _calmly() else 2; _sooner()
	_look_at -= 1; _snap_at -= 1; was_toe = m.toe(maxi(foot, 0)); m.tick(); b.tick(); now_toe = m.toe(maxi(foot, 0))
	if left != 1 and _due < 0 and _rests < 12 and _pulls <= 0: _nudge(m, b)
	if left >= 0: left -= 1
	if left == 0:
		var before := b.vel; _strike(); var gone := b.vel - before; gone.y = 0.0
		if gone.length() > 0.8: man.plant.follow = b.vel.normalized() if b.vel.length() > 0.5 else gone.normalized(); man.plant.follow_for = 0.32; man.plant.follow_foot = last
	if (m.state != "kick" or _calmly()) and _rests < 12 and _pulls <= 0: _off_boots(m, b) # as a kick begins his boot is suddenly elsewhere: that is no touch
	_aim()

## The ball never goes through a boot: it comes off it, a little deadened, and he plays on from there.
var met := 0
func _off_boots(m: Mover, b: Ball) -> void:
	if man.plant.sole or man.plant.over or b.spot.y > 0.3: return
	for k in 2:
		var at: Vector3 = man.plant.toes[k]; var boot := Vector3.ZERO if man.plant.down[k] else _front(m) * m.pace * 1.4; var d := b.spot - at; var soon := d + (b.vel - boot) * Mover.TICK * 1.5; if minf(d.length(), soon.length()) > 0.165 or not at.distance_to(m.pos) <= 1.2: continue
		var n := Vector3(d.x, 0, d.z); if n.length() < 0.02: n = _front(m)
		n = n.normalized(); var into := (b.vel - boot).dot(n)
		b.spot += n * clampf(0.165 - d.length(), 0.0, 0.05)
		if into < -0.3:
			b.vel -= n * into * 1.05; b.curl = 0.0; met += 1; left = -1; _look_at = 0
			if not _calmly(): # a man with the ball at his feet does not boot it away by running into it: his foot gives, and it rolls on just in front of him
				var most := m.pace + 0.9; var g := Vector2(b.vel.x, b.vel.z); if g.length() > most: g = g.normalized() * most; b.vel.x = g.x; b.vel.z = g.y
				if _due > 2: _due = -1; _snap_at = 0 # what he had planned no longer fits: he plays it from here

## A boot that catches the ball up again pushes it along; it does not go through it.
func _nudge(m: Mover, b: Ball) -> void:
	for k in 2:
		var at := m.toe(k); if at.y > 0.2: continue
		var d := Vector3(b.spot.x - at.x, 0, b.spot.z - at.z); var n := d.length(); if n > 0.18 or n < 0.02 or d.dot(_front(m)) < 0.0: continue
		var by := d / n * minf(0.18 - n, 0.025); b.spot += by
		if left > 0: spot += by # and he meets it there

## The moment for a turn is just before his boot meets the ball: then that very touch takes it the new way.
## Asked in the middle of a sprint, only a good dribbler keeps it close.
func _grade(m: Mover, wish: Vector2) -> void:
	var off := absf(wrapf(atan2(wish.x, wish.y) - m.facing, -PI, PI)) if wish.length() > 0.12 else 0.0
	if off < 0.35: _bent = false; return
	if off < 0.7 or _bent or m.pace < 1.9 or m.state != "move" or left < 0: return
	_bent = true; grades += 1; var s := left * Mover.TICK; m.timing = smoothstep(0.02, 0.05, s) * (1.0 - smoothstep(0.2, 0.32, s))
	heavy = smoothstep(4.4, 5.4, m.pace) * clampf(1.15 - m.skill * 0.75 - m.timing * 0.55, 0.0, 1.0)
	graded = "HEAVY TOUCH" if heavy > 0.45 else "PERFECT TURN" if m.timing > 0.85 else "GOOD TURN" if m.timing > 0.3 else "TOO EARLY" if s >= 0.2 else "TOO LATE"

## Told to go back the way he came, with the ball near the right foot at the right time: can he drag it back? An ordinary player only if the thumb was well timed.
func _drag(m: Mover, b: Ball, wish: Vector2) -> bool:
	if left < 2 or left > 17 or not has.drag or not _able(m, wish) or m.pace > 5.2: return false
	return _sole(m, b, wish, [foot], range(maxi(left - 2, 9), maxi(left, 4) + 8))

## A gentle push takes the ball round with small touches; a full one, if he has the move, drags it back.
func _able(m: Mover, wish: Vector2) -> bool: return m.state == "move" and m.pace > 2.2 and wish.length() > 0.55 and m.nimble() > 0.3 and heavy < 0.5 and absf(wrapf(atan2(wish.x, wish.y) - m.facing, -PI, PI)) > 2.2

## Which foot, and how many ticks from now, lets him brake most evenly? If one will do, he begins.
func _sole(m: Mover, b: Ball, wish: Vector2, feet: Array, when: Array) -> bool:
	var off := wrapf(atan2(wish.x, wish.y) - m.facing, -PI, PI); var f := _front(m); var best := 0.24; var pick := []
	for k: int in feet:
		var right := k == 1; var to := off if (off < 0.0) == right else off - signf(off) * TAU
		if absf(to) > 3.9: continue
		var r := Vector3(-f.z, 0, f.x) * (1.0 if right else -1.0)
		for n: int in when:
			var c := m.copy(); c.drag(right, n, to, Vector3.ZERO); c.glide = Vector3.ZERO; var p := b.spot; var v := b.vel; var at := Vector3.ZERO; var speed := (m.velocity() - _first(m, right, n, to)).dot(f)
			for i in c.n:
				if i == n: at = c.pos
				c.tick()
				if i < n: v = v.normalized() * Ball._slow(v.length(), 0.0) * (SOFT if i >= n - 6 else 1.0); p += v * Mover.TICK
			var on := (p - c.pos).dot(f) - 0.3; var side := (p - c.pos).dot(r) - 0.17; var t := c.n * Mover.TICK; var even := on / (speed * t); var u := float(n) / c.n; var gap := (p - at).dot(f) - speed * t * Mover._h(u) - on * u * u * (3.0 - 2.0 * u)
			var bad := absf(even - 0.45) + maxf(absf(side) - 0.12, 0.0) * 3.0 + maxf(gap - 0.62, 0.0) * 3.0
			if bad < best: best = bad; pick = [n, f * on + r * clampf(side, -0.12, 0.12), right, to, k]
	if pick.is_empty(): return false
	graded = "DRAG-BACK" if m.timing <= 0.85 else "PERFECT DRAG-BACK"; grades += 1; heavy = 0.0; foot = pick[4]; m.brake = false; _set = -1
	m.drag(pick[2], pick[0], pick[3], pick[1]); _pull = -pick[0]; left = -1; drags += 1; count += 1; last = foot; man.plant.kick_in = 9.0; man.plant.sole_foot = foot; return true

## Out of a sprint he first has to take the speed out of the ball and of himself: one soft touch, two short steps, and only then the sole.
func _settle(m: Mover, b: Ball) -> void:
	m.brake = true; m.want = Vector2(sin(m.facing), cos(m.facing)); var c := m.copy(); var n := 0
	while n < 24 and (c.pace > 4.2 or n < 8): c.tick(); n += 1
	b.strike(b.strike_for(c.pos + _front(m) * 0.45, n)); _set = n + 12; left = -1

func _setting(m: Mover, b: Ball) -> bool: # false: he has done it, or thought better of it
	_set -= 1; var wish := _wish()
	if asked != "" or coming or _set <= 0 or not _able(m, wish): _set = -1; m.brake = false; return false
	if m.pace < 4.4 and _sole(m, b, wish, [0, 1], range(9, 17, 2)): return false
	m.want = Vector2(sin(m.facing), cos(m.facing)); m.tick(); b.tick(); _nudge(m, b); man.plant.kick_in = 9.0; return true

const SOFT := 0.84 ## how the ball slows, a tick, under a sole that is coming down on it
func _first(m: Mover, right: bool, n: int, to: float) -> Vector3: var c := m.copy(); c.drag(right, n, to, Vector3.ZERO); return m.velocity() - c.glide

func _dragging(m: Mover, b: Ball) -> void:
	var n := maxi(roundi((Mover.FREE - Mover.PULL) / m.rush / Mover.TICK), 6); was_toe = m.toe(foot)
	if _due >= 0: _due -= 1 # a kick already planned for when he is round comes nearer with every tick
	if _pull < n: m.want = man.want; m.sprint = false # once the ball is away he goes where he sent it, until his next touch
	m.tick(); now_toe = m.toe(foot); _pull += 1; var pl = man.plant; pl.kick_in = 9.0
	if _pull <= 0:
		if _pull > -6: b.vel *= SOFT # it is already slowing under his boot
		b.tick()
		if _pull == 0: _bed = [b.spot]
	elif _pull <= n:
		var f := Vector3(sin(m.way0), 0, cos(m.way0)); var r := Vector3(-f.z, 0, f.x) * (1.0 if foot == 1 else -1.0); var g := Vector3(sin(m.way1), 0, cos(m.way1)); var past := m.pos + f * 0.08 + r * 0.32
		var u := float(_pull) / n; u = u * u * (1.6 - 0.6 * u); var p: Vector3 = (_bed[0] as Vector3).lerp(past, u).lerp(past.lerp(m.pos + g * 0.34 + r * 0.24, u), u); p.y = Ball.R; b.skid = 0.0; b.curl = 0.0; b._hop = 0.0; b._was = b.spot; b.vel = (p - b.spot) / Mover.TICK; b.spot = p
	else: b.tick()
	pl.sole = _pull > -13 and _pull <= n; pl.sole_in = maxf(-_pull, 0.0) * Mover.TICK
	if _pull == n: now_toe = b.spot; was_toe = b.spot; m.want = man.want; _strike(); pl.kick_in = 9.0 # his sole lets it go; no leg swings at it
	elif _pull > n and left > 0:
		left -= 1
		if left == 0: _strike()
	if m.state != "drag": pl.sole = false

## A dead ball: free kick, corner, goal kick, penalty, kick-off. It lies still until he strikes it, and he may touch it only once.
## He stands off it, takes his steps, and the last of them is the kick.
var still := false
var _runs := 0 ## 0 = waits or goes to his place, 1 = is on his way to the ball
var _run_for := 0
const BACK := 2.7
func start_at(b: Ball, to_: float, back := BACK) -> Vector3: # where his run begins: behind the ball and to the side of his other foot
	var h := heading(to_); return Vector3(b.spot.x, 0, b.spot.z) - Vector3(sin(h), 0, cos(h)) * back + Vector3(cos(h), 0, -sin(h)) * (0.3 if able().foot == 1 else -0.3)
func heading(to_: float) -> float: return to_ - (0.4 if able().foot == 1 else -0.4)
func _run_up(m: Mover, b: Ball) -> void:
	b.vel = Vector3.ZERO; b._hop = 0.0; left = -1; man.plant.kick_in = 9.0; m.sprint = false; m.want = Vector2.ZERO; m.calm = false; m.hurry = false; _run_for += 1
	if asked == "":
		_runs = 0; _run_for = 0; if m.state == "idle" or m.state == "turn": _look_there(m, heading(way) if _was_set else m.facing)
	elif to: _lead_at -= 1; if _lead_at < 0: _lead_at = 8; way = _lead(b)[0]
	if asked != "" and _runs == 0: # first to the place from which he can hit it that way
		var at := start_at(b, way, _back); var d := Vector2(at.x - m.pos.x, at.z - m.pos.z); var h := heading(way); var off := absf(wrapf(h - m.facing, -PI, PI))
		if d.length() < (0.9 if _run_for < 50 else 1.3) and off < 0.7 or _run_for > 260: _runs = 1; _run_for = 0
		elif d.length() > 0.7:
			var by := Vector2(b.spot.x - m.pos.x, b.spot.z - m.pos.z); var go := d.normalized(); var along := by.dot(go)
			if along > 0.0 and along < d.length() and absf(go.cross(by)) < 0.8: go = (go + Vector2(-by.y, by.x).normalized() * (1.0 if Vector2(-by.y, by.x).dot(d) > 0.0 else -1.0) * 1.3).normalized() # round the ball, never over it
			m.want = go * clampf(d.length() * 0.4, 0.3, 0.8)
		else: _look_there(m, h)
	if asked != "" and _runs == 1:
		var kind := "kick_side" if asked == "side" else "kick_hard"; var clip := kind + ("" if able().foot == 1 else "_m"); var hit: float = Mover.clips[clip].hit; var at := hit - 0.5; var least := 9.0; var q := 0.0
		while q < hit - 0.36:
			var e := absf(wrapf(m.phase - Mover._meet(clip, q), -0.5, 0.5)) * 2.0 + absf(hit - q - 0.52) * 0.8; if e < least: least = e; at = q
			q += 1.0 / 32.0
		var c := m.copy(); var got := _rehearse(c, [clip, at]); var need: Vector3 = b.spot - got[1]; need.y = 0.0; var on := need.dot(_front(m))
		if m.state in ["move", "run_start"] and (need.length() < 0.16 or on < 0.07 and _run_for > 6 or least < 0.12 and need.length() < 0.26): m.kick(clip, at, _quick(), way); m.slide = need.limit_length(0.8) / m.n; m.tick(); return
		m.want = Vector2(need.x, need.z).normalized() * 0.9
	was_toe = m.toe(0); m.tick(); now_toe = m.toe(0)
var _back := BACK
var _was_set := false
func _look_there(m: Mover, h: float) -> void: if absf(wrapf(h - m.facing, -PI, PI)) > (0.12 if m.state == "turn" else 0.35): m.want = Vector2(sin(h), cos(h)) * 0.2

func _shoot(m: Mover, b: Ball) -> void:
	var hard := asked == "hard"; var lofted := asked == "lob"; var inward := 1.0 if foot == 1 else -1.0; asked = ""; m.calm = false; away = 0.0; last = foot; count += 1; kicks += 1
	if wonder != "": _wonder(m, b); return
	var how := "heel" if "heel" in m.act else "quick side-foot" if "wide" in m.act else "side-foot"; straight = Vector2.ZERO
	if how != "side-foot" and not hard: way += randfn(0.0, 1.0) * (1.0 - 0.8 * m.skill) * (0.055 if how == "heel" else 0.03) # he did not look at it for long
	var c := able(); var near: bool = b.goal != null and b.spot.distance_to(b.goal.position) < 18.0; var weak: float = (1.0 - c.of("weak_foot")) if foot != c.foot else 0.0
	off_balance = clampf(m.strain() + weak * 0.12, 0.0, 1.0); var hurt := off_balance * (1.0 - 0.5 * c.of("balance")); var art := ("finishing" if near else "long_shot") if to == null else ("long_ball" if lofted else "passing")
	var wide := randfn(0.0, 1.0) * (c.spread(art) * (0.2 if to else 1.0) * (1.0 + 0.8 * weak) + 0.11 * hurt); var weight := (1.0 - 0.3 * hurt - 0.12 * weak) * (1.0 + randfn(0.0, 0.05) * (1.0 - c.of(art))); var up := maxf(randfn(0.5, 0.6), 0.0) * 0.16 * hurt # leaning back, he gets under it
	missed = Vector2(b.spot.x - m.spot().x, b.spot.z - m.spot().z).length()
	if to and lofted: # high, to come down just in front of him
		var g: Vector3 = b.spot - to.mind.pos; g.y = 0.0; var miss := 0.3 * (1.0 - 0.7 * m.skill); var p: Vector3 = to.mind.pos + g.normalized() * (0.58 + randfn(0.0, miss)) + g.normalized().cross(Vector3.UP) * (randfn(0.0, miss) + wide * g.length()) + _front(to.mind) * to.mind.pace * ((1.0 if _plain() else clampf(g.length() / 14.0, 0.8, 2.4)) if to.want.length() > 0.12 else 0.2) + Vector3(0, 1.4, 0); var lift := deg_to_rad(randf_range(50.0, 56.0) if _plain() else lerpf(48.0, 31.0, smoothstep(12.0, 38.0, g.length())) + randf_range(-2.0, 3.0)); var hit := b.lob(p, lift, CUT)
		b.kick(atan2(p.x - b.spot.x, p.z - b.spot.z), hit, lift, 0.0, CUT); passed = to; told = "%s foot high pass %d km/h" % ["left" if foot == 0 else "right", roundi(hit * 3.6)]; return
	if to: # weighted so that it reaches him at a pace he can take
		var l := _lead(b); way += clampf(wrapf(l[0] - way, -PI, PI), -0.25, 0.25); var hit: float = (minf(l[1], 12.0) if how == "heel" else l[1]) * weight; b.kick(way + wide, hit, 0.006 + up * 0.1, 0.0); passed = to; told = "%s %s pass %d km/h" % ["left" if foot == 0 else "right", "foot" if how == "side-foot" else how, roundi(hit * 3.6)]; return
	m.flow = 0.9 if hard else 0.5
	if hard and goal_at != null and b.spot.distance_to(goal_at) > 4.0: way += clampf(wrapf(_to_goal(b) - way, -PI, PI), -0.35, 0.35)
	goal_at = null
	if lofted and b.goal and b.end() * sin(way) > 0.6 and absf(b.goal.position.x - b.spot.x) < 26.0 and absf(b.goal.position.x - b.spot.x) > 5.0 and absf(b.spot.z + (b.goal.position.x - b.spot.x) / tan(way)) < 4.2: # a chip: over the goalkeeper, and down under the bar
		var g: float = (b.goal.position.x - b.spot.x) / sin(way); var l := deg_to_rad(lerpf(33.0, 47.0, power)); var hit := b.lob(b.spot + Vector3(0, lerpf(0.6, 1.9, power), g), l, CHIP) * weight
		b.kick(way + wide, hit, l, 0.0, CHIP); told = "%s foot chip %d km/h" % ["left" if foot == 0 else "right", roundi(hit * 3.6)]; return
	if lofted:
		var hit := weight * lerpf(9.0, 21.0, power); var lift := deg_to_rad(lerpf(48.0, 38.0, power)); if not _plain(): hit = minf(hit, sqrt(maxf(_to_line(b.spot, way) * 0.62, 4.0) * 9.8)) # it comes down, and stops, on the pitch
		b.kick(way + wide, hit, lift, 0.0, CUT); told = "%s foot high ball %d km/h" % ["left" if foot == 0 else "right", roundi(hit * 3.6)]; return
	if hard and blast: # everything he has: it leaves low, rises a little, hardly bends, and where it goes is less sure
		blast = false; blew = true; var fast := weight * lerpf(29.0, 36.5, c.of("power")); b.kick(way + wide * 1.5 + randfn(0.0, 0.018), fast, _aim_high(b, fast, clampf(power, 0.1, 0.62), 0.75 * (1.0 - c.of(art)) + 0.6 * hurt, 0.0) + up * 0.6, inward * 0.02, 0.0)
		graded = "POWER SHOT"; grades += 1; told = "%s foot POWER SHOT %d km/h" % ["left" if foot == 0 else "right", roundi(fast * 3.6)] + (", OFF BALANCE" if off_balance > 0.45 else ""); return
	if hard: # full power, and as high as he was told
		var fast := weight * lerpf(20.0, lerpf(27.0, 35.0, c.of("power")), power); var dip := DIP * smoothstep(0.3, 0.8, power) * c.of(art); b.kick(way + wide, fast, _aim_high(b, fast, power, 0.55 * (1.0 - c.of(art)) + 0.5 * hurt, dip) + up * 0.5, inward * 0.06, dip) # meant to go in high, he rolls his foot over it: up, and down again under the bar
		told = "%s foot shot %d km/h" % ["left" if foot == 0 else "right", roundi(fast * 3.6)] + (", OFF BALANCE" if off_balance > 0.45 else ""); return
	if not hard: up *= 0.15 # a pass stays down: his poor balance costs it pace and direction
	var speed := weight * lerpf(6.0, 12.0, power) if how == "heel" else lerpf(8.0, 16.0, power); if not _plain(): speed = minf(speed, Ball.weight(_to_line(b.spot, way) - 1.5, 0.0)) # nobody there: it dies before the line
	b.kick(way + wide, speed, up + deg_to_rad(0.4), inward * 0.12)
	told = "%s foot %s %d km/h" % ["left" if foot == 0 else "right", how, roundi(speed * 3.6)] + (", OFF BALANCE" if off_balance > 0.45 else "")

func able() -> Able: return man.able

## How well his legs and pace fit this moment of a kick recording; smaller is better.
func _fit(m: Mover, clip: String, at: float) -> float:
	var e := 0.0 if prefer < 0 or Mover.clips[clip].foot == prefer else 1.5
	if prefer < 0 and Mover.clips[clip].foot != able().foot: e += 0.45 * (1.0 - able().of("weak_foot")) # he would rather have it on his good foot
	if m.state == "move": e += absf(wrapf(m.phase - Mover._meet(clip, at), -0.5, 0.5)) * 3.0 + absf(m.pace - Mover._at(clip, "pace", at) * 1.15) * 0.15
	return e

## He gets no time to set himself: sprinting when he is told, or half a second gone and still not facing it. Then he hits it as he stands.
## In a match he answers at once: the longer the key is down the less he minds how it looks. 0..1
func _urge() -> float: return clampf((_asked_for + 1) / 7.0, 0.0, 1.0) if not _calmly() else 0.0
func _hasty(m: Mover) -> bool: return asked != "" and not _calmly() and _asked_for > 2 or asked != "" and asked != "lob" and (rushed and _asked_for > 6 or _asked_for > 30 and absf(wrapf(way - m.facing, -PI, PI)) > 0.6)

## The kicks that can send it the way it has to go from how he is facing: straight on he turns his body to it, to the side he opens his leg, behind him he uses his heel.
func _ways(m: Mover) -> Array:
	var o := wrapf(way - m.facing, -PI, PI); var side := "" if o > 0.0 else "_m"; var got := []
	if absf(o) < (1.75 + (0.65 if asked == "hard" else 0.25) * _urge() if _hasty(m) else 1.1): var k := "hard" if asked == "lob" else asked; got.append_array(["kick_" + k, "kick_" + k + "_m"])
	if asked == "side" and (not _turns or not _calmly()) and has.quick and absf(o) > 0.7 and absf(o) < 1.95 and m.state == "move": got.append("kick_wide" + side)
	if asked == "side" and (not _turns or _urge() > 0.3) and has.heel and absf(o) > 1.9 and m.state in (["move"] if _calmly() else ["move", "cut", "idle", "run_start"]) and m.pace < 4.4 + 1.4 * _urge(): got.append_array(["kick_heel", "kick_heel_m"])
	return got

func _best(m: Mover) -> Array:
	var got := []; var least := 9.0
	for clip: String in _ways(m):
		var at := 0.0; var hit: float = Mover.clips[clip].hit
		while at < hit - (WIND if blast else lerpf(0.36, 0.24, _urge())):
			var e := _fit(m, clip, at) + (hit - at) * 1.2; if e < least: least = e; got = [clip, at, least]
			at += 1.0 / 32.0
	return got

const WIND := 0.36 ## how much of the recorded swing a power shot needs
func _quick() -> float: return 1.16 if blast else lerpf(1.08, 1.3, power) if _calmly() else 1.32

## Runs a kick ahead: [ticks, where the ball has to be].
func _rehearse(m: Mover, k: Array) -> Array:
	m.kick(k[0], k[1], _quick(), way); var i := 0
	while not m.struck and i < 90: m.tick(); i += 1
	return [i, m.spot()]

## Can he step straight into the kick with the ball rolling as it is?
var goal_at = null ## in a match: the very spot on the goal line he is aiming at (the ball and he move on before he strikes)
func _to_goal(b: Ball) -> float: return atan2(goal_at.x - b.spot.x, goal_at.z - b.spot.z)
var still_on := Callable() ## in a match: can the pass he is about to strike still get through?
func _open() -> bool: return asked != "side" or to == null or not still_on.is_valid() or still_on.call(man, to)
func _snap(m: Mover, b: Ball) -> bool:
	_snap_at = 3 if _calmly() else 2; if m.state != "move" and not (not _calmly() and m.state in ["cut", "run_start", "run_stop", "idle", "turn"]): return false
	var k := _best(m); if k.is_empty() or k[2] > ((2.8 + 1.7 * _urge() if not _calmly() else 2.0) if _hasty(m) else 1.45): return false
	var c := m.copy(); var r := _rehearse(c, k); var p := b.spot; var v := b.vel; var g := 0.0 if _calmly() else b.skid # just touched, it still skids and slows down more
	for i in int(r[0]): v = v.normalized() * Ball._slow(v.length(), g); g -= 3.5 * Ball.SLIDE * Mover.TICK; p += v * Mover.TICK
	var need: Vector3 = p - r[1]; need.y = 0.0; if need.length() > ((0.52 + (0.42 if asked == "hard" else 0.3) * _urge() if not _calmly() else 0.42) if _hasty(m) else 0.32): return false
	if not _open(): return false
	m.kick(k[0], k[1], _quick(), way); m.slide = need / m.n; left = -1; return true

## In the run-up his last steps go where the ball is going, a hand's breadth longer or shorter: he does not swing at the place where it was meant to be.
func _home_in(m: Mover, b: Ball) -> void:
	var c := m.copy(); var p := b.spot; var v := b.vel; var n := m.run_up; var k := 0; var g := b.skid
	while not c.struck and k < 90: c.tick(); v = v.normalized() * Ball._slow(v.length(), g); g -= 3.5 * Ball.SLIDE * Mover.TICK; p += v * Mover.TICK; k += 1
	var off := p - c.spot(); off.y = 0.0; if off.length() > 0.08: m.slide += off.normalized() * minf((off.length() - 0.05) / n, 1.5 * Mover.TICK)

## At a touch: he pushes the ball to where the kick will find it, by a way on which his standing foot does not tread on it.
func _line_up(b: Ball) -> bool:
	var m: Mover = man.mind.copy(); var all := []; var boots := [PackedVector3Array(), PackedVector3Array()]
	for j in 26:
		var k := _best(m) if m.state == "move" else []
		if not k.is_empty(): all.append([k[2] + j * (0.03 if _calmly() else 0.07), k, j, m.copy()])
		m.tick(); boots[0].append(m.toe(0)); boots[1].append(m.toe(1))
	if all.is_empty(): return false
	all.sort_custom(func(x, y): return x[0] < y[0]); var least := 99.0; var pick := []; var push := Vector3.ZERO
	for o: Array in all.slice(0, 8):
		if o[0] > least: break
		var m2: Mover = o[3]; var k: Array = o[1]; var path := [boots[0].slice(0, o[2]), boots[1].slice(0, o[2])]; m2.kick(k[0], k[1], _quick(), way); var n := 0
		while not m2.struck and n < 90: m2.tick(); n += 1; path[0].append(m2.toe(0)); path[1].append(m2.toe(1))
		var f: int = Mover.clips[k[0]].foot; var v := b.strike_for(m2.spot(), o[2] + n); var e: float = o[0]; var p := b.spot; var skid := (v - b.vel).length() * 0.5; var u := v
		if not _calmly(): # never a set-up touch that he then has to chase
			e += maxf(v.length() - m.pace - 0.8, 0.0) * 0.6
			if v.length() > m.pace + 2.6: continue
			var from_boot := b.spot - now_toe; from_boot.y = 0.0; if from_boot.length() > 0.03 and from_boot.length() < 0.35 and v.length() > 0.5 and v.normalized().dot(from_boot.normalized()) < 0.15: continue # not through the boot that gives it: it would come back off it
		for i in path[0].size():
			u = u.normalized() * Ball._slow(u.length(), skid); skid -= 3.5 * Ball.SLIDE * Mover.TICK; p += u * Mover.TICK
			if i < 4: continue
			for q in 2:
				if q == f and i > path[0].size() - 10: continue
				var d: Vector3 = path[q][i] - p; if d.y < 0.14: e += maxf(0.21 - Vector2(d.x, d.z).length(), 0.0) * 1.5
		if e < least: least = e; pick = [k[0], k[1], _quick(), o[2]]; push = v
	if pick.is_empty(): return false
	_next = pick; _due = pick[3]; b.strike(push); return true

var missed_it := 0
## If he starts this kick now, how far from his boot will the ball be when he strikes?
func _wide_of(m: Mover, b: Ball) -> float:
	var c := m.copy(); c.kick(_next[0], _next[1], _next[2], way); var p := b.spot; var v := b.vel; var s := b.skid
	for i in 45:
		c.tick(); v = v.normalized() * Ball._slow(v.length(), s); s -= 3.5 * Ball.SLIDE * Mover.TICK; p += Vector3(v.x, 0, v.z) * Mover.TICK
		if c.struck: return Vector2(p.x - c.spot().x, p.z - c.spot().z).length()
	return 0.0
## Is his boot, as it is drawn, at the ball?
func _there() -> bool:
	if _plain() or foot < 0 or man.state in ["step", "roll", "drag"]: return true
	var step := now_toe - was_toe; var at: Vector3 = man.plant.toes[foot]; var p: Vector3 = man.ball.spot; var d := 9.0
	for k in [0.0, 1.0, 2.0]: var e: Vector3 = p - at - step * k; d = minf(d, Vector2(e.x, e.z).length())
	return d < 0.30 and (p - man.mind.pos).dot(_front(man.mind)) > -0.12 # and never one that is behind him

const WALKS := 0.8
const JOGS := 0.8
const SPRINTS := -0.15 ## at a sprint he dares less: it must stay his to turn with
func _strike() -> void:
	if Vector2(now_toe.x - man.ball.spot.x, now_toe.z - man.ball.spot.z).length() > 0.8: left = -1; return # something stopped it (the net, the edge): no touch without a boot, he has to go back for it
	if why != "roll" and not _there(): left = -1; missed_it += 1; man.mind.hurry = false; man.plant.kick_in = 9.0; _look_at = 0; return # he has turned or changed his step since he planned it: the ball rolls on until a boot is really at it
	var b: Ball = man.ball; last = foot; count += 1; left = -1; man.mind.hurry = false; man.plant.kick_in = 0.0; man.mind.want = _wish(); man.mind.sprint = man.sprint and asked == "" and next == ""; _was_want = man.mind.want; _was_sprint = man.mind.sprint; man.mind.calm = asked != "" or next != ""
	if asked != "" and (not _calmly() and _snap(man.mind, b) or _line_up(b)): return
	if next != "" and _begin(man.mind, b): return
	if asked == "" and next == "" and man.mind.pace > 4.6 and has.drag_sprint and _able(man.mind, _wish()): _settle(man.mind, b); return
	var off_boot: Vector3 = b.spot - now_toe - man.plant.kick_off; off_boot.y = 0.0; off_boot = off_boot.normalized() * smoothstep(0.02, 0.1, off_boot.length()) # a ball leaves the side of the boot it lies on; it cannot go through it
	var m: Mover = man.mind.copy(); var from := m.facing; var aim := atan2(m.want.x, m.want.y) if m.want.length() > 0.12 else m.facing; var bend := absf(wrapf(aim - m.facing, -PI, PI)); var stop := m.want.length() <= 0.12
	if bend > 1.9 and m.pace < 1.3 and not stop and why != "roll": # he wants to go back the way he came: first he rolls it round to his side
		var a := from + signf(wrapf(aim - from, -PI, PI)) * 1.45; for i in 26: m.tick()
		var p := m.pos + Vector3(sin(a), 0, cos(a)) * 0.5; var f := 0 if m.toe(0).distance_to(p) < m.toe(1).distance_to(p) else 1; b.strike(b.strike_for(p, 26)); _plan(26, f, m.toe(f), p, "roll"); return
	if bend < 0.3: man.mind.timing = 0.0; m.timing = 0.0; heavy = 0.0
	var swing := (now_toe - was_toe) / Mover.TICK # the ball has to leave faster than the boot that struck it, or he would tread on it
	var guard := shield() if not _calmly() and asked == "" and next == "" else 0.0
	var need := _need(); var often := 0.36 + 0.4 * heavy if stop or next != "" or bend > 0.3 else (lerpf(0.5, 1.0 - 0.45 * m.skill if m.pace < 4.6 else 0.85, clampf((m.pace - 2.0) / 2.2, 0.0, 1.0)) + (0.66 - 0.26 * m.skill) * smoothstep(4.3, 5.6, m.pace)) * (randf_range(0.72, 1.32) if m.pace > 2.4 else 1.0)
	b.live = 0.5 if _calmly() else Ball.SPINLESS
	var bends := 0.3 if _calmly() else 0.55
	if not _calmly() and not stop and next == "" and bend < 1.2: # he pushes it on and runs after it: three steps between his touches, four when he sprints; in a turn and with somebody at him he keeps it short
		often = lerpf((lerpf(WALKS, JOGS - 0.1 * m.skill, clampf((m.pace - 1.6) / 2.4, 0.0, 1.0)) + SPRINTS * (1.0 - 0.4 * m.skill) * smoothstep(4.3, 5.6, m.pace)) * randf_range(0.85, 1.2) * lerpf(1.0, 0.68, shield()), 0.36, smoothstep(0.3, 1.1, bend))
	var other := randf() < 0.4 and m.pace > 2.4; var best := 9.0; var pick := []; var boots := PackedVector3Array()
	for i in 125:
		m.tick(); var s := (i + 1) * Mover.TICK; if i % 3 == 0: boots.append(m.toe(0)); boots.append(m.toe(1))
		if stop and m.state == "idle" and m.pace < 0.3: # the last touch: it rolls out in front of him and stops there
			var p := m.pos + _front(m) * (0.42 + m.pace * 0.15); var d := Vector3(p.x - b.spot.x, 0, p.z - b.spot.z); var v := sqrt(2.0 * Ball.ROLL * d.length()) * 1.08; var e := _through(boots, b.spot, p, int(v / Ball.ROLL * 60.0)) + maxf(v - 1.7, 0.0) * 2.0
			if e < best or pick.is_empty(): pick = [-1, -1, Vector3.ZERO, p, d.normalized() * v]
			break
		if m.tap < 0 or s < 0.2: continue
		var at := m.toe(m.tap); var p := at + _front(m) * FRONT; var go := Vector3(p.x - b.spot.x, 0, p.z - b.spot.z)
		var e := absf(s - often) * (1.0 if _calmly() else 1.8) + _through(boots, b.spot, p, i + 1) + (0.08 if m.tap == 0 else 0.0) + (0.5 if other and m.tap == last and bend < bends else 0.0) + ((0.05 if bend > 0.9 and not _calmly() else 0.4) if m.state == "cut" else 0.0) + (0.8 if need >= 0 and m.tap != need else 0.0) + maxf(go.length() / s - 7.5, 0.0) + maxf(minf(swing.dot(go.normalized()), 4.0 if m.pace < 2.5 else 0.0) - go.length() / s - 0.5 * s - 0.4, 0.0) * 1.5 + absf(wrapf(m.facing - aim, -PI, PI)) * 0.25 + (absf(wrapf(atan2(go.x, go.z) - aim, -PI, PI)) * 0.15 if bend > bends and not _calmly() else 0.0) + (absf(s - often) * 2.0 if bend > bends and not _calmly() else 0.0) + (maxf(go.length() / s - m.pace - 1.8, 0.0) * 0.15 if not _calmly() else 0.0) + maxf(-0.1 - off_boot.dot(go.normalized()), 0.0) * 2.0
		if guard > 0.0: e += maxf(Vector2(p.x - m.pos.x, p.z - m.pos.z).dot(foe.normalized()) + 0.06, 0.0) * 1.6 * guard # on the foot away from him
		if e < best: best = e; pick = [i + 1, m.tap, at, p]
		if s > often + 0.3 and best < (0.4 if _calmly() else 0.6): break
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
## In a match the stick is obeyed at once, not at his next touch: he turns now, and the first boot that can get at the ball sends it the new way.
func _turn_now(m: Mover, b: Ball, wish: Vector2, fast: bool) -> bool:
	if left < 4 or wish.length() <= 0.12 or absf(wrapf(atan2(wish.x, wish.y) - m.facing, -PI, PI)) < 0.3: return false
	_look_at = 3; var c := m.copy(); c.want = wish; c.sprint = fast; var p := b.spot; var v := b.vel; var got := []; var least := 0.46; var old := [c.toe(0), c.toe(1)]; var g_ := b.skid
	for i in 14:
		c.tick(); v = v.normalized() * Ball._slow(v.length(), g_); g_ -= 3.5 * Ball.SLIDE * Mover.TICK; p += v * Mover.TICK
		for f in 2:
			var at := c.toe(f); var goes: float = (at - old[f]).length() / Mover.TICK; old[f] = at
			if i < 3 or goes < 2.0: continue # the foot he stands on stays where it is: only the one in the air can get there
			var need := p - (at + _front(c) * FRONT); need.y = 0.0
			if need.length() > 0.12 + i * 0.04: continue # how far a leg can still come out in that time
			var e := need.length() + i * 0.018 + at.y * 0.3 + (0.0 if c.tap == f else 0.06)
			if e < least: least = e; got = [i + 1, f, at, p]
	if got.is_empty(): return false
	m.want = wish; m.sprint = fast; _was_want = wish; _was_sprint = fast; _plan(got[0], got[1], got[2], got[3], "turn"); return true

func _sooner() -> void:
	var m: Mover = man.mind.copy(); var b: Ball = man.ball; var p := b.spot; var v := b.vel; var g_ := b.skid
	for i in left - 1:
		m.tick(); v = v.normalized() * Ball._slow(v.length(), g_); g_ -= 3.5 * Ball.SLIDE * Mover.TICK; p += v * Mover.TICK
		if m.tap >= 0 and (_need() < 0 or m.tap == _need()) and i >= (4 if not _calmly() else 5 if m.skill > 0.7 else 7):
			var at := m.toe(m.tap); var need := p - (at + _front(m) * FRONT); need.y = 0.0
			if need.length() < (0.25 + 0.09 * m.skill if _calmly() else 0.34 + 0.08 * m.skill): _plan(i + 1, m.tap, at, p, "sooner"); return

## A man with the ball at his feet does not run past it. How fast he may go follows from where it is: full speed while it is well in front, no quicker than the ball once it is under him.
func _mind(m: Mover, p: Vector3, v: Vector3) -> void:
	m.cap = 99.0; var f := _front(m); var d := Vector3(p.x - m.pos.x, 0, p.z - m.pos.z); var on := d.dot(f); if d.length() > 4.5: return
	var w := Vector3(m.want.x, 0, m.want.y); var goes := w.normalized().dot(d) if w.length() > 0.12 else on
	if left >= 0 and why in ["stride", "turn", "roll"] and (on > -0.05 or goes > 0.1): return # it is on its way to where his boot will be
	m.cap = maxf(v.dot(f) - 1.3, 1.2) + sqrt(18.0 * maxf(on - 0.22, 0.0))

## Will the boot he has planned with really get there? He has turned since, somebody has leant on him, or the ball has come off a leg.
var _asks := 0
var _path := [] ## where he and the ball should be in every tick until then, as last worked out: while they are, nothing needs to be worked out again
var _road_ := Vector2.INF
func _still_on(m: Mover, b: Ball) -> bool:
	_asks -= 1; if _asks > 0 or left < 4: return true
	_asks = 4; if _road_ == m.want and left < _path.size() and (_path[left][0] as Vector3).distance_squared_to(m.pos) < 0.0121 and (_path[left][1] as Vector3).distance_squared_to(Vector3(b.spot.x, 0, b.spot.z)) < 0.0121: return true
	var c := m.copy(); var p := b.spot; var v := b.vel; var g_ := b.skid; _road_ = m.want; _path.resize(left + 1)
	for i in left: _path[left - i] = [c.pos, Vector3(p.x, 0, p.z)]; _mind(c, p, v); c.tick(); v = v.normalized() * Ball._slow(v.length(), g_); g_ -= 3.5 * Ball.SLIDE * Mover.TICK; p += v * Mover.TICK
	_path[0] = [c.pos, Vector3(p.x, 0, p.z)]; var w := p - c.toe(foot); w.y = 0.0; if w.length() > 0.42 or (p - c.pos).dot(_front(c)) < -0.1: _road_ = Vector2.INF; return false
	toe = c.toe(foot); spot = Vector3(p.x, Ball.R, p.z); return true

## The ball lies under him or just behind him. He does not run on, and he does not go round it: the nearer foot goes onto it and takes it with him, to where he will be half a second from now.
var _pulls := 0
var _rests := 0
func _gather(m: Mover, b: Ball) -> bool:
	if _rests > 0 or asked != "" or next != "" or b.spot.y > 0.2 or not m.state in ["idle", "rest", "move", "turn", "run_start", "run_stop", "cut"]: return false
	var d := b.spot - m.pos; d.y = 0.0; var v := b.vel - m.velocity(); v.y = 0.0; if d.length() > 0.8 or v.length() > 4.2: return false
	var w := _wish(); var goes := up_(w.normalized()) if w.length() > 0.12 else _front(m)
	if d.dot(_front(m)) > 0.16 and (d.dot(goes) > 0.0 or left >= 0): return false
	_pulls = clampi(roundi(4.0 + d.length() * 6.0), 5, 8); var at := d + v * _pulls * Mover.TICK; if at.length() > 0.95: return false
	foot = 0 if at.dot(Vector3(cos(m.facing), 0, -sin(m.facing))) > 0.0 else 1; _lean = at.normalized() * clampf(at.length() - 0.5, 0.0, 0.3) / _pulls; man.plant.trap_foot = foot; man.plant.trap_on = true; left = -1; return true

func _gathering(m: Mover, b: Ball) -> void:
	var w := _wish(); m.want = w * 0.75 if w.length() > 0.12 else w; m.sprint = false; m.cap = 3.0; m.tick(); m.pos += _lean; b.tick(); _pulls -= 1; man.plant.kick_in = 9.0
	var p := b.spot + Vector3(b.vel.x, 0, b.vel.z) * _pulls * Mover.TICK; man.plant.trap_at = Vector3(p.x, 0, p.z) + (m.pos - p).normalized() * 0.1; man.plant.trap_at.y = 0.0
	if _pulls > 0: return
	man.plant.trap_on = false; _rests = 24; left = -1; _look_at = 6; if Vector2(b.spot.x - m.pos.x, b.spot.z - m.pos.z).length() > 1.05 or b.spot.y > 0.3: return # somebody was quicker
	last = foot; count += 1; b.skid = 0.0; b.curl = 0.0; b._hop = 0.0; m.want = w; m.sprint = man.sprint; _was_want = w; _was_sprint = man.sprint; m.cap = 99.0; _go = w
	var c := m.copy(); var k := 24
	for i in k: c.tick()
	var on := c.pos + _front(c) * (0.42 + 0.05 * c.pace) + Vector3(cos(c.facing), 0, -sin(c.facing)) * (0.1 if foot == 0 else -0.1); var hit := b.strike_for(on, k); hit.y = 0.0; b.vel = hit.limit_length(clampf(c.pace + 0.8, 2.5, 7.0)) # no faster than he comes out of his turn, or he would have to run after it

## No touch planned: find the first moment a boot can get to the ball on the way he wants to go; failing that, turn to it and fetch it.
func _chase() -> void:
	var m: Mover = man.mind; var b: Ball = man.ball; var gap := Vector3(b.spot.x - m.pos.x, 0, b.spot.z - m.pos.z); var pushing: bool = _wish().length() > 0.12
	if not pushing and gap.length() < 0.9: return
	if not _calmly() and _gather(m, b): return
	lost += 1; var near := gap.length() < 1.0 and pushing
	if not _calmly() and near and gap.length() > 0.7 and b.vel.dot(gap) > 0.0 and Vector2(b.vel.x, b.vel.z).length() > 2.5 and absf(Vector2(b.vel.x, b.vel.z).angle_to(_wish())) > 0.9: near = false
	var lead := gap + b.vel * 0.4; var side := absf(wrapf(atan2(lead.x, lead.z) - m.facing, -PI, PI)); var fetch := Vector2(lead.x, lead.z).normalized() * (0.35 if side > 0.6 and gap.length() < (1.6 if _calmly() else 2.6) else clampf(gap.length() / 1.5, 0.45, 1.0))
	if _look_at > 0: m.want = _go; m.sprint = (m.sprint and near or gap.length() > 2.6 or not _calmly() and gap.length() > 1.3 and (man.sprint or man.keen_ or b.vel.length() > 3.6)) and (_calmly() or side < 0.7); return
	_look_at = 3; _turn = not _turn; _go = _wish() if near and _turn and not (asked == "hard" and not _calmly() and gap.length() > 0.55) and (_calmly() or gap.length() < 0.75) else fetch; m.want = _go; m.sprint = (m.sprint and near or gap.length() > 2.6 or not _calmly() and gap.length() > 1.3 and (man.sprint or man.keen_ or b.vel.length() > 3.6)) and (_calmly() or side < 0.7)
	if not _calmly() and side > 1.3 and m.pace > 2.2 and not (near and _turn): _go = Vector2(lead.x, lead.z).normalized() * 0.65; m.want = _go; m.sprint = false # it has got behind him: one hard step and round, no wide bow
	var c := m.copy(); var p := b.spot; var v := b.vel; var g_ := b.skid; var least := 9.0; var got := []; var quick_: bool = not _calmly() and v.length() > 2.2; var late := 0.0 if _calmly() else 0.012; var arm := 0.6 if quick_ else 0.42 # in a match he stretches for a ball that runs across him
	for i in 60:
		if not _calmly(): _mind(c, p, v)
		c.tick(); v = v.normalized() * Ball._slow(v.length(), g_); g_ -= 3.5 * Ball.SLIDE * Mover.TICK; p += v * Mover.TICK
		if i < (6 if _calmly() else 4): continue
		for k in 2:
			var at := c.toe(k); var d := Vector2(p.x - at.x, p.z - at.z).length()
			if d < arm and (at.y > 0.03 or c.pace < 1.0 or quick_) and (p - at).dot(_front(c)) > (-0.15 if quick_ else 0.12 if c.state != "turn" else -1.0) and absf(d - FRONT) + late * i < least: least = absf(d - FRONT) + late * i; got = [i + 1, k, at, p]
		if c.tap >= 0: # best of all is the end of a step: the boot is slowing there and the ball runs clear of it
			var at := c.toe(c.tap); var w := p - at; w.y = 0.0; if w.length() < 0.4 and w.dot(_front(c)) > 0.12 and (_calmly() or got.is_empty() or i < got[0] + 9): got = [i + 1, c.tap, at, p]; break
		if not got.is_empty() and i > got[0] + 20: break
	if got.is_empty(): _go = fetch; m.want = fetch
	else: _plan(got[0], got[1], got[2], got[3], "reach")

func _aim() -> void: # moves the swinging boot onto the ball, from the side it has to be struck
	var pl = man.plant; if left < 0: pl.kick_in -= Mover.TICK; return
	if left > 13: pl.kick_in = 9.0; return
	var f := _front(man.mind); var to: Vector3 = Vector3(_wish().x, 0, _wish().y) if _wish().length() > 0.12 else f; var u := (f * 1.2 + to.normalized() * 0.8).normalized()
	var m: Mover = man.mind; var next_at := m.pos + f * m.pace * left * Mover.TICK + to.normalized() * (0.45 + m.pace * 0.45); var go := Vector3(next_at.x - spot.x, 0, next_at.z - spot.z); var off_line := absf(go.cross(f).y) / maxf(go.length(), 0.01)
	u = u.lerp(go.normalized(), smoothstep(0.35, 0.75, off_line)).normalized() # a ball beside him is brought in from its far side
	pl.kick = foot; pl.kick_in = left * Mover.TICK; pl.kick_off = (spot - u * FRONT - toe).limit_length(lerpf(0.36, 0.24, clampf((m.pace - 1.8) / 1.5, 0.0, 1.0))); pl.kick_off.y = clampf(0.085 - toe.y, -0.06, 0.08)

## Where to send a pass and how hard: [direction, speed, seconds]. A man on the move gets it in front of him.
var into = null ## a pass behind their line: the place where his mate is to meet it, and not his feet
## A point he may play to: on the pitch, with a little to spare. Alone in training any point will do.
func _inside(p: Vector3) -> Vector3: return p if _plain() else Vector3(clampf(p.x, -50.0, 50.0), p.y, clampf(p.z, -32.0, 32.0))
## How far it is from the ball to the line, that way.
func _to_line(p: Vector3, w: float) -> float: var x := sin(w); var z := cos(w); return maxf(minf((52.5 - signf(x) * p.x) / maxf(absf(x), 0.001), (34.0 - signf(z) * p.z) / maxf(absf(z), 0.001)), 2.0)
static var FIRM := Vector2(5.4, 8.0) ## m/s a pass still has when it comes to his mate's foot in a match: a soft one brings him, and everybody else, back to the man who played it
func _lead(b: Ball) -> Array:
	if into != null:
		var g: Vector3 = into - b.spot; g.y = 0.0; var d := maxf(g.length(), 1.0); var need := Vector2(into.x - to.position.x, into.z - to.position.z).length() / 5.4 + 0.2; var on := 4.0
		while on < 6.0 and d / ((Ball.weight(d, on) * 0.9 + on) * 0.5) > need: on += 0.5 # the ball and the man come there together: a long one is hit harder
		return [atan2(g.x, g.z), clampf(Ball.weight(d, on), 6.0, 24.0), 0.5]
	var m: Mover = to.mind; var run := _front(m) * (m.pace if to.want.length() > 0.12 or m.pace > 2.5 else 0.0); var arrive := (lerpf(FIRM.x, FIRM.y, power) if man.brisk else lerpf(3.4, 6.5, power)) if _plain() else lerpf(6.5, 9.0, power); var late := 0.5; var gap := Vector3.ZERO; var v := 0.0
	for i in 3:
		gap = _inside(m.pos + run * minf(late, 1.6 if _plain() else 0.9)) - b.spot; gap.y = 0.0; var d := maxf(gap.length() - CATCH, 1.0); v = Ball.weight(d, arrive); late = d / ((v * 0.9 + arrive) * 0.5) + (0.25 if asked != "" else 0.0)
	return [atan2(gap.x, gap.z), clampf(v, 4.0, 19.0 if _plain() else 25.0), late]

func expect() -> void:
	reset(); _again = 0; coming = true; lost = 0; var b: Ball = man.ball; high = b.spot.y > 0.5 or b._hop > 2.0
	if high:
		_air = b.flight(260); _air_at = 0; _top = 0
		while _air[_top + 1].y > _air[_top].y: _top += 1
		_took = -1; _no = {}; _then = early; _judge()
	early = []

# a high ball
var high := false ## the ball that is coming to him is in the air
var early := [] ## a shot he was told to take before it was even played
var _air: PackedVector3Array = [] ## its whole flight: he judges it as soon as it is hit
var _air_at := 0
var _top := 0 ## when it is highest
var _took := -1 ## ticks since it came down on his thigh
var _no := {} ## moves he can no longer get to
const QUICK := {"thigh": 1.0, "chest": 1.18, "head": 1.12, "nod": 1.1, "volley": 1.0, "bike": 1.12}
const FAR := {"thigh": 0.42, "chest": 0.45, "head": 0.42, "nod": 0.6, "volley": 0.55, "bike": 0.75} ## how far he can still shift while he goes up for it

## The moments of its flight at which it is at the height of his thigh, his chest, his forehead; and what he feels like doing.
var _when := {}
var _taste := {}
var _kind := "" ## what he has made up his mind to do with it
var _used := ""
func _judge() -> void:
	_when = {}; _taste = {}; _kind = ""
	for k: String in FAR:
		var h: float = Mover.clips[k].spot[1]; var l := []; var was := 9.0
		for i in range(1, _air.size()):
			var e := absf(_air[i].y - h - 0.02)
			if e < 0.08: l.append(i)
			if i > _top and _air[i].y < 0.2: break # after that it bounces: he will see
		_when[k] = l; _taste[k] = randf_range(0.0, 0.5) + (0.25 if k == _used else 0.0) + (0.2 if k == "thigh" else (-1.3 if man.ball.goal and man.ball.goal.position.distance_to(man.position) > 11.0 else -0.3) if k == "volley" else 0.0) # from further out a header is no shot

## Where he has to be for it: [ticks, clip, gap, face, foot], or [] if there is no such moment left.
func _meet_it(m: Mover, kind: String, aim) -> Array:
	var need := roundi(Mover.clips[kind].hit / QUICK[kind] / Mover.TICK); var got := []; var least := 99.0
	for i: int in _when[kind]:
		var ticks := i + 1 - _air_at
		if ticks <= need - 5 or i >= _air.size(): continue
		var came := _air[i] - _air[i - 1]; var meet := atan2(-came.x, -came.z) if Vector2(came.x, came.z).length() > 0.02 else m.facing
		if _grand: meet = way + (PI if kind == "bike" else 0.0)
		for s in 2:
			if prefer >= 0 and s != prefer and kind in ["thigh", "bike", "volley"] and not _grand: continue
			var k := kind + ("" if s == 1 else "_m"); var f := meet
			if kind == "bike": f = meet + clampf(wrapf(way - Mover.clips[k].aim - meet, -PI, PI), -0.6, 0.6)
			elif kind == "volley" and aim != null: f = meet + clampf(wrapf(aim - Mover.clips[k].aim - meet, -PI, PI), -1.35, 1.35)
			elif aim != null: f = meet + clampf(wrapf(aim - meet, -PI, PI), -1.0, 1.0)
			var a: Array = Mover.clips[k].spot; var g := _air[i] - Basis(Vector3.UP, f) * Vector3(a[0] + Mover._at(k, "side", Mover.clips[k].hit), 0, a[2] + Mover._at(k, "road", Mover.clips[k].hit)) - m.pos; g.y = 0.0
			var late := maxf(g.length() - 0.35 - maxf((ticks - need) * Mover.TICK - (0.12 if m.pace < 0.8 else 0.0), 0.0) * (2.4 if m.pace < 0.8 else 3.6), 0.0); var e := g.length() + 3.0 * late + (0.12 if s == 0 else 0.0)
			if e < least: least = e; got = [ticks, k, g, f, s, need, i, e]
	return got

## Judges the flight, gets there, and takes it on his thigh, chest or forehead, whichever is nearest to hand; heads it on if he is told to pass or shoot,
## or strikes it over his own head if he is told to shoot and the goal is behind him.
func _under_it(m: Mover, b: Ball) -> void:
	man.plant.kick_in = 9.0; m.sprint = false; m.want = Vector2.ZERO; left = -1
	if m.state in ["thigh", "chest", "head", "nod", "volley", "bike"]:
		if _took >= 0: m.want = man.want
		m.tick(); b.tick(); _air_at += 1
		if m.struck: _used = m.state
		if m.struck and m.state == "bike": _overhead(m, b)
		elif m.struck and m.state == "volley": _volley(m, b)
		elif m.struck and (m.state == "nod" or m.state == "head" and _on_with_it()): _head_on(m, b)
		elif m.struck:
			var out := _front(m); if man.want.length() > 0.3: out = out.rotated(Vector3.UP, clampf(wrapf(atan2(man.want.x, man.want.y) - m.facing, -PI, PI), -1.2, 1.2)) # he turns it the way he wants to go
			b.spot.y = lerpf(b.spot.y, Mover.clips[m.act].spot[1], 0.8); b.vel = out * ({"thigh": 0.5, "chest": 0.85, "head": 0.9}[m.state] + (0.6 if man.want.length() > 0.3 else 0.0)); b._hop = {"thigh": 0.55, "chest": 0.1, "head": 1.3}[m.state]; b.skid = 0.0; b.curl = 0.0; _took = 0; traps += 1; last = foot; count += 1; graded = {"thigh": "THIGH CONTROL", "chest": "CHEST CONTROL", "head": "HEAD CONTROL"}[m.state]; grades += 1
		elif _took >= 0:
			_took += 1
			if b.spot.y < Ball.R + 0.02: b._hop = minf(b._hop, 0.7); b.vel *= 0.6; _done() # and his foot takes the bounce out of it
		return
	if _took >= 0:
		if b.spot.y > 0.3 and _took < 80: _took += 1; m.want = man.want * 0.4; m.tick(); b.tick(); return
		_took = -1; b._hop = minf(b._hop, 0.7); _done(); return
	var aim = _heading(m)
	if man.says and _air_at < _air.size(): # his owner sends him away from where it comes down, and there is still time
		var n := maxi(_air_at, _top); while n < _air.size() - 1 and _air[n].y > 1.2: n += 1
		var o := Vector2(_air[n].x - m.pos.x, _air[n].z - m.pos.z); if (n - _air_at) * Mover.TICK > 0.5 and o.length() > 0.9 and o.dot(man.want) < 0.0: man.lets = true; m.want = man.want; m.sprint = man.sprint; m.tick(); b.tick(); _air_at += 1; return
	if _kind == "" or _no.has(_kind) or _told_was != _then.size() or _air_at % 9 == 0 and m.state != "gk_side":
		_told_was = _then.size(); _kind = _choose(m, aim)
	if _kind != "":
		var g := _meet_it(m, _kind, aim if _kind in ["nod", "head", "volley"] and _on_with_it() else null)
		if g.is_empty(): _no[_kind] = true
		else:
			var ticks: int = g[0]; var clip: String = g[1]; var gap: Vector3 = g[2]; var face: float = g[3]; var need: int = g[5]
			if ticks <= need: # now
				var h := m.copy(); h.air(clip, ticks, face, Vector3.ZERO)
				for k in ticks: h.tick()
				var a: Array = Mover.clips[clip].spot; var on := _air[g[6]] - h.pos - Basis(Vector3.UP, h.facing) * Vector3(a[0], 0, a[2]); on.y = 0.0
				if OS.has_environment("DBG") and on.length() >= FAR[_kind]: print("NO ", _kind, " on ", on.length(), " ", m.state, " pace ", m.pace, " gap ", gap.length())
				if on.length() < FAR[_kind] and absf(wrapf(face - m.facing, -PI, PI)) < 1.3 and m.state in ["idle", "rest", "move", "turn", "run_stop", "run_start", "cut", "gk_side"]: foot = g[4]; _land = on; m.air(clip, ticks, face, on); _under_it(m, b); return
				_no[_kind] = true
			else:
				var free := maxf((ticks - need) * Mover.TICK, 0.05); var d := Vector2(gap.x, gap.z); var back := absf(wrapf(atan2(d.x, d.y) - m.facing, -PI, PI)) > 1.9
				var own := Vector3(cos(m.facing), 0, -sin(m.facing)).dot(gap); var on_ := _front(m).dot(gap)
				var sees: bool = absf(wrapf(face - m.facing, -PI, PI)) < (1.6 if _kind == "volley" else 1.0) and d.length() < 2.8 and m.pace < 2.4 and (man.want.length() < 0.3 or free < 0.9)
				if m.back or sees and on_ < -0.3 and -on_ >= absf(own) and m.state in ["idle", "rest", "move"]: # backwards, his eyes on the ball
					if not m.back: m.back = true; m.pace = 0.3; if m.state != "move": m.running = false; m.move_from(0.25, 0.28)
					m.want = -Vector2(sin(m.facing), cos(m.facing)) * _push(clampf(-on_ / maxf(free, 0.2), 0.6, 2.2)) if on_ < -0.12 else Vector2.ZERO; m.facing += clampf(wrapf(face - m.facing, -PI, PI) * 0.1, -2.0 * Mover.TICK, 2.0 * Mover.TICK)
				elif m.state == "gk_side" or sees and m.state in ["idle", "rest"] and absf(own) > 0.3: # a step or two to the side, his eyes on the ball
					_beside(m, own, free); m.facing += clampf(wrapf(face - m.facing, -PI, PI) * 0.1, -2.5 * Mover.TICK, 2.5 * Mover.TICK)
				elif _calmly() and man.want.length() > 0.3 and (free > 0.9 and man.want.normalized().dot(d.normalized()) < 0.5 or d.length() > free * 5.5 + 0.6): m.want = man.want; m.sprint = man.sprint # the thumb comes first while there is time, or if he cannot get there; in a match nobody runs away from a ball that is played to him
				elif d.length() > 0.14 + m.pace * m.pace / 6.0 and not (back and d.length() < 1.0): var v := d.length() / maxf(free - 0.1, 0.25); m.want = d.normalized() * _push(minf(v, 1.75) if d.length() < 1.6 else v); m.sprint = v > 4.6 # a step back he takes as he goes up
				elif absf(wrapf(face - m.facing, -PI, PI)) > (0.4 if m.state == "turn" else 0.9) and free > 0.7: m.want = Vector2(sin(face), cos(face)) * 0.2
				else: _face(m, b, 2.5)
				if m.state == "idle": m.still = 0.0
	else:
		if _calmly() and man.want.length() > 0.3: m.want = man.want; m.sprint = man.sprint
		elif not _calmly() and _comes_down(m): pass
		elif b.spot.distance_to(m.pos) > 1.6: var d := Vector2(b.spot.x - m.pos.x, b.spot.z - m.pos.z) + Vector2(b.vel.x, b.vel.z) * 0.5; m.want = d.limit_length(1.0) * 0.8
		else: _face(m, b, 2.0)
		if m.state == "idle": m.still = 0.0
		if b.spot.y < 0.45 and _air_at > _top: # he lets it bounce, and takes it from the ground
			var up := absf(b._hop) > 2.6 and (b.spot - m.pos).length() > 1.2 and _again < 3 # it will bounce up again: he judges it afresh
			if up:
				if b._hop > 0.0: var keep := _then; _again += 1; early = keep; var n := _again; expect(); _again = n
			else:
				b._hop = minf(b._hop, 1.6); high = false
				if (b.spot - m.pos).dot(b.vel) > 0.0 or b.vel.length() < 1.5: m.tick(); b.tick(); _done(); return
	m.tick(); b.tick(); _air_at += 1
## He cannot take it out of the air: he runs to the first place where he can have it after it has come down.
func _comes_down(m: Mover) -> bool:
	for i in range(maxi(_air_at, _top), _air.size(), 4):
		if _air[i].y > 0.5: continue
		var d := Vector2(_air[i].x - m.pos.x, _air[i].z - m.pos.z); var t := maxf((i - _air_at) * Mover.TICK, 0.1); if d.length() / 5.4 > t and i < _air.size() - 5: continue
		if d.length() < 0.5: return false
		m.want = d.normalized() * _push(d.length() / t); m.sprint = d.length() / t > 4.2; return true
	return false
func _beside(m: Mover, own: float, free: float) -> void:
	if m.state != "gk_side": m.keep("gk_side" if own > 0.0 else "gk_side_m", 0.0, 0.16)
	var left_: float = absf(own) if (own > 0.0) == (m.act == "gk_side") else 0.0
	m.until = 1.0 if left_ > 0.75 else 0.0; m.fast = clampf(left_ / maxf(free, 0.15) / 2.1, 0.9, 1.5)
	if left_ < 0.12: m._go("idle", 0.2)
var _again := 0
var _told_was := 0

## Has he been told to play it on at once, and which way?
func _on_with_it() -> bool: return not _then.is_empty() and (_then[0] == "hard" and (has.nod or has.volley or has.bike) or _then[0] == "side" and has.nod)
func _heading(m: Mover):
	if _then.is_empty(): return null
	if _then.size() > 4 and _then[4] is Vector3: var o: Vector3 = _then[4] - m.pos; return atan2(o.x, o.z)
	if _then.size() > 4 and _then[4] != null: return _then[4]
	if _then[2]: var d: Vector3 = _then[2].mind.pos - m.pos; return atan2(d.x, d.z)
	return atan2(man.want.x, man.want.y) if man.want.length() > 0.12 else m.facing

func _choose(m: Mover, aim) -> String:
	var list := []; var i := mini(maxi(_top, _air_at) + 1, _air.size() - 1); var came := _air[i] - _air[i - 1]; var meet := atan2(-came.x, -came.z)
	if _on_with_it():
		var o := absf(wrapf(aim - meet, -PI, PI))
		if _grand: list = ["bike"] if _bike else ["volley"]; way = aim
		elif _then[0] == "hard" and has.bike and o > PI - 0.8: way = aim; list = ["bike"]
		elif o < 1.85: list = ["volley", "nod", "head"] if _then[0] == "hard" else ["nod", "head"]
	for round_ in 2:
		var best := ""; var least := 99.0
		for k: String in list:
			if _no.has(k) or not has[k]: continue
			var g := _meet_it(m, k, aim if k != "bike" else null)
			if g.is_empty() or g[7] > 9.0: continue
			var e: float = g[7] + _taste[k] - (0.25 if k == _kind else 0.0)
			if k == "volley": e += 2.5 * maxf(g[7] - (1.7 if k == _kind else 1.35), 0.0) + 1.5 * maxf(absf(wrapf(g[3] - m.facing, -PI, PI)) - 1.1, 0.0) # only what he can get into position for
			if e < least: least = e; best = k
		if best != "": return best
		list = ["thigh", "chest", "head"]
	return ""

## Heads it on: to his team mate, or at goal.
func _head_on(m: Mover, b: Ball) -> void:
	var a: Array = Mover.clips[m.act].spot; b.spot.y = lerpf(b.spot.y, a[1], 0.7); var hard: bool = _then[0] == "hard"; power = _then[1]; var mate = _then[2]; var turned := clampf(wrapf(_heading(m) - m.facing, -PI, PI), -0.85, 0.85); var art := able().of("finishing" if hard else "passing"); way = m.facing + turned + randfn(0.0, 0.08) * (1.0 - 0.7 * art); var speed := 0.0
	if hard:
		speed = lerpf(11.0, 17.0, power) * (1.0 if m.state == "nod" else 0.75); var far := 12.0; if b.goal: far = clampf(Vector2(b.goal.position.x - b.spot.x, b.goal.position.z - b.spot.z).length(), 3.0, 22.0)
		b.kick(way, speed, clampf(atan((randf_range(0.4, 1.5) - b.spot.y) / far) + 4.9 * far / (speed * speed), -0.5, 0.45), 0.0)
	elif mate:
		var p: Vector3 = mate.mind.pos + _front(mate.mind) * mate.mind.pace * 0.6; var d := Vector2(p.x - b.spot.x, p.z - b.spot.z); d = d.limit_length(maxf(d.length() - 0.5, 1.0)); speed = minf(b.lob(Vector3(b.spot.x + d.x, 0.5, b.spot.z + d.y), 0.14), 13.0); b.kick(way, speed, 0.14, 0.0); passed = mate
	else: speed = lerpf(6.0, 12.0, power); b.kick(way, speed, 0.1, 0.0)
	last = foot; count += 1; kicks += 1; coming = false; high = false; _then = []; asked = ""; away = 0.0; graded = "HEADER"; grades += 1; told = "header %s %d km/h" % ["at goal" if hard else "pass", roundi(speed * 3.6)]

## On the volley: with the laces, before it touches the ground.
func _volley(m: Mover, b: Ball) -> void:
	var a: Array = Mover.clips[m.act].spot; b.spot.y = lerpf(b.spot.y, a[1], 0.7); var art := able().of("volleys"); power = _then[1] if not _then.is_empty() else 0.5; var on: float = m.facing + Mover.clips[m.act].aim; var to_: float = atan2(_sky.x - b.spot.x, _sky.z - b.spot.z) if _grand else _heading(m) if not _then.is_empty() else on
	way = on + clampf(wrapf(to_ - on, -PI, PI), -0.45 - 0.3 * float(_grand), 0.45 + 0.3 * float(_grand)) + randfn(0.0, 0.05 if _grand else 0.12) * (1.0 - 0.75 * art); var speed := lerpf(20.0, lerpf(26.0, 33.0, able().of("power")), power); var l := _aim_high(b, speed, randf_range(0.2, 0.6) if _grand else power, (0.25 if _grand else 0.7) * (1.0 - art))
	b.kick(way, speed, l, 0.0); last = foot; count += 1; kicks += 1; coming = false; high = false; _then = []; asked = ""; away = 0.0; graded = "SKY HIGH" if _grand else "VOLLEY"; if _grand: b.trail = 1.0; _grand = false
	grades += 1; m.flow = 0.7; told = "%s foot VOLLEY %d km/h" % ["left" if foot == 0 else "right", roundi(speed * 3.6)]

## How much of its speed the ball's skin turns backwards (under 0: forwards) when he cuts under a high pass, chips, or strikes a shot that is to dip.
const CUT := 0.15
const CHIP := 0.3
const DIP := -0.14
## The longer SHOOT is held, the higher it goes in: along the grass, waist high, under the bar; held to the end it may go over.
const UP := [0.12, 0.45, 0.95, 1.5, 2.0, 2.3]
func _aim_high(b: Ball, speed: float, p: float, off: float, back := NAN) -> float:
	var x := clampf(p, 0.0, 1.0) * 5.0; var i := mini(int(x), 4); var h: float = lerpf(UP[i], UP[i + 1], x - i) + randfn(0.0, 1.0) * off; var far := 20.0
	if b.goal: var g: Vector3 = b.goal.position - b.spot; var ahead := sin(way); if g.x * b.end() > 1.0 and ahead * b.end() > 0.3: far = clampf(g.x / ahead, 5.0, 32.0)
	return b.rise(speed, far, maxf(h * Goal.H / 2.44, Ball.R), back)

var _land := Vector3.ZERO
## How far to push the stick to go that fast.
static func _push(v: float) -> float: var x := clampf((v - 1.2) / 3.0, 0.0, 1.0); return 0.25 + 0.7 * (0.5 - sin(asin(1.0 - 2.0 * x) / 3.0))

func _overhead(m: Mover, b: Ball) -> void:
	var a: Array = Mover.clips[m.act].spot; var p := m.pos + Basis(Vector3.UP, m.facing) * Vector3(a[0], a[1], a[2]); missed = p.distance_to(b.spot); power = _then[1]; if _grand: way = atan2(_sky.x - b.spot.x, _sky.z - b.spot.z)
	way = m.facing + Mover.clips[m.act].aim + clampf(wrapf(way - m.facing - Mover.clips[m.act].aim, -PI, PI), -0.15 - 0.2 * float(_grand), 0.15 + 0.2 * float(_grand)) + randfn(0.0, 0.06 if _grand else 0.15) * (1.0 - 0.75 * m.skill)
	var speed := lerpf(15.0, 22.0, power) * (1.12 if _grand else 1.0); b.kick(way, speed, _aim_high(b, speed, 0.45, 0.25) if _grand else deg_to_rad(lerpf(2.0, 7.0, power) + randfn(0.0, 5.0) * (1.0 - 0.75 * m.skill)), 0.0); last = foot; count += 1; kicks += 1; coming = false; high = false; _then = []; asked = ""; away = 0.0; graded = "SKY HIGH" if _grand else "BICYCLE KICK"; if _grand: b.trail = 1.0; _grand = false
	grades += 1; told = "%s foot bicycle kick %d km/h" % ["left" if foot == 0 else "right", roundi(speed * 3.6)]

## Takes a pass standing: he turns to it, steps into its path, opens his foot, and gives with the ball so that it dies in front of him.
## If the stick is pushed he takes it in his stride instead.
func _receive(m: Mover, b: Ball) -> void:
	var pl = man.plant; pl.kick_in = 9.0; m.sprint = false; left = -1; m.want = Vector2.ZERO
	if trap > -99 and _stride: _in_stride(m, b); return
	if trap == -99 and not _plain() and m.state != "kick" and _reach_out(m, b): return
	if trap > -99:
		m.still = 0.0; m.tick(); _face(m, b, 1.2); trap -= 1
		if trap > 0: b.tick()
		else:
			if trap == 0: _came = b.vel.length(); _roll = b.vel.normalized(); last = foot; traps += 1; b.skid = 0.0; b._hop = 0.0; b.curl = 0.0
			b.vel = _roll * 1.5 * maxf(1.0 + trap / 12.0, 0.0); b.tick()
		var p := b.spot; var v := b.vel; var s := b.skid
		for i in maxi(trap, 0): v = v.normalized() * Ball._slow(v.length(), s); s -= 3.5 * Ball.SLIDE * Mover.TICK; p += Vector3(v.x, 0, v.z) * Mover.TICK
		var u := -(b.vel.normalized() if trap > 0 else _roll); pl.trap_at = Vector3(p.x, 0, p.z) - Vector3(u.x, 0, u.z) * (Ball.R + 0.045)
		if trap > 0: var q := minf(trap * Mover.TICK, 0.15); pl.trap_at += Vector3(u.x, 0, u.z) * 1.5 * (q - q * q / 0.3) # the foot is already drawing back when the ball comes
		if trap == -3: # a poor touch, or a hard ball: it gets away from him
			var loose := (1.0 - able().of("control")) * smoothstep(3.0, 8.0, _came) * randf_range(0.5, 1.5); if loose > 0.3: b.vel = (_roll.rotated(Vector3.UP, randf_range(-1.5, 1.5))) * minf(loose * 3.4, 3.2); pl.trap_on = false; graded = "HEAVY TOUCH"; grades += 1; _done(); return
		if trap == -9 and not _plain() and man.at_leisure and _then.is_empty() and man.job.open != Vector2.ZERO: # dead at his foot: he rolls it the way he is going and is off after it
			var h: float = m.facing + clampf(wrapf(atan2(man.job.open.x, man.job.open.y) - m.facing, -PI, PI), -0.8, 0.8); man.job.open = Vector2(sin(h), cos(h)) # no further round than he can step off
			b.vel = up_(man.job.open) * 1.7; man.want = man.job.open * 0.7; pl.trap_on = false; _done(); return
		if trap <= -11: pl.trap_on = false
		if trap <= -14 and (man.want.length() > 0.12 or not _then.is_empty()) or trap <= -26: _done()
		return
	var gap := b.spot - m.pos; gap.y = 0.0
	if _go_and_meet(m, b, gap): return
	if man.want.length() > 0.12: # the thumb says which way he takes it; he runs to meet it by himself, unless he is told to sprint
		var q := b.spot; var u := b.vel; var g := b.skid; m.want = man.want; m.sprint = man.sprint
		if m.state != "kick" and gap.length() > 1.6: # also when he is told to sprint: nobody runs away from a pass
			for i in 170:
				u = u.normalized() * Ball._slow(u.length(), g); g -= 3.5 * Ball.SLIDE * Mover.TICK; q += Vector3(u.x, 0, u.z) * Mover.TICK
				var d := Vector2(q.x - m.pos.x, q.z - m.pos.z)
				if i * Mover.TICK > d.length() / (5.2 if man.sprint else 3.6) + 0.25 or u.length() < 0.3 or i == 169: m.want = d.normalized() * clampf(d.length() * 0.5, 0.3, 1.0) if d.length() > 0.5 else Vector2(gap.x, gap.z).normalized() * 0.3; m.sprint = d.length() > 4.0; break
		var rel := b.vel - m.velocity(); rel.y = 0.0; var gone := gap.dot(rel) > 0.0
		if not _calmly() and m.state != "kick" and gap.length() <= 1.6 and not gone and rel.length() > 2.4: # nearly there, and still rolling: he goes across to where it comes past; it is not his before he has a foot on it
			var n := clampf(-gap.dot(rel) / rel.length_squared(), 0.0, 0.4); var to_ := gap + b.vel * n; if to_.length() > 0.25: m.want = Vector2(to_.x, to_.z).normalized() * clampf(0.35 + to_.length() * 0.4, 0.4, 0.9); m.sprint = false
		m.tick(); b.tick(); if (gap.length() < 1.6 if _calmly() else gap.length() < 1.6 and rel.length() <= 2.4 or gone and gap.length() > 1.3) or gap.dot(b.vel) > 0.0 and b.vel.length() < 5.0 and gap.length() > 0.8: _done()
		return
	if m.state != "kick":
		var p := b.spot; var v := b.vel; var s := b.skid; var near := 99.0; var at := p; var catch := -1; var n := 0; var best := 99.0; var there = null
		while n < 170 and v.length() > 0.25:
			v = v.normalized() * Ball._slow(v.length(), s); s -= 3.5 * Ball.SLIDE * Mover.TICK; p += Vector3(v.x, 0, v.z) * Mover.TICK; n += 1; var d := Vector2(p.x - m.pos.x, p.z - m.pos.z).length()
			if d < best and n * Mover.TICK > d / 2.4 + 0.75: best = d; there = p # he can be there, and standing, before it comes
			if d < near: near = d; at = p
			elif d > near + 2.5: break
			if catch < 0 and d <= CATCH: catch = n
		var off := absf(wrapf(atan2(gap.x, gap.z) - m.facing, -PI, PI))
		if gap.length() > CATCH and gap.dot(b.vel) > 0.0 or b.vel.length() < 0.3 or (catch < 0 and there == null and v.length() <= 0.25): m.tick(); b.tick(); _done(); return # it has gone past, or will not get here: he goes and fetches it
		if near > 0.42 and there != null: at = there
		var w := at - m.pos; w.y = 0.0
		if near > (0.3 if m.pace > 0.3 else 0.42): m.want = Vector2(w.x, w.z).normalized() * clampf(0.3 + w.length() * 0.4, 0.3, 1.0)
		elif off > (0.4 if m.state == "turn" else 0.85) and (catch < 0 or catch > 30): m.want = Vector2(gap.x, gap.z).normalized() * 0.2
		elif catch >= 0 and catch <= 23 and m.pace < 1.0 and off < 1.25: # now the foot goes out
			trap = catch; var side := (at - m.pos).dot(Vector3(cos(m.facing), 0, -sin(m.facing))); foot = prefer if prefer >= 0 and absf(side) < 0.2 else (0 if side > 0.07 else 1); pl.trap_foot = foot; pl.trap_on = true; pl.trap_at = m.pos + gap.normalized() * (CATCH - 0.15)
			if m.state != "idle": m._go("idle", 0.3)
		if m.state == "idle": m.still = 0.0
		if m.want == Vector2.ZERO: _face(m, b, 2.0)
	m.tick(); b.tick()

## In a match he does not wait for a pass: he goes to where he can have it soonest, which is towards the ball; hard, if somebody else wants it too.
func _go_and_meet(m: Mover, b: Ball, gap: Vector3) -> bool:
	if _calm(m, b): return false
	if _calmly() or m.state == "kick": return false
	var rel := b.vel - m.velocity(); rel.y = 0.0; var gone := gap.dot(rel) > 0.0 and (gap.dot(b.vel) > 0.0 or m.velocity().dot(b.vel) <= 0.0) # one that comes from behind him, slower than he runs, is not gone: he lets it come up to him
	if m.pace > 1.8 and gap.length() < 1.4 and rel.length() <= 2.4 and m.velocity().normalized().dot(b.vel.normalized()) > 0.5: m.want = Vector2(m.velocity().x, m.velocity().z).normalized() * 0.7; m.tick(); b.tick(); _done(); return true # it runs beside him, the same way: he has it, without breaking his stride
	if gap.length() < 1.3 and rel.length() <= 2.4 or gone and gap.length() > 1.3 and b.vel.length() < 5.0: return false # it is his, or he has to fetch it
	if m.pace < 1.0 and man.want.length() < 0.12 and not gone and absf(gap.cross(b.vel.normalized()).y) < 0.4: return false # he stands right for it: the calm way
	_meet(m, b); m.tick(); b.tick(); return true

## The first place on the ball's way where he can really be in time, from the run he is in now, and how fast he has to go to be there with the ball and not before it or past it.
const SPURT := 5.0 ## m/s in a second: how quickly he changes his run
func _meet(m: Mover, b: Ball) -> void:
	var road := b.flight(198); var p := Vector2(m.pos.x, m.pos.z); var v := Vector2(m.velocity().x, m.velocity().z); var t := 0.1; var d := Vector2(b.spot.x, b.spot.z) - p; var least := 99.0
	for i in range(2, 198, 3): # the way it really goes: off the boards, and never beyond them
		var q := road[i]; var when := (i + 1) * Mover.TICK; var to_ := Vector2(q.x, q.z) - p; if man.says and when > 0.25 and to_.length() > 0.9 and to_.dot(man.want) < 0.0: continue
		var over := maxf((to_ - v * when).length() - 0.3 - 0.5 * SPURT * pow(maxf(when - 0.08, 0.0), 2.0), 0.0) + maxf(to_.length() - 0.3 - 5.2 * when, 0.0)
		if over < least: least = over; t = when; d = to_
		if over <= 0.0: break
		if (q - road[i - 1]).length() < 0.005: t = when; d = to_; break # it will lie there
	if least > 98.0 or man.says and least > 1.5: man.lets = true; m.want = man.want; m.sprint = man.sprint; return # not that way: he leaves it and goes where he is sent
	if man.says and d.length() > 0.4: m.want = d.normalized() * clampf(0.3 + d.length() * 0.35, 0.5, 1.0); m.sprint = d.length() > 3.0; return # turned back to the ball: straight at it
	var w := (d - v * minf(0.2, t * 0.5)) / maxf(t - minf(0.2, t * 0.5), 0.12); var s := w.length()
	if man.keen_ and d.length() > 0.9 and (s > m.pace - 0.6 or v.dot(d) < 0.0): m.want = d.normalized(); m.sprint = d.length() > 1.7 and absf(wrapf(atan2(d.x, d.y) - m.facing, -PI, PI)) < 1.1; return # not in time, but first; but who would be there long before the ball does not run away from it
	if d.length() < 0.3 and s < 1.0 or s < 0.5: m.want = Vector2.ZERO; m.sprint = false; return
	m.want = w / s * clampf(0.25 + 0.7 * clampf((s - 1.2) / 3.0, 0.0, 1.0), 0.25, 1.0); m.sprint = s > 4.4

## If he runs on as he does now, does the ball come to him on the way?
func _on_time(m: Mover, b: Ball) -> bool:
	var q := b.spot; var u := b.vel; var g := b.skid; var p := m.pos; var run := m.velocity() * Mover.TICK
	for i in 110:
		u = u.normalized() * Ball._slow(u.length(), g); g -= 3.5 * Ball.SLIDE * Mover.TICK; q += Vector3(u.x, 0, u.z) * Mover.TICK; p += run
		if Vector2(q.x - p.x, q.z - p.z).length() < 0.55: return true
	return false

## With time and nobody near he does what a player does: slows down, sets himself half turned to the game, lets it come and kills it.
func _calm(m: Mover, b: Ball) -> bool:
	if _plain() or man.keen_ or not man.at_leisure or man.want.length() > 0.12: return false
	var q := b.spot; var u := b.vel; var g := b.skid
	for i in 170:
		u = u.normalized() * Ball._slow(u.length(), g); g -= 3.5 * Ball.SLIDE * Mover.TICK; q += Vector3(u.x, 0, u.z) * Mover.TICK; if u.length() < 1.5: return false
		var d := Vector2(q.x - m.pos.x, q.z - m.pos.z).length(); if d < 3.5 and i * Mover.TICK > maxf(d - 0.4, 0.0) / 2.4 + (0.7 if d > 0.45 else 0.0) + m.pace * 0.12: return true
	return false

## In a match nobody waits for him to stand still. A ball that comes past within a leg's reach he takes on the move: he leans to it, puts a foot on it and has it with him.
var _stride := false
var _lean := Vector3.ZERO
var _going := Vector2.ZERO
func _reach_out(m: Mover, b: Ball) -> bool:
	if _calm(m, b): return false
	var d := b.spot - m.pos; d.y = 0.0; if d.length() > 4.5 or b.vel.length() < 1.2 or not m.state in ["idle", "move", "turn", "run_start", "run_stop", "cut", "rest"]: return false
	if m.pace < 1.0 and man.want.length() < 0.12 and absf(wrapf(atan2(d.x, d.z) - m.facing, -PI, PI)) < 0.7 and absf(d.cross(b.vel.normalized()).y) < 0.4: return false # he stands ready for it: the calm way
	var v := m.velocity(); var least := 99.0; var n := 0; var gap := Vector3.ZERO
	for i in 24: var e := d + (b.vel - v) * (i * Mover.TICK); if e.length() < least: least = e.length(); n = i; gap = e
	if n < 5 and least > 0.75 or n > 16 or least > 1.25 or least > 1.05 and n < 9: return false
	n = maxi(n, 5); gap = d + (b.vel - v) * (n * Mover.TICK); if gap.length() > 1.3: return false
	var front := gap.dot(_front(m)); if front < -1.0 or front < -0.45 and m.pace > 3.4: return false # a ball that comes in behind his stride: he checks, and the foot he leaves behind takes it
	_stride = true; trap = n; _lean = gap.normalized() * maxf(gap.length() - 0.5, 0.0) / n; _going = man.want if man.want.length() > 0.12 else _opened(v) if not _plain() and man.job.open != Vector2.ZERO else (Vector2(v.x, v.z).limit_length(1.0) * 0.5 if m.pace > 1.5 else Vector2.ZERO)
	var side := gap.dot(Vector3(cos(m.facing), 0, -sin(m.facing))); foot = 0 if side > 0.0 else 1; man.plant.trap_foot = foot; man.plant.trap_on = true; _in_stride(m, b); return true

## His first touch goes to where there is room, as far round as a man can take it on the run.
func _opened(v: Vector3) -> Vector2:
	var o: Vector2 = man.job.open; var g := Vector2(v.x, v.z); if g.length() < 1.0: return o * 0.7
	g = g.normalized(); return g.rotated(clampf(g.angle_to(o), -1.25, 1.25)) * 0.75

func _in_stride(m: Mover, b: Ball) -> void:
	var pl = man.plant; m.want = _going if trap <= 0 or man.want.length() > 0.12 or m.pace < 1.0 else Vector2(m.velocity().x, m.velocity().z).normalized() * 0.6; m.sprint = false; m.tick(); trap -= 1
	if trap >= 0: m.pos += _lean
	if trap == 0:
		_came = b.vel.length(); last = foot; traps += 1; b.skid = 0.0; b._hop = 0.0; b.curl = 0.0; var go := m.velocity(); var out := up_(_going.normalized()) if _going.length() > 0.12 else (b.spot - m.pos).normalized() * 0.2; out.y = 0.0
		var poor := (1.0 - able().of("control")) * smoothstep(4.0, 11.0, _came) * randf_range(0.0, 1.6); var round_ := clampf(1.0 - go.normalized().dot(out), 0.0, 1.0) if go.length() > 1.0 else 0.0; b.vel = go * (1.05 - 0.6 * round_) + out * (1.3 + 1.2 * round_) + (Vector3(b.vel.x, 0, b.vel.z).normalized() * 0.5 + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1))) * poor * 5.0
		if not _plain() and _going.length() > 0.12: # one clear touch: to where he will be with it, half a metre in front of him, not to where he is now
			if man.want.length() > 0.12: _going = man.want
			var c := m.copy(); c.want = _going; var k := 27
			for i in k: c.tick()
			var on := c.pos + _front(c) * (0.42 + 0.05 * c.pace); var hit := b.strike_for(on, k); hit.y = 0.0; b.vel = hit.limit_length(clampf(c.pace + 0.8, 2.5, 7.0)) # no faster than he comes out of his turn, or he would have to run after it + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * poor * 2.5
		if poor > 0.3: graded = "HEAVY TOUCH"; grades += 1
	b.tick(); var p := b.spot
	if trap > 0: p += Vector3(b.vel.x, 0, b.vel.z) * trap * Mover.TICK
	pl.trap_at = Vector3(p.x, 0, p.z) + (m.pos - p).normalized() * 0.1; pl.trap_at.y = 0.0
	if trap <= -5: pl.trap_on = false; _stride = false; _done()
static func up_(v: Vector2) -> Vector3: return Vector3(v.x, 0, v.y)

func _face(m: Mover, b: Ball, rate: float) -> void:
	if m.state != "idle" or m.pace > 0.2: return
	var d := b.spot - m.pos; if Vector2(d.x, d.z).length() < 0.5: return
	var to_ := atan2(d.x, d.z); if not _plain() and man.at_leisure and man.job.open != Vector2.ZERO: to_ += clampf(wrapf(atan2(man.job.open.x, man.job.open.y) - to_, -PI, PI), -0.95, 0.95); rate *= 1.8 # half turned
	var off := wrapf(to_ - m.facing, -PI, PI); m.facing = wrapf(m.facing + clampf(off * 0.12, -rate * Mover.TICK, rate * Mover.TICK), -PI, PI)

func _done() -> void:
	var t := _then; var hot := _blast_then; reset(); _blast_then = hot; if not t.is_empty(): ask(t[0], t[1], t[2], t[3], t[4])
