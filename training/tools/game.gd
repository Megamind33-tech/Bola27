# -- seconds seed [thumb] : a whole match without pictures; both sides led by the game, or one by a wild thumb. Prints what happened.
extends SceneTree
func _init() -> void: _go()
func _go() -> void:
	var a := OS.get_cmdline_user_args(); seed(int(a[1])); var t0 := Time.get_ticks_msec(); var m = load("res://match.tscn").instantiate(); root.add_child(m); print("made in ", Time.get_ticks_msec() - t0, " ms"); var thumb := a.size() > 2 and a[2] == "thumb"; m.user = 0 if thumb else -1; m.idle = 0.0 if thumb else 99.0
	RenderingServer.render_loop_enabled = false; var rg := RandomNumberGenerator.new(); rg.seed = int(a[1]); var free := 0; var longest := 0; var loose := 0; var stuck := 0; var was := Vector3.ZERO; var note := ""; var held: Panel = null; var till := 0; var ask_at := -1; var asker: Runner; var took := []; var lost_ := 0; var why := {}; var ph := {}; var st_was := ""; var trace := []; var far := 0.0; var clumps := 0; var log := []; var ph_was := ""
	var clock := Time.get_ticks_usec(); if a.size() > 2 and a[2] == "thrift": Runner.thrift = true
	for t in int(float(a[0]) * 60):
		await process_frame
		if m.phase == "over" and m._t > 2.0: print("FULL TIME after %.0f s" % (t / 60.0)); break
		if thumb:
			m.idle = 0.0; if t % 40 == 0: m.hud._thumb = Vector2.from_angle(rg.randf() * TAU) if rg.randf() < 0.5 else Vector2(m.sides[0].dir, rg.randf_range(-0.5, 0.5)).normalized()
			if t % 57 == 0: # through the real buttons
				var k: String = ["B", "B", "C", "A", "D", "F", "E"][rg.randi() % 7]; var p: Panel = m.hud.keys[k][0]; if p.visible: _touch(m, p, true); held = p; till = t + rg.randi_range(3, 40)
			if held and t >= till: _touch(m, held, false); held = null
			m.sprint = t % 300 > 200
		if thumb:
			if ask_at < 0 and m.me and m.me.ball and m.me.touch.asked != "" and m.phase == "play": ask_at = t; asker = m.me; note = "%s ball %.1f off, turn %.1f, pace %.1f, ball %.1f, %s" % [m.me.touch.asked, m.me.position.distance_to(m.ball.spot), wrapf(m.me.touch.way - m.me.facing, -PI, PI), m.me.pace, m.ball.vel.length(), m.me.state]
			elif ask_at >= 0:
				if asker.touch.away >= 0.0 or m._kicker == asker and m._since < 0.1: took.append((t - ask_at) / 60.0); print("  KICK %.2f " % ((t - ask_at) / 60.0), note); ask_at = -1
				elif asker.ball == null or t - ask_at > 200: print("  LOST %.2f " % ((t - ask_at) / 60.0), note); lost_ += 1; ask_at = -1
		var hh = m.holder; var st: String = "-" if hh == null else "%s%d %s" % ["br"[hh.job.side], hh.job.no, "has" if m.has(hh) else "coming" if hh.touch.coming else "kicked" if hh.touch.away >= 0 else "chase"]
		if a.size() > 3 and st != st_was: st_was = st; trace.append("%.1f %s d%.1f v%.1f w%s %s" % [t / 60.0, st, hh.position.distance_to(m.ball.spot) if hh else 0.0, m.ball.vel.length(), hh.touch.why if hh else "", hh.state if hh else ""])
		if a.size() > 4 and t % 12 == 0 and hh and t / 60.0 > float(a[3]) and t / 60.0 < float(a[4]): trace.append("   %.1f %s ball %.1f %.1f y%.1f v%.1f | man %.1f %.1f pace %.1f want %.1f trap %d high %s when %.2f there %.1f %.1f" % [t / 60.0, st, m.ball.spot.x, m.ball.spot.z, m.ball.spot.y, m.ball.vel.length(), hh.position.x, hh.position.z, hh.pace, hh.mind.want.length(), hh.touch.trap, hh.touch.high, hh.job.when, hh.job.there.x, hh.job.there.z])
		ph[m.phase] = ph.get(m.phase, 0) + 1; if m.phase != ph_was: ph_was = m.phase; log.append("%.0f:%s%s" % [t / 60.0, m.phase, "/" + str(m._set.get("kind")) if m._set else ""])
		if m.phase == "play": free = 0 if m.has(m.holder) or m.sides[0].keeper.holds or m.sides[1].keeper.holds else free + 1; longest = maxi(longest, free); loose += 1 if free else 0
		if m.phase == "play" and free: var h = m.holder; var k: String = "none" if h == null else ("coming" if h.touch.coming else "passed" if h.touch.passed else "away" if h.touch.away >= 0 else "high" if m.ball.spot.y > 0.9 else "chasing"); why[k] = why.get(k, 0) + 1
		if m.ball.position.distance_to(was) < 0.02 and m.phase == "play": stuck += 1
		was = m.ball.position; if t % 60 == 0: for r in m.men: if absf(r.position.x) > 56 or absf(r.position.z) > 38: far += 1
	if thumb: took.sort(); print("PRESS kicks %d, never kicked %d, seconds from letting go: half within %.2f, nine in ten within %.2f" % [took.size(), lost_, took[took.size() / 2] if took else 0.0, took[took.size() * 9 / 10] if took else 0.0])
	print("GAME seed %s: %d-%d in %.0f s | %s | time %s | longest nobody's %.1f s, nobody's %d%% %s | ball still %.0f s | men outside %d | step %.2f all %.2f ms" % [a[1], m.sides[0].score, m.sides[1].score, m.clock, JSON.stringify(m.stats), JSON.stringify(ph), longest / 60.0, 100 * loose / maxi(ph.get("play", 1), 1), JSON.stringify(why), stuck / 60.0, far, m.cost_step, m.cost]); print("whole picture without drawing: %.2f ms" % ((Time.get_ticks_usec() - clock) / 1000.0 / float(a[0]) / 60.0)); print(" ".join(log).left(1800)); print("\n".join(trace)); quit()
func _touch(m, p: Panel, down: bool) -> void: var e := InputEventScreenTouch.new(); e.index = 5; e.pressed = down; e.position = p.get_global_rect().get_center(); m.hud._input(e)
