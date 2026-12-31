# -- seconds seed [list] : every spell of possession of a match against itself: where it began, how far it got, how it ended. ATT = one spell, SUM = the match, NEAR = what the men within 25 m of goal saw and did
extends SceneTree
func _init() -> void: _go()
func _go() -> void:
	var a := OS.get_cmdline_user_args(); seed(int(a[1])); var m = load("res://match.tscn").instantiate(); root.add_child(m); m.user = -1; m.idle = 99.0; RenderingServer.render_loop_enabled = false; await process_frame
	var side := -1; var t0 := 0; var u0 := 0.0; var top := -60.0; var passes := 0; var best := 0.0; var end := {}; var deep := {}; var n := 0; var zones := [0, 0, 0, 0, 0]; var asked := {}; var shots := 0; var long := 0.0; var was_kick := ""; var kicker = null; var near := 0; var qs := []; var ahead := []; var box := []; var was_phase := ""; var last_u := 0.0; var pass_ := []; var lanes := [0, 0]; var safe := 0.0; var pz := []
	for i in int(float(a[0]) * 60):
		await process_frame
		var h = m.holder; var stop: bool = m.phase != "play"; var now: int = -1 if stop else (h.job.side if h else side)
		for s in m.sides: if s.keeper.holds: now = -1
		if h and not stop:
			var s = m.sides[h.job.side]; var u: float = m.ball.spot.x * s.dir; zones[clampi(int((u + 52.5) / 21.0), 0, 4)] += 1
			if m.has(h):
				var q: float = m._chance(h.position, s, m.foes(h)); best = maxf(best, q)
				if u > 17.5: ahead.append(s.men.reduce(func(c, r): return c + int(r != h and r.position.x * s.dir > u - 2.0), 0)); pz.append(absf(m.ball.spot.z)); box.append(s.men.reduce(func(c, r): return c + int(r.position.x * s.dir > 36.0 and absf(r.position.z) < 20.0), 0))
				if h.position.distance_to(s.goal.position) < 25.0: near += 1; qs.append(q)
			if h.touch.asked != "" and was_kick == "" : 
				var k: String = h.touch.asked; if h.touch.to: k = "pass"; passes += 1; safe = m._lane(m.ball.spot, h.touch.to.position + h.touch.to.mind.velocity() * 0.7, m.foes(h)); pass_ = [u, h.touch.to.position.x * s.dir - u, h.position.distance_to(h.touch.to.position), safe, h.touch.asked]
				elif k == "hard": shots += 1; print("SHOT seed %s %.1f s from %.1f m q %.2f" % [a[1], i / 60.0, h.position.distance_to(s.goal.position), m._chance(h.position, s, m.foes(h))])
				asked[k] = asked.get(k, 0) + 1; kicker = h
			was_kick = h.touch.asked
			top = maxf(top, u) if h.job.side == side else top; last_u = u
		if now != side:
			if side >= 0:
				var why := "whistle/out" if stop else "keeper has it" if now == -1 else ("pass cut out" if kicker and kicker.job.side == side and m._since < 3.0 else "lost it on the ball"); if stop and m.phase == "goal": why = "GOAL"
				var l := (i - t0) / 60.0
				if l > 1.5: n += 1; long += l; end[why] = end.get(why, 0) + 1; var z := "own third" if top < -17.5 else "middle" if top < 17.5 else "last third" if top < 36.0 else "box deep"; deep[z] = deep.get(z, 0) + 1; if a.size() > 2: print("ATT seed %s %.0f s side %d %.1f s long, from %.0f to %.0f, %d passes, best %.2f: %s %s (%s)" % [a[1], t0 / 60.0, side, l, u0, top, passes, best, why, m._set.get("kind", ""), pass_ if why == "pass cut out" else ""])
			side = now; t0 = i; u0 = last_u; top = -60.0; passes = 0; best = 0.0; kicker = null; pass_ = []
	qs.sort(); var mean := func(x): return x.reduce(func(c, v): return c + v, 0.0) / maxf(x.size(), 1.0)
	print("SUM seed %s attacks %d mean %.1f s | reached %s | ended %s | asked %s | fifths %s | last third: mates level or ahead %.1f in box %.1f ball off centre %.0f m | within 25 m %.1f s, chance half %.2f best %.2f | through %d | shots %d goals %d-%d" % [a[1], n, long / maxf(n, 1), deep, end, asked, zones.map(func(z): return z / 60), mean.call(ahead), mean.call(box), mean.call(pz), near / 60.0, qs[qs.size() / 2] if qs else 0.0, qs[-1] if qs else 0.0, m.get("through") if m.get("through") != null else 0, shots, m.sides[0].score, m.sides[1].score]); quit()
