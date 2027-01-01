# -- folder place seed seconds : a match at true speed as the player sees it, 30 pictures a second (needs a screen, --fixed-fps 60)
extends SceneTree
func _init() -> void: go()
func go() -> void:
	var a := OS.get_cmdline_user_args(); seed(int(a[2])); var m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame; RenderingServer.render_loop_enabled = false; m.set_process(false); m.league.file = ""; m.where = a[1]; m.play_friendly(1.5); m.place.go(a[1]); m.fives.by_itself = true; var n := 0 # needs --fixed-fps 60
	for i in 240 + int(float(a[3]) * 60):
		m._idle = 99.0; m._process(1.0 / 60); await process_frame
		if i < 240 or i % 2: continue
		RenderingServer.render_loop_enabled = true; await RenderingServer.frame_post_draw; root.get_texture().get_image().save_jpg("%s/%04d.jpg" % [a[0], n], 0.9); n += 1; RenderingServer.render_loop_enabled = false
	quit()
