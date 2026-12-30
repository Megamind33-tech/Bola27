class_name Cross extends RefCounted
## High balls: the team mate fetches a ball from the pile, looks up and plays it high to the other man, who has his back to the goal.
## He takes it down on his thigh, or, if he is told to shoot, goes for the bicycle kick.
const HERE := Vector3(41, 0, 0)
const THERE := Vector3(26.5, 0, -3.5)
var main
var _wait := 1.0
var _turns := 0
var _said := false ## he has already made up his mind about the ball that is coming

func _init(m) -> void: main = m

static func _flat(v: Vector3) -> Vector2: return Vector2(v.x, v.z)
static func ready(r: Runner) -> bool: return r.state in ["idle", "rest", "move", "turn", "run_stop"]

func _to(r: Runner, p: Vector3, near := 0.9, most := 0.6) -> bool: # goes there; true when he is
	var d := _flat(p - r.position); if d.length() < near: return true
	r.want = d.normalized() * clampf(d.length() * 0.3, 0.35, most); return false

func _turn(r: Runner, p: Vector3) -> void:
	var d := _flat(p - r.position); if absf(wrapf(atan2(d.x, d.y) - r.facing, -PI, PI)) > (0.35 if r.state == "turn" else 0.7): r.want = d.normalized() * 0.2

func feed(dt: float) -> void: # the man who plays them in
	var me: Runner = main.mate; var man: Runner = main.man; var tc := me.touch; me.mind.still = 0.0; me.want = Vector2.ZERO
	if me.state == "kick" or tc.asked != "" or tc.coming or tc.passed: return
	var to := _flat(man.position - me.position); var held: bool = man.ball != null and (man.touch.mine() or man.touch.coming)
	if me.ball and tc.mine():
		_wait -= dt; var off := absf(wrapf(atan2(to.x, to.y) - me.facing, -PI, PI))
		if off > 0.6 or to.length() > 19.0: me.want = to.normalized() * 0.4; return
		var look := absf(wrapf(atan2(-to.x, -to.y) - man.facing, -PI, PI)) # he waits until the other man looks up and stands, but not for ever
		if _wait <= 0.0 and ready(man) and man.position.x > 28.0 and (look < 0.75 and man.pace < 0.8 and man.state != "turn" or _wait < -5.0 and look < 1.6 and man.pace < 3.0): tc.ask("lob", randf_range(0.2, 0.4), man); _wait = randf_range(0.5, 1.1)
		return
	if held or man.state == "bike" and man.mind.run_up > 0: _turn(me, man.position); return
	var best := 99.0; var b: Ball = null
	for x: Ball in main.balls:
		if x != man.ball and x.vel.length() < 0.5 and x.spot.x < 36.0 and x.visible and me.position.distance_to(x.spot) < best: best = me.position.distance_to(x.spot); b = x
	if b == null: _to(me, THERE); return
	if best < 1.3:
		main.ball = b; me.ball = b; tc.reset(); main._free = 0.0; return
	_to(me, b.spot)

func meet(_dt: float) -> void: # the other man, while no thumb leads him
	var me: Runner = main.man; var mate: Runner = main.mate; var tc := me.touch; me.want = Vector2.ZERO; me.sprint = false; me.mind.still = 0.0
	if me.ball and tc.coming:
		if tc.high and not _said:
			_said = true; _turns += 1
			if _turns % 4 == 0: main._kick("hard", randf_range(0.4, 0.8))
			elif _turns % 4 == 2: main._kick("side", 0.4)
		return
	_said = false
	if me.ball and tc.mine():
		if tc.asked != "" or not ready(me): return
		var d := _flat(mate.position - me.position); if absf(wrapf(atan2(d.x, d.y) - me.facing, -PI, PI)) > 0.8: me.want = d.normalized() * 0.4
		elif ready(mate) and mate.ball == null: tc.ask("side", 0.3, mate)
		return
	if ready(me) and (mate.touch.asked != "" or mate.state == "kick" or mate.touch.passed or _to(me, HERE, 0.9 if me.state == "move" else 2.4)): _turn(me, mate.position) # it is about to be played: he stands
