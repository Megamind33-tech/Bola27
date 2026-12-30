# -- out.png : his three bodies side by side, as they are seen: close, whole, far; four moments
extends SceneTree
func _init() -> void: _go()
func _go() -> void:
	var m = load("res://main.tscn").instantiate(); m.drill = "pass"; root.add_child(m); await process_frame; seed(4); m._idle = 99.0
	for c in m.get_children(): if c is CanvasLayer: c.visible = false
	var cam := Camera3D.new(); m.add_child(cam); cam.fov = 26; RenderingServer.render_loop_enabled = false; var all := Image.create(1800, 2000, false, Image.FORMAT_RGB8); var row := 0
	for t in 700:
		await process_frame
		if t not in [150, 290, 430, 610]: continue
		RenderingServer.render_loop_enabled = true; m.set_process(false)
		for n in 3:
			var r = m.man; r.see(n); cam.position = r.position + Vector3(2.6, 1.3, 4.0).rotated(Vector3.UP, row * 1.4); cam.look_at(r.position + Vector3.UP * 0.95); cam.current = true; r.step(0.0001); await process_frame; r.see(n); r.step(0.0001); await RenderingServer.frame_post_draw
			var i := root.get_texture().get_image(); i.convert(Image.FORMAT_RGB8); i.resize(int(i.get_width() * 500.0 / i.get_height()), 500); all.blit_rect(i, Rect2i((i.get_width() - 600) / 2, 0, 600, 500), Vector2i(n * 600, row * 500))
		m.set_process(true); row += 1; RenderingServer.render_loop_enabled = false
	all.save_jpg(OS.get_cmdline_user_args()[0], 0.9); quit()
