# -- place seed seconds : what a picture of a match weighs: triangles, calls and memory as the drawing counts them, and the time a picture takes here (no graphics chip: only good for comparing two versions). Needs a screen and --fixed-fps 60
extends SceneTree
func _init() -> void: go()
func go() -> void:
	var a := OS.get_cmdline_user_args(); seed(int(a[1])); var t0 := Time.get_ticks_msec(); var m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame; RenderingServer.render_loop_enabled = false; m.set_process(false); m.league.file = ""; m.where = a[0]; m.play_friendly(1.5); m.place.go(a[0]); m.fives.by_itself = true; var got := [[], [], [], []]; var up := Time.get_ticks_msec() - t0
	for i in 240 + int(float(a[2]) * 60):
		m._idle = 99.0; m._process(1.0 / 60); await process_frame
		if i < 240 or i % 60: continue
		RenderingServer.render_loop_enabled = true; var best := 1e9
		for again in 6: var t := Time.get_ticks_usec(); await RenderingServer.frame_post_draw; root.get_texture().get_image(); best = minf(best, (Time.get_ticks_usec() - t) / 1000.0) # the same picture, its quickest drawing: the rest is other work on this computer
		got[0].append(best); RenderingServer.render_loop_enabled = false
		got[1].append(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000.0); got[2].append(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)); got[3].append(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576.0)
	var mid := func(x: Array) -> float: x.sort(); return x[x.size() / 2]
	print("WEIGHT %s: picture %.1f ms here, %.0f thousand triangles (most %.0f), %d calls, pictures %.0f MB, shapes %.0f MB | ready after %d ms" % [a[0], mid.call(got[0]), mid.call(got[1]), got[1][-1], mid.call(got[2]), mid.call(got[3]), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED) / 1048576.0, up]); quit()
