class_name Fives extends RefCounted
## A small match, three a side and a goalkeeper each, on a court of 50 by 26 m: the same men, ball, keys and camera as in the drills, only more of them. Nobody here has a Job, so everyone plays the ball just as he does in training.
## Boards all round keep the ball in play. What the men without the ball do: attackers spread over four places and look for a gap to be passed to, defenders send one to the ball and stand between the others and the goal.
const L := 25.0
const B := 13.0
const N := 3 ## men in the field on each side
const RIVAL := {"name": "RED CLAY", "shirt": Color(0.43, 0.05, 0.05), "shorts": Color(0.75, 0.75, 0.74), "level": 0.78}
const HOME := [Vector2(-L + 0.9, 0), Vector2(-13.0, 1.0), Vector2(-7.0, -7.0), Vector2(-4.8, 3.6)] ## before a kick-off; the last one takes it
const INTRO := Entrance.CINEMA + 3.4 ## seconds the camera flies in before the first kick-off, if he comes from the menu
const HALF := 150.0 ## seconds of play in each half
const GOLD := 120.0 ## how long they play for the golden goal
const AREA := 6.0 ## inside this line a goalkeeper may use his hands
const HANDS := 8.0 ## the laws: so long may a goalkeeper hold it
const READY := ["idle", "rest", "move", "turn", "run_stop", "run_start", "cut"]
class Five:
	var ledger: Ledger; var index := 0
	var score: int: ## counted from the ledger; only the checks set it
		get: return ledger.score(index)
		set(n): ledger.set_(index, n)
	var plan := {"style": 1, "press": 1, "ball": 1} ## what their manager wants: see Manager.ORDERS
	var men: Array[Runner] = []; var dir := 1.0; var goal: Goal; var own: Goal; var keeper: Keeper; var kc := Seen.new(); var duel: Duel; var dc := Seen.new(); var press: Runner; var side := 1.0; var spots := {}; var marks := {}; var look := 0; var bides := 1.0; var waits := 0.0; var sent: Runner; var hits := 0; var slid := 3.0; var calm := true; var lost := 9.0
	var habit := "" ## what this club is known for: see Clubs.HABITS
	var star: Runner ## the man all their balls go to, if that is their way
	var got := -9.0 ## when the others had it last
	var run: Runner ## this one runs in behind them now, and may be given it into his run
	var run_to := Vector3.ZERO
	var show: Runner ## this one comes and shows himself, where he can be found
	var show_at := Vector3.ZERO
	var run_for := 0.0 ## so long still; below nothing: so long ago
var main
var on := false
var contest = null ## this match counts: the League or Cup it belongs to; when it is over its page comes up
var rival := RIVAL ## who the others are, what they wear and how good they are (0 to 1; half = as in a friendly)
var name_ := "BLUE"
var level := 0.5
var edge := 0.0 ## beyond the best of the old ones: 0 to 1, quicker to think, to press and to shoot
var one := false ## he is one man for the whole match; the game plays his mates and his goalkeeper
var watched := false ## the manager at the line: the game plays both sides, nobody is under the thumb
var overs := 0 ## how often it went over the fence, for the checks
var flair := Flair.new(self) ## what earns a side its special shot
var fit := Fit.new(self) ## wind, knocks, cards and bans
var why_off := ""
var laws: Futsal = null ## the laws of futsal, if he chose them: no boards at the lines
var wants := 0.0 ## and he has called for the ball
var front_goal: Goal
var yard: Node3D
var sides: Array[Five] = []
var men: Array[Runner] = []
var team := {} ## Runner -> 0 (the thumb's) or 1
var back_goal: Goal
var ball: Ball
var holder: Runner
var last := 0
var _won := 0 ## who scored; the ball may touch anybody after that
var phase := "play" ## play, goal, half, over
var half := 1
var pressing := false ## his owner holds PRESS: the man under the thumb and the next one go for the ball
var calling := false ## and KEEPER: he comes out
var clearing := 0.0 ## CLEAR was pressed without the ball: so long he still goes for it, and boots it away
var waits := false ## a kick-off or free kick on the street: nobody may take it until everybody is in his place and the whistle goes
var cut_ := 9.0 ## since the picture changed to the man who takes a kick
const CUT := 1.25 ## so long it stays with him
const BACK := 0.55 ## and so long it takes to come back to the game
var _wait := 0.0
var _seats := {} ## where each man stands for a kick-off
var _early := [] ## a kick he was told to take before the whistle
var opening := false ## a kick-off or free kick that has not been taken: the others keep their distance
var clock := 0.0
var by_itself := false ## both sides led by the game (for the checks)
var stats := {"passes": [0, 0], "good": [0, 0], "shots": [0, 0], "won": [0, 0], "had": [0, 0], "saves": [0, 0], "through": [0, 0]}
var mark := MeshInstance3D.new() ## over the man under the thumb
var board := Label.new() ## the score in words, for the checks
var dot := Color(0.86, 0.14, 0.14) ## the others on the map
var _t := 0.0
var _n := 0
var _from := Vector3.ZERO
var _kicker: Runner
var kicked := -1 ## the side that last kicked it on purpose, until somebody else has had it: its own goalkeeper may not take it in his hands
var hero: Runner ## who has just scored
var golden := false ## level after two halves: the next goal wins (not in the league)
## How fast time runs: for a moment after a goal it nearly stands, so that the net is seen.
## And when he is the goalkeeper himself and a hard shot is on its way: a thumb needs longer than a man's own hands do.
func pace_() -> float:
	if phase == "play" and gloved() and not alone: var k := sides[0].keeper; _eye = move_toward(_eye, 0.45 if k.me and k._saw >= 0 and not k._pass and k._plan.is_empty() and ball.vel.length() > 13.0 else 1.0, 0.25 if _eye > 0.5 else 0.08); return _eye
	_eye = 1.0; return 1.0 if phase != "goal" or not led() or _t > 0.45 else 0.12 if _t < 0.02 else 0.4
var _eye := 1.0
var _since := 9.0
var _held := 0.0
var _picked := 9.0
var _quiet := 0.0
var _meant := []
var _near := {} ## who has been on the ball of the man who has it, and for how long
var _was := []
var _stops := [0, 0]
var fast := 0.0 ## the last kick, m/s
var _shot := Vector3.ZERO ## where it was struck
var how := "" ## with his head, or out of the air
var again := false ## this goal has been shown again
var _when := {}

func _init(m) -> void: main = m
static func flat(v: Vector3) -> Vector2: return Vector2(v.x, v.z)
static func up(v: Vector2) -> Vector3: return Vector3(v.x, 0, v.y)
func of(r: Runner) -> Five: return sides[team[r]]
func foes(r: Runner) -> Five: return sides[1 - team[r]]
func has(r: Runner) -> bool: return r != null and r.ball == ball and r.touch.mine() and ball.spot.y < 0.9 and flat(ball.spot - r.mind.pos).length() < 2.3
## The ball is his owner's to play: at the feet of the man under the thumb, or in his goalkeeper's hands.
func mine() -> bool: return main.man.ball == ball or hands() != null
func hands() -> Runner: return sides[0].keeper.me if throws() and sides and sides[0].keeper.me and sides[0].keeper.holds else null
func led() -> bool: return not by_itself
## He is the goalkeeper himself: in his career, or chosen for a friendly.
var goalie := false
var alone := false ## only for the checks: his goalkeeper looks after himself
func gloved() -> bool: return one and led() and not watched and (contest.place == 0 if solo() else goalie if contest == null else false)
func throws() -> bool: return led() and (not one or gloved()) ## his goalkeeper's hands obey his thumb

## Who plays which way. At half time they change over: turned = his side plays toward x < 0.
var turned := false
func ends(other: bool) -> void:
	turned = other
	for i in 2:
		var s := sides[i]; s.dir = 1.0 if (i == 0) != other else -1.0; s.goal = front_goal if s.dir > 0.0 else back_goal; s.own = back_goal if s.dir > 0.0 else front_goal; s.side = 0.0
		for c in [s.kc, s.dc]: c.goal = s.own
		s.keeper.side = -s.dir; s.men[0].fence = s.own; s.spots = {}; s.men[0].touch.reset()
	for i in 2: sides[1 - i].hits = sides[i].goal.hit
	main.goal = sides[0].goal

# --- the yard
func _build() -> void:
	yard = Node3D.new(); main.add_child(yard); Looks.KITS.merge(Ground.KITS, true); _goals()
	for i in 2:
		var s := Five.new(); sides.append(s); s.ledger = ledger; s.index = i; s.dir = 1.0 if i == 0 else -1.0
		for k in N + 1:
			var r := Runner.new(); r.face = i * 11 + k * 2; r.number = [1, 4, 7, 11, 9][k]; r._off_beat = (k + i) % 2 == 0; r.looks = ("home" if i == 0 else "away") + ["", "_b", "_c"][k % 3] if k > 0 else ("keeper1" if i == 0 else "keeper2")
			yard.add_child(r); r.step_down.connect(_sand.bind(r)); s.men.append(r); men.append(r); team[r] = i; r.set_meta("seat", k); r.able.can = {"reach": 0.75, "reflexes": 0.75, "handling": 0.8, "distribution": 0.85} if k == 0 else {"passing": 0.85, "finishing": 0.85, "control": 0.85}
			r.brisk = true; r.mind.skill = 0.6; r.mind.best = Mover.TOP * (1.08 if i == 0 else 1.0)
		s.keeper = Keeper.new(s.kc); s.duel = Duel.new(s.dc)
	var pm := PrismMesh.new(); pm.size = Vector3(0.3, 0.22, 0.06); mark.mesh = pm; mark.rotation.z = PI; var y := StandardMaterial3D.new(); y.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; y.albedo_color = Color(1.0, 0.85, 0.15); mark.material_override = y; mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; yard.add_child(mark)

## The goals and the lines: on the street wider and higher ones than the laws of futsal allow.
var _chalk: MeshInstance3D
func _goals() -> void:
	for q in [front_goal, back_goal, _chalk]: if q: q.queue_free()
	front_goal = Goal.new(); back_goal = Goal.new(); yard.add_child(front_goal); front_goal.position = Vector3(L, 0, 0); Pitch.cast(front_goal); back_goal.side = -1.0; yard.add_child(back_goal); back_goal.position = Vector3(-L, 0, 0); back_goal.rotation.y = PI; Pitch.cast(back_goal)
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var p: Pitch = main.pitch
	p._path(st, [Vector2(-L, -B), Vector2(L, -B), Vector2(L, B), Vector2(-L, B)], true); p._path(st, [Vector2(0, -B), Vector2(0, B)], false); var ring := []; for i in 40: ring.append(Vector2.from_angle(TAU * i / 40) * 3.0)
	p._path(st, ring, true)
	for s in [-1.0, 1.0]:
		var bow := [] # six metres from the posts
		for z in [-1.0, 1.0]: for i in 10: bow.append(Vector2(L * s, Goal.W * z) + Vector2(-s, 0).rotated((PI / 2 * (9 - i) / 9.0 if z < 0.0 else -PI / 2 * i / 9.0) * s) * AREA)
		p._path(st, bow, false)
		for x in [AREA, 10.0]: p._path(st, [Vector2((L - x - 0.08) * s, 0), Vector2((L - x + 0.08) * s, 0)], false)
	_chalk = MeshInstance3D.new(); var m := _chalk; m.mesh = st.commit(); m.material_override = main.place.lines; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; yard.add_child(m)

var _soles := [-1, -1]
func _sand(foot: int, hard: float, r: Runner) -> void: # on the beach it flies up where he treads
	if not main.place.soft() or r.near > 1 and hard < 0.5: return
	if _soles[0] < 0: _soles = [r.skel.find_bone("Bip01 L Toe0"), r.skel.find_bone("Bip01 R Toe0")]
	main.place.kick_up(r.skel.global_transform * r.skel.get_bone_global_pose(_soles[foot]).origin, r.mind.velocity(), hard)

## While he reads the line-ups the men are made (k = 0), then the ground (k = 1): start() finds both there and has little left to do.
func ahead(k: int, c, foe: Dictionary) -> void:
	if on: return
	if k == 0:
		if yard: return
		Goal.court(true, main.law() == "futsal"); Ball.court(true); _build(); yard.visible = false; yard.process_mode = Node.PROCESS_MODE_DISABLED
		for r in men: r.position = Vector3(0, 0, -36)
		Goal.court(false); Ball.court(false); return
	var was := [contest, rival]; contest = c; rival = foe; early = true
	main.place.mood = main.weather(); main.place.go(main.ground(), Futsal.OUT if main.law() == "futsal" else 0.0); contest = was[0]; rival = was[1]
var early := false ## the ground of a match is there, but there is no match: a drill has to put its own back
func start() -> void:
	if on: return
	early = false
	on = true; _was = [main.man, main.mate, main.goal, main.view, main.ball]; Keeper.LINE = L; Goal.court(true, main.law() == "futsal"); Ball.court(true)
	if yard == null: _build()
	elif front_goal.wide != Goal.W: _goals()
	watched = contest is Manager and contest.watch; for s in sides: s.plan = {"style": 1, "press": 1, "ball": 1}
	if rival.has("plan"): sides[1].plan = rival.plan.duplicate()
	if contest is Manager: sides[0].plan = contest.plan
	sides[0].habit = ""; sides[1].habit = rival.get("habit", ""); sides[1].star = sides[1].men[clampi(int(rival.get("star", 3)), 1, N)]; for s in sides: s.got = -9.0
	var toy: Ball = main.ball; toy.dye(main.club.hue("ball"), 0.75 if main.club.wears("ball") == "GOLD" else 0.0); toy.glow = main.club.hue("trail")
	var g := front_goal; main.goal.visible = false; main.goal = g; turned = false; for i in 2: sides[i].dir = 1.0 if i == 0 else -1.0
	main.place.mood = main.weather(); main.place.go(main.ground(), Futsal.OUT if main.law() == "futsal" else 0.0); Ball.court(true, main.place.soft(), main.law() != "futsal"); main.sounds.air.at(main.ground(), main.place.fans != null, main.place.closed(), main.place._mood == "rain"); main.pitch.floor_.visible = false
	main.sounds.air.grand = Lift.last(contest)
	main.warm.visible = false; yard.visible = true; yard.process_mode = Node.PROCESS_MODE_INHERIT; main.pitch.lines.visible = false;
	for r: Runner in [_was[0], _was[1]]:
		if r: r.touch.reset(); r.ball = null; r.want = Vector2.ZERO; r.visible = false; r.process_mode = Node.PROCESS_MODE_DISABLED; r.position = Vector3(0, 0, -36)
	ball = main.balls[3]; ball.size(); for b: Ball in main.balls: b.visible = b == ball; if b != ball: b.put(Vector3(-50, 0, 30))
	stats = {"passes": [0, 0], "good": [0, 0], "shots": [0, 0], "won": [0, 0], "had": [0, 0], "saves": [0, 0], "through": [0, 0]}; did = {}; laws = Futsal.new(self) if main.law() == "futsal" else null; ball.box = Vector2(L, B) + Vector2.ONE * wide(); ball.boards = laws == null; ball.out = false; ball.tops = main.place.tops(); ball.gap = main.place.gap(); ball.ground = main.place.land_at; ball.hall = Vector2(29.6, 20.3) if main.ground() == "school" else Vector2(INF, INF); main.mate = null; main.ball = ball; main.bare = false; main.view = main.eye_for(contest); var him: Runner = _was[0]
	for i in 2:
		var s := sides[i]; s.goal = g if i == 0 else back_goal; s.own = back_goal if i == 0 else g
		for c in [s.kc, s.dc]: c.ball = ball; c.balls = [ball]; c.goal = s.own; c.man = s.men[1]; c.mate = sides[1 - i].men[1] if sides.size() > 1 else s.men[2]
		s.keeper.side = -s.dir; s.lost = 9.0; s.men[0].fence = s.own
	for k in range(1, N + 1): var r := sides[0].men[k]; r.mind.skill = him.mind.skill; r.touch.style = him.touch.style; r.touch.prefer = him.touch.prefer # what the owner chose holds for his whole side
	if main.place.folk: main.place.folk.dress(shirt(), rival.shirt)
	var from := str(rival.get("nation", "")); if main.place.fans: main.place.fans.dress(shirt(), rival.shirt, land(), from)
	if main.place.folk: main.place.folk.skin.set_shader_parameter("tan", Vector3(Nations.tan(land()), Nations.tan(from), 0.35))
	for q in men: if q.has_meta("sub"): q.remove_meta("sub")
	if main.place.blaze: main.place.blaze.rest(); main.place.blaze.dress(shirt(), rival.shirt)
	_dress(); main.club.against = rival.shirt; _line_up(); for r in sides[1].men: r.able.mood = rival.get("mood", 1.0)
	Sounds.ready_(); main.sounds.calls.meet(self); fit.start(); flair.start(); _clothes(); for k in range(1, N + 1): sides[0].men[k].touch.has = Trait.moves(sides[0].men[k].able, him.touch.has)
	main.club.learnt = []; tally = NONE.duplicate(); off = false; _part = 1.0; _comes = -1.0; _gave = []; clock = 0.0; half = 1; golden = false; _opens(); main.daily.start(); pressing = false; calling = false; kickoff(0)
	if contest is Career and not contest.starts(): # he comes on at half-time; the other man of his place has played until now
		var me: Dictionary = ledger.played(0)[contest.place]; var other := {"id": "me#%d" % contest.mate.face, "name": contest.mate.name, "face": contest.mate.face}; var he := {"id": me.id, "name": me.name, "face": me.face}; me.merge(other, true)
		tale.unseen(contest.before(), 4.0, HALF - 2.0, 1); half = 2; clock = HALF; ledger.add("off", 0, other.merged({"why": "CHANGED"})); ledger.add("on", 0, he.merged({"number": me.number, "seat": contest.place})); ends(true); kickoff(1); main.say("YOU COME ON FOR\nTHE SECOND HALF")
	late = half == 2

func _more(r: Runner) -> float: return 0.0 if by_itself else edge if team[r] == 1 else (contest.more() if contest is Manager else 0.85 * edge) if watched else edge if gloved() and r != main.man else 0.85 * edge if solo() and r != main.man else 0.7 * contest.more() if contest is Manager and r != main.man else 0.0 # in his career his mates are as good as the division he plays in

## On the street they play in what they came in, in the colours of their side; for the laws of futsal, a cup of nations or a stand full of people they put the kit on.
const GUARD := [Color(0.75, 0.68, 0.05), Color(0.06, 0.50, 0.14), Color(0.78, 0.26, 0.03), Color(0.10, 0.42, 0.66), Color(0.62, 0.08, 0.34), Color(0.10, 0.10, 0.115)] ## what keepers wear
## A keeper looks like nobody else on the court: his own colour stays if it is far enough from both sides and from the other keeper, or he takes the one that is farthest.
func _guards() -> void:
	var worn := [shirt(), rival.shirt]
	for i in 2:
		var best: Color = Ground.KITS["keeper%d" % (i + 1)].shirt; var most := _unlike(best, worn)
		if most < 0.5:
			for c: Color in GUARD: if _unlike(c, worn) > most: best = c; most = _unlike(c, worn)
		sides[i].men[0].paint({"shirt": best, "second": best, "socks": best, "shorts": Color(0.04, 0.04, 0.05)}); worn.append(best)
func _unlike(c: Color, worn: Array) -> float: return worn.map(func(o): return Club._off(c, o)).min()
func _clothes() -> void:
	_guards()
	var out: bool = main.ground() in Place.COURTS and laws == null and land() == "" and not main.kits
	for s in sides:
		for r in s.men: var i: int = r.get_meta("seat"); var o: int = [2, 0, 1][(i + int(s.dir < 0.0)) % 3] if out and i else -1; if i and r.outfit != o: r.clothe(o)

## The others' shirts, and how good they are.
func _dress() -> void:
	level = minf(rival.level, 1.0); edge = clampf(rival.level - 1.0, 0.0, 1.0); var paint: Color = rival.shirt; dot = Color.from_hsv(paint.h, paint.s * 0.9, clampf(0.35 + paint.v * 1.1, 0.35, 0.95))
	for i in 4: var fc: int = rival.faces[i] if rival.has("faces") else Menu.RIVALS[i]; if sides[1].men[i].face != fc: sides[1].men[i].recast(fc)
	Kit.keeper(sides[1].men[0], Kit.side(rival))
	for r in sides[1].men:
		r.mind.best = Mover.TOP * (lerpf(0.92, 1.12, level) + 0.18 * edge); r.mind.skill = lerpf(0.4, 0.8, level) + 0.2 * edge; r.mind.keen = clampf(0.2 * level + 1.3 * edge, 0.0, 1.0) # how sharply they turn grows with how good they are
		if r == sides[1].men[0]:
			for k in ["reach", "reflexes", "handling"]: r.able.can[k] = lerpf(0.55, 0.95, level) + 0.35 * edge
			continue
		for k in ["strength", "sliding", "dribbling", "balance"]: r.able.can[k] = 0.78 + 0.22 * edge
		for k in ["passing", "finishing", "control"]: r.able.can[k] = lerpf(0.75, 0.95, level) + 0.05 * edge
		if rival.has("star"): # one of them is better than the rest
			var up := r == sides[1].men[rival.star]; r.mind.best *= 1.04 if up else 0.985; r.mind.skill = minf(r.mind.skill + (0.12 if up else -0.04), 1.0); for k in ["finishing", "power", "dribbling", "control", "passing"]: r.able.can[k] = clampf(r.able.of(k) + (0.12 if up else -0.04), 0.3, 1.0)
		r.paint(Kit.paint(r, Kit.side(rival)))
	for r in sides[1].men: _like(r, r.mind.keen)
## The others are good at one thing and bad at another as well.
func _like(r: Runner, keen: float) -> void:
	var c := []; for i in (4 if r.get_meta("seat") == 0 else 5): c.append(80 + (r.face * 31 + i * 17) % 11 + (5 if i == [9, 4, 2, 1][r.get_meta("seat")] else 0))
	r.set_meta("figures", c); r.mind.keen = keen; Trait.wear(r, Trait.of(r.face, c))
func dress_(r: Runner, i: int) -> void:
	if i == 1: _like(r, clampf(0.2 * level + 1.3 * edge, 0.0, 1.0))
	_clothes()

func wide() -> float: return Futsal.OUT if laws and not laws.street else 0.0 ## from the lines to the fence

func stop() -> void:
	if not on: return
	if main.entrance.on: main.entrance.leave()
	main.lift._then = Callable(); main.lift.leave(); main.replay.stop(); main.replay.wipe(); if contest: one = was_one
	contest = null; rival = RIVAL; name_ = "BLUE"; if laws: laws.fresh()
	if laws: for i in 2: laws.back(i, true)
	laws = null
	on = false; _drop(); for s in sides: if s.keeper.me: s.keeper.stop()
	main.warm.visible = true; yard.visible = false; yard.process_mode = Node.PROCESS_MODE_DISABLED; main.pitch.lines.visible = true; main.sounds.air.at("", false, false); ball.held = false; ball.box = Ball.BOX; ball.boards = false; ball.out = false; ball.tops = Vector3(INF, INF, INF); ball.gap = false; ball.ground = Callable(); Keeper.LINE = 52.5; main.goal = _was[2]; main.goal.visible = true; Goal.court(false); Ball.court(false); ball.size(); main.place.go("field"); main.pitch.floor_.visible = true; main.man = _was[0]; main.mate = _was[1]; main.view = _was[3]; ball.goal = main.goal
	for r in men: r.position = Vector3(0, 0, -36)
	for r: Runner in [main.man, main.mate]: if r: r.visible = true; r.process_mode = Node.PROCESS_MODE_INHERIT; r.pace = 0.0; r.mind._go("idle", 0.2)
	for i in main.balls.size(): main.balls[i].visible = true; main.balls[i].put(main.homes[i])

func _drop() -> void:
	for r in men: if r.ball: r.touch.reset(); r.ball = null
	holder = null

var _had_it := 0 ## his touches when it came to him
func _own(r: Runner, wait: bool) -> void:
	_had_it = r.touch.count
	var k := of(r).keeper
	if r == of(r).men[0] and k.me: # with his feet, like any other man
		if k.holds or not k._plan.is_empty():
			if holder: holder.touch.reset(); holder.ball = null
			holder = null; return
		if wait and _ends_in(team[r]): # this is no pass any more: he saves it 
			if holder: holder.touch.reset(); holder.ball = null
			holder = null; return
		k.stop(); if r.state.begins_with("gk"): r.mind._go("idle", 0.2)
	elif wait and r != _kicker and _rolls_in(r):
		if holder: holder.touch.reset(); holder.ball = null
		holder = null; return
	if holder and holder != r: holder.touch.reset(); holder.ball = null
	holder = r; r.ball = ball; _held = 0.0; if wait: r.touch.expect()
	else: r.touch.reset()

## Is the ball rolling into the goal of this side?
func _ends_in(i: int) -> bool:
	var own := sides[i].own.position.x; if ball.held or ball.vel.x * own < 30.0 or ball.vel.length() < 1.5: return false
	for p in ball.flight(100): if absf(p.x) > L: return p.x * own > 0.0 and absf(p.z) < Goal.W + 0.1 and p.y < Goal.H
	return false
## Played back along the ground at his own goal: the keeper must not take it with his hands. He goes across into its way, and stops it with his foot. Where does it come past him, if he is in time for that?
func _feet(i: int) -> Vector3:
	var r := sides[i].men[0]; var k := sides[i].keeper
	if kicked != i or ball.held or ball.vel.length() > 10.5 or ball.spot.y > 0.4 or k.me != r or k.holds or not k._plan.is_empty() or r.state not in READY + ["gk_ready", "gk_side"] or not _ends_in(i): return Vector3.INF
	var road := ball.flight(96); var own := signf(sides[i].own.position.x); var x := minf(r.position.x * own, L - 0.3)
	for n in 96:
		if road[n].x * own < x - 0.15: continue
		return road[n] if road[n].y < 0.4 and maxf(absf(road[n].z - r.position.z) - 0.5, 0.0) / 2.0 + 0.15 * float(r.state not in ["gk_ready", "gk_side"]) <= n * Mover.TICK else Vector3.INF
	return Vector3.INF
func _rolls_in(r: Runner) -> bool: # meant for him, but it will be in the goal before he has it: then it is the goalkeeper's
	return absf(ball.spot.x) > L - 7.0 and flat(ball.spot - r.position).length() > 1.0 and (_ends_in(0) or _ends_in(1))
func _past_him(i: int, p: Vector3) -> bool: var g := sides[i].own.position; var u := p - ball.spot; return absf(u.x) < 0.1 or u.x * g.x > 0.0 and absf(ball.spot.z + u.z * (g.x - ball.spot.x) / u.x) < Goal.W + 0.7 ## would a pass to this spot, missed, go in?

## Hands or feet? At this place, for the goalkeeper of this side.
func hands_ok(i: int, p: Vector3) -> bool: return kicked != i and Vector2(absf(p.x - sides[i].own.position.x), maxf(absf(p.z) - Goal.W, 0.0)).length() < AREA

## He has played it with his feet, or lost it: back to keeping his goal.
func _back_in_goal() -> void:
	if holder and holder == of(holder).men[0] and _n % 4 == 0 and holder.state != "kick" and flat(ball.spot - holder.position).length() > 0.5 and _ends_in(team[holder]): _drop(); _since = maxf(_since, 1.0) # it is running past him into his own net
	elif holder and holder != of(holder).men[0] and holder.touch.coming and not holder.touch.high and _n % 4 == 0 and holder.state in READY and _rolls_in(holder): _drop()
	for s in sides:
		var g := s.men[0]
		if s.keeper.me == null and holder != g and g.state in READY and (_kicker != g or _since > 0.25): s.keeper.start(g, true); s.keeper.roams = true; s.keeper.hunts = false; s.keeper._goals = s.own.hit; if main.man == g and not one: _lead(_nearest(ball.spot, 0))

func kickoff(who: int) -> void:
	kicked = -1; laws = null if laws and laws.street else laws; if laws: laws.fresh()
	_drop(); if fit.wait: fit.change()
	ball.held = false; ball.put(Vector3.ZERO); phase = "play"; opening = true; _from = ball.spot; _t = 0.0; last = who; _kicker = null; _offs = {}; _last_t = null; _since = 9.0; _meant = []; _near = {}; _hold_on(); _seats = {}; clearing = 0.0; cut_ = 9.0
	for i in 2:
		var s := sides[i]
		for k in s.men.size():
			var r := s.men[k]; var p: Vector2 = HOME[k]
			if i == who and k == s.men.size() - 1: p = Vector2(-0.6, 0)
			r.touch.reset(); r.touch.early = []; r.ball = null; r.pace = 0.0; r.mind.back = false; r.drops = false; r.want = Vector2.ZERO; r.sprint = false; r.watch = ball; _seats[r] = Vector3(p.x * s.dir, 0, p.y * s.dir); r.position = _seats[r] - (Vector3.ZERO if k == 0 or i == who and k == s.men.size() - 1 else Vector3(s.dir * randf_range(0.9, 2.0), 0, randf_range(-0.7, 0.7))); r.facing = PI / 2 * s.dir; r.mind._go("idle", 0.2)
		if s.keeper.me: s.keeper.stop()
		s.keeper._goals = s.own.hit; s.hits = s.own.hit; s.kc.man = s.men[-1]; s.keeper.start(s.men[0]); s.keeper.roams = true; s.keeper.area = AREA; s.keeper.hunts = false; s.duel.told = ""; s.press = null; s.dc.man = null
	if contest is Manager: _comes = -1.0; swap() # who has been sent on comes on now
	_own(sides[who].men[-1], false); var mine_: Runner = all_(0)[contest.place] if solo() else sides[0].men[0] if gloved() else sides[0].men[-1]; main.man = mine_ if mine_ in sides[0].men else sides[0].men[-1]; main._look = main.man.position + Vector3.UP; main._hold = ""

## Everybody of a side by his place in it, also he who has been sent off.
func all_(i: int) -> Array:
	var q := sides[i].men.duplicate(); if laws and laws.sent[i]: q.insert(laws.sent[i][1], laws.sent[i][0])
	return q
## A substitute waits for a goalkeeper with the ball in his hands, then the picture changes.
## Is this a moment for a change? When a goalkeeper has the ball in his hands or play stands still; and if that does not come, after a few seconds, when the ball is at somebody's feet in the middle of the court.
func may_change(out: Array, waited: float) -> bool:
	if sides.any(func(s): return s.keeper.me and s.keeper.holds) or waits: return true
	return waited > (9.0 if ours() and led() else 5.0) and has(holder) and holder not in out and absf(ball.spot.x) < (13.0 if waited < 10.0 else 18.0) and holder.state != "kick"
## Whose place somebody else is to take. A stand-in stays as long as the man he stands in for cannot play.
func leaving() -> Array: return all_(0).filter(func(r): var k: int = contest.plays[r.get_meta("seat")]; return r.face != k and not fit.hurts.has(k) and not fit.off_(k))
## The manager's changes, wherever they happen: only who is changed is touched, and the book knows who went and who came.
func swap() -> void:
	var out := leaving(); for r in out: var why := "INJURED" if fit.hurts.has(r.face) else "CHANGED"; fit.leaves(r); goes_off(r, why); if r.has_meta("sub"): r.remove_meta("sub")
	for r in out: contest.stands_in(r, r.get_meta("seat")); r.touch.reset(); r.able.hurt = 0.0; r.able.breath = 1.0; r.mind.legs = r.able.legs(); dress_(r, 0); r.touch.has = Trait.moves(r.able, main.owner_().touch.has); comes_on(r)
	contest.waits = false; _asked = 0.0
var _asked := 0.0 ## so long the bench has been waiting
func _change(dt: float) -> void:
	if contest.waits: _asked += dt
	if _comes > 0.0:
		_comes -= dt; if _comes > 0.0: return
		if holder in leaving(): _comes = 0.05; return # not with the ball at his feet
		swap()
	elif contest.waits and may_change(leaving(), _asked): _comes = Tv.LONG * Tv.HID + 0.06; main.tv.wipe(Club.bright(shirt()), {"nation": land(), "kit": kit()})
func _hold_on() -> void: waits = true; _wait = 0.0; _early = []
## Is everybody where he has to be?
func _in_place() -> bool:
	for r in men:
		if r == holder or r == of(r).men[0]: continue
		if _seats.has(r) and r.state in READY and flat(r.position - _seats[r]).length() > 1.3: return false
		if holder and team[r] != team[holder] and flat(r.position - ball.spot).length() < (3.0 if _seats else 3.9): return false
	return holder == null or has(holder) and holder.pace < 0.6 and flat(holder.position - ball.spot).length() < 1.2
## Before the whistle: each goes to his place, he who takes it to the ball.
func _gather() -> void:
	for r in men:
		if r == of(r).men[0] or r.state not in READY: continue
		if r == holder:
			var g := flat(of(r).goal.position - ball.spot).normalized(); var d := flat(ball.spot) - g * 0.6 - flat(r.position); r.sprint = false; r.want = d.normalized() * 0.4 if d.length() > 0.5 else Vector2.ZERO
		elif _seats: # the one under the thumb as well: nobody can keep the game from starting
			var d := flat(_seats[r] - r.position); var o := flat(ball.spot - r.position); r.sprint = false; r.want = d.normalized() * minf(0.22 + 0.2 * d.length(), 0.8) if d.length() > (0.5 if r.pace < 1.0 else 0.8) else o.normalized() * 0.2 if absf(wrapf(atan2(o.x, o.y) - r.facing, -PI, PI)) > 0.8 else Vector2.ZERO
		elif team[r] != last and flat(r.position - ball.spot).length() < 4.2: r.want = (flat(r.position - ball.spot) + Vector2(-of(r).dir, 0.0)).normalized() * 0.7; r.sprint = false # out of his way, the one under the thumb too

# --- a moment of play
func tick(dt: float) -> void:
	var n: int = main.beats; for r in men: r._left = main.part_was * Mover.TICK
	for q in n:
		_beat(Mover.TICK, dt - (n - 1) * Mover.TICK if q == 0 else Mover.TICK, q == n - 1)
		if main.replay.on: break # the goal is shown again from this very moment: on a slow phone a second step in the same picture already took the ball to the middle
	if n == 0 and not main.entrance.on and not main.lift.on: for r in men: r.step(dt)
	if holder == null and not ball.held: ball.show_at(main.part if main.part > 0.001 else 1.0)
	Runner.heat = clampf(clock / 150.0, 0.0, 1.0)
	for r in men: r.seen_from(main.cam); r.shine(main.place.sunlit(r.position)); r.sway(dt)

## The match is booked; who has won a cup with it lifts it, and who has lost a final sees the others do it.
func _all_over() -> void:
	var c = contest
	var then := func(): main.show_.after(c.open)
	var cup: String = Lift.prize(c); var end: bool = Lift.last(c); var title: String = c.title(); main.league.fresh_cup = []; main.league.lifts = []; c.finish(sides[0].score, sides[1].score); var won: Array = main.league.lifts
	if led() and won: var q: Array = won[0]; if main.league.fresh_cup == q: main.league.fresh_cup = []
	if led() and won: main.lift.call_(0, str(won[0][0]).replace("owner", "league"), won[0][1], name_, then)
	elif led() and end and sides[1].score > sides[0].score: main.lift.call_(1, cup, title, str(rival.name), then)
	else: then.call()
## One sixtieth of a second. The men are told how much of the picture's time is theirs, so that they glide between two steps.
func _beat(dt: float, theirs: float, shown: bool) -> void:
	if main.lift.on: main.lift.beat(shown); return
	if main.sounds.air.grand and main.place.fans: main.place.fans.joy = maxf(main.place.fans.joy, 0.28 + 0.3 * main.sounds.air.heat); main.place.fans.woe = maxf(main.place.fans.woe, 0.22)
	_sees(); _hears(); _n += 1; _t += dt; _since += dt; _picked += dt; _quiet = maxf(_quiet - dt, 0.0); _held = _held + dt if has(holder) else 0.0
	ball.goal = front_goal if ball.spot.x > 0.0 else back_goal
	for s in sides: s.kc._free += dt; s.duel._rest = maxf(s.duel._rest - dt, 0.0)
	if phase == "intro" and main.entrance.on:
		if _t < Entrance.CINEMA: main.entrance.beat(shown); return
		var t := _t; main.entrance.leave(); kickoff(0); phase = "intro"; _t = t
		if main.sounds.air.grand and main.place.blaze: main.place.blaze.jets(3.6, true, 11.0); main.place.blaze.show_(5.0, -1, 0.4); main.sounds.roar(0.0)
	if phase == "intro": opening = true; if _t > INTRO: phase = "play"; _t = 0.0
	if phase == "goal" and not again and led() and not main.menu.visible and _t > SHOW - Tv.LONG * Tv.HID and not main.tv.busy(): main.tv.wipe(Club.bright(shirt() if _won == 0 else rival.shirt), {"nation": land(), "kit": kit()} if _won == 0 else rival)
	if phase == "goal" and _t > SHOW and not again and led() and not main.menu.visible:
		again = true; if main.replay.begin(): _t = SHOW + 1.1; return
	if phase == "goal" and _t > SHOW + 1.0 and golden: _end()
	elif phase == "goal" and _t > (SHOW + 1.0 if led() else 5.0): kickoff(1 - _won)
	elif phase == "golden" and _t > 2.6: kickoff(0)
	elif phase == "over" and _t > (4.0 if main.club.learnt.is_empty() and not solo() else 6.0) and contest: phase = "done"; _all_over()
	elif phase == "over" and led() and not contest: # a friendly: he chooses what comes next
		if _t > 4.0: phase = "done"; main.show_.after(func(): main._let_go(); main.menu.open("ended"))
	elif phase == "over" and _t > 6.0:
		clock = 0.0; half = 1; golden = false; _opens(); if laws: laws.fouls = [0, 0]
		stats = {"passes": [0, 0], "good": [0, 0], "shots": [0, 0], "won": [0, 0], "had": [0, 0], "saves": [0, 0], "through": [0, 0]}; did = {}; main.club.learnt = []; main.daily.start(); kickoff(0)
	elif phase == "half" and _t > 5.0:
		half = 2; if laws: laws.fouls = [0, 0]
		ends(true); kickoff(1); if led(): main.say("CHANGE ENDS")
	if phase == "play" and not opening:
		if _n % 30 == 0 and led(): # half a second of running flat out, or with the ball at his feet
			for r in sides[0].men.slice(1): var fast_: float = r.mind.velocity().length(); _did(r, 0, 0.012 if fast_ > 5.2 else 0.0); _did(r, 3, 0.02 if r == holder and fast_ > 1.5 else 0.0)
		fit.tick(dt); flair.tick(dt); if contest is Manager or not by_itself: _mind()
		if contest is Manager: _change(dt)
		if off: _without_him(); return
		clock += dt; if laws: laws.short(dt)
		stats.had[last] += 1; if _n % 30 == 0 and led() and not watched: main.daily.count(stats.good[0], stats.won[0])
		for i in 2:
			var k: Keeper = sides[i].keeper; var more := maxi(k.saves - _stops[i], 0); stats.saves[i] += more; _stops[i] = k.saves; for n in more: tale.saved(i)
			if more and team.has(sides[i].men[0]): _off(sides[i].men[0])
			if more and i == 0 and gloved(): tally.saves += more
			if more: for q in [[0, 0.3], [1, 0.5], [2, 0.6 if k.holds else 0.15]]: _did(sides[i].men[0], q[0], q[1] * more)
	if phase == "play" and clock > HALF * half + ((INF if contest is Cup or contest is WorldCup else GOLD) if golden else 0.0) and (holder == null or absf(ball.spot.x) < 10.0) and not (laws and laws.shot()): # not in the middle of an attack
		if half == 1: phase = "half"; _t = 0.0; main.say("HALF TIME"); main.sounds.whistle(2); main.sounds.air.half()
		elif not golden and (contest == null or contest is Cup or contest is WorldCup and not contest.grouped()) and sides[0].score == sides[1].score: golden = true; phase = "golden"; _t = 0.0; main.say("GOLDEN GOAL\nTHE NEXT ONE WINS"); main.sounds.whistle(2)
		else: _end()
	cut_ += dt; ball.shift = ball.shift.move_toward(Vector3.ZERO, dt * 5.0)
	if waits:
		_wait += dt
		if not opening: waits = false
		elif phase == "play" and (_wait > 1.5 and _in_place() or _wait > 7.0):
			waits = false; _t = 0.0; _held = 0.0; main.sounds.whistle(1); var q := _early; _early = []; if q and holder == main.man and led(): kick(q[0], q[1], q[2], q[3])
	if laws and laws.kind != "": pass
	elif opening and (flat(ball.spot - _from).length() > 0.7 or _t > 9.0 and not (led() and not watched and holder == main.man)): opening = false
	_think(dt)
	for r in men: r.touch.foe = _at_him(r) if r == holder and phase == "play" else Vector2.ZERO
	_leans(dt); _round_them()
	for r in men: r.step(theirs, shown); var gk: bool = r == of(r).men[0]; var o := wide(); var xx := L + maxf(1.7 if gk else -0.25, o - 0.3); r.position.x = clampf(r.position.x, -xx, xx); r.position.z = clampf(r.position.z, -B - o + 0.3, B + o - 0.3); _within(r)
	_apart(); _ball(dt)
	if _n % 6 == 0: (mark.material_override as StandardMaterial3D).albedo_color = Color(0.25, 0.95, 0.35) if one and ours() and holder and holder != main.man and _open(ball.spot, main.man.position, sides[1]) > 0.6 else Color(1.0, 0.85, 0.15) # green: he is free, now is the time to call
	mark.visible = led() and not main.lift.on and not watched and not (main.view == 7 and gloved()) and phase not in ["goal", "intro"] and not (laws and cut_ < CUT); mark.position = who().position + Vector3(0, 2.2, 0); mark.rotation = Vector3(0, main.cam.rotation.y, PI); board.text = "%s %d - %d %s   %s %d:%02d" % [name_, sides[0].score, sides[1].score, rival.name, "GOLD" if golden else ["1ST", "2ND"][half - 1], int(clock) / 60, int(clock) % 60]
	if _n % 20 == 0: main.place.tell(Names.said(name_), Names.said(rival.name), sides[0].score, sides[1].score, int(clock))
	if phase in ["half", "over", "done"]: board.text += "\nSHOTS %d - %d    PASSES %d - %d    WON BACK %d - %d" % [stats.shots[0], stats.shots[1], stats.good[0], stats.good[1], stats.won[0], stats.won[1]]
## What the street challenges want to know of a goal.
func _told(i: int) -> void:
	if not led() or watched: return
	if i == 1:
		if sides[1].score > sides[0].score: main.daily.against()
	else: var g := tale.last(); main.daily.goal(null if g.own else hero, fast, g.far, g.how, clock, not g.by.is_empty(), sides[0].score + sides[1].score == 1)
## What each of the owner's men does in the match: that is what he gets better at (see Club.learn).
var did := {}
const NONE := {"goals": 0, "assists": 0, "passes": 0, "won": 0, "lost": 0, "shots": 0, "saves": 0, "fouls": 0}
var ledger := Ledger.new(self)
var tale := Tale.new(self)
func _opens() -> void: ## a new match, a new page of the book
	main.league.matches += 1; ledger.open(main.league.matches); tale.wipe(); _offs = {}; _last_t = null; for r in men: comes_on(r)
## Who he is, whatever shirt and body he has: whose man, and which of them.
func id_of(r: Runner) -> String: return "%s#%s" % [fit.key(team[r]) if contest else ["home", "away"][team[r]], r.get_meta("sub") if r.has_meta("sub") else str(r.face)]
func comes_on(r: Runner) -> void: ledger.add("on", team[r], tale._who(r).merged({"seat": r.get_meta("seat")}))
## Somebody else takes this body over. What the one before him did stays his: nothing of it is waiting to be given to the next.
func goes_off(r: Runner, why: String) -> void:
	ledger.add("off", team[r], tale._who(r).merged({"why": why})); _offs.erase(team[r]); if _last_t == r: _last_t = null
	if r in _gave: _gave = []
	if _kicker == r: _kicker = null
	if r in _meant: _meant = []
## Whose goal it is. The last who played it counts, and who passed to him. Off a defender it stays the goal of him who shot; off a mate it is the mate's; a ball the defenders play into their own net is a goal of theirs, unless one of the others was the last to touch it.
var _offs := {} ## side -> the last of it off whom it came since somebody kicked it
var _last_t: Runner ## who touched it last at all
func _off(r: Runner) -> void: _offs[team[r]] = r; _last_t = r
func author(i: int) -> Runner:
	if _offs.has(i): return _offs[i]
	if _kicker: return _kicker if team[_kicker] == i else _offs.get(1 - i, _kicker)
	return _last_t if _last_t else sides[1 - i].men[0]
func _set_up(m: Runner, i: int) -> Runner: ## and who gave it to him
	if team[m] != i: return null
	if _kicker and _kicker != m and team[_kicker] == i: return _kicker
	return _gave[0] if _gave and _gave[1] == m and _gave[0] != m and team[_gave[0]] == i and clock - _gave[2] < 8.0 else null
var tally := NONE.duplicate() ## and what the man under the thumb does: for his career
var late := false ## he came on at half time
var was_one := false
var _gave := [] ## the last pass that arrived: from whom, to whom, when
var _took := -9.0
func _my_goals() -> void: ## his goals and what he has set up, for his career: read from the book
	if led() and not watched and solo() and not off: for k in [["goals", "goal"], ["assists", "assist"]]: tally[k[0]] = ledger.count(k[1], "me#%d" % contest.face)
func _tally(r: Runner, k: String) -> void:
	if r != main.man or not led() or watched: return
	if k == "won": if clock - _took < 1.5: return
	if k == "won": _took = clock
	tally[k] += 1
## Whose shirts, whose names.
func land() -> String: return contest.me if contest is WorldCup else main.land if contest == null else "" ## the country they play for
func strange() -> bool: return contest is Season or land() != "" ## not his club's men
func kit() -> Dictionary: return contest.kit() if contest is Season else Kit.nation(land(), Nations.ALL[land()][3], Nations.ALL[land()][4]) if land() else main.club.look()
func shirt() -> Color: return contest.shirt() if contest is Season else Nations.ALL[land()][3] if land() else main.club.shirt()
func solo() -> bool: return contest is Career or contest is Duty ## he is one man in it, for his club or for his country
func _line_up() -> void:
	var k := land(); if contest is Season or contest is WorldCup: contest.field(sides[0].men)
	elif k: var fs := Nations.faces(k); for i in 4: main.club.wear(sides[0].men[i], i, fs[i], Nations.can(k, i), kit())
	else: main.club.field(sides[0].men)
func named(r: Runner) -> String:
	if r.has_meta("sub"): return r.get_meta("sub")
	if team[r] == 1: return str(rival.names[r.get_meta("seat")]) if rival.has("names") else str(rival.name)
	if land(): return (contest.names() if contest is WorldCup else Nations.names(land()))[r.get_meta("seat")]
	return contest.called(r.face) if contest is Season else Club.called(r.face)
## What the full-time card says of who has got better.
func better() -> Array:
	if watched: return []
	if solo(): return ["YOUR MARK  %.1f" % contest.mark] + contest.learnt.slice(0, 3).map(func(q): return "%s %+d" % [Club.TELLS[0 if contest.place == 0 else 1][q[0]], q[1]])
	return [] if contest is Manager else main.club.learnt.slice(0, 3).map(func(q): return "%s  %s +%d" % [Club.called(q[0]), Club.thing(q[0], q[1]), q[2]])
func _did(r: Runner, i: int, much: float) -> void:
	if not led() or r == null or team[r] != 0 or much <= 0.0 or i > 3 and r == sides[0].men[0]: return
	if not did.has(r.face): did[r.face] = [0.0, 0.0, 0.0, 0.0, 0.0]
	did[r.face][i] += much
## He walks away from a match that counts: three goals down at least.
func give_up() -> void:
	var c = contest; if c == null or phase in ["over", "done"]: return
	fit.over(); phase = "done"; var a: int = sides[0].score; ledger.add("award", 1, {"a": a, "b": maxi(sides[1].score, a + 3)}); ledger.add("end", 1, {"a": a, "b": sides[1].score}); if c.has_method("walked"): c.walked(tally, _shares(), _scored()) # he was there, and what he did until then stays his
	c.finish(a, sides[1].score)
	if "said" in c: c.said = "You walked away: the match is given to %s, %d - %d." % [str(rival.name).capitalize(), a, sides[1].score]
## Sent off in his career: he sees no more of it, the others play on without him.
func _without_him() -> void:
	off = false; var left := clampf(1.0 - clock / (HALF * 2.0), 0.0, 1.0)
	var n := [0, 0]; for i in 2: for g in main.league._lot(-0.35 if i == 0 else 0.35): n[i] += int(randf() < left)
	if (contest is WorldCup and not contest.grouped() or contest is Cup) and sides[0].score + n[0] == sides[1].score + n[1]: n[int(randf() < 0.6)] += 1 # somebody goes through
	if ledger.of("off").all(func(q): return q.side != 0 or q.face != contest.face): ledger.add("off", 0, {"id": "me#%d" % contest.face, "name": contest.man.name_ if contest is Duty else contest.name_, "face": contest.face, "number": main.man.number, "why": why_off})
	if contest is Career and why_off == "INJURED": ledger.add("on", 0, {"id": "me#%d" % contest.mate.face, "name": contest.mate.name, "face": contest.mate.face, "number": main.man.number, "seat": contest.place})
	tale.unseen(n, clock, maxf(HALF * 2.0, clock + 1.0), 2)
	_part = clampf(1.0 - left, 0.1, 1.0); main.say(why_off + "\nIT ENDS %d - %d" % [sides[0].score, sides[1].score]); _end()
## Who played, and for how much of it: face -> 0..1.
func _shares() -> Dictionary:
	var o := {}; var all := maxf(clock, 1.0); var on_ := {}
	for e in ledger.events:
		if e.side != 0 or e.kind not in ["on", "off"] or e.id.contains("#") and not e.id.get_slice("#", 1).is_valid_int(): continue
		if e.kind == "on": on_[e.face] = e.clock
		elif on_.has(e.face): o[e.face] = o.get(e.face, 0.0) + (e.clock - on_[e.face]) / all; on_.erase(e.face)
	for k in on_: o[k] = o.get(k, 0.0) + (all - on_[k]) / all
	return o
func _scored() -> Dictionary: ## face -> goals, of our own men
	var o := {}; for g in tale.goals: if g.side == 0 and not g.own: o[g.face] = o.get(g.face, 0) + 1
	return o
var off := false
var _part := 1.0
var _comes := -1.0 ## the picture is changing: then the substitute stands there
func _end() -> void:
	fit.over(); ledger.add("end", 0, {"a": sides[0].score, "b": sides[1].score})
	if contest is Manager: contest.played(did, sides[0].score, sides[1].score, _shares(), _scored())
	elif solo(): (contest.rated if contest is Duty else contest.played).call(tally, did.get(main.man.face, []), sides[0].score, sides[1].score, (0.5 if late else 1.0) * _part, level + edge); _part = 1.0
	elif led() and not strange(): main.club.learn(did, level + edge)
	did = {}
	phase = "over"; _t = 0.0; var a := sides[0].score; var b := sides[1].score; if led() and not watched: main.daily.count(stats.good[0], stats.won[0]); main.daily.over(a, b, level + edge, main.ground(), one, str(rival.name))
	main.say("FULL TIME\n" + (name_ + " WIN" if a > b else str(rival.name) + " WIN" if b > a else "A DRAW")); main.sounds.whistle(3); main.sounds.air.over(a, b); main.sounds.calls.hush(); if main.place.blaze and a != b: main.place.blaze.win(0 if a > b else 1)
func who() -> Runner: return hero if phase == "goal" and hero and _t > 0.5 else hands() if hands() else _seen() if watched else main.man # whom the thumb leads

func _seen() -> Runner: return holder if holder else sides[last].men[0] if ball.held and sides[last].keeper.holds else _nearest(ball.spot, last) ## and whom the camera follows if it leads nobody
## From the man with the ball to the nearest opponent, goalkeepers left out: whom he keeps his body against, and before whom a trick counts.
func _at_him(r: Runner) -> Vector2:
	var o := Vector2.ZERO; var least := 4.0
	for q in foes(r).men:
		var d := flat(q.position - r.position); if q != foes(r).men[0] and d.length() < least: least = d.length(); o = d
	return o
## Standing with his back to a man costs strength: after 4 to 8 seconds he is leant off it, and has to play it or move.
var _leant := 0.0
var _spent := false ## until he has had four seconds without a man at him, or has run with it
var _leans_on: Runner = null
func _leans(dt: float) -> void:
	var h := holder if has(holder) else null; if h and h != _leans_on: _leans_on = h; _leant = 0.0; _spent = false
	if h == null: return
	var on: bool = h.touch.foe.length() > 0.1 and h.touch.foe.length() < 3.0 and h.want.length() <= 0.12; var most: float = 4.0 + 4.0 * (h.able.of("strength") if h.able else 0.5)
	_leant = minf(_leant + dt, most) if on else maxf(_leant - dt * 0.5, 0.0)
	if _leant >= most: _spent = true
	elif _leant < most - 2.0: _spent = false
	if _spent: h.touch.foe = Vector2.ZERO
## Two men cannot be in one place. From hips to hips and from chest to chest (who runs leans forward) there has to be room for both; what one brings into the other costs him pace, the lighter and weaker one more of it, and turns him past. Whoever is hit hard loses his balance for a moment.
const HIPS := 0.64 ## metres
const CHEST := 0.47
var _hit := {} ## man -> until when nobody knocks him again
func _firm(r: Runner) -> float: return r.mind.mass / 76.0 * (0.7 + 0.6 * (r.able.of("strength") if r.able else 0.5)) * (1.5 if r == of(r).men[0] and r.state not in READY else 1.0)
func _apart() -> void:
	for i in men.size():
		for k in range(i + 1, men.size()):
			var a := men[i]; var b := men[k]; var d := b.position - a.position; d.y = 0.0; var l := d.length()
			if l > 1.5 or l < 0.01 or a.state == "slide" or b.state == "slide" or phase == "goal" and _friend and (a == hero and b == _friend or a == _friend and b == hero): continue
			var n := d / l; var need := HIPS - l; var c := b.chest() - a.chest(); c.y = 0.0; var cl := c.length()
			if cl < CHEST and cl > 0.02 and c.dot(d) > 0.0: if CHEST - cl > need: need = CHEST - cl; n = c / cl
			if need <= 0.0: continue
			var fa := _firm(a); var fb := _firm(b); var part := fa / (fa + fb); var hard := (a.mind.velocity() - b.mind.velocity()).dot(n); need = minf(need, maxf(0.07, hard * Mover.TICK * 1.05)) # as quick as they run at each other: nobody gets through
			b.position += n * need * part; a.position -= n * need * (1.0 - part)
			if hard < 0.4 or phase != "play": continue
			_bump(a, n, 1.0 - part); _bump(b, -n, part)
			if hard > 2.4 and team[a] != team[b]: # shoulder against shoulder
				var w := a if part < 0.5 else b; if w != holder and w.state == "move" and _n > int(_hit.get(w, 0)): _hit[w] = _n + 90; w.stumble(clampf((hard - 1.6) * 0.3, 0.2, 0.9))
## What he runs into that way, n, takes it out of his legs, and he goes past it on the side he is already on.
func _bump(r: Runner, n: Vector3, share: float) -> void:
	if r.state != "move" or r.mind.pace < 0.6: return
	var v := r.mind.velocity(); var into := v.dot(n); if into <= 0.0: return
	var much := into / r.mind.pace; var soft := 0.35 if r == holder else 1.0; r.mind.pace -= minf(into * 0.22 * 2.0 * share * soft, r.mind.pace * 0.3)
	if much > 0.3 and r != holder: r.mind.facing += (1.0 if n.x * v.z - n.z * v.x < 0.0 else -1.0) * 0.035 * much
## He sees them coming: who would run into somebody goes round him, unless that is the man he is after.
func _round_them() -> void:
	for r in men:
		if r == holder or _mine(r) or r == of(r).men[0] or r.state != "move" or r.pace < 1.5 or r.want.length() < 0.2: continue
		var v := flat(r.mind.velocity()); var x := flat(r.position); var turn := 0.0; var soon := 0.75
		for q in men:
			if q == r or q == holder and r == of(r).press: continue
			var d := flat(q.position) - x; if d.length_squared() > 30.0: continue
			var u := flat(q.mind.velocity()) - v; var uu := u.length_squared(); if uu < 0.5: continue
			var t := -d.dot(u) / uu; if t < 0.02 or t > soon: continue
			var miss := d + u * t; if miss.length() > 0.85: continue
			soon = t; var side := v.cross(d if miss.length() < 0.1 else miss); turn = (-1.0 if side > 0.0 else 1.0) * lerpf(0.75, 0.3, t / 0.75)
		if turn != 0.0: r.want = r.want.rotated(turn)

var _told_shot := false ## the last touch has been counted as a shot
func _ball(dt: float) -> void:
	if phase == "play" and not ball.held and absf(ball.spot.x) > L + Ball.R and absf(ball.spot.z) < Goal.W and ball.spot.y < Goal.H: # rolled over the line at somebody's foot: that is a goal too
		var g: Goal = ball.goal; var id := ball.get_instance_id(); if not g._in.has(id): g._in[id] = true; g.hit += 1
	for i in 2: # a goal
		if sides[i].goal.hit != sides[1 - i].hits:
			sides[1 - i].hits = sides[i].goal.hit
			if phase == "play" and laws and laws.bare and _kicker == laws.first: laws.call_("clear" if team[_kicker] == i else "corner", 1 - i if team[_kicker] == i else i, Vector3((L - 0.5) * signf(ball.spot.x), 0, 3.0)); return # straight from a kick-in it does not count
			var him := author(i); var his: bool = team[him] == i
			if not his: tale._mine = {}
			if phase == "play" and his:
				if not _told_shot or not tale._mine or tale._mine.side != i or clock - tale._mine.clock >= 5.0: tale._mine = {}; stats.shots[i] += 1; _tally(him, "shots") # rolled in or walked in: a goal is a shot too
				_told_shot = true; _did(him, 1, 0.8)
			if phase == "play": phase = "goal"; again = false; _t = 0.0; last = i; _won = i; hero = him if his else _nearest(ball.spot, i); tale.goal(i, him, _set_up(him, i), _shot if _kicker and team[_kicker] == i else ball.spot); _my_goals(); main.say(Tale.title(tale.last())); main.sounds.goal(ball.spot, i == 0 and led()); _cheer(i, 1.0); main.sounds.air.goal(i); var by_him: bool = his; main.sounds.air.announce(i, named(hero) if by_him else ""); main.sounds.calls.goal(self, i, hero if by_him else null); main.place.led.goal(i, Names.said(named(hero)) if by_him else "", hero.face if by_him else -1, sides[0].score, sides[1].score); _told(i); main.sounds.whistle(1);
	if laws == null and ball.out and phase == "play": laws = Futsal.new(self); laws.over(); overs += 1
	if laws:
		laws.after(); laws.watch()
		if laws.street and laws.kind == "" and laws.first == null and phase == "play": laws = null # and the street is the street again
	for s in sides:
		if s.keeper.me and s.keeper.holds:
			if holder: holder.touch.reset(); holder.ball = null; holder = null
			ball.show_at(1.0); last = team[s.men[0]]; kicked = last; _meant = [last, s.men[0]]; _kicker = null; _offs = {}; _last_t = s.men[0]; _since = 1.0; opening = false; return
	if holder and holder.ball != ball: # a tackle took it
		_tally(holder, "lost"); if team[holder] == 1 and sides[0].dc.man: _tally(sides[0].dc.man, "won"); _did(sides[0].dc.man, 4, 0.3)
		holder = null
	if holder == null: for r in men: if r.ball == ball: holder = r # a goalkeeper has thrown it to him
	var h := holder
	if h:
		if h.touch.mine() or h.touch.trap > -99: last = team[h]
		if h.touch.away >= 0.0 and h.touch.away < 0.03 and not (_kicker == h and _since < 0.2):
			_told_shot = false; fast = ball.vel.length(); _shot = ball.spot; _offs = {}; _last_t = h; how = h.touch.graded if h.touch.graded in ["HEADER", "VOLLEY", "BICYCLE KICK", "POWER SHOT"] or h.touch.graded in Flair.NAMES else ""; h.touch.graded = "" if how else h.touch.graded; _kicker = h; _since = 0.0; last = team[h]; kicked = last; _meant = []; if how in Flair.NAMES: flair.used(last, how)
			if h.touch.passed: stats.passes[last] += 1; _meant = [last, h]
			elif ball.vel.length() > 11.0 and ball.vel.x * of(h).dir > 5.0: _told_shot = true; stats.shots[last] += 1; tale.shot(h); _cheer(last, 0.45); _did(h, 1, 0.2); _tally(h, "shots")
		if h.touch.passed and h.touch.away > 0.08:
			var to: Runner = h.touch.passed; h.touch.reset(); h.ball = null; holder = null; if phase == "play": _own(to, true)
		elif h.touch.away > 0.22: h.touch.reset(); h.ball = null; holder = null
	if holder == null and h == null: ball.tick() # the man who has just let it go has moved it already in this tick
	for s in sides:
		if s.keeper.me: var v := ball.vel; s.keeper.solid(ball); if ball.vel.distance_to(v) > 0.3: _off(s.men[0])
	if ball.vel.length() > 5.0: for r in men: if r != holder and (r != _kicker or _since > 0.3) and (r != of(r).men[0] or team[r] != kicked and not of(r).keeper.holds) and Flesh.stop(r, ball, true):
		last = team[r]; _off(r); if laws: laws.touched(r)
	_brushed(dt)
	if last != kicked or has(holder) and holder != _kicker and holder != of(holder).men[0]: kicked = -1
	if phase == "play": _ready_for_it(); _legs()
	main.sounds.watch([ball]); main.sounds.slides(men); main.sounds.air.follow(self, dt); main.sounds.calls.follow(self, dt); if phase != "play": return
	if has(holder):
		if _meant:
			if team[holder] == _meant[0] and holder != _meant[1]: stats.good[_meant[0]] += 1; flair.passed(_meant[0]); _did(_meant[1], 3 if _meant[1] == of(holder).men[0] else 2, 0.16); _tally(_meant[1], "passes"); _gave = [_meant[1], holder, clock]
			elif team[holder] != _meant[0]: _tally(_meant[1], "lost")
			_meant = []
		if _quiet <= 0.0 and not opening: _poked()
	elif _n % 5 == 0: _race()

## A boot of the other side that gets to the ball moves it, whoever has it: nothing goes through it. It comes off the boot the way the two meet, and he who had it has to go after it.
var brushes := 0 ## for the checks
var _were := {} ## where their boots were in the last tick
var _brush := 0.0
func _brushed(dt: float) -> void:
	_brush = maxf(_brush - dt, 0.0); var near := not ball.held and holder != null and has(holder) and ball.spot.y < 0.35 and phase == "play" and not opening and holder.state != "kick"
	for r in men:
		if not near or team[r] == team[holder] or flat(r.position - ball.spot).length() > 1.4: _were.erase(r); continue
		var was: Array = _were.get(r, []); var now: Array = [r.plant.toes[0], r.plant.toes[1]]; _were[r] = now; if was.is_empty() or _brush > 0.0: continue
		var heel := Vector2(sin(r.facing), cos(r.facing)) * 0.2
		for k in 2:
			var toe: Vector3 = now[k]; if toe.y > 0.3 or toe.distance_to(was[k]) > 0.3: continue
			var d := flat(ball.spot - toe); d += heel * clampf(-d.dot(heel) / heel.length_squared(), 0.0, 1.0); var l := d.length(); if l > Ball.R + 0.055 or l < 0.01: continue
			var n := d / l; var boot := flat(toe - was[k]) / dt; var into := (flat(ball.vel) - boot).dot(n); if into > -0.4: continue
			var v := flat(ball.vel) - n * into * 1.3; v = v.limit_length(5.0); ball.vel = up(v); ball.skid = minf(absf(into), v.length()); ball.curl = 0.0; ball.spot += up(n) * minf(Ball.R + 0.055 - l, 0.05)
			holder.touch.left = -1; holder.touch._look_at = 0; _brush = 0.25; brushes += 1; return

const TOUCH := 0.30 ## from the nearest boot to the middle of the ball: nearer than that it is on his boot
var kills := [] ## for the checks: [how far the boot was, how fast it came, what was left of that]
## He stops it, but only with a boot that is there: until then the leg goes out to it. What is left of its speed depends on how hard it came and on his touch; nothing is ever simply dead at his feet.
func _kills(r: Runner, v: Vector2) -> bool:
	var pl = r.plant; var b := ball.spot; var foot := 0; var off := 9.0
	for i in 2:
		var d := Vector2(pl.toes[i].x - b.x, pl.toes[i].z - b.z); var heel := Vector2(sin(r.facing), cos(r.facing)) * 0.2; var t := clampf(d.dot(heel) / heel.length_squared(), 0.0, 1.0); d -= heel * t # from the toe back to the middle of his foot
		if d.length() < off: off = d.length(); foot = i
	if off > TOUCH:
		_reaches(r, foot, 0.05); return false
	var fine := clampf(r.able.of("control") if r.able else 0.6, 0.0, 1.0); var hard := v.length(); var keep := clampf(0.10 + 0.022 * hard + 0.16 * (1.0 - fine), 0.08, 0.5); var out := flat(b - r.position).normalized()
	var left := -v * keep if v.dot(out) < -0.5 * hard else v * keep # off the front of his boot it comes back a little, from the side it runs on a little
	left = left.rotated(randfn(0.0, 0.12 + 0.25 * (1.0 - fine))); kills.append([off, hard, left.length()]); if kills.size() > 4000: kills.clear()
	ball.vel = r.mind.velocity() * 0.9 + up(left); ball.skid = left.length() * 0.5; ball.curl = 0.0; ball._hop = clampf(0.05 * hard, 0.0, 0.5) * (1.0 - 0.6 * fine); _reaches(r, foot, 0.02); _off(r); return true
func _reaches(r: Runner, foot: int, soon: float) -> void:
	var pl = r.plant; var to := ball.spot + ball.vel * soon - (pl.toes[foot] as Vector3); to.y = clampf(0.09 - pl.toes[foot].y, -0.06, 0.1); var side := Vector2(to.x, to.z); side -= side.normalized() * 0.12; to.x = side.x; to.z = side.y
	pl.kick = foot; pl.kick_in = soon; pl.kick_off = to.limit_length(0.42); pl.expect = pl.toes[foot]; pl.quick = true
## Before it is there: whoever it is about to pass within a leg's length puts a foot out to it.
func _ready_for_it() -> void:
	if ball.held or ball.spot.y > 0.45 or ball.vel.length() < 2.0: return
	for r in men:
		if not r.guards and (r == of(r).men[0] or r.state not in READY) or r == _kicker and _since < 0.4 or r == holder and not r.touch.coming or r.touch.trap > -99 and r == holder: continue
		var o := flat(ball.spot - r.position); var u := flat(ball.vel - r.mind.velocity()); var n := -o.dot(u) / maxf(u.length_squared(), 0.01); if n < 0.0 or n > 0.2 or (o + u * n).length() > 0.6: continue
		if has(holder) and r != holder and team[r] == team[holder]: continue
		var at := ball.spot + up(u) * n; var a: Vector3 = r.plant.toes[0]; var b: Vector3 = r.plant.toes[1]; var foot := 0 if flat(a - at).length() < flat(b - at).length() else 1; _reaches(r, foot, maxf(n, 0.02))

## A ball along the ground does not run between a man's feet: he gets a foot to it, and it is his. What only touches him lies against him.
func _legs() -> void:
	if ball.held or not ball.visible or ball.spot.y > 0.4: return
	for r in men:
		if r == holder and r.touch.coming and r.touch.trap == -99 and r.state in READY and _since > 0.3: # it is meant for him, and it has reached him before he had a touch ready: he stops it
			var o := flat(ball.spot - r.position); var u := flat(ball.vel - r.mind.velocity()); var near := clampf(-o.dot(u) / maxf(u.length_squared(), 0.01), 0.0, 0.05)
			if (o + u * near).length() < 0.42 and u.length() < 13.0:
				if _kills(r, u): _own(r, false); last = team[r]
				return
		if r == holder and not r.touch.coming and r.touch._rests <= 0 and r.touch.asked == "" and r.state in READY and _since > 0.3 and (not laws or r != laws.first): # his already, but it comes at him too fast for a dribble: he kills it
			var o := flat(ball.spot - r.position); var u := flat(ball.vel - r.mind.velocity()); if o.length() < 0.55 and u.length() > 2.6 and o.dot(u) < 0.0 and u.length() < 13.0: _kills(r, u); continue
		if r == of(r).men[0]:
			if r.guards and flat(ball.spot - r.position).length() < 1.1:
				if _kills(r, flat(ball.vel - r.mind.velocity())): _own(r, false); last = team[r]; return
				continue
			if r != holder and r.state in READY + ["gk_ready", "gk_side"] and ball.vel.length() <= 3.0: Flesh.clear(r, ball)
			continue
		if r == holder or r == _kicker and _since < 0.4 or r.state not in READY or laws and r == laws.first: continue
		var d := flat(ball.spot - r.position); if d.length() > 1.1: continue
		var v := flat(ball.vel - r.mind.velocity()); var soon := clampf(-d.dot(v) / maxf(v.length_squared(), 0.01), 0.0, 0.08)
		var easy: bool = led() and team[r] == 1 and level < 0.75; var takes := (d + v * soon).length() < (0.26 if easy else 0.52 if helps and led() and not watched and r == main.man else 0.3 + 0.08 * _more(r)) and v.length() < (11.0 if easy else 13.0 + 4.0 * _more(r)) and not opening
		if takes and has(holder): takes = not easy and team[r] != team[holder] and _quiet <= 0.0 and holder.state != "kick" and flat(ball.spot - holder.position).length() > (maxf(0.55, d.length() + 0.1) if _guarded() else 0.45)
		elif takes and team[r] != last: takes = _since > (0.32 if easy else 0.2) # struck at him from close by he has no time to
		if not takes:
			if ball.vel.length() <= 5.0: Flesh.clear(r, ball)
			continue
		if not _kills(r, v): continue
		if team[r] != last: stats.won[team[r]] += 1; _did(r, 4, 0.3); _tally(r, "won"); _quiet = 0.8
		_own(r, false); last = team[r]; return

## The one under the thumb has just got it, or keeps it at his feet: it is not taken off him by merely standing there, somebody has to tackle him.
func _guarded() -> bool: return helps and led() and not watched and holder == main.man and (_held < 0.7 or flat(ball.spot - holder.position).length() < 0.8)
## Whoever gets his body to the ball of a man who has let it run takes it from him.
func _poked() -> void:
	var gap := flat(ball.spot - holder.position).length(); if holder.state == "kick": return
	for r in foes(holder).men:
		if r == foes(holder).men[0] or r.state not in READY: continue
		var d := ball.spot - r.position; d.y = 0.0; var l := d.length()
		if not (l < 0.62 and l < gap - 0.1 and d.dot(Vector3(sin(r.facing), 0, cos(r.facing))) > 0.1): _near[r] = 0; continue
		_near[r] = _near.get(r, 0) + 1
		if _near[r] > (4 if r == main.man else 16) + (roundi(18.0 * _more(holder)) if holder else 0) + (14 if _guarded() else 0): _near[r] = 0; _quiet = 0.8; stats.won[team[r]] += 1; _did(r, 4, 0.3); _tally(r, "won"); _tally(holder, "lost"); _own(r, false); return

## Nobody has it: who gets to it first?
func _race() -> void:
	if _kicker and _kicker.touch._grand:
		if _since < 1.7: return # he has flicked it up for himself
		_kicker.touch._grand = false
	var road := ball.flight(120); var v := flat(ball.vel).length(); var best: Runner = null; var t := 99.0; _when = {}
	for r in men:
		if r == main.man and _n < _deaf and led() and r != holder and r.want.dot(flat(ball.spot - r.position)) < 0.0: continue # sent away from it
		if r == of(r).men[0] and r != holder or r.state not in READY and r != holder and not r.mind.early or r == _kicker and _since < 0.5 or laws and r == laws.first: continue
		var takes: bool = r == holder and r.touch.coming and flat(ball.spot - r.mind.pos).length() < 3.0; var pos := flat(r.mind.pos) + flat(r.mind.velocity()) * (0.08 if takes else 0.25)
		var slow := 0.0 if r == holder else (0.2 if team[r] == last else 0.08 if helps and r == main.man and led() and not watched else 0.45 - 0.22 * _more(r)) + (0.3 if r.pace < 2.0 else 0.0) + (lerpf(0.24, 0.0, level) if team[r] == 1 and not by_itself else 0.0)
		for i in range(0, 120, 6):
			var p := road[i]; if p.y > 1.9: continue
			var need := slow + maxf(pos.distance_to(flat(p)) - (0.9 if takes else 0.5), 0.0) / 5.6
			if need <= i * Mover.TICK + 0.02 or i == 114: _when[r] = [maxf(i * Mover.TICK, need), p]; break
		if _when.has(r) and _when[r][0] < t: t = _when[r][0]; best = r
	for s in sides:
		var k := s.keeper; var gone: bool = k.claims; k.claims = false; if k.me == null or not k._plan.is_empty(): continue
		for i in range(0, 120, 6):
			var p := road[i]; if p.x * -s.dir < L - 11.0 or absf(p.z) > 8.0 or p.y > 0.6 or absf(p.x) > L - 0.2: continue
			var need := maxf(flat(p - k.me.position).length() - 1.1, 0.0) / 5.2 + (0.2 if gone else 0.45); if need < i * Mover.TICK + 0.05 or i == 114 and v < 3.0: k.claims = maxf(i * Mover.TICK, need) < t + (0.2 if gone else 0.0); k.meets = p # he throws himself the last metre; once he has gone he does not stop half way
			if k.claims and not hands_ok(sides.find(s), p): # not with his hands: he runs to it and plays it as the others do
				k.claims = false; if holder != s.men[0] and s.men[0].state in READY + ["gk_ready", "gk_side"]: _own(s.men[0], v > 3.0 or flat(ball.spot - s.men[0].position).length() > 2.0); return
			if need < i * Mover.TICK + 0.05 or i == 114: break
		if k.claims and (holder == null or team[holder] != team[s.men[0]]):
			if holder: holder.touch.reset(); holder.ball = null; holder = null
			return
		k.claims = false
	if best and sides[last].men[0].guards and team[best] == last: return # it is his goalkeeper's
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
	var hs := team[holder] as int if holder else last; var stop := phase not in ["play", "out"]
	for i in 2:
		var s := sides[i]
		if s.dc.man: s.duel.meet()
		if s.dc.man and not Duel.REACH.has(s.dc.man.state) and not (s.dc.man == main.man and led() and not watched): s.dc.man = null
		if laws: laws.trips(i)
		if s.duel.told == "FOUL": s.duel.told = ""; _foul(i); return
		if phase == "goal" and _t > 0.5: _joy(s, i == _won)
		elif stop:
			for r in s.men: if r != s.men[0]: r.want = Vector2.ZERO; r.sprint = false; r.watch = ball
		elif i == hs: _attack(s)
		else: _defend(s, dt)
	if waits and not stop: _gather()
	if laws: laws.think(dt)
	_help(dt)
	for r in men: r.keen_ = false
	if holder and not has(holder) and phase == "play" and not opening and not ball.held: # somebody else can have it, or it does not come to him: he runs
		var x := _nearest(ball.spot, 1 - int(team[holder])); var o := flat(holder.position - ball.spot); holder.keen_ = x != null and flat(x.position - ball.spot).length() < 9.0 or o.length() > 1.5 and flat(ball.vel).dot(o.normalized()) < 2.0
	wants = maxf(wants - dt, 0.0) if holder and team[holder] == 0 and holder != main.man else 0.0
	if holder and (team[holder] == 1 or not led() or watched or one and holder != main.man): _play(holder) # the game never plays the ball for a man of his owner's
	elif holder and not waits and not watched and main._stick < 0 and not main.driven: holder.want = Vector2.ZERO

## The boards are hard: a boot, a hand or a head that would go through one pushes the whole man back. (His bones of the picture before.)
const ENDS := ["Bip01 L Toe0", "Bip01 R Toe0", "Bip01 L Foot", "Bip01 R Foot", "Bip01 Head", "Bip01 L Hand", "Bip01 R Hand", "Bip01 L Calf", "Bip01 R Calf"]
var _ends := PackedInt32Array()
func _within(r: Runner) -> void:
	var o_ := wide(); if absf(r.position.z) < B + o_ - 1.9 and absf(r.position.x) < L + o_ - 1.9: return
	if _ends.is_empty():
		for n in ENDS: _ends.append(r.skel.find_bone(n))
	var t := r.skel.global_transform; var o := Vector2.ZERO
	for b in _ends:
		var p := t * r.skel.get_bone_global_pose(b).origin; var z := absf(p.z) - (B + o_ - 0.10); if z > absf(o.y): o.y = z * signf(p.z)
		var x := absf(p.x) - (L + o_ - 0.10); if x > absf(o.x) and (laws or absf(p.z) > Goal.W + 0.05 and p.y < 1.3 and absf(r.position.z) > Goal.W): o.x = x * signf(p.x)
	r.position.x -= clampf(o.x, -0.12, 0.12); r.position.z -= clampf(o.y, -0.12, 0.12)

## After a goal: he runs off toward the camera and celebrates, each man in his own way, and his mates come to him and do as they feel; the others walk back to their places.
const JOYS := ["warm_joy_up", "warm_joy_pump", "warm_joy_wide", "warm_joy_leap"]
const SHOW := 5.8 ## seconds from the goal to when it is shown again
func _joy(s: Five, ours: bool) -> void:
	if holder: _drop()
	if _t < 0.55: _spot = Vector3(clampf(hero.position.x + 3.5 * s.dir, -L + 2.5, L - 2.5), 0, clampf(hero.position.z + 5.0, -B + 2.0, B - 2.2)); _glad = {}; _friend = null; _hugs = 0.0
	var k := 0; var right: Runner = null
	for r in s.men: if ours and r != s.men[0] and r != hero and r != _friend and (right == null or r.position.x > right.position.x): right = r
	for r in s.men:
		if r == s.men[0] or r.state not in READY: continue
		k += 1
		if not ours: # not through the middle of them
			var p := Vector3(HOME[k].x * s.dir, 0, HOME[k].y * s.dir); var away := flat(p - _spot)
			if away.length() < 7.0: p = _spot + Vector3(signf(away.x + 0.01) * 7.0, 0, -4.0) # out of their way, and out of the picture
			_go(r, p, 0.8); r.want = r.want.limit_length(0.45 if flat(r.position - _spot).length() > 6.0 else 0.75); continue
		if r == _friend: _hug(r); continue
		if r == hero and _friend and _hugs > 0.0: continue
		var to := _spot if r == hero else hero.position + Vector3(2.1 if r == right else -2.1, 0, -0.9); var far := flat(to - r.position).length()
		if r != hero and (to.x - hero.position.x) * (r.position.x - hero.position.x) < 0.4: to = hero.position + Vector3(signf(to.x - hero.position.x) * 1.1, 0, -2.2) # round behind him to the free side
		if _glad.has(r) and _t < _glad[r]: r.want = Vector2.ZERO; continue
		if not _glad.has(r) and far > 0.75 + r.mind.pace * 0.16 and _t < (1.6 if r == hero else 4.4 if flat(r.position - hero.position).length() < 1.25 else 3.4): _go(r, to, 0.6, true); continue
		r.sprint = false; r.want = Vector2.ZERO
		if r.mind.pace > (1.6 if r == hero else 0.6) or r != hero and not _glad.has(hero): continue
		if r == hero: # to the camera
			var off := wrapf(-r.facing, -PI, PI); if absf(off) > 0.9 and _t < 2.6 and not _glad.has(r): r.want = Vector2(sin(r.facing + off), cos(r.facing + off)) * 0.2; continue
			if _friend == null: for q in s.men: if q != s.men[0] and q != hero and (_friend == null or q.position.distance_to(hero.position) < _friend.position.distance_to(hero.position)): _friend = q # the first to reach him takes him in his arms
		var j := (r.face + (0 if r == hero else 1) + (1 if _glad.has(r) else 0)) % 4; _glad[r] = _t + 0.5; var own_j: String = Goods.JOYS.get(main.club.wears("joy"), "") if r == hero and team[r] == 0 and land() == "" else ""; r.mind._enter(own_j if own_j else JOYS[j] if Mover.clips.has(JOYS[0]) else "idle", 0.0, 0.35)
## One mate runs up to him, they turn to each other and embrace.
const NEAR := 0.46 ## from one to the other, chest to chest
var _friend: Runner = null
var _hugs := 0.0 ## since they began to turn to each other
func _hug(r: Runner) -> void:
	var o := flat(hero.position - r.position); var l := o.length(); var at := signf(r.position.x - hero.position.x) if absf(r.position.x - hero.position.x) > 0.1 else 1.0
	if _hugs == 0.0:
		var to := hero.position + Vector3(at * 0.75, 0, 0.0)
		if flat(to - r.position).length() > 0.45 + r.mind.pace * 0.14 and _t < 4.6: _go(r, to, 0.3, true); return
		r.want = Vector2.ZERO; r.sprint = false; if r.mind.pace > 0.8 or _t < 2.9: return
	r.want = Vector2.ZERO; hero.want = Vector2.ZERO; _hugs += 1.0 / 60.0; if l > 2.2: return
	var way := atan2(o.x, o.y); var k := 1.0 - exp(-7.0 / 60.0) # they turn to each other and close the gap
	r.mind.facing += wrapf(way - r.mind.facing, -PI, PI) * k; hero.mind.facing += wrapf(way + PI - hero.mind.facing, -PI, PI) * k
	r.mind.pos += up(o.normalized()) * (l - NEAR) * k; if _hugs > 0.16 and not _glad.has(r): _glad[r] = 99.0; _glad[hero] = 99.0; for q in [r, hero]: q.mind._enter("warm_joy_hug", 0.0, 0.3)
	for q: Runner in [r, hero]: if q.state == "warm" and q.mind.act == "warm_joy_hug" and q.mind.t > 1.2: q.mind.t = minf(q.mind.t, 1.32) # and hold each other until the picture changes
var _glad := {} ## who has begun, and until when he is let be
var _spot := Vector3.ZERO

## Who has set off for a place while his side has the ball goes on: a better one seen a moment later has to wait. Else he runs three steps this way and three that way and gets nowhere.
const STICKS := 1.1 ## seconds
var _aim := {} ## man -> [where to, since when (beats), did we have the ball]
func _sticks(r: Runner, p: Vector3, quick: bool) -> Vector3:
	var a: Array = _aim.get(r, []); var s := of(r); var we := s.lost == 0.0; var same: bool = not a.is_empty() and a[2] == we
	var close: bool = same and flat(p - a[0]).length() < 1.6
	if we and same and not close and not quick and not opening and phase == "play" and holder and _since > 0.4 and r != s.show and r != s.press and not by_ball(r) and flat(a[0] - r.position).length() > 1.2 and (_n - int(a[1])) * Mover.TICK < STICKS: return a[0]
	_aim[r] = [p, a[1] if close else _n, we]; return p

func _mine(r: Runner) -> bool: return phase != "goal" and r == main.man and led() and not watched and (main._stick >= 0 and not blind or main.driven) and hands() == null and (not pressing or mine()) ## the thumb leads him now

func _go(r: Runner, p: Vector3, near := 0.6, fast := false, quick := false) -> void: # quick: he is in the way there, and gets out of it
	if r == holder or _mine(r) or r.state not in READY: return
	p = _sticks(r, p, quick)
	if r == main.man and led() and not watched and not by_itself and not quick and phase == "play" and not opening and of(r).lost == 0.0 and flat(r.position - ball.spot).length() > 4.0 and flat(p - ball.spot).length() > flat(r.position - ball.spot).length() + 0.5: p = r.position # the thumb is off: his owner's man stays where he was left and looks at the ball, he does not run off on his own
	if laws and laws.kind != "": # while a kick is waited for nobody hurries, and nobody goes where the laws do not let him
		p = laws.keep_off(r, p); near = maxf(near, 1.0); fast = false
	var rim := 1.0 if opening or r == of(r).press or flat(p - ball.spot).length() < 3.5 or laws and laws.kind != "" else 2.6 # nobody runs up to the boards when the ball is not there
	p.x = clampf(p.x, -L + 1.0, L - 1.0); p.z = clampf(p.z, -B + rim, B - rim); var d := flat(p - r.position); var l := d.length(); r.mind.still = 0.0
	if l < near or r.want.length() < 0.25 and l < near + (0.3 if _tight(r) else 1.8 if flat(r.position - ball.spot).length() < 7.0 else 3.2) and not quick: # there: he faces the ball
		var o := flat(ball.spot - r.position); r.sprint = false; r.want = o.normalized() * 0.2 if absf(wrapf(atan2(o.x, o.y) - r.facing, -PI, PI)) > (0.35 if r.state == "turn" else 0.8) else Vector2.ZERO; return
	var hot: bool = pressing and led() and team[r] == 0 and (r == main.man or r == sides[0].press); hot = hot or hungry(r); var had := r.want.length(); r.want = d / l * (1.0 if hot and l > 1.0 else lerpf(had, clampf(0.35 + l * 0.12, 0.4, 1.0), 0.08) if had > 0.3 else clampf(0.35 + l * 0.12, 0.4, 1.0)); r.sprint = fast and l > (2.2 if hot or quick else 2.6 if r.sprint else 5.0)
	var ease_ := _eases(r, l, hot or quick); if ease_ < 1.0: r.sprint = false; r.want = r.want.limit_length(ease_) # he saves his legs for when they are needed
	if quick:
		var q := wrapf(atan2(d.x, d.y) - r.facing, -PI, PI); var w := r.facing + clampf(q, -1.1, 1.1); r.want = Vector2(sin(w), cos(w)) if r.pace < 3.0 else d / l # he walks out of it in a bend, he does not turn on the spot
	if hot or quick or r.state != "move" or r.pace < 1.9 or r == of(r).press and l < 3.5 or by_ball(r): return
	var off := wrapf(atan2(d.x, d.y) - r.facing, -PI, PI) # men off the ball bend their runs: only to go right back do they plant a boot and turn
	if absf(off) > 0.7 and (absf(off) < 2.2 or l < 2.5): var w := r.facing + signf(off) * 0.7; r.want = Vector2(sin(w), cos(w)) * lerpf(had, minf(r.want.length(), 0.4 if l < 2.0 or absf(off) > 1.6 else 0.7), 0.1); r.sprint = r.sprint and absf(off) < 1.2
## It is his ball to win: nobody else has to tell him to run.
func hungry(r: Runner) -> bool: return phase == "play" and not opening and not ball.held and r == of(r).press and (laws == null or laws.kind == "") and (holder == null or team[holder] != team[r]) and (holder == null or of(r).lost < 2.5 or flat(ball.spot - of(r).own.position).length() < 12.0)
## The game is settled and far from him, and so is no danger: he moves with it at a walk or a jog, as men do for most of a match. When the ball has just changed sides everybody runs.
func _eases(r: Runner, l: float, hot: bool) -> float: ## how fast he may go, 1 = as fast as he can
	if hot or phase != "play" or by_ball(r) or _mine(r): return 1.0
	if r == of(r).run or r == of(r).show: return 1.0
	var s := of(r); var b := flat(ball.spot); var far := flat(r.position).distance_to(b); var home := flat(s.own.position); var jog := 0.24 if l < 2.5 else 0.30 if l < 5.0 else 0.42 if l < 9.0 else 0.56
	if s.lost == 0.0: # we have it: whoever can get away in front sprints for the first seconds, or now and then into a gap; the others walk into place
		if clock - s.got < 1.5 and l > 5.0 and (s.spots.get(r, r.position).x - r.position.x) * s.dir > 2.0: return 1.0
		return jog if far > 4.0 or l < 4.0 else 0.55
	if r == s.press: return 1.0 if holder == null or s.lost < 2.5 or b.distance_to(home) < 12.0 else 0.62 if far > 4.0 else 0.5 # the game is settled: he goes to him at a run, not at a sprint, and holds him up
	var behind := flat(r.position).distance_to(home) < b.distance_to(home) # is he between the ball and his goal?
	if not behind and l > 2.5 and (s.lost < 4.0 or b.distance_to(home) < 15.0): return 1.0 # back, as fast as he can
	if b.distance_to(home) < 13.0 and l > 1.5: return 1.0 if l > 4.0 else 0.8 # it burns
	if l > 0.9 and _tight(r): return 1.0 if l > 2.5 else 0.75 # his man is where it hurts: he stays with him
	return jog
## His man is in front of the goal: he stays with him, step for step.
func _tight(r: Runner) -> bool: var s := of(r); return s.lost > 0.0 and r != s.press and s.marks.get(r) != null and flat((s.marks[r] as Runner).position - s.own.position).length() < 14.0
func by_ball(r: Runner) -> bool: return holder == null and _when.has(r) and flat(ball.spot - r.position).length() < 4.0

## With the ball: one behind it, one on each side, one in front; each a step to where the pass to him is clear.
func _attack(s: Five) -> void:
	s.lost = 0.0; var b := ball.spot + ball.vel * 0.3; var i := sides.find(s); var them := sides[1 - i]; var ed := _edge(i); var on := int(s.plan.style) - 1; var free: Array[Runner] = []
	for r in s.men: if r != s.men[0] and r != holder: free.append(r)
	if _n % 20 == i * 10 or s.habit == "break" and clock - s.got < 0.05 or s.spots.size() != free.size() or s.spots.has(holder):
		var x := clampf(b.x * s.dir, -L + 5.0, L - 7.5); if absf(b.z) > (5.5 if s.spots.size() == free.size() else 1.0): s.side = signf(b.z) # the ball only just over the middle: nobody swaps sides for that
		var side := s.side
		var at := [Vector3((x + 9.0) * s.dir, 0, -side * 4.5), Vector3((x - 4.0) * s.dir, 0, -side * 6.5), Vector3((x + 3.0) * s.dir, 0, side * 9.5)] # one in front, one behind on the other side: a triangle
		at[0].x = clampf(at[0].x * s.dir, -L, L - 3.5) * s.dir
		if free.size() > 2: at[2] = Vector3((x + 2.5) * s.dir, 0, side * 9.5) if absf(b.z) < 3.0 else Vector3((x - 7.5) * s.dir, 0, side * 2.5) # nobody has it yet: one goes for it, the other two already make room
		at[0].x += 2.0 * on * s.dir; at[1].x += 2.5 * on * s.dir
		if s.plan.ball == 0 and x > L - 13.0: at[0].z = -side * 2.5 # near their goal one goes to the far post
		elif s.plan.ball == 0: at[0] = Vector3((x + 8.0) * s.dir, 0, -side * 3.0); at[2] = Vector3((x + 4.0) * s.dir, 0, b.z + (7.0 if b.z < 0.0 else -7.0)) if free.size() < 3 else at[2] # short: they come to him, always two to give it to
		elif s.plan.ball == 2: at[0].x = (x + 13.0) * s.dir; at[1].x += 3.0 * s.dir; at[2].x += 3.5 * s.dir # direct: one stays right up against the last man
		match s.habit:
			"wings": # one goes to the far post, one waits before the goal, and the line in front of him who has it stays empty
				if x > 3.0 and absf(b.z) > 4.5: at[0] = Vector3((L - 4.5) * s.dir, 0, -side * 2.6); at[1] = Vector3((L - 9.5) * s.dir, 0, side * 0.8)
				elif free.size() < 3: at[0] = Vector3((x + 9.0) * s.dir, 0, side * (B - 2.0)); at[1] = Vector3((x - 2.0) * s.dir, 0, -side * (B - 3.0))
			"break": if clock - s.got < 5.0: at[0].x = (x + 15.0) * s.dir; at[1].x = (x + 7.0) * s.dir; at[2].x += 7.0 * s.dir
			"solo":
				if holder == s.star: at[0].z = -side * 8.5; at[1].z = side * 9.0; at[1].x = (x - 2.0) * s.dir # out of his way, and their guards with them
				elif s.star in free: at[0] = Vector3((x + 6.0) * s.dir, 0, clampf(b.z - side * 4.5, -8.0, 8.0)) # he comes for it
			"far": if holder: at[1].z = -side * 3.5 # a ball back to somebody who can hit it
		at[0].x = clampf(at[0].x * s.dir, -L, L - 3.5) * s.dir
		if (i == 1 or watched) and ed > 0.0 and not by_itself and on < 1: # a good side always has a last man at home, in the middle; if it is lost, somebody is there
			at[1] = Vector3((x - 3.5 - 4.5 * ed) * s.dir, 0, -side * lerpf(5.0, 1.5, ed)); at[1].x = maxf(at[1].x * s.dir, -L + 5.0) * s.dir
			if holder and holder.position.x * s.dir < -6.0: at[1] = Vector3((x + 3.0) * s.dir, 0, -side * 6.0) # he who has it is the last man himself
		var used := {}; var old := s.spots; s.spots = {}
		for p: Vector3 in at: # who has the shortest way to it
			var best: Runner = null; var l := 1e9
			for r in free: var d := r.position.distance_to(p) + (0.6 * (old[r] as Vector3).distance_to(p) if old.has(r) else 0.0); if not used.has(r) and d < l: l = d; best = r
			if best == null: break
			used[best] = true; var most := -9.0; var got := p
			for o in [Vector3.ZERO, Vector3(0, 0, 2.5), Vector3(0, 0, -2.5), Vector3(2.5, 0, 0), Vector3(-2.5, 0, 0), Vector3(1.8, 0, 3.8), Vector3(1.8, 0, -3.8)]:
				var q: Vector3 = p + o * Vector3(s.dir, 1, 1); q.x = clampf(q.x, -L + 2.0, L - 2.5); q.z = clampf(q.z, -B + 1.5, B - 1.5); var v: float = 1.5 * _open(b, q, them) + minf(_nearest(q, 1 - i).position.distance_to(q), 4.0) * 0.2 - o.length() * 0.04 - maxf(ROOM + 1.0 - flat(q - b).length(), 0.0) * 0.35 - best.position.distance_to(q) * 0.02 - (0.07 * (old[best] as Vector3).distance_to(q) if old.has(best) else 0.0)
				if v > most: most = v; got = q
			if old.has(best) and (old[best] as Vector3).distance_to(got) < 1.6 and _open(b, old[best], them) > _open(b, got, them) - 0.25: got = old[best] # not worth a new run
			s.spots[best] = got
	if s.habit == "wall" and _kicker and _kicker != holder and _kicker in free and _since < 1.7 and s.spots.has(_kicker): # past his man and on, for the ball back
		var k := _kicker.position; var q := Vector3(clampf((holder if holder else _kicker).position.x * s.dir + 5.5, -L, L - 4.0) * s.dir, 0, clampf(k.z, -B + 2.0, B - 2.0)); s.spots[_kicker] = q; if _kicker.state in READY: _go(_kicker, q, 0.7, true, true)
	_runs(s, free, b, them); _shows(s, free, b, them)
	var c: Runner = null # nobody has it: one of them runs for it, whoever is there first
	if holder == null and not ball.held and not opening and phase == "play":
		for r in free: if r.state in READY and not (r == _kicker and _since < 0.5) and (c == null or (_when[r][0] if _when.has(r) else 9.0 + r.position.distance_to(b)) < (_when[c][0] if _when.has(c) else 9.0 + c.position.distance_to(b))): c = r
		if c: s.press = c; _go(c, _when[c][1] if _when.has(c) else b, 0.2, true)
	for r: Runner in s.spots:
		if r == c: continue
		if r.state == "kick": # he has passed: and off he goes, the way he leans, round to his place
			if _since > 0.12 and r != holder and not _mine(r): var w := r.facing + clampf(wrapf(atan2(s.spots[r].x - r.position.x, s.spots[r].z - r.position.z) - r.facing, -PI, PI), -0.9, 0.9); r.want = Vector2(sin(w), cos(w)); r.sprint = false
			continue
		if r == s.run and not by_ball(r): _go(r, s.run_to, 0.7, true, true); continue
		if r == s.show and not by_ball(r): _go(r, s.show_at, 0.5, true); continue
		if r == s.sent: _go(r, r.position, 0.7, true); continue # the one the goalkeeper looks for stands and looks back
		if by_ball(r): _go(r, s.spots[r], 0.7, true); continue
		_go(r, _round_ball(r, s.spots[r], b), 0.7, true, flat(r.position - b).length() < ROOM)

## Now and then one of them goes: into the room behind them, as long as he who has it can see it. Who has just passed goes too, sometimes, for the ball back.
func _runs(s: Five, free: Array[Runner], b: Vector3, them: Five) -> void:
	s.run_for -= 1.0 / 60
	if s.run and (s.run_for <= 0.0 or s.run not in free or holder == null and _since > 1.2 or flat(s.run.position - s.run_to).length() < 1.0): s.run = null; s.run_for = minf(s.run_for, 0.0)
	if s.run or opening or ball.held or holder == null or not has(holder) or holder == s.men[0]: return
	var wall: bool = _kicker in free and _since < 0.9 and _since > 0.3 and _n % 12 == 0 and randf() < 0.35 # he has given it, and is off
	if not wall and (s.run_for > -2.2 * [1.5, 1.0, 0.7][int(s.plan.style)] or _n % 10 or _held < 0.15): return
	var i := sides.find(s); var most := 3.2
	for r in free:
		if r.state not in READY or wall and r != _kicker or r == s.sent or _mine(r): continue
		var x := r.position.x * s.dir; if x > L - 8.0 or x < b.x * s.dir - 7.0: continue
		for z: float in [r.position.z * 0.9, r.position.z * 0.55, r.position.z + 3.0, r.position.z - 3.0]:
			var p := Vector3(minf(x + 8.0, L - 4.0) * s.dir, 0, clampf(z, -B + 2.0, B - 2.0)); var l := flat(p - b).length(); if l < 5.0 or l > 17.0: continue
			var room := _nearest(p, 1 - i).position.distance_to(p); var v := room + 2.0 * _open(b, p, them) - 0.12 * absf(p.z)
			if v > most + 2.0: most = v - 2.0; s.run = r; s.run_to = p
	if s.run: s.run_for = 1.7

## Every way from him who has it is shut: the nearest one comes out from behind his man, to where a pass gets through.
func _shows(s: Five, free: Array[Runner], b: Vector3, them: Five) -> void:
	if s.show and (s.show not in free or s.show == s.run or holder == null): s.show = null
	if _n % 10 != 5 or opening or ball.held or holder == null or not has(holder): return
	s.show = null; var who: Runner = null; var l := 1e9
	for r in free:
		if r == s.run or r == s.sent or _mine(r) or r.state not in READY: continue
		var d := flat(r.position - b).length(); if d > 4.5 and d < 15.0 and _race_to(b, r.position + r.mind.velocity() * 0.4, 5.0, them) > 0.1: return # there is somebody
		if d < l: l = d; who = r
	if who == null: return
	var most := -0.5
	for far: float in [6.5, 8.5, 11.0]:
		for k in 12:
			var q := b + Vector3(sin(k * TAU / 12.0), 0, cos(k * TAU / 12.0)) * far; if absf(q.x) > L - 2.5 or absf(q.z) > B - 1.5: continue
			var run := flat(who.position + who.mind.velocity() * 0.3).distance_to(flat(q)); if run > 7.0: continue
			var v := minf(_race_to(b, q, 5.0, them), 0.6) - 0.05 * run + 0.015 * (q.x - b.x) * s.dir
			if v > most: most = v; s.show = who; s.show_at = q

## A ball played along the floor from a to b: by how many seconds does it get past the quickest of them? (He sees it struck before he goes; those who stand in its way need not go far.)
func _race_to(a: Vector3, b: Vector3, arrive: float, them: Five) -> float:
	var x := flat(a); var l := flat(b).distance_to(x); var way := (flat(b) - x) / maxf(l, 0.01); var v := Ball.weight(l, arrive); var least := 9.0
	for k in range(1, 9):
		var p := x + way * l * k / 8.0; var t := l * k / 8.0 / ((v * 0.9 + lerpf(v, arrive, k / 8.0)) * 0.5)
		for r in them.men:
			if r == them.men[0] and k < 7: continue
			var q := flat(r.position) + flat(r.mind.velocity()) * 0.35; least = minf(least, maxf(q.distance_to(p) - 0.9, 0.0) / 5.4 + 0.35 - t)
	return least

## The chance of a shot from there, 0 to 1: how near, how much of the goal he sees, who stands in the way, where the goalkeeper is.
func chance(p: Vector3, i: int) -> float:
	var g := sides[i].goal.position; var x := absf(g.x - p.x) + 0.3; var d := flat(g - p).length(); var see := absf(atan2(p.z + Goal.W, x) - atan2(p.z - Goal.W, x)); var k: Runner = sides[1 - i].men[0]
	var line := flat(g - p).normalized(); var off := absf(flat(k.position - p).cross(line)) if k else 0.0 # he stands aside of the middle of it: a corner is open
	return clampf(see * 0.55 * exp(-maxf(d - 5.0, 0.0) * 0.07) * (1.0 + 0.35 * clampf(off - 0.5, 0.0, 2.0)), 0.0, 0.9) * lerpf(0.25, 1.0, _open(p, Vector3(g.x, 0, 0), sides[1 - i]))

const COVER := 4.6 ## metres from the ball to the man behind the one who goes to it
const ROOM := 6.0 ## metres: a mate nearer than that only brings another opponent to the ball
## The way to his place leads round the ball and the man who has it, never past his feet.
func _round_ball(r: Runner, to: Vector3, b: Vector3) -> Vector3:
	var way := to - r.position; way.y = 0.0; var o := b - r.position; o.y = 0.0; var l := way.length(); if l < 1.0: return to
	var on := o.dot(way) / l; if on < 0.0 or on > l + 1.0: return to
	var off := o - way * on / l; if off.length() > ROOM - 1.5: return to
	var out := -off.normalized() if off.length() > 0.3 else Vector3(-way.z, 0, way.x) / l; var q := b + out * ROOM
	if absf(q.z) > B - 1.0: q = b - out * ROOM # no room between the ball and the line: the other way round
	return q

func _edge(i: int) -> float: return contest.more() if watched and i == 0 and contest is Manager else edge
func _level(i: int) -> float: return minf(contest.as_level(), 1.0) if watched and i == 0 and contest is Manager else level
## The other manager is no fool either.
func _mind() -> void:
	if _n % 60: return
	var by := sides[1].score - sides[0].score; var late_ := half == 2 and clock > HALF * 2.0 - 75.0; var own: Dictionary = rival.get("plan", {"style": 1, "press": 1, "ball": 1}); sides[1].plan = {"style": 2 if by < 0 and late_ else 0 if by > 0 and late_ else own.style, "press": 2 if by < 0 and half == 2 else own.press, "ball": 2 if by < 0 and late_ else own.ball}

func _defend(s: Five, dt: float) -> void:
	s.lost += dt; s.got = clock; var i := sides.find(s); var hunts := s.habit == "hunt" and s.lost < 5.0; var user := i == 0 and led() and not watched; var him := i == 1 or watched; var ed := _edge(i); var lv := _level(i); var high := 1 if hunts else 0 if s.habit == "hunt" else int(s.plan.press) - 1; var push := user and pressing or hunts and not opening and not ball.held; var g := s.own.position; var b := ball.spot; var h := holder; var p: Runner = null; var l := 1e9
	for r in s.men: # who goes to the ball
		if r == s.men[0] or r.state not in READY: continue
		var d: float = r.position.distance_to(b) - (1.2 if r == s.press else 0.0) + (3.0 if (r.position.x - b.x) * s.dir > 1.0 else 0.0); if d < l: l = d; p = r
	if user and pressing and main.man.state in READY: p = main.man
	elif user and p != null and _mine(p): # his owner leads him, but somewhere else: then the next man goes to the ball, or nobody would
		var o := flat(b - p.position); if o.length() > 2.5 and p.want.dot(o.normalized()) < 0.45:
			var q: Runner = null; for r in s.men: if r != s.men[0] and r != p and r.state in READY and (q == null or r.position.distance_to(b) < q.position.distance_to(b)): q = r
			if q: p = q
	s.press = p; var left := []; for q in sides[1 - i].men: if q != sides[1 - i].men[0] and q != h: left.append(q)
	left.sort_custom(func(x, y): return x.position.distance_squared_to(g) < y.position.distance_squared_to(g)); var free := s.men.filter(func(r): return r != s.men[0] and r != p)
	var wary: bool = sides[1 - i].plan.ball == 2 and not left.is_empty() and not user # they play it long: whoever guards the man furthest up stays with him
	var home: bool = him and ed > 0.0 and not by_itself and h != null and flat(b - g).length() < 6.0 + 6.0 * ed # in front of his own goal two of them go to him
	if push or home or (by_itself or user or him and lv > 0.6) and s.lost < (3.5 if by_itself or user else 9.0 * lv * (1.0 - 0.7 * ed)) and high >= 0 and b.x * s.dir > (-4.0 + 4.0 * ed * float(not by_itself) if high == 0 else -19.0) and not opening and not ball.held: # one more goes with him, from the other side
		var two: Runner = null; var m := 9.0 if push else 7.0
		for r: Runner in free: var d: float = r.position.distance_to(b); if r.state in READY and d < m and not (wary and s.marks.get(r) == left[0]) and (push or left.size() < free.size() or flat(left[mini(free.size() - 1, left.size() - 1)].position - g).length() > 17.0): m = d; two = r
		if two and p: free.erase(two); var from := (p.position - b) * Vector3(1, 0, 1); _go(two, b + ((g - b).normalized() - from.normalized() * 0.6).normalized() * (1.1 if push or home else 3.2) + (h.mind.velocity() * 0.35 if h else Vector3.ZERO), 0.4, true)
	var pairs := _share(s, free, left, g)
	for q: Runner in left: # the others stand between their men and the goal, a little to the side of the ball
		var best: Runner = pairs.get(q)
		if best == null: break
		free.erase(best); s.marks[best] = q; var a := q.position + q.mind.velocity() * 0.45; var at := a + (g - a).normalized() * (1.0 if wary and q == left[0] else 1.5) + (b - a).limit_length(0.8); if opening: at = _back(at)
		elif him and ed > 0.0 and not by_itself and h and has(h) and q == left[-1] and flat(b - g).length() < 17.0: at = at.lerp(b + (g - b) * 0.42, minf(0.35 + ed * 0.65, 1.0)) # the man furthest from the goal is left: his guard closes the way to it behind the one who goes to the ball
		if s.habit == "lock" and not opening and flat(b - g).length() > 9.0: at = at.lerp(g + Vector3(8.0 * s.dir, 0, clampf(at.z, -4.5, 4.5)), 0.6) # a wall in front of their goal
		if p and not opening and flat(b - g).length() > (10.0 if user else 7.0) and flat(at - b).length() < COVER and p.position.distance_to(b) < 4.0: # one is at the ball already; he covers behind him and does not join in
			var back := flat(g - b).normalized(); var off := flat(at - b); var to := (back * 2.0 + (off.normalized() if off.length() > 0.5 else Vector2.ZERO)).normalized() * COVER; at = Vector3(b.x + to.x, 0, b.z + to.y)
		_go(best, at, 0.5 if _tight(best) else 0.8, true)
	for r: Runner in free: _go(r, b + (g - b) * 0.45, 0.8, true)
	if p == null or _mine(p): return
	if opening: _go(p, _back(b + (g - b).normalized() * 4.6)); return
	if ball.held: _go(p, b + (g - b).normalized() * 7.0, 0.8); return # it is in the goalkeeper's hands: nobody stands on his toes
	if h == null or not has(h): _go(p, _when[p][1] if _when.has(p) else b, 0.2, true); return
	var gap := flat(b - p.position).length(); var v := h.mind.velocity(); s.waits = s.waits + dt if gap < 3.5 else 0.0; var goes := push or s.lost < 5.0 or gap > 4.5 or (b - g).length() < (9.0 if user or by_itself else lerpf(6.0, 14.0, lv) + 3.0 * ed) or high > 0 or not user and s.waits > s.bides # his owner's men hold the other one up; they go in when PRESS is held
	if high < 0 and flat(b - g).length() > 17.0: _go(p, b + (g - b).normalized() * 6.0, 0.8); return # they wait for them in their own half
	var at := b + (g - b).normalized() * (0.9 if goes else 2.2 - 0.8 * _more(p)) + v * clampf(gap / 7.0, 0.05, 0.8); _go(p, at, 0.35, true)
	if ed > 0.0 and him and not by_itself and h.touch.asked == "hard" and gap < 2.3 and gap > 0.4 and s.duel._rest < 0.6 and Duel.ready(p) and not (s.dc.man and Duel.REACH.has(s.dc.man.state)) and randf() < 0.5 * ed: # he is about to shoot: a leg in the way
		s.dc.man = p; s.dc.mate = h; var z := Duel.plan(p, b, v, h.position, "block"); if z[0] < 0.4: s.duel.go("block", z); s.duel._rest = 1.0; return
	s.slid = maxf(s.slid - dt, 0.0)
	if not user and s.slid <= 0.0 and (_n + i) % 3 == 0 and gap > 0.9 and gap < 3.4 and p.pace > 3.2 and h.pace > 2.2 and s.duel._rest <= 0.0 and Duel.ready(p) and h.state != "kick" and not (s.dc.man and Duel.REACH.has(s.dc.man.state)): # the other one is getting away from him, or runs across in front of him: he goes down for it, a rash one sometimes too soon
		var past := (h.position.x - p.position.x) * s.dir < 0.6; var box := laws != null and flat(b - g).length() < AREA + 2.0
		var q := Duel.plan(p, b, v, h.position, "slide"); var nerve := 0.16 if s.calm else 0.42; if s.habit == "hard": nerve += 0.12
		if q[0] < nerve and (q[3] or not s.calm) and not (box and not past) and (past or v.length() > 3.4 or not s.calm): s.dc.man = p; s.dc.mate = h; s.duel.go("slide", q); s.duel._rest = 1.6; s.slid = randf_range(8.0, 20.0) * (0.3 if s.habit == "hard" else 1.0); s.calm = randf() > (0.55 if s.habit == "hard" else 0.38) - 0.16 * _more(p); s.waits = 0.0; return
	s.look -= 1; if s.look > 0 or not goes or s.duel._rest > 0.0 or gap > 2.0 + 0.4 * _more(p) or gap < 0.4 or not Duel.ready(p) or h.state == "kick" or s.dc.man and Duel.REACH.has(s.dc.man.state): return
	s.look = 5 if push else roundi(9.0 - 5.0 * _more(p)); s.dc.man = p; s.dc.mate = h; var k: String = ["poke", "block", "hook"].pick_random(); var q := Duel.plan(p, b, v, h.position, k)
	if q[0] < 0.2 - 0.06 * _more(p): s.duel.go(k, q); s.duel._rest = 1.0 if push else 1.8 if by_itself or i == 0 else (lerpf(2.8, 1.4, lv) - 1.15 * ed); s.waits = 0.0; s.bides = randf_range(0.3, 1.1) * (1.0 if user or by_itself else lerpf(1.6, 0.4, lv) - 0.3 * ed)

## Who takes whom: all ways to share them out are weighed, and the one with the least to run wins; who has somebody keeps him unless it is clearly better. Nearest to the goal counts most.
func _share(s: Five, free: Array, left: Array, g: Vector3) -> Dictionary:
	var best := {}; if free.is_empty() or left.is_empty(): return best
	var least := 1e9; var n := free.size()
	for turn in (1 if n == 1 else 2 if n == 2 else 6):
		var order: Array = free if turn == 0 else [free[1], free[0]] + free.slice(2) if turn == 1 else [[free[0], free[2], free[1]], [free[2], free[1], free[0]], [free[1], free[2], free[0]], [free[2], free[0], free[1]]][turn - 2]; var sum := 0.0; var o := {}
		for k in mini(left.size(), n):
			var q: Runner = left[k]; var at := q.position + q.mind.velocity() * 0.3; at += (g - at).normalized() * 1.5; var d := flat(order[k].position).distance_to(flat(at)); sum += (d + d * d * 0.06) * (1.3 if k == 0 else 1.0) - (1.5 if s.marks.get(order[k]) == q else 0.0); o[q] = order[k]
		if sum < least: least = sum; best = o
	return best

func _back(p: Vector3) -> Vector3: var d := p - _from; d.y = 0.0; var l := 5.2 if laws else 4.2; return p if d.length() > l else _from + (d.normalized() if d.length() > 0.1 else Vector3.RIGHT) * (l + 0.1)

## The people in the stands: glad, or up for a moment because something may happen.
func _cheer(i: int, much: float) -> void:
	if much >= 1.0 and main.place.blaze: main.place.blaze.goal(i)
	var q: Folk = main.place.folk
	if q: q.joy = maxf(q.joy, much) if i == 0 else maxf(q.joy, much * 0.5); q.woe = maxf(q.woe, much) if i == 1 else maxf(q.woe, much * 0.5)
	var w: Fans = main.place.fans
	if w == null: return
	if i == 0: w.joy = maxf(w.joy, much)
	else: w.woe = maxf(w.woe, much)
## A free kick is taken where the foul was; only out of the goal area it is brought to the line of it.
static func _kick_from(p: Vector3) -> Vector3:
	var x := clampf(p.x, -L + 1.0, L - 1.0); var z := clampf(p.z, -B + 1.0, B - 1.0); var wide := maxf(absf(z) - Goal.W, 0.0); var deep := sqrt(maxf(AREA * AREA - wide * wide, 0.0)) + 0.3
	if wide < AREA and L - absf(x) < deep: x = signf(x) * (L - deep)
	return Vector3(x, 0, z)
func _foul(by: int) -> void:
	if laws and not laws.street: laws.foul(by); return
	var he: Runner = sides[by].dc.man; _tally(he, "fouls"); if he: ledger.add("foul", by, tale._who(he))
	fit.fouled(sides[by].dc.mate, he); fit.street(he)
	var at := ball.spot; var spot := _kick_from(at); _drop(); ball.put(spot); ball.shift = at - ball.spot; ball.position = at; opening = true; _from = ball.spot; _t = 0.0; main.say("FOUL"); main.sounds.whistle(1); main.sounds.air.foul(by); main.sounds.calls.foul(self, by); last = 1 - by; _hold_on(); _seats = {}
	var r := _nearest(spot, 1 - by); for q in sides[1 - by].men: if q != sides[1 - by].men[0] and q.state in READY and (r.state not in READY or q.position.distance_to(spot) < r.position.distance_to(spot)): r = q
	_own(r, false)

func _keep(i: int, dt: float) -> void:
	var s := sides[i]; var k := s.keeper; if k.me == null: return
	k.feet = _feet(i) if phase == "play" and holder == null else Vector3.INF; s.men[0].guards = k.feet != Vector3.INF
	k.crowd = men; k.foes = sides[1 - i].men; k.loose = not has(holder); k.barred = kicked == i; k.mild = 0.0 if by_itself or i == 0 else 0.7 * (1.0 - level) + 0.45 * clampf(1.0 - 4.0 * edge, 0.0, 1.0) + 0.3 * edge * edge; k.sharp = (_more(k.me) * (1.0 if by_itself or i == 0 else 0.35)) if k.me else 0.0; s.kc.man = holder if holder else _nearest(ball.spot, 1 - i)
	if k.holds:
		if k._send == "" and (s.sent == null or _n % 12 == 0 and not (i == 0 and throws())): # the man in the best place: free, the way to him clear, and up the pitch; never one behind him or in front of his own goal
			var most := -99.0; s.sent = null
			for r in s.men:
				if r == s.men[0]: continue
				var v: float = minf(_nearest(r.position, 1 - i).position.distance_to(r.position), 6.0) + 4.0 * _open(ball.spot, r.position, sides[1 - i]) + 0.12 * minf((r.position.x - ball.spot.x) * s.dir, 16.0) - (0.0 if _fit(r, s) else 20.0) + (4.0 if s.habit == "solo" and r == s.star else 0.0) - (2.0 if r.state not in READY else 0.0)
				if v > most: most = v; s.sent = r
			if not (i == 0 and throws()): _out(s, k)
		if i == 0 and throws():
			var st: Vector2 = main._thumb.rotated(main._view_turn()) if main._stick >= 0 else Vector2.ZERO; k.waits = true; k.steer = st
			if st.length() > 0.2 and k.order == "": var to := aim(st, k.me, true); s.sent = to if to else s.sent
			var left := (Futsal.WAIT + 0.6 if laws and not laws.street else HANDS) - k._since; if left < 5.0 and int(left) != int(left + dt) and k.order == "" and k._send == "": main.say(str(int(left) + 1))
			if left <= 0.0 and k.order == "": k.order = "throw"
			if k.order != "" and k._send == "": k.flat_ = _open(ball.spot, s.sent.position, sides[1]) > 0.55
		else: k.waits = false
		s.kc.man = s.sent
	else: s.sent = null
	var out := false; var h := holder
	if h and team[h] != i and h.position.distance_to(s.own.position) < 12.0: out = _open(ball.spot, s.own.position, s) > (0.35 if k.bold > 0.5 else 0.6)
	var gap := flat(ball.spot - s.men[0].position).length(); k.hunts = out and h.state != "kick" and h.position.distance_to(s.own.position) < 10.0 and gap < (7.0 if k.hunts else 5.5) and _nearest(ball.spot, i).position.distance_to(ball.spot) > 1.3 # nobody else is on him
	k.led = i == 0 and gloved() and phase == "play" and not alone; if k.led: k.thumb = main._thumb.rotated(main._view_turn()) if main._stick >= 0 or main.driven else Vector2.ZERO
	var called := i == 0 and led() and calling; k.called = called; k.bold = move_toward(k.bold, 1.0 if out or called else 0.0, dt * (12.0 if called else 3.0 if out else 1.2)); k.tick(dt); if phase != "play" and not k.holds and phase != "out": s.men[0].want = Vector2.ZERO

## Can his goalkeeper give it to him without playing across or toward his own goal?
func _fit(r: Runner, s: Five) -> bool: var on := (r.position.x - s.men[0].position.x) * s.dir; return on > 1.0 and absf(r.position.x - s.own.position.x) > 3.0 and r.position.distance_to(s.men[0].position) > 3.0
## How the game's goalkeeper plays it out: along the ground to a free man near him, over their heads, in front of a man who can run on to it, or a long kick when they press.
func _out(s: Five, k: Keeper) -> void:
	var r := s.sent; var i := sides.find(s); var them := sides[1 - i]; k.ahead = Vector3.INF; k.order = ""; k.flat_ = _open(ball.spot, r.position, them) > 0.55; var room: float = _nearest(r.position, 1 - i).position.distance_to(r.position)
	if room < 2.2: # everybody is marked: long, to the man furthest up
		for q in s.men: if q != s.men[0] and q.position.x * s.dir > r.position.x * s.dir: r = q
		s.sent = r; k.order = "long"; return
	var p := r.position + Vector3(6.0 * s.dir, 0, 0); if absf(p.x) < L - 3.5 and _open(ball.spot, p, them) > 0.7 and _nearest(p, 1 - i).position.distance_to(p) > 6.5: k.ahead = p

## A man led by the game has the ball.
func s_goal(r: Runner) -> Vector3: return of(r).goal.position
func _play(r: Runner) -> void:
	if waits: return
	if laws and laws.takes(r): return
	var first := false
	var early: bool = r == of(r).men[0] and r.touch.coming and not r.touch.high and r.touch._then.is_empty() and flat(ball.spot - r.position).length() < 3.0 # a goalkeeper knows what he will do before it is there
	if not early and r.touch.coming and not r.touch.high and r.touch._then.is_empty() and _more(r) > 0.0 and not opening and flat(ball.spot - r.position).length() < 4.0: # and a good striker that he will shoot first time
		var to := flat(s_goal(r) - r.position); early = to.length() < 11.0 + 5.0 * _more(r) and absf(wrapf(atan2(to.x, to.y) - r.facing, -PI, PI)) < 1.3 and absf(r.position.z) < to.length() * 0.8 and randf() < 0.1 + 0.6 * _more(r); first = early
	if not has(r) and not early or r.touch.asked != "" or r.state == "kick":
		r.want = Vector2.ZERO; r.sprint = false; return
	if _n % 4: return
	var s := of(r); var them := foes(r); var g := flat(s.goal.position - r.position); var d := g.length(); var f := _nearest(r.position, 1 - team[r]); var o := flat(f.position + f.mind.velocity() * 0.2 - r.position); var hard := o.length() < 2.6; var turned := absf(wrapf(atan2(g.x, g.y) - r.facing, -PI, PI)); var gk := r == s.men[0]; if gk: hard = true
	var deep: bool = _more(r) > 0.0 and not gk and r.position.x * s.dir < -5.0; if deep and o.length() < 2.6 + 1.6 * _more(r): hard = true # near his own goal a good man takes no risks
	var near: Runner = null
	if not opening and not gk and not first and d < 15.0 and _held > 0.15: # one of them stands better than he does: give it to him
		var mine := chance(ball.spot, team[r]); var top := maxf(mine * 1.35, 0.10)
		for m in s.men:
			if m == r or m == s.men[0] or m.state not in READY: continue
			var at := m.position + m.mind.velocity() * 0.3; var l := flat(at - r.position).length(); var v := chance(at, team[r]) * smoothstep(0.45, 0.85, _open(ball.spot, at, them)); if l > 3.5 and l < 13.0 and v > top and absf(wrapf(atan2(at.x - r.position.x, at.z - r.position.z) - r.facing, -PI, PI)) < 2.0: top = v; near = m
		if near and not (wants > 0.0 and one and led() and team[r] == 0): r.touch.ask("side", 0.5, near, hard); return
	if not opening and not (wants > 0.0 and one and led() and team[r] == 0) and (d < 13.0 or d < 13.0 + 4.0 * _more(r) and o.length() > 2.6 and not first) and turned < 1.2 + 0.5 * _more(r) and (first or _held > (0.2 if d < 7.0 else 0.4) * (1.0 - 0.6 * _more(r))) and absf(r.position.z) < d * 0.9:
		var z := (Goal.W - 0.35) * (1.0 if randf() < 0.5 else -1.0); if randf() < _more(r): z = absf(z) * signf(-them.men[0].position.z + 0.001) # where the goalkeeper is not
		if _open(ball.spot, Vector3(s.goal.position.x, 0, z), them) > 0.35 + 0.3 * _more(r) and (first or _held > 2.5 or chance(ball.spot, team[r]) > 0.1) or d < 6.0: # a shot that is hardly a chance can wait: there may be something better
			var at := s.goal.position + Vector3(0, 0, z + randfn(0.0, (0.05 if by_itself or team[r] == 0 else lerpf(0.075, 0.025, level) - 0.015 * edge) * d)); r.touch.ask("hard", randf_range(0.2, 0.75) * (1.0 - 0.6 * _more(r)) + 0.68 * _more(r), null, false, atan2(at.x - ball.spot.x, at.z - ball.spot.z))
			if r.touch.asked == "hard" and randf() < 0.4 + _more(r) and team[r] == 1 and not by_itself: r.touch.goal_at = at # he keeps his eye on that corner until he strikes, as the owner's men do
			if flair.ready(team[r]) and not first and not gk and r.touch.asked == "hard" and d < Flair.FAR: r.touch.show_off(r.able.shot, at); return
			if not first and not gk and (d > 13.0 or d > 7.5 and o.length() > 2.6 and randf() < 0.15 + 0.55 * _more(r)): r.touch.drive() # he has the time for a big swing
			return
	var called: bool = wants > 0.0 and one and led() and team[r] == 0
	if called and has(r) and _held > 0.15: # his owner has called for it
		var m: Runner = main.man; var far := flat(m.position - r.position).length(); var clear := _open(ball.spot, m.position + m.mind.velocity() * 0.4, them)
		if far > 2.0:
			wants = 0.0; r.touch.ask("lob" if far > 6.0 and clear < 0.3 and o.length() > 1.5 else "side", 0.35, m, o.length() < 2.2); return
	if first: return
	if s.habit == "far" and not gk and not opening and d < 21.0 and turned < 1.0 and _held > 0.4 and o.length() > 1.9 and absf(r.position.z) < d * 0.7 and randf() < 0.3: # a good look at it is enough
		var z := (Goal.W - 0.4) * (1.0 if randf() < 0.5 else -1.0)
		if _open(ball.spot, Vector3(s.goal.position.x, 0, z), them) > 0.5:
			var at := s.goal.position + Vector3(0, 0, z + randfn(0.0, 0.045 * d)); r.touch.ask("hard", randf_range(0.6, 0.95), null, false, atan2(at.x - ball.spot.x, at.z - ball.spot.z))
			if r.touch.asked == "hard": r.touch.drive()
			return
	if s.plan.ball == 2 and not called and not early and not gk and not opening and _held > 0.55 and d > 13.0: # direct: over the top of them as soon as somebody is far enough up
		var far_: Runner = null; for m in s.men: if m != r and m != s.men[0] and m.state in READY and (m.position.x - r.position.x) * s.dir > 7.5 and (far_ == null or m.position.x * s.dir > far_.position.x * s.dir): far_ = m
		if far_ and absf(wrapf(atan2(far_.position.x - r.position.x, far_.position.z - r.position.z) - r.facing, -PI, PI)) < 1.2:
			var clear := _open(ball.spot, far_.position + far_.mind.velocity() * 0.4, them); var room := _nearest(far_.position, 1 - team[r]).position.distance_to(far_.position)
			if o.length() > 1.5 and room > 1.5 and (clear < 0.5 or far_.position.distance_to(r.position) > 11.0): r.touch.ask("lob", 0.5, far_, hard); return
			if clear > 0.5: r.touch.ask("side", 0.45, far_, hard); return
	var t := s.run
	if t and t != r and not gk and not opening and not called and _held > 0.2 and t.state in READY and t.mind.velocity().x * s.dir > 1.5: # into his run, in front of him
		var gone := flat(t.position + t.mind.velocity() * 0.45); var at := gone; var most_way := -0.2; var k := flat(them.men[0].position) if them.men[0] else Vector2.INF
		for far: float in [2.0, 3.5, 5.0, 6.5, 8.0]: # how far in front of him: where nobody else is first
			var q := gone.move_toward(flat(s.run_to), far); var e := q - flat(r.position); if e.length() > 20.0 or (q.x - gone.x) * s.dir < 0.8 or absf(wrapf(atan2(e.x, e.y) - r.facing, -PI, PI)) > 1.5 or k.distance_to(q) < far + 0.5: continue
			var x := _nearest(up(q), 1 - team[r]); var w := minf(_race_to(ball.spot, up(q), 4.0, them), (flat(x.position + x.mind.velocity() * 0.4).distance_to(q) - far) / 5.4 + 0.25)
			if w > most_way: most_way = w; at = q
		if at != gone:
			r.touch.ask("side", 0.45, t, hard, up(at)); if r.touch.asked == "side": stats.through[team[r]] += 1; s.run_for = 3.0; s.run_to = up((at + (at - gone).normalized() * 4.0).clamp(Vector2(1.5 - L, 1.5 - B), Vector2(L - 1.5, B - 1.5)))
			return
	var wait_: float = 1.0 if opening or gk else [0.45 if d > 14.0 else 0.8, 1.0, 0.9][s.plan.ball] # short: one or two touches and on
	var mine_ := s.habit == "solo" and r == s.star; var off_ := s.habit == "break" and clock - s.got < 5.0 and not opening and not gk # they have just won it: away
	if not opening and not gk and (s.habit == "wall" or off_ or s.habit == "solo" and not mine_): wait_ *= 0.55
	if not called and (early or _held > (0.35 if hard else 1.0 if not opening else 0.9) * wait_ * (1.0 - (0.55 * _more(r) if not opening else 0.0))):
		var best: Runner = null; var most := 0.75 if hard or opening else 1.25 - 0.3 * _more(r) + (0.2 if d < 20.0 else 0.0) - (0.45 if s.plan.ball == 0 and d > 14.0 else 0.0) + (0.55 if mine_ and not hard else 0.0); if gk: most = 1.1 # so near his own goal only what is safe
		for m in s.men:
			if m == r or m == s.men[0] or m.state not in READY: continue
			var e := flat(m.position - r.position); var l := e.length(); if l < (3.5 if hard else 4.5): continue # to a man beside him is no pass
			var clear := _open(ball.spot, m.position + m.mind.velocity() * 0.4, them); if gk and clear < 0.6: continue # not through somebody, in front of his own goal
			if clear < maxf(0.4 * (0.7 if hard else 1.0), (0.8 if deep else 0.55) * _more(r)) or not opening and not gk and _race_to(ball.spot, m.position + m.mind.velocity() * 0.5, 5.0, them) < -0.35: continue # only what is really open
			var v: float = clear + 0.03 * e.x * s.dir + (0.14 if gk else 0.08) * minf(_nearest(m.position, 1 - team[r]).position.distance_to(m.position), 5.0) - 0.02 * absf(l - [6.5, 9.5, 13.0][s.plan.ball]) - (0.03 * maxf(l - 8.0, 0.0) if s.plan.ball == 0 else 0.0) - 0.12 * absf(wrapf(atan2(e.x, e.y) - r.facing, -PI, PI))
			if not gk and not opening: # the goal is that way: back is only for a man in trouble, and not at once to him who gave it
				var on := e.x * s.dir; v += [0.055, 0.035, 0.06][s.plan.ball] * clampf(on, 0.0, 8.0) - (0.02 if hard else 0.07) * clampf(-on, 0.0, 8.0) - (0.15 if m == _kicker and s.plan.ball != 0 else 0.0) + (0.012 * clampf(-on, 0.0, 5.0) if s.plan.ball == 0 and d > 14.0 else 0.0)
				match s.habit:
					"wall": if m == _kicker and on > -2.0: v += 0.5
					"solo": if m == s.star: v += 0.9
					"break": if off_ and on > 3.0: v += 0.3 + 0.05 * minf(on, 12.0)
					"wings":
						if d > 15.0 and absf(m.position.z) > 7.0 and on > -3.0: v += 0.5
						if d < 17.0 and absf(r.position.z) > 5.0 and absf(m.position.z) < 4.5 and l > 4.0: v += 0.9
			if v > most: most = v; best = m
		if best: r.touch.ask("side", randf_range(0.2, 0.5), best, hard); return
		if gk and _held > 0.8: r.touch.ask("lob", 0.7, _nearest(r.position + Vector3(15.0 * s.dir, 0, 0), team[r]), true); return # nobody free: long
		if deep and hard and _held > 0.9 - 0.5 * _more(r): # nobody free: away with it, to the man furthest up
			var up_: Runner = null; for m in s.men: if m != r and m != s.men[0] and (up_ == null or m.position.x * s.dir > up_.position.x * s.dir): up_ = m
			if up_ and up_.position.distance_to(r.position) > 7.0: r.touch.ask("lob", 0.6, up_, true); return
		if hard and not gk and _held > 1.2 - 0.8 * _more(r) and s.men[0].state in READY + ["gk_ready", "gk_side"] and r.position.distance_to(s.own.position) < 14.0 and _open(ball.spot, s.men[0].position, them) > 0.8 and s.keeper.me and not _past_him(team[r], s.men[0].position): r.touch.ask("side", 0.3, s.men[0], true); return # back to his goalkeeper
	if opening: r.want = Vector2.ZERO; return
	var go_ := clock - s.got < 3.0 or _more(r) > 0.0 and d < 20.0 # they have just won it, or a good man sees the goal: he goes. Else he has time and looks up
	var way := g.normalized(); if s.habit == "wings" and not hard and g.x * s.dir > 9.0 and r.position.x * s.dir > -12.0: way = (Vector2((L - 6.0) * s.dir, (B - 2.6) * (signf(r.position.z) if absf(r.position.z) > 1.0 else s.side)) - flat(r.position)).normalized() # along the line, until he can cross it
	var more := _more(r); if o.length() < 4.5 + 1.5 * more and o.dot(way) > -0.3: var side := way.orthogonal(); way += (-side if side.dot(o) > 0.0 else side) * smoothstep(4.5 + 1.5 * more, 1.2, o.length()) * (1.3 + 0.9 * more)
	if absf(r.position.z) > B - 2.0 and way.y * r.position.z > 0.0: way.y = -way.y * 0.4
	var mate: bool = one and led() and team[r] == 0 and not watched; var now := atan2(r.want.x, r.want.y) if r.want.length() > 0.2 else r.facing # he bends his run, so that the ball stays with him
	var most_ := 0.22 + 0.16 * more; if r.position.x * s.dir < 9.0 - L and sin(now) * s.dir < 0.3: most_ = PI; way = Vector2(0.45 * s.dir, signf(r.position.z) if absf(r.position.z) > 0.8 else signf(cos(now))).normalized() # facing his own goal, near it: round with it at once, and away to the side
	var bend := clampf(wrapf(atan2(way.x, way.y) - now, -PI, PI), -most_, most_); r.want = Vector2(sin(now + bend), cos(now + bend)) * (0.5 if called else 0.7 if mate and o.length() > 2.0 else 0.9 if go_ or o.length() < 2.2 or d < 12.0 else 0.6); r.sprint = not mate and go_ and o.length() > (3.2 if off_ else 5.0) - 2.4 * _more(r) and d > 10.0 - 3.0 * _more(r) and turned < 0.5 + 0.3 * _more(r)

# --- the thumb
## The ball is loose, or on its way to one of theirs, and runs where he can get to it: the thumb only has to point roughly there. He goes to where he meets it, and does not run past it.
func _help(dt: float) -> void:
	clearing = maxf(clearing - dt, 0.0); if not led() or watched or phase != "play" or opening or ball.held: clearing = 0.0; return
	var m: Runner = main.man; if clearing > 0.0 and m.ball == ball and m.touch.asked == "" and m.touch._then.is_empty() and m.state != "kick": clearing = 0.0; _away(m); return
	if not helps and clearing <= 0.0 or m.ball == ball or has(holder) or holder and team[holder] == 0 or m.state not in READY or m == sides[0].men[0]: return
	if (_kicker != m or _since > 0.5) and (not laws or laws.first != m) and ball.spot.y < 0.6 and ball.vel.length() > 1.2: # it goes past within a leg's reach of him, and nobody is at it sooner: he puts a foot out
		var o := flat(ball.spot - m.mind.pos); var u := flat(ball.vel - m.mind.velocity()); var near := clampf(-o.dot(u) / maxf(u.length_squared(), 0.01), 0.0, 0.34); var him := _nearest(ball.spot, 1)
		if near > 0.07 and (o + u * near).length() < 1.05 and ball.vel.length() < 14.0 and (him == null or flat(him.position - ball.spot).length() > minf(o.length(), 1.2) - 0.1): helped += 1; _own(m, true); return
	var st := m.want; if clearing <= 0.0 and (main._stick < 0 or st.length() < 0.12): return
	var road := ball.flight(84); var from := flat(m.mind.pos) + flat(m.mind.velocity()) * 0.12; var d := Vector2.ZERO; var t := -1.0
	for i in range(0, 84, 3):
		if road[i].y > 1.3: continue
		d = flat(road[i]) - from; if maxf(d.length() - 0.45, 0.0) / 5.6 + 0.08 <= i * Mover.TICK or i == 81 and ball.vel.length() < 2.0: t = i * Mover.TICK; break
	if t < 0.0: return
	d = flat(ball.flight(maxi(int(t * 60.0), 1))[-1]) - flat(m.position); var l := d.length(); if l > (9.0 if clearing > 0.0 else 7.0): return
	if clearing <= 0.0 and absf(st.angle_to(d)) > (2.0 if l < 1.6 else 1.2): return # he means to go somewhere else
	helped += 1; if l > 0.3: m.want = d / l * clampf(0.45 + l * 0.3, 0.5, 1.0); m.sprint = m.sprint or l > 2.5
var helped := 0
var helps := true ## off only for the checks
## In his own third SHOOT is a clearance: high and far, to the man furthest up if there is one.
func deep(r: Runner) -> bool: return r.position.x * of(r).dir < -L * 0.36 and not (laws and laws.takes(r))
func _away(r: Runner) -> void:
	var s := of(r); var up_: Runner = null; for q in s.men: if q != r and q != s.men[0] and (up_ == null or q.position.x * s.dir > up_.position.x * s.dir): up_ = q
	if up_ and (up_.position.x - r.position.x) * s.dir > 9.0: r.touch.ask("lob", 0.85, up_, true); return
	var w := Vector2(s.dir, signf(r.position.z) * 0.45); if r.want.length() > 0.12 and r.want.x * s.dir > 0.2: w = r.want
	r.touch.ask("lob", 1.0, null, true, atan2(w.x, w.y))
## CLEAR without the ball: he goes for it, puts his foot in if it is at somebody's feet, and boots it away as soon as he has it.
func clear_() -> void:
	clearing = 1.6; var m: Runner = main.man; if holder and team[holder] == 1 and flat(ball.spot - m.position).length() < 1.6 and sides[0].duel._rest <= 0.0: tackle(false); sides[0].duel._rest = 0.7
func _pick() -> void:
	if one: return
	var s := sides[0]; if holder and team[holder] == 0:
		if holder != main.man: _lead(holder)
		return
	var m: Runner = main.man; if _picked < 0.7 or m.state not in READY and m.state != "kick": return
	var at := ball.spot + ball.vel * 0.3; var best := s.press if s.press and holder else _nearest(at, 0); if best == null or best == m: return
	var on: bool = main._stick >= 0 and not blind and m.want.length() > 0.3 and m.want.normalized().dot(flat(at - m.position).normalized()) > 0.6 # his owner is on the way to the ball with this one: he is not taken from him for a little
	if m.position.distance_to(at) > best.position.distance_to(at) + (2.0 if main._stick < 0 else 6.0 if on else 3.5): _lead(best)

func _lead(r: Runner) -> void:
	var m: Runner = main.man; if r == m: return
	main.man = r; r.want = m.want if main._stick >= 0 or main.driven else Vector2.ZERO; r.sprint = m.sprint; m.sprint = false; m.want = Vector2.ZERO; _picked = 0.0; main._said = r.touch.grades
	blind = main._stick >= 0 and not main.driven and r.ball != ball and r != sides[0].men[0]; _push = main._thumb; if blind: r.want = Vector2.ZERO; r.sprint = false
## The thumb was still pushing for the man before: that way is not meant for this one, who stands somewhere else. He plays by himself until the thumb moves, or has clearly stayed where it is.
const MEANT := 1.1 ## seconds
var blind := false
var _push := Vector2.ZERO
var _first := Vector2.ZERO ## where the thumb was when the ball was played to him
var _gone := 0
var _deaf := 0 ## until when a ball he was sent away from is not given to him again
func _hears() -> void:
	for r in men:
		if r.lets: r.lets = false; if holder == r and r.touch.coming: _drop(); _deaf = _n + 50
	var m: Runner = main.man; var t: Vector2 = main._thumb
	if main._stick < 0 or blind or not led(): m.says = false; _first = t; return
	if holder != m or not m.touch.coming: # for a moment nobody may have it, while it is given to him again
		if holder == m and not watched: _runs_off(m, t)
		_gone += 1; if _gone > 12 or has(holder): m.says = false; _first = t
		return
	_gone = 0
	if t.length() > 0.3 and (_first.length() < 0.12 or absf(t.angle_to(_first)) > 0.9): m.says = _first.length() > 0.12 or m.says; _first = _first if _first.length() > 0.12 else t
	elif not m.says and _first.length() < 0.12: _first = t
## It is his by name, but it rolls away from him quicker than he can catch it, and his owner pulls him the other way: he does not run after it into the boards.
func _runs_off(m: Runner, t: Vector2) -> void:
	var w := t.rotated(main._view_turn()); var o := flat(ball.spot - m.position)
	if t.length() < 0.3 or o.length() < 0.8 or ball.held or m.state == "kick" or m.touch.asked != "" or absf(w.angle_to(o)) < 1.9 or flat(ball.vel).dot(o) < 2.0 * o.length(): return
	if m.touch.count > _had_it and o.length() < 1.7: return # he has pushed it on himself, and it is a step away
	var road := ball.flight(32); var v := maxf(m.pace, 3.0)
	for i in range(0, 32, 4): if flat(road[i] - m.position).length() - 0.5 <= v * i * Mover.TICK: return
	_drop(); _deaf = _n + 50
func _sees() -> void:
	if not blind: return
	var t: Vector2 = main._thumb; var m: Runner = main.man
	if main._stick < 0 or m.ball == ball or _picked > MEANT and _picked < 9.0 or t.length() > 0.12 and (_push.length() < 0.12 or absf(t.angle_to(_push)) > 0.45): blind = false

## One man for the whole match, or whoever has the ball.
## SHOOT without the ball, when he is the goalkeeper: he throws himself the way the thumb points.
func dive_() -> void: var k := sides[0].keeper; k.dive(main._thumb.rotated(main._view_turn()) if main._stick >= 0 or main.driven else Vector2.ZERO)
func choose() -> void: one = not one; main.say("YOU ARE ONE PLAYER" if one else "YOU LEAD THE TEAM")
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
func aim(way: Vector2, from: Runner = null, safe := false) -> Runner:
	var m: Runner = from if from else main.man; var best: Runner = null; var least := 9.0
	for r in sides[0].men:
		if r == m or r.state not in READY + (["gk_ready", "gk_side"] if r == sides[0].men[0] else []): continue
		if safe and not _fit(r, sides[0]): continue
		var e := flat(r.position + r.mind.velocity() * 0.4 - m.position); var l := e.length(); if l < 2.5: continue
		var a := absf(way.angle_to(e)); var c := a + l * 0.012 + 0.7 * (1.0 - _open(ball.spot, r.position + r.mind.velocity() * 0.4, sides[1])) + 1.2 * maxf(a - 0.9, 0.0) + (0.3 if r == sides[0].men[0] else 0.0); if c < least: least = c; best = r
	if best == null and safe: return null
	if best == null: # nobody is ready this moment: then the one nearest that way who is on his feet, never into the void
		for r in sides[0].men: if r != m and r != sides[0].men[0] and r.state != "slide": var a := absf(way.angle_to(flat(r.position - m.position))); if a < least: least = a; best = r
	return best

## The keys with the ball in his goalkeeper's hands: PASS throws it to the man he looks at, CROSS and SHOOT kick it long.
func order(what: String) -> void:
	var k := sides[0].keeper; if k._send != "": return
	k.order = "long" if what in ["LOB", "SHOOT"] else "throw"; k.ahead = Vector3.INF; var to: Runner = sides[0].sent
	if what == "THROUGH" and to: var p := to.position + to.mind.velocity() * 0.4 + Vector3(5.5 * sides[0].dir, 0, 0); p.x = clampf(p.x * sides[0].dir, -L + 2.0, L - 2.5) * sides[0].dir; k.ahead = p # in front of him, to run on to
	if what == "SHOOT": for r in sides[0].men: if r != k.me and r.position.x * sides[0].dir > s_x(): sides[0].sent = r # as far as he can
	if k.order == "long" and main._stick < 0: for r in sides[0].men: if r != k.me and r.position.x * sides[0].dir > s_x(): sides[0].sent = r
func s_x() -> float: return sides[0].sent.position.x * sides[0].dir if sides[0].sent else -99.0

## THROUGH: for whom, and where in front of him? The way the thumb points counts, how long the key was held says how far; of what is left, where nobody else is first. [who, where]
func _gap(m: Runner, way: Vector2, p: float) -> Array:
	var s := sides[0]; var them := sides[1]; var most := -9.0; var got := []; var k := flat(them.men[0].position)
	for r in s.men:
		if r == m or r == s.men[0] or r.state not in READY: continue
		var gone := flat(r.position + r.mind.velocity() * 0.45)
		for turn: float in [-0.9, -0.45, 0.0, 0.45, 0.9]:
			for far: float in [2.0, 3.5, 5.0, 6.5]:
				var q := gone + Vector2(s.dir, 0).rotated(turn) * far; if absf(q.x) > L - 2.0 or absf(q.y) > B - 1.2: continue
				var e := q - flat(ball.spot); if e.length() < 3.0 or e.length() > 22.0 or k.distance_to(q) < far + 0.5: continue
				var a := absf(way.angle_to(e)); if a > 1.0: continue
				var x := _nearest(up(q), 1); var w := minf(minf(_race_to(ball.spot, up(q), 4.0, them), (flat(x.position + x.mind.velocity() * 0.4).distance_to(q) - far) / 5.4 + 0.25), 0.3)
				w += -0.5 * a - 0.05 * absf(far - (2.0 + 4.5 * clampf(p, 0.0, 1.0))); if w > most: most = w; got = [r, q]
	return got

func kick(kind: String, p: float, rush: bool, blast := false) -> void:
	var m: Runner = main.man; if m.ball != ball: return
	if waits: _early = [kind, p, rush, blast]; return # as soon as the whistle goes
	if kind == "hard" and deep(m) and not opening: _away(m); return
	var st: Vector2 = laws.aim if laws and laws.takes(m) else m.want; if laws and laws.takes(m) and laws.shot(): kind = "hard"
	var way: Vector2 = st if st.length() > 0.12 else Vector2(sin(m.facing), cos(m.facing)); var s := sides[0]
	if kind == "lob" and st.length() <= 0.12 and m.position.x * s.dir > 4.0: way = flat(s.goal.position - Vector3(4.0 * s.dir, 0, 0) - m.position) # from the side, with no way given: into the middle
	if kind == "through": # not to his feet but in front of him, for him to run on to
		var to := aim(way); if to == null: m.touch.ask("side", p, null, rush); return
		var best := _gap(m, way, p); if best.is_empty(): m.touch.ask("side", p, to, rush); return # no room in front of anybody: to his feet
		var on: Runner = best[0]; var at: Vector2 = best[1]; m.touch.ask("side", p, on, rush, up(at))
		if m.touch.asked == "side": stats.through[0] += 1; s.run = on; s.run_for = 3.0; s.run_to = up((at + (at - flat(on.position)).normalized() * 3.0).clamp(Vector2(1.5 - L, 1.5 - B), Vector2(L - 1.5, B - 1.5))) # and he goes
		return
	if kind != "hard": m.touch.ask(kind, p, aim(way), rush); return
	var g := sides[0].goal.position; var e := flat(g - m.position); if st.length() <= 0.12 or absf(way.angle_to(e)) > 1.2: way = e # SHOOT is at goal
	var x := maxf(e.x * s.dir, 0.5); var z := clampf(m.position.z + way.y / maxf(way.x * s.dir, 0.1) * x, -Goal.W, Goal.W); var gap := signf(-sides[1].men[0].position.z + 0.001)
	z = (signf(z) if absf(z) > Goal.W * 0.55 else gap) * (Goal.W - 0.35); m.touch.ask("hard", p, null, rush, atan2(x * s.dir, z - m.position.z)); if m.touch.asked == "hard": m.touch.goal_at = Vector3(g.x, 0, z)
	if flair.ready(0) and m.touch.asked == "hard" and e.length() < Flair.FAR: m.touch.show_off(m.able.shot, Vector3(g.x, 0, z))
	elif blast: m.touch.drive()
