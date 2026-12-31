## Does the ball go through men? -- seed seconds [list]: how often it passes between somebody's feet, and how deep it is inside a leg, by what that man is doing with it.
extends SceneTree
func _init() -> void: _go()
func _go() -> void:
	var a := OS.get_cmdline_user_args(); seed(int(a[0])); var m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame; m.set_process(false); m._start(4); var f: Fives = m.fives; f.by_itself = true; RenderingServer.render_loop_enabled = false
	var side := {}; var through := {}; var inside := {}; var ticks := {}; var b: Ball = m.ball; var speeds := []
	for t in int(a[1]) * 60:
		m._idle = 50.0; m.tick(1.0 / 60.0); await process_frame
		for r in f.men:
			if b.held or b.spot.y > 0.35 or f.flat(b.spot - r.position).length() > 1.2 or r.state in ["slide", "rise"]: side.erase(r); continue
			var sk: Skeleton3D = r.skel; var who: String = ("coming" if r.touch.coming else "his") if r == f.holder else "kicker" if r == f._kicker and f._since < 0.5 else "keeper" if r == f.of(r).men[0] else "other"
			var l := f.flat(Flesh._at(sk, "L Foot").lerp(Flesh._at(sk, "L Toe0"), 0.5)); var o := f.flat(Flesh._at(sk, "R Foot").lerp(Flesh._at(sk, "R Toe0"), 0.5)); var p := f.flat(b.spot); var w := o - l; var s := signf(w.cross(p - l)); var k := (p - l).dot(w) / maxf(w.length_squared(), 0.0001)
			if side.has(r) and side[r] != s and k > 0.05 and k < 0.95 and w.length() > 0.1 and maxf(Flesh._at(sk, "L Foot").y, Flesh._at(sk, "R Foot").y) < 0.3: through[who] = through.get(who, 0) + 1; speeds.append("%s %.0f" % [who, b.vel.length()]); if a.size() > 2: print("  %.1f s %s: %s %s t %.2f pace %.1f ball %.1f, held %.2f s, kicked %.2f s ago, touch left %d trap %d asked %s, to his front %.2f side %.2f" % [t / 60.0, who, r.state, r.mind.act, r.mind.t, r.pace, b.vel.length(), f._held, f._since, r.touch.left, r.touch.trap, r.touch.asked, (b.spot - r.position).dot(Vector3(sin(r.facing), 0, cos(r.facing))), (b.spot - r.position).dot(Vector3(cos(r.facing), 0, -sin(r.facing)))])
			side[r] = s; ticks[who] = ticks.get(who, 0) + 1; var deep := 0.0
			for i in range(3, 9): var q: Array = Flesh.PARTS[i]; deep = maxf(deep, Ball.R + q[2] - b.spot.distance_to(Geometry3D.get_closest_point_to_segment(b.spot, Flesh._at(sk, q[0]), Flesh._at(sk, q[1]))))
			if deep > 0.05: inside[who] = inside.get(who, 0) + 1
	print("LEGS seed %s between the feet %s | in a leg by more than 5 cm %s of %s moments | %s" % [a[0], through, inside, ticks, speeds]); quit()
