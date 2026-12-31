# -- seed : one player calls for the ball; every call as a line: was he free, when kicked, who got it
extends SceneTree
func _init() -> void: go()
func go() -> void:
	var a := OS.get_cmdline_user_args(); seed(int(a[0])); var m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame
	m.set_process(false); m._start(4); await process_frame; var f = m.fives; f.choose(); m.driven = true; var me = m.man; var fps := 35; var by = null; var t0 := 0; var k0 := 0; var line := ""; var least := 99.0; var foe := 99.0; var kick := -1; var had := 0; var seen := 0
	for t in fps * 60:
		m._idle = 0.0; var b = m.ball; var d: Vector2 = f.flat(b.spot - me.position); var g: Vector2 = f.flat(f.sides[0].goal.position - me.position)
		if f.holder == me: had += 1; me.want = Vector2.ZERO if me.touch.coming else g.normalized() * 0.8
		elif f.holder and f.team[f.holder] == 0: var e: Vector2 = f.flat(f.sides[0].spots.get(me, me.position) - me.position); me.want = e.normalized() * 0.8 if e.length() > 0.8 else Vector2.ZERO
		else: me.want = d.normalized() if d.length() > 1.0 else Vector2.ZERO
		if f.holder == me and me.touch.mine() and me.touch.asked == "" and had % 70 == 35: m._kick("hard" if g.length() < 12.0 else "side", 0.4)
		if by == null and f.phase == "play" and not f.opening and f.has(f.holder) and f.team[f.holder] == 0 and f.holder != me: seen += 1
		else: seen = 0
		if by == null and seen == 14: by = f.holder; f.wants = 2.5; t0 = t; k0 = by.touch.kicks; least = 99.0; foe = 99.0; kick = -1; line = "clear %.2f far %.1f gap %.1f" % [f._open(b.spot, me.position, f.sides[1]), f.flat(by.position - me.position).length(), f.flat(b.spot - by.position).length()]
		if by:
			var s := float(t - t0) / fps
			if kick < 0 and by.touch.kicks > k0: kick = t; line += " | kick %.1f %s %.0f m/s to me %s open %.1f far %.1f me v %.1f %s" % [s, by.mind.act, b.vel.length(), by.touch.passed == me, f._open(b.spot, me.position, f.sides[1]), d.length(), me.pace, me.state]
			if kick > 0: least = minf(least, d.length()); foe = minf(foe, f._nearest(b.spot, 1).position.distance_to(b.spot))
			var end := ""
			if f.holder == me and f.has(me): end = "MINE"
			elif f.holder and f.team[f.holder] == 1 and f.has(f.holder): end = "theirs"
			elif kick > 0 and f.holder and f.holder != me and f.holder != by and f.has(f.holder): end = "another mate"
			elif f.phase != "play" : end = f.phase
			elif s > 5.0: end = "nothing holder me %s coming %s" % [f.holder == me, me.touch.coming]
			if end != "": print("CALL %s -> %s %.1f | nearest me %.1f foe %.1f" % [line, end, s, least, foe]); by = null
		m.tick(1.0 / fps)
	quit()
