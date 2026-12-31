# -- seed : every way to put the ball back into play, by both sides and by a thumb. The ball lies still until it is struck, is struck once, and by the man whose kick it is
extends SceneTree
func _init() -> void: _go()
func _go() -> void:
	var a := OS.get_cmdline_user_args(); seed(int(a[0])); var m = load("res://match.tscn").instantiate(); root.add_child(m)
	if m.get("user") == null: quit(1); return
	RenderingServer.render_loop_enabled = false; await process_frame; var bad := 0; var n := 0; var rg := RandomNumberGenerator.new(); rg.seed = int(a[0]);
	for i in int(a[1]):
		var s := i % 2; var hand: bool = i % 3 == 0; m.user = s if hand else -1; m.idle = 99.0; m.stick = Vector2.ZERO; var kind: String = ["free", "corner", "goalkick", "penalty", "kickoff"][i % 5]
		m.kickoff(s); var e: float = m.sides[s].dir; var at: Vector3 = {"free": Vector3(e * rg.randf_range(-30, 34), 0, rg.randf_range(-28, 28)), "corner": Vector3(e * 52.25, 0, 33.75 * (1 if rg.randf() < 0.5 else -1)), "goalkick": Vector3(-e * 47.1, 0, 4.5), "penalty": Vector3(e * 41.5, 0, 0), "kickoff": Vector3.ZERO}[kind]
		if kind != "kickoff": m.phase = "play"; m._drop(); m.last = 1 - s; m._stop(kind, s, at)
		var taker = null; var fault := "never taken"; var near := []; var asked := false; var moved := 0.0; var ready_at := -1
		for t in 1800:
			if hand:
				m.idle = 0.0; if m.phase == "set" and m._set.get("ready", false) or kind == "kickoff" and m._t > 0.5:
					if ready_at < 0: ready_at = t
					if not asked and t > ready_at + 40: m.stick = Vector2(e, rg.randf_range(-0.6, 0.6)); m.kick(["side", "lob", "hard"][rg.randi() % 3] if kind != "kickoff" else "side", rg.randf_range(0.3, 0.9)); asked = m.me != null and m.me.touch.asked != ""
			await process_frame; if m.phase == "set" and ready_at < 0 and m._set.get("ready", false): ready_at = t
			var set_: bool = m.phase in ["set", "dead"] or kind == "kickoff" and m._kicker == null or kind == "kickoff" and taker == null
			if m.holder and (m.phase == "set" or kind == "kickoff"): taker = m.holder if taker == null else taker
			var off: float = Vector2(m.ball.spot.x - at.x, m.ball.spot.z - at.z).length(); var v: float = m.ball.vel.length()
			if m.sides[0].keeper.holds or m.sides[1].keeper.holds: fault = "goalkeeper took it"; break
			if set_ and m.phase != "dead" and m._kicker != taker or m._opening: near = [] # who stands where he may not, at the last moment before the kick
			if m.waiting() and (m.phase == "set" or m._opening):
				for r in m.men: if not r.job.out and r.position.distance_to(m.lawful(r, r.position)) > 0.1: near.append("%d/%d %.1f" % [r.job.side, r.job.no, r.position.distance_to(at)])
				if kind == "penalty" and m.phase == "set" and absf(m.sides[1 - s].gk.position.x) < 51.7: near.append("goalkeeper off his line %.2f" % m.sides[1 - s].gk.position.x)
				if m._opening: for r in m.men: if r != m.holder and (r.position.x * m.of(r).dir > 0.05 or r.job.side != s and r.position.length() < 9.1): near.append("over the line %d" % r.job.no)
			if taker and m._kicker == taker and m._since < 0.1 and v > 2.0: fault = "" if moved < 0.06 else "moved %.2f m before the kick" % moved; break
			if m._t > 1.0 and set_ and m.phase != "dead": moved = maxf(moved, off)
			elif m.phase == "play" and m._kicker != taker: moved = maxf(moved, off)
		n += 1; if fault == "" and not near.is_empty(): fault = "too near: " + str(near)
		if fault == "" and taker: # and not again
			for t in 90:
				await process_frame; if m.holder == taker and taker.touch.away < 0.0 and m._once == taker: fault = "played it twice"; break
				if m.holder and m.holder != taker or m.phase != "play": break
		if fault != "": bad += 1; print("FAULT %d %s side %d %s: %s, taker %s state %s, %s" % [i, kind, s, "by hand" if hand else "by himself", fault, taker.job.no if taker else -1, taker.state if taker else "", m.phase])
	var hands := 0; var played := 0 # the ball played back to the goalkeeper
	for i in 8:
		m.user = -1; m.kickoff(i % 2); var e: float = m.sides[i % 2].dir; m._opening = false; m.phase = "play"; var by = m.sides[i % 2].men[2]; by.position = Vector3(-e * 28.0, 0, rg.randf_range(-12, 12)); by.facing = atan2(-e, 0.0); m.ball.put(by.position + Vector3(-e * 0.5, 0, 0)); m._own(by, false); by.touch.ask("side", 0.5, m.sides[i % 2].gk); var gk = m.sides[i % 2].gk; var end := "never came"
		for t in 700:
			await process_frame; if by.touch.away < 0.0 and m._kicker == null and by.touch.asked == "": by.touch.ask("side", 0.5, gk)
			if m.sides[i % 2].keeper.holds: end = "in his hands"; break
			if m._kicker == gk and m._since < 0.1: end = "played"; break
			if m.phase != "play" or m.holder and m.holder.job.side != i % 2: end = "lost"; break
		if end == "played": played += 1
		if end == "in his hands": hands += 1; bad += 1
		print("  back to him: ", end)
	print("DEAD seed %s: %d restarts, %d against the rules" % [a[0], n, bad]); quit(1 if bad else 0)
