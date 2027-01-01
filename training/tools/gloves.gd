# -- seed level keys : one friendly with the owner in goal: a simple hand leads him to the line between the ball and his goal, and keys 2 = the game leads him itself; if keys = 1 dives when a shot comes (toward it, 250 ms after it was struck). What does he stop?
extends SceneTree
func _init() -> void: go()
func go() -> void:
	var a := OS.get_cmdline_user_args(); seed(int(a[0])); var m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame; m.set_process(false); var f: Fives = m.fives
	f.one = true; f.goalie = true; var u: Career = m.career; var div := int(a[3]) if a.size() > 3 else -1
	if div >= 0: u.begin("KITE", 4, 0); u.division = div; u.can = u.can.map(func(v): return v + 6.0 * div); m.play_contest(u)
	else: m.choose_place("estate"); m.play_friendly(float(a[1])); f.one = true; f.goalie = true
	await process_frame; m.driven = true; f.helps = false; f.alone = a.size() > 2 and a[2] == "2"; var keys := a.size() > 2 and a[2] == "1"; var t_shot := -1; var states := {}; var mine := 0; var dives := 0; var far := 0.0; var was := 0; var feet := 0; var said := false; var seen := 0.0; var g0: Runner = f.sides[0].men[0]; var kept := 0
	var at := func() -> float: return m.ball.spot.z + m.ball.vel.z / minf(m.ball.vel.x, -0.1) * (g0.position.x - m.ball.spot.x) # where it passes him
	for t in 60 * 420:
		m._idle = 0.0; var g: Runner = f.sides[0].men[0]; var k: Keeper = f.sides[0].keeper; mine += int(m.man == g); m._thumb = Vector2.ZERO; g.want = Vector2.ZERO
		if f.phase == "play" and f.holder == g and g.touch.mine() and g.touch.asked == "" and t % 40 == 0: feet += 1; m._kick("side", 0.4)
		if f.hands() and k._send == "" and k._since > 1.0: f.order("PASS"); kept += 1
		if k.me and not k.holds and f.phase == "play":
			var o: Vector2 = f.flat(Vector3(-Fives.L, 0, 0).lerp(m.ball.spot, 0.13) - g.position); far = maxf(far, o.length()); if o.length() > 0.5: m._thumb = o.limit_length(1.0).rotated(-m._view_turn())
			if k._saw >= 0 and t_shot < 0: t_shot = t; seen = 0.0
			var was_ := seen; seen += 1.0 / f.pace_()
			if k._saw < 0 and k._plan.is_empty(): t_shot = -1
			if keys and t_shot >= 0 and was_ < 15.0 and seen >= 15.0: dives += 1; m._thumb = Vector2(0, signf(at.call() - g.position.z)).rotated(-m._view_turn()); f.dive_(); m._thumb = Vector2.ZERO
		if k.me and OS.has_environment("SAY"):
			if t_shot == t: k.log = []; print("  shot from %.1f m at %.1f m/s, he is %.1f beside its way, %.1f out, %s" % [f.flat(m.ball.spot + Vector3(Fives.L, 0, 0)).length(), m.ball.vel.length(), absf(at.call() - g.position.z), g.position.x + Fives.L, g.state]); said = true
			elif said and t_shot < 0: said = false; print("     %s %s  %d:%d" % [k.told, str(k.log).left(70), f.sides[0].score, f.sides[1].score])
		m.tick(1.0 / 60.0); if f.phase == "over" and div >= 0: print("PLAYED div %d place 0  %d:%d mark %.1f trust %d %s learnt %s asked %s" % [div + 1, f.sides[0].score, f.sides[1].score, u.mark, u.trust, f.tally, u.learnt, u.task])
		states[g.state] = states.get(g.state, 0) + 1; if f.phase == "over": break
	var k: Keeper = f.sides[0].keeper; print("GLOVES level %s keys %s  %d:%d  shots at him %d saves %d, dives asked %d, played with hands %d feet %d, he is the one %d%%, tally %s %s" % [a[1], a[2], f.sides[0].score, f.sides[1].score, f.stats.shots[1], f.stats.saves[0], dives, kept, feet, mine * 100 / maxi(1, 60 * int(f.clock + 20)), f.tally, k.told]); quit()
