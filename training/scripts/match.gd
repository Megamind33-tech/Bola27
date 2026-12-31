class_name Match extends Node3D
## Eleven against eleven. The movement, the touches, the tackles and the saves are those of the training ground; here is who has the ball, who goes where, and the laws of the game.
const L := 52.5
const B := 34.0
const HALF := 240.0 ## seconds of play in each half; the clock shows them as 45 minutes
const FORM := [[-1.0, -0.82], [-1.0, -0.27], [-1.0, 0.27], [-1.0, 0.82], [-0.38, 0.0], [0.0, -0.46], [0.05, 0.46], [0.82, -0.8], [1.0, 0.0], [0.82, 0.8]] ## four, three, three: along the pitch, across it
const READY := ["idle", "rest", "move", "turn", "run_start", "run_stop", "cut"]

class Job: ## one man's part in it
	var side := 0; var no := 0; var home := Vector2.ZERO; var at := Vector3.ZERO; var walks := false; var run := 0.0; var fast := false; var held := 0.0; var mark: Runner; var when := 99.0; var there := Vector3.ZERO; var rest := 0.0; var beat := 0.0; var open := Vector2.ZERO; var idle := 0.0; var drift := Vector2.ZERO; var gear := 0; var yellow := 0; var fouls := 0; var out := false; var wall := -1; var sees := false; var steals := 0
class Team:
	var men: Array[Runner] = []; var dir := 1.0; var score := 0; var name := ""; var gk: Runner; var keeper: Keeper; var kc := Seen.new(); var duel: Duel; var dc := Seen.new(); var press: Runner; var goal: Goal; var last := 0.0; var nerve := 0.15; var look := 0; var lost := 99.0; var saved := 0; var hunt := false; var second: Runner; var holds := 0.0; var bides := 1.5; var on: Runner
class Seen: ## what a goalkeeper or a tackler needs to know: himself and one other man
	var man: Runner; var mate: Runner; var ball: Ball; var goal: Goal; var _free := 0.0; var balls := []

var sides: Array[Team] = []
var men: Array[Runner] = []
var goals: Array[Goal] = []
var ball: Ball
var ground := Ground.new()
var cam := Camera3D.new()
var sounds := Sounds.new()
var hud: Hud
var holder: Runner ## who plays the ball now, or runs to it
var me: Runner ## the man under the thumb
var user := 0 ## his side; -1 = nobody plays, both sides are led by the game
var last := 0 ## the side that touched it last
var phase := "kickoff" ## kickoff, play, dead, set, goal, half, over
var _t := 0.0
var _set := {} ## the free kick, corner, throw or goal kick to be taken
var clock := 0.0
var half := 1
var stick := Vector2.ZERO ## where the thumb points, on the pitch
var sprint := false
var idle := 0.0
var pressing := false ## his thumb is on PRESS
var hunting := false ## on TEAM PRESS: the next man goes too
var calling := false ## on KEEPER: he is called out of his goal
var _n := 0
var swept := 0
var _road := PackedVector3Array()
var _look := Vector3.ZERO
var _quiet := 0.0 ## seconds during which nobody takes it off anybody
var _off: Runner = null ## stood offside when the ball was played to him
var _kicker: Runner
var _since := 9.0 ## since the last kick
var _hits := [0, 0]
var _scorer: Runner
var _wait := 0.0 ## the others keep off until the kick-off is taken
var stats := {"cards": [0, 0], "passes": [0, 0], "good": [0, 0], "shots": [0, 0], "tackles": [0, 0], "fouls": [0, 0], "corners": [0, 0], "offside": [0, 0], "throws": [0, 0]}
var cost := 0.0
var replay: Replay
var law: Referee
var _swerves := [] ## a free kick at goal: [who, where he wants it, how hard]
var cost_step := 0.0

static func flat(v: Vector3) -> Vector2: return Vector2(v.x, v.z)
static func flat_up(a: float) -> Vector3: return Vector3(sin(a), 0, cos(a))
static func up(v: Vector2) -> Vector3: return Vector3(v.x, 0, v.y)
func of(r: Runner) -> Team: return sides[r.job.side]
func everyone() -> Array[Runner]: var a := men.duplicate(); a.append(law.man); return a
func foes(r: Runner) -> Team: return sides[1 - r.job.side]

func _ready() -> void:
	var sun := Ground.light(self); add_child(Pitch.new(-sun.basis.z)); add_child(ground)
	for s in [1.0, -1.0]: var g := Goal.new(); add_child(g); g.side = s; g.position = Vector3(L * s, 0, 0); g.rotation.y = 0.0 if s > 0.0 else PI; goals.append(g); Pitch.cast(g)
	ball = Ball.new(); add_child(ball); Pitch.cast(ball); ball.goal = goals[0]
	Looks.KITS.merge(Ground.KITS, true)
	for i in 2:
		var s := Team.new(); sides.append(s); s.dir = 1.0 if i == 0 else -1.0; s.name = ["BLU", "RED"][i]
		for k in 11:
			var r := Runner.new(); r.face = i * 11 + k; r.number = [1, 2, 4, 5, 3, 6, 8, 10, 11, 9, 7][k]; r._off_beat = (k + i) % 2 == 0; r.looks = ("home" if i == 0 else "away") if k > 0 else ("keeper1" if i == 0 else "keeper2"); r.looks += "" if k % 3 == 0 else ("_b" if k % 3 == 1 else "_c"); add_child(r); sounds.hear(r); var j := Job.new(); j.side = i; j.no = k; r.job = j; men.append(r); s.men.append(r)
			if k > 0: j.home = Vector2(FORM[k - 1][0], FORM[k - 1][1])
			_gifts(r, k); r.watch = ball; r.touch.still_on = _still_on
		s.gk = s.men[0]; s.keeper = Keeper.new(s.kc); s.duel = Duel.new(s.dc); s.kc.ball = ball; s.dc.ball = ball; s.dc.balls = [ball]
	add_child(sounds); sounds.crowd(); add_child(cam); cam.fov = 21.5; cam.far = 700.0; cam.near = 0.5
	if OS.has_feature("mobile"): add_child(Quality.new(sun))
	law = Referee.new(self); replay = Replay.new(self); hud = Hud.new(self); add_child(hud); _ends(); kickoff(0)

## What each place asks of a man. Nobody can do everything.
## Until there are clubs, both sides get the same gifts: a match is decided on the pitch.
func _gifts(r: Runner, k: int) -> void:
	var rg := RandomNumberGenerator.new(); rg.seed = hash([1, k, 7]); var c := {}
	for q in ["passing", "long_ball", "finishing", "long_shot", "control", "balance", "strength", "power", "dribbling", "sliding", "tackling"]: c[q] = clampf(0.7 + rg.randf_range(-0.1, 0.1), 0.0, 1.0)
	var up_: Array = {0: ["reach", "reflexes", "handling", "distribution"], 1: ["passing", "sliding"], 2: ["strength", "sliding", "tackling"], 3: ["strength", "sliding", "tackling"], 4: ["passing", "sliding"], 5: ["tackling", "passing", "strength"], 6: ["passing", "long_ball", "control"], 7: ["passing", "long_shot", "control"], 8: ["dribbling", "control"], 9: ["finishing", "power", "strength"], 10: ["dribbling", "finishing"]}[k]
	for q in up_: c[q] = clampf(c.get(q, 0.72) + 0.16, 0.0, 0.97)
	c.strength = clampf(c.strength + (r.mind.mass - 76.0) * 0.011, 0.0, 0.99) # weight counts, shoulder to shoulder
	c["weak_foot"] = rg.randf_range(0.4, 0.85); r.able.can = c; r.able.foot = 0 if k in [1, 8] or rg.randf() < 0.15 else 1; r.mind.skill = c.dribbling * 0.75; r.mind.best = Mover.TOP * (rg.randf_range(1.0, 1.08) if k in [1, 4, 8, 9, 10] else rg.randf_range(0.93, 1.02)) * 1.08; r.mind.burst = rg.randf_range(0.95, 1.1)

func _ends() -> void: # which goal each side attacks
	for s in sides: s.goal = goals[0] if s.dir > 0.0 else goals[1]; s.kc.goal = goals[1] if s.dir > 0.0 else goals[0]; s.keeper.side = -s.dir; s.gk.fence = s.kc.goal

func _drop() -> void: # nobody has it
	_opening = false
	for r in men:
		if r.ball: r.touch.reset(); r.ball = null
	holder = null

func _own(r: Runner, wait: bool) -> void:
	if holder and holder != r: holder.touch.reset(); holder.ball = null
	holder = r; r.ball = ball; r.job.held = 0.0; if wait: r.touch.expect()
	else: r.touch.reset()

## The ball is at his feet.
func has(r: Runner) -> bool: return r != null and r.ball == ball and r.touch.mine() and ball.spot.y < 0.9 and flat(ball.spot - r.mind.pos).length() < 2.3

func _place(r: Runner, p: Vector3, face: Vector3) -> void:
	r.touch.reset(); r.ball = null; r.pace = 0.0; r.mind.back = false; r.drops = false; r.want = Vector2.ZERO; r.sprint = false; r.job.walks = false; r.job.run = 0.0; r.position = Vector3(p.x, 0, p.z); var d := face - p; r.facing = atan2(d.x, d.z); r.mind._go("idle", 0.2)

func _first(s: Team) -> Runner:
	for k in [9, 10, 8, 6, 5]: if not s.men[k].job.out: return s.men[k]
	return s.men[1]

func kickoff(who: int) -> void:
	phase = "kickoff"; if _foot: _hands()
	_from = ""; _set = {}; _t = 0.0; _drop(); _opening = true; ball.held = false; ball.put(Vector3.ZERO); _off = null; last = who; _hits = [goals[0].hit, goals[1].hit]
	for s in sides:
		for r in s.men:
			r.job.wall = -1; if r.job.out: _gone(r); continue
			var h: Vector2 = r.job.home; var x := -8.0 + (h.x - 1.0) * 13.5; if r.job.no == 0: x = -L + 1.2
			var p := Vector3(minf(x, -1.5) * s.dir, 0, h.y * 27.0 * s.dir)
			if s == sides[who] and r == _first(s): p = Vector3(-1.5 * s.dir, 0, -0.3 * s.dir)
			elif s == sides[who] and r.job.no == (10 if _first(s).job.no != 10 else 8): p = Vector3(-2.5 * s.dir, 0, 7.0 * s.dir)
			elif s != sides[who] and p.length() < 10.0: p = p.normalized() * 10.2 if p.length() > 0.1 else Vector3(-10.2 * s.dir, 0, 0)
			_place(r, p, Vector3(p.x + s.dir * 10.0, 0, p.z * 0.8))
		if s.keeper.me: s.keeper.stop()
		s.keeper._goals = s.kc.goal.hit; s.kc.man = s.men[2]; s.keeper.start(s.gk); s.duel.told = ""; s.press = null
	_look = Vector3.ZERO; var k := _first(sides[who]); _own(k, false); k.touch.still = true; k.touch._back = 1.5; _once = null; me = k if who == user else _first(sides[maxi(user, 0)]); _swerves = []; law.place(Vector3(-7.0 * sides[who].dir, 0, -9.0)); law.who = null; law.man.meets = null; for r in men: r.meets = null

# --- the Laws of the Game while the ball is not in play (theifab.com, laws 8 and 13 to 17)
var _opening := false ## from the placing of the men until the kick-off is struck
var _from := "" ## the restart the last kick was, if it was one
const NEAR := 9.15
func waiting() -> bool: return _opening or phase in ["dead", "set"] and not _set.is_empty()
func taker() -> Runner: return holder if _opening else _set.get("man")

## The nearest place to p where r may stand until the ball is struck; more: how much further away than he must.
func lawful(r: Runner, p: Vector3, more := 0.0) -> Vector3:
	if not waiting() or r == taker(): return p
	var d := of(r).dir; var q := Vector3(p.x, 0, p.z)
	if _opening: # everybody in his own half, the others outside the circle
		if holder and r.job.side != holder.job.side: q = _outside(q, Vector3.ZERO, NEAR + more, -d)
		q.x = minf(q.x * d, -0.3 - more) * d; return q
	var at := Vector3(_set.at.x, 0, _set.at.z); var ours: bool = r.job.side == _set.side; var e: float = sides[_set.side].dir
	match _set.kind:
		"penalty": # all but two: outside the area and the arc, behind the ball
			if r.job.no == 0: return p
			q.x = minf(q.x * e, L - 16.5 - 0.3 - more) * e; q = _outside(q, at, NEAR + more, -e)
		"goalkick": if not ours: q = _off_area(q, -e, more)
		"throw": if not ours: q = _outside(q, at, 2.0 + more, 0.0)
		_:
			if ours:
				if _set.get("wall", 0) >= 3 and _set.kind == "free": # a metre from the wall
					for m in foes(r).men: if m.job.wall >= 0 and flat(m.position - at).length() < 11.0: q = _outside(q, m.position, 1.0 + more * 0.3, -e)
			else:
				if r.job.no > 0 or absf(p.x) < L - 0.8: q = _outside(q, at, NEAR + more, e)
				if at.x * e < -L + 16.5 and absf(at.z) < 20.16: q = _off_area(q, -e, more)
	return q
func _outside(q: Vector3, c: Vector3, far: float, e: float) -> Vector3:
	var d := Vector3(q.x - c.x, 0, q.z - c.z); var l := d.length(); if l >= far: return q
	return Vector3(c.x, 0, c.z) + (d / l if l > 0.4 else Vector3(e, 0, 0) if e != 0.0 else Vector3(0, 0, -signf(c.z))) * far
func _off_area(q: Vector3, e: float, more: float) -> Vector3: # e: the end the area is at
	var x := L - 16.5 - 0.2 - more; var z := 20.16 + 0.2 + more; if q.x * e <= x or absf(q.z) >= z: return q
	return Vector3(q.x, 0, z * signf(q.z)) if z - absf(q.z) < q.x * e - x and absf(q.z) > 1.0 else Vector3(x * e, 0, q.z)

## Whatever he has in mind: he goes no nearer than he may, and gets out of the way if he is too near.
func _heed(r: Runner) -> void:
	if r.job.out or r == taker() or r.job.no == 0 and _opening: return
	if _opening and not (r == me and user >= 0 and idle < 6.0): r.want = Vector2.ZERO; r.sprint = false; return # they stand and wait for it
	var p := Vector3(r.position.x, 0, r.position.z); var ok := lawful(r, p)
	if ok.distance_to(p) > 0.02: var d := flat(lawful(r, p, 0.6) - p); r.want = d.normalized() * clampf(0.45 + d.length() * 0.12, 0.5, 1.0); r.sprint = d.length() > 5.0; return
	var on := p + up(r.want) * (0.25 + r.pace * 0.35); on.y = 0.0; var off := lawful(r, on) - on; off.y = 0.0
	if off.length() < 0.01: return
	var n := flat(off).normalized(); var into := r.want.dot(n); if into < 0.0: r.want -= n * into
	r.sprint = false; if r.want.length() < 0.2: r.want = Vector2.ZERO
## A team mate has played it to his goalkeeper: he may not touch it with his hands (law 12), he plays on with his feet.
var _foot: Runner
func _to_him(r: Runner) -> void:
	if r.job.no != 0 or not is_instance_valid(sides[r.job.side].keeper.me): return
	_foot = r; sides[r.job.side].keeper.stop(); if r.state.begins_with("gk"): r.mind._go("idle", 0.2)
func _hands() -> void: var k := of(_foot).keeper; var g := _foot; _foot = null; if k.me == null: k.start(g)
func _with_feet() -> void:
	var r := _foot; if phase != "play" or holder and holder != r or r.touch.away > 0.2: _hands(); return
	if holder == null: _own(r, false)
	if r.touch.coming or r.touch.away >= 0.0 or r.touch.asked != "" or r.state == "kick": r.want = Vector2.ZERO; r.sprint = false; return
	if not has(r): var d := flat(ball.spot + ball.vel * 0.3 - r.position); r.want = d.normalized(); r.sprint = d.length() > 2.0; return
	r.want = Vector2(of(r).dir, 0) * 0.3; r.sprint = false; var b := _choice(r, false)
	if b.is_empty() or b[0] < 0.2 or _nearest(r.position, 1 - r.job.side).position.distance_to(r.position) < 6.0: r.touch.ask("lob", 0.9, _far(r)) # away with it
	else: r.touch.ask(b[1], b[2], b[3])
func _far_enough() -> bool:
	if _set.get("kind", "") == "penalty": var g := sides[1 - _set.side].gk.position; if absf(g.x) < L - 0.7 or absf(g.z) > 0.6: return false
	return not men.any(func(q): return not q.job.out and q.job.no > 0 and flat(lawful(q, q.position) - q.position).length() > 0.05)

func _physics_process(_d: float) -> void: pass
func _process(dt: float) -> void: tick(minf(dt, 0.1))

func tick(dt: float) -> void:
	var t0 := Time.get_ticks_usec(); _n += 1; _t += dt; idle += dt; _quiet = maxf(_quiet - dt, 0.0); _since += dt; _wait = 0.0 if _since < 1.0 and phase == "play" else maxf(_wait - dt, 0.0)
	ball.goal = goals[0] if ball.spot.x > 0.0 else goals[1]
	for s in sides: s.kc._free += dt
	match phase:
		"kickoff":
			if _t > 1.4: phase = "play"; sounds.whistle(1); _wait = 6.0
		"dead": _dead(dt)
		"set": _taking(dt)
		"goal":
			if _t > 6.6 and replay.ready(): hud.wipe(func(): phase = "replay"; _t = 0.0; replay.start()); _t = -99.0
			elif _t > 7.5: kickoff(1 - _scorer.job.side if _scorer else 0)
		"replay":
			if not hud.wiping and (not replay.show(dt, cam) or _skip): _skip = false; hud.wipe(func(): replay.stop(); _cut = 0.0; kickoff(1 - _scorer.job.side if _scorer else 0))
			hud.tick(dt); return
		"half":
			if _t > 5.0: half = 2; clock = HALF; for s in sides: s.dir = -s.dir; 
			if half == 2: _ends(); kickoff(1); return
	if phase == "play" and not _opening: clock += dt; _whistle()
	if phase in ["play", "set"] or phase == "goal" and _t > -9.0 and _t < 1.3: replay.keep(dt)
	else: replay.rest()
	_think(dt); var t1 := Time.get_ticks_usec(); var stop := waiting()
	for r in men:
		if r.job.out: continue
		r.easy = r.job.no > 0 and r != holder and r != me and r.position.distance_squared_to(ball.spot) > 144.0
		if not stop: r.step(dt); continue
		_heed(r); var was := lawful(r, r.position); var fine := flat(was - r.position).length() < 0.02; r.step(dt)
		if fine and r != taker() and r.job.no > 0: var ok := lawful(r, r.position); r.position.x = ok.x; r.position.z = ok.z
	law.tick(dt)
	cost_step = lerpf(cost_step, (Time.get_ticks_usec() - t1) / 1000.0, 0.05)
	_apart(); _over(); _ball(dt); _camera(dt)
	for r in men: r.seen_from(cam)
	law.man.seen_from(cam); hud.tick(dt); cost = lerpf(cost, (Time.get_ticks_usec() - t0) / 1000.0, 0.05)

func _whistle() -> void:
	if clock >= HALF * half and (holder == null or absf(ball.spot.x) < 36.0): phase = "half" if half == 1 else "over"; _t = 0.0; sounds.whistle(2 if half == 1 else 3); hud.say("HALF TIME" if half == 1 else "FULL TIME", 5.0)

# --- the ball: whose it is
func _ball(dt: float) -> void:
	for s in sides:
		if s.keeper.me and s.keeper.holds: # he has it in his hands
			if holder: holder.touch.reset(); holder.ball = null; holder = null
			ball.show_at(1.0); last = s.gk.job.side; _off = null; _since = 1.0; return
	if ball.held: ball.show_at(1.0); return
	if holder and holder.ball != ball: holder = null # a tackle took it
	if holder == null: # a goalkeeper has played it out to somebody
		for r in men: if r.ball == ball: holder = r
	var h := holder
	if h:
		if h.touch.mine() or h.touch.trap > -99: last = h.job.side
		if h.touch.away >= 0.0 and h.touch.away < 0.03: _kicked(h)
		if h.touch.passed and h.touch.away > 0.08:
			var to: Runner = h.touch.passed; if _from not in ["throw", "corner", "goalkick"]: _off = to if _offside(to, h) else null
			h.touch.reset(); h.ball = null; holder = null; if phase != "goal": _own(to, true); _to_him(to)
		elif h.touch.away > 0.22: h.touch.reset(); h.ball = null; holder = null
	if holder == null: ball.tick(); ball.show_at(1.0)
	for s in sides:
		if s.keeper.me: s.keeper.solid(ball)
		if s.keeper.saves != s.saved: s.saved = s.keeper.saves; last = s.gk.job.side; _once = null; _good = [] # he has touched it last: behind, it is a corner
	if ball.vel.length() > 5.0:
		for r in men: if r != holder and (r != _kicker or _since > 0.3) and r.job.no > 0 and Flesh.stop(r, ball, true): last = r.job.side; _once = null; if _foot and r.job.side != _foot.job.side: _hands()
	sounds.watch([ball]); if phase != "play": return
	if _laws(): return
	if has(holder):
		if holder != _once: _once = null
		if holder == _off: stats.offside[holder.job.side] += 1; _foul("OFFSIDE", 1 - holder.job.side, holder.position); return
		if _off and holder != _off: _off = null
		if _quiet <= 0.0: _poked()
	elif _n % 5 == 0: _race()

func _kicked(h: Runner) -> void:
	if _kicker == h and _since < 0.2: return
	_kicker = h; _since = 0.0; last = h.job.side; _once = h if phase == "set" or _opening else null; _from = _set.get("kind", "") if phase == "set" else ""; _opening = false; _wait = 0.0
	if not _swerves.is_empty():
		if _swerves[0] == h: _swerve(h, _swerves[1], _swerves[2])
		_swerves = []
	if h.touch.passed and h.job.no >= 5 and phase == "play" and randf() < 0.4: h.job.run = randf_range(1.6, 2.6) # he plays it and goes
	if h.touch.passed: stats.passes[last] += 1; h.touch.passed.job.rest = 0.0; _good = [last, h.touch.passed]
	elif ball.vel.length() > 14.0 and ball.vel.x * of(h).dir > 6.0: stats.shots[last] += 1; _good = []
var _good := []
var _once: Runner ## took the kick: he may not touch it again before somebody else has

## Nobody has it under control: who gets to it first?
func _race() -> void:
	_road = ball.flight(150); var v := flat(ball.vel).length(); var best: Runner = null; var t := 99.0
	for r in men:
		var j: Job = r.job; j.when = 99.0; if j.no == 0 and r != _foot or r.state not in READY and r != holder and not r.mind.early: continue
		if r == _once and _since < 8.0 or r == _kicker and _since < 0.5: continue
		var takes: bool = r == holder and r.touch.coming and flat(ball.spot - r.mind.pos).length() < 3.0 # it is nearly with him: he slows for it, he does not run past it
		var pos := flat(r.mind.pos) + flat(r.mind.velocity()) * (0.08 if takes else 0.25); var slow := 0.0 if r == holder else (0.25 if _kicker == null or j.side == _kicker.job.side else 0.4) + (0.35 if r.pace < 2.0 else 0.0) + maxf(0.35 - _since, 0.0) + j.beat + 0.22 * gentle(j.side)
		var react := maxf(0.4 - _since, 0.0) if _kicker and j.side != _kicker.job.side and v > 7.0 else 0.0 # nobody takes a ball struck past him from two metres before he has seen it go; if it hits him, it hits him
		for i in range(0, 150, 6):
			var p := _road[i]; if p.y > 1.9: continue
			var d := maxf(pos.distance_to(flat(p)) - (0.9 if takes else 0.5), 0.0); var need := (react if d < 0.3 else maxf(slow, react)) + d / 5.7
			if need <= i * Mover.TICK + 0.02 or i == 144 and absf(p.x) < L and absf(p.z) < B: j.when = maxf(i * Mover.TICK, need); j.there = p; break
		if j.when < t: t = j.when; best = r
	for s in sides: # is it the goalkeeper's?
		var k := s.keeper; k.claims = false; if k.me == null or not k._plan.is_empty(): continue
		for i in range(0, 150, 6):
			var p := _road[i]; if absf(p.z) > 15.0 or p.x * -s.dir < L - 16.0 or p.y > 0.6 or absf(p.x) > L - 0.2: continue
			if flat(p - k.me.position).length() / 4.8 + 0.4 < i * Mover.TICK + 0.05 or i == 144 and v < 3.0: k.claims = maxf(i * Mover.TICK, flat(p - k.me.position).length() / 4.8 + 0.4) < t - 0.15 and last != s.men[0].job.side; break
		if k.claims:
			if holder: holder.touch.reset(); holder.ball = null; holder = null
			return
		if last == s.men[0].job.side or _foot or best == null or best.job.side == s.men[0].job.side: continue
		for i in range(0, 150, 6): # behind his last man but out of his area: he comes out and clears it with his feet
			var p := _road[i]; var g := (L + p.x * s.dir); if p.y > 0.5 or g > 32.0 or g < 14.0 or absf(p.z) > 24.0: continue
			var need := maxf(flat(p - k.me.position).length() - 0.6, 0.0) / 5.6 + 0.45; if need > i * Mover.TICK + 0.05 and i < 144: continue
			if maxf(need, i * Mover.TICK) < t - 0.3:
				if holder: holder.touch.reset(); holder.ball = null; holder = null
				_foot = s.gk; k.stop(); if s.gk.state.begins_with("gk"): s.gk.mind._go("idle", 0.15)
				s.gk.job.when = need; s.gk.job.there = p; swept += 1; _own(s.gk, false); return
			break
	if best == null or best == holder or best.state not in READY: return # (a tackler who has just won it is nearly up: it is his)
	if v > 15.0 and t < 0.45: return # too hard to be taken like that: it goes by, or hits him
	if holder and (holder.state in ["kick", "thigh", "chest", "head", "nod", "volley", "bike"] or holder.touch.trap > -99 and (holder.job.side == best.job.side or flat(ball.spot - best.mind.pos).length() > 0.9) or holder.job.when < t + 0.22): return
	if holder and holder.job.side == best.job.side and holder.touch.coming and holder.job.when < 5.0: return
	_take(best)

func _take(r: Runner) -> void:
	var v := flat(ball.vel).length(); var d := flat(ball.spot - r.position).length(); if _good and r.job.side != _good[0]: _good = []
	_own(r, ball.spot.y > 0.45 or ball._hop > 2.0 or v > 4.0 and not (d < 1.5 and v < 7.0))

## A dribbler who lets it run too far from him loses it to whoever stands there.
func _poked() -> void:
	if _good: stats.good[_good[0]] += 1 if holder.job.side == _good[0] else 0; _good = []
	var mine := flat(ball.spot - holder.position).length(); if holder.state == "kick": return
	for r in foes(holder).men:
		if r.job.no == 0 or r.state not in READY: continue
		var d := ball.spot - r.position; d.y = 0.0; var l := d.length()
		if not (l < 0.62 and l < mine - 0.12 and d.dot(Vector3(sin(r.facing), 0, cos(r.facing))) > 0.1): r.job.steals = 0; continue
		r.job.steals += 1 if r.mind.velocity().distance_to(holder.mind.velocity()) < 2.5 else 0 # it takes a moment to get a foot round it, and nobody does it running past at full speed
		if r.job.steals > (5 if r == me and user >= 0 else 11): r.job.steals = 0; _quiet = 0.7; stats.tackles[r.job.side] += 1; _own(r, false); return

# --- the laws
func _laws() -> bool:
	for i in 2:
		if goals[i].hit != _hits[i]: _hits[i] = goals[i].hit; _goal(i); return true
	var p := ball.spot
	if absf(p.z) > B + 0.12 and absf(p.x) < L + 0.12: _stop("throw", 1 - last, Vector3(clampf(p.x, -L + 0.5, L - 0.5), 0, signf(p.z) * (B + 1.0))); return true
	if absf(p.x) > L + 0.12 and not (absf(p.z) < Goal.W and p.y < Goal.H and absf(p.x) < L + 2.2):
		var end := signf(p.x); var def := 0 if sides[0].dir * end < 0.0 else 1
		if last == def: _stop("corner", 1 - def, Vector3(end * (L - 0.25), 0, (signf(p.z) if p.z != 0.0 else 1.0) * (B - 0.25))); stats.corners[1 - def] += 1
		else: _stop("goalkick", def, Vector3(end * (L - 5.4), 0, 4.5 * (signf(p.z) if p.z != 0.0 else 1.0)))
		return true
	for s in sides:
		if s.duel.told == "FOUL":
			s.duel.told = ""; var by: Runner = s.dc.man; var at: Vector3 = s.dc.mate.position; stats.fouls[by.job.side] += 1; _judge(by, at)
			if at.x * s.dir < -36.0 and absf(at.z) < 20.0: _stop("penalty", 1 - by.job.side, Vector3(-s.dir * (L - 11.0), 0, 0)); hud.say("PENALTY", 2.0)
			else: _foul("FOUL", 1 - by.job.side, at)
			return true
	return false

func _foul(what: String, to: int, at: Vector3) -> void: _stop("free", to, Vector3(clampf(at.x, -L + 1.0, L - 1.0), 0, clampf(at.z, -B + 1.0, B - 1.0))); hud.say(what, 1.8); sounds.whistle(1)

## Is it worth a card? A slide that takes the man, a foul on a man who was through, or one too many.
func _judge(by: Runner, at: Vector3) -> void:
	var j: Job = by.job; j.fouls += 1; var s := of(by); var through := at.x * s.dir < -18.0 and absf(at.z) < 22.0 and not s.men.any(func(q): return q != by and q.job.no > 0 and q.position.x * s.dir < at.x * s.dir - 1.0 and absf(q.position.z - at.z * 0.6) < 9.0)
	var c := 0.8 if through else (0.4 if by.state in ["slide", "rise"] else 0.12) + (0.35 if j.fouls > 2 else 0.0)
	if j.yellow > 0: c *= 0.45
	if randf() > c: return
	j.yellow += 1; law.book(by, j.yellow > 1); stats.cards[j.side] += 1

## The card has been shown.
func shown() -> void:
	for s in sides:
		for r in s.men: if r.job.yellow > 1 and not r.job.out: hud.wipe(func(): _off_you_go(r))
func _off_you_go(r: Runner) -> void:
	r.job.out = true; if r.ball: r.touch.reset(); r.ball = null; holder = null
	if _set.get("man") == r: _set.man = null; phase = "dead"; _t = 0.0; _set.ready = false
	_gone(r); if r == me: me = _closest(r)
func _gone(r: Runner) -> void: r.visible = false; r.touch.reset(); r.ball = null; r.want = Vector2.ZERO; r.position = Vector3(L * of(r).dir, 0, -95.0)

func _goal(i: int) -> void:
	var s := sides[0] if sides[0].goal == goals[i] else sides[1]; s.score += 1; phase = "goal"; _t = 0.0; replay.mark(goals[i]); _scorer = _kicker if _kicker and _kicker.job.side == sides.find(s) else s.men[9]; hud.say("GOAL!", 3.5); for q in sides: q.keeper.stop()
	sounds.roar(); ground.joy = 1.4; _set = {}
	_drop()

func _stop(kind: String, who: int, at: Vector3) -> void:
	if _foot: _hands()
	phase = "dead"; _t = 0.0; _off = null; _set = {"kind": kind, "side": who, "at": at, "man": null, "ready": false}; if kind == "throw": stats.throws[who] += 1
	if kind == "penalty": sounds.whistle(1)
	if holder: holder.touch.reset(); holder.ball = null; holder = null
	_swerves = []; for r in men: r.job.wall = -1
	if kind == "free": _wall_up(sides[1 - who], at)

## They line up between the ball and the near side of their goal: the nearer it is, the more of them.
func _wall_up(s: Team, at: Vector3) -> void:
	var g := Vector3(-s.dir * L, 0, 0); var d := g - at; d.y = 0.0; var l := d.length(); if l > 33.0 or absf(at.z) > 24.0: return
	var n := 5 if l < 21.0 else 4 if l < 25.0 else 3 if l < 29.0 else 2; _set.wall = n; _set.near = Vector3(g.x, 0, clampf(at.z * 0.35, -2.4, 2.4)) if absf(at.z) > 3.0 else Vector3(g.x, 0, 1.8 if randf() < 0.5 else -1.8)
	var k := 0
	for no in [6, 10, 5, 9, 7, 8]:
		var r := s.men[no]; if r.job.out or r == me and user >= 0 and idle < 6.0 or k >= n: continue
		r.job.wall = k; k += 1
func _in_wall(r: Runner) -> Vector3:
	var at: Vector3 = _set.at; var d: Vector3 = _set.near - at; d.y = 0.0; d = d.normalized(); return at + d * 9.25 + d.cross(Vector3.UP) * (r.job.wall - (_set.wall - 1) * 0.5) * 0.64

## Struck with the inside of the foot: up over the wall, round it, and down again. The flight is worked out before; how well he does it is up to him.
func _swerve(r: Runner, to: Vector3, v: float) -> void:
	var p := ball.spot; var d := to - p; var far := Vector2(d.x, d.z).length(); var way := atan2(d.x, d.z); var lift := 0.22; var bend := 0.24 if r.touch.foot == 1 else -0.24; var x := absf(d.x)
	for again in 5:
		var clear := true
		for i in 7:
			ball.spot = p; ball.kick(way, v, lift, bend); var w := ball.flight(120); var end := w[-1]; var over := 9.0
			for q in w:
				if absf(q.x - p.x) >= x: end = q; break
				if over == 9.0 and flat(q - p).length() > 9.25: over = q.y
			way += clampf(wrapf(atan2(to.x - p.x, to.z - p.z) - atan2(end.x - p.x, end.z - p.z), -PI, PI), -0.3, 0.3); lift = clampf(lift + (to.y - end.y) / far * 0.85, 0.02, 0.7); clear = over > 2.12
		if clear or _set_wall == 0: break
		v *= 0.93
	var art: float = r.able.of("long_shot"); ball.spot = p; ball.kick(way + randfn(0.0, 0.085 - 0.055 * art), v, lift + randfn(0.0, 0.065 - 0.035 * art), bend); ball._was = p
var _set_wall := 0

func _dead(_dt: float) -> void: # the ball is out: somebody goes to fetch it
	var s: Team = sides[_set.side]
	if _set.man == null and _t > 0.4:
		var best := 1e9
		for r in s.men:
			if (r.job.no == 0) != (_set.kind == "goalkick") or r.state not in READY and not r.state.begins_with("gk"): continue
			var d := r.position.distance_to(_set.at) + (12.0 if r.job.no in [2, 3, 9] and _set.kind in ["throw", "corner"] else 0.0) + (0.0 if r.job.no in [6, 7, 9] or _set.kind != "penalty" else 40.0)
			if d < best: best = d; _set.man = r
		if _set.kind == "goalkick" and s.keeper.me: s.keeper.stop()
	if _set.man and _t > 0.8: ball.held = false; ball.put(_set.at); ball.show_at(1.0); phase = "set"; _t = 0.0; _set.went = false
	if _set.man and s == sides[maxi(user, 0)] and user >= 0 and _set.man.job.no > 0: me = _set.man

func _taking(dt: float) -> void: # and plays it in
	var r: Runner = _set.man; var s: Team = sides[_set.side]; var at: Vector3 = _set.at; var away := Vector3(s.dir, 0, 0)
	if _set.kind == "throw": away = Vector3(s.dir * 0.5, 0, -signf(at.z)).normalized()
	elif _set.kind == "corner": away = Vector3(-s.dir * 0.2, 0, -signf(at.z)).normalized()
	elif _set.kind == "penalty": away = Vector3(s.dir, 0, 0)
	else: away = (Vector3(s.dir * L, 0, 0) - at).normalized()
	if _set.kind == "throw" and not _set.ready: _fetch(r, away, dt); return
	if not _set.ready:
		var side_: float = atan2(away.x, away.z); var back := at if _set.kind == "throw" else r.touch.start_at(ball, side_); var d := flat(back - r.position)
		if _set.kind != "throw" and flat(at - r.position).dot(flat(away)) < 0.4 and d.length() > 0.5 and flat(at - r.position).length() < 6.0: d = flat(at - away * 1.6 + away.cross(Vector3.UP) * 1.6 * signf(away.cross(Vector3.UP).dot(r.position - at)) - r.position)
		r.want = d.normalized() * clampf(d.length() * 0.34, 0.3, 1.0); r.sprint = d.length() > 5.0
		if d.length() < 0.45: r.want = Vector2.ZERO; r.sprint = false; _turn(r, r.position + (away if _set.kind == "throw" else Vector3(sin(r.touch.heading(side_)), 0, cos(r.touch.heading(side_)))) * 5.0)
		var off := absf(wrapf((side_ if _set.kind == "throw" else r.touch.heading(side_)) - r.facing, -PI, PI))
		if d.length() < 0.5 and off < 0.75 and r.pace < 0.5 or _t > 6.0:
			if _t > 6.0: _place(r, back, back + (away if _set.kind == "throw" else flat_up(r.touch.heading(side_))))
			_set.ready = true; _t = 0.0
			if _set.kind == "throw": r.mind._go("idle", 0.25)
			else: _own(r, false); r.touch.still = true; r.touch._back = Touch.BACK
		return
	r.want = Vector2.ZERO; r.sprint = false; r.mind.still = 0.0
	if law.busy() and not _set.went: _t = 0.0; return # first the card
	if _set.kind == "throw": _throw(r, dt); return
	if not _set.went:
		if r.ball != ball: ball.put(at); _own(r, false); r.touch.still = true # it was knocked away before he took it
		var by_hand: bool = r.job.side == user and idle < 15.0 and r.job.no > 0
		if by_hand and _t < 9.0:
			if r.touch.asked != "": _set.went = true
			return
		if _t < (0.8 if _set.kind != "corner" else 1.6): return
		if _t < 9.0 and not _far_enough(): return # the others are still too near
		if _set.has("wall") and _t < 6.0 and sides[1 - _set.side].men.any(func(q): return q.job.wall >= 0 and flat(q.position - _in_wall(q)).length() > 0.5): return
		if _set.kind == "corner" and _t < 8.0: # he waits for them to come up
			var up_ := 0
			for m in s.men: if m != r and m.job.no > 0 and m.position.x * s.dir > L - 17.0 and absf(m.position.z) < 17.0: up_ += 1
			if up_ < 4: return
		_set.went = true
		if _set.kind == "goalkick" or _set.kind == "free" and at.x * s.dir < 12.0 and randf() < 0.3: var to := _far(r); r.touch.ask("lob", 0.9, to)
		elif _set.kind == "corner": r.touch.ask("lob", 0.8, _box(r))
		elif _set.kind == "penalty": _shoot(r, randf_range(0.2, 0.6))
		elif flat(s.goal.position - at).length() < 30.0 and absf(at.z) < 17.0: _curls(r, (1.0 if randf() < 0.5 else -1.0) * (Goal.W - 0.55), randf_range(0.9, 2.15), randf_range(0.3, 0.7))
		else:
			var b := _choice(r, true); if b.is_empty(): r.touch.ask("lob", 0.7, _far(r))
			else: r.touch.ask(b[1], b[2], b[3])
	if r.touch.away >= 0.0 or holder != r or _t > 14.0: for q in men: q.job.wall = -1
	if r.touch.away >= 0.0 or holder != r or _t > 14.0: _played()

func _curls(r: Runner, z: float, y: float, p: float) -> void:
	var g := of(r).goal.position; _set_wall = _set.get("wall", 0); _swerves = [r, Vector3(g.x, y, z), lerpf(21.0, 27.0, p)]; r.touch.ask("hard", p, null, false, atan2(g.x - r.position.x, z - r.position.z))
func _played() -> void:
	var s: Team = sides[_set.side]; if _set.kind == "goalkick": s.keeper.start(s.gk)
	_set = {}; phase = "play"

func _far(r: Runner) -> Runner: return of(r).men[[9, 8, 10, 6].filter(func(k): return not of(r).men[k].job.out and of(r).men[k] != r).pick_random()]
func _box(r: Runner) -> Runner: # who stands best in front of goal
	var s := of(r); var best: Runner = s.men[9]; var least := 99.0
	var to := Vector3(s.dir * (L - randf_range(8.5, 12.0)), 0, randf_range(-6.0, 6.0))
	for m in s.men:
		var d := m.position.distance_to(to) + randf_range(0.0, 1.5); if m != r and m.job.no > 0 and d < least: least = d; best = m
	return best

## A ball behind the touch line: he runs to it, bends, takes it up in both hands, and only then turns to the pitch with it at his chest.
func _fetch(r: Runner, away: Vector3, dt: float) -> void:
	var m := r.mind; m.still = 0.0; r.sprint = false; var face := Basis(Vector3.UP, m.facing); var chest := m.pos + face * Vector3(0, 1.16, 0.29); var d := flat(ball.spot - m.pos)
	if law.busy() and not ball.held: _t = 0.0
	if r.state == "gk_pick":
		r.want = Vector2.ZERO; r.grab.REACH = 44.0; r.grab.hands = [1.0, 1.0]; if m.run_up == 0: ball.held = true; _set.up = true
		var up_ := smoothstep(1.05, 1.6, m.t); r.grab.hug = 1.0 if m.t > 1.05 else 0.0
		if ball.held: var p: Vector3 = (m.pos + face * (m.hand_at("gk_pick", -1, m.t)[0] as Vector3)).lerp(chest, up_); p.y = maxf(p.y, Ball.R); ball.spot = ball.spot.lerp(p, 1.0 - exp(-14.0 * dt)); ball._was = ball.spot
		r.grab.at = ball.spot; ball.show_at(1.0); if m.t > 1.55: m._go("idle", 0.35); _t = 0.0
		return
	if _set.has("up"): # it is his: round to the pitch, with his feet behind the line
		ball.spot = ball.spot.lerp(chest, 1.0 - exp(-22.0 * dt)); ball._was = ball.spot; r.grab.at = ball.spot; r.grab.hug = 1.0; r.grab.hands = [1.0, 1.0]; ball.show_at(1.0); r.want = Vector2.ZERO
		var back := absf(r.position.z) - B - 0.35; _turn(r, r.position + away * 5.0)
		if back > 0.15 and _t < 2.5: r.want = flat(away).normalized() * clampf(0.24 + back * 0.15, 0.24, 0.4) if absf(wrapf(atan2(away.x, away.z) - r.facing, -PI, PI)) < 0.8 or r.pace > 0.3 else r.want; return # and up to the line
		if r.want == Vector2.ZERO and r.state in ["idle", "rest"] and absf(wrapf(atan2(away.x, away.z) - r.facing, -PI, PI)) < 0.8 or _t > 3.0: _set.ready = true; _t = 0.0
		return
	var h: Vector3 = m.hand_at("gk_pick", -1, Keeper.GRAB)[0]; h.z += Mover._at("gk_pick", "road", Keeper.GRAB); var to := d.length() - h.z; var o := absf(wrapf(atan2(d.x, d.y) - m.facing, -PI, PI))
	if to < 0.45 and o < 0.45 and m.pace < 2.4 and r.state in ["idle", "rest", "move", "run_stop"]: m.save("gk_pick", Keeper.GRAB, 34, Vector3(d.x, 0, d.y).normalized() * clampf(to, -0.4, 0.5)); return
	r.want = d.normalized() * (clampf(to * 0.3, 0.28, 1.0) if to > 0.3 else 0.2 if o > 0.4 else 0.0); r.sprint = to > 4.0
	if _t > 9.0: var out := Vector3(d.x, 0, d.y).normalized(); _place(r, ball.spot - out * h.z, ball.spot + out); _t = 0.0

## A throw-in: both hands bring it from behind his head, both feet on the ground.
func _throw(r: Runner, dt: float) -> void:
	var f := Vector3(sin(r.facing), 0, cos(r.facing)); r.mind.still = 0.0
	if not _set.went:
		ball.held = true; r.grab.REACH = lerpf(44.0, 150.0, minf(_t * 3.0, 1.0)); r.grab.hands = [1.0, 1.0]; r.grab.hug = 0.0; var k := smoothstep(0.0, 0.6, _t); ball.spot = r.position + f * (lerpf(0.29, 0.16, k) + 0.16 * sin(PI * k)) + Vector3(0, lerpf(1.16, 1.95, k), 0); ball._was = ball.spot; r.grab.at = ball.spot; ball.show_at(1.0)
		var to := _choice(r, true, 19.0); var by_hand: bool = r.job.side == user and idle < 15.0 and _t < 9.0
		if by_hand and stick.length() > 0.2: _turn(r, r.position + up(stick) * 4.0)
		if by_hand and not _set.has("go") or _t < 0.65: return
		_set.to = _set.go if _set.get("go") is Runner else to[3] if not to.is_empty() else _near(r); _set.went = true; _set.k = 0.0; return
	if _set.k < 0.0: # it is gone; his arms follow
		_set.k -= dt; if _set.k < -0.25: r.grab.hands = [0.0, 0.0]; r.grab.REACH = 44.0; _played()
		return
	_set.k += dt; var to: Runner = _set.to; var u: float = _set.k / 0.62; var back := smoothstep(0.0, 0.45, u); var over := smoothstep(0.45, 1.0, u); if u < 0.45: _face(r, to.position, dt)
	ball.spot = r.position + f * (lerpf(0.16, -0.12, back) + 0.62 * over) + Vector3(0, 1.95 - 0.1 * back + 0.22 * sin(over * PI * 0.7), 0); ball._was = ball.spot; r.grab.at = ball.spot; ball.show_at(1.0)
	if u >= 1.0:
		var p := to.position; p += to.mind.velocity() * clampf((p - ball.spot).length() / 11.0, 0.3, 1.3); var g := p - ball.spot; g.y = 0.0; ball.held = false; var lift := 0.24; var hard := minf(ball.lob(Vector3(p.x, 0.45, p.z), lift), 14.5); ball.kick(atan2(g.x, g.z), hard, lift, 0.0); last = r.job.side; _kicker = r; _since = 0.0; _set.k = -0.01; _once = r; _from = "throw"; _own(to, true); _to_him(to)
func _near(r: Runner) -> Runner:
	var best: Runner = null; for m in of(r).men: if m != r and m.job.no > 0 and (best == null or m.position.distance_to(r.position) < best.position.distance_to(r.position)): best = m
	return best
func _face(r: Runner, p: Vector3, dt: float) -> void: var d := p - r.position; r.facing += clampf(wrapf(atan2(d.x, d.z) - r.facing, -PI, PI), -2.4 * dt, 2.4 * dt)

func _offside(to: Runner, by: Runner) -> bool: var s := of(by); return to.position.x * s.dir > maxf(maxf(s.last, by.position.x * s.dir), 0.0) + 0.35

func _apart() -> void: # nobody walks through anybody
	for i in men.size():
		var a := men[i]; var p := a.position
		for k in range(i + 1, men.size()):
			var q := men[k].position; var x := q.x - p.x; if x > 0.62 or x < -0.62: continue
			var z := q.z - p.z; var l := x * x + z * z; if l > 0.3844 or l < 0.0001: continue
			var b := men[k]; if a.state == "slide" or b.state == "slide" or phase == "goal" and l > 0.2: continue
			l = sqrt(l); var d := Vector3(x, 0, z) / l * (0.62 - l) * 0.5; b.position += d; a.position -= d; p = a.position

## A man on the ground is not air: one who runs at him goes over him, everybody else goes round.
func _over() -> void:
	for g in men:
		if g.job.out or g.state != "down" and g.state != "slide" or g.mind.t < 0.25: continue
		var hip: Vector3 = g.skel.global_transform * g.skel.get_bone_global_pose(0).origin; if hip.y > 0.5: continue
		var head: Vector3 = g.skel.global_transform * g.skel.get_bone_global_pose(g._chest).origin; var a := flat(hip); var b := flat(head); b += (b - a) * 0.5
		for r in men:
			if r == g or r.state in ["slide", "down", "hop"] or r.job.out: continue
			var p := flat(r.position); if p.distance_squared_to(a) > 9.0: continue
			var v := flat(r.mind.velocity()); var o := p - Geometry2D.get_closest_point_to_segment(p, a, b); var l := o.length()
			if r != holder and r.pace > 2.6 and r.state in ["move", "run_start"] and l > 0.4:
				var q := p + v * 0.3; if q.distance_to(Geometry2D.get_closest_point_to_segment(q, a, b)) < 0.3: r.mind.upset("hop"); continue
			if l < 0.42: var w := o / l if l > 0.02 else (b - a).orthogonal().normalized(); r.position += Vector3(w.x, 0, w.y) * minf(0.42 - l, 0.09)

# --- what everybody does
func _think(dt: float) -> void:
	var hs: int = holder.job.side if holder else (last if phase != "play" else -1)
	for i in 2: _lines(sides[i], sides[1 - i])
	if user >= 0: _pick(hs)
	if holder: var f := _nearest(holder.position, 1 - holder.job.side); var o := flat(f.position + f.mind.velocity() * 0.15 - holder.position); holder.touch.foe = o if o.length() < 3.0 and f.state in READY else Vector2.ZERO
	for i in 2:
		var s := sides[i]; var kc := s.kc; s.keeper.mild = gentle(i); kc.man = holder if holder else _nearest(ball.spot)
		if s.keeper.me:
			var out := phase == "play" and not _opening and (_alone(s) or calling and i == user and ball.spot.x * s.dir < -8.0); s.keeper.bold = move_toward(s.keeper.bold, 1.0 if out else 0.0, dt * (3.0 if out else 1.2))
			if s.keeper.holds: kc.man = _outlet(s) if s.keeper._send == "" or _sent == null else _sent; _sent = kc.man
			s.keeper.on_line = phase in ["set", "dead"] and _set.get("kind", "") == "penalty" and _set.side != i; s.keeper.rests = phase in ["set", "dead"]
			if phase in ["play", "set", "dead"] or s.keeper.holds: s.keeper.tick(dt)
			else: s.gk.want = Vector2.ZERO
	if _foot: _with_feet()
	for r in men:
		var j: Job = r.job; if j.no == 0 or j.out: continue
		j.run = maxf(j.run - dt, 0.0); j.beat = maxf(j.beat - dt, 0.0); j.held = j.held + dt if has(r) else 0.0
		if not _set.is_empty() and _set.man == r: continue
		if r == me and user >= 0 and idle < 6.0 and (r == holder or led(r)): _led(r); continue
		if (_n + j.no * 2 + j.side) % 8 == 0 or r == holder and _n % 4 == 0: _decide(r)
		r.playing = phase in ["play", "set", "dead", "kickoff"]
		if r != holder: _go_to(r)
		else: r.drops = false
	if law.who and law.who.state in READY and not law.who.job.out and law.who != _set.get("man"): law.who.want = Vector2.ZERO; law.who.sprint = false; _turn(law.who, law.man.position)
	if holder: var foe := _nearest(holder.position, 1 - holder.job.side); var free := (foe.position + foe.mind.velocity() * 0.6).distance_to(holder.position); holder.at_leisure = holder.touch.coming and not holder.touch.high and free > (3.5 if holder.at_leisure else 5.0) and phase == "play"
	if holder: holder.hot = holder.touch.coming and _nearest(ball.spot + ball.vel * 0.4, 1 - holder.job.side).position.distance_to(holder.position) < 7.0
	for s in sides: _defend(s, dt)
	if user >= 0 and idle < 6.0 and me: _attend(dt)
var _sent: Runner

## Somebody has the ball, or is about to have it, and between him and this goal there is only the goalkeeper.
func _alone(s: Team) -> bool:
	var h := holder; if h == null or of(h) == s or h.job.no == 0: return false
	var g := Vector3(-s.dir * L, 0, 0); var b := Vector3(ball.spot.x, 0, ball.spot.z); var far := g.distance_to(b); if far > 34.0 or absf(b.z) > far * 0.85 or ball.spot.y > 1.6: return false
	if not has(h) and not h.touch.coming and h.touch.away >= 0.0: return false
	for q in s.men:
		if q.job.no == 0 or q.job.out or q.state not in READY: continue
		if g.distance_to(q.position) < far - 0.6 and Geometry3D.get_closest_point_to_segment(q.position, b, g).distance_to(q.position) < 2.6: return false
	return true

## Is he led by the thumb now? Without it he does what a footballer does by himself.
func led(r: Runner) -> bool: return r == me and user >= 0 and idle < 6.0 and not pressing and stick.length() > 0.12

func _nearest(p: Vector3, s := -1, not_: Runner = null) -> Runner:
	var best: Runner = men[1]; var l := 1e9
	for r in men:
		if r.job.no == 0 or s >= 0 and r.job.side != s or r == not_: continue
		var d := r.position.distance_squared_to(p); if d < l: l = d; best = r
	return best

func _lines(s: Team, f: Team) -> void: # how far forward s may stand: the last but one of the others
	var a := -99.0; var b := -99.0
	for r in f.men:
		var x := r.position.x * s.dir
		if x > a: b = a; a = x
		elif x > b: b = x
	s.last = b

func _outlet(s: Team) -> Runner: # to whom the goalkeeper plays it
	if _sent and _sent.job.side == s.gk.job.side and s.keeper._since > 0.3: return _sent
	var best: Runner = s.men[2]; var most := -99.0
	for r in s.men:
		if r.job.no == 0: continue
		var free := r.position.distance_to(_nearest(r.position, 1 - r.job.side).position); var v := minf(free, 12.0) - absf(r.position.distance_to(s.gk.position) - 20.0) * 0.25 + randf(); if v > most: most = v; best = r
	return best

## Where his place in the team is at this moment.
func _home(r: Runner, s: Team) -> Vector3:
	var j: Job = r.job; var u := clampf(ball.spot.x * s.dir, -L, L); var v := ball.spot.z * s.dir; var att: bool = last == j.side and (holder == null or holder.job.side == j.side) or phase in ["dead", "set"] and not _set.is_empty() and _set.side == j.side
	var long := 20.0 if att else 13.5; var x := clampf(u * 0.62 + (7.0 if att else -5.5), -32.0, 25.0) + j.home.x * long; var z := j.home.y * (29.0 if att else 18.5) + v * (0.18 if att else 0.52)
	if j.no <= 4 and not att: x = clampf(x, -46.5, u - 2.0 if u > -40.0 else -40.0) # the back line stays behind the ball
	if att and phase == "play" and u > 12.0 and j.no >= 6: # near their goal they fill the box: the centre forward to the near half, the far winger to the far post, a midfielder to its edge, the other stays with the ball
		var side := 1.0 if v > 0.0 else -1.0; var far := signf(j.home.y) != side; var k := smoothstep(12.0, 24.0, u); var to := Vector2(x, z)
		if j.no == 9: to = Vector2(L - 8.5, side * 2.0)
		elif j.no >= 8: if far: to = Vector2(L - 7.5, -side * 6.0)
		elif far: to = Vector2(L - 16.0, -side * 4.0)
		else: to = Vector2(minf(u - 3.0, L - 18.0), v * 0.55)
		x = lerpf(x, to.x, k); z = lerpf(z, to.y, k)
	if att: x = minf(x, maxf(s.last - 0.8, u))
	if _set.get("kind", "") == "corner": # everybody in front of goal
		var g := -L if not att else L; var spots: Array = [[-9, -20], [-6.5, 3], [-9, -2.5], [-14, 6], [-24, 0], [-17, 1], [-13, -6], [-5.5, -4], [-7.5, 0.5], [-10.5, 4.5]] if att else [[-2, 3.4], [-5.5, 2.5], [-5.5, -2.0], [-2, -3.4], [-10, 0], [-10.5, 4.5], [-12, -5], [-18, 6], [-34, 0], [-17, -7]]
		var q: Array = spots[j.no - 1]; x = g + q[0] * signf(g); z = q[1] * signf(ball.spot.z) * 1.0; return Vector3(x * s.dir, 0, z)
	if _set.get("kind", "") == "penalty": x = clampf(x, -99.0, 33.0) if att else maxf(x, -34.0); 
	return Vector3(clampf(x, -47.0, 48.0) * s.dir, 0, clampf(z, -31.5, 31.5) * s.dir)

func _decide(r: Runner) -> void:
	var j: Job = r.job; var s := of(r); if phase == "goal": _joy(r); return
	if r == holder and phase == "play":
		if _opening: # the kick-off: at once to the man beside him
			if r.touch.asked == "": r.touch.ask("side", 0.35, of(r).men[[10, 6, 5, 8].filter(func(k): return not of(r).men[k].job.out and of(r).men[k] != r).pick_random()])
		elif has(r): _play(r)
		elif r.touch.coming or r.touch.away >= 0.0:
			r.want = Vector2.ZERO; r.sprint = false; r.job.open = _way(r, true)[0] if r.touch.coming else Vector2.ZERO; r.job.sees = false; _early(r)
			if r.touch.coming and phase == "play" and r.job.when < 0.7: # he has looked before it comes: if there is a pass on, his first touch goes that way
				var b := _choice(r, false); if not b.is_empty() and b[0] > 0.3 and b[1] == "side": r.job.open = flat(b[3].position - r.position).normalized(); r.job.sees = false
		else: var d := flat(ball.spot + ball.vel * 0.3 - r.position); r.want = d.normalized(); r.sprint = d.length() > 1.2
		return
	var at := _home(r, s); var ours: bool = holder != null and holder.job.side == j.side; j.fast = false; j.mark = null
	if ours and phase == "play" and holder != r:
		var u := holder.position.x * s.dir; var x := r.position.x * s.dir; var d := r.position.distance_to(holder.position)
		if j.run <= 0.0 and j.no >= 6 and j.no != 7 - (_n / 600) % 2 and x > u - 6.0 and d < 38.0 and x > s.last - 14.0 and randf() < (0.10 if j.no >= 8 else 0.03): j.run = randf_range(1.8, 3.2) # he goes, behind them
		if holder.touch.to == r and holder.touch.into != null: # the ball behind them is for him: he goes as it is struck, not before
			at = holder.touch.into if holder.state == "kick" else Vector3(minf(s.last - 0.4, x + 3.0) * s.dir, 0, r.position.z); j.fast = true
		elif j.run > 0.0: at = Vector3((minf(s.last - 0.6, 46.0) if x < s.last - 2.0 and not has(holder) else s.last + (12.0 if holder.touch.to == r and (holder.touch.asked != "" or holder.state == "kick") else -0.8)) * s.dir, 0, lerpf(r.position.z, r.position.z * 0.6, 0.3)); at.x = minf(at.x * s.dir, 49.0) * s.dir; j.fast = true
		elif u > 20.0 and j.no >= 8 and absf(holder.position.z) > 8.0: j.fast = r.position.distance_to(at) > 5.0 # the ball is wide near their goal: the front men go where the cross will come
		elif d < 20.0 and has(holder) and _nearest(holder.position, 1 - j.side).position.distance_to(holder.position) < 4.0 and s.men.reduce(func(n, q): return n + int(q != r and q != holder and q.job.no > 0 and q.position.distance_to(holder.position) < d), 0) < 2: at = _help(r) # he is under pressure: the two nearest come to him
		elif d < 24.0 and j.no >= 5 and at.distance_to(holder.position) < 26.0: at = _offer(r, at)
	elif not ours and phase in ["play", "set"]: # finds his man
		var f := foes(r); var least := 11.0 if j.no <= 4 else 8.0; var deep := at.x * s.dir
		for o in f.men:
			if o.job.no == 0 or o == holder: continue
			var d := o.position.distance_to(at); if d < least and not s.men.any(func(q): return q != r and q.job.mark == o): least = d; j.mark = o
		if j.mark: var g := Vector3(-s.dir * L, 0, 0); var p: Vector3 = j.mark.position + (g - j.mark.position).normalized() * 1.5; at = at.lerp(p, 0.85 if deep < -28.0 else 0.3)
	if ours and phase == "play" and holder != r and r.position.x * s.dir > maxf(s.last, ball.spot.x * s.dir) + 0.5 and r.position.x * s.dir > 0.0 and holder.touch.to != r and not holder.touch.coming: at.x = (maxf(s.last, ball.spot.x * s.dir) - 1.0) * s.dir; j.fast = true # offside: back at once
	if waiting(): at = lawful(r, at, 0.5)
	if j.wall >= 0 and _set.has("wall"): at = _in_wall(r); j.fast = r.position.distance_to(at) > 5.0
	j.at = at

## A man without the ball shows himself where the pass can reach him.
func _offer(r: Runner, at: Vector3) -> Vector3:
	var best := at; var most := -99.0; var s := of(r)
	for k in 5:
		var p := at if k == 0 else (r.position if k == 1 else at + Vector3(randf_range(-7, 7), 0, randf_range(-7, 7))); if p.x * s.dir > s.last - 0.5 and p.x * s.dir > 0.0 or absf(p.z) > 32.0: continue
		var v := _lane(holder.position, p, foes(r)) * 5.0 - p.distance_to(at) * 0.25 - r.position.distance_to(p) * 0.1; if v > most: most = v; best = p
	return best

## Short, to the side or behind the man in trouble, where he can be found.
func _help(r: Runner) -> Vector3:
	var best := r.position; var most := -99.0; var s := of(r); var c := holder.position; var f := foes(r)
	for k in 10:
		var p := c + Vector3(s.dir * cos(k * TAU / 10.0), 0, sin(k * TAU / 10.0)) * (7.5 if k % 2 else 10.0); if absf(p.x) > L - 2.0 or absf(p.z) > B - 2.0 or p.x * s.dir > s.last - 0.5: continue
		var v := _lane(c, p, f) * 5.0 + minf(_nearest(p, 1 - r.job.side).position.distance_to(p), 6.0) * 0.4 - r.position.distance_to(p) * 0.22 + (p.x - c.x) * s.dir * 0.05; for q in s.men: if q != r and q != holder and q.position.distance_to(p) < 5.0: v -= 2.0
		if v > most: most = v; best = p
	return best

## How safely a ball gets from a to b: 0..1.
func _lane(a: Vector3, b: Vector3, f: Team, wait := 0.35) -> float:
	var x := flat(a); var y := flat(b); var way := y - x; var l := way.length(); if l < 0.1: return 0.0
	way /= l; var least := 9.0
	for r in f.men:
		var now := flat(r.mind.pos) - x; var d := now + flat(r.mind.velocity()) * wait; var on := d.dot(way) # where they will be when it is struck
		if on < 0.3 and now.dot(way) > 0.3: var k := (now.dot(way) - 0.3) / (now.dot(way) - on); d = now.lerp(d, k); on = 0.31 # he comes at the ball from that side: he does not run through it, he is there
		if on < 0.3 or on > l + 2.0: continue
		if on < 3.0: least = minf(least, absf(d.cross(way)) - 0.9 - (0.4 if on > 0.8 else 0.0)); continue # right in front of him: his leg only has to come out
		least = minf(least, absf(d.cross(way)) - 0.6 - maxf(on / 11.0 - 0.35, 0.0) * 4.6 if on < l else y.distance_to(flat(r.mind.pos)) - 1.2)
	return smoothstep(-1.6, 1.6, least)

func _go_to(r: Runner) -> void:
	var j: Job = r.job; if r == of(r).press or r == of(r).second: return
	if r.mind.early and r.state in Duel.REACH: var o := flat(ball.spot + ball.vel * 0.3 - r.position); r.want = o.normalized(); r.sprint = true; return
	var d := flat(j.at - r.position); var l := d.length()
	if j.wall >= 0 and l < 1.6: r.sprint = false; r.want = d / l * clampf(l * 0.5, 0.2, 0.6) if l > (0.16 if j.walks else 0.4) else Vector2.ZERO; j.walks = r.want != Vector2.ZERO; if not j.walks: _turn(r, ball.spot); return
	if phase != "play" or waiting() or r == holder: r.drops = false
	if (phase == "play" or phase in ["set", "dead"] and j.wall < 0 and r != taker()) and r != holder: # nobody stands still for long in a match: he shifts a step or two with the play, at a walk
		if not r.drops: j.idle -= 1.0 / 60.0
		if j.idle <= 0.0: j.idle = randf_range(1.1, 3.2); j.drift = Vector2.from_angle(randf() * TAU) * randf_range(0.5, 1.0) * (1.3 if j.mark else 2.3)
		d += j.drift; l = maxf(d.length(), 0.01)
		if j.mark: var o := flat(r.position - j.mark.position); if o.length() < 1.15: d += o.normalized() * 1.2; l = maxf(d.length(), 0.01) # an arm's length off him, not against him
	if j.walks and l < 0.5: j.walks = false; j.gear = 0
	elif not j.walks and l > (0.95 if phase in ["play", "set", "dead"] else 1.6 if j.mark else 2.6): j.walks = true
	if j.run <= 0.0 and holder and holder.touch.asked != "" and holder.touch.into == null and holder.touch.to == r and holder.touch.away < 0.0: # it is about to be played to him: he opens himself to it and comes a step
		var o := flat(ball.spot - r.position); r.want = o.normalized() * (0.45 if o.length() > 7.0 else 0.2); r.sprint = false; return
	r.want = Vector2.ZERO; r.sprint = false; var b := flat(ball.spot - r.position)
	if r.drops: # backwards, his face to the ball, while his place is behind him and not far
		if not j.walks or l > 8.0 or j.fast or d.dot(b) > 0.2 * l * b.length() or b.length() < 4.5: r.drops = false
		else: r.want = d / l * (0.3 if l < 1.5 else 0.6); r.mind.facing = rotate_toward(r.mind.facing, atan2(-d.x, -d.y), 0.02); return
	if r.mind.back: return # first he stops
	if j.walks and phase == "play":
		if not j.fast and l > 1.2 and l < 6.0 and r.pace < 1.6 and r.state in ["idle", "rest", "move"] and b.length() > 7.0 and d.dot(b) < -0.7 * l * b.length() and absf(wrapf(atan2(-d.x, -d.y) - r.facing, -PI, PI)) < 0.6: r.drops = true; r.mind.back = true; r.mind.pace = 0.3; r.mind.running = false; if r.state != "move": r.mind.move_from(0.25, 0.28)
		# as fast as he needs to be: a stroll when he is nearly there, a sprint when the play has left him behind
		var s := of(r); var ours := holder != null and holder.job.side == j.side; var beaten := not ours and holder != null and (r.position.x - ball.spot.x) * s.dir > 1.0 and ball.spot.x * s.dir < 20.0
		# four gears: he lets it go a few metres at a walk, then makes one run of it until he is there, instead of trotting along all the time
		var need := l * (1.7 if beaten else (2.0 if d.x * s.dir > 4.0 and j.no >= 5 else 1.35) if ours and holder and ball.spot.x * s.dir > -10.0 else 1.1) * (0.85 + 0.03 * ((j.no * 7 + j.side * 3) % 11)); var g := 3 if need > 14.0 else 2 if need > 9.0 else 1 if need > 7.2 else 0
		if g > j.gear: j.gear = g
		elif l < (1.6 if j.gear == 1 else 2.4): j.gear = 0
		elif j.gear == 3 and need < 6.5: j.gear = 2
		var v: float = [minf(1.2 + 0.12 * l, 1.65), 3.1, 4.2, 7.0][j.gear]; v = maxf(v, 1.2)
		var x := clampf((v - 1.2) / 3.0, 0.0, 1.0); r.want = d / l * (0.26 + 0.7 * (0.5 - sin(asin(1.0 - 2.0 * x) / 3.0))); r.sprint = j.fast or j.gear == 3
	elif j.walks: r.want = d / l * clampf(0.28 + l * 0.075, 0.3, 1.0); r.sprint = j.fast
	else: _turn(r, ball.spot)

func _turn(r: Runner, p: Vector3) -> void: var d := flat(p - r.position); if d.length() > 0.4 and absf(wrapf(atan2(d.x, d.y) - r.facing, -PI, PI)) > (0.35 if r.state == "turn" else 0.75): r.want = d.normalized() * 0.2

## The ball is on its way to him: he may already know what he will do with it.
var through := 0 ## balls played behind a back line
func _still_on(r: Runner, to: Runner) -> bool: return phase != "play" or led(r) or r == me and user >= 0 and idle < 6.0 or _opening or _lane(ball.spot, to.position + to.mind.velocity() * 0.6 if r.touch.into == null else r.touch.into, foes(r), 0.35) > (0.3 if r.touch.into == null else 0.15)
func _early(r: Runner) -> void:
	if r.touch.coming and r.touch.high and r.touch._then.size() > 4 and r.touch._then[0] == "hard" and r.touch._then[4] != null: # he aims from where he will meet it
		var i: int = -1 if r.touch._when.get("nod", []).is_empty() else r.touch._when.nod[-1]
		if i > r.touch._air_at: var p: Vector3 = r.touch._air[i]; var g := of(r).goal.position; r.touch._then[4] = atan2(g.x - p.x, g.z + signf(-p.z) * 2.2 - p.z)
	if not r.touch.coming or not r.touch._then.is_empty(): return
	var s := of(r); var g := flat(s.goal.position - r.position); if r.touch.high and g.length() < 17.0 and absf(r.position.z) < 13.0: r.touch.ask("hard", randf_range(0.2, 0.6), null, true, _aim(r)); return
	if r.touch.trap > 0 and (randf() < 0.25 or _nearest(r.position, 1 - r.job.side).position.distance_to(r.position) < 4.0): var b := _choice(r, false); if not b.is_empty() and b[0] > 0.5 and b[1] == "side": r.touch.ask(b[1], b[2], b[3])

func _aim(r: Runner) -> float: # past the goalkeeper, into the bigger half
	var s := of(r); var k := foes(r).gk.position; var g := s.goal.position; var z := (Goal.W - 0.75) * (1.0 if k.z < r.position.z * 0.12 + randf_range(-0.8, 0.8) else -1.0); return atan2(g.x - r.position.x, z - r.position.z)
func _shoot(r: Runner, p: float) -> void: r.touch.ask("hard", p, null, false, _aim(r))

func _chance(p: Vector3, s: Team, f: Team) -> float: # how good a place this is to shoot from
	var d := flat(s.goal.position - p); var l := d.length(); if l > 30.0 or p.x * s.dir > L - 0.5: return 0.0
	var open := absf(wrapf(atan2(d.x, d.y - Goal.W) - atan2(d.x, d.y + Goal.W), -PI, PI)); var q := open * clampf(1.25 - l / 32.0, 0.0, 1.0)
	for r in f.men:
		if r.job.no == 0: continue
		var o := flat(r.position - p); var on := o.dot(d / l); if on > 0.3 and on < l and absf(o.cross(d / l)) < 0.7 + on * 0.04: q *= 0.55
	return q

## The best man to play it to: [worth, how, power, who].
func _choice(r: Runner, must: bool, most := 99.0) -> Array:
	var s := of(r); var f := foes(r); var best := []; var here := r.position; var front := Vector2(sin(r.facing), cos(r.facing))
	var foe := _nearest(here, 1 - r.job.side); var close := smoothstep(7.0, 2.5, foe.position.distance_to(here)) if phase == "play" else 0.0
	for m in s.men:
		if m == r or m.job.no == 0 and (not must or here.x * s.dir > -20.0): continue
		var p := m.position + m.mind.velocity() * 0.7; var d := flat(p - here); var l := d.length(); if l < 5.0 or l > minf(42.0, most) or m.state not in READY: continue
		if _set.get("kind", "") not in ["throw", "corner", "goalkick"] and _offside(m, r): continue
		var turn := absf(front.angle_to(d)); var late := 0.5 + 0.45 * maxf(turn - 0.7, 0.0) # what is behind him he has to turn to first, and that takes him a second
		var safe := _lane(ball.spot, p, f, minf(late, 0.9)); var free := smoothstep(1.0, 7.0, _nearest(p, 1 - r.job.side).position.distance_to(p)); var gain := (p.x - here.x) * s.dir / 30.0
		var v := pow(safe, 1.5) * (0.30 + 0.30 * free + 0.6 * gain + (0.8 + 1.0 * smoothstep(8.0, 22.0, here.x * s.dir)) * _chance(p, s, f)) - (0.06 + 0.24 * close) * maxf(turn - 0.9, 0.0) - 0.004 * l; var how := "side"
		if l > 17.0 and safe < 0.45 and free > 0.55: var w := 0.2 * (0.1 + 0.5 * free + 0.55 * gain) * (0.6 + r.able.of("long_ball") * 0.5) - (0.05 + 0.2 * close) * maxf(turn - 0.9, 0.0); if w > v: v = w; how = "lob"
		if how == "side" and here.x * s.dir > L - 24.0 and absf(here.z) > 12.0 and p.x * s.dir > L - 14.0 and absf(p.z) < 9.0 and l > 12.0: var w := 0.30 + 0.12 * free + 0.1 * (r.able.of("long_ball") - 0.7) - (0.05 + 0.15 * close) * maxf(turn - 1.1, 0.0); if w > v: v = w; how = "lob" # a cross
		if m.job.no == 0: v -= 0.25
		v += randf_range(-0.05, 0.05); if best.is_empty() or v > best[0]: best = [v, how, clampf(l / 20.0, 0.3, 1.35), m]
	return best

## A ball behind their last man for somebody to run on to: [worth, power, who, where]; empty if there is none.
func _through(r: Runner) -> Array:
	var s := of(r); var f := foes(r); var here := r.position; var best := []; var front := Vector2(sin(r.facing), cos(r.facing)); if s.last > L - 7.0 or here.x * s.dir > s.last + 1.0: return best
	for m in s.men:
		var x := m.position.x * s.dir; if m == r or m.job.no < 6 or x < s.last - 7.0 or x > s.last + 0.2 or m.state not in READY: continue
		for k in 6:
			var p := Vector3(minf(s.last + [4.0, 8.0, 13.0][k % 3], L - 5.0) * s.dir, 0, m.position.z + (0.0 if k < 3 else -signf(m.position.z) * 5.0)); var d := flat(p - here); var l := d.length(); if l < 9.0 or l > 40.0: continue
			var turn := absf(front.angle_to(d)); if turn > 1.3: continue
			var mine := 0.35 + flat(p - m.position).length() / 6.3; var rolls := l / 12.0; var theirs := 9.0; var due := maxf(mine, rolls)
			for o in f.men: var e := flat(p - o.position - o.mind.velocity() * 0.35).length(); theirs = minf(theirs, 0.45 + maxf(e - 0.8, 0.0) / 6.2 if o.job.no > 0 else 0.35 + maxf(e - 1.5, 0.0) / 5.4)
			var won := smoothstep(-0.35, 0.4, theirs - due); if won <= 0.05: continue
			var v := won * _lane(ball.spot, p, f, 0.5) * (0.42 + 0.42 * (p.x - here.x) * s.dir / 30.0 + 1.4 * _chance(p, s, f)) * (0.7 + 0.3 * r.able.of("passing")) - 0.1 * maxf(turn - 0.8, 0.0) - 0.004 * l
			if best.is_empty() or v > best[0]: best = [v, 0.6, m, p]
	return best

## Where he can run with it: [direction, metres free].
func _way(r: Runner, first := false) -> Array:
	var s := of(r); var f := foes(r); var here := r.position; var most := -9.0; var way := Vector2(s.dir, 0); var room := 0.0; var on := flat(s.goal.position - here).normalized(); var keep := 0.8 if r.job.open != Vector2.ZERO and r.job.held < 0.8 else 0.0
	var off := flat(here - _nearest(here, 1 - r.job.side).position); var push := 1.1 * (1.0 - smoothstep(2.0, 7.0, off.length())) if first else 0.75 * smoothstep(3.0, 1.2, off.length()); off = off.normalized(); var near_ := smoothstep(10.0, 24.0, here.x * s.dir); var ahead := 0.45 if first else 0.85 + 0.5 * near_ # the first touch: away from the man who is coming
	for k in (13 if first else 9):
		var d := on.rotated((k - (6 if first else 4)) * (0.48 if first else 0.36)); var free := 14.0
		for o in f.men:
			var e := flat(o.position + o.mind.velocity() * 0.35 - here); var a := e.dot(d); if a > -0.4 and a < 14.0: free = minf(free, maxf(a, 0.0) + maxf(absf(e.cross(d)) - 1.1, 0.0) * 2.5)
		var to := here + up(d) * 6.0; var v := free * 0.09 + d.dot(on) * ahead + push * d.dot(off) - (1.5 if absf(to.z) > 33.0 or absf(to.x) > 51.0 else 0.0) + 0.12 * d.dot(Vector2(sin(r.facing), cos(r.facing))) + keep * d.dot(r.job.open) # the way his first touch took it
		if v > most: most = v; way = d; room = free
	return [way, room]

func _play(r: Runner) -> void: # he has it
	var s := of(r); var f := foes(r); var tc := r.touch
	if tc.asked in ["side", "lob"] and tc.to and phase == "play" and r.state != "kick" and tc._asked_for > 8 and tc._asked_for % 6 == 0: # not struck yet: is it still on?
		if tc._asked_for > 70 or tc.asked == "side" and tc.into == null and _lane(ball.spot, tc.to.position + tc.to.mind.velocity() * 0.6, f, 0.3) < 0.3: tc.asked = ""; tc.to = null; tc.straight = Vector2.ZERO; r.job.held = 0.3
	if tc.asked != "" or r.state in ["kick", "step", "roll", "drag"]: return
	var here := r.position; var u := here.x * s.dir; var near := _nearest(here, 1 - r.job.side); var press := near.position.distance_to(here); var goal := s.goal.position
	if _alone(f): # only the goalkeeper: he takes it on, and shoots when it is near enough or he has no more time
		var on_ := here.distance_to(goal); var gk := f.gk.position.distance_to(here); var chased := press < 1.8 and (near.position.x - here.x) * s.dir > -0.6
		if on_ < 12.0 or gk < 5.5 or chased and on_ < 22.0: _shoot(r, randf_range(0.2, 0.6)); return
		var in_ := flat(goal - here).normalized(); r.want = in_; r.sprint = on_ > 17.0; return
	var q := _chance(here, s, f); if q > 0.07 and q > randf_range(0.09, 0.20) - 0.04 * r.job.held - 0.10 * r.able.of("long_shot") * float(u < 36.0): _shoot(r, randf_range(0.25, 0.8)); return
	var b := _choice(r, press < 2.0)
	var range_ := here.distance_to(goal); if range_ < 28.0 and absf(here.z) < 17.0 and q > 0.035 and r.job.held > 0.2 and (b.is_empty() or b[0] < 0.45) and absf(wrapf(atan2(goal.x - here.x, goal.z - here.z) - r.facing, -PI, PI)) < 1.0 and randf() < 0.10 + 0.2 * smoothstep(26.0, 16.0, range_) + 0.12 * r.able.of("long_shot"): _shoot(r, randf_range(0.4, 0.9)); return # in range, facing goal and nobody better placed: he has a go, even past a man
	if u > 36.0 and absf(here.z) > 9.0 and r.job.held > 0.25: # out wide by their goal line: he puts it in front of goal, along the grass if he can
		var into: Runner = null; var good := 0.0; var how := "side"
		for m in s.men:
			if m == r or m.job.no < 5 or m.position.x * s.dir < L - 20.0 or absf(m.position.z) > 11.0 or m.state not in READY or _offside(m, r): continue
			var p := m.position + m.mind.velocity() * 0.6; var low := _lane(ball.spot, p, f, 0.45); var v := _chance(p, s, f) * (0.35 + low) + 0.05 * smoothstep(1.0, 5.0, _nearest(p, 1 - r.job.side).position.distance_to(p)) + 0.05; if v > good: good = v; into = m; how = "side" if low > 0.4 else "lob"
		if into: tc.ask(how, clampf(into.position.distance_to(here) / 20.0, 0.3, 1.2), into, press < 3.0); return
	var t := _through(r) if r.state != "cut" else []; if not t.is_empty() and t[0] > 0.3 and (b.is_empty() or t[0] > b[0]): tc.ask("side", t[1], t[2], press < 3.0, t[3]); through += 1; return
	var w := _way(r); var way: Vector2 = w[0]; var room: float = w[1]
	var run: float = 0.24 + 0.022 * room - 0.05 * r.job.held + 0.12 * (r.able.of("dribbling") - 0.7) + (0.08 if u > 15.0 else 0.0) + 0.14 * smoothstep(5.0, 10.0, room) * float(way.x * s.dir > 0.5)
	var shut := smoothstep(8.0, 3.5, near.position.distance_to(here) - 0.5 * maxf(near.mind.velocity().dot((here - near.position).normalized()), 0.0)); run -= 0.10 * shut # somebody is coming: he lets it go in good time
	if u < -34.0 and press < 2.6 and (b.is_empty() or b[0] < 0.18): tc.ask("lob", 1.0, null, true, atan2(s.dir, -signf(here.z) * -0.6)); return # away with it
	if not b.is_empty() and (r.state != "cut" or absf(wrapf(atan2(b[3].position.x - here.x, b[3].position.z - here.z) - r.facing, -PI, PI)) < 0.8) and (r.job.sees or r.job.held > 0.35 * (1.0 - shut)) and b[0] > run: tc.ask(b[1], b[2], b[3], press < 3.0); return
	if press < 2.4 and press > 1.2 and r.pace > 2.0 and u > 5.0 and randf() < 0.05 * r.able.of("dribbling"): tc.trick()
	r.want = way * (0.62 if room < 4.0 else 1.0 if press < 5.0 else 0.85); r.sprint = room > (6.0 if press < 5.0 else 9.0) and u > -20.0 # with a man at his shoulder and grass in front he runs

func _joy(r: Runner) -> void:
	var s := of(r); var won: bool = _scorer != null and r.job.side == _scorer.job.side
	if r == _scorer: r.job.at = Vector3(s.dir * 46.0, 0, 29.0); r.job.fast = _t < 3.0
	elif won and r.job.no >= 5: r.job.at = _scorer.position + Vector3(sin(r.job.no * 2.0), 0, cos(r.job.no * 2.0)) * 1.8; r.job.fast = _t < 2.5
	else: r.job.at = _home(r, s)

# --- without the ball
## The first man goes to the ball, the second covers him, or goes too when it is time to win it back; the others hold together behind them.
func _defend(s: Team, dt: float) -> void:
	var i := sides.find(s); var h := holder; var was := s.press; var two_was := s.second; s.press = null; s.second = null; s.duel.meet() if s.dc.man else null; s.duel._rest = maxf(s.duel._rest - dt, 0.0); s.look -= 1; s.lost += dt
	if phase != "play" or _opening or sides[0].keeper.holds or sides[1].keeper.holds: return
	if h and h.job.side == i: s.lost = 0.0; return
	var best := 1e9 # who goes to the ball
	for r in s.men:
		if r.job.no == 0 or r.job.out or led(r) or r.state not in READY: continue
		var d: float = (r.job.when if not has(h) else _cuts(s, r, h)[0]) - (0.25 if r == was else 0.0); if d < best: best = d; s.press = r
	if i == user and pressing and me and me.state in READY and me.job.no > 0: s.press = me
	if s.press == null: return
	var p := s.press; var b := ball.spot; p.sprint = false; var g := Vector3(-s.dir * L, 0, 0)
	if h:
		# time to hunt: the ball just lost, the man shut in at the side or with his back to our goal, or it is in front of our goal
		var turned := has(h) and h.facing != 0.0 and sin(h.facing) * -s.dir < -0.35 and p.position.distance_to(b) < 4.0
		s.hunt = i == user and hunting or s.lost < 2.5 - 2.0 * gentle(i) and h.position.x * s.dir > -22.0 or h.position.x * s.dir < -34.0 and absf(h.position.z) < 18.0 or has(h) and absf(h.position.z) > 27.0 or turned
		var c := h.position + h.mind.velocity() * 0.4; var in_ := (g - c).normalized(); var side := in_.cross(Vector3.UP); if side.dot(p.position - c) > 0.0: side = -side
		var on := c + (in_ * 0.9 + side * 1.1 if s.hunt else in_ * 5.0 + side * 1.6); var near := 24.0 if s.hunt else 18.0; var two: Runner = null
		for r in s.men:
			if r == p or r.job.no == 0 or r.job.out or r.state not in READY or led(r): continue
			var d := r.position.distance_to(on) - (1.5 if r == two_was else 0.0); if d < near: near = d; two = r
		if two:
			s.second = two; var d := flat(on - two.position); var l := d.length(); two.want = d.normalized() * clampf(0.3 + l * 0.2, 0.3, 1.0) if l > 0.6 else flat(h.mind.velocity()).limit_length(0.5); two.sprint = l > (2.5 if s.hunt else 6.0)
			if l <= 0.6 and two.want.length() < 0.12: _turn(two, b)
	var kills := h != null and flat(b - h.position).length() < 1.7 and b.y < 1.8 and ball.vel.length() < 6.0 # he is still bringing it down: go to him now
	if not has(h) and not kills: # to the place where it can be won; or, if he comes too late for that, to be on the man when he gets it
		var at := p.job.there if p.job.when < 9.0 else b
		if h and h.touch.coming and h.job.when < p.job.when - 0.1: at = h.job.there + (g - h.job.there).normalized() * 1.1
		var d := flat(at - p.position); p.want = d.normalized() * clampf(d.length() * 0.5, 0.4, 1.0); p.sprint = d.length() > 2.0; return
	_tackle(s, p, h, true)

## Where he can meet the man with the ball, on the goal side of him, and when: [seconds, place].
func _cuts(s: Team, r: Runner, h: Runner) -> Array:
	var g := Vector3(-s.dir * L, 0, 0); var b := Vector3(ball.spot.x, 0, ball.spot.z); var v: Vector3 = h.mind.velocity(); v.y = 0.0; var run: Vector3 = r.mind.velocity(); var from := r.position + run * 0.2; from.y = 0.0; var p := b; var need := 0.0
	for i in 16:
		var t := i * 0.2; p = b + v * t; p += (g - p).limit_length(1.4); var d := p - from; var l := d.length()
		need = l / 6.2 + (0.0 if l < 0.5 else (0.35 if run.length() < 1.5 else 0.3 * absf(wrapf(atan2(d.x, d.z) - atan2(run.x, run.z), -PI, PI)))); if need <= t: return [t, p]
	return [3.0 + need, p]

## He goes at the man with the ball: between him and the goal, slower as he comes near, and in when he is sure of it.
func _tackle(s: Team, p: Runner, h: Runner, moves: bool) -> void:
	var b := ball.spot; var v := h.mind.velocity(); var g := Vector3(-s.dir * L, 0, 0); var far := flat(b - p.position).length(); var deep := h.position.x * s.dir < -36.0
	# he closes him down, then stands off him a moment and shuts the way to goal; he goes in when the ball gets away from the man, when he is turned away, near our goal, or when he has waited long enough
	if s.on != h: s.on = h; s.holds = 0.0; s.bides = randf_range(0.3, 0.9) if h.position.x * s.dir > -8.0 else randf_range(0.9, 2.4)
	var mild := gentle(p.job.side)
	if far < 4.0: s.holds += 1.0 / 60.0
	var goes := deep or s.hunt or s.holds > s.bides + 1.3 * mild or p == me and user >= 0 and idle < 6.0 or flat(b - h.position).length() > 1.3 or sin(h.facing) * -s.dir < -0.3
	if moves:
		var guard := b + (g - b).normalized() * ((1.0 if goes else 2.5) if far < 5.0 else 2.6); var at: Vector3 = guard + v * clampf(far / 7.0, 0.05, 1.2) if far < 3.5 else _cuts(s, p, h)[1]; var d := flat(at - p.position); var l := d.length()
		p.want = d.normalized() * clampf(0.35 + l * 0.22, 0.4, 1.0) if l > 0.35 else flat(v).limit_length(1.0) * 0.5; p.sprint = l > 3.5 or v.length() > 4.2 and l > 1.0
	if s.look > 0 or not Duel.ready(p) or s.duel._rest > 0.0: return
	if s.dc.man and Duel.REACH.has(s.dc.man.state) or not goes: return
	if h.state == "kick" and (h.mind.run_up < 16 or h.touch.away >= 0.0) or h.touch.away >= 0.0: return # the ball is as good as gone: nobody goes in now
	s.look = 7; s.dc.man = p; s.dc.mate = h
	if far < 2.0 and far > 0.4:
		var k: String = ["poke", "block", "hook"].pick_random(); var q := Duel.plan(p, b, v, h.position, k); if q[0] < s.nerve + 0.05: s.duel.go(k, q); _went(s)
	elif far < 4.2 and p.pace > 4.0 and (deep or randf() < 0.15) and randf() < 0.3:
		var q := Duel.plan(p, b, v, h.position); if q[0] < 0.14 and (q[3] or randf() < 0.35): s.duel.go("slide", q); _went(s)
func _went(s: Team) -> void: s.holds = 0.0; s.nerve = 0.14 if randf() < 0.7 else 0.3; stats.tackles[sides.find(s)] += 1; s.duel._rest = 1.6 + 1.8 * gentle(sides.find(s))

# --- the thumb
func _pick(hs: int) -> void: # whom he leads
	if phase in ["dead", "set"] and not _set.is_empty() and _set.man == me: return
	if hs == user and holder and holder.job.no > 0: me = holder; _mine = true; return
	if phase == "kickoff" or me == null: return
	if _mine and holder and hs != user: _mine = false; _stay = 0.0 # it is lost: at once the man who can win it back
	_stay -= 1.0 / 60.0
	if phase != "play" or _n % 5 != 0 or b_held(): return
	var c := _closest(null); if c == me or c == null: return
	var down := me.state not in READY; var at_him := pressing and flat(ball.spot - me.position).length() < 2.6 # he is in the middle of winning it: the mark stays
	if down and Duel.REACH.has(me.state) and me.mind.t < 0.7 or at_him: return
	if down or _stay <= 0.0 and _soon(me) > _soon(c) + (0.6 if stick.length() < 0.12 else 1.2): me = c; _stay = 0.5
var _mine := true
var _stay := 0.0 ## seconds the mark stays where it is, whatever happens: he has just been given this man, or has chosen him
func b_held() -> bool: return ball.held or sides[0].keeper.holds or sides[1].keeper.holds

## How near he is to the ball, in metres: the mark goes to the man next to it. One it has already left behind counts as farther; a ball that is flying past counts from where he can meet it.
func _soon(r: Runner) -> float:
	var d := flat(ball.spot + ball.vel * 0.25 - r.position).length() + clampf((r.position.x - ball.spot.x) * of(r).dir - 0.5, 0.0, 4.0) * 0.35
	if not has(holder) and ball.vel.length() > 5.0: d = lerpf(d, minf(r.job.when, 6.0) * 5.5, 0.6)
	return d
func _closest(not_: Runner) -> Runner: # who is there first
	var s := sides[user]; var best: Runner = me; var l := 1e9
	for r in s.men:
		if r.job.no == 0 or r.job.out or r == not_ or r.state not in READY: continue
		var d := _soon(r); if d < l: l = d; best = r
	return best
func switch_() -> void: if holder == null or holder.job.side != user: me = _closest(me); _stay = 1.6

func _led(r: Runner) -> void:
	if r.touch.still and phase == "play" and stick.length() > 0.35 and r.touch.asked == "": kick("side", 0.35) # the kick-off is a pass
	r.want = stick; r.sprint = sprint and stick.length() > 0.2
	if stick == Vector2.ZERO and r != holder: _turn(r, ball.spot)
	if phase == "kickoff" and r != holder: r.want = Vector2.ZERO
func _attend(_dt: float) -> void: # what he does for himself, whatever the thumb says
	if holder and holder.job.side != user and has(holder) and me != sides[user].press: sides[user].dc.mate = sides[user].dc.mate if sides[user].dc.man and Duel.REACH.has(sides[user].dc.man.state) else holder

## How gently the computer's side plays against somebody's thumb: 1 for a beginner, 0 at full strength. Between two computers it is always 0.
static var level := _kept()
static func _kept() -> int: var f := ConfigFile.new(); return clampi(int(f.get_value("match", "level", 0)), 0, 2) if f.load("user://match.cfg") == OK else 0
static func next_level() -> void: level = (level + 1) % 3; var f := ConfigFile.new(); f.set_value("match", "level", level); f.save("user://match.cfg")
const LEVELS := ["EASY", "NORMAL", "HARD"]
func gentle(side: int) -> float: return 0.0 if user < 0 or side == user else [1.0, 0.45, 0.0][level]

## The thumb comes down on PRESS: near enough he goes in at once; otherwise he runs to the man and goes in when he is sure of it, for as long as it is held.
func press(on: bool) -> void:
	pressing = on; if on and me and me != holder and flat(ball.spot - me.position).length() < 1.9: tackle(false)

func tackle(slide: bool) -> void:
	var s := sides[user]; if phase != "play" or _opening or s.dc.man and Duel.REACH.has(s.dc.man.state) or me == holder: return
	s.dc.man = me; s.dc.mate = holder if holder else _nearest(ball.spot, 1 - user); if slide: s.duel.slide()
	else: s.duel.stand()
	if Duel.REACH.has(me.state): stats.tackles[user] += 1

func kick(kind: String, p: float, rush := false) -> void:
	if me == null: return
	if phase == "set" and _set.get("kind", "") == "throw" and _set.man == me: _set.go = _mate(3.0, 19.0) if _mate(3.0, 19.0) else _near(me); return
	if phase == "set" and not _set.is_empty() and (_set.man != me or not _set.ready) or me.ball == null: return
	var s := sides[user]
	if kind == "hard":
		var g := s.goal.position; var w := atan2(stick.x, stick.y) if stick.length() > 0.2 else _aim(me); var lo := atan2(g.x - me.position.x, -Goal.W + 0.45); var _u := lo
		var a := atan2(g.x - me.position.x, -Goal.W + 0.45 - me.position.z); var b := atan2(g.x - me.position.x, Goal.W - 0.45 - me.position.z); var mid := atan2(g.x - me.position.x, -me.position.z); var off := wrapf(w - mid, -PI, PI); var o1 := wrapf(a - mid, -PI, PI); var o2 := wrapf(b - mid, -PI, PI); var c := clampf(off, minf(o1, o2), maxf(o1, o2))
		if me.position.distance_to(g) < 38.0 and absf(off - c) < 0.55: w = mid + c
		if phase == "set" and _set.kind == "free" and me.position.distance_to(g) < 33.0 and absf(off - c) < 0.55: # the stick picks the side, the bar how hard and how high
			_curls(me, (signf(sin(w - mid)) if stick.length() > 0.2 else (1.0 if randf() < 0.5 else -1.0)) * -signf(g.x) * (Goal.W - 0.5), 0.7 + p * 1.9, p); _swerves[1].z = clampf(me.position.z + tan(PI / 2.0 - w) * (g.x - me.position.x), -Goal.W + 0.4, Goal.W - 0.4) if stick.length() > 0.2 else _swerves[1].z; return
		var aims := absf(off - c) < 0.55 and cos(w - mid) > 0.3 and me.position.distance_to(g) < 38.0
		if aims: # into the side he points at; if he points at the middle, into the bigger half beside the goalkeeper
			var z := clampf(me.position.z + tan(PI / 2.0 - w) * (g.x - me.position.x), -Goal.W, Goal.W); var gap := signf(-foes(me).gk.position.z + me.position.z * 0.1); if gap == 0.0: gap = 1.0
			z = (signf(z) if stick.length() > 0.2 and absf(z) > Goal.W * 0.55 else gap) * (Goal.W - 0.7); w = atan2(g.x - me.position.x, z - me.position.z)
		me.touch.ask("hard", p, null, rush, w)
		if aims and me.touch.asked == "hard": me.touch.goal_at = Vector3(g.x, 0, clampf(me.position.z + tan(PI / 2.0 - w) * (g.x - me.position.x), -Goal.W + 0.35, Goal.W - 0.35))
		return
	var to := _mate(4.0, 45.0, p)
	if kind == "through":
		var q := _space(me, p)
		if not q.is_empty():
			to = q[0]; to.job.run = 2.6; to.job.fast = true; to.job.at = q[1]; to.want = flat(q[1] - to.position).normalized(); to.sprint = true; me.touch.ask("side", 0.7, to, rush, q[1]); return
		kind = "side"; p = maxf(p, 0.5)
	if to: me.touch.ask(kind, p, to, rush)
	else: me.touch.ask(kind, maxf(p, 0.3), null, rush)

## A ball into the grass, the way he points: of all the places in front of his men the one where his man is there first. The longer the key is held the deeper it goes. [who, where]
func _space(r: Runner, p: float) -> Array:
	var s := of(r); var f := foes(r); var d := stick if stick.length() > 0.2 else Vector2(sin(r.facing), cos(r.facing)); var best := []; var most := 0.25
	for m in s.men:
		if m == r or m.job.out or m.job.no == 0 or m.state not in READY or _offside(m, r): continue
		var from := m.position + m.mind.velocity() * 0.3
		for k in 12:
			var go := Vector2(s.dir, [0.0, -0.45, 0.45][k % 3]).normalized(); var deep: float = [5.0, 8.0, 12.0, 17.0][k / 3]; var at := from + up(go) * deep; if absf(at.x) > L - 5.0 or absf(at.z) > B - 3.0: continue
			var e := flat(at - r.position); var l := e.length(); var a := absf(d.angle_to(e)); if l < 7.0 or l > 40.0 or a > 0.9: continue
			var due := maxf(0.3 + flat(at - m.position).length() / 6.3, 0.4 + 2.0 * l / (Ball.weight(l, 3.0) + 3.0)); var theirs := 9.0
			for o in f.men: var g := flat(at - o.position - o.mind.velocity() * 0.35).length(); theirs = minf(theirs, 0.45 + maxf(g - 0.8, 0.0) / 6.2 if o.job.no > 0 else 0.35 + maxf(g - 1.5, 0.0) / 5.4)
			var v := smoothstep(-0.4, 0.5, theirs - due) * (0.3 + 0.7 * _lane(ball.spot, at, f, 0.4)) * (1.0 + 0.012 * (at.x - r.position.x) * s.dir) - a * 0.45 - absf(deep - lerpf(5.0, 17.0, clampf(p, 0.0, 1.0))) * 0.012
			if v > most: most = v; best = [m, Vector3(at.x, 0, at.z)]
	return best

## The team mate he means: the one nearest the way he points; of two in the same direction the one as far away as the bar is long, and the one it can get through to.
func _mate(near: float, far: float, p := -1.0) -> Runner:
	var d := stick if stick.length() > 0.2 else Vector2(sin(me.facing), cos(me.facing)); var best: Runner = null; var least := 9.0; var want := lerpf(6.0, 32.0, p)
	for r in sides[user].men:
		if r == me or r.job.out: continue
		var e := flat(r.position + r.mind.velocity() * 0.5 - me.position); var l := e.length(); if l < near or l > far: continue
		var a := absf(d.angle_to(e))
		var c := a * 1.5 + (l / 70.0 if p < 0.0 else absf(l - want) / 45.0) + (0.5 if r.job.no == 0 else 0.0) + (0.75 * smoothstep(0.55, 0.05, _lane(ball.spot, r.position + r.mind.velocity() * 0.5, foes(me), 0.35)) if p >= 0.0 else 0.0) + 1.2 * maxf(a - 0.9, 0.0)
		if c < least: least = c; best = r
	return best

# --- the picture: high in the stand on the halfway line side, a long lens, as on television
var _cut := 0.0
var _skip := false ## a tap during the replay
func _camera(dt: float) -> void:
	if phase == "goal" and (_t > 1.6 or _t < -9.0) and _scorer:
		var p := _scorer.position + Vector3(0, 1.1, 0); var f := Vector3(sin(_scorer.facing), 0, cos(_scorer.facing)); var c := p + Vector3(3.0 * signf(p.x + 0.01), 0.9, 8.5) + f * 1.5; cam.position = c if _cut == 0.0 else cam.position.lerp(c, 1.0 - exp(-3.0 * dt)); cam.look_at(p); cam.fov = 30.0; _cut = 1.0; return
	if law.showing():
		var m := law.man.position.lerp(law.who.position, 0.5) + Vector3(0, 1.45, 0); 
		if _cut == 0.0:
			var on := law.who.position - law.man.position; on.y = 0.0; on = on.normalized(); var side := on.cross(Vector3.UP); if side.z < 0.0: side = -side
			cam.position = m + side * 7.5 + on * 1.5 + Vector3.UP * 0.35
		cam.look_at(m); cam.fov = 26.0; _cut = 1.0; return
	_cut = 0.0; var a := ball.position; a.y = 0.0; var ahead := 0.0; if holder: ahead = of(holder).dir * 3.0
	var f := Vector3(clampf(a.x + ahead + ball.vel.x * 0.25, -37.0, 37.0), 0, clampf(a.z + ball.vel.z * 0.15, -13.0, 16.0 + 6.0 * smoothstep(22.0, 32.0, a.z))); _look = _look.lerp(f, 1.0 - exp(-2.2 * dt)); cam.fov = 21.5
	cam.position = _look + Vector3(0, 19.5, 57.0); cam.look_at(_look + Vector3(0, 0.4, lerpf(-3.0, -1.5, smoothstep(0.0, 16.0, _look.z))))
