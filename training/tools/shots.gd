# -- dir scene_seconds_from seconds every_ticks seed [close] : pictures of a match led by the game, through its own camera
extends SceneTree
func _init() -> void: _go()
func _go() -> void:
	var a := OS.get_cmdline_user_args(); seed(int(a[4])); var m = load("res://match.tscn").instantiate(); root.add_child(m); m.user = -1; m.idle = 99.0; RenderingServer.render_loop_enabled = false; var n := 0; var from := int(float(a[1]) * 60)
	if a.size() > 5 and a[5] == "user": m.user = 0
	for t in from + int(float(a[2]) * 60):
		await process_frame
		if t < from or (t - from) % int(a[3]): continue
		RenderingServer.render_loop_enabled = true; await RenderingServer.frame_post_draw; root.get_texture().get_image().save_jpg("%s/%04d.jpg" % [a[0], n], 0.93); n += 1; RenderingServer.render_loop_enabled = false
	quit()
