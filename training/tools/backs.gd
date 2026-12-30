# -- out.jpg : four men from behind, for their numbers
extends SceneTree
func _init() -> void: _go()
func _go() -> void:
	var m = load("res://match.tscn").instantiate(); root.add_child(m); m.user = -1; m.idle = 99.0; for i in 20: await process_frame
	m.hud.visible = false; m.set_process(false); var c := Camera3D.new(); root.add_child(c); c.fov = 30; c.position = Vector3(-6, 1.6, 0); c.look_at(Vector3(0, 1.0, 0)); c.make_current()
	for q in [[0, 9, 0], [0, 10, 1], [1, 5, -1], [0, 1, -2]]: var r = m.sides[q[0]].men[q[1]]; r.position = Vector3(0, 0, q[2] * 0.95); r.facing = PI / 2; r.step(0.016)
	for i in 4:
		await process_frame; for r in m.men: r.seen_from(c)
	await RenderingServer.frame_post_draw; root.get_texture().get_image().save_jpg(OS.get_cmdline_user_args()[0], 0.95); quit()
