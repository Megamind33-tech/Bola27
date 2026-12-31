# -- seconds seed [file for every place, each frame] : do they play football? How soon and how near they press, who covers, whether a man goes to meet his pass, how far the goalkeeper comes when somebody is through.
extends SceneTree
func _init() -> void: _go()
static func mid(a: Array, q := 0.5) -> float: a.sort(); return a[int((a.size() - 1) * q)] if a else -1.0
func _go() -> void:
	var a := OS.get_cmdline_user_args(); seed(int(a[1])); var m = load("res://match.tscn").instantiate(); root.add_child(m); m.user = -1; m.idle = 99.0; RenderingServer.render_loop_enabled = false
	var first := []; var second := []; var close := 0; var got := []; var since := -1.0; var had: Runner; var to := 0; var still := 0; var away := 0; var out := []; var best := []; var alone := 0; var goalside := 0; var wins := 0; var side := -1; var came := {}; 
	var f: FileAccess = FileAccess.open(a[2], FileAccess.WRITE) if a.size() > 2 else null
	for t in int(float(a[0]) * 60):
		await process_frame
		if f and m.phase == "play" and not m._opening: f.store_csv_line(PackedStringArray([str(m.holder.job.side if m.holder else -1), "%.2f" % (m.ball.spot.x * m.sides[0].dir), "%.2f" % (m.ball.spot.z * m.sides[0].dir)] + m.men.map(func(r): return "%.2f %.2f" % [r.position.x * m.sides[0].dir, r.position.z * m.sides[0].dir] if not r.job.out else "99 99")))
		if m.phase != "play" or m._opening or m.holder == null: since = -1.0; continue
		var h: Runner = m.holder; var s = m.sides[1 - h.job.side]
		if h.touch.coming and h.position.distance_to(m.ball.spot) > 3.0 and h.touch.trap < 0 and not h.touch.high:
			var v: Vector3 = h.mind.velocity(); var d: Vector3 = m.ball.spot - h.position; d.y = 0.0; if v.length() < 0.6: still += 1
			elif v.normalized().dot(d.normalized()) < -0.3: away += 1
			else: to += 1
		if not m.has(h): continue
		if h.job.side != side: side = h.job.side; wins += 1
		var l := []; for r in s.men: if r.job.no > 0 and not r.job.out: l.append(Vector2(r.position.x - m.ball.spot.x, r.position.z - m.ball.spot.z).length())
		l.sort(); first.append(l[0]); second.append(l[1]); if l[0] < 3.0: close += 1
		if h != had: had = h; since = 0.0
		elif since >= 0.0: since += 1 / 60.0; if l[0] < 2.2: got.append(since); since = -1.0
		var g := Vector3(-s.dir * 52.5, 0, 0); var far := g.distance_to(h.position)
		if far < 28.0 and not s.men.any(func(q): return q.job.no > 0 and g.distance_to(q.position) < far - 0.5 and Geometry3D.get_closest_point_to_segment(q.position, h.position, g).distance_to(q.position) < 3.5): alone += 1; out.append(g.distance_to(s.gk.position)); best.append(s.gk.position.distance_to(h.position))
	var n := maxf(to + still + away, 1); print("BRAIN seed %s: nearest man to the dribbler half the time within %.1f m, second %.1f m, somebody within 3 m %d%% | on him %.1f s after he gets it (9 in 10: %.1f) | to a pass: goes to it %d%%, stands %d%%, runs away %d%% | alone in front of goal %.1f s, goalkeeper out %.1f m (most %.1f), then %.1f m from him | swept up %d | ball changes sides %d | %s %d-%d" % [a[1], mid(first), mid(second), 100 * close / maxi(first.size(), 1), mid(got), mid(got, 0.9), 100 * to / n, 100 * still / n, 100 * away / n, alone / 60.0, mid(out), mid(out, 1.0), mid(best), m.swept, wins, JSON.stringify(m.stats), m.sides[0].score, m.sides[1].score]); quit()
