# -- seconds seed : every tackle of a match. Does anybody run through a man on the ground; how long until the tackler moves again; who gets the ball he won.
extends SceneTree
func _init() -> void: _go()
static func bone(r: Runner, n: String) -> Vector2: var p: Vector3 = r.skel.global_transform * r.skel.get_bone_global_pose(r.skel.find_bone("Bip01 " + n)).origin; return Vector2(p.x, p.z)
static func mid(a: Array, q := 0.5) -> float: a.sort(); return snappedf(a[int((a.size() - 1) * q)], 0.01) if a else -1.0
func _go() -> void:
	var a := OS.get_cmdline_user_args(); seed(int(a[1])); var m = load("res://match.tscn").instantiate(); root.add_child(m); m.user = -1; m.idle = 99.0; RenderingServer.render_loop_enabled = false; await process_frame
	var was := {}; var live := []; var n := {}; var won := 0; var idle := []; var kept := 0; var lost := 0; var through := {}; var over := 0; var rest := []; var ends := {}; var skid := []
	for i in int(float(a[0]) * 60):
		await process_frame
		for s in m.sides:
			var t: Runner = s.dc.man; var st: String = t.state if t else ""
			if st in Duel.REACH and was.get(s) != st: n[st] = n.get(st, 0) + 1; live.append({"t": t, "s": s, "at": i, "won": s.duel.won, "side": m.sides.find(s), "end": -1, "go": -1, "got": -1, "k": st, "did": false, "v": s.dc.mate})
			was[s] = st
		for q in live:
			if not q.did and q.s.duel.won > q.won and i - q.at < 80: q.did = true; q.won_at = i; won += 1; ends[q.v.state] = ends.get(q.v.state, 0) + 1
			if q.end < 0 and not (q.t.state in Duel.REACH): q.end = i
			if q.end > 0 and q.go < 0 and q.t.pace > 2.0: q.go = i; if q.k == "slide": rest.append((i - q.at) / 60.0) 
			if q.go == i and q.k != "slide": idle.append((i - q.end) / 60.0)
			if q.did and q.got < 0 and i > q.won_at + 6 and m.holder and m.has(m.holder): q.got = i; if m.holder.job.side == q.side: kept += 1
			elif q.did and q.got < 0 and i - q.won_at > 240: q.got = i
		live = live.filter(func(q): return i - q.at < 400)
		if m.phase != "play": continue
		for g in m.men: # a man on the ground, and another on his feet inside him
			if not (g.state in ["slide", "down"]) or g.job.out: continue
			var hip := bone(g, "Pelvis"); var top := bone(g, "Head")
			for r in m.men:
				if r == g or r.state in ["slide", "down", "hop"] or r.position.distance_to(g.position) > 2.5: continue
				var p := bone(r, "Pelvis"); var d := p.distance_to(Geometry2D.get_closest_point_to_segment(p, hip, top)); if d < 0.26 and (g.skel.global_transform * g.skel.get_bone_global_pose(0).origin).y < 0.5: through[[g, r, i / 90]] = through.get([g, r, i / 90], 0) + 1
	print("TACKLES seed %s: %s won %d, ball then with his own side %d | he runs again %s s after a standing tackle (9 in 10: %s), %s s after going down | men inside a man on the ground: %d times, %d pictures | the other man when he lost it: %s" % [a[1], n, won, kept, mid(idle), mid(idle, 0.9), mid(rest), through.size(), through.values().reduce(func(x, y): return x + y, 0), ends]); quit()
