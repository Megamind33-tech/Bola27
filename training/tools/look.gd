# -- folder place seed : the match as the player sees it, six pictures over a minute (needs a screen, --fixed-fps 60)
extends SceneTree
func _init() -> void: go()
func go() -> void:
	var a := OS.get_cmdline_user_args(); seed(int(a[2])); var m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame; RenderingServer.render_loop_enabled = false; m.set_process(false); m.league.file = ""; m.where = a[1]; m.play_friendly(1.25); m.place.go(a[1]); m.fives.by_itself = true
	for k in 6:
		for i in 600 if k else 300: m._idle = 99.0; m._process(1.0 / 60); await process_frame
		RenderingServer.render_loop_enabled = true; for i in 3: await process_frame
		await RenderingServer.frame_post_draw; root.get_texture().get_image().save_jpg("%s/%s_%d.jpg" % [a[0], a[1], k], 0.93); RenderingServer.render_loop_enabled = false
	quit()
