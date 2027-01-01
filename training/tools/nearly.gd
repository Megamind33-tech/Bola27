# -- seed seconds level [nohelp] : whole matches with a thumb that points only roughly at the ball. A ball comes within a metre of his man from somebody else: who stands nearest to it three quarters of a second later, he, a mate or a rival? Measured by where they are, so that it can be compared between versions.
extends SceneTree
func _init() -> void: go()
func go() -> void:
	var a := OS.get_cmdline_user_args(); var sd := int(a[0]); seed(sd); var m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame; m.set_process(false); RenderingServer.render_loop_enabled = false; m.league.file = ""; m.play_friendly(float(a[2])); var f: Fives = m.fives; f.helps = a.size() < 4; f.phase = "play"
	var dice := RandomNumberGenerator.new(); dice.seed = sd * 7; var near: Runner = null; var least := 9.0; var out := [0, 0, 0]; var off := 0.0; var next := 60; var clock := -1; var far := true
	for t in int(float(a[1]) * 60):
		m._idle = 0.0; var me: Runner = m.man; var b: Ball = f.ball; if t % 20 == 0: off = dice.randfn(0.0, 0.6)
		var to := Fives.flat(b.spot + b.vel * 0.25 - me.position); var own: bool = me.ball == b and me.touch.mine(); var v := to.normalized().rotated(off) if not own else Vector2(1, dice.randfn(0, 0.2)).normalized()
		m._stick = 0 if to.length() > 0.5 or own else -1; m._thumb = v.rotated(-m._view_turn()) if m._stick == 0 else Vector2.ZERO; me.sprint = to.length() > 4.0 and not own
		if own: next -= 1
		if own and next <= 0 and f.phase == "play": f.kick("hard" if me.position.x > Fives.L - 13.0 else "side", dice.randf_range(0.1, 0.5), false); next = dice.randi_range(30, 100)
		if f.hands() and dice.randf() < 0.03: f.order("PASS")
		m.tick(1.0 / 60.0); if t % 30 == 0: await process_frame
		if f.phase != "play" or b.held: near = null; clock = -1; continue
		var gap := Fives.flat(b.spot - m.man.position).length(); if gap > 1.5 and clock < 0: near = null
		if near == null and gap < 1.0 and b.spot.y < 1.0 and f._kicker != m.man and far: near = m.man; clock = 45; far = false # it comes to him from somebody else
		if gap > 1.5: far = true
		if clock > 0:
			clock -= 1
			if clock == 0: # three quarters of a second later: who is nearest to it?
				var who: Runner = null
				for r in f.men: if who == null or r.position.distance_squared_to(b.spot) < who.position.distance_squared_to(b.spot): who = r
				if f._kicker != near: out[0 if who == near else 1 if f.team[who] == 0 else 2] += 1
				clock = -1; near = null
	print("NEARLY %s %d %d %d score %d %d shots %d %d passes %d of %d, theirs %d of %d, helped %d" % [a[0], out[0], out[1], out[2], f.sides[0].score, f.sides[1].score, f.stats.shots[0], f.stats.shots[1], f.stats.good[0], f.stats.passes[0], f.stats.good[1], f.stats.passes[1], f.helped]); quit()
