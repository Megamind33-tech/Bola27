class_name Futsal extends RefCounted
## The laws of futsal, for a match without boards at the lines: kick-ins, corners, goal clearances, free kicks, the count of fouls, penalties and four seconds for each of them (Futsal Laws of the Game 2025-26: laws 12 to 17).
## A match on the street has none of this (Fives.laws is null).
const OUT := 2.2 ## from the lines to the fence round the court
const AWAY := 5.0 ## no opponent nearer than this before a kick
const WAIT := 4.0 ## seconds to take it
const FREE := 3 ## fouls in a half before every further one is a kick at goal with nobody in the way. The book says five, in a half eight times as long.
const NAMES := {"in": "KICK-IN", "corner": "CORNER", "clear": "GOAL CLEARANCE", "free": "FREE KICK", "ten": "10 METRE KICK", "penalty": "PENALTY"}
var f: Fives
var kind := "" ## what is being taken; "" while the ball is in play
var side := 0 ## who takes it
var spot := Vector3.ZERO
var taker: Runner
var placed := false ## the ball lies where it is to be taken from
var t := 0.0
var count := 0.0 ## he stands at the ball: so long already
var fouls := [0, 0]
var aim := Vector2.ZERO ## where the stick points while he stands at it
var first: Runner ## he took it, and nobody else has touched it since: he may not play it again
var bare := false ## and from this one no goal can be scored directly
var given := {"in": 0, "corner": 0, "clear": 0, "free": 0, "ten": 0, "penalty": 0, "late": 0} ## how often, for the checks
var _round := 0.0

func _init(m) -> void: f = m
func fresh() -> void: kind = ""; taker = null; first = null; bare = false; for s in f.sides: s.keeper.on_line = false; s.keeper.rests = false
func dead() -> bool: return f.phase == "out"
func takes(r: Runner) -> bool: return kind != "" and r == taker
func shot() -> bool: return kind in ["ten", "penalty"] ## he must shoot, and nobody stands in the way

func call_(k: String, who: int, at: Vector3) -> void:
	fresh(); kind = k; side = who; t = 0.0; count = 0.0; placed = false; aim = Vector2.ZERO; _round = 0.0; given[k] += 1; f._drop(); for q in f.sides: q.keeper._for = null
	f.phase = "out"; f._t = 0.0; f.opening = true; f.kicked = -1; f.last = who; f._meant = []; f.wants = 0.0; f.main._hold = ""
	spot = Vector3(at.x, Ball.R, at.z); f._from = spot; var s := f.sides[who]; f.main.say(NAMES[k])
	for q in f.sides: q.duel.told = ""; q.keeper.rests = true; q.dc.man = null if q.dc.man and not Duel.REACH.has(q.dc.man.state) else q.dc.man
	if k == "clear": taker = s.men[0]; return
	taker = f._nearest(spot, who); var l := 1e9
	for r in s.men: if r != s.men[0] and r.state in Fives.READY and r.position.distance_to(spot) < l: l = r.position.distance_to(spot); taker = r
	if shot(): # the best shot of them takes it; the man under the thumb if he is one for the whole match
		if who == 0 and f.one and f.led(): taker = f.main.man
		if who == 0: f.sides[1].keeper.on_line = k == "penalty"
		else: f.sides[0].keeper.on_line = k == "penalty"
	if who == 0 and f.led() and not f.one: f._lead(taker)

## The ball has gone over a line.
func watch() -> void:
	var b := f.ball; if b.held or f.phase != "play": return
	var by := 1 - f.last
	if absf(b.spot.z) > Fives.B + Ball.R and absf(b.spot.x) < Fives.L + Ball.R: call_("in", by, Vector3(b.spot.x, 0, Fives.B * signf(b.spot.z))); f.main.sounds.whistle(1); return
	if absf(b.spot.x) > Fives.L + Ball.R:
		var end := 0 if b.spot.x < 0.0 else 1 # whose line it is
		if f.last == end: call_("corner", 1 - end, Vector3((Fives.L - 0.12) * signf(b.spot.x), 0, (Fives.B - 0.12) * signf(b.spot.z + 0.001)))
		else: call_("clear", end, Vector3((Fives.L - 0.5) * signf(b.spot.x), 0, clampf(b.spot.z, -5.0, 5.0)))
		f.main.sounds.whistle(1)

func foul(by: int) -> void:
	fouls[by] += 1; var own := f.sides[by].own.position; var at := f.ball.spot; at.x = clampf(at.x, -Fives.L + 0.5, Fives.L - 0.5); at.z = clampf(at.z, -Fives.B + 0.5, Fives.B - 0.5); f.main.sounds.whistle(1); f.ball.vel *= 0.3
	var dir := f.sides[by].dir; var deep := Vector2(absf(at.x - own.x), maxf(absf(at.z) - Goal.W, 0.0)).length()
	if deep < Fives.AREA: fouls[by] -= 1; call_("penalty", 1 - by, own + Vector3(6.0 * dir, 0, 0)) # and it does not count with the others
	elif fouls[by] > FREE: call_("ten", 1 - by, at if absf(at.x - own.x) < 10.0 else own + Vector3(10.0 * dir, 0, 0))
	else: call_("free", 1 - by, at)

## Where he stands before he takes it: behind the ball, as he will look.
func _look() -> Vector2:
	var g := Fives.flat(f.sides[side].goal.position - spot)
	match kind:
		"in": return Vector2(f.sides[side].dir * 0.35, -signf(spot.z)).normalized()
		"corner": return Vector2(-signf(spot.x) * 0.45, -signf(spot.z)).normalized()
	return g.normalized()

## Before the men are moved: the one who takes it goes to it, the others where the laws let them.
func think(dt: float) -> void:
	if kind == "": return
	t += dt; if dead(): _ready_up()
	if kind == "": return
	for r in f.men:
		if r == taker or r.state not in Fives.READY or r == f.of(r).men[0]: continue
		var d := Fives.flat(r.position - spot); var go := Vector2.ZERO; var dir := f.sides[side].dir
		if (f.team[r] != side or shot()) and (d.length() < AWAY or shot() and (r.position.x - spot.x) * dir > -1.0): go = _free(Fives.flat(r.position), dir) - Fives.flat(r.position)
		elif kind == "clear" and f.team[r] != side and Vector2(absf(r.position.x - f.sides[side].own.position.x), maxf(absf(r.position.z) - Goal.W, 0.0)).length() < Fives.AREA: go = Vector2(dir, 0)
		if go == Vector2.ZERO: continue
		if absf(r.position.z + go.y) > Fives.B - 0.5: go.y = 0.0
		if absf(r.position.x + go.x) > Fives.L - 0.5: go.x = 0.0
		if go.length() < 0.1: go = Vector2(dir * -signf(spot.x * dir), 0)
		r.want = go.normalized() * 0.75; r.sprint = false
	if dead() or kind == "clear": return
	var h := taker; if h.want.length() > 0.12: aim = h.want.normalized()
	elif f.main._stick < 0: aim = Vector2.ZERO
	h.want = Vector2.ZERO; h.sprint = false
	if h.ball != f.ball: return
	if h.touch.asked == "" and h.state != "kick": count += dt
	if f.led() and side == 0 and (not f.one or h == f.main.man) and count > 0.0 and int(count) != int(count - dt): f.main.say(str(int(WAIT - count) + 1))
	if count > WAIT and h.touch.asked == "" and h.state != "kick": _late()
	elif count > 0.35 and not (h == f.main.man and f.led()): _does(h)

## Four seconds are over: it is the others'.
func _late() -> void:
	given.late += 1; var k := kind; var at := spot; var other := 1 - side; f.main.sounds.whistle(1)
	if k == "corner": call_("clear", other, at)
	else: call_("in" if k == "in" else "free", other, Vector3(clampf(at.x, -Fives.L + Fives.AREA, Fives.L - Fives.AREA), 0, at.z) if k != "in" else at)
	f.main.say("FOUR SECONDS")

## A man led by the game takes it.
func _does(h: Runner) -> void:
	if h.touch.asked != "" or h.state == "kick" or not f.has(h) or f._n % 4: return
	var s := f.sides[side]; var them := f.sides[1 - side]; var g := s.goal.position; var far := Fives.flat(g - spot).length()
	if shot() or kind == "free" and far < 13.0 and f._open(f.ball.spot, g, them) > 0.45:
		if count < 0.9: return
		var z := (Goal.W - 0.35) * (1.0 if randf() < 0.5 else -1.0) + randfn(0.0, 0.03 * far); h.touch.ask("hard", randf_range(0.4, 0.8), null, false, atan2(g.x - f.ball.spot.x, z - f.ball.spot.z)); return
	var best: Runner = null; var most := 0.9 - 0.35 * maxf(count - 0.8, 0.0)
	for m in s.men:
		if m == h or m == s.men[0] and kind == "corner" or m.state not in Fives.READY + ["gk_ready", "gk_side"]: continue
		var e := Fives.flat(m.position - h.position); var l := e.length(); if l < 2.5: continue
		var v: float = f._open(f.ball.spot, m.position + m.mind.velocity() * 0.4, them) + 0.02 * e.x * s.dir + 0.06 * minf(f._nearest(m.position, 1 - side).position.distance_to(m.position), 5.0) - 0.02 * absf(l - 8.0) - (0.5 if m == s.men[0] else 0.0) - (3.0 if m == s.men[0] and spot.x * s.dir > 0.0 else 0.0)
		if v > most: most = v; best = m
	if best: h.touch.ask("side", randf_range(0.25, 0.5), best, false)
	elif count > 2.8: h.touch.ask("lob", 0.5, f._nearest(spot + Vector3(9.0 * s.dir, 0, -signf(spot.z) * 6.0), side, h), false)

## The ball is out: it is fetched, he walks behind it.
func _ready_up() -> void:
	var b := f.ball; var s := f.sides[side]
	if kind == "clear":
		var k := s.keeper
		if not placed and t > 0.9 and k.me and k._plan.is_empty() and taker.state in Fives.READY + ["gk_ready", "gk_side"] or t > 5.0 and not placed: # another ball is rolled in to him from beside the goal
			for q in f.sides: if q.keeper.holds: q.keeper._let_go(b); q.keeper._for = null; f._drop()
			if k.me == null: s.keeper.start(taker, true); k.roams = true
			placed = true; t = 0.0; var way := signf(b.spot.z + 0.01); b.held = false; b.put(Vector3((Fives.L - 0.35) * -s.dir, 0, way * (Goal.W + 2.2))); var to := taker.position + Vector3(0.9 * s.dir, 0, way * 0.5) - b.spot; to.y = 0.0; b.vel = to.normalized() * Ball.weight(maxf(to.length() - 0.3, 0.5), 0.6); k.rests = false; k._dull = 9.0
		elif placed and k.holds: _live()
		elif placed and t > 5.0 and k.me: k._plan = []; b.put(taker.position + Vector3(0.35 * s.dir, 1.0, 0)); taker.mind._go("idle", 0.3); k._take(b); _live()
		return
	if not placed and (t > 1.0 or t > 0.5 and b.vel.length() < 0.5):
		for q in f.sides: if q.keeper.holds: q.keeper._let_go(b); q.keeper._for = null; f._drop()
		b.held = false; b.put(spot); placed = true
	if taker.state not in Fives.READY:
		if t > 2.0 and taker.state != "rise": taker = f._nearest(spot, side, taker); if side == 0 and f.led() and not f.one: f._lead(taker)
		return
	var l := _look(); var stand := Fives.flat(spot) - l * (1.5 if shot() else 0.62); var p := Fives.flat(taker.position); var to := stand - p; taker.sprint = false
	if to.length() > 0.5 and Geometry2D.get_closest_point_to_segment(Fives.flat(spot), p, stand).distance_to(Fives.flat(spot)) < 0.5: # round the ball, not over it
		var out := l.orthogonal() * (0.75 if (p - Fives.flat(spot)).dot(l.orthogonal()) > 0.0 else -0.75); to = Fives.flat(spot) + out - p
	if to.length() > 0.22 and _round == 0.0: taker.want = to.normalized() * clampf(0.3 + to.length() * 0.16, 0.3, 1.0); taker.sprint = to.length() > 6.0
	else:
		_round += 1.0 / 60; var off := wrapf(atan2(l.x, l.y) - taker.facing, -PI, PI); taker.want = l * 0.2 if absf(off) > 0.5 else Vector2.ZERO
		if placed and t > 1.3 and (absf(off) < 0.6 or _round > 1.5) and taker.pace < 0.7 and (_clear() or t > 6.0): _live()
	if t > 8.0: _live()
func keep_off(r: Runner, p: Vector3) -> Vector3:
	var dir := f.sides[side].dir; if shot(): p.x = minf(p.x * dir, spot.x * dir - 2.0) * dir
	elif f.team[r] == side: return p
	if kind == "clear" and p.x * dir < -Fives.L + Fives.AREA + 1.0 and absf(p.z) < Goal.W + Fives.AREA: p.x = (-Fives.L + Fives.AREA + 1.0) * dir
	var c := Vector3(clampf(p.x, -Fives.L + 1.0, Fives.L - 1.0), 0, clampf(p.z, -Fives.B + 1.0, Fives.B - 1.0)); return c if Fives.flat(c - spot).length() > AWAY + 0.4 else Fives.up(_free(Fives.flat(c), dir))
## The nearest place on the court that is far enough from the ball.
func _free(p: Vector2, dir: float) -> Vector2:
	var best := Vector2(-dir, 0) * 4.0; var l := 1e9; var c := Fives.flat(spot); var now := (p - c).angle()
	for i in 24:
		var a := now + (i / 2 + i % 2) * TAU / 24 * (1 if i % 2 else -1); var q := c + Vector2.from_angle(a) * (AWAY + 0.7)
		if (not shot() or (q.x - c.x) * dir < -1.2) and absf(q.x) < Fives.L - 0.9 and absf(q.y) < Fives.B - 0.9 and q.distance_to(p) < l: l = q.distance_to(p); best = q
	return best
## The referee waits until the others are far enough away.
func _clear() -> bool:
	for r in f.sides[1 - side].men: if r != f.sides[1 - side].men[0] and Fives.flat(r.position - spot).length() < AWAY - 0.2 or shot() and (r.position.x - spot.x) * f.sides[side].dir > 0.0: return false
	return kind != "penalty" or absf(f.sides[1 - side].men[0].position.x) > Fives.L - 0.7
func _live() -> void:
	f.phase = "play"; f._t = 0.0; f.opening = true; f._from = f.ball.spot; f._since = 9.0; f._kicker = null; count = 0.0
	if kind == "clear": f.opening = false; kind = ""; f.sides[1 - side].keeper.rests = false; taker = null; return
	for s in f.sides: s.keeper.rests = false
	f._own(taker, false)

## In every beat after the ball has moved: has it been taken, and has somebody else touched it?
func after() -> void:
	if kind != "" and f.phase == "play" and Fives.flat(f.ball.spot - spot).length() > 0.5 and (f._kicker == taker or f.holder != taker): first = taker; bare = kind == "in"; kind = ""; f.opening = false; for s in f.sides: s.keeper.on_line = false
	if first and (f.holder and f.holder != first and f.has(f.holder) or f.ball.held or f.phase == "goal"): first = null; bare = false
func touched(r: Runner) -> void: if r != first: first = null; bare = false

## A foot that comes late and meets his leg instead of the ball.
func trips(i: int) -> void:
	var s := f.sides[i]; var me := s.dc.man; var r := s.dc.mate; if me == null or r == null or s.duel._met or me.state == "slide" or not Duel.REACH.has(me.state) or f.phase != "play" or kind != "" or not f.has(r) or r.state not in Fives.READY: return
	var q: Array = Duel.REACH[me.state]; if me.mind.t < q[0] or me.mind.t > q[1]: return
	var toe: Vector3 = me.mind.toe(1 if me.mind.act.ends_with("_m") == (me.state == "hook") else 0); if Fives.flat(toe - r.position).length() > 0.22: return
	s.duel._met = true; s.duel._end(r, "down" if r.pace > 2.5 and randf() < 0.6 else "flail"); s.duel.told = "FOUL"
