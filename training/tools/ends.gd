# seed : the same shots at both ends, turned round: both goalkeepers must do equally well
extends SceneTree
func _init() -> void: _go()
func _go() -> void:
	var a := OS.get_cmdline_user_args(); seed(int(a[0])); var m = load("res://match.tscn").instantiate(); root.add_child(m); m.user = -1; m.idle = 99.0; RenderingServer.render_loop_enabled = false; await process_frame
	var rg := RandomNumberGenerator.new(); rg.seed = int(a[0]); var sum := {1: [0, 0, 0], -1: [0, 0, 0]}; var told := {1: {}, -1: {}}
	for i in 60:
		var from := Vector3(-rg.randf_range(8.0, 24.0), 0.11, rg.randf_range(-10.0, 10.0)); var to := Vector3(0, 0, rg.randf_range(-3.3, 3.3)); var v := rg.randf_range(18.0, 27.0); var up := rg.randf_range(0.02, 0.16)
		for e: int in [1, -1]:
			m.kickoff(0); m.phase = "play"; m._drop()
			var g: Vector3 = Vector3(52.5 * e, 0, 0); var p := g + Vector3(from.x * e, from.y, from.z * e); var d := (g + Vector3(0, 0, to.z * e) - p); d.y = 0.0; d = d.normalized()
			for s in m.sides: s.keeper.told = ""
			m.ball.put(p)
			var k = m.sides[0].keeper if m.sides[0].dir * e < 0 else m.sides[1].keeper; var hit: int = m.goals[0].hit + m.goals[1].hit; var end := "wide"
			for t in 130:
				if t == 40: m.last = 1 - k.me.job.side; m.ball.kick(atan2(d.x, d.z), v, up * 3.0, 0.0); m._kicker = m.sides[m.last].men[9]
				for r in m.men: if r.job.no > 0: r.position = Vector3(r.job.no * 1.0 - 5.0, 0, 32.0 if r.job.side == 0 else -32.0)
				if t < 40: m.ball.vel = Vector3.ZERO
				await process_frame; if t < 40: m.phase = "play"
				if m.goals[0].hit + m.goals[1].hit > hit: end = "goal"; break
				if t > 40 and (k.holds or k.told in ["CAUGHT", "SAVED", "FINGERTIPS"]): end = "saved"; if k.holds: break
				if m.phase != "play": break
			sum[e][["goal", "saved", "wide"].find(end)] += 1; told[e][k.told] = told[e].get(k.told, 0) + 1
	print("ENDS seed %s right: %d goals %d saved %d wide %s | left: %d goals %d saved %d wide %s" % [a[0], sum[1][0], sum[1][1], sum[1][2], told[1], sum[-1][0], sum[-1][1], sum[-1][2], told[-1]]); quit()
