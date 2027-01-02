# -- seed seconds level [list] : how a man waits for a ball that is played to him, in whole matches. Of the last second before he has it: how long he treads round on the spot (feet or shoulders going, and he gets nowhere), and how fast he still is when it comes. Free: no opponent within 3 m.
extends SceneTree
func _init() -> void: go()
func go() -> void:
	var a := OS.get_cmdline_user_args(); seed(int(a[0])); var m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame; m.set_process(false); RenderingServer.render_loop_enabled = false; m.league.file = ""; m.daily.list = []; m.play_friendly(float(a[2])); var f: Fives = m.fives; f.by_itself = true; f.kickoff(1) # needs --fixed-fps 60
	var was := {}; var told = -1.0; var n := {"free": 0, "pressed": 0}; var spin := {"free": 0, "pressed": 0}; var run_ := {"free": 0, "pressed": 0}; var still := {"free": 0, "pressed": 0}; var long := []
	for t in int(float(a[1]) * 60):
		m._idle = 99.0; m._process(1.0 / 60.0); if t % 20 == 0: await process_frame
		if f.phase == "done" or t % 5400 == 5399: m.play_friendly(float(a[2])); f.by_itself = true; f.kickoff(1); was = {}; continue
		for r in f.men:
			if not was.has(r): was[r] = []
			var l: Array = was[r]; l.append([r.position, r.rotation.y]); if l.size() > 61: l.pop_front()
		if f.phase != "play" or f.opening: continue
		var h: Runner = f._gave[1] if f._gave and f._gave[2] != told else null; if h == null: continue
		told = f._gave[2]
		if h != f.sides[0].men[0] and h != f.sides[1].men[0]:
			var near := 99.0; for r in f.men: if f.team[r] != f.team[h]: near = minf(near, r.position.distance_to(h.position))
			var k := "free" if near > 3.0 else "pressed"; var l: Array = was[h]; var bad := 0
			for i in range(15, l.size() - 15): # half a second round each moment
				var net: float = l[i - 15][0].distance_to(l[i + 15][0]); var way := 0.0; var round_ := 0.0
				for j in range(i - 14, i + 16): way += l[j][0].distance_to(l[j - 1][0]); round_ += absf(wrapf(l[j][1] - l[j - 1][1], -PI, PI))
				if net < 0.35 and (way > 0.45 or round_ > deg_to_rad(70)): bad += 1
			var v: float = l[-1][0].distance_to(l[maxi(l.size() - 7, 0)][0]) * 10.0; n[k] += 1; spin[k] += int(bad >= 12); run_[k] += int(v > 3.5); still[k] += int(v < 1.5); long.append(snappedf(v, 0.1))
			if a.size() > 3: print("%6.1f s %s: treads %.2f s, %.1f m/s, nearest %.1f m" % [t / 60.0, k, bad / 60.0, v, near])
	print("SETTLE ", JSON.stringify({"n": n, "treads": spin, "on the run": run_, "stands": still})); quit()
