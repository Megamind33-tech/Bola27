# [-- folder] : a final is not any match: the cup on its column before the kick-off, THE FINAL in letters on the ground, a big place, a louder house, a rival who is harder than in the round before. Pictures if a folder is given (not headless).
extends "res://tools/world.gd"
func go() -> void:
	seed(6); m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame; m.set_process(false); m.short = false; RenderingServer.render_loop_enabled = false; var l: League = m.league; l.file = "user://final_check.cfg"; l.dice.seed = 5; m.daily.list = []; m.show_.wants = 0; m.world.dice.seed = 4; var f: Fives = m.fives; var e: Entrance = m.entrance
	var u: WorldCup = m.world; u.enter("zm", "world"); var hard := []
	while u.state == "on" and u.stage() < 3: hard.append(u.more_()); u.finish(3, 0)
	hard.append(u.more_()); var up := true; for i in hard.size() - 1: up = up and hard[i + 1] > hard[i]
	ok("harder with every match: %s" % [hard.map(func(v): return snappedf(v, 0.01))], up and hard.size() == 6)
	u.open(); tap("PLAY"); tap("KICK OFF"); tap("PLAY"); run(3); ok("the cup is in the show", e.on and e.final_ and e.shots.any(func(q): return q[0] == "cup")); ok("the house knows", m.sounds.air.grand); var seen := {}
	for n in 60 * 60:
		if not e.on: break
		run(1); if n % 20 == 0: await process_frame
		if not e.on: break
		var q: Array = e.shots[e._i]; var s: float = f._t - e._from(e._i)
		for k in [0.35, 0.8]: if q[0] in ["ar", "cup", "walk"] and absf(s - k * q[3]) < 0.0084: seen[q[0]] = true; await process_frame; await shot("%s_%d" % [q[0], int(k * 100)])
	ok("seen: %s" % [seen.keys()], seen.has("cup") and seen.has("ar")); ok("and gone again", e._cup == null); run(40); await shot("kickoff"); run(200); await shot("play"); m.go_home()
	var c: Cup = m.cup
	for i in 4:
		c.won = [1, 1, 1, 1]; c.leave(); c.enter(i); var a := []; var where := []
		while c.state == "on":
			a.append(c.foe().level); where.append(c.ground_())
			if c.stage() == 2: break
			c.finish(2, 0)
		ok("%s: %s, the final in the %s" % [Cup.CUPS[i][0], where, where[-1]], where[-1] in Place.VENUES and Lift.last(c)); 
	m.play_friendly(1.0); ok("a friendly is a friendly", not m.sounds.air.grand); DirAccess.remove_absolute(l.file); print("FINAL ", "all right" if bad == 0 else "%d WRONG" % bad); quit()
