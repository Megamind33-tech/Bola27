extends SceneTree
func _init() -> void: _go()
func _go() -> void:
	var sd := int(OS.get_cmdline_user_args()[0]); seed(sd); var m = load("res://match.tscn").instantiate(); root.add_child(m); m.user = -1; m.idle = 99.0; await process_frame
	var h := [0, 0, 0, 0, 0]; var n := 0; var top := 0.0; var ahead := 0; var runs := 0; var hn := 0; var near := 0; var turn := 0; var last := -1; var press := 0.0; var mate := 0; var lh = null; var ph := ""; var md := {}; var was := []; var live := 0
	for i in 60 * 150:
		await process_frame
		if m.phase != ph: ph = m.phase; md[ph] = md.get(ph, 0) + 1
		if m.phase != "play": was = []; continue
		if i % 6: continue
		live += 1; var now := []; for r in m.men: now.append(r.position)
		if was.size() == now.size():
			for k in now.size():
				var r = m.men[k]; if r.job.no == 0 or r.job.out: continue
				var p: float = Vector2(now[k].x - was[k].x, now[k].z - was[k].z).length() * 10.0; if p > 12.0: continue
				n += 1; top = maxf(top, p); h[0 if p < 0.3 else 1 if p < 2.0 else 2 if p < 4.0 else 3 if p < 5.5 else 4] += 1
		if m.holder and m.has(m.holder) and was.size() == now.size():
			var s = m.of(m.holder); hn += 1; var a := 0; var o: Vector3 = m.holder.position
			for k in m.men.size():
				var q = m.men[k]; if q == m.holder or q.job.no == 0 or q.job.side != m.holder.job.side: continue
				var v: Vector3 = (now[k] - was[k]) * 10.0; if (now[k].x - o.x) * s.dir > 2.0 and v.length() > 4.0 and v.x * s.dir > 0.5 * v.length(): a += 1
				near += int(now[k].distance_to(o) < 15.0)
			ahead += a; runs += int(a > 0); var f = m._nearest(o, 1 - m.holder.job.side); press += f.position.distance_to(o)
			if lh and lh != m.holder and lh.job.side == m.holder.job.side: mate += 1
			lh = m.holder; if last >= 0 and last != m.holder.job.side: turn += 1
			last = m.holder.job.side
		was = now
	print("seed %d | stand %.0f walk %.0f jog %.0f run %.0f sprint %.0f %% | top %.1f | runners ahead %.2f, any %.0f%%, mates in 15 m %.1f, nearest foe %.1f m | turnovers %d, to a mate %d in 150 s (live %d) | goals %d %d | %s" % [sd, 100.0*h[0]/n,100.0*h[1]/n,100.0*h[2]/n,100.0*h[3]/n,100.0*h[4]/n, top, float(ahead)/hn, 100.0*runs/hn, float(near)/hn, press/hn, turn, mate, live / 10, m.sides[0].score, m.sides[1].score, md]); quit()
