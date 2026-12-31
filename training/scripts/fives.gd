class_name Fives extends RefCounted
## A small match, three a side and a goalkeeper each, on a hard court of 40 by 20 m: the same men, ball, keys and camera as in the drills, only more of them. Nobody here has a Job, so everyone plays the ball just as he does in training.
## Boards all round keep the ball in play. What the men without the ball do: attackers spread over four places and look for a gap to be passed to, defenders send one to the ball and stand between the others and the goal.
const L := 20.0
const B := 10.0
const N := 3 ## men in the field on each side
const RIVAL := {"name": "RED", "shirt": Color(0.52, 0.045, 0.05), "shorts": Color(0.75, 0.75, 0.74), "level": 0.5}
const HOME := [Vector2(-L + 0.9, 0), Vector2(-10.5, 0.8), Vector2(-5.5, -5.5), Vector2(-4.6, 3.0)] ## before a kick-off; the last one takes it
const HALF := 150.0 ## seconds of play in each half
const AREA := 6.0 ## inside this line a goalkeeper may use his hands
const HANDS := 8.0 ## the laws: so long may a goalkeeper hold it
const READY := ["idle", "rest", "move", "turn", "run_stop", "run_start", "cut"]
class Five:
	var men: Array[Runner] = []; var dir := 1.0; var score := 0; var goal: Goal; var own: Goal; var keeper: Keeper; var kc := Seen.new(); var duel: Duel; var dc := Seen.new(); var press: Runner; var spots := {}; var look := 0; var bides := 1.0; var waits := 0.0; var sent: Runner; var hits := 0; var lost := 9.0
var main
var on := false
var league := false ## this match counts: when it is over the league's page comes up
var rival := RIVAL ## who the others are, what they wear and how good they are (0 to 1; half = as in a friendly)
var name_ := "BLUE"
var level := 0.5
var one := false ## he is one man for the whole match; the game plays his mates and his goalkeeper
var wants := 0.0 ## and he has called for the ball
var front_goal: Goal
var court: ShaderMaterial
var yard: Node3D
var sides: Array[Five] = []
var men: Array[Runner] = []
var team := {} ## Runner -> 0 (the thumb's) or 1
var back_goal: Goal
var ball: Ball
var holder: Runner
var last := 0
var phase := "play" ## play, goal, half, over
var half := 1
var pressing := false ## his owner holds PRESS: the man under the thumb and the next one go for the ball
var calling := false ## and KEEPER: he comes out
var opening := false ## a kick-off or free kick that has not been taken: the others keep their distance
var clock := 0.0
var by_itself := false ## both sides led by the game (for the checks)
var stats := {"passes": [0, 0], "good": [0, 0], "shots": [0, 0], "won": [0, 0]}
var mark := MeshInstance3D.new() ## over the man under the thumb
var board := Label.new()
var _t := 0.0
var _n := 0
var _from := Vector3.ZERO
var _kicker: Runner
var kicked := -1 ## the side that last kicked it on purpose, until somebody else has had it: its own goalkeeper may not take it in his hands
var hero: Runner ## who has just scored
var _since := 9.0
var _held := 0.0
var _picked := 9.0
var _quiet := 0.0
var _meant := []
var _near := {} ## who has been on the ball of the man who has it, and for how long
var _was := []
var _when := {}

func _init(m) -> void: main = m
static func flat(v: Vector3) -> Vector2: return Vector2(v.x, v.z)
static func up(v: Vector2) -> Vector3: return Vector3(v.x, 0, v.y)
func of(r: Runner) -> Five: return sides[team[r]]
func foes(r: Runner) -> Five: return sides[1 - team[r]]
func has(r: Runner) -> bool: return r != null and r.ball == ball and r.touch.mine() and ball.spot.y < 0.9 and flat(ball.spot - r.mind.pos).length() < 2.3
## The ball is his owner's to play: at the feet of the man under the thumb, or in his goalkeeper's hands.
func mine() -> bool: return main.man.ball == ball or hands() != null
func hands() -> Runner: return sides[0].keeper.me if led() and not one and sides and sides[0].keeper.me and sides[0].keeper.holds else null
func led() -> bool: return not by_itself

# --- the yard
## Wire over the boards at both ends and along the far side: it is what keeps a high ball in.
func _cage() -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var x := L + 0.25; var z := B + 0.25; var top := 3.2; var steel := StandardMaterial3D.new(); steel.albedo_color = Color(0.16, 0.17, 0.18); steel.metallic = 0.4; steel.roughness = 0.5
	for w in [[Vector3(-x, 0, -z), Vector3(x, 0, -z)], [Vector3(x, 0, -z), Vector3(x, 0, z)], [Vector3(-x, 0, z), Vector3(-x, 0, -z)]]:
		var l: float = w[0].distance_to(w[1]); var low := 1.0
		for q in [[0, low], [1, low], [0, top], [1, low], [1, top], [0, top]]: st.set_uv(Vector2(q[0] * l, q[1])); st.add_vertex((w[0] as Vector3).lerp(w[1], q[0]) + Vector3(0, q[1], 0))
		var many := roundi(l / 4.0)
		for i in many + 1: front_goal._bar((w[0] as Vector3).lerp(w[1], float(i) / many) + Vector3(0, top / 2, 0) - front_goal.position, Vector3(0, top, 0), 0.035, steel)
		var d: Vector3 = w[1] - w[0]; front_goal._bar(((w[0] + w[1]) / 2.0 as Vector3) + Vector3(0, top, 0) - front_goal.position, d, 0.03, steel)
	var m := MeshInstance3D.new(); m.mesh = st.commit(); var wire := ShaderMaterial.new(); wire.shader = load("res://wire.gdshader"); m.material_override = wire; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; yard.add_child(m)

func _build() -> void:
	yard = Node3D.new(); main.add_child(yard); Looks.KITS.merge(Ground.KITS, true); front_goal = Goal.new(); back_goal = Goal.new(); yard.add_child(front_goal); front_goal.position = Vector3(L, 0, 0); Pitch.cast(front_goal); back_goal.side = -1.0; yard.add_child(back_goal); back_goal.position = Vector3(-L, 0, 0); back_goal.rotation.y = PI; Pitch.cast(back_goal)
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var p: Pitch = main.pitch
	p._path(st, [Vector2(-L, -B), Vector2(L, -B), Vector2(L, B), Vector2(-L, B)], true); p._path(st, [Vector2(0, -B), Vector2(0, B)], false); var ring := []; for i in 40: ring.append(Vector2.from_angle(TAU * i / 40) * 3.0)
	p._path(st, ring, true)
	for s in [-1.0, 1.0]:
		var bow := [] # six metres from the posts
		for z in [-1.0, 1.0]: for i in 10: bow.append(Vector2(L * s, Goal.W * z) + Vector2(-s, 0).rotated((PI / 2 * (9 - i) / 9.0 if z < 0.0 else -PI / 2 * i / 9.0) * s) * AREA)
		p._path(st, bow, false)
		for x in [AREA, 10.0]: p._path(st, [Vector2((L - x - 0.08) * s, 0), Vector2((L - x + 0.08) * s, 0)], false)
	var m := MeshInstance3D.new(); m.mesh = st.commit(); m.material_override = main.pitch.lines.material_override; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; yard.add_child(m)
	court = ShaderMaterial.new(); court.shader = load("res://court.gdshader"); court.set_shader_parameter("tex", load("res://assets/grass.jpg")); court.set_shader_parameter("half", Vector2(L, B)); court.set_shader_parameter("area", Vector2(AREA, Goal.W))
	_cage()
	var mt := StandardMaterial3D.new(); mt.albedo_color = Color(0.05, 0.09, 0.2); mt.roughness = 0.6; var top := StandardMaterial3D.new(); top.albedo_color = Color(0.85, 0.85, 0.85)
	var end := B - Goal.W - 0.2; var e := 0.2
	for q in [[Vector3(0, 0, -B - e), Vector3(L * 2 + 0.6, 1.0, 0.1)], [Vector3(0, 0, B + e), Vector3(L * 2 + 0.6, 0.35, 0.1)], [Vector3(L + e, 0, B - end / 2), Vector3(0.1, 1.0, end)], [Vector3(L + e, 0, -B + end / 2), Vector3(0.1, 1.0, end)], [Vector3(-L - e, 0, B - end / 2), Vector3(0.1, 1.0, end)], [Vector3(-L - e, 0, -B + end / 2), Vector3(0.1, 1.0, end)]]:
		for k in 2: var x := MeshInstance3D.new(); var c := BoxMesh.new(); c.size = q[1] if k == 0 else Vector3(q[1].x + 0.04, 0.06, q[1].z + 0.04); x.mesh = c; x.material_override = mt if k == 0 else top; x.position = q[0] + Vector3(0, q[1].y / 2.0 if k == 0 else q[1].y, 0); x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; yard.add_child(x)
	for i in 2:
		var s := Five.new(); sides.append(s); s.dir = 1.0 if i == 0 else -1.0
		for k in N + 1:
			var r := Runner.new(); r.face = i * 11 + k * 2; r.number = [1, 4, 7, 11, 9][k]; r._off_beat = (k + i) % 2 == 0; r.looks = ("home" if i == 0 else "away") + ["", "_b", "_c"][k % 3] if k > 0 else ("keeper1" if i == 0 else "keeper2")
			yard.add_child(r); main.sounds.hear(r); s.men.append(r); men.append(r); team[r] = i; r.able.can = {"reach": 0.75, "reflexes": 0.75, "handling": 0.8, "distribution": 0.85} if k == 0 else {"passing": 0.85, "finishing": 0.85, "control": 0.85}
			r.brisk = true; r.mind.skill = 0.6; r.mind.best = Mover.TOP * (1.08 if i == 0 else 1.0)
		s.keeper = Keeper.new(s.kc); s.duel = Duel.new(s.dc)
	var pm := PrismMesh.new(); pm.size = Vector3(0.3, 0.22, 0.06); mark.mesh = pm; mark.rotation.z = PI; var y := StandardMaterial3D.new(); y.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; y.albedo_color = Color(1.0, 0.85, 0.15); mark.material_override = y; mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; yard.add_child(mark)

func start() -> void:
	if on: return
	on = true; _was = [main.man, main.mate, main.goal, main.view, main.ball]; Keeper.LINE = L; Goal.court(true); Ball.court(true)
	if yard == null: _build()
	var g := front_goal; main.goal.visible = false; main.goal = g; main.pitch.floor_.material_override = court
	main.warm.visible = false; yard.visible = true; yard.process_mode = Node.PROCESS_MODE_INHERIT; main.pitch.lines.visible = false; _keys(false); board.visible = true
	for r: Runner in [_was[0], _was[1]]:
		if r: r.touch.reset(); r.ball = null; r.want = Vector2.ZERO; r.visible = false; r.process_mode = Node.PROCESS_MODE_DISABLED; r.position = Vector3(0, 0, -36)
	ball = main.balls[3]; ball.size(); for b: Ball in main.balls: b.visible = b == ball; if b != ball: b.put(Vector3(-50, 0, 30))
	stats = {"passes": [0, 0], "good": [0, 0], "shots": [0, 0], "won": [0, 0]}; ball.box = Vector2(L, B); ball.boards = true; main.mate = null; main.ball = ball; main.bare = false; main.view = 2; var him: Runner = _was[0]
	for i in 2:
		var s := sides[i]; s.goal = g if i == 0 else back_goal; s.own = back_goal if i == 0 else g; s.score = 0
		for c in [s.kc, s.dc]: c.ball = ball; c.balls = [ball]; c.goal = s.own; c.man = s.men[1]; c.mate = sides[1 - i].men[1] if sides.size() > 1 else s.men[2]
		s.keeper.side = -s.dir; s.lost = 9.0; s.men[0].fence = s.own
	for k in range(1, N + 1): var r := sides[0].men[k]; r.mind.skill = him.mind.skill; r.touch.style = him.touch.style; r.touch.has = him.touch.has; r.touch.prefer = him.touch.prefer # what the owner chose holds for his whole side
	_dress(); clock = 0.0; half = 1; pressing = false; calling = false; _said_one(); kickoff(0)

## The others' shirts, and how good they are.
func _dress() -> void:
	level = rival.level
	for r in sides[1].men:
		r.mind.best = Mover.TOP * lerpf(0.92, 1.12, level); r.mind.skill = lerpf(0.4, 0.8, level)
		if r == sides[1].men[0]:
			for k in ["reach", "reflexes", "handling"]: r.able.can[k] = lerpf(0.55, 0.95, level)
			continue
		for k in ["passing", "finishing", "control"]: r.able.can[k] = lerpf(0.75, 0.95, level)
		var pale: bool = (rival.shirt as Color).get_luminance() > 0.4; var ink := Color(0.05, 0.05, 0.06) if pale else Color(0.85, 0.85, 0.83)
		for m: MeshInstance3D in r._parts:
			if m.name == "Shade": continue
			var c := m.get_surface_override_material(0) as ShaderMaterial; if c == null: continue
			for q in [["shirt", rival.shirt], ["second", rival.shirt], ["socks", rival.shirt], ["shorts", rival.shorts], ["print", ink], ["trim", ink]]: c.set_shader_parameter(q[0], q[1])

func stop() -> void:
	if not on: return
	league = false; rival = RIVAL; name_ = "BLUE"
	on = false; _said_one(); _drop(); for s in sides: if s.keeper.me: s.keeper.stop()
	main.warm.visible = true; yard.visible = false; yard.process_mode = Node.PROCESS_MODE_DISABLED; main.pitch.lines.visible = true; _keys(true); board.visible = false; ball.held = false; ball.box = Ball.BOX; ball.boards = false; Keeper.LINE = 52.5; main.goal = _was[2]; main.goal.visible = true; Goal.court(false); Ball.court(false); ball.size(); main.pitch.floor_.material_override = main.pitch.grass; main.man = _was[0]; main.mate = _was[1]; main.view = _was[3]; ball.goal = main.goal
	for r in men: r.position = Vector3(0, 0, -36)
	for r: Runner in [main.man, main.mate]: if r: r.visible = true; r.process_mode = Node.PROCESS_MODE_INHERIT; r.pace = 0.0; r.mind._go("idle", 0.2)
	for i in main.balls.size(): main.balls[i].visible = true; main.balls[i].put(main.homes[i])

func _keys(all: bool) -> void: for b in ["FOOT", "SLOW", "WARM UP", "SKILL", "STYLE", "MOVES"]: main._buttons[b].visible = all # chosen in the drills; here they would only be in the way

func _drop() -> void:
	for r in men: if r.ball: r.touch.reset(); r.ball = null
	holder = null

func _own(r: Runner, wait: bool) -> void:
	var k := of(r).keeper
	if r == of(r).men[0] and k.me: # with his feet, like any other man
		if k.holds or not k._plan.is_empty():
			if holder: holder.touch.reset(); holder.ball = null
			holder = null; return
		k.stop(); if r.state.begins_with("gk"): r.mind._go("idle", 0.2)
	if holder and holder != r: holder.touch.reset(); holder.ball = null
	holder = r; r.ball = ball; _held = 0.0; if wait: r.touch.expect()
	else: r.touch.reset()

## Hands or feet? At this place, for the goalkeeper of this side.
func hands_ok(i: int, p: Vector3) -> bool: return kicked != i and Vector2(absf(p.x - sides[i].own.position.x), maxf(absf(p.z) - Goal.W, 0.0)).length() < AREA

## He has played it with his feet, or lost it: back to keeping his goal.
func _back_in_goal() -> void:
	for s in sides:
		var g := s.men[0]
		if s.keeper.me == null and holder != g and g.state in READY and (_kicker != g or _since > 0.25): s.keeper.start(g, true); s.keeper.roams = true; s.keeper.hunts = false; s.keeper._goals = s.own.hit; if main.man == g: _lead(_nearest(ball.spot, 0))

func kickoff(who: int) -> void:
	kicked = -1
	_drop(); ball.held = false; ball.put(Vector3.ZERO); phase = "play"; opening = true; _from = ball.spot; _t = 0.0; last = who; _kicker = null; _since = 9.0; _meant = []; _near = {}
	for i in 2:
		var s := sides[i]
		for k in N + 1:
			var r := s.men[k]; var p: Vector2 = HOME[k]
			if i == who and k == N: p = Vector2(-0.6, 0)
			r.touch.reset(); r.touch.early = []; r.ball = null; r.pace = 0.0; r.mind.back = false; r.drops = false; r.want = Vector2.ZERO; r.sprint = false; r.watch = ball; r.position = Vector3(p.x * s.dir, 0, p.y * s.dir); r.facing = PI / 2 * s.dir; r.mind._go("idle", 0.2)
		if s.keeper.me: s.keeper.stop()
		s.keeper._goals = s.own.hit; s.hits = s.own.hit; s.kc.man = s.men[N]; s.keeper.start(s.men[0]); s.keeper.roams = true; s.keeper.area = AREA; s.keeper.hunts = false; s.duel.told = ""; s.press = null; s.dc.man = null
	_own(sides[who].men[N], false); main.man = sides[0].men[N]; main._look = main.man.position + Vector3.UP; main._hold = ""

# --- a moment of play
func tick(dt: float) -> void:
	var n: int = main.beats; for r in men: r._left = main.part_was * Mover.TICK
	for q in n: _beat(Mover.TICK, dt - (n - 1) * Mover.TICK if q == 0 else Mover.TICK, q == n - 1)
	if n == 0: for r in men: r.step(dt)
	if holder == null and not ball.held: ball.show_at(main.part if main.part > 0.001 else 1.0)
	for r in men: r.seen_from(main.cam)

## One sixtieth of a second. The men are told how much of the picture's time is theirs, so that they glide between two steps.
func _beat(dt: float, theirs: float, shown: bool) -> void:
	_n += 1; _t += dt; _since += dt; _picked += dt; _quiet = maxf(_quiet - dt, 0.0); _held = _held + dt if has(holder) else 0.0
	ball.goal = sides[0].goal if ball.spot.x > 0.0 else sides[1].goal
	for s in sides: s.kc._free += dt; s.duel._rest = maxf(s.duel._rest - dt, 0.0)
	if phase == "goal" and _t > 5.0: kickoff(1 - last)
	elif phase == "over" and _t > 4.0 and league: phase = "done"; main.league.finish(sides[0].score, sides[1].score); main.league.open()
	elif phase == "over" and _t > 6.0:
		for s in sides: s.score = 0
		clock = 0.0; half = 1; stats = {"passes": [0, 0], "good": [0, 0], "shots": [0, 0], "won": [0, 0]}; kickoff(0)
	elif phase == "half" and _t > 5.0: half = 2; kickoff(1)
	if phase == "play" and not opening: clock += dt
	if phase == "play" and clock > HALF * half and (holder == null or absf(ball.spot.x) < 10.0): # not in the middle of an attack
		phase = "half" if half == 1 else "over"; _t = 0.0; var a := sides[0].score; var b := sides[1].score; main.say("HALF TIME" if half == 1 else "FULL TIME\n" + (name_ + " WIN" if a > b else str(rival.name) + " WIN" if b > a else "A DRAW")); main.sounds.whistle(2 if half == 1 else 3)
	if opening and (flat(ball.spot - _from).length() > 0.7 or _t > 9.0 and not (led() and holder == main.man)): opening = false
	_think(dt)
	for r in men: r.step(theirs, shown); var gk: bool = r == of(r).men[0]; r.position.x = clampf(r.position.x, -L - (1.7 if gk else -0.25), L + (1.7 if gk else -0.25)); r.position.z = clampf(r.position.z, -B + 0.25, B - 0.25)
	_apart(); _ball(dt)
	if _n % 6 == 0: (mark.material_override as StandardMaterial3D).albedo_color = Color(0.25, 0.95, 0.35) if one and ours() and holder and holder != main.man and _open(ball.spot, main.man.position, sides[1]) > 0.6 else Color(1.0, 0.85, 0.15) # green: he is free, now is the time to call
	mark.visible = led(); mark.position = who().position + Vector3(0, 2.2, 0); board.text = "%s %d - %d %s   %s %d:%02d" % [name_, sides[0].score, sides[1].score, rival.name, ["1ST", "2ND"][half - 1], int(clock) / 60, int(clock) % 60]
	if phase in ["half", "over", "done"]: board.text += "\nSHOTS %d - %d    PASSES %d - %d    WON BACK %d - %d" % [stats.shots[0], stats.shots[1], stats.good[0], stats.good[1], stats.won[0], stats.won[1]]
func who() -> Runner: return hero if phase == "goal" and hero and _t > 0.5 else hands() if hands() else main.man # whom the thumb leads

func _apart() -> void:
	for i in men.size():
		for k in range(i + 1, men.size()):
			var a := men[i]; var b := men[k]; var d := b.position - a.position; d.y = 0.0; var l := d.length()
			if l > 0.62 or l < 0.01 or a.state == "slide" or b.state == "slide": continue
			d = d / l * (0.62 - l) * 0.5; b.position += d; a.position -= d

func _ball(dt: float) -> void:
	if phase == "play" and not ball.held and absf(ball.spot.x) > L + Ball.R and absf(ball.spot.z) < Goal.W and ball.spot.y < Goal.H: # rolled over the line at somebody's foot: that is a goal too
		var g: Goal = ball.goal; var id := ball.get_instance_id(); if not g._in.has(id): g._in[id] = true; g.hit += 1
	for i in 2: # a goal
		if sides[i].goal.hit != sides[1 - i].hits:
			sides[1 - i].hits = sides[i].goal.hit
			if phase == "play": sides[i].score += 1; phase = "goal"; _t = 0.0; last = i; hero = _kicker if _kicker and team[_kicker] == i else _nearest(ball.spot, i); main.say("GOAL!"); main.sounds.whistle(1); main.ground.joy = 1.4
	for s in sides:
		if s.keeper.me and s.keeper.holds:
			if holder: holder.touch.reset(); holder.ball = null; holder = null
			ball.show_at(1.0); last = team[s.men[0]]; kicked = last; _kicker = null; _since = 1.0; opening = false; return
	if holder and holder.ball != ball: holder = null # a tackle took it
	if holder == null: for r in men: if r.ball == ball: holder = r # a goalkeeper has thrown it to him
	var h := holder
	if h:
		if h.touch.mine() or h.touch.trap > -99: last = team[h]
		if h.touch.away >= 0.0 and h.touch.away < 0.03 and not (_kicker == h and _since < 0.2):
			_kicker = h; _since = 0.0; last = team[h]; kicked = last; _meant = []
			if h.touch.passed: stats.passes[last] += 1; _meant = [last]
			elif ball.vel.length() > 11.0 and ball.vel.x * of(h).dir > 5.0: stats.shots[last] += 1
		if h.touch.passed and h.touch.away > 0.08:
			var to: Runner = h.touch.passed; h.touch.reset(); h.ball = null; holder = null; if phase == "play": _own(to, true)
		elif h.touch.away > 0.22: h.touch.reset(); h.ball = null; holder = null
	if holder == null: ball.tick()
	for s in sides: if s.keeper.me: s.keeper.solid(ball)
	if ball.vel.length() > 5.0: for r in men: if r != holder and (r != _kicker or _since > 0.3) and r != of(r).men[0] and Flesh.stop(r, ball, true): last = team[r]
	if last != kicked or has(holder) and holder != _kicker and holder != of(holder).men[0]: kicked = -1
	if phase == "play": _legs()
	main.sounds.watch([ball]); if phase != "play": return
	if has(holder):
		if _meant: stats.good[_meant[0]] += int(team[holder] == _meant[0]); _meant = []
		if _quiet <= 0.0 and not opening: _poked()
	elif _n % 5 == 0: _race()

## A ball along the ground does not run between a man's feet: he gets a foot to it, and it is his. What only touches him lies against him.
func _legs() -> void:
	if ball.held or not ball.visible or ball.spot.y > 0.4: return
	for r in men:
		if r == holder and r.touch.coming and r.touch.trap == -99 and r.state in READY and _since > 0.3: # it is meant for him, and it has reached him before he had a touch ready: he stops it
			var o := flat(ball.spot - r.position); var u := flat(ball.vel - r.mind.velocity()); var near := clampf(-o.dot(u) / maxf(u.length_squared(), 0.01), 0.0, 0.05)
			if (o + u * near).length() < 0.24 and u.length() < (13.0 if r == of(r).men[0] else 9.0): ball.vel = r.mind.velocity() * 0.9 + up(u) * 0.12; ball.skid = 0.0; ball.curl = 0.0; ball._hop = 0.0; _own(r, false); last = team[r]; return
		if r == of(r).men[0]:
			if r != holder and r.state in READY + ["gk_ready", "gk_side"] and ball.vel.length() <= 3.0: Flesh.clear(r, ball)
			continue
		if r == holder or r == _kicker and _since < 0.4 or r.state not in READY: continue
		var d := flat(ball.spot - r.position); if d.length() > 1.1: continue
		var v := flat(ball.vel - r.mind.velocity()); var soon := clampf(-d.dot(v) / maxf(v.length_squared(), 0.01), 0.0, 0.08)
		var easy: bool = led() and team[r] == 1 and level < 0.75; var takes := (d + v * soon).length() < (0.26 if easy else 0.3) and v.length() < (11.0 if easy else 13.0) and not opening
		if takes and has(holder): takes = not easy and team[r] != team[holder] and _quiet <= 0.0 and holder.state != "kick" and flat(ball.spot - holder.position).length() > 0.45
		elif takes and team[r] != last: takes = _since > (0.32 if easy else 0.2) # struck at him from close by he has no time to
		if not takes:
			if ball.vel.length() <= 5.0: Flesh.clear(r, ball)
			continue
		if team[r] != last: stats.won[team[r]] += 1; _quiet = 0.8
		ball.vel = r.mind.velocity() * 0.9 + up(v) * 0.12; ball.skid = 0.0; ball.curl = 0.0; ball._hop = 0.0; _own(r, false); last = team[r]; return

## Whoever gets his body to the ball of a man who has let it run takes it from him.
func _poked() -> void:
	var gap := flat(ball.spot - holder.position).length(); if holder.state == "kick": return
	for r in foes(holder).men:
		if r == foes(holder).men[0] or r.state not in READY: continue
		var d := ball.spot - r.position; d.y = 0.0; var l := d.length()
		if not (l < 0.62 and l < gap - 0.1 and d.dot(Vector3(sin(r.facing), 0, cos(r.facing))) > 0.1): _near[r] = 0; continue
		_near[r] = _near.get(r, 0) + 1
		if _near[r] > (4 if r == main.man else 16): _near[r] = 0; _quiet = 0.8; stats.won[team[r]] += 1; _own(r, false); return

## Nobody has it: who gets to it first?
func _race() -> void:
	var road := ball.flight(120); var v := flat(ball.vel).length(); var best: Runner = null; var t := 99.0; _when = {}
	for r in men:
		if r == of(r).men[0] and r != holder or r.state not in READY and r != holder and not r.mind.early or r == _kicker and _since < 0.5: continue
		var takes: bool = r == holder and r.touch.coming and flat(ball.spot - r.mind.pos).length() < 3.0; var pos := flat(r.mind.pos) + flat(r.mind.velocity()) * (0.08 if takes else 0.25)
		var slow := 0.0 if r == holder else (0.2 if team[r] == last else 0.45) + (0.3 if r.pace < 2.0 else 0.0) + (lerpf(0.24, 0.0, level) if team[r] == 1 and not by_itself else 0.0)
		for i in range(0, 120, 6):
			var p := road[i]; if p.y > 1.9: continue
			var need := slow + maxf(pos.distance_to(flat(p)) - (0.9 if takes else 0.5), 0.0) / 5.6
			if need <= i * Mover.TICK + 0.02 or i == 114: _when[r] = [maxf(i * Mover.TICK, need), p]; break
		if _when.has(r) and _when[r][0] < t: t = _when[r][0]; best = r
	for s in sides:
		var k := s.keeper; k.claims = false; if k.me == null or not k._plan.is_empty(): continue
		for i in range(0, 120, 6):
			var p := road[i]; if p.x * -s.dir < L - 11.0 or absf(p.z) > 8.0 or p.y > 0.6 or absf(p.x) > L - 0.2: continue
			var need := flat(p - k.me.position).length() / 5.2 + 0.3; if need < i * Mover.TICK + 0.05 or i == 114 and v < 3.0: k.claims = maxf(i * Mover.TICK, need) < t - 0.05
			if k.claims and not hands_ok(sides.find(s), p): # not with his hands: he runs to it and plays it as the others do
				k.claims = false; if holder != s.men[0] and s.men[0].state in READY + ["gk_ready", "gk_side"]: _own(s.men[0], v > 3.0 or flat(ball.spot - s.men[0].position).length() > 2.0); return
			if need < i * Mover.TICK + 0.05 or i == 114: break
		if k.claims and (holder == null or team[holder] != team[s.men[0]]):
			if holder: holder.touch.reset(); holder.ball = null; holder = null
			return
		k.claims = false
	if best == null or best == holder or best.state not in READY or v > 15.0 and t < 0.45: return
	if holder and (holder.state in ["kick", "thigh", "chest", "head", "nod", "volley", "bike"] or holder.touch.trap > -99 and flat(ball.spot - best.mind.pos).length() > 0.9 or _when.has(holder) and _when[holder][0] < t + 0.22): return
	if holder and team[holder] == team[best] and holder.touch.coming: return
	var d := flat(ball.spot - best.position).length(); _own(best, ball.spot.y > 0.45 or ball._hop > 2.0 or v > 4.0 and not (d < 1.5 and v < 7.0))

# --- what everybody does
func _nearest(p: Vector3, side: int, but: Runner = null) -> Runner:
	var best: Runner = null; var l := 1e9
	for r in sides[side].men: var d := r.position.distance_squared_to(p); if r != sides[side].men[0] and r != but and d < l: l = d; best = r
	return best

## How open is the way from a to b: 0 = one of them stands in it, 1 = clear.
func _open(a: Vector3, b: Vector3, them: Five, keeper := false) -> float:
	var x := flat(a); var way := flat(b) - x; var l := way.length(); if l < 0.1: return 0.0
	way /= l; var least := 9.0
	for r in them.men:
		if r == them.men[0] and not keeper: continue
		var d := flat(r.position + r.mind.velocity() * 0.3) - x; var far := d.dot(way); if far < 0.2 or far > l + 1.5: continue
		least = minf(least, absf(d.cross(way)) - 0.6 - minf(far, l) * 0.09)
	return smoothstep(-0.8, 1.2, least)

func _think(dt: float) -> void:
	_back_in_goal(); if led(): _pick()
	for i in 2: _keep(i, dt)
	var hs := team[holder] as int if holder else last; var stop := phase != "play"
	for i in 2:
		var s := sides[i]
		if s.dc.man: s.duel.meet()
		if s.dc.man and not Duel.REACH.has(s.dc.man.state) and not (s.dc.man == main.man and led()): s.dc.man = null
		if s.duel.told == "FOUL": s.duel.told = ""; _foul(i); return
		if phase == "goal" and _t > 0.5: _joy(s, i == last)
		elif stop:
			for r in s.men: if r != s.men[0]: r.want = Vector2.ZERO; r.sprint = false; r.watch = ball
		elif i == hs: _attack(s)
		else: _defend(s, dt)
	wants = maxf(wants - dt, 0.0) if holder and team[holder] == 0 and holder != main.man else 0.0
	if holder and (team[holder] == 1 or not led() or one and holder != main.man): _play(holder) # the game never plays the ball for a man of his owner's
	elif holder and main._stick < 0 and not main.driven: holder.want = Vector2.ZERO

## After a goal: he runs off to the corner, his mates after him; the others walk back to their places.
func _joy(s: Five, ours: bool) -> void:
	if holder: _drop()
	var c := Vector3((L - 4.0) * s.dir, 0, (B - 2.0) * (signf(hero.position.z) if absf(hero.position.z) > 0.5 else 1.0)); var k := 0
	for r in s.men:
		if r == s.men[0] or r.state not in READY: continue
		k += 1
		if not ours: _go(r, Vector3(HOME[k].x * s.dir, 0, HOME[k].y * s.dir), 0.8); r.want = r.want.limit_length(0.45)
		elif r == hero: _go(r, c, 1.0, true)
		else: _go(r, hero.position + Vector3(-s.dir, 0, 0).rotated(Vector3.UP, (k - 2.5) * 0.7) * 1.5, 0.5, true)

func _mine(r: Runner) -> bool: return phase != "goal" and r == main.man and led() and (main._stick >= 0 or main.driven) and hands() == null and (not pressing or mine()) ## the thumb leads him now

func _go(r: Runner, p: Vector3, near := 0.6, fast := false) -> void:
	if r == holder or _mine(r) or r.state not in READY: return
	p.x = clampf(p.x, -L + 1.0, L - 1.0); p.z = clampf(p.z, -B + 1.0, B - 1.0); var d := flat(p - r.position); var l := d.length(); r.mind.still = 0.0
	if l < near or r.want == Vector2.ZERO and l < near + 0.9: # there: he faces the ball
		var o := flat(ball.spot - r.position); r.sprint = false; r.want = o.normalized() * 0.2 if absf(wrapf(atan2(o.x, o.y) - r.facing, -PI, PI)) > (0.35 if r.state == "turn" else 0.8) else Vector2.ZERO; return
	var hot: bool = pressing and led() and team[r] == 0 and (r == main.man or r == sides[0].press); r.want = d / l * (1.0 if hot and l > 1.0 else clampf(0.35 + l * 0.12, 0.4, 1.0)); r.sprint = fast and l > (2.2 if hot else 4.0)

## With the ball: one behind it, one on each side, one in front; each a step to where the pass to him is clear.
func _attack(s: Five) -> void:
	s.lost = 0.0; var b := ball.spot + ball.vel * 0.3; var i := sides.find(s); var them := sides[1 - i]; var free: Array[Runner] = []
	for r in s.men: if r != s.men[0] and r != holder: free.append(r)
	if _n % 20 == i * 10 or s.spots.size() != free.size() or s.spots.has(holder):
		var x := clampf(b.x * s.dir, -L + 5.0, L - 6.5); var side := signf(b.z) if absf(b.z) > 1.0 else 1.0
		var at := [Vector3((x + 7.5) * s.dir, 0, -side * 3.5), Vector3((x - 3.5) * s.dir, 0, -side * 5.0), Vector3((x + 2.5) * s.dir, 0, side * 7.5)] # one in front, one behind on the other side: a triangle
		at[0].x = clampf(at[0].x * s.dir, -L, L - 3.5) * s.dir
		var used := {}; s.spots = {}
		for p: Vector3 in at: # who has the shortest way to it
			var best: Runner = null; var l := 1e9
			for r in free: var d := r.position.distance_to(p); if not used.has(r) and d < l: l = d; best = r
			if best == null: break
			used[best] = true; var most := -9.0; var got := p
			for o in [Vector3.ZERO, Vector3(0, 0, 2.5), Vector3(0, 0, -2.5), Vector3(2.5, 0, 0), Vector3(-2.5, 0, 0), Vector3(1.8, 0, 3.8), Vector3(1.8, 0, -3.8)]:
				var q: Vector3 = p + o * Vector3(s.dir, 1, 1); q.x = clampf(q.x, -L + 2.0, L - 2.5); q.z = clampf(q.z, -B + 1.5, B - 1.5); var v: float = _open(b, q, them) + minf(_nearest(q, 1 - i).position.distance_to(q), 4.0) * 0.2 - o.length() * 0.04 - best.position.distance_to(q) * 0.02
				if v > most: most = v; got = q
			s.spots[best] = got
	for r: Runner in s.spots: _go(r, s.spots[r] if r != s.sent else r.position, 0.7, true) # the one the goalkeeper looks for stands and looks back

func _defend(s: Five, dt: float) -> void:
	s.lost += dt; var i := sides.find(s); var user := i == 0 and led(); var push := user and pressing; var g := s.own.position; var b := ball.spot; var h := holder; var p: Runner = null; var l := 1e9
	for r in s.men: # who goes to the ball
		if r == s.men[0] or r.state not in READY: continue
		var d: float = r.position.distance_to(b) - (1.2 if r == s.press else 0.0) + (3.0 if (r.position.x - b.x) * s.dir > 1.0 else 0.0); if d < l: l = d; p = r
	if push and main.man.state in READY: p = main.man
	s.press = p; var left := []; for q in sides[1 - i].men: if q != sides[1 - i].men[0] and q != h: left.append(q)
	left.sort_custom(func(x, y): return x.position.distance_squared_to(g) < y.position.distance_squared_to(g)); var free := s.men.filter(func(r): return r != s.men[0] and r != p)
	if push or (by_itself or i == 1 and level > 0.6) and s.lost < (3.5 if by_itself else 9.0 * level) and b.x * s.dir > -4.0 and not opening and not ball.held: # one more goes with him, from the other side
		var two: Runner = null; var m := 9.0 if push else 7.0
		for r: Runner in free: var d: float = r.position.distance_to(b); if r.state in READY and d < m: m = d; two = r
		if two and p: free.erase(two); var from := (p.position - b) * Vector3(1, 0, 1); _go(two, b + ((g - b).normalized() - from.normalized() * 0.6).normalized() * 1.1 + (h.mind.velocity() * 0.35 if h else Vector3.ZERO), 0.4, true)
	for q: Runner in left: # the others stand between their men and the goal, a little to the side of the ball
		var best: Runner = null; var m := 1e9
		for r: Runner in free: var d: float = r.position.distance_to(q.position); if d < m: m = d; best = r
		if best == null: break
		free.erase(best); var a := q.position + q.mind.velocity() * 0.3; var at := a + (g - a).normalized() * 1.8 + (b - a).limit_length(1.0); if opening: at = _back(at)
		_go(best, at, 0.8, true)
	for r: Runner in free: _go(r, b + (g - b) * 0.45, 0.8, true)
	if p == null or _mine(p): return
	if opening: _go(p, _back(b + (g - b).normalized() * 4.6)); return
	if ball.held: _go(p, b + (g - b).normalized() * 7.0, 0.8); return # it is in the goalkeeper's hands: nobody stands on his toes
	if h == null or not has(h): _go(p, _when[p][1] if _when.has(p) else b, 0.2, true); return
	var gap := flat(b - p.position).length(); var v := h.mind.velocity(); s.waits = s.waits + dt if gap < 3.5 else 0.0; var goes := push or (b - g).length() < (9.0 if user or by_itself else lerpf(6.0, 14.0, level)) or not user and s.waits > s.bides # his owner's men hold the other one up; they go in when PRESS is held
	var at := b + (g - b).normalized() * (0.9 if goes else 2.2) + v * clampf(gap / 7.0, 0.05, 0.8); _go(p, at, 0.35, true)
	s.look -= 1; if s.look > 0 or not goes or s.duel._rest > 0.0 or gap > 2.0 or gap < 0.4 or not Duel.ready(p) or h.state == "kick" or s.dc.man and Duel.REACH.has(s.dc.man.state): return
	s.look = 5 if push else 9; s.dc.man = p; s.dc.mate = h; var k: String = ["poke", "block", "hook"].pick_random(); var q := Duel.plan(p, b, v, h.position, k)
	if q[0] < 0.2: s.duel.go(k, q); s.duel._rest = 1.0 if push else 1.8 if by_itself or i == 0 else lerpf(2.8, 1.4, level); s.waits = 0.0; s.bides = randf_range(0.3, 1.1) * (1.0 if user or by_itself else lerpf(1.6, 0.4, level))

func _back(p: Vector3) -> Vector3: var d := p - _from; d.y = 0.0; return p if d.length() > 4.2 else _from + (d.normalized() if d.length() > 0.1 else Vector3.RIGHT) * 4.3

func _foul(by: int) -> void:
	var spot := ball.spot; spot.x = clampf(spot.x, -L + 6.0, L - 6.0); _drop(); ball.put(spot); opening = true; _from = ball.spot; _t = 0.0; main.say("FOUL"); main.sounds.whistle(1); last = 1 - by
	var r := _nearest(spot, 1 - by); for q in sides[1 - by].men: if q != sides[1 - by].men[0] and q.state in READY and (r.state not in READY or q.position.distance_to(spot) < r.position.distance_to(spot)): r = q
	_own(r, false)

func _keep(i: int, dt: float) -> void:
	var s := sides[i]; var k := s.keeper; if k.me == null: return
	k.barred = kicked == i; k.mild = 0.0 if by_itself or i == 0 else 0.7 * (1.0 - level); s.kc.man = holder if holder else _nearest(ball.spot, 1 - i)
	if k.holds:
		if s.sent == null: # the man nobody is near
			var most := -9.0; for r in s.men: if r != s.men[0]: var v: float = minf(_nearest(r.position, 1 - i).position.distance_to(r.position), 7.0) + 3.0 * _open(ball.spot, r.position, sides[1 - i]) - 0.15 * r.position.distance_to(ball.spot); if v > most: most = v; s.sent = r
		if i == 0 and led() and not one:
			var st: Vector2 = main._thumb.rotated(main._view_turn()) if main._stick >= 0 else Vector2.ZERO; k.waits = true; k.steer = st
			if st.length() > 0.2 and k.order == "": var to := aim(st, k.me); s.sent = to if to else s.sent
			var left := HANDS - k._since; if left < 5.0 and int(left) != int(left + dt) and k.order == "" and k._send == "": main.say(str(int(left) + 1))
			if left <= 0.0 and k.order == "": k.order = "throw"
		else: k.waits = false
		s.kc.man = s.sent
	else: s.sent = null
	var out := false; var h := holder
	if h and team[h] != i and h.position.distance_to(s.own.position) < 12.0: out = _open(ball.spot, s.own.position, s) > (0.35 if k.bold > 0.5 else 0.6)
	var gap := flat(ball.spot - s.men[0].position).length(); k.hunts = out and h.state != "kick" and h.position.distance_to(s.own.position) < 10.0 and gap < (7.0 if k.hunts else 5.5) and _nearest(ball.spot, i).position.distance_to(ball.spot) > 1.3 # nobody else is on him
	var called := i == 0 and led() and calling; k.called = called; k.bold = move_toward(k.bold, 1.0 if out or called else 0.0, dt * (12.0 if called else 3.0 if out else 1.2)); k.tick(dt); if phase != "play" and not k.holds: s.men[0].want = Vector2.ZERO

## A man led by the game has the ball.
func _play(r: Runner) -> void:
	var early: bool = r == of(r).men[0] and r.touch.coming and not r.touch.high and r.touch._then.is_empty() and flat(ball.spot - r.position).length() < 3.0 # a goalkeeper knows what he will do before it is there
	if not has(r) and not early or r.touch.asked != "" or r.state == "kick":
		r.want = Vector2.ZERO; r.sprint = false; return
	if _n % 4: return
	var s := of(r); var them := foes(r); var g := flat(s.goal.position - r.position); var d := g.length(); var f := _nearest(r.position, 1 - team[r]); var o := flat(f.position + f.mind.velocity() * 0.2 - r.position); var hard := o.length() < 2.6; var turned := absf(wrapf(atan2(g.x, g.y) - r.facing, -PI, PI)); var gk := r == s.men[0]; if gk: hard = true
	if not opening and not (wants > 0.0 and one and led() and team[r] == 0) and d < 13.0 and turned < 1.2 and _held > (0.2 if d < 7.0 else 0.4) and absf(r.position.z) < d * 0.9:
		var z := (Goal.W - 0.35) * (1.0 if randf() < 0.5 else -1.0); if _open(ball.spot, Vector3(s.goal.position.x, 0, z), them) > 0.35 or d < 6.0:
			var at := s.goal.position + Vector3(0, 0, z + randfn(0.0, (0.05 if by_itself or team[r] == 0 else lerpf(0.075, 0.025, level)) * d)); r.touch.ask("hard", randf_range(0.2, 0.75), null, false, atan2(at.x - ball.spot.x, at.z - ball.spot.z)); return
	var called: bool = wants > 0.0 and one and led() and team[r] == 0
	if called and has(r) and _held > 0.15: # his owner has called for it
		var m: Runner = main.man; var far := flat(m.position - r.position).length(); var clear := _open(ball.spot, m.position + m.mind.velocity() * 0.4, them)
		if far > 2.0:
			wants = 0.0; r.touch.ask("lob" if far > 6.0 and clear < 0.3 and o.length() > 1.5 else "side", 0.35, m, o.length() < 2.2); return
	if not called and (early or _held > (0.35 if hard else 1.0 if not opening else 0.9)):
		var best: Runner = null; var most := 0.75 if hard or opening else 1.25; if gk: most = 1.1 # so near his own goal only what is safe
		for m in s.men:
			if m == r or m == s.men[0] or m.state not in READY: continue
			var e := flat(m.position - r.position); var l := e.length(); if l < 3.0: continue
			var clear := _open(ball.spot, m.position + m.mind.velocity() * 0.4, them); if gk and clear < 0.6: continue # not through somebody, in front of his own goal
			var v: float = clear + 0.03 * e.x * s.dir + (0.14 if gk else 0.08) * minf(_nearest(m.position, 1 - team[r]).position.distance_to(m.position), 5.0) - 0.02 * absf(l - 8.0) - 0.12 * absf(wrapf(atan2(e.x, e.y) - r.facing, -PI, PI))
			if v > most: most = v; best = m
		if best: r.touch.ask("side", randf_range(0.2, 0.5), best, hard); return
		if gk and _held > 0.8: r.touch.ask("lob", 0.7, _nearest(r.position + Vector3(15.0 * s.dir, 0, 0), team[r]), true); return # nobody free: long
		if hard and not gk and _held > 1.2 and s.men[0].state in READY + ["gk_ready", "gk_side"] and r.position.distance_to(s.own.position) < 14.0 and _open(ball.spot, s.men[0].position, them) > 0.8 and s.keeper.me: r.touch.ask("side", 0.3, s.men[0], true); return # back to his goalkeeper
	if opening: r.want = Vector2.ZERO; return
	var way := g.normalized()
	if o.length() < 4.5 and o.dot(way) > -0.3: var side := way.orthogonal(); way += (-side if side.dot(o) > 0.0 else side) * smoothstep(4.5, 1.2, o.length()) * 1.3
	if absf(r.position.z) > B - 2.0 and way.y * r.position.z > 0.0: way.y = -way.y * 0.4
	var mate: bool = one and led() and team[r] == 0; var now := atan2(r.want.x, r.want.y) if r.want.length() > 0.2 else r.facing # he bends his run, so that the ball stays with him
	var bend := clampf(wrapf(atan2(way.x, way.y) - now, -PI, PI), -0.22, 0.22); r.want = Vector2(sin(now + bend), cos(now + bend)) * (0.5 if called else 0.7 if mate and o.length() > 2.0 else 0.9); r.sprint = not mate and o.length() > 5.0 and d > 10.0 and turned < 0.5

# --- the thumb
func _pick() -> void:
	if one: return
	var s := sides[0]; if holder and team[holder] == 0:
		if holder != main.man: _lead(holder)
		return
	var m: Runner = main.man; if _picked < 0.7 or m.state not in READY and m.state != "kick": return
	var at := ball.spot + ball.vel * 0.3; var best := s.press if s.press and holder else _nearest(at, 0); if best == null or best == m: return
	if m.position.distance_to(at) > best.position.distance_to(at) + (2.0 if main._stick < 0 else 3.5): _lead(best)

func _lead(r: Runner) -> void:
	var m: Runner = main.man; if r == m: return
	main.man = r; r.want = m.want if main._stick >= 0 or main.driven else Vector2.ZERO; r.sprint = m.sprint; m.sprint = false; m.want = Vector2.ZERO; _picked = 0.0; main._said = r.touch.grades

## One man for the whole match, or whoever has the ball.
func choose() -> void: one = not one; main.say("YOU ARE ONE PLAYER" if one else "YOU LEAD THE TEAM"); _said_one()
func _said_one() -> void: (main._buttons["BALL"].get_meta("label") as Label).text = ("ONE\nPLAYER" if one else "WHOLE\nTEAM") if on else "BALL"
func ours() -> bool: return holder != null and team[holder] == 0 or sides[0].keeper.holds ## his mate has it
## The other key: somebody else.
func change() -> void:
	if one: return
	var b := _nearest(ball.spot, 0, main.man); if b: _lead(b); _picked = -0.8

## PRESS: he goes for the ball for as long as the key is held; close to it already he puts his foot in at once.
func press() -> void:
	pressing = true; var m: Runner = main.man; if holder and team[holder] == 1 and flat(ball.spot - m.position).length() < 1.5 and sides[0].duel._rest <= 0.0: tackle(false); sides[0].duel._rest = 0.7

func tackle(slide: bool) -> void:
	var s := sides[0]; var m: Runner = main.man; if s.dc.man and Duel.REACH.has(s.dc.man.state): return
	s.dc.man = m; s.dc.mate = holder if holder and team[holder] == 1 else _nearest(ball.spot, 1)
	if slide: s.duel.slide()
	else: s.duel.stand()

## The team mate he means: the one nearest the way he points; one whose way is shut only if there is nobody else.
func aim(way: Vector2, from: Runner = null) -> Runner:
	var m: Runner = from if from else main.man; var best: Runner = null; var least := 9.0
	for r in sides[0].men:
		if r == m or r.state not in READY + (["gk_ready", "gk_side"] if r == sides[0].men[0] else []): continue
		var e := flat(r.position + r.mind.velocity() * 0.4 - m.position); var l := e.length(); if l < 2.5: continue
		var a := absf(way.angle_to(e)); var c := a + l * 0.012 + 0.7 * (1.0 - _open(ball.spot, r.position + r.mind.velocity() * 0.4, sides[1])) + 1.2 * maxf(a - 0.9, 0.0) + (0.3 if r == sides[0].men[0] else 0.0); if c < least: least = c; best = r
	return best

## The keys with the ball in his goalkeeper's hands: PASS throws it to the man he looks at, CROSS and SHOOT kick it long.
func order(what: String) -> void:
	var k := sides[0].keeper; if k._send != "": return
	k.order = "long" if what in ["LOB", "SHOOT"] else "throw"
	if k.order == "long" and main._stick < 0: for r in sides[0].men: if r != k.me and r.position.x * sides[0].dir > s_x(): sides[0].sent = r
func s_x() -> float: return sides[0].sent.position.x * sides[0].dir if sides[0].sent else -99.0

func kick(kind: String, p: float, rush: bool) -> void:
	var m: Runner = main.man; if m.ball != ball: return
	var way: Vector2 = m.want if m.want.length() > 0.12 else Vector2(sin(m.facing), cos(m.facing)); var s := sides[0]
	if kind == "lob" and m.want.length() <= 0.12 and m.position.x * s.dir > 4.0: way = flat(s.goal.position - Vector3(4.0 * s.dir, 0, 0) - m.position) # from the side, with no way given: into the middle
	if kind == "through": # not to his feet but in front of him, for him to run on to
		var to := aim(way); if to == null: m.touch.ask("side", p, null, rush); return
		var at := flat(to.position + to.mind.velocity() * 0.4) + (Vector2(s.dir, 0) + way.normalized() * 0.5).normalized() * (2.5 + 4.0 * p); at.x = clampf(at.x, -L + 2.0, L - 3.0); at.y = clampf(at.y, -B + 1.5, B - 1.5); m.touch.ask("side", p, to, rush, up(at)); return
	if kind != "hard": m.touch.ask(kind, p, aim(way), rush); return
	var g := sides[0].goal.position; var e := flat(g - m.position); if m.want.length() <= 0.12 or absf(way.angle_to(e)) > 1.2: way = e # SHOOT is at goal
	var x := maxf(e.x, 0.5); var z := clampf(m.position.z + way.y / maxf(way.x, 0.1) * x, -Goal.W, Goal.W); var gap := signf(-sides[1].men[0].position.z + 0.001)
	z = (signf(z) if absf(z) > Goal.W * 0.55 else gap) * (Goal.W - 0.35); m.touch.ask("hard", p, null, rush, atan2(x, z - m.position.z)); if m.touch.asked == "hard": m.touch.goal_at = Vector3(g.x, 0, z)
