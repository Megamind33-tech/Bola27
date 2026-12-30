# approved man (left) and phone man (right) in the app's own light: -- out dist height yaw
extends SceneTree
func _init() -> void: _go()
func _go() -> void:
	var a := OS.get_cmdline_user_args(); var m = load("res://main.tscn").instantiate(); m.drill = "run"; root.add_child(m); await process_frame; m.set_process(false)
	for c in m.get_children(): if c is CanvasLayer: c.visible = false
	m.man.visible = false; m.ball.visible = false
	var full = load("res://master/man.gd").new(); m.add_child(full); var lite = load("res://scripts/looks.gd").make(""); m.add_child(lite); var at := Vector3(-24, 0, 4)
	RenderingServer.render_loop_enabled = false # needs --fixed-fps 60
	var i := 0
	for yaw in [30.0, 140.0]:
		for g in [full, lite]:
			full.visible = g == full; lite.visible = g == lite; g.position = at; g.rotation.y = deg_to_rad(yaw)
			var c := Camera3D.new(); m.add_child(c); var look := at + Vector3(0, float(a[2]), 0); c.global_position = look + Vector3(sin(deg_to_rad(yaw + float(a[3]))), 0.05, cos(deg_to_rad(yaw + float(a[3])))) * float(a[1]); c.look_at(look); c.fov = 24; c.current = true
			RenderingServer.render_loop_enabled = true; for k in 4: await RenderingServer.frame_post_draw
			root.get_viewport().get_texture().get_image().save_png("%s_%d.png" % [a[0], i]); i += 1; RenderingServer.render_loop_enabled = false; c.queue_free()
	quit()
