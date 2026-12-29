extends SceneTree
const Player := preload("res://scripts/player.gd")
func _initialize() -> void: _go()
func _go() -> void:
	var args := OS.get_cmdline_user_args(); RenderingServer.set_default_clear_color(Color(.45, .47, .5)); RenderingServer.render_loop_enabled = false
	var l := DirectionalLight3D.new(); root.add_child(l); l.rotation = Vector3(-.8, .5, 0); l.shadow_enabled = false; var e := WorldEnvironment.new(); e.environment = Environment.new(); e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.environment.ambient_light_color = Color(.6, .6, .65); root.add_child(e)
	await process_frame
	var k := 0
	for row in 2:
		for i in 7:
			var p = Player.new(); root.add_child(p); p.dress(0, 1 + i, "A", 2); p.position = Vector3(i * 1.15, -row * 2.1, 0); p.shade.visible = false; p.rotation.y = 0.0 if row == 0 else PI / 2
			if i < 5: p._gait = [1.35, 2.9, 2.9, 5.9, 5.9][i]; p._going = 1.0; p.phase = [0.1, 0.1, 0.4, 0.1, 0.35][i]
			elif i == 6: p._acting = 1.0; p._t = p.info.hit
			p._pose(0.0)
	var c := Camera3D.new(); root.add_child(c); c.make_current(); c.position = Vector3(3.45, -.1, 14); c.fov = 18; RenderingServer.render_loop_enabled = true
	for i in 4: await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(args[0]); quit()
