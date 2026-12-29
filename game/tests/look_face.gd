extends SceneTree
## Portraits under the floodlights: godot --path game -s tests/look_face.gd -- /folder first count [--day]
const Stage := preload("res://scripts/stage.gd")
const Player := preload("res://scripts/player.gd")
func _initialize() -> void: _go()
func _go() -> void:
	var a := OS.get_cmdline_user_args(); var st = Stage.new(); st.night = not "--day" in a; root.add_child(st); RenderingServer.render_loop_enabled = false; await process_frame
	var c := Camera3D.new(); root.add_child(c); c.make_current(); c.near = 0.05; c.far = 400; st.lens(c, 2.6)
	for i in range(int(a[1]), int(a[1]) + int(a[2])):
		var p = Player.new(); root.add_child(p); p.dress(i / 11, i % 11, "SOLEKO", 10); p.position = Vector3(0, 0, 30); p.light_from(st.shadow_dirs()); p._idle = 1.3; p._pose(0.0); p.groom(true)
		for k in a: if k.begins_with("--look="): p._look(k.trim_prefix("--look="), 1.0)
		var e: Vector3 = p.eyes(); c.fov = 11.5; c.position = e + Vector3(0.75, -0.12, 2.5); c.look_at(e + Vector3(0, -0.02, 0)); RenderingServer.render_loop_enabled = true
		for k in 4: await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%d.png" % [a[0], i]); RenderingServer.render_loop_enabled = false; p.queue_free(); await process_frame
	quit()
