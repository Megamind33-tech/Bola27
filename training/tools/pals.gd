extends SceneTree
## pals.gd -- seconds seed fps [v] : the two men pass by themselves; how each pass and first touch goes
func _init() -> void: _go()
func _go() -> void:
	var a := OS.get_cmdline_user_args(); seed(int(a[1])); var fps := float(a[2]); var m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame; m.set_process(false); var men := [m.man, m.mate]; var P := []; var was := [false, false]; var worst := 0; var total := 0; var start := 0.0; var inside := 0; var st := ["", ""]; var n := int(float(a[0]) * fps); var free := 0.0
	for i in n:
		var u := Time.get_ticks_usec(); m.tick(1.0 / fps); u = Time.get_ticks_usec() - u; worst = maxi(worst, u); total += u; await process_frame; var t := i / fps; free = maxf(free, m._free)
		for k in 2:
			var r = men[k]; var c = r.touch; var gap: float = r.position.distance_to(m.ball.position); var now: String = r.state + str(c.coming) + str(c.trap > -99)
			if a.size() > 3 and now != st[k]: st[k] = now; print("%6.2f %s %s act %s coming %s trap %d asked '%s' ball %s pace %.1f gap %.2f v %.1f" % [t, ["MAN ", "MATE"][k], r.state, r._act, c.coming, c.trap, c.asked, r.ball != null, r.pace, gap, m.ball.vel.length()])
			if c.coming and not was[k]: start = t; P.append({"t": t, "to": k, "v": m.ball.vel.length(), "d": gap, "trap": false, "end": -1.0})
			if c.coming and c.trap > -99 and c.trap <= 0 and not P[-1].trap: P[-1].trap = true; P[-1].boot = r.plant.toes[c.foot].distance_to(m.ball.position); P[-1].off = rad_to_deg(wrapf(atan2(m.ball.spot.x - r.position.x, m.ball.spot.z - r.position.z) - r.facing, -PI, PI))
			if was[k] and not c.coming: P[-1].end = t - start; P[-1].rest = gap
			was[k] = c.coming
			for f in 2: if not (c.coming and f == r.plant.trap_foot) and r.state != "kick" and r.plant.toes[f].distance_to(m.ball.position) < 0.10: inside += 1
	var tr := P.filter(func(p): return p.trap and p.has("rest")); var rests := tr.map(func(p): return p.rest); var vs := P.map(func(p): return p.v)
	if a.size() > 3: for p in P: print(p)
	print("PALS seed %s fps %s in %s s: %d passes, %d trapped, %d other, %d unfinished | v %.1f..%.1f | rests %.2f..%.2f m | boot in ball %d frames | step mean %d worst %d us | longest free ball %.1f s" % [a[1], a[2], a[0], P.size(), tr.size(), P.filter(func(p): return p.end >= 0 and not p.trap).size(), P.filter(func(p): return p.end < 0).size(), vs.min() if vs else 0.0, vs.max() if vs else 0.0, rests.min() if rests else 0.0, rests.max() if rests else 0.0, inside, total / n, worst, free]); quit()
