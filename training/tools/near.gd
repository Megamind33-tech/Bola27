# -- dir from seconds every seed : a camera that follows the ball closely, to judge the play frame by frame
extends SceneTree
func _init() -> void: _go()
func _go() -> void:
	var a := OS.get_cmdline_user_args(); seed(int(a[4])); var m = load("res://match.tscn").instantiate(); root.add_child(m); m.user = -1; m.idle = 99.0; RenderingServer.render_loop_enabled = false; var n := 0; var from := int(float(a[1]) * 60); var hid := false; var c := Camera3D.new(); root.add_child(c); c.fov = 21.5; var l := Label.new(); root.add_child(l); l.position = Vector2(8, 4); l.add_theme_font_size_override("font_size", 26)
	for t in from + int(float(a[2]) * 60):
		await process_frame
		if not hid: hid = true; m.hud.visible = false
		var p: Vector3 = m.ball.position; c.position = Vector3(p.x, 6.0, p.z + 17.0); c.look_at(Vector3(p.x, 0.7, p.z)); c.make_current()
		if t < from or (t - from) % int(a[3]): continue
		var h = m.holder; l.text = "%.2f %s" % [t / 60.0, "-" if h == null else "%s%d %s" % ["br"[h.job.side], h.job.no, h.state]]
		RenderingServer.render_loop_enabled = true; for r in m.men: r.seen_from(c)
		await RenderingServer.frame_post_draw; root.get_texture().get_image().save_jpg("%s/%04d.jpg" % [a[0], n], 0.93); n += 1; RenderingServer.render_loop_enabled = false
	quit()
