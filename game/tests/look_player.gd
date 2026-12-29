extends SceneTree
const Stage := preload("res://scripts/stage.gd")
const Player := preload("res://scripts/player.gd")
func _initialize() -> void: _go()
func _go() -> void:
	var args := OS.get_cmdline_user_args(); var st = Stage.new(); st.night = not "--day" in args; root.add_child(st); RenderingServer.render_loop_enabled = false
	await process_frame
	var ps := []
	for i in 7:
		var p = Player.new(); root.add_child(p); p.dress(i % 2, i + 1, ["OSEI", "HALDEN", "MBEKI", "VARGA", "RUANO", "PERRIN", "KEITA"][i], i + 2); p.position = Vector3(i * 1.0 - 3.0, 0, 30); p.light_from(st.shadow_dirs()); p._idle = 0.9 * i; p._pose(0.0); ps.append(p)
	var c := Camera3D.new(); root.add_child(c); c.make_current(); c.near = 0.05; c.far = 400
	for s in [["line", Vector3(0, 1.2, 9.5), Vector3(0, .92, 0), 28.0], ["faceA", Vector3(-1.5, 1.72, 2.3), Vector3(-1.5, 1.62, 0), 37.0], ["faceB", Vector3(2.0, 1.72, 2.3), Vector3(1.8, 1.62, 0), 40.0], ["run", Vector3(1.6, .9, 3.0), Vector3(0, .95, 0), 38.0]]:
		if s[0] == "run":
			for i in 7: ps[i].position.x = 0.0 if i == 0 else 40.0
			ps[0]._gait = 5.9; ps[0]._going = 1.0; ps[0].phase = 0.18; ps[0]._pose(0.0)
		c.position = Vector3(0, 0, 30) + s[1]; c.look_at(Vector3(0, 0, 30) + s[2]); c.fov = s[3]; st.grow_blades(c.position, 5.0); RenderingServer.render_loop_enabled = true
		for i in 4: await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/p_%s.png" % [args[0], s[0]]); RenderingServer.render_loop_enabled = false
	quit()
