# -- seed minutes : how does the ball get into the goalkeeper's hands? Whenever he has it: how far was it from them, how fast did it go there, and did it lie on the ground before.
extends SceneTree
func _init() -> void: go()
func go() -> void:
	var a := OS.get_cmdline_user_args(); seed(int(a[0])); var m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame; m.set_process(false); m.league.file = ""; m.daily.list = []; RenderingServer.render_loop_enabled = false; m.play_friendly(1.0); var f: Fives = m.fives; f.by_itself = true; f._t = Entrance.CINEMA + 0.01; var b: Ball = m.ball
	var was := [false, false]; var at := b.spot; var n := 0; var how := {}; var bad := 0
	while n < int(a[1]) * 3600:
		if n % 1200 == 1199 and f.phase == "play" and not b.held: var e := 1 if n % 2400 == 1199 else -1; f._drop(); b.put(Vector3((Fives.L - 1.0) * e, 0, 4.0)); f.last = 0 if f.sides[1].dir * e < 0 else 1; b.spot.y = 9.0; b._hop = 3.0; b.vel = Vector3(9.0 * e, 0, 0); f._kicker = null # over the line: a goal clearance
		n += 1; m._idle = 50.0; m.tick(1.0 / 60.0); if n % 20 == 0: await process_frame
		if f.clock > Fives.HALF * 2.0 - 5.0: f.clock = 5.0; f.half = 1
		if f.phase == "out" and f.laws and f.laws.kind == "clear" and f.cut_ < 0.05: at = b.spot # the picture changes there
		for i in 2:
			var k: Keeper = f.sides[i].keeper; var has_: bool = k.me != null and k.holds
			if has_:
				if not was[i]: how[i] = [k.told if f.phase == "play" else "GOAL KICK", 0.0, at.distance_to(b.spot), k.me.state, 0.0]
				if k._since < 0.8 and how.has(i): how[i][1] = maxf(how[i][1], at.distance_to(b.spot) * 60.0)
			if was[i] and not has_ and how.has(i) or has_ and k._since > 0.8 and how.has(i):
				var h: Array = how[i]; how.erase(i); print("%s state %s, %.2f m from his hands, fastest %.1f m/s" % [h[0], h[3], h[2], h[1]])
			was[i] = has_
		if f.phase != "out" and f.phase != "play": how = {}
		at = b.spot
	print("given ", f.laws.given if f.laws else {}); quit()
