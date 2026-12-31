# -- seed seconds : what becomes of every ball a goalkeeper gives out: to a mate, to the others, into his own goal? Both kinds: the game's, and ordered by random keys.
extends SceneTree
func _init() -> void: go()
func go() -> void:
	var a := OS.get_cmdline_user_args(); seed(int(a[0])); var m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame; m.set_process(false); m.fives.rival = Fives.RIVAL.duplicate(); m.fives.rival.level = 1.5; m.fives.start(); await process_frame; var f: Fives = m.fives; m.driven = true
	var had := [false, false]; var how := ["", ""]; var n := {}; var out := {"mate": 0, "foe": 0, "OWN GOAL": 0, "nobody": 0}; var since := 999; var who := 0; var was := 0; var back := 0
	for t in int(float(a[1]) * 60):
		m._idle = 0.0; var h: Runner = f.holder
		if t % 40 == 0: m.man.want = Vector2.from_angle(randf() * TAU) * randf()
		if f.phase == "play" and h == m.man and t % 50 == 0: f.play(["side", "hard", "lob"].pick_random(), randf()) if f.has_method("play") else null
		if f.sides[0].keeper.holds and t % 45 == 0: f.order(["PASS", "LOB", "THROUGH", "SHOOT"].pick_random())
		if t % 420 == 200 and f.phase == "play" and not f.sides[0].keeper.holds and not f.sides[1].keeper.holds: # it lands in one of their hands, and his men are anywhere: behind him, in his goal
			var i := (t / 420) % 2; f._drop(); for r in f.men: if r != f.men[0] and r != f.sides[1].men[0] and randf() < 0.5: r.position = Vector3(f.sides[i].own.position.x + f.sides[i].dir * randf_range(-0.5, 8.0), 0, randf_range(-6, 6))
			f.sides[i].keeper._take(f.ball)
		m.tick(1.0 / 60.0); since += 1
		for i in 2:
			var k: Keeper = f.sides[i].keeper
			if k.holds: had[i] = true; how[i] = k._send if k._send else how[i]
			elif had[i]:
				had[i] = false; n[how[i]] = n.get(how[i], 0) + 1; since = 0; who = i; was = f.sides[1 - i].score; back += int(f.ball.vel.x * f.sides[i].dir < 0.0)
		if since < 150:
			if f.sides[1 - who].score > was and f.kicked != 1 - who: out["OWN GOAL"] += 1; since = 999
			elif f.holder and f.holder != f.sides[who].men[0] and since > 8: out["mate" if f.team[f.holder] == who else "foe"] += 1; since = 999
		elif since == 150: out.nobody += 1
	print("GIVES %s went %s, toward his own goal %d" % [n, out, back]); quit()
