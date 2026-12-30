# his head from four sides at one distance, the head kept the same size in the picture: -- out dist [second man]
extends SceneTree
func _init() -> void: _go()
func _go() -> void:
	var a := OS.get_cmdline_user_args(); var m = load("res://main.tscn").instantiate(); m.drill = "run"; root.add_child(m); await process_frame; m.set_process(false)
	for c in m.get_children(): if c is CanvasLayer: c.visible = false
	m.man.visible = false; m.ball.visible = false; var g = load("res://scripts/looks.gd").make("x" if a.size() > 2 else ""); m.add_child(g); var at := Vector3(-24, 0, 4); g.position = at; g.rotation.y = 0.5
	RenderingServer.render_loop_enabled = false # needs --fixed-fps 60
	var i := 0; var look := at + Vector3(0, 1.73, 0.03); var cam := Camera3D.new(); m.add_child(cam); cam.fov = rad_to_deg(2.0 * atan(0.17 / float(a[1]))); cam.current = true
	for yaw in [25.0, 90.0, 180.0, -45.0]:
		var w: float = deg_to_rad(yaw) + 0.5; cam.global_position = look + Vector3(sin(w), 0.12, cos(w)) * float(a[1]); cam.look_at(look)
		RenderingServer.render_loop_enabled = true; for k in 3: await RenderingServer.frame_post_draw
		root.get_viewport().get_texture().get_image().save_png("%s_%d.png" % [a[0], i]); i += 1; RenderingServer.render_loop_enabled = false
	quit()
