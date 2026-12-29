extends SceneTree
const Stage := preload("res://scripts/stage.gd")
const Player := preload("res://scripts/player.gd")
func _initialize() -> void: _go()
func _go() -> void:
	var dir := OS.get_cmdline_user_args()[0]; var st = Stage.new(); root.add_child(st)
	await process_frame
	var p = Player.new(); root.add_child(p); p.position = Vector3(0, 0, 30); p.light_from(st.shadow_dirs())
	var c := Camera3D.new(); root.add_child(c); c.make_current(); c.near = 0.05; c.far = 400
	for s in [["run", 0.12, Vector3(1.3, .55, 3.4), Vector3(0, .95, 0), 38.0], ["run", 0.40, Vector3(-3.2, 1.0, 1.4), Vector3(0, .95, 0), 38.0], ["kick", 1.40, Vector3(1.6, .8, 5.2), Vector3(-.2, .9, 1.4), 36.0], ["ready", 0.3, Vector3(.42, 1.68, .95), Vector3(0, 1.60, .05), 26.0]]:
		p.play(s[0], s[1], 0.0); p.tick(0.0001); var o: Vector3 = p.position + (Vector3(0, 0, 0))
		c.position = o + s[2]; c.look_at(o + s[3]); c.fov = s[4]; st.grow_blades(c.position, 5.0)
		for i in 4: await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/p_%s_%d.png" % [dir, s[0], int(s[1] * 100)])
	quit()
