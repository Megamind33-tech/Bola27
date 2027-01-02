# back.gd -- seed n : a pass back to his own goalkeeper, as a thumb asks for it, and a ball that rolls at his goal off his own man: does it end in the net? And who is named when it does?
extends SceneTree
func _init() -> void: go()
func go() -> void:
	var a := OS.get_cmdline_user_args(); seed(int(a[0])); var m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame; m.set_process(false); m.league.file = ""; m.show_.wants = 0; m.short = true; m.where = "roof"; m.rules = "street"; RenderingServer.render_loop_enabled = false; m.play_friendly(1.0); while m.show_.on: m.show_._stop()
	var f = m.fives; var tell := {"pass": [0, 0, 0], "roll": [0, 0, 0]}; var wrong := 0; var out := []
	for i in int(a[1]):
		f.phase = "play"; f.kickoff(0); f.opening = false; f.clock = 5.0; f.laws = null
		var s = f.sides[0]; var kind: String = ["pass", "roll"][i % 2]; var r: Runner = s.men[1 + randi() % 2]; var far := randf_range(7.0, 17.0); r.position = Vector3(s.own.position.x + s.dir * far, 0, randf_range(-7.0, 7.0)); s.men[0].position = Vector3(s.own.position.x + s.dir * randf_range(0.6, 2.5), 0, randf_range(-0.8, 0.8)); var h := randf() * TAU; r.facing = h
		for q in f.sides[1].men: q.position.x = clampf(q.position.x + s.dir * 5.0, -20, 20)
		m.man = r; f._own(r, false); f.ball.put(r.position + Vector3(sin(h), 0, cos(h)) * 0.4); f.last = 0; f.kicked = -1; for k in 20: m._idle = 99.0; m.tick(1.0 / 60); await process_frame
		var g: Vector3 = s.own.position - r.position; var w := Vector2(g.x, g.z).normalized(); m._stick = 1; m._thumb = w.rotated(-m._view_turn()); var had: int = f.tale.goals.size(); var conceded: int = f.sides[1].score
		if kind == "pass": m.man = r; r.want = w; f.kick("side", randf(), false)
		else: f._drop(); f._kicker = r; f._since = 0.0; f.kicked = 0; f.last = 0; var to: Vector3 = s.own.position + Vector3(0, 0, randf_range(-1.2, 1.2)) - f.ball.spot; f.ball.kick(atan2(to.x, to.z), randf_range(6.0, 13.0), 0.02, 0.0)
		var got := false; for k in 240:
			m._idle = 99.0; if k == 20: m._stick = -1; m._thumb = Vector2.ZERO
			m.tick(1.0 / 60); await process_frame; if f.holder == s.men[0] and f.has(s.men[0]) or s.keeper.holds: got = true
			if f.phase != "play": break
		tell[kind][0] += 1; tell[kind][1] += int(got)
		if f.sides[1].score > conceded: tell[kind][2] += 1; var last: Dictionary = f.tale.last(); out.append([i, kind, snappedf(far, 0.1), last.name, last.own, f.named(f._kicker) if f._kicker else "nobody"]); if f._kicker == null or f.team[f._kicker] == 0 and not last.own: wrong += 1
		f.sides[1].score = conceded; m._stick = -1
	print("BACK %s [asked, he has it, in the net], goals given to a man who did not touch it: %d %s" % [tell, wrong, out]); quit(int(wrong > 0 or tell.pass[1] * 10 < tell.pass[0] * 8 or tell.pass[2] * 10 > tell.pass[0]))
