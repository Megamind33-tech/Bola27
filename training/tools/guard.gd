# -- seed [dir which] : one man with the ball, the thumb lets go of the stick, one opponent comes at him from some side. How long does he keep it?
extends SceneTree
func _init() -> void: _go()
static func flat(v: Vector3) -> Vector2: return Vector2(v.x, v.z)
func _go() -> void:
	var a := OS.get_cmdline_user_args(); var sd := int(a[0]); seed(sd); var m = load("res://match.tscn").instantiate(); root.add_child(m); m.user = 0; RenderingServer.render_loop_enabled = false; await process_frame
	var dice := RandomNumberGenerator.new(); dice.seed = sd; for i in 100: await process_frame
	m._opening = false; m._wait = 0.0; var eye := Camera3D.new(); var pics := 0; var kept := []; var between := 0; var near := 0
	for k in 8:
		var me = m.sides[0].men[[9, 7, 5, 3][(sd + k) % 4]]; var foe = m.sides[1].men[[3, 4, 5, 6][k % 4]]
		for r in m.men:
			r.job.out = r != me and r != foe; r.touch.reset(); r.ball = null
			if r.job.out: r.position = Vector3(-50.0 * (1 if r.job.side else -1), 0, 30.0 + r.job.no)
		for q in m.sides: q.keeper.stop() if q.keeper.me else null
		var way := Vector3(1, 0, 0).rotated(Vector3.UP, dice.randf_range(-3, 3)); m._place(me, Vector3.ZERO, way); m._place(foe, way.rotated(Vector3.UP, dice.randf_range(-1.6, 1.6)) * 7.0, -way); m.ball.put(way * 0.55); m.ball.vel = Vector3.ZERO; m.me = me; m._own(me, false); var t := 0; m._quiet = 0.0
		while t < 420:
			m.idle = 0.0; m.phase = "play"; m.stick = Vector2.ZERO; m.hud._thumb = Vector2.ZERO; m.me = me
			if a.size() > 2 and k == int(a[2]) and t >= 40 and t % 4 == 0 and pics < 45:
				if pics == 0: root.add_child(eye); eye.fov = 11.0; m.hud.visible = false
				var at: Vector3 = me.position + Vector3(0, 0.8, 0); eye.global_position = at + Vector3(0, 12, 18); eye.look_at(at); eye.make_current(); RenderingServer.render_loop_enabled = true; await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png("%s/%03d.png" % [a[1], pics]); pics += 1; RenderingServer.render_loop_enabled = false
			await process_frame; t += 1
			var o := flat(foe.position - me.position); var b := flat(m.ball.spot - me.position)
			if o.length() < 1.8 and m.holder == me: near += 1; between += 1 if b.dot(o.normalized()) < 0.05 else 0
			if m.holder == foe and m.has(foe) or b.length() > 3.0 or m.phase != "play": break
		kept.append(t / 60.0); m._drop(); m.phase = "play"; m._set = {}
	kept.sort(); print("GUARD %s kept it %s | near %d between %d" % [a[0], kept, near, between]); quit()
