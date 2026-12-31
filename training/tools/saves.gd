# -- tries seed [film_dir try every most field_of_view] : shots at the keeper of a match, from everywhere. When he moves, how, how near his gloves get, what becomes of it, how long he is down.
extends SceneTree
func _init() -> void: _go()
static func bone(r: Runner, n: String) -> Vector3: return r.skel.global_transform * r.skel.get_bone_global_pose(r.skel.find_bone("Bip01 " + n)).origin
func _go() -> void:
	var a := OS.get_cmdline_user_args(); seed(int(a[1])); var g := RandomNumberGenerator.new(); g.seed = int(a[1]); var m = load("res://match.tscn").instantiate(); root.add_child(m); m.user = -1; m.idle = 99.0; RenderingServer.render_loop_enabled = false; await process_frame
	var film: int = int(a[3]) if a.size() > 3 else -1; var ev: int = int(a[4]) if a.size() > 4 else 4; var most: int = int(a[5]) if a.size() > 5 else 30; var view := float(a[6]) if a.size() > 6 else 9.0; var tot := {}; var c := Camera3D.new(); root.add_child(c); c.fov = 7.5; var hands := {}
	for s in m.sides: var r: Runner = s.gk; hands[r] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]; r.wear.modification_processed.connect(func(): hands[r] = [bone(r, "L Finger1"), bone(r, "R Finger1"), bone(r, "Pelvis")])
	for n in int(a[0]):
		var s = m.sides[n % 2]; var f = m.sides[1 - n % 2]; var k: Keeper = f.keeper; var gk: Runner = f.gk; m.phase = "play"; m._opening = false; m._drop()
		var d := g.randf_range(9.0, 26.0); var z := g.randf_range(-0.55, 0.55) * d; var p := Vector3(s.dir * (52.5 - d), 0, z); var r: Runner = s.men[[9, 10, 8, 7][n % 4]]
		for q in m.men: if q != r and q != gk and (q.position.distance_to(p) < 9.0 or q.position.x * s.dir > 26.0 and absf(q.position.z) < 12.0): m._place(q, Vector3(s.dir * g.randf_range(18, 34), 0, signf(q.position.z + 0.1) * g.randf_range(18, 28)), p)
		for q in 2: m._place(f.men[2 + q], p + Vector3(s.dir * 4.0, 0, (q * 2 - 1) * (3.5 + d * 0.12)), p) # two defenders, so that the shot is an ordinary one
		k.start(gk); k.side = s.dir; var h := Keeper.stand(Vector3(52.5 - d, 0, z * s.dir), 0.0, 0.105, 4.0); m._place(gk, Vector3(h.x * s.dir, 0, h.z * s.dir), p); m._place(r, p - Vector3(s.dir * 3.0, 0, 0), Vector3(s.dir * 52.5, 0, 0)); m.ball.held = false; m.ball.spot = p - Vector3(s.dir * 2.3, -0.11, 0); m.ball.vel = Vector3.ZERO; m.ball._hop = 0.0; m._own(r, false); k.start(gk)
		var score: int = s.score; var saves := k.saves; var beat := k.beaten; var caught := k.caught; var shot := -1; var go := -1; var near := 9.0; var path := ""; var asked := false; var clip := ""; var low := -1; var up := -1; var v := 0.0; var end := ""; var w := Vector3.ZERO; var pics := 0; var steps := 0; var st := ""; var slid := 0.0; var was := gk.position; var res := ""
		for i in 300:
			await process_frame
			if not asked and i > 25: asked = true; if m.holder == r: m._shoot(r, g.randf_range(0.2, 0.9))
			if shot < 0 and m.ball.vel.length() > 9.0 and m.ball.vel.x * s.dir > 6.0:
				shot = i; v = m.ball.vel.length(); st = gk.state; for q in m.ball.flight(150): if q.x * s.dir >= 52.5: w = q; break
			if shot >= 0:
				if low < 0: for q in 2: near = minf(near, hands[gk][q].distance_to(m.ball.spot))
				if go < 0 and not k._plan.is_empty(): go = i - shot; clip = "%s miss %.2f quick %.2f shift %.2f" % [k._plan[1], k._plan[6], k._plan[8], k._plan[4]]
				if hands[gk][2].y < 0.45 and low < 0: low = i
				if low >= 0 and up < 0 and i - low > 6 and hands[gk][2].y > 0.8: up = i
			if s.score > score: res = "GOAL"
			elif res == "" and k.caught > caught: res = "caught"
			elif res == "" and k.saves > saves: res = "parried"
			if not path.ends_with(gk.state + " "): path += gk.state + " "
			if n == film and (shot >= 0 or r.state == "kick") and pics < most and i % ev == 0 or n == film and pics > 0 and pics < most and i % ev == 0:
				var o := gk.position + Vector3(0, 0.9, 0); c.position = o + Vector3(-s.dir * 14.0, 7.0, 22.0); c.look_at(o); c.fov = view; c.current = true; m.hud.visible = false; gk.see(0); RenderingServer.render_loop_enabled = true; await process_frame; await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png("%s/%03d.png" % [a[2], pics]); RenderingServer.render_loop_enabled = false; m.cam.current = true; pics += 1
			if shot >= 0 and i - shot > 170 or m.phase not in ["play", "goal", "set", "dead"]: break
		if shot < 0: continue
		if res == "": res = "wide/over" if absf(w.z) > 3.8 or w.y > 2.5 or w == Vector3.ZERO else "blocked"
		tot[res] = tot.get(res, 0) + 1
		print("S seed %s try %d %s | %.0f m/s from %.0f m, at %.1f to the side, %.1f high | goes %.2f %s | gloves %.2f | down %.2f s up after %.2f | %s: %s" % [a[1], n, res, v, d, absf(w.z - gk.position.z) if false else absf(w.z), w.y, go / 60.0, clip, near, (low - shot) / 60.0 if low > 0 else -1.0, (up - low) / 60.0 if up > 0 else -1.0, st, path]); if n == film: break
	print("SHOTS seed %s %s" % [a[1], tot]); quit()
