extends SceneTree
func _init(): go()
func go():
	await process_frame
	root.transparent_bg = true; var st = load("res://scripts/stage.gd").new(); root.add_child(st); var cam = Camera3D.new(); root.add_child(cam); cam.current = true; cam.fov = 15; cam.near = 0.05
	await process_frame
	for c in st.find_children("*", "GeometryInstance3D", true, false): c.visible = false
	var e: Environment = st.find_children("*", "WorldEnvironment", true, false)[0].environment.duplicate(); e.background_mode = Environment.BG_CLEAR_COLOR; e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; e.ambient_light_energy *= 1.5; e.glow_enabled = false; cam.environment = e
	var P = load("res://scripts/player.gd")
	for i in 22:
		var p = P.new(); root.add_child(p); p.dress(i / 11, i % 11, "", 9); p.light_from(st.shadow_dirs()); p.shade.visible = false; p.alert = 0.0; p.resting = true; p.position = Vector3(0, 0, 30); p.turn_to(Vector3(0.12, 0, 1).normalized(), 1.0); p.groom(true)
		for f in 40: p.move(Vector3.ZERO, 1 / 60.0)
		p.shade.visible = false; var o: Vector3 = p.eyes() + Vector3(0, -0.10, 0); cam.position = o + Vector3(0, 0.03, 2.35); cam.look_at(o)
		for k in 3: await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0] + "%d_%d.png" % [i / 11, i % 11]); p.free()
	quit()
