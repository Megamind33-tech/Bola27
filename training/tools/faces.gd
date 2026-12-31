# -- out.jpg : all twenty-two men of a match, face to face
extends SceneTree
func _init() -> void: _go()
func _go() -> void:
	var m = load("res://match.tscn").instantiate(); root.add_child(m); m.user = -1; m.idle = 99.0; for i in 20: await process_frame
	m.hud.visible = false; m.set_process(false); var c := Camera3D.new(); root.add_child(c); c.fov = 13.5; c.position = Vector3(12, 1.75, 0); c.look_at(Vector3(0, 1.62, 0)); c.make_current(); Runner.CLOSE = 0.0
	for i in 22: var r = m.men[i]; r.position = Vector3(0.0 if i < 11 else 0.9, 0, ((i % 11) - 5) * 0.46); r.facing = PI / 2; r.position.y = 0.42 if i < 11 else 0.0; r.step(0.016)
	c.position.y = 1.95; c.look_at(Vector3(0.4, 1.83, 0))
	for i in 4:
		await process_frame; for r in m.men: r.seen_from(c)
	await RenderingServer.frame_post_draw; root.get_texture().get_image().save_jpg(OS.get_cmdline_user_args()[0], 0.95); quit()
