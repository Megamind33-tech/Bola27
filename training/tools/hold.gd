# -- out seed seconds : close pictures of the keeper with the ball in his hands
extends SceneTree
func _init() -> void: _go()
func _go() -> void:
	var a := OS.get_cmdline_user_args(); seed(int(a[1])); var m = load("res://main.tscn").instantiate(); m.drill = "pass"; root.add_child(m); await process_frame; m._keep(true); m._idle = 99.0; var n := 0; var last := ""
	for c in m.get_children(): if c is CanvasLayer: c.visible = false
	RenderingServer.render_loop_enabled = false; var gap := 0 # needs --fixed-fps 60
	for t in int(a[2]) * 60:
		await process_frame; gap -= 1; var b = null
		for q in m.balls: if q.held and q.visible: b = q
		if b == null or gap > 0: continue
		var c := Camera3D.new(); m.add_child(c); var y: float = m.mate.facing + (0.9 if n % 2 else -0.5); var p: Vector3 = b.global_position; c.global_position = p + Vector3(sin(y), 0.15, cos(y)) * 1.9; c.look_at(p); c.fov = 36; c.current = true; m.set_process(false)
		RenderingServer.render_loop_enabled = true; await RenderingServer.frame_post_draw; root.get_viewport().get_texture().get_image().save_jpg("%s/%s_%02d_%s_%.2f.jpg" % [a[0], a[1], n, m.mate.mind.act, m.mate.mind.t], 0.94); RenderingServer.render_loop_enabled = false; m.set_process(true); c.queue_free(); n += 1; gap = 14
	quit()
