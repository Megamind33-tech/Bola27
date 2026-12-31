# -- seed [trace [dir from_tick]] : one man with the ball in a match, nobody near him. The stick jumps to another way every second and a half: how long until the ball goes there, and until he does?
extends SceneTree
func _init() -> void: _go()
static func flat(v: Vector3) -> Vector2: return Vector2(v.x, v.z)
func _go() -> void:
	var a := OS.get_cmdline_user_args(); seed(int(a[0])); var talk := a.size() > 1; var m = load("res://match.tscn").instantiate(); root.add_child(m); m.user = 0; RenderingServer.render_loop_enabled = false; await process_frame
	var dice := RandomNumberGenerator.new(); dice.seed = int(a[0]) * 13; for i in 100: await process_frame
	m.phase = "play"; m._opening = false; m._wait = 0.0; var me = m.sides[0].men[[10, 9, 7, 5, 3, 8, 6, 4][int(a[0]) % 8]]
	for r in m.men: if r != me: r.job.out = true; r.position = Vector3(48.0 * (1 if r.job.side else -1), 0, 30.0 + r.job.no); r.ball = null if r.ball == m.ball else r.ball; r.touch.reset()
	for s in m.sides: s.keeper.stop() if s.keeper.me else null
	m._place(me, Vector3.ZERO, Vector3(1, 0, 0)); m.ball.spot = Vector3(0.6, 0.11, 0); m.ball.vel = Vector3.ZERO; m.me = me; m._own(me, false)
	var eye := Camera3D.new(); var pics := 0; var way := PI / 2; var since := 0; var got := [-1, -1]; var ask := 0.0; var pace := 0.0; var out := []; var far := 0.0; var fars := []; var cnt := 0
	for t in 60 * 40:
		m.idle = 0.0; m.phase = "play"; since += 1
		if t % 95 == 94:
			if t > 95: out.append([rad_to_deg(ask), pace, got[0] / 60.0 if got[0] >= 0 else 1.6, got[1] / 60.0 if got[1] >= 0 else 1.6])
			var old := way; var home := flat(-me.position); way = atan2(home.x, home.y) + dice.randf_range(-0.6, 0.6) if home.length() > 14.0 else way + dice.randf_range(1.0, 3.1) * (1.0 if dice.randf() < 0.5 else -1.0)
			ask = absf(wrapf(way - me.facing, -PI, PI)); pace = me.pace; since = 0; got = [-1, -1]
			if talk: print("--- %.0f degrees at %.1f m/s, ball %.2f m off, next touch in %d" % [rad_to_deg(ask), pace, flat(m.ball.spot - me.mind.pos).length(), me.touch.left])
		if a.size() > 3 and t >= int(a[3]) and t % 2 == 0:
			if pics == 0: root.add_child(eye); eye.fov = 9.0; m.hud.visible = false
			var at: Vector3 = me.position + Vector3(0, 0.8, 0); eye.global_position = at + Vector3(0, 12, 18); eye.look_at(at); eye.make_current(); RenderingServer.render_loop_enabled = true; await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png("%s/%03d.png" % [a[2], pics]); pics += 1; RenderingServer.render_loop_enabled = false
			if pics >= 36: quit(); return
		m.stick = Vector2(sin(way), cos(way)); m.hud._thumb = m.stick; m.sprint = (t / 380) % 2 == 1; await process_frame
		if m.holder != me or not me.touch.mine(): m._own(me, false); m.me = me
		var bv := flat(m.ball.vel); var d := flat(m.ball.spot - me.mind.pos).length()
		if got[0] < 0 and bv.length() > 0.8 and absf(bv.angle_to(m.stick)) < 0.6: got[0] = since
		if got[1] < 0 and absf(wrapf(me.facing - way, -PI, PI)) < 0.6: got[1] = since
		if me.touch.count != cnt: cnt = me.touch.count; fars.append(far); far = 0.0
		far = maxf(far, d)
		if talk and since < 95 and since % 3 == 0: print("%3d %s pace %.1f off %4.0f left %3d %s ball %.2f m v %.1f way %4.0f touches %d" % [since, me.state, me.pace, rad_to_deg(wrapf(way - me.facing, -PI, PI)), me.touch.left, me.touch.why, d, bv.length(), rad_to_deg(bv.angle_to(m.stick)), cnt])
	for q in out: print("TURN %.0f %.1f %.2f %.2f" % q)
	var x := out.map(func(q): return q[2]); var y := out.map(func(q): return q[3]); x.sort(); y.sort(); fars.sort()
	print("REPLY %s: %d turns | ball goes there after %.2f s (9 in 10 %.2f) | he does after %.2f s (%.2f) | farthest between touches %.2f m (9 in 10 %.2f) | touches %d in 40 s" % [a[0], out.size(), x[x.size() / 2], x[int(x.size() * 0.9)], y[y.size() / 2], y[int(y.size() * 0.9)], fars[fars.size() / 2], fars[int(fars.size() * 0.9)], cnt]); quit()
