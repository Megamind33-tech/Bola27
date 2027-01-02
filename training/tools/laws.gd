# [-- folder] : the laws of futsal under the thumb: a kick-in, a corner, a free kick, the four seconds, the fouls, the ten metres, a penalty, no goal straight from a kick-in. Pictures if a folder is given (not headless).
extends SceneTree
var m
var f: Fives
var bad := 0
func _init() -> void: go()
func ok(what: String, yes: bool) -> void: print(("fine   " if yes else "WRONG  ") + what); bad += int(not yes)
func shot(n: String) -> void:
	var a := OS.get_cmdline_user_args(); if a.is_empty(): return
	RenderingServer.render_loop_enabled = true; await process_frame; await process_frame; await RenderingServer.frame_post_draw; root.get_texture().get_image().save_jpg("%s/%s.jpg" % [a[0], n], 0.92); RenderingServer.render_loop_enabled = false
func run(n: int) -> void:
	for t in n: m._idle = 0.0; m._process(1.0 / 60.0); if t % 4 == 0: await process_frame
func key(k: String, down: bool) -> void: var e := InputEventScreenTouch.new(); e.index = 4; e.pressed = down; e.position = (m.hud.keys[k] as Control).get_global_rect().get_center(); m._input(e)
func stick(v: Vector2) -> void:
	var c: Vector2 = m.hud.stick.global_position; var e := InputEventScreenTouch.new(); e.index = 1; e.pressed = v != Vector2.ZERO; e.position = c; m._input(e)
	if v != Vector2.ZERO: var d := InputEventScreenDrag.new(); d.index = 1; d.position = c + v * 90.0; m._input(d)
func press(k: String, long: int) -> void: key(k, true); await run(long); key(k, false)
func until(what: Callable, most: int) -> bool:
	var i := 0
	while i < most and not what.call(): await run(1); i += 1
	return what.call()
func call_(k: String, who: int, at: Vector3) -> void: f.laws.call_(k, who, at); await until(func(): return f.phase == "play", 60 * 9)
func away() -> float:
	var l := 99.0; for r in f.sides[1 - f.laws.side].men.slice(1): l = minf(l, Fives.flat(r.position - f.laws.spot).length())
	return l
func go() -> void:
	seed(5); m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame; m.set_process(false); RenderingServer.render_loop_enabled = false
	m.rules = "futsal"; m.play_friendly(1.25); f = m.fives; f.one = false; await run(150); ok("no boards at the lines, the fence is further out", f.laws != null and not f.ball.boards and f.ball.box.x > Fives.L + 2.0); f.opening = false; await shot("court")
	f._drop(); f.last = 1; f.ball.put(Vector3(-3, 0.11, Fives.B - 1.0)); f.ball.vel = Vector3(1, 0, 7); var out := await until(func(): return f.phase == "out", 120); ok("over the side: kick-in for the side that did not play it (%s, %d)" % [f.laws.kind, f.laws.side], out and f.laws.kind == "in" and f.laws.side == 0); await run(20); await shot("out")
	ok("he comes to it and the ball lies on the line", await until(func(): return f.phase == "play", 500) and absf(f.ball.spot.z - Fives.B) < 0.2); ok("the thumb leads him", m.man == f.laws.taker); ok("nobody nearer than five metres (%.1f)" % away(), away() > 4.4); stick(Vector2(0.4, -0.9)); await run(12); await shot("kick-in"); ok("he does not run off with it", Fives.flat(f.ball.spot - f.laws.spot).length() < 0.4); var taker: Runner = m.man
	await press("PASS", 8); stick(Vector2.ZERO); ok("PASS takes it", await until(func(): return f.laws.kind == "", 90)); ok("a mate gets it, not he himself", await until(func(): return f.holder != null and f.holder != taker and f.has(f.holder), 200))
	await call_("in", 0, Vector3(4, 0, -Fives.B)); ok("four seconds: it is theirs", await until(func(): return f.laws.kind == "in" and f.laws.side == 1, 60 * 6)); ok("and they take it", await until(func(): return f.laws.kind == "", 60 * 12))
	await call_("corner", 0, Vector3(Fives.L - 0.12, 0, Fives.B - 0.12)); await run(15); await shot("corner"); stick(Vector2(-0.4, -0.8)); await run(6); await press("LOB", 14); stick(Vector2.ZERO); ok("a corner with LOB", await until(func(): return f.laws.kind == "", 90) and f.ball.spot.y < 5.0)
	await run(60); f._drop(); f.ball.put(Vector3(6, 0.11, 2)); f.phase = "play"; f.laws.fresh(); f.last = 0; f._foul(1); ok("a foul: free kick, counted (%s)" % [f.laws.fouls], f.laws.kind == "free" and f.laws.fouls[1] == 1); await until(func(): return f.phase == "play", 500); await run(20); await shot("free"); await press("SHOOT", 20); ok("SHOOT takes it", await until(func(): return f.laws.kind == "", 90))
	await run(90); f._drop(); f.phase = "play"; f.laws.fresh(); f.laws.fouls = [0, 3]; f.ball.put(Vector3(0, 0.11, 0)); f._foul(1); ok("the fourth foul of a half: ten metres (%s)" % f.laws.kind, f.laws.kind == "ten" and absf(f.laws.spot.x - Fives.L + 10.0) < 0.1); await until(func(): return f.phase == "play", 600); await run(24); await shot("ten"); ok("nobody in the way", f.men.all(func(r): return r == f.laws.taker or r == f.sides[1].men[0] or r.position.x < f.laws.spot.x + 0.2)); await press("PASS", 20); ok("even PASS is a shot there", await until(func(): return f.laws.kind == "", 120) and f.ball.vel.x > 6.0)
	var goals := 0
	for i in 4:
		await run(30); f._drop(); f.phase = "play"; f.laws.fresh(); f.ball.put(Vector3(Fives.L - 3.5, 0.11, 1)); f._foul(1); if i == 0: ok("in his own area: a penalty", f.laws.kind == "penalty" and absf(f.laws.spot.x - Fives.L + 6.0) < 0.1)
		await until(func(): return f.phase == "play", 600); await run(24)
		if i == 0: await shot("penalty"); ok("the goalkeeper on his line (%.2f)" % f.sides[1].men[0].position.x, f.sides[1].men[0].position.x > Fives.L - 1.0)
		stick(Vector2(0.7, 0.7 if i % 2 else -0.7)); await run(5); await press("SHOOT", 26); stick(Vector2.ZERO); await run(80); goals += int(f.phase == "goal")
		f.phase = "play"; f._t = 0.0
	ok("penalties: %d of 4 are in" % goals, goals >= 1)
	f._drop(); f.phase = "play"; var had: int = f.sides[0].score; await call_("in", 0, Vector3(12, 0, -Fives.B)); f._kicker = f.laws.taker; f._drop(); f.laws.first = f.laws.taker; f.laws.bare = true; f.laws.kind = ""; f.sides[1].men[0].position = Vector3(12, 0, 6); f.ball.put(Vector3(Fives.L - 1.0, 0.3, 0)); f.ball.vel = Vector3(9, 0, 0); await run(20); ok("straight from a kick-in it is no goal (%s)" % f.laws.kind, f.sides[0].score == had and f.laws.kind == "clear")
	ok("the goalkeeper throws it out", await until(func(): return f.sides[1].keeper.holds, 60 * 9)); await shot("clear"); ok("within four seconds and a little", await until(func(): return not f.ball.held, 60 * 6))
	# cards
	f._drop(); f.phase = "play"; f.laws.fresh(); f.opening = false; var he: Runner = f.sides[1].men[2]; f.ball.put(Vector3(0, 0.11, 0)); f.sides[1].dc.man = he; f.sides[1].dc.mate = f.sides[0].men[3]; f.laws.call_("free", 0, Vector3(0, 0, 3)); f.laws.card(he, "YELLOW"); await run(40); await shot("yellow"); ok("a yellow card, he plays on", f.fit.cards.get(f.id_of(he), 0) == 1 and he in f.sides[1].men)
	await until(func(): return f.phase == "play", 600); f.laws.call_("free", 0, Vector3(0, 0, 3)); f.laws.card(he, "RED"); await run(60); await shot("red"); await until(func(): return f.phase == "play", 600); ok("the second is a red one: three of them are left", he not in f.sides[1].men and f.sides[1].men.size() == 3 and f.men.size() == 7 and not he.visible); await shot("short"); f._drop(); f.laws.fresh(); f.kickoff(1); await run(200); ok("they kick off with three", f.sides[1].men.size() == 3)
	f.opening = false; f.laws.short(Futsal.SHORT); ok("half a minute later another man comes on (%s)" % f.named(he), he in f.sides[1].men and f.sides[1].men.find(he) == 2 and f.men.size() == 8 and he.visible); await run(120); ok("and finds his way", absf(he.position.z) < Fives.B)
	f.laws.card(f.sides[0].men[1], "RED"); f.laws.call_("free", 1, Vector3(0, 0, 3)); await run(150); ok("one of ours too", f.sides[0].men.size() == 3)
	f.stop(); m.rules = "street"; m.play_friendly(1.25); ok("on the street: boards as before", f.laws == null and f.ball.boards and f.ball.box == Vector2(Fives.L, Fives.B)); f.stop()
	print("LAWS ", "all right" if bad == 0 else "%d WRONG" % bad); quit()
