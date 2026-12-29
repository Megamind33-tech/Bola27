extends SceneTree
## godot --headless --path game -s tests/test_rules.gd    Tackles, switching, throw-ins, corners, goal kicks, headers and the keeper.
var failed := 0
var g: Node
func check(ok: bool, label: String) -> void:
	print("PASS " if ok else "FAIL ", label); if not ok: failed += 1
func run(s: float) -> void: for i in int(s * 60): g._physics_process(1.0 / 60.0); g._camera(0.08)
func far(but := []) -> void: for p in g.squad: if p not in but: p.position = Vector3(-40 if p.side == 0 else 44, 0, 3 + 5 * p.slot); p.cool = 0.0
func _init() -> void: _run()
func _run() -> void:
	await process_frame
	g = (load("res://main.tscn") as PackedScene).instantiate(); root.add_child(g); g.set_physics_process(false); g.set_process(false); await process_frame; await process_frame; g.dice.seed = 2
	var a = g.squad[9]; var b = g.squad[11 + 4]; var won := 0; var back := 0; var fouls := 0; var kept := 0
	for i in 20: # head on, then from behind
		for from_behind in [false, true]:
			g.restart(1, Vector3(0, 0, 34)); far([a, b]); b.position = Vector3(0, 0, 34); g.take(b); b.think = 99.0; b.turn_to(Vector3(-1, 0, 0), 1.0); b.pace = 0.0; g._hold = 0.0; g.me = a
			a.position = Vector3(1.25 if from_behind else -1.5, 0, 34); a.pace = 0.0; a.cool = 0.0; g.tackle(a)
			for k in 24: g._duel(1.0 / 60.0); a.move(Vector3.ZERO, 1.0 / 60.0); if g.owner_of_ball == b: g._dribble(1.0 / 60.0)
			if from_behind: back += int(g.owner_of_ball != b and g._reset <= 0.0); fouls += int(g._reset > 0.0)
			else: won += int(g.owner_of_ball != b and g._reset <= 0.0); kept += int(g.owner_of_ball == b)
	check(won >= 15, "a standing tackle from the front wins the ball: %d of 20" % won); check(back == 0, "nobody takes it through a man's back: %d of 20, fouls %d" % [back, fouls])
	g.restart(1, Vector3(0, 0, 34)); far([a, b]); b.position = Vector3(0, 0, 34); g.take(b); b.think = 99.0; b.turn_to(Vector3(-1, 0, 0), 1.0); g._hold = 0.0; a.position = Vector3(-4, 0, 34); a.turn_to(Vector3(1, 0, 0), 1.0); g.me = a; g.tackle(a, true); check(a.doing == "slide", "a sliding tackle goes to ground")
	for k in 40: g._duel(1.0 / 60.0); a.move(Vector3.ZERO, 1.0 / 60.0); if g.owner_of_ball == b: g._dribble(1.0 / 60.0)
	check(g.owner_of_ball != b, "and reaches the ball from 4 m")
	# a runner chased from behind keeps the ball
	g.restart(0, Vector3(-10, 0, 34)); g.set_piece = ""; far([a, b]); a.position = Vector3(-10, 0, 34); g.take(a); b.position = Vector3(-11.5, 0, 34); g.hud._finger = {0: "stick", 1: "east"}; g.hud.stick = Vector2(1, 0); g._look_at = a.position; var held := true
	for i in 150: g._physics_process(1.0 / 60.0); g._camera(0.08); held = held and g.owner_of_ball == a
	check(held, "sprinting away from a chaser he keeps the ball, now at x %.0f" % a.position.x); g.hud._finger = {}; g.hud.stick = Vector2.ZERO
	# switching: best placed defender without pressing anything
	g.restart(1, Vector3(-10, 0, 20)); g.set_piece = ""; g.me = g.squad[7]; g.squad[7].position = Vector3(20, 0, 60); g._wait_switch = 0.0; var c = g.squad[11 + 9]; c.position = Vector3(-10, 0, 20); g.take(c); run(0.1); check(g.me != g.squad[7] and g._worth(g.me) < g._worth(g._best_defender()) + 0.31, "you are moved to the man best placed to defend: %s, %.0f m away" % [g.me.pname, (g.me.position - g.sim.pos).length()])
	var was = g.me; var nx = g.next_up; g._press("north"); check(g.me == nx and g.me != was, "Switch gives the marked next man")
	# restarts
	for k in [["throw", Vector3(10, 0.2, -0.6), 0, 1], ["throw", Vector3(10, 0.2, 68.6), 1, 0], ["corner", Vector3(53, 0.2, 20), 1, 0], ["corner", Vector3(-53, 0.2, 50), 0, 1], ["goalkick", Vector3(53, 0.2, 20), 0, 1], ["goalkick", Vector3(-53, 0.2, 50), 1, 0]]:
		g.restart(0, Vector3(0, 0, 34)); g.set_piece = ""; g.owner_of_ball = null; g._last = k[2]; g.sim.pos = k[1]; g.sim.vel = Vector3.ZERO; run(1.8); var o = g.owner_of_ball; var again := 0
		check(g.set_piece == k[0] and o and o.side == k[3], "%s for side %d" % [k[0], k[3]])
		if k[0] == "throw": check(g.sim.pos.y > 1.7, "  ball held over his head at %.1f m" % g.sim.pos.y)
		if k[3] == 0: g._release("south" if k[0] != "corner" else "north", 0.0)
		for i in int((3.2 if k[3] == 1 else 1.6) * 60): g._physics_process(1.0 / 60.0); again += int(g._reset > 0.0)
		if k[0] == "throw": check(again == 0, "  the throw stays in play")
		check(g.set_piece != k[0] or g.owner_of_ball != o, "  and it is taken")
	var headed := 0; var shots := 0
	for i in 16:
		g.score = [0, 0]; g.restart(0, Vector3(52.1, 0, 0.4 if i % 2 else 67.6), false, "corner"); g.dice.seed = 40 + i; g.cross(g.me); var h := false; var s := false
		for k in 200:
			g._physics_process(1.0 / 60.0)
			for p in g.squad: if p.doing == "header": h = true
			if g._shot_by == 0: s = true
		headed += int(h); shots += int(s)
	check(headed >= 10, "corners are met in the air: %d of 16, %d headed at goal" % [headed, shots])
	# the keeper against real shots
	var tot := {}; var acts := {}
	for i in 60:
		var pw: float = [0.1, 0.25, 0.4, 0.6][i % 4]; g.score = [0, 0]; g.restart(0, Vector3([33, 36, 28][i % 3], 0, 34)); g.set_piece = ""; var kp = g.squad[11]
		for q in g.squad: if q != kp and q != g.me: q.position = Vector3(-40, 0, 4 + 5 * q.slot)
		for k in 30: kp.guard(g._keep(kp, 1.0 / 60.0), kp.face, 1.0 / 60.0)
		g.shoot(g.me, pw, g.dice.randf_range(-0.95, 0.95)); var what := "stood"
		for k in 95:
			g._physics_process(1.0 / 60.0)
			if kp.diving > 0.0: what = "dive"
			elif kp.doing in ["scoop", "gather", "claim"]: what = kp.doing
		acts[what] = acts.get(what, 0) + 1; var r: Array = tot.get(pw, [0, 0]); r[0] += int(g.score[0] == 0); r[1] += 1; tot[pw] = r
	var sv := 0; for k in tot: sv += tot[k][0]
	check(sv >= 24 and sv <= 50, "he saves %d of 60 shots from 16 to 24 m, by power %s" % [sv, tot]); check(acts.get("dive", 0) >= 10, "how he went for them: %s" % acts)
	quit(failed)
