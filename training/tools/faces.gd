# -- folder from to [joy] [angle] : heads from near, eight in a row, with a shut mouth or shouting for joy (needs a screen, --fixed-fps 60)
extends SceneTree
func _init() -> void: go()
func go() -> void:
	await process_frame
	var a := OS.get_cmdline_user_args(); var from := int(a[1]); var to := int(a[2]); var joy := float(a[3]) if a.size() > 3 else 0.0; var turn := float(a[4]) if a.size() > 4 else 0.3
	var w := Node3D.new(); root.add_child(w); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.42, 0.45, 0.47); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.80, 0.86, 1.0); e.ambient_light_energy = 0.5; e.tonemap_mode = Environment.TONE_MAPPER_FILMIC; var we := WorldEnvironment.new(); we.environment = e; w.add_child(we)
	var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(-38, 40, 0); l.light_energy = 0.95; l.light_color = Color(1.0, 0.98, 0.95); l.shadow_enabled = true; l.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL; l.directional_shadow_max_distance = 6.0; w.add_child(l)
	RenderingServer.render_loop_enabled = false; var r := Runner.new(); r.face = from; w.add_child(r); var cam := Camera3D.new(); w.add_child(cam); cam.current = true; cam.fov = 11.0
	var one := Vector2i(root.size.y, root.size.y); var all := Image.create(one.x * (to - from), one.y, false, Image.FORMAT_RGB8)
	for k in range(from, to):
		r.recast(k)
		for i in 14:
			if r.mood: r.mood.set_ = Vector4(0, joy, 0, 0); r.mood._next = 9.0; r.mood._blink = 0.0
			await process_frame; r.step(1.0 / 60.0); r.facing = 0.0; r.rotation.y = 0.0; r.position = Vector3.ZERO; r.near = -1; r.see(0)
			if r.mood: r.mood.mirror = Vector3(sin(turn), 1.66, cos(turn)) * 2.0
		var at := r.skel.global_transform * r.skel.get_bone_global_pose(r.skel.find_bone("Bip01 Head")).origin + Vector3(0, 0.03, 0.0); cam.look_at_from_position(at + Vector3(sin(turn), 0.0, cos(turn)) * 1.75, at)
		RenderingServer.render_loop_enabled = true; for i in 2: await process_frame
		await RenderingServer.frame_post_draw; var p := root.get_texture().get_image(); p.convert(Image.FORMAT_RGB8); all.blit_rect(p, Rect2i(Vector2i((p.get_width() - one.x) / 2, 0), one), Vector2i(one.x * (k - from), 0)); RenderingServer.render_loop_enabled = false
	all.save_jpg("%s/faces_%d.jpg" % [a[0], from], 0.93); quit()
