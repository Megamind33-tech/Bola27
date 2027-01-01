# -- seed seconds [level] [led] : how many of the six men stand near the ball, whose they are, and what they are doing there
extends SceneTree
func _init() -> void: go()
func go() -> void:
	var a := OS.get_cmdline_user_args(); seed(int(a[0])); var m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame; m.set_process(false); m.league.file = ""; m.play_friendly(float(a[2]) if a.size() > 2 else 1.25); var f: Fives = m.fives; f.by_itself = a.size() < 4
	var near := [0, 0, 0, 0, 0, 0, 0]; var n := 0; var held := 0; var mates := []; var foes := [0, 0, 0, 0]; var why := {}; var alone := 0.0; var loose := 0; var most := 0; var run := 0
	for i in int(float(a[1]) * 60):
		m._idle = 99.0; m._process(1.0 / 60)
		if i % 4 == 0: await process_frame
		if f.phase != "play" or f.ball.held or i % 6: continue
		n += 1; var c := 0; var of_ := [0, 0]; var h := f.holder
		for r in f.men:
			if r == f.men[0] or r == f.sides[1].men[0]: continue
			if Vector2(r.position.x - f.ball.spot.x, r.position.z - f.ball.spot.z).length() < 4.0: c += 1; of_[f.team[r]] += 1
		near[c] += 1
		if c >= 4: run += 1; most = maxi(most, run); var k := ("loose" if h == null else "mates %d foes %d" % [of_[f.team[h]] - 1, of_[1 - f.team[h]]]); why[k] = why.get(k, 0) + 1
		else: run = 0
		if h:
			held += 1; foes[of_[1 - f.team[h]]] += 1; var l := 99.0
			for r in f.of(h).men: if r != h and r != f.of(h).men[0]: l = minf(l, r.position.distance_to(h.position))
			mates.append(l)
		else: loose += 1
	mates.sort(); var p := func(v): return snappedf(100.0 * v / maxi(n, 1), 0.1)
	print("CROWD men within 4 m of the ball: 0-6 " + str(near.map(p)) + " %%   four or more %.1f %% of the time, longest %.1f s, nobody's ball %.0f %%" % [p.call(near[4] + near[5] + near[6]), most / 10.0, p.call(loose)]); print("CROWD   nearest mate of the man on the ball: one in ten %.1f m, middle %.1f m;  passes %s good %s shots %s;  opponents within 4 m of him 0-3 " % [mates[mates.size() / 10], mates[mates.size() / 2], f.stats.passes, f.stats.good, f.stats.shots], foes.map(func(v): return roundi(100.0 * v / maxi(held, 1))), " %"); print("CROWD   when four or more: ", why); quit()
