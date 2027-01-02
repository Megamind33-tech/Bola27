# -- seed cases level [list] : a shot he can reach, two of them and two of his own around: who has the ball after he has stopped it, and do they score from it?
extends SceneTree
func _init() -> void: _go()
func _go() -> void:
	var a := OS.get_cmdline_user_args(); seed(int(a[0])); var d := RandomNumberGenerator.new(); d.seed = int(a[0]) * 17; var m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame; m.set_process(false); m.league.file = ""; m.daily.list = []; RenderingServer.render_loop_enabled = false; m.where = "estate"; m.play_friendly(float(a[2])); var f: Fives = m.fives; f.by_itself = true; await process_frame; var b: Ball = m.ball
	for i in 400: m._idle = 99.0; m.tick(1.0 / 60.0)
	var k: Keeper = f.sides[1].keeper; var gk: Runner = f.sides[1].men[0]; var dir: float = f.sides[0].dir; var o := {"n": 0, "straight": 0, "held": 0, "his": 0, "mate": 0, "theirs": 0, "out": 0, "goal": 0, "nobody": 0, "stood": 0, "rise": 0.0}
	for s in int(a[1]):
		var far := d.randf_range(6.0, 11.0); var from := Vector3((Fives.L - far) * dir, 0, d.randf_range(-4.5, 4.5))
		if k.me: k.stop()
		k.holds = false; b.held = false; f._drop(); f.phase = "play"; f.opening = false; f._seats = {}; f.waits = false; f.clock = 1.0; f.kicked = -1; f.last = 0; f._since = 1.0; k._plan = []; k._task = ""; k.bold = 0.0
		f.sides[1].hits = f.sides[0].goal.hit; f.sides[0].goal._in.clear()
		for i in 4:
			for q in 2:
				var r: Runner = f.sides[q].men[i]; var p := Vector3.ZERO
				if r == gk: var h := Keeper.stand(Vector3(absf(from.x), 0, from.z * dir), 0.0, 0.17, 4.2); p = Vector3(h.x * dir, 0, h.z * dir)
				elif i == 0: p = Vector3((1.0 - Fives.L) * dir, 0, 0)
				elif i == 1: p = from + Vector3(-0.5 * dir, 0, 0) if q == 0 else from + Vector3(-1.0 * dir, 0, 1.6)
				elif i == 2: p = Vector3((Fives.L - d.randf_range(4.5, 8.0)) * dir, 0, d.randf_range(2.0, 6.0) * (-1.0 if from.z > 0.0 else 1.0)); p.z += 1.2 * q; p.x += 1.0 * q * dir
				else: p = Vector3((Fives.L - 15.0 + 2.0 * q) * dir, 0, from.z * 0.5 + 2.0 * q)
				r.mind._go("idle", 0.01); r.position = p; r.pace = 0.0; r.want = Vector2.ZERO; r.mind.facing = atan2(from.x - p.x, from.z - p.z) if q else atan2(dir, 0.0); r.touch.reset(); r.ball = null
		for t in 20: b.put(from); b.vel = Vector3.ZERO; f._drop(); f._since = 1.0; gk.mind.want = Vector2.ZERO; m.tick(1.0 / 60.0)
		b.put(from); var at := Vector3(Fives.L * dir, 0, 0) - from; at.z += d.randf_range(-1.7, 1.7); var v := d.randf_range(14.0, 22.0); var hit: int = f.sides[0].goal.hit; f._kicker = f.sides[0].men[1]; f._since = 0.0; f.last = 0; b.kick(atan2(at.x, at.z), v, b.rise(v, at.length(), d.randf_range(0.15, 1.7)), 0.0); k.told = ""; var saved := -1; var end := ""; var up := -1
		for t in 360:
			m._idle = 99.0; m.tick(1.0 / 60.0); if t % 30 == 0: await process_frame
			if f.sides[0].goal.hit > hit: end = "straight" if saved < 0 else "goal"; break
			if saved < 0 and k.told in ["SAVED", "FINGERTIPS", "PUNCHED", "BLOCKED"]: saved = t; if k.holds: saved = -2
			if k.holds: end = "held" if saved < 0 else "his"; break
			if saved >= 0 and up < 0 and gk.state in ["idle", "move", "gk_ready", "gk_side", "run_start"]: up = t - saved
			if f.phase != "play" and t > 5: end = "out"; break
			if saved >= 0 and t > saved + 20 and f.holder and f.has(f.holder) and f._since > 0.2 and Fives.flat(f.holder.position - b.spot).length() < 1.0: end = "his" if f.holder == gk else "theirs" if f.team[f.holder] == 0 else "mate"; break
			if saved < 0 and t > 90: break
		if end == "" and saved < 0: continue
		if end == "": end = "nobody"
		if a.size() > 3: print("  %d far %.1f %s %s up after %.2f ball %.1f from goal z %.1f" % [s, far, k.told, end, up / 60.0, Fives.L - absf(b.spot.x), b.spot.z])
		o.n += 1; o[end] += 1
		if end == "theirs": # and then?
			for t in 150:
				m._idle = 99.0; m.tick(1.0 / 60.0); if t % 30 == 0: await process_frame
				if f.sides[0].goal.hit > hit: o.goal += 1; break
				if f.phase != "play" or k.holds or f.holder and f.team[f.holder] == 1 and f.has(f.holder): break
	print("REBOUND ", JSON.stringify(o)); quit()
