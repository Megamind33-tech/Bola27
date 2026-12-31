# -- times seed kind : "one" = a man through on goal alone; "over" = a ball played behind the last man; "press" = the buttons PRESS, TEAM PRESS and KEEPER under a real finger.
extends SceneTree
func _init() -> void: _go()
func _go() -> void:
	var a := OS.get_cmdline_user_args(); seed(int(a[1])); var m = load("res://match.tscn").instantiate(); root.add_child(m); var kind := a[2]; m.user = 0 if kind == "press" else -1; m.idle = 99.0; RenderingServer.render_loop_enabled = false
	for i in 120: await process_frame
	var res := {}; var outs := []; var gaps := []; var won := []; var lines := []
	for n in int(a[0]):
		m.kickoff(1); m.phase = "play"; m._opening = false; m._t = 5.0; m.holder.touch.reset(); m.holder.touch.still = false; m.holder.ball = null; m.holder = null; m._wait = 0.0; var d: float = m.sides[1].dir; var h: Runner = m.sides[1].men[9]; var z := randf_range(-12, 12); var end := "nothing"
		var goals: int = m.sides[1].score; var x := 24.0 if kind != "press" else -8.0
		for r in m.sides[0].men: if r.job.no > 0 and r.position.x * d > x - 7.0: r.position.x = (x - 7.0 - randf() * 4.0) * d # they are all behind him
		if kind == "press": for r in m.sides[0].men: if r.job.no > 0: r.position.x = (x + randf_range(5, 22)) * d
		h.position = Vector3((x - (12.0 if kind == "over" else 0.0)) * d, 0, z); h.facing = atan2(d, 0.0); m.ball.put(h.position + Vector3(0.7 * d, 0, 0)); m.last = 1
		if kind == "over": m.ball.kick(atan2(d, randf_range(-0.2, 0.2)), randf_range(9, 19), 0.05, 0.0); m._since = 0.0; m._kicker = null
		else: m._own(h, false)
		var sw: int = m.swept; var kc = m.sides[0].keeper; var c: int = kc.caught; var sv: int = kc.saves; var shot := false; var fin: Panel = null
		if kind == "press": m.me = m.sides[0].men[1 + n % 10]; var k: String = ["B", "C", "F"][n % 3]; m.idle = 0.0; await process_frame; fin = m.hud.keys[k][0]; _touch(m, fin, true); lines.append("%s shown %s pressing %s hunting %s calling %s" % [k, m.hud.keys[k][1].text.replace("\n", " "), m.pressing, m.hunting, m.calling])
		var t0 := 0; for t in 480:
			await process_frame; if kind == "press": m.idle = 0.0
			if not shot and m._kicker == h and m._since < 0.05 and m.ball.vel.length() > 12.0: shot = true; outs.append(absf(m.sides[0].gk.position.x * d - 52.5)); gaps.append(m.sides[0].gk.position.distance_to(h.position))
			if m.sides[1].score > goals: end = "goal"; break
			if m.swept > sw: end = "swept up"; break
			if kc.caught > c: end = "his (" + kc.told + ")"; break
			if m.holder and m.holder.job.side == 0 and m.has(m.holder): end = "taken off him by %s" % ("the goalkeeper" if m.holder.job.no == 0 else "a defender"); won.append(t / 60.0); break
			if m.phase != "play": end = "out: " + str(m._set.get("kind", m.phase)) + (" after a save" if kc.saves > sv else ""); break
		if fin: _touch(m, fin, false); if m.pressing or m.hunting or m.calling: end += " STUCK BUTTON"
		res[end] = res.get(end, 0) + 1
	outs.sort(); gaps.sort(); won.sort(); print("ALONE ", kind, " seed ", a[1], " ", res, " | at the shot: goalkeeper off his line ", outs.map(func(v): return snappedf(v, 0.1)), ", from the man ", gaps.map(func(v): return snappedf(v, 0.1)), " | won back after ", won.map(func(v): return snappedf(v, 0.1)))
	for l in lines.slice(0, 3): print("   ", l)
	quit()
func _touch(m, p: Panel, down: bool) -> void: var e := InputEventScreenTouch.new(); e.index = 5; e.pressed = down; e.position = p.get_global_rect().get_center(); m.hud._input(e)
