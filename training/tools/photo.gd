# -- folder : a picture of every man as he is in the game, for the pages; then art/photos.py (needs a screen, --fixed-fps 60)
extends SceneTree
const GLOVED := [0, 5, 8, 11, 19, 24, 36, 46] ## the goalkeepers' faces
func _init() -> void: go()
func go() -> void:
	var o: String = OS.get_cmdline_user_args()[0]; RenderingServer.render_loop_enabled = false; seed(5); var m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame; m.set_process(false); var st := Studio.new(m.menu); st._stand(); st.view.size = Vector2i(960, 1080); st.view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	for l in st.view.find_children("*", "DirectionalLight3D", true, false): l.queue_free()
	for q in [[Vector3(-32, 38, 0), Color(1.0, 0.96, 0.90), 0.78, true], [Vector3(-12, -60, 0), Color(0.82, 0.90, 1.0), 0.30, false], [Vector3(-25, 165, 0), Color(0.75, 0.86, 1.0), 0.75, false]]:
		var l := DirectionalLight3D.new(); l.rotation_degrees = q[0]; l.light_color = q[1]; l.light_energy = q[2]; l.shadow_enabled = q[3]; l.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL; l.directional_shadow_max_distance = 5.2; l.shadow_blur = 2.0; l.shadow_opacity = 0.7; st.view.add_child(l)
	st.view.find_children("*", "WorldEnvironment", true, false)[0].environment.ambient_light_energy = 0.42
	st.cam.projection = Camera3D.PROJECTION_PERSPECTIVE; st.cam.fov = 2.0 * rad_to_deg(atan(0.35 / 4.0)); var r := st.man; var neck := r.skel.find_bone("Bip01 Neck"); var hold := {}
	var some := OS.get_cmdline_user_args(); var from := int(some[1]) if some.size() > 1 else 0; var to := int(some[2]) if some.size() > 2 else Men.MANY # only these; the big pictures come with the last
	for k in range(from, to):
		r.recast(k); r.number = 0; r.paint({"shirt": Vector3(0.012, 0.050, 0.27) if k not in GLOVED else Vector3(0.52, 0.50, 0.05), "second": Vector3(0.012, 0.050, 0.27), "trim": Vector3(0.70, 0.70, 0.70), "design": 0, "worn": 0.0, "number": 0})
		r.mind._enter("idle", 0.25, 0.0)
		for i in 14:
			if r.mood: r.mood.set_ = Vector4.ZERO; r.mood.now = Vector4.ZERO; r.mood._next = 9.0; r.mood._blink = 0.0; r.mood.mirror = Vector3(0, 1.66, 4.0)
			r.step(1.0 / 60); r.mind.facing = 0.10; r.rotation.y = 0.10; r.position = Vector3.ZERO; r.mind.pos = Vector3.ZERO; r.see(0); await process_frame
		var n := r.skel.global_transform * r.skel.get_bone_global_pose(neck).origin; var at := Vector3(n.x - 0.008, n.y + 0.012, n.z); st.cam.look_at_from_position(at + Vector3(0, 0, 4.0), at)
		RenderingServer.render_loop_enabled = true; for i in 3: await process_frame
		await RenderingServer.frame_post_draw; st.view.get_texture().get_image().save_png("%s/%d.png" % [o, k]); RenderingServer.render_loop_enabled = false
	if from < to and (to < Men.MANY or from > 0): quit(); return # 48 48: the big ones alone
	for q in [["blue", 1, 2, m.club.look(), ["kick_side", -0.10, 0.45]], ["red", 2, 17, Kit.side(Fives.RIVAL), ["kick_wide", -0.12, -0.5]], ["keep", 0, 5, m.club.look(), ["gk_catch", 0.0, 0.35]]]:
		var h := Hero.new(); root.add_child(h); var was: int = m.club.plays[q[1]]; m.club.plays[q[1]] = q[2]; h.pose(m.club, q[1], q[3], q[4]); m.club.plays[q[1]] = was; RenderingServer.render_loop_enabled = true; for i in 18: await process_frame
		await RenderingServer.frame_post_draw; h.get_texture().get_image().save_png("%s/%s.png" % [o, q[0]]); RenderingServer.render_loop_enabled = false; h.queue_free()
	quit()
