# -- seed cases level [list] : the goalkeeper off his line. Half of the cases: a loose ball in front of his goal and an opponent after it too; does he get it when he can be first? The others: a man runs at him with the ball, his guards behind him.
extends SceneTree
func _init() -> void: _go()
func _go() -> void:
	var a := OS.get_cmdline_user_args(); seed(int(a[0])); var d := RandomNumberGenerator.new(); d.seed = int(a[0]) * 17; var m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame; m.set_process(false); m.league.file = ""; m.daily.list = []; RenderingServer.render_loop_enabled = false; m.where = "estate"; m.play_friendly(float(a[2])); var f: Fives = m.fives; f.by_itself = true; var b: Ball = m.ball
	for i in 400: m._idle = 99.0; m.tick(1.0 / 60.0)
	var k: Keeper = f.sides[1].keeper; var gk: Runner = f.sides[1].men[0]; var dir: float = f.sides[0].dir; var o := {"first": [0, 0], "even": [0, 0], "late": [0, 0]}; var thr := {"n": 0, "won": 0, "goal": 0, "saved": 0, "else": 0}; var outs := []; var hurt := 0
	for s in int(a[1]):
		var loose := s % 2 == 0; var far := d.randf_range(3.0, 9.5) if loose else d.randf_range(11.0, 15.0); var ang := d.randf_range(-0.7, 0.7); var from := Vector3((Fives.L - far * cos(ang)) * dir, 0, clampf(far * sin(ang), -7.0, 7.0)); var man: Runner = f.sides[0].men[1]; var away := d.randf_range(1.5, 7.0) if loose else 0.6; var v := Vector3(d.randf_range(-3.0, 4.0) * dir, 0, d.randf_range(-3.0, 3.0)) if loose else Vector3.ZERO
		if k.me: k.stop()
		k.holds = false; b.held = false; f._drop(); f.phase = "play"; f.opening = false; f._seats = {}; f.waits = false; f.clock = 1.0; f.kicked = -1; f.last = 0; f._kicker = null; f._since = 1.0; k._plan = []; k._task = ""; k.bold = 0.0; for q in f.sides: q.hits = 0 if q.goal == null else q.hits
		f.sides[1].hits = f.sides[0].goal.hit; f.sides[0].goal._in.clear(); var n := 0
		for r in f.men:
			var p := Vector3((-Fives.L + 6.0 + n) * dir, 0, -8.0 + n * 3.0); n += 1
			if r == man: p = from + Vector3(-away * dir, 0, d.randf_range(-0.5, 0.5) * away)
			elif r == gk: var h := Keeper.stand(Vector3(absf(from.x), 0, from.z * dir), 0.0, 0.17, 4.2); p = Vector3(h.x * dir, 0, h.z * dir)
			elif r == f.sides[1].men[1]: p = from + Vector3(-(away + d.randf_range(2.0, 5.0)) * dir, 0, d.randf_range(-3.0, 3.0))
			p.x = clampf(p.x, 1.0 - Fives.L, Fives.L - 0.4); r.mind._go("idle", 0.01); r.position = p; r.pace = 0.0; r.want = Vector2.ZERO; r.mind.facing = atan2(from.x - p.x, from.z - p.z); r.touch.reset(); r.ball = null
		b.put(from); b.vel = v; b._hop = 0.0; var hit: int = f.sides[0].goal.hit; var out := 0.0; var end := ""; if not loose: f._own(man, false); man.mind.pace = 3.0; man.mind._go("move", 0.01)
		var tk := Fives.flat(gk.position - from - v * 0.6).length() / 5.2 + 0.3; var tm := maxf(Fives.flat(man.position - from - v * 0.6).length() - 0.5, 0.0) / 5.2 + 0.35; var kind := "first" if tk < tm - 0.25 else "late" if tk > tm + 0.25 else "even"
		for t in 270:
			m._idle = 99.0; m.tick(1.0 / 60.0); if t % 30 == 0: await process_frame
			out = maxf(out, Fives.L - absf(gk.position.x))
			if a.size() > 4 and s == int(a[4]) and t % 6 == 0: print("  t %d ball %.1f,%.2f,%.1f v %.1f gk %s out %.1f z %.1f pace %.1f claims %s hunts %s bold %.1f task '%s' plan %s told %s | man %.1f off holder %s" % [t, Fives.L - b.spot.x * dir, b.spot.y, b.spot.z, b.vel.length(), gk.state, Fives.L - absf(gk.position.x), gk.position.z, gk.pace, k.claims, k.hunts, k.bold, k._task, str(k._plan).left(30), k.told, Fives.flat(man.position - b.spot).length(), "-" if f.holder == null else "%d/%d" % [f.team[f.holder], f.sides[f.team[f.holder]].men.find(f.holder)]])
			if f.sides[0].goal.hit > hit: end = "goal"
			elif k.holds or f.holder == gk and f.has(gk): end = "won"
			elif f.phase != "play": end = "else"
			elif loose and f.holder and f.has(f.holder) and Fives.flat(f.holder.position - b.spot).length() < 0.8 and k._plan.is_empty(): end = "theirs" if f.team[f.holder] == 0 else "mate"
			elif f.holder and f.team[f.holder] == 1 and f.has(f.holder): end = "else"
			if end != "": break
		if loose: o[kind][1] += 1; o[kind][0] += int(end == "won")
		else: thr.n += 1; outs.append(out); var w := "goal" if end == "goal" else "won" if end == "won" else "saved" if k.told in ["SAVED", "FINGERTIPS", "PUNCHED", "BLOCKED"] else "else"; thr[w] += 1
		if a.size() > 3: print("%3d %s far %.1f man %.1f off v %.1f %s: %s, out %.1f %s" % [s, "loose" if loose else "through", far, away, v.length(), kind if loose else "", end, out, k.told])
		k.told = ""
	outs.sort(); if outs.is_empty(): outs = [0.0]
	print("RUSH level %s seed %s loose %s through %s out %.1f" % [a[2], a[0], JSON.stringify(o), JSON.stringify(thr), outs[outs.size() / 2]]); quit()
