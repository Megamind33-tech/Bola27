# -- how-many seed [x] : corner after corner. Who gets to the ball first in front of goal, and does the goalkeeper come for it when he should?
extends SceneTree
func _init() -> void: _go()
func _go() -> void:
	var a := OS.get_cmdline_user_args(); seed(int(a[1])); var m = load("res://match.tscn").instantiate(); root.add_child(m)
	if m.get("user") == null: quit(1); return
	m.user = -1; m.idle = 99.0; RenderingServer.render_loop_enabled = false; await process_frame; var got := {}; var ups := 0; var acts := {}
	for i in int(a[0]):
		var s := i % 2; m.kickoff(s); m.phase = "play"; m._drop(); m.last = 1 - s; var e: float = m.sides[s].dir; m._stop("corner", s, Vector3(e * 52.3, 0.11, 33.8 if i % 4 < 2 else -33.8)); var k = m.sides[1 - s].keeper; var end := "nobody"; var gone := false; var t0 := 0; var up := false; k.told = ""; var did := {}
		for t in 1500:
			await process_frame
			if not gone: gone = m.phase == "play" and m.ball.vel.length() > 8.0; t0 = t; continue
			if k._up and not up: up = true; ups += 1; if a.size() > 2: print("  UP %d plan %s" % [i, k._plan])
			if a.size() > 2 and (t - t0) % 12 == 0: print("  %d %.1f s ball %s keeper %s %s going to %s" % [i, (t - t0) / 60.0, m.ball.spot, k.me.position, k.me.state, k._spot])
			if k.holds or k.told in ["CAUGHT", "PUNCHED", "SAVED", "FINGERTIPS"]: end = "keeper " + k.told; break
			if m.phase == "goal": end = "goal"; break
			if m.phase != "play": end = "out"; break
			for r in m.men: if r.state in ["nod", "volley", "head", "chest", "thigh", "bike"] and not did.has([r, r.state]): did[[r, r.state]] = 1; acts[r.state] = acts.get(r.state, 0) + 1
			if a.size() > 2 and m.holder and (t - t0) % 6 == 0: var q = m.holder.touch; print("   h%d/%d %s d %.1f high %s coming %s kind %s then %s when %s y %.1f" % [m.holder.job.side, m.holder.job.no, m.holder.state, m.holder.position.distance_to(m.ball.spot), q.high, q.coming, q._kind, q._then, q._when, m.ball.spot.y])
			if m.has(m.holder): end = "attack" if m.holder.job.side == s else "defence"; break
			if t - t0 > 240: break
		got[end] = got.get(end, 0) + 1; if a.size() > 2: print("  = %d %s ball %s v %s holder %s %s at %s kicker %s keeper %s" % [i, end, m.ball.spot, m.ball.vel, m.holder.job.no if m.holder else -1, m.holder.state if m.holder else "", m.holder.position if m.holder else Vector3.ZERO, m._kicker.job.no if m._kicker else -1, k.me.position])
	print("CORNERS seed %s came out %d of %s: %s in the air %s" % [a[1], ups, a[0], got, acts]); quit()
