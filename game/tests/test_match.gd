extends SceneTree
## godot --headless --path game -s tests/test_match.gd [-- seed]    A simulated pair of thumbs plays the real match scene for three minutes.
var failed := 0
var g: Node
func check(ok: bool, label: String) -> void:
	print("PASS " if ok else "FAIL ", label)
	if not ok: failed += 1
func touch(i: int, p: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new(); e.index = i; e.position = p; e.pressed = down; g.hud._input(e)
func drag(i: int, p: Vector2) -> void:
	var e := InputEventScreenDrag.new(); e.index = i; e.position = p; g.hud._input(e)
func _init() -> void: _run()
func _run() -> void:
	await process_frame
	g = (load("res://main.tscn") as PackedScene).instantiate(); root.add_child(g); g.set_physics_process(false); g.set_process(false); await process_frame; await process_frame
	var a := OS.get_cmdline_user_args(); g.new_match(true, int(a[0]) if a.size() > 0 else 5); var h: Control = g.hud; var left := Vector2(260, h.size.y - 220); touch(0, left, true)
	var n := {shots = 0, passes = 0, reached = 0, switched = 0, asked = 0, mine = 0.0, keeper = 0, pieces = {}, far = 0.0, fast = 0.0, low = 9.0, dead = 0.0, waiting = 0.0, lost = 0.0}; var acts := {}; var wait := 0; var was_mine := false; var held := -1; var let := 0; var asked_by: Object = null; var asked_at := -999; var sliding := -999; var before: Object = null; var was := ""; var steps := 0
	for f in 180 * 60:
		var me = g.me; var on: bool = g.owner_of_ball == me and me != null; var to: Vector3 = g.sim.pos - me.position; to.y = 0.0; var goal := Vector3(52.5, 0, 34) - (me.position as Vector3)
		var way: Vector3 = goal if on else to + (Vector3(-1.5, 0, 0) if g.owner_of_ball and g.owner_of_ball.side == 1 else Vector3.ZERO); way = way.normalized(); drag(0, left + Vector2(way.x, way.z) * 110.0)
		touch(1, h.spot("east"), true) if f % 240 == 0 else null
		if f % 240 == 120: touch(1, h.spot("east"), false)
		if held >= 0 and f >= let: touch(2, h.spot(["south", "west", "north"][held]), false); held = -1
		if wait <= 0 and held < 0:
			if on and goal.length() < 24.0: held = 1; let = f + 16; wait = 60; n.shots += 1; touch(2, h.spot("west"), true)
			elif on and (f % 45 == 0 or g.set_piece != ""): held = 0; let = f + 6; wait = 50; n.passes += 1; asked_by = me; asked_at = f; touch(2, h.spot("south"), true)
			elif not on and not h.attacking and to.length() < 3.0 and f % 30 == 0: held = 1; let = f + 3; wait = 90; sliding = f; touch(2, h.spot("west"), true)
			elif not on and not h.attacking and to.length() > 16.0: held = 2; let = f + 3; wait = 60; before = me if g.set_piece == "" else null; n.asked += int(before != null); touch(2, h.spot("north"), true)
		wait -= 1; h._process(1 / 60.0); g._physics_process(1 / 60.0); g._sync(); g._camera(0.08); steps += 1
		if wait == 50 and before: # presses in open play only, judged once, a sixth of a second later
			if g.set_piece != "": n.asked -= 1
			elif before != g.me: n.switched += 1
			before = null
		if asked_by and f - asked_at < 240 and g.owner_of_ball and g.owner_of_ball.side == 0 and g.owner_of_ball != asked_by: n.reached += 1; asked_by = null
		if g.owner_of_ball == g.me: n.mine += 1 / 60.0
		if g.set_piece != was and g.set_piece != "": n.pieces[g.set_piece] = n.pieces.get(g.set_piece, 0) + 1
		was = g.set_piece; n.dead += float(g.set_piece != "") / 60.0; n.waiting += float(g.s[10] > 0.5) / 60.0; n.far = maxf(n.far, absf(g.sim.pos.x)); n.lost += float(g.sim.pos.is_finite() == false)
		for i in 22:
			var at := 24 + i * 104; var k := int(g.s[at + 5])
			if int(g.s[at + 6]) < 2 and not (acts.get(i, -1) == k): n[str(k)] = n.get(str(k), 0) + 1; n.keeper += int(i % 11 == 0 and k in [9, 10])
			if int(g.s[at + 6]) < 2: acts[i] = k
			if g.squad[i].pace < 12.0: n.fast = maxf(n.fast, g.squad[i].pace)
		if f % 20 == 0:
			for p in g.squad: n.low = minf(n.low, minf(minf(p.bone("foot_L").y, p.bone("foot_R").y), p.bone("hips").y))
	print(n, " score ", g.score, " clock ", g.clock)
	check(n.lost == 0.0, "nothing goes missing"); check(n.fast > 7.0 and n.fast < 9.9, "top speed %.1f m/s" % n.fast); check(n.low > -0.03, "nobody sinks into the grass: lowest joint %.2f m" % n.low)
	check(n.mine > 8.0, "you have the ball %.0f s of 180" % n.mine); check(n.passes > 0 and n.reached >= n.passes * 0.4, "passes reach a team mate: %d of %d" % [n.reached, n.passes])
	check(n.get("13", 0) > 0, "Slide makes him slide: %d" % n.get("13", 0)); check(n.switched >= n.asked * 0.9, "Switch changes player: %d of %d" % [n.switched, n.asked]); check(n.get("8", 0) > 0 or n.shots == 0, "Shoot shoots: %d of %d" % [n.get("8", 0), n.shots]); check(g.clock > 1800.0, "the clock runs: %d min" % (g.clock / 60.0))
	g.free(); quit(1 if failed else 0)
