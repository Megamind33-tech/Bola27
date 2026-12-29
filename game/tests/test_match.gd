extends SceneTree
## godot --headless --path game -s tests/test_match.gd    Plays the real match scene with simulated fingers.
var failed := 0
var g: Node
func check(ok: bool, label: String) -> void:
	print("PASS " if ok else "FAIL ", label); if not ok: failed += 1
func touch(i: int, p: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new(); e.index = i; e.position = p; e.pressed = down; g.hud._input(e)
func drag(i: int, p: Vector2) -> void:
	var e := InputEventScreenDrag.new(); e.index = i; e.position = p; g.hud._input(e)
func run(s: float) -> void: for i in int(s * 60): g._physics_process(1.0 / 60.0); g._camera(0.08)
func away(x: float) -> void: for p in g.squad: if p.side == 1: p.position = Vector3(x, 0, 6 + 2 * p.slot); p.diving = 0.0
func _init() -> void: _run()
func _run() -> void:
	await process_frame
	g = (load("res://main.tscn") as PackedScene).instantiate(); root.add_child(g); g.set_physics_process(false); g.set_process(false); await process_frame; await process_frame
	var h: Control = g.hud; g.dice.seed = 1; check(h.size.x > 1000, "display fills the screen: %s" % h.size); away(-45)
	var left := Vector2(260, h.size.y - 220)
	touch(0, left, true); drag(0, left + Vector2(110, 0)); run(1.0)
	check(g.me.position.x > 2.0, "stick right runs right: x %.1f" % g.me.position.x); check(absf(g.me.pace - 5.2) < 0.3, "running pace %.2f m/s" % g.me.pace)
	var d: float = (g.sim.pos - g.me.position).length(); check(d < 1.3 and g.owner_of_ball == g.me, "the ball stays at his feet: %.2f m" % d)
	touch(1, h.spot("east"), true); run(1.0); check(g.me.pace > 6.4, "sprint with a second finger: %.2f m/s" % g.me.pace); touch(1, h.spot("east"), false); check(h.stick.x > 0.8, "stick still held after sprint is let go")
	for n in ["pass", "shot"]:
		g.restart(0, Vector3(30, 0, 34)); away(-45); run(0.3); var by = g.me; if n == "pass": touch(1, h.spot("south"), true); touch(1, h.spot("south"), false)
		else: g.shoot(g.me, 0.3, 0.0)
		check(by.busy, n + " starts a strike"); var pre: Vector3
		while not g._strike.is_empty(): pre = g._strike.at; g._physics_process(1.0 / 60.0)
		var toe: Vector3 = by.body.global_transform * by.body.get_bone_global_pose(by.body.find_bone("toe.R") if by.body.find_bone("toe.R") >= 0 else by.body.find_bone("toe_R")).origin
		var gap := Vector2(toe.x - pre.x, toe.z - pre.z).length(); check(gap < 0.30, n + ": the foot is on the ball at contact: %.2f m" % gap)
		if n == "pass": touch(0, left, false); run(2.5); check(g.me != by and g.owner_of_ball == g.me, "the pass reaches a team mate, who you now control")
	for c in [[36.0, 0.1, 0.0, true], [30.0, 0.8, 0.8, true], [24.0, 0.5, -0.8, true], [34.0, 1.0, 0.0, false]]:
		g.score = [0, 0]; g.restart(0, Vector3(c[0], 0, 34)); away(-45); g.shoot(g.me, c[1], c[2]); run(2.0); check((g.score[0] == 1) == c[3], "from %d m, power %.1f, aim %.1f: %s" % [52 - c[0], c[1], c[2], "goal" if c[3] else "over the bar"])
	g.score = [0, 0]; g.restart(0, Vector3(36, 0, 34)); away(-45); touch(2, h.spot("west"), true)
	for i in 24: h._process(1.0 / 60.0)
	check(is_equal_approx(h.power, 0.001 + 24 / 54.0) or h.power > 0.4, "holding Shoot builds power: %.2f" % h.power)
	touch(2, h.spot("west"), false); check(g._strike.size() > 0, "letting go of Shoot strikes"); run(0.32); var v: float = g.sim.vel.length(); check(v > 18 and v < 32, "shot speed %.1f m/s" % v); run(1.4)
	check(g.score == [1, 0], "a straight shot from 16 m scores: %s" % [g.score]); check(g.sim.pos.x < 54.9, "the net holds the ball: x %.2f" % g.sim.pos.x); check(g._hero == g._scorer and g._hero.side == 0, "the scorer is picked for the close-up"); run(1.0); check(g._hero_on and not g.hud.visible, "camera cuts to the scorer"); run(0.8); check(g._hero._mood.shout > 0.6, "the scorer shouts: %.2f" % g._hero._mood.shout); run(1.7); check(g._hero._mood.smile > 0.6 and g._hero._mood.shout < 0.1, "then grins: %.2f" % g._hero._mood.smile); run(1.5); check(not g._hero_on and g.hud.visible and g.squad.all(func(p): return p.visible), "and back to the match, everyone in view"); check(g.owner_of_ball != null and g.owner_of_ball.side == 1 and g.banner == "", "the side that conceded kicks off")
	check(not h.attacking, "buttons change to defending")
	var one = g.me; touch(1, h.spot("north"), true); touch(1, h.spot("north"), false); check(g.me != one and g.me.side == 0, "Switch changes player")
	var foe = g.owner_of_ball; g.set_piece = ""; foe.think = 99.0; g._hold = 0.0; g.me.position = Vector3(g.sim.pos.x, 0, g.sim.pos.z) + foe.facing * 0.9; g.me.cool = 0.0; g.hud.attacking = false; touch(1, h.spot("west"), true); touch(1, h.spot("west"), false); run(0.9)
	check(g.owner_of_ball == g.me, "Tackle wins the ball")
	# every player is his own man, and a kick depends on how it is asked for and in what state
	var T = load("res://scripts/talent.gd"); check(g.squad[8].swift() > g.squad[2].swift() * 1.02, "the winger is quicker than the stopper"); check(T.spread(80, 0, 0, 0, 0) < T.spread(60, 0, 0, 0, 0) and T.spread(80, 0, 0, 0, 0) * 4.0 < T.spread(80, 3.0, 1, 1, 1), "facing away, hurried and tired he is far less accurate")
	for c in [["south", 0.05, Vector2.ZERO, 0], ["south", 0.4, Vector2(0, -1), 1], ["north", 0.3, Vector2(0, -1), 1], ["west", 0.4, Vector2.ZERO, 0], ["west", 0.3, Vector2(0, -1), 1]]:
		g.restart(0, Vector3(33, 0, 34)); g.set_piece = ""; away(-45); h.stick = Vector2(1, 0); h.attacking = true; g._release(c[0], c[1], c[2]); h.stick = Vector2.ZERO; run(0.32); var top := 0.0
		for i in 60: g._physics_process(1.0 / 60.0); top = maxf(top, g.sim.pos.y)
		check((top > 2.4) == (c[3] == 1), "%s held %.2f%s: ball rises to %.1f m" % [c[0], c[1], " and flicked up" if c[3] else "", top])
	g.restart(0, Vector3(20, 0, 34)); g.set_piece = ""; away(-45); h.attacking = true; g.owner_of_ball = null; g.me = g.squad[9]; g.squad[9].position = Vector3(30, 0, 34); g._target = g.me; g._last = 0; g.sim.pos = Vector3(24, 0.11, 34); g.sim.strike(Vector3(8, 0, 0), Vector3.ZERO); g.sim.rolling = true; g._release("west", 0.4, Vector2.ZERO); var took := -1; var hit := -1
	for i in 120:
		g._physics_process(1.0 / 60.0)
		if took < 0 and g.owner_of_ball == g.squad[9]: took = i
		if hit < 0 and g._shot_by == 0: hit = i
	check(took >= 0 and hit - took < 24, "asked for early, the shot is struck first time: %d frames after the ball arrives" % (hit - took))
	g._reset = 0.0; g.sim.pos = Vector3(0, 0.11, 34)
	var ends := [g.post(g.squad[9]).x]; g.set_mind(0, 1); ends.append(g.post(g.squad[9]).x); g.set_mind(0, -1); ends.append(g.post(g.squad[9]).x); g.set_mind(0, 0); check(ends[1] > ends[0] and ends[2] < ends[0], "Attack pushes the side up, Defend drops it back")
	g.me.stamina = 1.0; h._time = 5.0; h._last_dash = -9.0; for i in 2: touch(3, h.spot("east"), true); touch(3, h.spot("east"), false)
	check(g.me.burst > 0.0, "two taps on Dash give a burst")
	check(g.squad.size() == 22 and g.squad[0].slot == 0 and g.squad[11].side == 1, "eleven a side")
	var saved := 0; var dived := 0
	for i in 12:
		g.score = [0, 0]; g.restart(0, Vector3(33, 0, 34)); g.squad[11].position = Vector3(51.5, 0, 34); g.squad[11].think = 0.0; g.squad[11].diving = 0.0
		for q in g.squad: if q.side == 1 and q.slot > 0: q.position = Vector3(-40, 0, 4 + 5 * q.slot)
		g.shoot(g.me, 0.25, [-0.7, 0.0, 0.7][i % 3]); var d2 := false
		for k in 90: g._physics_process(1.0 / 60.0); d2 = d2 or g.squad[11].diving > 0.0
		dived += int(d2); saved += int(g.score[0] == 0)
	check(dived >= 4, "the keeper dives: %d of 12" % dived); check(saved >= 3 and saved <= 11, "he saves some and concedes some: %d of 12" % saved)
	g.owner_of_ball = null; g._strike = {}; away(-45); g.sim.pos = Vector3(48, 1.0, 37.72); g.sim.strike(Vector3(20, 1, 0), Vector3.ZERO); g._free = 9.0; var back := false
	for i in 30: g._physics_process(1.0 / 60.0); back = back or g.sim.vel.x < -2.0
	check(back, "a shot against the post comes back out")
	g.owner_of_ball = null; g._strike = {}; g._last = 0; g._reset = 0.0; g.sim.pos = Vector3(10, 0.2, 69); run(1.2); check(g._last == 1 and g._reset <= 0.0, "out of play goes to the other side")
	g.score = [0, 0]; g.kick_off(1); touch(0, left, false); var bad := false; var shots := 0
	for i in 60 * 120:
		g._physics_process(1.0 / 60.0); if not g.sim.pos.is_finite() or absf(g.sim.pos.x) > 70: bad = true
		if g._shot_by == 1: shots += 1
	check(not bad, "two minutes of play stay sane, score %s" % [g.score]); check(shots > 0, "the other side attacks and shoots")
	g._pause(); check(paused and g.menu.visible, "pause opens the menu"); g._swap_light(); await process_frame; check(not g.stage.night, "day and night switch"); g.show_view("Close"); g._pause(); check(not paused, "resume")
	quit(failed)
