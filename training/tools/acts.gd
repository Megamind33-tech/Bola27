# -- out dist yaw act act ... : 6 moments of each recording, worn by the master
extends SceneTree
func _init() -> void: _go()
func _go() -> void:
	var a := OS.get_cmdline_user_args(); var m = load("res://main.tscn").instantiate(); m.drill = "run"; root.add_child(m); await process_frame; m.set_process(false); m.give(false); m.ball.visible = false; var r = m.man; r.position = Vector3(0, 0, 4)
	for c in m.get_children(): if c is CanvasLayer: c.visible = false
	var p: AnimationPlayer = r.body.find_children("*", "AnimationPlayer", true, false)[0]; var hips: int = r.skel.find_bone("Bip01 Pelvis")
	for act in a.slice(3):
		var lg: float = p.get_animation(act).length; r.settle.change(0.0); r.tree.set("parameters/pick/transition_request", act); var next := 0; var low := 0.0
		for f in int(lg * 60) + 1:
			r.tree.set("parameters/%s_at/seek_request" % act, f / 60.0); r.tree.advance(1 / 60.0); r.skel.advance(1 / 60.0); await process_frame
			if f >= int(lg * 60 * (next + 0.5) / 6.0) and next < 6:
				RenderingServer.render_loop_enabled = true; var y: float = r.facing + deg_to_rad(float(a[2])); var at: Vector3 = r.skel.global_transform * r.skel.get_bone_global_pose(hips).origin; at.y = 0.75; m.cam.global_position = at + Vector3(sin(y), 0.18, cos(y)) * float(a[1]); m.cam.look_at(at); m.cam.fov = 28; m.cam.current = true
				await RenderingServer.frame_post_draw; root.get_viewport().get_texture().get_image().save_jpg("%s/%s_%d.jpg" % [a[0], act, next], 0.94); next += 1; RenderingServer.render_loop_enabled = false # needs --fixed-fps
	quit()
