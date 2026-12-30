extends SceneTree
func _init(): go()
func _plain(k: Dictionary, c: String) -> Dictionary: ## one colour all over: once white and once black, so that menu_art.py can tell the shirt from the man
	var q := k.duplicate(); q.pattern = 5; for n in ["main", "second", "trim", "sleeve", "shorts", "side"]: q[n] = Color(c)
	return q
func go():
	await process_frame
	root.transparent_bg = true; var st = load("res://scripts/stage.gd").new(); root.add_child(st); var cam = Camera3D.new(); root.add_child(cam); cam.current = true; cam.fov = 15; cam.near = 0.05
	await process_frame
	for c in st.find_children("*", "GeometryInstance3D", true, false): c.visible = false
	var e: Environment = st.find_children("*", "WorldEnvironment", true, false)[0].environment.duplicate(); e.background_mode = Environment.BG_CLEAR_COLOR; e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; e.ambient_light_energy *= 1.5; e.glow_enabled = false; cam.environment = e
	var P = load("res://scripts/player.gd")
	var F = load("res://scripts/fixture.gd"); F.ready(); F.print_kits(root); for q in 4: await process_frame
	for q: Array in range(24).map(func(n: int) -> Array: return [n, 1.0, ""]) + [12, 14, 15, 18, 22].map(func(n: int) -> Array: return [n, 0.44, "d"]): # twelve heads, the same twelve with a fade, and five of those in a dark skin
		var i: int = q[0]
		var m: Dictionary = F.sides[0].men[5].duplicate(); m.look = [i, q[1]]; m.name = "Man %d" % i; m.cm = 181
		P._mats.clear(); var p = P.new(); root.add_child(p); p.dress_man(0, i, m, _plain(F.sides[0].kit, OS.get_cmdline_user_args()[1]), F.marks[0][5], F.fronts[0]); p.light_from(st.shadow_dirs()); p.shade.visible = false; p.alert = 0.0; p.resting = true; p.position = Vector3(0, 0, 30); p.turn_to(Vector3(0.12, 0, 1).normalized(), 1.0); p.groom(true)
		p._clip = 0; p._way = Vector3.ZERO
		for f in 40: p.move(Vector3.ZERO, 1 / 60.0)
		p.shade.visible = false; var o: Vector3 = p.eyes() + Vector3(0, -0.10, 0); var b: Basis = p.global_basis * p.body.get_bone_global_pose(p.body.find_bone("head")).basis.orthonormalized(); var to: Vector3 = (b * (p.body.get_bone_global_rest(p.body.find_bone("head")).basis.orthonormalized().inverse() * Vector3(0, 0, 1))).normalized(); to = (to + Vector3(0.14, 0, 0).rotated(Vector3.UP, atan2(to.x, to.z))).normalized(); cam.position = o + to * 2.35 + Vector3(0, 0.03, 0); cam.look_at(o)
		for k in 3: await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0] + "%d%s.png" % [i, q[2]]); p.free()
	quit()
