# [-- folder] : a final won, and who wins it lifts the cup: his hands are on it, it is over his head when the brass comes in, the others are glad; a final lost: the others lift it, we look on. Then a cup of every shape, a touch that ends it, and whoever goes home in the middle. Pictures if a folder is given (not headless).
extends "res://tools/world.gd"
func final_(k: String, kind: String, a: int, b: int) -> Fives:
	var u: WorldCup = m.world; u.leave(); u.enter(k, kind)
	while u.state == "on" and u.stage() < 3: u.finish(3, 0)
	m.league.fresh_cup = []; u.open(); tap("PLAY"); tap("KICK OFF"); tap("PLAY"); run(30); var f: Fives = m.fives; f._t = Fives.INTRO + 1.0; run(5); f.half = 2; f.clock = Fives.HALF * 2.0 - 0.05; f.opening = false; f.sides[0].score = a; f.sides[1].score = b; f.phase = "play"; f._drop(); f.ball.put(Vector3(1, 0, 0))
	for t in 60 * 16: run(1); if m.lift.on or m.menu.visible: break
	return f
var held := {} ## man -> how far the worse of his two hands is from where it ought to hold, as he is drawn
func see(r: Runner) -> void:
	var w := 0.0; var g: float = r.grab.PALM / 100.0
	for s in ["L", "R"]: var p: Vector3 = r.skel.global_transform * r.skel.get_bone_global_pose(r.skel.find_bone("Bip01 %s Finger2" % s)).origin; w = maxf(w, absf(p.distance_to(r.grab.at) - g)); if OS.has_environment("LONG") and absf(p.distance_to(r.grab.at) - g) > 0.07 and m.lift.on and r == m.lift._cap: print(s, " palm ", p - r.position, " cup ", r.grab.at - r.position, " shoulder ", r.skel.global_transform * r.skel.get_bone_global_pose(r.skel.find_bone("Bip01 %s UpperArm" % s)).origin - r.position, " w ", r.grab._w, " up ", m.lift._up, " ", m.lift.shots[m.lift._i][0], m.lift._shot)
	held[r] = w
func palms(r: Runner) -> float: return held.get(r, 9.0)
func watch() -> void: for r in m.fives.men: if not r.has_meta("seen"): r.set_meta("seen", true); r.wear.modification_processed.connect(see.bind(r))
func go() -> void:
	seed(6); m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame; m.set_process(false); m.short = true; RenderingServer.render_loop_enabled = false; var l: League = m.league; l.file = "user://lift_check.cfg"; l.dice.seed = 5; m.daily.list = []; m.show_.wants = 0; m.world.dice.seed = 4
	var f := final_("zm", "world", 2, 1); var q: Lift = m.lift; watch(); ok("a final won: the cup comes", q.on and q.side == 0 and q._what == "world" and m.world.state == "won"); var worst := 0.0; var low := 9.0; var last := -1; var n := 0; var bang := 0.0; var where := ""
	while q.on and n < 60 * 40:
		run(1); n += 1; if not q.on: break
		if n % 20 == 0: await process_frame
		if q._i != last: last = q._i
		if bang == 0.0 and q._fired >= 0.0: bang = q.t
		var s: String = q.shots[q._i][0]; if s != "stand" and q._shot > 0.3 and not (s == "take" and q._shot < 1.0): await process_frame; if palms(q._cap) > worst: worst = palms(q._cap); where = "%s %.2f" % [s, q._shot]
		if s in ["wide", "hero", "photo"] and q._shot > 0.3: low = minf(low, q._cap.grab.at.y)
		for k in [0.5, 0.85]: if absf(q._shot - k * float(q.shots[q._i][1])) < 0.0084: await shot("%d_%s_%d" % [q._i, s, int(k * 100)])
	ok("his hands on it all the time: %.1f cm at worst, %s" % [worst * 100, where], worst < 0.07); ok("over his head: %.2f m" % low, low > 1.75); ok("up with the brass: %.1f s" % bang, absf(bang - 7.7) < 0.35); ok("and then the page, without a card: %s" % m.menu.page, m.menu.visible and m.menu.page == "world" and l.fresh_cup.is_empty()); ok("nothing left in his hands", f.men.all(func(r): return r.grab.hands == [0.0, 0.0] and r.grab.PALM == 12.5))
	f = final_("br", "cont", 1, 2); watch(); ok("a final lost: they have it", q.on and q.side == 1 and q._cap in f.sides[1].men); run(60 * 2 + 50); await shot("lost_lift"); run(60 * 3); await shot("lost_wide"); m._input(_press()); ok("a touch ends it", not q.on and m.menu.visible)
	var done := []
	for w in Lift.SORT: m.menu.close(); q.call_(0, w, "THE CUP", "ZAMBIA", func(): done.append(w)); run(60 * 6 + 200); await process_frame; run(1); await process_frame; var far := palms(q._cap); await shot("cup_" + w); q.leave(); ok("%s: hands %.1f cm" % [w, far * 100], far < 0.07 and done.pop_back() == w)
	m.menu.close(); q.call_(0, "world", "A", "B", func(): done.append(1)); run(30); m.go_home(); ok("home in the middle of it", not q.on and done.is_empty())
	DirAccess.remove_absolute(l.file); print("LIFT ", "all right" if bad == 0 else "%d WRONG" % bad); quit()
func _press() -> InputEvent: var e := InputEventScreenTouch.new(); e.pressed = true; e.position = Vector2(300, 300); return e
