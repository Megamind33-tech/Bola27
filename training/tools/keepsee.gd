# -- folder [bare] : a goalkeeper from near: front, side, back, arms out and diving, in the stadium. bare: without the shadow he throws on himself (needs a screen, --fixed-fps 60; drawing is off between pictures)
extends SceneTree
func _init() -> void: go()
func go() -> void:
	var out := OS.get_cmdline_user_args()[0]; seed(4); var m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame; RenderingServer.render_loop_enabled = false; m.set_process(false); m.league.file = ""; m.where = "stadium"; m.play_friendly(1.25); m.place.mood = "clear"; m.place.go("stadium"); m.fives.by_itself = true
	for i in 120: m._idle = 99.0; m._process(1.0 / 60); if i % 8 == 0: await process_frame
	for c in root.find_children("*", "Control", true, false): c.visible = false
	var cam := Camera3D.new(); root.add_child(cam); cam.current = true; cam.fov = 26.0; var all: Array = m.fives.men; for o in all: o.visible = false
	var g: Runner = all[0]; g.visible = true; var bare := "bare" in OS.get_cmdline_user_args()
	for q in [["front", 0.35, "idle", 0.0], ["side", 1.7, "idle", 0.0], ["back", PI, "idle", 0.0], ["run", 0.35, "run", 0.25], ["dive", 0.0, "gk_dive", 0.6], ["throw", 0.35, "gk_throw", 0.6]]:
		stand(g, Vector3(0, 0, 4), q[1]); if q[2] != "idle": g.show_at(q[2], q[3]); g.skel.advance(1.0 / 60.0)
		if bare: for c in g._parts: c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var at: Vector3 = g.position + Vector3.UP * 1.2; if q[2] == "gk_dive": at = g.skel.global_transform * g.skel.get_bone_global_pose(g.skel.find_bone("Bip01 Spine2")).origin
		cam.look_at_from_position(at + Vector3(0, 0.15, 2.6), at); await snap("%s/keeper_%s.png" % [out, q[0]])
	quit()
func snap(p: String) -> void:
	RenderingServer.render_loop_enabled = true; for i in 2: await process_frame
	await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png(p); RenderingServer.render_loop_enabled = false
func stand(r: Runner, at: Vector3, turn: float) -> void:
	r.near = -1; r.see(0); r.facing = turn; r.rotation.y = turn; r.position = at; r.mind.pos = at; r.show_at("idle", 0.0)
	for o in r.skel.get_children(): if o is SkeletonModifier3D: o.active = o == r.settle or o == r.wear
	r.skel.advance(1.0 / 60.0)
