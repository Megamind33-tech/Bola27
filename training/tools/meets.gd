# meets.gd -- seed n fps : a pass is on its way to a man, high or along the ground, and his owner's thumb points away from it the whole time. Does he go to it, or run off to the boards?
extends SceneTree
func _init() -> void: go()
func go() -> void:
	var a := OS.get_cmdline_user_args(); seed(int(a[0])); var m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame; m.set_process(false); m.league.file = ""; m.show_.wants = 0; m.short = true; m.where = "roof"; m.rules = "street"; RenderingServer.render_loop_enabled = false; m.play_friendly(1.0); while m.show_.on: m.show_._stop()
	var f = m.fives; var tell := {"lob": [0, 0, 0], "side": [0, 0, 0]}; var n := int(a[1]); var out := []
	for i in n:
		f.phase = "play"; f.kickoff(0); f.opening = false; f.clock = 5.0; f.laws = null; var s = f.sides[0]; var kind: String = ["lob", "side"][i % 2]
		var from = s.men[1]; var to = s.men[2]; from.position = Vector3(randf_range(-14, -4) * s.dir, 0, randf_range(-6, 6)); to.position = from.position + Vector3(randf_range(11.0, 17.0) * s.dir, 0, randf_range(-5, 5)); s.men[3].position = Vector3(-16 * s.dir, 0, -9); for q in f.sides[1].men: q.position = Vector3(-18 * s.dir, 0, 4 + 1.5 * f.sides[1].men.find(q))
		from.facing = atan2(to.position.x - from.position.x, to.position.z - from.position.z); to.facing = PI / 2 * s.dir; m.man = from; f._own(from, false); f.ball.put(from.position + Vector3(sin(from.facing), 0, cos(from.facing)) * 0.4)
		for k in 12: m.tick(1.0 / 60); await process_frame
		from.touch.ask(kind, 0.5, to, true); var got := false; var far := 0.0; var gone := false; var start := Vector3.ZERO
		for k in 260:
			m._idle = 0.0; var w := Vector2(s.dir, 0) if k < 200 else Vector2.ZERO; m._stick = 1; m._thumb = w.rotated(-m._view_turn()); m.tick(1.0 / 60); await process_frame
			if f.holder == to and to.touch.coming and f.ball.spot.distance_to(to.position) > 2.5:
				if start == Vector3.ZERO: start = to.position
				far = maxf(far, (to.position.x - start.x) * s.dir)
			if f.holder == to and f.has(to): got = true; break
			if f.phase != "play": break
		tell[kind][0] += 1; tell[kind][1] += int(got); tell[kind][2] += int(far > 3.5); if not got or far > 3.5: out.append([i, kind, got, snappedf(far, 0.1), f.phase])
	m._stick = -1; print("MEETS [asked, has it, ran off from it] %s %s" % [tell, out]); quit(int(tell.lob[2] + tell.side[2] > 1 or tell.lob[1] * 10 < tell.lob[0] * 8))
