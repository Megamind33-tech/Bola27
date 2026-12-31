# -- folder seed seconds [state ...] : every goalkeeper's action in a real match, eight pictures of each from close by (needs a screen and --fixed-fps 60; drawing is off between pictures)
extends SceneTree
func _init() -> void: go()
func go() -> void:
	var a := OS.get_cmdline_user_args(); seed(int(a[1])); RenderingServer.render_loop_enabled = false; var m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame; m.set_process(false); m._start(4); var f: Fives = m.fives; f.by_itself = true
	for c in m.get_children(): if c is CanvasLayer: c.visible = false
	var was := ["", ""]; var n := [0, 0]; var since := [0, 0]; var name_ := ["", ""]; var all := 0; var cam := Camera3D.new(); m.add_child(cam); var close := OS.get_environment("HANDS") != ""; cam.fov = 13 if close else 40 # HANDS=1 : only his hands, close up
	for t in int(float(a[2]) * 60.0):
		m._idle = 50.0; m.tick(1.0 / 60.0); await process_frame
		for i in 2:
			var r: Runner = f.sides[i].men[0]; var on: bool = r.state.begins_with("gk") and r.state not in ["gk_ready", "gk_side"] or r.state in ["volley", "kick"]
			if a.size() > 3: on = r.state in a.slice(3)
			if on and r.state != was[i]: n[i] = 0; since[i] = 0; all += 1; name_[i] = "%03d_%s" % [all, r.mind.act]; print("%s at %.1f told %s plan %s" % [name_[i], t / 60.0, f.sides[i].keeper.told, str(f.sides[i].keeper._plan).left(110)])
			was[i] = r.state if on else ""
			if on and n[i] < 8 and since[i] % 7 == 0 and all < 40:
				var y: float = r.facing + 0.7; var at := r.position + Vector3(0, 0.95, 0); if close: var sk := r.skel; at = sk.global_transform * ((sk.get_bone_global_pose(sk.find_bone("Bip01 L Hand")).origin + sk.get_bone_global_pose(sk.find_bone("Bip01 R Hand")).origin) / 2.0)
				cam.global_position = at + Vector3(sin(y), 0.1, cos(y)) * 4.6; cam.look_at(at); cam.current = true; RenderingServer.render_loop_enabled = true; await RenderingServer.frame_post_draw; root.get_texture().get_image().save_jpg("%s/%s_%d.jpg" % [a[0], name_[i], n[i]], 0.92); RenderingServer.render_loop_enabled = false; n[i] += 1
			since[i] += 1
	quit()
