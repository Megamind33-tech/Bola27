extends SceneTree
## Every ball that is stopped: was there a boot, and is it a touch or a magnet? And how the match goes. args: seconds seeds
func _init() -> void: go()
func go() -> void:
	var a := OS.get_cmdline_user_args(); var k := []; var st := [0, 0, 0, 0]; var goals := 0; var mins := 0.0; var froze := 0; var cuts := 0; var run := 0.0; var fast := 0; var n := 0; var nobody := 0
	for s in range(1, int(a[1]) + 1):
		seed(s); var m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame; m.set_process(false); m.league.file = ""; RenderingServer.render_loop_enabled = false; m.play_friendly(1.25); var f: Fives = m.fives; f.by_itself = true; var was := {}
		for i in int(float(a[0]) * 60):
			m._idle = 99.0; m._process(1.0 / 60); if i % 20 == 0: await process_frame
			if f.phase != "play": was = {}; continue
			mins += 1.0 / 3600; nobody += int(f.holder == null or not f.has(f.holder))
			for r in f.men:
				var v: float = (r.mind.pos - was[r][0]).length() * 60.0 if was.has(r) else 1.0
				if was.has(r) and r.state == "cut" and was[r][1] == "move": cuts += 1; froze += int(v < 0.05 and was[r][2] > 1.0)
				was[r] = [r.mind.pos, r.state, v]; if r != f.of(r).men[0]: run += r.pace / 60.0; n += 1; fast += int(r.pace > 5.2)
		k += f.kills; f.kills.clear(); for q in 2: st[0] += f.stats.passes[q]; st[1] += f.stats.good[q]; st[2] += f.stats.shots[q]; goals += f.sides[q].score
		m.queue_free(); await process_frame
	var far := k.filter(func(q): return q[0] > 0.30).size(); var dead := k.filter(func(q): return q[2] < 0.1 * q[1] * 0.75).size(); var mean := 0.0; for q in k: mean += q[2] / maxf(q[1], 0.1) / maxi(k.size(), 1)
	print("BOOTS: %d stops in %.1f min, %d without a boot, %d dead, %d %% of the speed left; frozen cuts %d of %d" % [k.size(), mins, far, dead, 100 * mean, froze, cuts])
	print("MATCH: passes %d, arrived %d %%, shots %d, goals %d; nobody's %d %%; each %d m a minute, sprints %d %%" % [st[0], 100 * st[1] / maxi(st[0], 1), st[2], goals, 100 * nobody / (mins * 3600), run / mins / (s_(a) * 1.0) / 1.0 if false else run / (n / 3600.0), 100 * fast / n]); quit()
func s_(a) -> int: return 6 * int(a[1])
