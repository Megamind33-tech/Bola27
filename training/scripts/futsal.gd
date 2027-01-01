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
# --- cards (law 12)
const SHORT := 30.0 ## seconds of play a side is a man short after a red card, or until it lets in a goal. The book says two minutes, in a half eight times as long.
var cards := {} ## who has a yellow one
var bad := {} ## how often each has fouled
var sent := [[], []] ## of each side the man sent off: [who, his place in the side, seconds left, goals against then]
var shown := [] ## the last card, for the picture: [who, "YELLOW" or "RED", seconds since]
var leaves: Runner ## he walks off; gone when the picture changes

var street := false ## no laws at all, only this once: the ball has gone over the fence and has to come back
func _init(m) -> void: f = m
## On the street it is out only when it flies over what stands round the place. It is put down well inside, so that there is room behind it.
func over() -> void:
	street = true; var b := f.ball.spot; var by := 1 - f.last; var z := clampf(b.z, -Fives.B + 2.3, Fives.B - 2.3)
	if absf(b.x) < Fives.L - 0.3: call_("in", by, Vector3(clampf(b.x, -Fives.L + 3.0, Fives.L - 3.0), 0, (Fives.B - 2.3) * signf(b.z)))
	else:
		var end := 0 if b.x < 0.0 else 1
		if f.last == end: call_("corner", 1 - end, Vector3((Fives.L - 2.0) * signf(b.x), 0, (Fives.B - 2.3) * signf(b.z + 0.001)))
		else: call_("clear", end, Vector3((Fives.L - 0.5) * signf(b.x), 0, clampf(z, -5.0, 5.0)))
	f.main.sounds.whistle(1)
func fresh() -> void: kind = ""; taker = null; first = null; bare = false; for s in f.sides: s.keeper.on_line = false; s.keeper.rests = false
func dead() -> bool: return f.phase == "out"
func takes(r: Runner) -> bool: return kind != "" and r == taker
func shot() -> bool: return kind in ["ten", "penalty"] ## he must shoot, and nobody stands in the way

## The foul of the man who went in: a word, a yellow card or a red one.
func book(i: int) -> void:
	var s := f.sides[i]; var r := s.dc.man; var him := s.dc.mate; if r == null or him == null or r not in s.men or r == s.men[0]: return
	var slid := r.state == "slide"; var behind := Fives.flat(him.position - r.position).dot(Vector2(sin(him.facing), cos(him.facing))) > 0.25; var g := s.own.position; var far := him.position.distance_to(g); bad[r] = bad.get(r, 0) + 1
	var last_ := far < 14.0 and not s.men.any(func(q): return q != r and q != s.men[0] and q.position.distance_to(g) < far) # nobody but the goalkeeper was left
	if slid and (last_ or behind) and randf() < (0.5 if last_ else 0.12): card(r, "RED"); return
	if randf() < 0.12 + (0.35 if slid else 0.0) + (0.2 if behind else 0.0) + (0.25 if last_ else 0.0) or bad[r] >= 3: bad[r] = 0; card(r, "RED" if cards.has(r) else "YELLOW")
func card(r: Runner, what: String) -> void:
	var i: int = f.team[r]; if what == "YELLOW": cards[r] = true
	elif not sent[i].is_empty(): what = "YELLOW" # never two of them short
	else: leaves = r
	shown = [r, what, 0.0]; given[what] = given.get(what, 0) + 1
func _goes(r: Runner) -> void: # behind the change of the picture he is taken off
	leaves = null; var i: int = f.team[r]; var s := f.sides[i]; var k := s.men.find(r); if k < 1: return
	r.touch.reset(); r.ball = null; if f.holder == r: f.holder = null
	s.men.erase(r); f.men.erase(r); sent[i] = [r, k, SHORT, f.sides[1 - i].score]; s.spots = {}; s.marks = {}; if s.press == r: s.press = null
	for q in f.sides: for c in [q.dc, q.kc]: if c.man == r: c.man = null if c == q.dc else q.men[1] if q != s else s.men[1]
	r.visible = false; r.process_mode = Node.PROCESS_MODE_DISABLED; r.position = Vector3(0, 0, -36); if f.main.man == r: f._lead(f._nearest(f.ball.spot, i))
	if f.contest is Career and i == 0 and k == f.contest.place: f.off = true; f.tally.reds = 1; return # for him it is over
	if f.one and i == 0: return # he himself comes back
	var used := f.men.map(func(q): return q.face); var others := Career.FACES.filter(func(q): return q not in used and q != r.face); var n: int = others[(r.face + int(f.clock)) % others.size()]
	var here := f.sides[i].men.map(func(q): return f.named(q)); var free := Career.MATES.filter(func(q): return q not in here)
	r.recast(n); r.set_meta("sub", Club.called(n) if Club.MEN.has(n) and Club.called(n) != "" else free[n % free.size()]); r.paint(Kit.paint(r, f.kit() if i == 0 else Kit.side(f.rival)))
## Another man comes on for him.
func back(i: int, over := false) -> void:
	if sent[i].is_empty(): return
	var r: Runner = sent[i][0]; var k: int = sent[i][1]; var s := f.sides[i]; sent[i] = []; cards.erase(r); bad.erase(r); s.men.insert(k, r); f.men.insert(mini(i * 4 + k, f.men.size()), r); s.spots = {}; s.marks = {}
	if over: r.remove_meta("sub"); r.visible = true; r.process_mode = Node.PROCESS_MODE_INHERIT; return
	r.visible = true; r.process_mode = Node.PROCESS_MODE_INHERIT; r.touch.reset(); r.ball = null; r.pace = 0.0; r.want = Vector2.ZERO; r.position = Vector3(-3.0 * s.dir, 0, -Fives.B - 0.8); r.facing = 0.0; r.mind._go("idle", 0.2); f.main.say("%s COMES ON" % f.named(r)); if f.one and i == 0: f._lead(r)
func short(dt: float) -> void: ## in every beat of play
	for i in 2: if sent[i]: sent[i][2] -= dt; if sent[i][2] <= 0.0 or f.sides[1 - i].score > sent[i][3]: back(i)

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
	var b := f.ball; if street or b.held or f.phase != "play": return
	var by := 1 - f.last
	if absf(b.spot.z) > Fives.B + Ball.R and absf(b.spot.x) < Fives.L + Ball.R: call_("in", by, Vector3(b.spot.x, 0, Fives.B * signf(b.spot.z))); f.main.sounds.whistle(1); return
	if absf(b.spot.x) > Fives.L + Ball.R:
		var end := 0 if b.spot.x < 0.0 else 1 # whose line it is
		if f.last == end: call_("corner", 1 - end, Vector3((Fives.L - 0.12) * signf(b.spot.x), 0, (Fives.B - 0.12) * signf(b.spot.z + 0.001)))
		else: call_("clear", end, Vector3((Fives.L - 0.5) * signf(b.spot.x), 0, clampf(b.spot.z, -5.0, 5.0)))
		f.main.sounds.whistle(1)

func foul(by: int) -> void:
	book(by); fouls[by] += 1; var own := f.sides[by].own.position; var at := f.ball.spot; at.x = clampf(at.x, -Fives.L + 0.5, Fives.L - 0.5); at.z = clampf(at.z, -Fives.B + 0.5, Fives.B - 0.5); f.main.sounds.whistle(1); f.ball.vel *= 0.3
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
	t += dt; if shown: shown[2] += dt
	if dead(): _ready_up()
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

## The picture changes, as on television: when it comes back the ball lies where it belongs, he who takes it is on his way to it, and nobody stands too near.
func _scene() -> void:
	var b := f.ball; var s := f.sides[side]; placed = true; f.cut_ = 0.0
	for q in f.sides: if q.keeper.holds: q.keeper._let_go(b); q.keeper._for = null
	f._drop(); if leaves: _goes(leaves)
	if f.watched and f.contest.waits: f.contest.field(f.all_(0)); f.contest.waits = false
	if taker not in s.men: taker = f._nearest(spot, side)
	b.held = false; var l := _look(); var set_ := func(r: Runner, p: Vector2, to: Vector2) -> void: r.touch.reset(); r.pace = 0.0; r.want = Vector2.ZERO; r.sprint = false; r.position = Fives.up(p); r.facing = atan2(to.x, to.y); r.mind._go("idle", 0.01)
	if kind == "clear":
		var k := s.keeper; if k.me: k.stop()
		set_.call(taker, Vector2((-Fives.L + 2.4) * s.dir, clampf(spot.z, -1.5, 1.5)), Vector2(s.dir, 0)); k.start(taker); k.roams = true; k.rests = false; k._dull = 9.0; b.put(taker.position + Vector3(0.35 * s.dir, 1.0, 0)); taker.grab.at = b.spot; k._take(b)
	else: b.put(spot); set_.call(taker, Fives.flat(spot) - l * (1.8 if kind in ["in", "corner"] else 2.9 if not shot() else 3.6), l)
	for r in f.men:
		if r == taker or r == f.of(r).men[0]: continue
		var p := Fives.flat(r.position); var d := p.distance_to(Fives.flat(spot)); if kind != "clear" and (f.team[r] != side or shot()) and d < AWAY + 0.6 or d < 2.5 or r.state not in Fives.READY: set_.call(r, _free(p, s.dir), Fives.flat(spot) - p)

## The ball is out: it is fetched, he walks behind it.
func _ready_up() -> void:
	var b := f.ball; var s := f.sides[side]
	if not placed and t > (1.5 if leaves or shown and shown[2] < 1.6 else 1.5 if street else 0.9): _scene()
	if kind == "clear":
		if placed and f.cut_ > 1.5: _live()
		return
	if taker.state not in Fives.READY:
		if t > 2.0 and taker.state != "rise": taker = f._nearest(spot, side, taker); if side == 0 and f.led() and not f.one: f._lead(taker)
		return
	var l := _look(); var stand := Fives.flat(spot) - l * (1.5 if shot() else 0.62); var p := Fives.flat(taker.position); var to := stand - p; taker.sprint = false
	if to.length() > 0.5 and Geometry2D.get_closest_point_to_segment(Fives.flat(spot), p, stand).distance_to(Fives.flat(spot)) < 0.5: # round the ball, not over it
		var out := l.orthogonal() * (0.75 if (p - Fives.flat(spot)).dot(l.orthogonal()) > 0.0 else -0.75); to = Fives.flat(spot) + out - p
	if to.length() > 0.22 and _round == 0.0: taker.want = to.normalized() * clampf(0.3 + to.length() * 0.16, 0.3, 1.0); taker.sprint = to.length() > 6.0
	else:
		_round += 1.0 / 60; var off := wrapf(atan2(l.x, l.y) - taker.facing, -PI, PI); taker.want = l * 0.2 if absf(off) > 0.5 else Vector2.ZERO
		if placed and f.cut_ > Fives.CUT + Fives.BACK - 0.1 and (absf(off) < 0.6 or _round > 1.5) and taker.pace < 0.7 and (_clear() or t > 6.0): _live()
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
	if kind == "clear": f.opening = false; kind = ""; for q in f.sides: q.keeper.rests = false
	if kind == "": f.sides[1 - side].keeper.rests = false; taker = null; return
	for s in f.sides: s.keeper.rests = false
	f._own(taker, false)

## In every beat after the ball has moved: has it been taken, and has somebody else touched it?
func after() -> void:
	if kind != "" and f.phase == "play" and Fives.flat(f.ball.spot - spot).length() > 0.5 and (f._kicker == taker or f.holder != taker): first = taker; bare = kind == "in"; kind = ""; f.opening = false; for s in f.sides: s.keeper.on_line = false
	if first and (f.holder and f.holder != first and f.has(f.holder) or f.ball.held or f.phase == "goal"): first = null; bare = false
func touched(r: Runner) -> void: if r != first: first = null; bare = false

## A foot that comes late and meets his leg instead of the ball.
func trips(i: int) -> void:
	if street: return
	var s := f.sides[i]; var me := s.dc.man; var r := s.dc.mate; if me == null or r == null or s.duel._met or me.state == "slide" or not Duel.REACH.has(me.state) or f.phase != "play" or kind != "" or not f.has(r) or r.state not in Fives.READY: return
	var q: Array = Duel.REACH[me.state]; if me.mind.t < q[0] or me.mind.t > q[1]: return
	var toe: Vector3 = me.mind.toe(1 if me.mind.act.ends_with("_m") == (me.state == "hook") else 0); if Fives.flat(toe - r.position).length() > 0.22: return
	s.duel._met = true; s.duel._end(r, "down" if r.pace > 2.5 and randf() < 0.6 else "flail"); s.duel.told = "FOUL"
