# -- folder : a picture of every place, from the side and from behind his man (needs a screen)
extends SceneTree
func _init() -> void: go()
func go() -> void:
	var a := OS.get_cmdline_user_args(); var only := a.slice(1); RenderingServer.render_loop_enabled = false; seed(4); var m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame; m.set_process(false)
	for w: String in Place.LIST:
		if only.size() and w not in only: continue
		if w == "field": m._start(0)
		else:
			m._start(0); m.where = w; m._start(4)
		await process_frame
		for v in ([6, 0] if w == "field" else [2, 7]):
			m.view = v; m._idle = 0.0
			for i in 90: m.tick(1.0 / 60.0)
			m._process(0.0); RenderingServer.render_loop_enabled = true; await process_frame; await RenderingServer.frame_post_draw; root.get_texture().get_image().save_jpg("%s/%s_%d.jpg" % [a[0], w, v], 0.92); RenderingServer.render_loop_enabled = false
	quit()
