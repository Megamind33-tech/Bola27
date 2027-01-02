extends SceneTree
## Does the ball ever jump? In play it can only go as far in a tick as its speed takes it; in a keeper's hands no faster than hands move. Matches by themselves. args: seconds seeds
func _init() -> void: go()
func go() -> void:
	var a := OS.get_cmdline_user_args(); var tot := {}; var ticks := 0; var shown := 0
	for s in range(1, int(a[1]) + 1):
		seed(s); var m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame; m.set_process(false); m.league.file = ""; RenderingServer.render_loop_enabled = false; m.play_friendly(1.25); var f: Fives = m.fives; f.by_itself = true; var was := Vector3.ZERO; var ok := false; var who := ""; var v0 := 0.0
		for i in int(float(a[0]) * 60):
			m._idle = 99.0; m._process(1.0 / 60); if i % 20 == 0: await process_frame
			var b: Ball = f.ball; var now := "play" if f.phase == "play" and f.laws == null else ""; var h := ""
			for q in f.sides: if q.keeper.holds: h = "hands %s %s" % [q.keeper.me.state, q.keeper._send]
			if ok and now == "play":
				ticks += 1; var d := (b.spot + b.shift).distance_to(was); var v := maxf(Vector3(b.vel.x, b._hop, b.vel.z).length(), v0) / 60.0
				if d > v + 0.09:
					var k := "%s>%s" % [who if who else "loose", h if h else "loose"]; var q: Array = tot.get_or_add(k, [0, 0.0]); q[0] += 1; q[1] = maxf(q[1], d); if shown < 12: shown += 1; print("  seed %d %.1f s: %.2f m in a tick, %s, speed %.1f" % [s, i / 60.0, d, k, v0])
			was = b.spot + b.shift; ok = now == "play"; who = h; v0 = Vector3(b.vel.x, b._hop, b.vel.z).length()
		m.queue_free(); await process_frame
	var n := 0; for k in tot: n += tot[k][0]; print("  %-40s %d, worst %.2f m" % [k, tot[k][0], tot[k][1]])
	print("JUMPS: %d in %d ticks" % [n, ticks]); quit()
