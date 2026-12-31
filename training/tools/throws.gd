# -- seconds seed [dir] : throw-ins, one after the other: how long he needs to the ball, bending for it, turning and throwing; how far the ball jumps between two ticks; with a dir, pictures of the first one
extends SceneTree
func _init() -> void: _go()
func _go() -> void:
	var a := OS.get_cmdline_user_args(); seed(int(a[1])); var m = load("res://match.tscn").instantiate(); root.add_child(m); m.user = -1; m.idle = 99.0; RenderingServer.render_loop_enabled = false; await process_frame
	var q := {}; var was := Vector3.ZERO; var k := 0; var shots := 0; var cam: Camera3D
	for i in int(float(a[0]) * 60):
		await process_frame
		if m.phase == "play" and not m._opening and i % 60 == 0 and not (m.sides[0].keeper.holds or m.sides[1].keeper.holds): m._stop("throw", randi() % 2, Vector3(randf_range(-45, 45), 0, (m.B + 1.0) * (1 if randf() < 0.5 else -1))) # one after the other
		var on: bool = m.phase == "set" and m._set.get("kind", "") == "throw"
		if on and q.is_empty(): q = {"t": i, "jump": 0.0, "pick": -1, "up": -1, "ready": -1, "turned": 0.0, "f": m._set.man.facing, "man": m._set.man}; was = m.ball.spot
		if on:
			var r = m._set.man; q.jump = maxf(q.jump, was.distance_to(m.ball.spot)); q.turned += absf(wrapf(r.facing - q.f, -PI, PI)); q.f = r.facing; q.z = absf(r.position.z)
			if q.pick < 0: q.turned = 0.0
			if q.pick < 0 and r.state == "gk_pick": q.pick = i
			if q.up < 0 and m._set.has("up") and r.state != "gk_pick": q.up = i
			if q.ready < 0 and m._set.ready: q.ready = i
			if a.size() > 2 and q.ready >= 0 and shots < 24 and (i - q.ready) % 4 == 0:
				if cam == null: cam = Camera3D.new(); root.add_child(cam); cam.fov = 22; cam.far = 300.0
				var s := signf(r.position.z); cam.global_position = r.position + Vector3(6.5, 1.6, -s * 4.0); cam.look_at(r.position + Vector3(0, 1.0, 0)); cam.current = true; RenderingServer.render_loop_enabled = true; await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png("%s/%02d.png" % [a[2], shots]); shots += 1; RenderingServer.render_loop_enabled = false
				if shots == 24: quit(); return
		elif not q.is_empty():
			var v: float = m.ball.vel.length(); print("THROW seed %s at %.0f s: to it %.1f, bent %.1f, turned round %.1f (%.0f degrees), threw %.1f | all %.1f s | biggest jump %.2f m | feet %.2f m behind the line | thrown at %.1f m/s to %s" % [a[1], q.t / 60.0, (q.pick - q.t) / 60.0, (q.up - q.pick) / 60.0, (q.ready - q.up) / 60.0, rad_to_deg(q.turned), (i - q.ready) / 60.0, (i - q.t) / 60.0, q.jump, q.z - m.B, v, "his side" if m.holder and m.holder.job.side == q.man.job.side else "?"]); q = {}
		was = m.ball.spot
	quit()
