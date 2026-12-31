# -- folder seed [every nth picture] : a goal and what the men do after it, ten pictures a second (needs a screen, --fixed-fps 60)
extends SceneTree
func _init() -> void: go()
func go() -> void:
	var a := OS.get_cmdline_user_args(); var n := int(a[1]); RenderingServer.render_loop_enabled = false; seed(n); var m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame; m.set_process(false); m.play_friendly(0.5); var f: Fives = m.fives
	for i in 200: m._idle = 0.0; m._process(1.0 / 60); await process_frame
	f.opening = false; f._drop(); f._kicker = f.sides[n % 2].men[1 + n % 3]; f._shot = f._kicker.position; f.last = n % 2; f.fast = 21.0; f.ball.put(Vector3(17.5 * f.sides[n % 2].dir, 0, 1.0)); f.ball.vel = Vector3(17 * f.sides[n % 2].dir, 0, 0.3); var k := 0; var gap := 9.0; var who := ""
	for i in 520:
		m._idle = 0.0; m._process(1.0 / 60); await process_frame
		if f.phase == "goal" and f._t > 1.0:
			for r in f.men:
				for q in f.men:
					var d: float = f.flat(r.position - q.position).length()
					if r != q and d < gap: gap = d; who = "%s-%s at %.1f %s/%s" % [r.number, q.number, f._t, r.state, q.state]
		if f.phase == "goal" and i % (int(a[2]) if a.size() > 2 else 6) == 0:
			for r in f.men: if i % 60 == 0 and r == f.hero: print("%.1f %s %s pace %.1f" % [f._t, r.state, r.mind.act, r.mind.pace])
			RenderingServer.render_loop_enabled = true; await process_frame; await RenderingServer.frame_post_draw; root.get_texture().get_image().save_jpg("%s/%03d.jpg" % [a[0], k], 0.9); RenderingServer.render_loop_enabled = false; k += 1
		if m.replay.on: break
	print("JOY nearest two men %.2f m %s " % [gap, who], f.hero.mind.act, " glad ", f._glad.size(), " pictures ", k); quit()
