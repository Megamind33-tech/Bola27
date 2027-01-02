# -- folder from to [clothes] : men side by side, whole and from near, by daylight: do arms and faces belong to each other, are they of different build? (needs a screen, --fixed-fps 60)
extends SceneTree
func _init() -> void: go()
func go() -> void:
	var a := OS.get_cmdline_user_args(); var from := int(a[1]); var to := int(a[2]); var w := Node3D.new(); root.add_child(w); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.42, 0.45, 0.47); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.80, 0.86, 1.0); e.ambient_light_energy = 0.6; e.tonemap_mode = Environment.TONE_MAPPER_FILMIC; var we := WorldEnvironment.new(); we.environment = e; w.add_child(we)
	var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(-48, 32, 0); l.light_energy = 1.25; l.light_color = Color(1.0, 0.98, 0.95); l.shadow_enabled = true; l.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL; l.directional_shadow_max_distance = 30.0; w.add_child(l)
	RenderingServer.render_loop_enabled = false; var men := []; var n := to - from
	for k in range(from, to): var r := Runner.new(); r.face = k; w.add_child(r); r.position = Vector3((k - from - (n - 1) * 0.5) * 0.95, 0, 0); men.append(r); r.facing = 0.0; if a.size() > 3: r.clothe(int(a[3]))
	for i in 20: await process_frame; for r in men: r.step(1.0 / 60.0); r.facing = 0.0; r.rotation.y = 0.0; r.near = -1; r.see(0)
	var cam := Camera3D.new(); w.add_child(cam); cam.current = true; cam.fov = 2.0 * rad_to_deg(atan(1.02 / 9.0)); cam.look_at_from_position(Vector3(0, 0.95, 9), Vector3(0, 0.95, 0))
	RenderingServer.render_loop_enabled = true; for i in 3: await process_frame
	await RenderingServer.frame_post_draw; root.get_texture().get_image().save_jpg("%s/line_%d.jpg" % [a[0], from], 0.94); quit()
