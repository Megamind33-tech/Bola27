# -- drill seconds_from seconds_to every yaw dist out who : pictures of the man in the app, playing by himself
extends SceneTree
func _init() -> void: _go()
func _go() -> void:
	var a := OS.get_cmdline_user_args(); seed(int(a[8]) if a.size() > 8 else 2); var m = load("res://main.tscn").instantiate(); m.drill = "pass" if a[0] in ["keep", "duel", "cross"] else a[0]; root.add_child(m); await process_frame
	for c in m.get_children(): if c is CanvasLayer: c.visible = false
	if a[0] == "keep": m._keep(true)
	RenderingServer.render_loop_enabled = false; var n := 0; var t := 0; var from := int(float(a[1]) * 60); var to := int(float(a[2]) * 60); m._idle = 99.0 if "_idle" in m else 0.0
	while t < to:
		await process_frame; t += 1
		if t >= from and (t - from) % int(a[3]) == 0:
			var r = m.mate if a[7] == "mate" else m.man; var y: float = deg_to_rad(float(a[4])) + r.facing; var c := Camera3D.new(); m.add_child(c); var look: Vector3 = r.global_position + Vector3(0, 0.95, 0); c.global_position = look + Vector3(sin(y), 0.12, cos(y)) * float(a[5]); c.look_at(look); c.fov = 26; c.current = true
			RenderingServer.render_loop_enabled = true; await RenderingServer.frame_post_draw; t += 1; root.get_viewport().get_texture().get_image().save_jpg("%s/%04d.jpg" % [a[6], n], 0.94); n += 1; RenderingServer.render_loop_enabled = false; c.queue_free()
	quit()
