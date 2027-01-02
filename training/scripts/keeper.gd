class_name Keeper extends RefCounted
## The goalkeeper: narrows the angle, watches the shot, and with what is left of its flight chooses the recorded save whose hands come nearest the ball.
## What he cannot reach goes in. A ball in his net, or loose near his goal, he goes to get; what he holds he throws or kicks out to the other man.
static var LINE := 52.5 ## how far his goal is from the middle
## when each save can meet the ball (seconds of the recording), how far it can be carried to the side for that, and with what: hands or a foot
const SAVES := { "gk_dive": [0.3, 0.82, 0.6, "hands"], "gk_leap": [0.45, 0.85, 0.65, "hands"], "gk_jump": [0.55, 1.05, 0.35, "hands"], "gk_catch": [0.24, 0.6, 0.3, "hands"], "gk_scoop": [0.55, 0.95, 0.3, "hands"], "gk_kick": [0.6, 0.95, 0.35, "foot"], "gk_low": [0.45, 1.0, 0.45, "hands"]}
var main
var me: Runner
var saves := 0
var caught := 0
var beaten := 0
var shots := 0
var told := ""
var log := []
var loose := false ## in a match: nobody has it, whoever may be running after it
var _saw := -1 ## ticks since the shot left the boot
var _slow := 9 ## his reaction to this one, in ticks
var _plan := [] ## the save he is making: [miss, clip, moment, ticks, on, hand]
var _left := 0
var _goals := 0
var holds := false
var _since := 0.0
var bold := 0.0 ## how far he dares to come out: somebody is through, alone
var sharp := 0.0 ## and how sharp: 1 = among the best there are, his hands get there sooner
var mild := 0.0 ## how gently he plays: 1 against a beginner
var meets := Vector3.INF ## and there he has it
var claims := false ## in a match: he gets to this loose ball before anybody else
var roams := false ## in a game: he comes off his line, cuts out what rolls by him, and goes to a loose ball at once
var barred := false ## the ball was kicked to him by his own man, or he has just let it go himself: no hands (law 12), except on what flies at his goal
var area := 0.0 ## how far from the middle of his goal he may use his hands; 0 = anywhere
func _hands(b: Ball) -> bool: return not barred and (area <= 0.0 or Vector2(b.spot.x - LINE, maxf(absf(b.spot.z) - Goal.W, 0.0)).length() < area)
var hunts := false ## a man is through and close: he goes for the ball at his feet
var _pass := false ## what comes at him is no shot, only a ball he can reach
var _task := "" ## what he does with a ball he has: "", "hold", "roll", "play"
var _at := Vector3.ZERO

func _init(m) -> void: main = m
static func _s(u: float) -> float: return u * u * (3.0 - 2.0 * u)

func start(r: Runner, runs := false) -> void: me = r; me.mind.gloves = true; _saw = -1; _plan = []; holds = false; _task = ""; _goals = main.goal.hit; if not runs: me.mind.keep("gk_ready", 0.0, 0.3)
func stop() -> void:
	if me == null: return
	brings = false; if holds: _has.held = false; holds = false; _has = null; _send = ""
	me.mind.gloves = false; me.plant.crouch = 0.0; me.grab.hands = [0.0, 0.0]; me.grab.empty = 0.0; me = null; _task = ""

## Where he stands for a ball at p: on the line from it to the middle of the goal, further out the further away it is, but never so far that it can go over him.
static func stand(p: Vector3, bold := 0.0, high := 0.075, most := 2.0) -> Vector3:
	var g := Vector3(LINE, 0, 0); var d := Vector3(p.x, 0, p.z) - g; var out := lerpf(clampf(d.length() * high, 0.5, most), clampf(d.length() * 0.5, 0.5, 11.0), bold); var at := g + d.normalized() * out; at.z = clampf(at.z, 0.76 - Goal.W - bold * 3.0, Goal.W - 0.76 + bold * 3.0); at.x = minf(at.x, LINE - 0.45); return at

## The flight of the shot at him: [ticks until it reaches the plane this far in front of him, where it is then].
static func _cross(way: PackedVector3Array, x: float) -> int: # the first moment it is past x; later it may come back off the edge of the ground
	for i in way.size(): if way[i].x >= x: return i
	return -1

## Square to the way he faces, not to the goal line: a shot from the side goes by him where he stands, not where it crosses a line over the pitch.
var _ahead := Vector3(-1, 0, 0)
var _beside := Vector3(0, 0, 1)
func _squares() -> void: var f := me.mind.facing if roams else -PI / 2.0; _ahead = Vector3(sin(f), 0, cos(f)); _beside = Vector3(_ahead.z, 0, -_ahead.x)
func _passes(way: PackedVector3Array, p: Vector3) -> int:
	if not roams: return _cross(way, p.x)
	for i in way.size(): if (way[i] - p).dot(_ahead) <= 0.0: return i
	return -1
## Where his hands are in a save, every 0.04 s of it: [moment, whose hand, where from him, seconds]. It is the same each time, so it is read once.
static var _holds := {}
static func _held(clip: String, c: Array, mir: int) -> Array:
	if _holds.has(clip): return _holds[clip]
	var o := []; var k: float = c[0]
	while k <= c[1]:
		for w in (3 if c[3] == "hands" else 1): # both hands, the left, the right
			var h: Array = Mover.hand_at(clip, w - 1, k) if c[3] == "hands" else Mover.foot_at(clip, 0 if mir else 1, k); if w == 0 and h[1] > 0.5: continue
			o.append([k, w, (h[0] as Vector3) + Vector3(Mover._at(clip, "side", k), 0, Mover._at(clip, "road", k))])
		k += 0.04
	_holds[clip] = o; return o
func _choose(way: PackedVector3Array) -> Array:
	_squares(); var gone := PackedFloat64Array(); var far_ := -INF # how far along his own way the ball has come by each tick
	for q in way: far_ = maxf(far_, -q.dot(_ahead) if roams else q.x); gone.append(far_)
	var best := []; var m := me.mind; var face := Basis(Vector3.UP, m.facing); var spring: float = me.able.of("reach"); var sharp := sharp; if led and leap > 0.0: sharp += 0.7; spring += 0.5 # his owner has seen it too: what the thumb loses in time he gets back
	for base: String in SAVES:
		if led and leap <= 0.0 and base == "gk_dive": continue
		if roams and base in ["gk_kick", "gk_leap"]: continue # on a small court a hop with his boot at a rolling ball looks silly: he bends, or goes down on it
		var c: Array = SAVES[base]
		for mir in 2:
			var clip := base + ("_m" if mir else "")
			for one: Array in _held(clip, c, mir):
				var k: float = one[0]; var w: int = one[1]; var p: Vector3 = m.pos + face * (one[2] as Vector3)
				var i := gone.bsearch(-p.dot(_ahead) if roams else p.x); if i < 1 or i >= way.size(): continue
				var t := i * Mover.TICK; var quick := k / t; if quick > (SNAP if roams and not led else 2.0) + 0.7 * sharp: continue # no longer to be done in time
				if roams and base == "gk_catch" and way[i].y < 0.55: continue # a low ball is not taken standing up: he goes down to it
				var need: Vector3 = way[i] - p; need = Vector3(0, need.y, need.dot(_beside)); var off := absf((way[i] - m.pos).dot(_beside)); var far := absf(need.z); if led and leap > 0.0 and guess != 0.0 and (way[i].z - m.pos.z) * guess < -0.3: continue
				var can: float = c[2] * (1.3 if roams and base in ["gk_dive", "gk_low"] else 1.0) * lerpf(0.75, 1.1, spring) * clampf(t / 0.55 + 0.25 * sharp, 0.35, 1.45 if base == "gk_dive" else 1.0) * (1.25 if led and leap > 0.0 else 1.0); var high := clampf(need.y, 0.0, 0.5 * lerpf(0.7, 1.1, spring) * smoothstep(0.3, 0.55, t)) if base == "gk_dive" and k < 0.55 else 0.0; need.y -= high; var wide := off
				var give := 0.32 if base == "gk_catch" else 0.0 # standing, his arms reach up or down for it
				var miss := Vector2(maxf(far - can, 0.0), maxf(absf(need.y) - give, 0.0)).length(); var cost := miss + 0.2 * minf(absf(need.y), give) + (0.12 if base == "gk_jump" else 0.0) + 0.1 * far + 0.12 * maxf(quick - 1.15, 0.0) + 0.6 * maxf(quick - 1.5 - 0.5 * sharp, 0.0) + (0.0 if w == 0 else 0.05) + (0.4 * smoothstep(0.75, 0.35, off) if base in ["gk_dive", "gk_leap"] else 0.0) + (0.35 * smoothstep(0.9, 1.3, wide) if base == "gk_low" else 0.0) + (0.45 * smoothstep(1.0, 1.6, wide) if base in ["gk_leap", "gk_jump", "gk_catch"] else 0.0) # what is wide of him he goes for at full stretch
				if best.is_empty() or cost < best[0]: best = [cost, clip, k, i, signf(need.z) * minf(far, can), w, miss, way[i], quick, high]
	return best

## His owner leads him: the thumb says where he stands, and he only throws himself when the key is pressed, the way the thumb points. What comes straight at him he takes by himself.
var led := false
var thumb := Vector2.ZERO
var leap := 0.0 ## the key has just been pressed: so long it still counts
var guess := 0.0 ## and to which side, as he sees the pitch turned round; 0 = wherever it goes
const KEY := 0.5
func dive(way: Vector2) -> void: # way: on the court
	if not led or me == null or holds or leap > 0.0 or not _plan.is_empty(): return
	leap = KEY; var z := way.y * side; guess = signf(z) if absf(z) > 0.35 else 0.0
## The shot is on its way and the key not pressed: the thumb still moves him along his line.
func _shuffle() -> void: if thumb.length() > 0.15 and me.state in ["gk_ready", "gk_side"]: _step(thumb.y * side, 0.25)
var side := 1.0 ## the end he keeps. Everything is worked out as if it were the one above x = 0; at the other end the pitch is turned round for him and back again.
var _for: Runner = null ## who has to look out for the ball he has just played
func _turned(r: Runner) -> void: var h := Vector3(-1, 1, -1); r.position *= h; r.mind.facing = wrapf(r.mind.facing + PI, -PI, PI)
func _about() -> void:
	var h := Vector3(-1, 1, -1); var m := me.mind; main.ball.about(); _turned(me); _turned(main.man); m.pos *= h; m.slide *= h; m.glide *= h; m.way1 = wrapf(m.way1 + PI, -PI, PI); me.grab.at *= h; me.want = -me.want
func tick(dt: float) -> void:
	if _saw < 0 or not _plan.is_empty(): leap = maxf(leap - dt, 0.0) # pressed while the shot is on its way it holds until he has jumped
	if side < 0.0: _about(); _tick(dt); _about()
	else: _tick(dt)
	if _for: _for.touch.expect(); _for = null
func _tick(dt: float) -> void:
	me.grab.empty = 1.0 if not holds and _left <= 0 and not _plan.is_empty() and me.state in ["gk_jump", "gk_catch", "gk_scoop"] or not holds and me.state == "gk_low" and me.mind.run_up <= 0 and me.mind.t > 0.62 else 0.0 # past the moment, and nothing in them
	if me.grab.empty > 0.0 and me.state == "gk_low" and me.mind.t > 1.0: me.mind.keep("gk_ready", 0.0, 0.45) # it is past him: he does not stay down there
	var b: Ball = main.ball; var m := me.mind; _since += dt; m.roams = roams; m.haste = 0.0 if holds or told == "GOAL" else 1.0; me.plant.crouch = 0.0 if holds or me.state not in ["gk_ready", "gk_side"] or b.held or not b.visible or b.spot.x > LINE else 1.0 if _saw >= 0 else smoothstep(36.0, 22.0, LINE - b.spot.x) * 0.9; me.want = Vector2.ZERO; me.sprint = false; if _task == "" and m.pos.x < LINE + 0.5 and absf(m.pos.z) < 3.6: m.pos.x = minf(m.pos.x, LINE - 0.25)
	if main.goal.hit != _goals: _goals = main.goal.hit; beaten += 1; told = "GOAL"; _saw = -1
	me.grab_man = main.man if holds else null; if holds: _hold(dt); return
	if feet != Vector3.INF: _foot(b); return
	var lets := _lets(b); if lets: _task = ""; _dull = 0.0
	if roams and not lets and (claims or bold > 0.5) and _saw < 0 and _plan.is_empty() and _hands(b) and me.state != "gk_pick" and (b.vel.length() > 2.2 or _hot(b) or me.pace > 1.5 and me.position.distance_to(b.spot) < 1.6) and _smother(b): _task = ""; return # there is no time to bend for it: he throws himself on it
	if _task == "fetch":
		if _saw < 0 and not (b.vel.x > 6.0 and b.spot.x < LINE - 3.0) and (_mine(b) and _hands(b) or me.state == "gk_pick"): _fetch(b); return
		_task = ""; _dull = 0.0
	_dull = _dull + dt if _mine(b) and _hands(b) and _plan.is_empty() else 0.0
	if not lets and _dull > (0.0 if roams and claims else 0.45) and (not me.state.begins_with("gk") or me.state in ["gk_ready", "gk_side"]): _task = "fetch"; _fetch(b); return
	var on: bool = b.vel.x > (1.0 if lets else 2.5 if roams else 5.0) and b.spot.x < LINE and not b.held and (_since > 0.4 or lets) and (loose or main.man.ball != b or main.man.touch.away >= 0.0)
	if not on:
		if _plan.is_empty(): _saw = -1
	elif _saw < 0 and _plan.is_empty():
		var w := b.flight(150); var i := _cross(w, LINE); if i > 0 and absf(w[i].z) < Goal.W + 0.35 and w[i].y < Goal.H + 0.3: _saw = 0; shots += 1; _pass = false; _slow = roundi((lerpf(14.0, 5.0, me.able.of("reflexes")) if roams and me.state in ["gk_ready", "gk_side"] else lerpf(17.0, 7.0, me.able.of("reflexes"))) + randf_range(-1.5, 2.5) + 6.0 * mild + REACT * (1.0 - 0.5 * clampf(sharp, 0.0, 1.0)) + (_hid(b) if roams else 0.0)); told = ""
		elif roams and not barred and b.spot.x < m.pos.x - 0.5:
			var n := _cross(w, m.pos.x - 0.3); if n > 12 and n < 70 and absf(w[n].z - m.pos.z) < 2.0 and w[n].y < 2.3: _saw = 0; _pass = true; _slow = 6; told = "" # not at the goal, but past him: it is his
	if not _plan.is_empty(): _saving(b); return
	if me.state == "gk_bowl" and _send == "" and me.mind.t > 0.84: me.mind.keep("gk_ready", 0.0, 0.4) # it is on its way: he comes up again
	if me.state in ARMS: return # lets his arm swing through
	if _saw < 0 and not barred and _comes(b): return
	if bold > 0.5 and _saw < 0 and (_spread_out(b) or _hands(b) and _smother(b)): return
	if _saw < 0 and _sets(b): return
	if not me.state.begins_with("gk"):
		if _saw >= 0 and _faces(b) < (2.4 if roams else 1.1) and me.state in ["idle", "rest", "move", "turn", "run_start", "run_stop"] + (["cut"] if roams else []): _saw += 1; _halt(0.16 if _faces(b) < 1.1 else 0.1); m.facing += clampf(wrapf(_toward(b) - m.facing, -PI, PI), -0.16, 0.16) if roams else 0.0; return # caught on the way back: he sets himself
		if (me.state in ["idle", "rest"] or me.state == "move" and me.pace < 1.4) and _home(b).length() < 0.8 and _faces(b) < 0.6: m.keep("gk_ready", 0.0, 0.35)
		elif bold > 0.4 and me.pace < 3.2 and me.state in ["move", "run_stop", "idle", "rest", "cut"] and _home(b).length() < 1.6 and _faces(b) < 0.9: m.keep("gk_ready", 0.0, 0.3)
		else: _walk_home(b); return
	m.way1 = _toward(b)
	if _saw >= 0:
		_saw += 1
		if _saw < (4 if led and leap > 0.0 else _slow): return
		var w := b.flight(110); var p := _choose(w); if p.is_empty():
			if _pass: _saw = -1; _since = 0.0
			elif led and leap > 0.0 and guess != 0.0: _wrong()
			elif led and leap <= 0.0 and w.size() > 0 and absf(w[maxi(_cross(w, LINE), 0)].z - me.position.z) > 0.7: _shuffle(); return # he waits for the key
			else: _late(w)
			return
		if led and leap <= 0.0 and not _pass and (p[6] > 0.25 or absf(p[7].z - me.position.z) > (0.5 if b.vel.length() > 9.0 else 1.1)): _shuffle(); return # he cannot reach it standing: the key has to be pressed
		if roams and not _pass and p[1].begins_with("gk_dive") and p[6] > 0.4 and p[7].y < 0.6: _late(w); return # too near and too low for a dive: down with him, all of him in its way
		if p[8] >= 0.97 or p[3] <= 4 or led and leap > 0.0 and p[1].begins_with("gk_dive") and p[8] > 0.8: _go(p); return # now, or it will be too late
		_step(clampf((p[7] - me.position).dot(_beside) if roams else p[7].z - me.position.z, -1.5, 1.5), 0.45); return # there is time: a quick step to the side first
	var h := _home(b)
	if hunts and h.length() > 0.6: # out at him, now
		if me.state in ["gk_ready", "gk_side"]: _off(0.2)
		return
	if h.length() > (1.0 if bold > 0.4 and me.position.distance_to(b.spot) > 7.0 else 3.6 if b.spot.x > LINE - 38.0 else 1.8) or h.length() > 1.3 and _backs(b, h):
		if not m.back: m._go("idle", 0.3)
		return
	if bold > 0.4 and not hunts and me.position.distance_to(b.spot) < 7.0 and me.state in ["gk_ready", "gk_side"]: _step(clampf(h.z, -1.0, 1.0), 0.5); return # near enough: he stands, big, and waits for the shot
	if me.state == "gk_side": m.pos.x += clampf(h.x, -0.6, 0.6) * dt
	_step(h.z, 0.6); if me.state == "gk_ready" and absf(h.x) > 0.05: m.pos.x += clampf(h.x, -0.5, 0.5) * dt # shuffles out or back

## The man in front of him draws back his leg for a shot: he stops where he is, on both feet, low, and waits for it.
func _sets(b: Ball) -> bool:
	var man: Runner = main.man; var m := me.mind; if man.state not in ["kick", "volley"] or man.mind.run_up < 1 or man.mind.run_up > 26 or b.spot.x > m.pos.x or b.spot.x < LINE - 32.0: return false
	var way: float = man.touch.way + (PI if side < 0.0 else 0.0); if sin(way) < 0.2 or absf(b.spot.z + cos(way) / sin(way) * (LINE - b.spot.x)) > Goal.W + 1.84: return false
	if me.state in ["gk_ready", "gk_side"]: m.until = 0.0; m.way1 = _toward(b); return true
	if me.state not in ["idle", "rest", "move", "run_start", "run_stop", "turn", "cut"] or _faces(b) > 1.1: return false
	_halt(0.2); return true
func _halt(f: float) -> void: var v := me.mind.velocity(); me.mind.keep("gk_ready", 0.0, f); me.mind.glide = v.limit_length(4.5)

func _home(b: Ball) -> Vector3:
	if led and not called and thumb.length() > 0.15: # where his owner sends him, as far as his own half of the court allows
		var t := me.position + Vector3(thumb.x, 0, thumb.y) * side * lerpf(0.9, 2.6, smoothstep(0.5, 1.0, thumb.length())); return Vector3(clampf(t.x, LINE - 13.0, LINE - 0.25), 0, clampf(t.z, -8.0, 8.0)) - Vector3(me.position.x, 0, me.position.z)
	var h := (stand(b.spot, bold, 0.17 if roams else 0.075, 4.2 if roams else 2.0) if not called and not hunts else Vector3(LINE, 0, 0).lerp(Vector3(maxf(b.spot.x, LINE - 18.0), 0, clampf(b.spot.z, -9.0, 9.0)), 0.8)) if me.job == null else stand(b.spot + (b.vel * 0.4 if bold > 0.4 else Vector3.ZERO), bold, 0.105, 4.0) # in a match as far out as those of PES 2021, measured
	if on_line: h = Vector3(LINE - 0.25, 0, 0)
	elif _wide(b): h = Vector3(LINE - 1.7, 0, signf(b.spot.z) * 0.7) # it can only come across: the middle, and off his line
	elif bold > 0.4 and h.x > me.position.x - 1.2 and b.spot.x < me.position.x - 0.5: # out already: he does not run back from him, he stays between him and the goal, as far out as he is
		var q := b.spot + b.vel * 0.15; var x := me.position.x - (0.0 if h.x > me.position.x else minf(me.position.x - h.x, 0.6)); h = Vector3(x, 0, q.z * (LINE - x) / maxf(LINE - q.x, 1.0))
	h -= me.position; h.y = 0.0; return h
func _wide(b: Ball) -> bool: return absf(b.spot.z) > 17.0 and b.spot.x > LINE - 12.0
## Which way he squares up: to the ball, but never so far round that his goal is beside him and his steps along the line lead him off it.
func _toward(b: Ball) -> float: var o := b.spot - me.position; return -PI / 2.0 + clampf(wrapf(atan2(o.x, o.z) + PI / 2.0, -PI, PI), -0.85 if not _wide(b) else -0.6, 0.85 if not _wide(b) else 0.6)
func _faces(b: Ball) -> float: return absf(wrapf(_toward(b) - me.facing, -PI, PI))

func _step(z: float, least: float) -> void:
	var m := me.mind; var left := z * cos(m.facing + PI / 2.0) # to his own left
	if m.state == "gk_side": m.until = 1.0 if absf(z) > 0.15 and (left > 0.0) == (m.act == "gk_side") else 0.0; return
	if absf(z) > least: m.keep("gk_side" if left > 0.0 else "gk_side_m", 0.0, 0.12, clampf(0.75 + absf(z) * 0.4, 0.8, 1.35)); m.until = 1.0

const READS := 0.5 ## how far he can misjudge a ball at full stretch, in metres
const REACT := 3.0 ## ticks more than his reflexes alone: he has to see it leave the boot and make up his mind
const SNAP := 1.6 ## so much faster than the recorded man he can throw himself, and no more
var foes: Array = [] ## in a match: the other side
var crowd: Array = [] ## in a match: everybody, for who stands in his sight
## Men between him and the ball as it is struck: he only sees it when it has come past them.
func _hid(b: Ball) -> float:
	var h := Vector3(side, 1, side); var eye := Vector2(me.position.x, me.position.z); var q := Vector2(b.spot.x, b.spot.z); var way := eye - q; var l := way.length(); if l < 2.0: return 0.0
	way /= l; var late := 0.0
	for r: Runner in crowd:
		if r == me or r == main.man: continue
		var o := Vector2(r.position.x * h.x, r.position.z * h.z) - q; var on := o.dot(way); if on < 0.4 or on > l - 0.6: continue
		var off := absf(o.cross(way)); if off < 0.45: late = maxf(late, clampf(on / maxf(b.vel.length(), 6.0) / Mover.TICK, 2.0, 10.0) * smoothstep(0.45, 0.2, off))
	return late
func _go(p: Array) -> void:
	if roams and not _pass and _saw >= 0 and p[6] < 9.0: # nobody reaches every ball: the further he has to stretch and the harder it is struck, the more often he comes up short
		var side_: float = (p[7] - me.mind.pos).dot(_beside); var far := absf(side_); var s := (0.03 + READS * smoothstep(0.35, 1.5, far)) * lerpf(0.6, 1.25, smoothstep(11.0, 23.0, main.ball.vel.length())) * lerpf(1.7, 0.75, clampf((me.able.of("reflexes") - 0.55) / 0.75, 0.0, 1.0)) * (0.5 if led and leap > 0.0 else 1.0)
		p[7] = p[7] + Vector3(0, randfn(0.0, s * 0.35), 0) - _beside * signf(side_) * absf(randfn(0.0, s))
	_plan = p; _left = p[3]; me.mind.save(p[1], p[2], p[3], _beside * float(p[4])); log = p; me.mind.lift = p[9] if p.size() > 9 else 0.0

func _saving(b: Ball) -> void:
	if _left > 0:
		_left -= 1; var w: int = _plan[5]; var foot: bool = SAVES[(_plan[1] as String).trim_suffix("_m")][3] == "foot"
		if _left < 9 and not foot and (_plan[6] < TIPS or _up): me.grab.at = _plan[7]; me.grab.hands = [1.0 if w != 2 else 0.0, 1.0 if w != 1 else 0.0]
		if _left > 0: return
		_meet(b, w, foot); return
	if roams and not holds and _hands(b) and not b.held and me.state.begins_with("gk") and me.state not in ["gk_ready", "gk_side", "gk_kick"] + ARMS and b.vel.length() < 2.5 and b.spot.y < 0.5 and Vector2(b.spot.x - me.position.x, b.spot.z - me.position.z).length() < 0.95 and main.man.state != "kick": # it has come to lie beside him: he pulls it in
		var who: Runner = main.man; if who.ball == b: who.touch.reset(); who.ball = null
		main._free = 0.0; caught += 1; told = "GATHERED"; _low = false; _take(b); return
	_up = false
	if _saw >= 0 and not holds: _saw = -1
	if not holds: me.grab.hands = [0.0, 0.0]
	if me.state == "gk_ready" or not me.state.begins_with("gk"): _plan = []; _since = 0.0; _low = false; _spread = false

## The ball is where he planned to be: does he have it?
var _spread := false
## The man in front of him swings his leg: there is no time to see where it goes. He makes himself as big as he can, to the side he thinks it will be.
func _spread_out(b: Ball) -> bool:
	var m := me.mind; var man: Runner = main.man; var up: int = man.mind.run_up; if man.state != "kick" or man.touch.power < 0.05 or up > 13 or up < 1 or me.state not in ["idle", "rest", "move", "run_start", "run_stop", "gk_ready", "gk_side"]: return false
	var gap := Vector2(b.spot.x - m.pos.x, b.spot.z - m.pos.z).length(); if gap > (3.0 if roams else 6.0) or b.spot.x > m.pos.x: return false # further off he keeps on his feet: who lies down too early leaves the top of the goal open
	var way: float = man.touch.way + (PI if side < 0.0 else 0.0); var on := Vector3(sin(way), 0, cos(way)); if on.x < 0.3: return false
	var at := b.spot + on * ((m.pos.x - 0.35 - b.spot.x) / on.x); var off := at.z - m.pos.z
	if randf() > 0.3 + 0.4 * me.able.of("reflexes"): off = -off * randf_range(0.2, 1.0) # he reads it wrong
	at.z = m.pos.z + off; at.y = randf_range(0.3, 0.7); var best := []; var face := Basis(Vector3.UP, m.facing)
	for clip in ["gk_low", "gk_low_m"]:
		var h: Vector3 = m.pos + face * (m.hand_at(clip, -1, 0.62)[0] + Vector3(Mover._at(clip, "side", 0.62), 0, Mover._at(clip, "road", 0.62))); var need := at - h; need.y = 0.0; if best.is_empty() or need.length() < best[1].length(): best = [clip, need]
	_left = maxi(up + roundi(gap / 20.0 * 60.0), 13); _plan = [9.0, best[0], 0.62, _left, 0.0, 0, 0.0, at, 1.0]; _spread = true; log = _plan; told = ""; m.save(best[0], 0.62, _left, best[1].limit_length(0.75)); return true
var _low := false ## he has thrown himself at the feet of a man
func _smother(b: Ball) -> bool:
	var m := me.mind; var man: Runner = main.man; var l := Vector2(b.spot.x - m.pos.x, b.spot.z - m.pos.z).length()
	if l > 2.4 or b.held or b.spot.y > 0.6 or b.vel.length() > 8.0 or man.state == "kick" or me.state not in ["idle", "rest", "move", "run_start", "run_stop", "gk_ready", "gk_side"] + (["cut", "turn"] if roams else []): return false
	if l > (1.9 if hunts else 1.3) and Vector2(b.spot.x - man.position.x, b.spot.z - man.position.z).length() < 0.6: return false # it is at his feet still: too early
	var face := Basis(Vector3.UP, m.facing); var best := []
	for c: Array in [["gk_low", 0.62, 20], ["gk_low_m", 0.62, 20], ["gk_scoop", 0.72, 26]]: # to the left, to the right, or straight down on to it
		if c[0] == "gk_scoop" and not roams: continue
		var p: Vector3 = b.spot + b.vel * float(c[2]) * Mover.TICK * 0.97; p.y = 0.15; var at: Vector3 = m.pos + face * (m.hand_at(c[0], -1, c[1])[0] + Vector3(Mover._at(c[0], "side", c[1]), 0, Mover._at(c[0], "road", c[1]))); var need: Vector3 = p - at; need.y = 0.0; if best.is_empty() or need.length() < best[1].length(): best = [c, need, p]
	if best[1].length() > 1.1: return false
	var w: Array = best[0]; _plan = [0.0, w[0], w[1], w[2], 0.0, 0, 0.0, best[2], 1.0]; _left = w[2]; _low = true; log = _plan; told = ""; m.save(w[0], w[1], w[2], best[1].limit_length(0.8)); return true

func _meet(b: Ball, w: int, foot: bool) -> void:
	if _spread: _spread = false; return # what hits him, hits him
	if _low:
		_low = false; if b.held or b.spot.distance_to(_plan[7]) > 0.75 and (not roams or b.spot.y > 0.6 or Vector2(b.spot.x - me.position.x, b.spot.z - me.position.z).length() > 1.0) or b.vel.length() > 12.0: told = "BEATEN"; return
		saves += 1; var who: Runner = main.man; if who.ball == b: who.touch.reset(); who.ball = null
		main._free = 0.0; if not barred and randf() < me.able.of("handling") + 0.1: caught += 1; told = "SMOTHERED"; _take(b); return
		told = "SAVED"; var off := 1.0 if b.spot.z > me.position.z else -1.0; b.curl = 0.0; b._hop = 0.6; b.vel = Vector3(-randf_range(1.0, 4.0), 0, off * randf_range(4.0, 7.0)); b.skid = 1.0; return
	var miss: float = _plan[6] + Geometry3D.get_closest_point_to_segment(_plan[7], b._was, b.spot + Vector3(b.vel.x, b._hop, b.vel.z) * Mover.TICK).distance_to(_plan[7]); var v := Vector3(b.vel.x, b._hop, b.vel.z).length(); _saw = -1; if b.held or b.vel.x < 2.0 and not _up: return
	if _up: _claim(b, miss); return
	if not foot and miss > 0.3 and miss < TIPS and randf() < me.able.of("handling") + 0.2: _tip(b, v); return
	var clean := miss <= (0.3 if not foot else 0.24) * (1.0 if randf() < me.able.of("handling") + 0.12 else 0.4)
	if not clean and not foot and miss <= 0.3: _tip(b, v); return # within reach of his gloves it does not go by untouched: he gets something on it, but it may still go in
	if not clean: told = "BEATEN"; return
	saves += 1; var man: Runner = main.man; if man.ball == b: man.touch.reset(); man.ball = null
	main._free = 0.0
	if not barred and w == 0 and not foot and miss < 0.2 and randf() < lerpf(1.25, 0.35, smoothstep(13.0, 27.0, v)) * me.able.of("handling") + 0.1:
		caught += 1; told = "CAUGHT"; _take(b); return
	told = "SAVED"; var side := signf(b.spot.z - me.position.z); if absf(b.spot.z - me.position.z) < 0.15: side = 1.0 if b.spot.z > 0.0 else -1.0
	var keep := randf_range(0.18, 0.32); b.curl = 0.0; b.spot = _meets(b); b._was = b.spot; b._hop = maxf(b._hop, 0.0) * 0.3 + randf_range(0.3, 1.8); b.vel = Vector3(-v * keep * randf_range(0.2, 0.9), 0, side * v * (keep + 0.12)); b.skid = 1.0
	if not roams: return
	if not foot and randf() < me.able.of("handling") * lerpf(1.0, 0.1, smoothstep(12.0, 23.0, v)): b._hop = minf(b._hop, 0.8); b.vel = Vector3(-randf_range(0.5, 1.3), 0, side * randf_range(0.2, 1.0)); b.skid = 0.0; return # soft hands: it drops in front of him, and he lays himself on it
	_clear_of(b, side, b.vel.length())

## He cannot hold it: then away with it, to where none of them is. Who has good hands sees to that more often.
func _clear_of(b: Ball, off: float, v: float) -> void:
	if foes.is_empty() or randf() > me.able.of("handling") + 0.15: return
	var most := -99.0; var to := b.vel
	for a: float in [0.15, 0.4, 0.65, 0.9, 1.15]: # from along his goal line to nearly straight out
		var way := Vector3(-sin(a), 0, off * cos(a)); var p := b.spot + way * clampf(v * 0.8, 3.0, 8.0); var near := 9.0
		for r: Runner in foes: near = minf(near, Vector2(r.position.x * side - p.x, r.position.z * side - p.z).length())
		near -= 2.5 * maxf(0.5 - absf(p.z) / Fives.B, 0.0) # not in front of the goal
		if near > most: most = near; to = way * v
	b.vel = to

## Whatever he did with his hands, the ball does not go through him: legs, body, arms, it comes off them.
func solid(b: Ball) -> void:
	if holds or _since < 0.35 and _plan.is_empty() or me.state in ARMS + ["volley"] or _plan.is_empty() and b.vel.length() < 3.0: return
	if _low and _left > 0 and roams and b.vel.length() < 9.0 and b.spot.y < 0.6 and Vector2(b.spot.x - me.position.x, b.spot.z - me.position.z).length() < 0.6: # he is on it already
		_left = 0; if side < 0.0: _about() # worked out, like all he does, as if his end were the one above x = 0: else the ball is at the other end for him, and jumps
		_meet(b, 0, false)
		if side < 0.0: _about()
		return
	var shot := b.vel.x * side > 4.0; var hit := Flesh.stop(me, b, _left <= 0 or _spread)
	if hit: Flesh.stop(me, b, false) # off one part on to another
	if _left <= 0: Flesh.clear(me, b)
	if not hit: return
	if roams and shot and b.vel.x * side > 0.0 and randf() < 0.45 + 0.5 * me.able.of("reflexes"): # his leg is not a post: he holds it against the ball and turns it away from his goal
		var v := b.vel.length(); var off := signf(b.spot.z - me.position.z); b.vel = Vector3(-side * v * randf_range(0.05, 0.35), 0, off * v * randf_range(0.55, 0.8)); b._hop = maxf(b._hop, 0.3)
	_left = 0; _saw = -1; blocks += 1; if not shot or told == "SAVED": return
	saves += 1; told = "SAVED"; var man: Runner = main.man; main._free = 0.0
	if man.ball == b: man.touch.reset(); man.ball = null
var blocks := 0

const TIPS := 0.52 ## as far as his fingertips get beyond a safe pair of hands, in metres
## He only gets his fingers to it: it goes on, but further out and up, more so the better he reached it.
func _tip(b: Ball, v: float) -> void:
	saves += 1; tips += 1; told = "FINGERTIPS"; if main.man.ball == b: main.man.touch.reset(); main.man.ball = null
	main._free = 0.0; var side := signf(b.spot.z - me.position.z); var out := randf_range(0.5, 1.0) + (0.55 * me.able.of("handling") if roams else 0.0); var keep := randf_range(0.35, 0.6); b.curl = 0.0; b.spot = _meets(b); b._was = b.spot; b._hop = randf_range(0.5, 2.5) + (2.0 if b.spot.y > 1.5 else 0.0); b.vel = Vector3(v * keep * cos(out), 0, side * v * keep * sin(out)); b.skid = 1.0

## A ball he has, or goes to get: he stands up with it, comes forward if there is room, looks for his man and plays it out to him: thrown, or out of his hands with the boot.
const HANDS := 5.0
var _had := Vector3.ZERO ## where he had it a tick ago
const PULL := 3.0 ## m/s: so fast he draws it to him; his hands stay on it and the ball never jumps into them
func _hold(dt: float) -> void:
	var b := _has; var m := me.mind; var face := Basis(Vector3.UP, m.facing); var clip: Dictionary = Mover.clips[m.act] if Mover.clips.has(m.act) else {}
	var low: bool = m.act != "gk_ready" and m.state.begins_with("gk") and m.state != "gk_side" and clip.has("hand") # down with it, or throwing: where the recording has his hands. Else against his chest.
	var chest := Vector3(0, 0.98, 0.37) if m.state == "gk_ready" else Vector3(0, 1.16, 0.29); if _send == "volley": chest = Vector3(-0.05, 1.05, 0.31).lerp(Vector3(-0.08, 1.0, 0.5), smoothstep(0.0, 0.12, m.t))
	var arm: bool = _send in ARMS and m.t > OUT[_send][0]; var mid: Vector3 = m.pos + face * (_bowls(m.t) if _send == "gk_bowl" else m.hand_at(m.act, 1 if arm else -1, m.t)[0] if low else chest); if _send == "gk_hurl" and arm: mid += face * (Vector3(0, 0.07, 0.05) if m.t > 0.55 else Vector3(0, 0.0, 0.04)) # it lies in his palm
	if m.state == "gk_pick": mid = mid.lerp(m.pos + face * chest, smoothstep(1.3, 2.0, m.t))
	me.grab.hug = 0.0 if low and not (m.state == "gk_pick" and m.t > 1.3) else 1.0
	mid.y = maxf(mid.y, Ball.R); if _mid != Vector3.ZERO and _mid.distance_to(mid) < 0.3: _at += mid - _mid # it goes where his hands go
	_mid = mid; var near := _at.lerp(mid, 1.0 - exp(-(30.0 if arm else 16.0 if _send else 11.0) * dt)); _at = near if arm or _send else _at.move_toward(near, PULL * dt); if not arm and _had.distance_to(_at) < 1.0: _at = _had.move_toward(_at, HANDS * dt) # however he turns or gets up, it goes no faster than hands go
	_had = _at; b._was = b.spot; b.spot = _at; b.vel = Vector3.ZERO; b._hop = 0.0; me.grab.at = b.spot; me.grab.hands = [0.0 if arm else 1.0, 1.0]
	if _send == "volley": # out of his hands: he lets it drop and strikes it before it lands
		var hit: float = clip.get("hit", 0.0); if m.state != "volley" or m.struck: _let_go(b); return
		var a: Array = Mover.clips[m.act].spot; var end := m.pos + face * Vector3(a[0], a[1], a[2]); var u := clampf((m.t - 0.14) / maxf(hit - 0.14, 0.05), 0.0, 1.0); if u == 0.0: _drop = _at; return
		b.spot = Vector3(lerpf(_drop.x, end.x, u), lerpf(_drop.y, end.y, u * u), lerpf(_drop.z, end.z, u)); b._was = b.spot; _at = b.spot; me.grab.hands = [0.0, 0.0]; return
	if _send:
		var at: Vector3 = _mark() - me.position; if m.state == _send and m.t < 0.75: var q := (3.2 if waits else 1.4) * dt; m.facing += clampf(wrapf(atan2(at.x, at.z) - m.facing, -PI, PI), -q, q) # steps towards his man
		if m.state != _send or m.t >= OUT[_send][1]: _let_go(b)
		return
	if m.state == "gk_pick" and m.t > 2.0: m._go("idle", 0.35) # up again
	if m.state.begins_with("gk") and m.state != "gk_ready" or _since < 0.25: return # still down with it, or landing
	if not _plan.is_empty(): _plan = []; _since = 0.3
	var man: Runner = main.man; var o: Vector3 = _mark() - me.position; var to := atan2(o.x, o.z); var out := LINE - (2.2 if absf(m.pos.z) < Goal.W - 0.46 else 1.0)
	m.still = 0.0; m.way1 = to
	if m.pos.x > out and m.state == "gk_ready": m._go("idle", 0.3)
	if m.pos.x > out and o.x < 0.0: me.want = Vector2(minf(o.x, -3.0), -signf(m.pos.z) * maxf(absf(m.pos.z) - Goal.W + 0.66, 0.0) * 3.0).normalized() * (0.75 if m.pos.x > LINE + 1.5 else 0.5); return # out of his net first
	if waits and order == "": # his owner leads him: about his area with the stick, and he keeps the ball until he is told
		var st := steer * side
		if m.pos.x + st.x < LINE - 7.0: st.x = maxf(st.x, 0.0)
		if m.pos.x + st.x > LINE - 1.0: st.x = minf(st.x, 0.0)
		if absf(m.pos.z + st.y) > 7.5: st.y = 0.0
		if st.length() > 0.2:
			if m.state == "gk_ready": m._go("idle", 0.2)
			me.want = st * 0.6; return
	var told_ := waits and order != ""
	if absf(wrapf(to - m.facing, -PI, PI)) > (0.95 if told_ else 0.45): me.want = Vector2(o.x, o.z).normalized() * (0.2 if m.state != "gk_ready" else 0.0); return
	if (m.pace > 0.4 or m.state not in ["idle", "rest", "gk_ready"]) and not (told_ and m.state in ["move", "run_stop", "run_start", "turn", "idle", "rest", "gk_ready"]): return
	if waits:
		if order == "": return
	elif _since < _look or _since < 6.0 and (man.state in ["slide", "rise", "bike", "kick", "volley", "nod", "head"] or man.touch.coming or absf(wrapf(to + PI - man.facing, -PI, PI)) > (1.2 if _since < 4.0 else 2.0)): return # looks where he is, and waits until he looks too
	_send = "volley" if order == "long" or not roams and not waits and o.length() > 27.0 else "gk_bowl" if o.length() < 9.0 and flat_ else "gk_hurl"; order = ""
	if _send == "volley": m.air("volley", 30, to - Mover.clips["volley"].aim, Vector3.ZERO)
	else: m.keep(_send, 0.0, 0.2, 1.15 if waits else 1.0)

const ARMS := ["gk_throw", "gk_hurl", "gk_bowl"]
const OUT := {"gk_throw": [0.2, 1.0], "gk_hurl": [0.14, 0.67], "gk_bowl": [0.1, 0.6]} ## each throw: from here one hand has it, here it leaves him
## The ball in his hand as he rolls it: back past his hip, and low along the ground in front of him.
static func _bowls(t: float) -> Vector3:
	const K := [[0.0, Vector3(0.0, 0.78, 0.46)], [0.16, Vector3(-0.24, 0.70, 0.26)], [0.32, Vector3(-0.38, 0.62, -0.08)], [0.42, Vector3(-0.36, 0.48, 0.0)], [0.52, Vector3(-0.27, 0.34, 0.34)], [0.62, Vector3(-0.18, 0.30, 0.66)]]
	for i in K.size() - 1: if t < K[i + 1][0]: return (K[i][1] as Vector3).cubic_interpolate(K[i + 1][1], K[maxi(i - 1, 0)][1], K[mini(i + 2, K.size() - 1)][1], (t - K[i][0]) / (K[i + 1][0] - K[i][0]))
	return K[-1][1]
var flat_ := true ## the way to his man is clear along the ground
var ahead := Vector3.INF ## not to his feet: here, for him to run on to
func _mark() -> Vector3: return main.man.position if ahead == Vector3.INF else ahead * Vector3(side, 1, side)
var _drop := Vector3.ZERO
var called := false ## his owner calls him out: as fast as he can, at the man with the ball
var waits := false ## a person plays this side: he does nothing with the ball until told
var steer := Vector2.ZERO ## where the stick points
var order := "" ## "throw" or "long"
var _has: Ball = null
var _send := ""
var _look := 0.9
var _dull := 0.0 ## how long the ball has been lying about

var tips := 0
var _mid := Vector3.ZERO
func _take(b: Ball) -> void: _mid = Vector3.ZERO; _has = b; b.held = true; holds = true; order = ""; ahead = Vector3.INF; _task = "hold"; _since = 0.0; _at = b.spot; _had = _at; _send = ""; _look = randf_range(0.6, 1.3); b.curl = 0.0

func _let_go(b: Ball) -> void:
	var man: Runner = main.man; var how := _send; b.held = false; holds = false; _has = null; _send = ""; _task = ""; _since = 0.0; _plan = []; _dull = -1.0; me.grab.hands = [0.0, 0.0]; b._was = b.spot
	var run: Vector3 = Vector3(sin(man.facing), 0, cos(man.facing)) * man.pace * 0.8; var p: Vector3 = man.position + run if ahead == Vector3.INF else _mark(); var g := Vector3(p.x - b.spot.x, 0, p.z - b.spot.z); var miss := 0.5 * (1.0 - me.able.of("distribution")); g = g.rotated(Vector3.UP, randfn(0.0, miss * 0.12)); var d := maxf(g.length() - 0.5, 3.0); 
	if g.x > -0.35 * g.length(): g = Vector3(-0.35, 0, 0.94 * (signf(g.z) if absf(g.z) > 0.01 else 1.0)) * maxf(g.length(), 5.0); d = maxf(g.length() - 0.5, 3.0) # whatever happened to his man meanwhile: never toward his own goal
	var way := atan2(g.x, g.z)
	if how == "gk_bowl": b.kick(way, clampf(Ball.weight(d, 3.6 if ahead == Vector3.INF else 2.0), 5.0, 13.0), 0.0, 0.0); told = "ROLLS IT OUT"; _gives(b, man); return
	var l := 0.55 if how == "volley" else lerpf(0.05, 0.5, smoothstep(7.0, 18.0, d)); b.kick(way, minf(b.lob(b.spot + g.normalized() * d + Vector3.UP * ((1.1 if d > 13.0 else 0.15) - b.spot.y), l), 27.0), l, 0.0)
	told = "KICKS IT OUT" if how == "volley" else "THROWS IT OUT"; _gives(b, man)
func _gives(b: Ball, man: Runner) -> void:
	ahead = Vector3.INF
	if man.ball == null or not (man.touch.mine() or man.touch.coming): man.touch.reset(); main.ball = b; man.ball = b; _for = man; main._free = 0.0

## A pass back: not with his hands. Small steps to the side until he stands in its way; the foot goes out to it in Fives.
var feet := Vector3.INF ## where it comes past him
func _foot(b: Ball) -> void:
	_task = ""; _dull = 0.0; _saw = -1; var z := feet.z * side - me.position.z
	if not me.state in ["gk_ready", "gk_side"]: _halt(0.16); return
	if me.state == "gk_side" and (absf(z) < 0.16 or me.mind.velocity().z * z < -0.1): me.mind.keep("gk_ready", 0.0, 0.14); return # there: he plants his feet, and does not finish the step past it
	me.mind.way1 = _toward(b); _step(z, 0.16); if me.state == "gk_ready": me.mind.pos.z += clampf(z, -0.5, 0.5) * Mover.TICK * 1.2
## Is this ball his to fetch? In his net, lying about near his goal, or gone past it, and nobody else nearer.
var on_line := false ## a penalty: he stays on his line until it is struck (law 14)
var rests := false ## the ball is out of play: it is not his to fetch
var brings := false ## a goal clearance: the ball lies there for him
func _mine(b: Ball) -> bool:
	if rests: return false
	if brings: return not b.held
	if claims and not b.held and b.vel.length() < (9.0 if roams else 6.0) and b.spot.x < LINE - 0.1: return true
	var man: Runner = main.man; if b.held or not b.visible or man.ball == b and (man.touch.mine() or man.touch.coming or man.touch.away < 0.5): return false
	if b.spot.x > LINE - 0.1: return b.vel.length() < 7.0
	var mine := me.position.distance_to(b.spot); return b.vel.length() < 4.5 and b.vel.x > -3.0 and b.spot.x > LINE - 16.0 and absf(b.spot.z) < 19.0 and mine + 1.5 < man.position.distance_to(b.spot)

## Round the post, not through the net.
func _way(a: Vector3, p: Vector3) -> Vector3:
	var inside := func(q: Vector3) -> bool: return q.x > LINE - 0.1 and absf(q.z) < Goal.W + 0.1 and q.x < LINE + Goal.DEEP + 0.2
	var behind := func(q: Vector3) -> bool: return q.x > LINE - 0.1 and not inside.call(q)
	if inside.call(a) == inside.call(p) and behind.call(a) == behind.call(p) and (not behind.call(a) or signf(a.z) == signf(p.z)): return p
	if inside.call(a): return Vector3(LINE - 0.9, 0, clampf(a.z, 0.76 - Goal.W, Goal.W - 0.76)) # out through the mouth
	if behind.call(a): return p if absf(a.z) > Goal.W + 0.74 and a.x < LINE + 0.4 and not inside.call(p) else (Vector3(LINE - 1.0, 0, signf(a.z) * (Goal.W + 1.24)) if absf(a.z) > Goal.W + 0.64 else Vector3(a.x, 0, signf(a.z) * (Goal.W + 1.34)))
	if inside.call(p): return p if absf(a.z) < Goal.W - 0.56 and a.x < LINE else Vector3(LINE - 0.8, 0, clampf(p.z, 0.96 - Goal.W, Goal.W - 0.96))
	var side := signf(p.z) if absf(p.z) > 0.5 else signf(a.z + 0.01); return p if absf(a.z) > Goal.W + 0.54 and signf(a.z) == side else Vector3(LINE - 0.8, 0, side * (Goal.W + 1.34))

func _off(f: float) -> void: # on his toes already: his first step is a real one
	var m := me.mind; if not roams or _faces(main.ball) > 0.9: m._go("idle", f); return
	m.back = false; m.pace = 1.6; m.running = false; m.move_from(0.25, f)
func _fetch(b: Ball) -> void:
	var m := me.mind; m.still = 0.0
	if m.state == "gk_pick": # bends for it
		if m.run_up == 0 and not holds and _hands(b) and m.pos.distance_to(b.spot) < 1.2 and b.vel.length() < 3.0 and b.spot.y < 0.6: _take(b); _plan = []
		return
	if m.state == "gk_ready" or m.state == "gk_side": _off(0.25)
	var h: Vector3 = m.hand_at("gk_pick", -1, GRAB)[0]; h.z += Mover._at("gk_pick", "road", GRAB); var p := b.spot + b.vel * clampf(m.pos.distance_to(b.spot) / 4.0, 0.0, 0.8); if claims and roams and meets != Vector3.INF: p = meets * Vector3(side, 1, side) # where he and the ball come together, not where it is now
	var go := _way(m.pos, p) - m.pos; go.y = 0.0; var d := b.spot - m.pos; d.y = 0.0
	var hot := _hot(b)
	if not hot and (not roams or b.vel.length() < 1.2) and d.length() < h.z + 0.55 and b.spot.y < 0.5 and b.vel.length() < 2.5 and m.state in ["idle", "rest", "move", "run_stop"]:
		var o := wrapf(atan2(d.x, d.z) - m.facing, -PI, PI)
		if absf(o) < 0.5 and m.pace < 2.0: m.save("gk_pick", GRAB, 40, (d - d.normalized() * h.z).limit_length(0.6) + b.vel * 40.0 * Mover.TICK * 0.5); return
		me.want = Vector2(d.x, d.z).normalized() * (0.2 if absf(o) >= 0.5 else 0.0); return
	me.want = Vector2(go.x, go.z).normalized() * clampf(go.length() * 0.22 + 0.15, 0.3, 0.75 if not claims else 1.0); me.sprint = claims and go.length() > (1.8 if hot else 3.5); if hot: me.want = me.want.normalized()
const GRAB := 0.78
## It rolls toward his goal by itself, and he is there: he does not run at it, he waits for it and takes it like a shot.
func _lets(b: Ball) -> bool:
	if not roams or b.held or not loose or not _hands(b) or b.vel.x < 1.0 or b.spot.x > me.position.x - 0.2 or b.spot.y > 1.0 or LINE - b.spot.x > 9.0: return false
	var on := (me.position.x - b.spot.x) / b.vel.x; if on > (1.0 if _hot(b) else 2.2): return false
	var z := b.spot.z + b.vel.z * on; if absf(z - me.position.z) > 0.4 + 1.6 * on: return false
	var w := b.flight(150); var i := _cross(w, LINE); return i > 0 and absf(w[i].z) < Goal.W + 0.35
## Somebody else is after this ball, and would be there before he has bent down for it: no time for that.
func _hot(b: Ball) -> bool:
	if not roams or not claims: return false
	var q := b.spot + b.vel * 0.3; return main.man.position.distance_to(q) / 5.5 < me.position.distance_to(q) / 5.0 + 0.9

## The wrong way: he lies on the ground while it goes in on the other side.
func _wrong() -> void:
	_saw = -1; var face := Basis(Vector3.UP, me.mind.facing); var clip := "gk_dive"; var h: Vector3 = face * me.mind.hand_at(clip, -1, 0.5)[0]; if h.z * guess < 0.0: clip += "_m"
	var at := me.position + Vector3(0, 1.0, guess * 1.6); _go([9.0, clip, 0.5, 15, guess * 0.45, 0, 9.0, at, 1.0])
## Too late to get there: he throws himself after it all the same.
func _late(w: PackedVector3Array) -> void:
	_saw = -1; _squares(); var i := maxi(_passes(w, me.mind.pos + _ahead * 0.1) if roams else _cross(w, LINE), 0); if w.is_empty(): return # where it goes by him, not where it goes in
	var far := 0.45 + (0.35 * me.able.of("reach") if roams else 0.0)
	var z: float = (w[i] - me.mind.pos).dot(_beside) if roams else clampf(w[i].z, -Goal.W, Goal.W) - me.position.z; var face := Basis(Vector3.UP, me.mind.facing); var clip := ("gk_low" if roams else "gk_kick") if absf(z) < 0.45 else ("gk_low" if w[i].y < 0.5 else "gk_dive"); var k: float = SAVES[clip][0] + 0.1
	var h: Vector3 = face * (me.mind.foot_at(clip, 1, k) if clip == "gk_kick" else me.mind.hand_at(clip, -1, k))[0]; if h.dot(_beside) * z < 0.0: clip += "_m"
	_go([9.0, clip, k, clampi(i, 7, 15) if roams else 15, clampf(z, -far, far), 0, 9.0, w[i], 1.0]) # from close by he throws himself down as fast as it comes

## A high ball in front of his goal: can he be under it before it comes down to anybody else? Then he goes, and takes it at the top of his jump.
var _up := false
var _spot := [] ## [tick of the flight, place, clip, moment]
var _peer := 0
func _comes(b: Ball) -> bool:
	_peer -= 1; var m := me.mind
	if not _spot.is_empty(): _spot[0] -= 1
	if _peer <= 0:
		_peer = 5; var set_: bool = not _spot.is_empty(); _spot = []; var free: bool = not b.held and _since > 0.5 and (main.man.ball != b or main.man.touch.away >= 0.0 or main.man.touch.coming)
		if free and b.spot.x > LINE - 40.0 and maxf(b.spot.y, b._hop) > 1.6 and Vector2(b.vel.x, b.vel.z).length() > 3.0 and me.state in ["idle", "rest", "move", "turn", "cut", "run_start", "run_stop", "gk_ready", "gk_side"]:
			var w := b.flight(130)
			for i in range(16, w.size(), 2):
				var p := w[i]; if p.x > LINE - 0.5 or p.x < LINE - 7.5 or absf(p.z) > 7.0: continue
				var c := ["gk_jump", 0.8] if absf(p.y - 2.3) < 0.2 else (["gk_catch", 0.46] if absf(p.y - 1.4) < 0.17 else []); if c.is_empty() or i * Mover.TICK < c[1] * 0.8: continue
				var d := Vector2(p.x - m.pos.x, p.z - m.pos.z).length(); if (0.4 if me.pace < 1.5 else 0.1) + maxf(d - 1.2, 0.0) / 4.8 + c[1] <= i * Mover.TICK + (0.3 if set_ else 0.0): _spot = [i, p, c[0], c[1]]; break
	if _spot.is_empty(): return false
	var h: Array = m.hand_at(_spot[2], -1, _spot[3]); var face := Basis(Vector3.UP, m.facing); var go: Vector3 = _spot[1] - (m.pos + face * (h[0] + Vector3(Mover._at(_spot[2], "side", _spot[3]), 0, Mover._at(_spot[2], "road", _spot[3])))); var high: float = absf(go.y); go.y = 0.0
	if _spot[0] <= int(_spot[3] * 60.0) + 1:
		var on := go.limit_length(1.25); var miss := (go - on).length() + maxf(high - 0.2, 0.0); if miss > 0.6: _spot = []; return false
		_plan = [miss, _spot[2], _spot[3], _spot[0], 0.0, 0, miss, _spot[1], 1.0]; _left = _spot[0]; _up = true; log = _plan; told = ""; m.save(_spot[2], _spot[3], _left, on); _spot = []; return true
	if m.state in ["gk_ready", "gk_side"]:
		if go.length() < 0.9: m.way1 = _toward(b); return true
		m._go("idle", 0.2)
	me.want = Vector2(go.x, go.z).normalized() * clampf(go.length() * 0.35, 0.0, 1.0) if go.length() > 0.5 else Vector2.ZERO; me.sprint = go.length() > 2.5; return true

## He has his hands to it, high up among the others: holds it, or fists it away.
func _claim(b: Ball, miss: float) -> void:
	if miss > TIPS: told = "BEATEN"; return
	saves += 1; var man: Runner = main.man; if man.ball == b: man.touch.reset(); man.ball = null
	main._free = 0.0; if miss < 0.3 and randf() < me.able.of("handling") + 0.25: caught += 1; told = "CAUGHT"; _take(b); return
	told = "PUNCHED"; var way := signf(b.vel.z) if absf(b.vel.z) > 2.0 else (1.0 if randf() < 0.5 else -1.0); var v := randf_range(9.0, 13.0); var o := randf_range(0.4, 1.0); b.curl = 0.0; b.spot = _meets(b); b._was = b.spot; b._hop = randf_range(3.0, 5.0); b.vel = Vector3(-v * cos(o), 0, way * v * sin(o)); b.skid = 1.0

## The ball is near and his place is behind him: he goes back with his eyes on it.
func _backs(b: Ball, h: Vector3) -> bool:
	var m := me.mind; var f := Vector3(sin(m.facing), 0, cos(m.facing)); var on := b.spot.x > LINE - 38.0 and h.length() > (0.35 if m.back else 0.7) and h.length() < 7.0 and f.dot(h.normalized()) < (-0.4 if m.back else -0.6)
	if not on: return false
	if not m.back:
		if m.pace > 1.0 or _faces(b) > 1.2 or m.state not in ["idle", "rest", "move", "gk_ready"]: return false
		m.back = true; m.pace = 0.3; if m.state != "move": m.running = false; m.move_from(0.25, 0.28)
	me.want = Vector2(f.x, f.z) * clampf(h.length() * 0.3, 0.3, 0.6); return true

func _walk_home(b: Ball) -> void:
	if _backs(b, _home(b)): return
	if me.mind.back: me.want = Vector2.ZERO; return
	var h := _way(me.position, me.position + _home(b)) - me.position; var d := Vector2(h.x, h.z); if d.length() > 0.7: me.want = d.normalized() * (clampf(d.length() * 0.3, 0.35, 0.75) if bold < 0.4 else clampf(d.length() * 0.3, 0.3, 1.0)); me.sprint = bold > 0.4 and d.length() > 3.0
	elif _faces(b) > 0.5: var o := _toward(b); me.want = Vector2(sin(o), cos(o)) * 0.2
## Where the ball meets his gloves. It still flies its step in this tick, so it is only set right by a hand's breadth here and never moved twice.
func _meets(b: Ball) -> Vector3: return b.spot.move_toward(_plan[7], 0.08)
