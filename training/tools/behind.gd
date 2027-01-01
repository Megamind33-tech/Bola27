# -- seed seconds [list] : a thumb that runs about with the ball in a real match. How often is the ball behind the man who has it while he runs, for how long, and after what?
extends SceneTree
func _init() -> void: _go()
func _go() -> void:
	var a := OS.get_cmdline_user_args(); seed(int(a[0])); var m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame; m.set_process(false); m.league.file = ""; m.daily.list = []; RenderingServer.render_loop_enabled = false; m.play_friendly(1.25); m.driven = true; var f: Fives = m.fives; var b: Ball = m.ball
	var dice := RandomNumberGenerator.new(); dice.seed = int(a[0]); var next := 0.0; var t := 0.0; var run := [0.0, 0.0]; var back := [0.0, 0.0]; var wide := [0.0, 0.0]; var lag_ := [0.0, 0.0]; var ep := {}; var list := []; var lines := []; var quick := []; var round_ := []; var waits := true; var lost_ := 0; var had := 0.0; var turned := 9.0; var by := 0.0; var gaps := [[], []]; var way := Vector2(1, 0); var fast := false
	while t < float(a[1]):
		m._idle = 0.0; var man: Runner = m.man
		if t > next: # a thumb: on toward their goal most of the time, round an opponent, sometimes right back
			next = t + dice.randf_range(0.35, 1.7); var to := Vector2(f.sides[0].dir, 0) if dice.randf() < 0.55 else Vector2.from_angle(dice.randf() * TAU); if absf(man.position.x) > Fives.L - 4.0 and signf(to.x) == signf(man.position.x) or dice.randf() < 0.1: to.x = -to.x
			if absf(man.position.z) > Fives.B - 2.5 and signf(to.y) == signf(man.position.z): to.y = -to.y
			to = to.rotated(dice.randf_range(-0.5, 0.5)); by = absf(wrapf(to.angle() - way.angle(), -PI, PI)); turned = 0.0; waits = true; way = to.normalized(); fast = dice.randf() < 0.45
		if f.holder == man and f.phase == "play": man.want = way; man.sprint = fast
		m.tick(1.0 / 60.0); t += 1.0 / 60.0; turned += 1.0 / 60.0; if int(t * 60) % 3 == 0: await process_frame
		if f.holder and a.size() > 2 and a[2] == "show":
			var q := f.holder; var fa := Vector2(sin(q.facing), cos(q.facing)); var g := Vector2(b.spot.x - q.position.x, b.spot.z - q.position.z); var tc = q.touch; lines.append("%.2f t%d %s pace %.1f cap %.1f ahead %.2f side %.2f | face %d want %d(%.1f%s) mind %d(%.1f) ball %.1f to %d | %s %d f%d n%d G%d R%d asked %s" % [t, f.team[q], q._act, q.mind.pace, q.mind.cap, g.dot(fa), g.cross(fa), rad_to_deg(fa.angle()), rad_to_deg(q.want.angle()), q.want.length(), " S" if q.sprint else "", rad_to_deg(q.mind.want.angle()), q.mind.want.length(), b.vel.length(), rad_to_deg(atan2(b.vel.z, b.vel.x)), tc.why, tc.left, tc.foot, tc.count, tc._pulls, tc._rests, tc.asked + tc.next])
		if f.holder == m.man and f.phase == "play" and m.man.touch.mine() and m.man.mind.pace > 0.3:
			if fast and turned > 0.9: quick.append(m.man.mind.pace)
			if waits and by > 0.7 and absf(wrapf(Vector2(sin(m.man.facing), cos(m.man.facing)).angle() - way.angle(), -PI, PI)) < 0.35: waits = false; round_.append(turned)
		var h := f.holder; if f.phase != "play" or h == null or h.ball != b or not h.touch.mine() or b.spot.y > 0.5 or h.mind.pace < 1.6 or h.state == "kick" or Vector2(b.spot.x - h.position.x, b.spot.z - h.position.z).length() > 3.0: ep = {}; continue
		var i := f.team[h] as int; var v := h.mind.velocity(); var d := Vector2(v.x, v.z); if d.length() < 1.2: ep = {}; continue
		var o := Vector2(b.spot.x - h.position.x, b.spot.z - h.position.z); var along := o.dot(d.normalized()); var side := absf(o.cross(d.normalized())); run[i] += 1; gaps[i].append(o.length())
		var to_: Vector2 = (way if h == man and i == 0 else h.mind.want) as Vector2; var on: float = o.dot(to_.normalized()) if to_.length() > 0.12 else along
		if along < -0.1: lag_[i] += 1
		if along < -0.1 and on < 0.1: # behind him, and not where he is going either: a cut, where the ball leaves first and he comes round after it, is no fault
			back[i] += 1
			if ep.is_empty(): ep = {"t": t, "team": i, "pace": h.pace, "state": h.state + "/" + h._act, "why": h.touch.why, "left": h.touch.left, "turn": rad_to_deg(by) if i == 0 and turned < 1.2 else -1.0, "ago": turned, "line": lines.size(), "n": 0, "worst": 0.0, "off": rad_to_deg(absf(wrapf(atan2(d.x, d.y) - h.facing, -PI, PI)))}; list.append(ep)
			ep.n += 1; ep.worst = maxf(ep.worst, -along)
		else:
			ep = {}
			if side > 0.7: wide[i] += 1
	var long := list.filter(func(e): return e.n > 12); for g in gaps: g.sort()
	if a.size() > 2: for e in long: print("  %.1f team %d for %.2f s, %.2f m behind, pace %.1f, %s why %s left %d, turned by %d %.2f s ago, moves %d off his face" % [e.t, e.team, e.n / 60.0, e.worst, e.pace, e.state, e.why, e.left, e.turn, e.ago, e.off])
	if a.size() > 2 and a[2] == "show":
		long.sort_custom(func(x, y): return x.n > y.n); for e in long.slice(0, 2): print("---- %.2f s" % (e.n / 60.0)); for k in range(maxi(e.line - 20, 0), mini(e.line + mini(e.n, 75), lines.size()), 2): print(lines[k])
	for i in 2: if run[i] > 0: print("BEHIND seed %s %s: runs with it %.0f s, behind him and his way %.1f %% (behind his face %.1f %%), spells over 0.2 s %d (%.1f a minute), beside him over 0.7 m %.1f %%, gap middle %.2f, one in ten %.2f, one in a hundred %.2f" % [a[0], ["thumb", "game"][i], run[i] / 60.0, 100.0 * back[i] / run[i], 100.0 * lag_[i] / run[i], long.filter(func(e): return e.team == i).size(), 3600.0 * long.filter(func(e): return e.team == i).size() / run[i], 100.0 * wide[i] / run[i], gaps[i][gaps[i].size() / 2], gaps[i][int(gaps[i].size() * 0.9)], gaps[i][int(gaps[i].size() * 0.99)]])
	quick.sort(); round_.sort(); if quick.size() > 20 and round_.size() > 3: print("SPEED seed %s: sprinting with it middle %.2f, fastest tenth %.2f m/s; round to the new way in %.2f s, slowest tenth %.2f (%d turns)" % [a[0], quick[quick.size() / 2], quick[int(quick.size() * 0.9)], round_[round_.size() / 2], round_[int(round_.size() * 0.9)], round_.size()])
	quit()
