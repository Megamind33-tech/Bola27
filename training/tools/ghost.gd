# -- seconds seed [list] : every time the ball changes its way or speed in play, how near did a man come to it, two pictures before to two after? Finds balls moved by nobody.
extends SceneTree
const PARTS := ["L Foot", "R Foot", "L Toe0", "R Toe0", "L Calf", "R Calf", "L Thigh", "R Thigh", "Spine", "Spine2", "Neck", "Head", "L Hand", "R Hand"]
const FAR := 0.18 ## from the bone to the skin of the ball: farther than a boot or a shin is thick
func _init() -> void: _go()
func _go() -> void:
	var a := OS.get_cmdline_user_args(); seed(int(a[1])); var m = load("res://match.tscn").instantiate(); root.add_child(m); m.user = -1; m.idle = 99.0; RenderingServer.render_loop_enabled = false; await process_frame
	var at_ := {} # where his parts are as they are drawn, after every correction, in the last pictures
	for r in m.men:
		var ids := PARTS.map(func(q): return r.skel.find_bone("Bip01 " + q)).filter(func(k): return k >= 0); at_[r] = []
		r.skel.skeleton_updated.connect(func(): at_[r].append([Engine.get_process_frames(), ids.map(func(k): return r.skel.global_transform * r.skel.get_bone_global_pose(k).origin)]); if at_[r].size() > 7: at_[r].pop_front())
	var v0: Vector3 = m.ball.vel; var p0: Vector3 = m.ball.spot; var h0: float = m.ball._hop; var open := []; var all := []; var why := {}
	for i in int(float(a[0]) * 60):
		await process_frame
		var b = m.ball; var v: Vector3 = b.vel; var p: Vector3 = b.spot; var now := Engine.get_process_frames()
		for e in open.duplicate():
			if now - e.f < 2: continue
			open.erase(e); var best := 9.0; var who = null; var part := ""
			for r in m.men:
				if r.job.out: continue
				for s in at_[r]:
					if absi(s[0] - e.f) > 2: continue
					for q in s[1].size(): # to the line it moved along in that picture
						var d: float = s[1][q].distance_to(Geometry3D.get_closest_point_to_segment(s[1][q], e.p0, e.p)) - 0.11
						if d < best: best = d; who = r; part = PARTS[q]
			if best > 0.6 and e.v < e.v0 or best > FAR and absf(e.v / maxf(e.v0, 0.1) - 0.837) < 0.03: continue # it bounces on the grass, or meets the net
			all.append(best)
			if best > FAR: why[e.why] = why.get(e.why, 0) + 1
			if best > FAR and a.size() > 2: print("GH %s %.2f s gap %.2f %s of %s | %s | speed %.1f -> %.1f height %.1f" % [a[1], e.t, best, part, who.state if who else "nobody", e.why, e.v0, e.v, e.p.y])
		if m.phase in ["play", "set", "kickoff"] and not b.held and Vector2(v.x - v0.x, v.z - v0.z).length() > 1.0:
			var h = m.holder; var t = h.touch if h else null
			open.append({f = now, t = i / 60.0, p0 = p0, p = p, v0 = v0.length(), v = v.length(), why = "nobody's" if h == null else "%s no %d %s%s" % [h.state, h.job.no, "takes it" if t.trap > -99 else "strikes" if h.state == "kick" else "touch ", t.why if h.state != "kick" and t.trap <= -99 else ""]})
		v0 = v; p0 = p
	all.sort(); var n := all.size(); print("GHOST seed %s: ball met %d times | gap half %.2f, 9 in 10 %.2f, most %.2f | farther than %.2f m: %d" % [a[1], n, all[n / 2] if n else -1.0, all[int(n * 0.9)] if n else -1.0, all[-1] if n else -1.0, FAR, why.values().reduce(func(x, y): return x + y, 0)]); quit()
