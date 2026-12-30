extends SceneTree
## Cut-out pictures of our own players in action, taken from played matches.
func _init(): go()
func go():
	await process_frame
	root.transparent_bg = true
	var g = (load("res://main.tscn") as PackedScene).instantiate(); root.add_child(g); g.set_physics_process(false); g.set_process(false); await process_frame
	var a := OS.get_cmdline_user_args(); var out: String = a[0]; var n := {}; RenderingServer.render_loop_enabled = false
	for seed_ in a.slice(1):
		g.new_match(false, int(seed_)); var last := {}
		for f in 60 * 75:
			g._physics_process(1 / 60.0)
			for i in 22:
				var o := 24 + i * 104; var kind := int(g.s[o + 5]); var fr := int(g.s[o + 6]); var tf := int(g.s[o + 8]); var p = g.squad[i]
				var want := ""
				if kind == 8 and absi(fr - tf) <= 1: want = "shot"
				elif kind == 13 and fr == 16: want = "slide"
				elif kind == 7 and absi(fr - tf) <= 1: want = "head"
				elif kind == 11 and i % 11 == 0 and fr == maxi(tf, 8): want = "save"
				elif kind in [1, 2] and p.pace > 5.6 and i % 11 > 0 and f % 7 == 0 and p.position.distance_to(g.ball.position) < 1.1: want = "run"
				if want == "" or n.get(want, 0) >= 6 or f - int(last.get(want, -999)) < 90 or want in ["slide", "head", "save"] and n.get(want, 0) >= 2: continue
				last[want] = f; n[want] = n.get(want, 0) + 1; await shoot(g, p, "%s_%s_%d" % [out, want, n[want]])
	print(n); quit()
func shoot(g, p, name: String) -> void:
	var was := {}
	for c in g.get_children():
		if c is Node3D and c != p and c != g.cam and c != g.ball and c != g.stage: was[c] = c.visible; c.visible = false
		if c is CanvasLayer: was[c] = c.visible; c.visible = false
	for c in g.stage.find_children("*", "GeometryInstance3D", true, false): was[c] = c.visible; c.visible = false
	g._sync(); p.visible = true; p.groom(true); var e: Environment = g.stage.find_children("*", "WorldEnvironment", true, false)[0].environment.duplicate(); e.background_mode = Environment.BG_CLEAR_COLOR; e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; e.glow_enabled = false; e.ambient_light_energy *= 1.9; g.cam.environment = e
	var c: Vector3 = (p.position + Vector3(0, 0.95, 0) + g.ball.position) * 0.5; if g.ball.position.distance_to(p.position) > 1.8: c = p.position + Vector3(0, 0.95, 0)
	c.y = maxf(c.y, 0.8)
	var d: Vector3 = p.facing.rotated(Vector3.UP, 0.5); g.cam.position = c + d * 6.6 + Vector3(0, -0.15, 0); g.cam.fov = 19; g.cam.look_at(c)
	was[p.shade] = true; p.shade.visible = false
	RenderingServer.render_loop_enabled = true
	for i in 3: await RenderingServer.frame_post_draw
	RenderingServer.render_loop_enabled = false
	root.get_texture().get_image().save_png(name + ".png"); p.groom(false); g.cam.environment = null
	for k in was: k.visible = was[k]
