# -- seed : a man alone with the ball, thumb passes to a mate standing 8..28 m away and shoots; where does it go?
extends SceneTree
func _init() -> void: _go()
static func flat(v: Vector3) -> Vector2: return Vector2(v.x, v.z)
func _go() -> void:
	var sd := int(OS.get_cmdline_user_args()[0]); seed(sd); var m = load("res://match.tscn").instantiate(); root.add_child(m); m.user = 0; RenderingServer.render_loop_enabled = false; await process_frame
	var dice := RandomNumberGenerator.new(); dice.seed = sd; for i in 100: await process_frame
	m._opening = false; m._wait = 0.0; var s = m.sides[0]; var me = s.men[[9, 7, 5, 3][sd % 4]]; var pal = s.men[8]
	for r in m.men: if r != me and r != pal: r.job.out = true; r.position = Vector3(-50.0, 0, 30.0 + r.job.no); r.ball = null; r.touch.reset()
	for q in m.sides: q.keeper.stop() if q.keeper.me else null
	for k in 12:
		var shoot := k % 3 == 2; var at := Vector3(s.dir * (dice.randf_range(24, 32) if shoot else 0.0), 0, dice.randf_range(-12, 12)); var g: Vector3 = Vector3(s.dir * 52.5, 0, 0)
		var way: Vector3 = (g - at).normalized().rotated(Vector3.UP, dice.randf_range(-0.9, 0.9)); m._place(me, at, way); m.ball.put(at + way * 0.6 + Vector3(0, 0.11, 0)); m.ball.vel = Vector3.ZERO; m.me = me; m._own(me, false)
		var l := dice.randf_range(8, 28); var pw := Vector3(way.x, 0, way.z).rotated(Vector3.UP, dice.randf_range(-2.0, 2.0)); var goal := at + pw * l; pal.job.out = false; m._place(pal, goal, -pw)
		var z := 2.8 * (1 if dice.randf() < 0.5 else -1); var asked := -1; var said := ""; var before := 0
		var go_ := dice.randi_range(95, 125); var run_ := dice.randf() < 0.4
		for t in 300:
			m.idle = 0.0; m.phase = "play"; m._quiet = 1.0
			var aim: Vector3 = (Vector3(g.x, 0, z) if shoot else pal.position) - me.position; var st := flat(way) if t < go_ else flat(aim).normalized(); m.stick = st; m.hud._thumb = st; m.sprint = run_ and t < go_
			if t == go_: before = me.touch.kicks; asked = t; m.kick("hard" if shoot else "side", dice.randf_range(0.3, 0.6) if shoot else clampf((l - 5.0) / 28.0, 0.1, 1.0))
			await process_frame
			if asked >= 0 and me.touch.kicks != before and said == "":
				var v: Vector3 = m.ball.vel; var e := rad_to_deg(flat(v).angle_to(flat(aim))); said = "%s after %.2f s, %.1f degrees off, %.0f km/h, turned %.0f, off balance %.2f, act %s, lift %.0f" % ["SHOT" if shoot else "PASS %.0f m" % l, (t - asked) / 60.0, e, v.length() * 3.6, rad_to_deg(absf(flat(way).angle_to(flat(aim)))), me.touch.off_balance, me.mind.act, rad_to_deg(atan2(v.y, flat(v).length()))]
				if shoot: var q: float = (g.x - m.ball.spot.x) / v.x; said += ", crosses at %.1f (wanted %.1f)" % [m.ball.spot.z + v.z * q, z]; break
				else:
					var least := 99.0
					for j in 180: await process_frame; least = minf(least, flat(m.ball.spot - pal.position).length()); if m.has(pal): break
					said += ", came to %.1f m, ball %.1f m/s" % [least, m.ball.vel.length()]; break
		print(said if said != "" else "NOTHING %s asked %s state %s turned %.0f" % [shoot, me.touch.asked, me.state, rad_to_deg(absf(flat(way).angle_to(flat(pw))))])
	quit()
