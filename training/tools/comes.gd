# -- kind times pictures_a_second [list] : the goalkeeper of the five a side put to it. roll = a ball rolls his way, an attacker behind it; lie = it lies in front of his goal; alone = a man comes through alone; back = his own man passes back to him; far = a loose ball outside his area; high = a ball drops in front of him. Who gets it?
extends SceneTree
func _init() -> void: _go()
func _go() -> void:
	var a := OS.get_cmdline_user_args(); var kind := a[0]; seed(7); var m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame; m.set_process(false); m._start(4); var f: Fives = m.fives; f.by_itself = true; RenderingServer.render_loop_enabled = false; var b: Ball = m.ball; var fps := float(a[2]); var tell := a.size() > 3
	var res := {}; var out := 0.0; var secs := 0.0; var L := Fives.L
	for n in int(a[1]):
		var i := n % 2; f.sides[0].score = 0; f.clock = 0.0; f.half = 1; f.kickoff(1 - i); f.phase = "play"; f.opening = false; f._drop(); var s = f.sides[i]; var k: Keeper = s.keeper; var gk: Runner = s.men[0]; var g: float = s.own.position.x; var d: float = signf(-g)
		for r in f.men: if r != gk: var k_: int = f.of(r).men.find(r); r.position = Vector3(-g * 0.6, 0, randf_range(-7.5, 7.5)) if kind != "back" else Vector3(g + d * [0.0, 14.0, 11.0, 17.0][k_] - d * (1.8 if f.team[r] != i else 0.0), 0, [0.0, 0.0, -6.5, 5.5][k_] + randf_range(-1.5, 1.5)) # the others: about where a match has them, each with his marker
		for q in int(fps * 0.5): b.put(Vector3(g + d * 22.0, 0, 0)); m._idle = 50.0; m.tick(1.0 / fps); await process_frame
		f._drop(); var foe: Runner = f.sides[1 - i].men[Fives.N]; var z := randf_range(-4.0, 4.0); var p := Vector3(g + d * 14.0, 0, z)
		foe.touch.reset(); foe.mind._go("idle", 0.1); foe.facing = -d * PI / 2.0
		match kind:
			"roll": b.put(p); var to := Vector3(g + d * 3.0, 0, z * 0.3 + randf_range(-3, 3)) - p; b.kick(atan2(to.x, to.z), randf_range(6.0, 11.0), 0.0, 0.0); foe.position = p + Vector3(d * 3.0, 0, 0)
			"lie": b.put(Vector3(g + d * randf_range(4.0, 7.0), 0, z)); foe.position = b.spot + Vector3(d * randf_range(5.0, 7.0), 0, randf_range(-3, 3))
			"alone": b.put(p); foe.position = p + Vector3(d * 0.5, 0, 0); f._own(foe, false)
			"back": var mate: Runner = f.sides[i].men[1]; mate.position = p + Vector3(0, 0, 3); mate.facing = -d * PI / 2.0; b.put(p); f._kicker = mate; f.kicked = i; var to := Vector3(g + d * 1.5, 0, 0) - p; b.kick(atan2(to.x, to.z), randf_range(7.0, 10.0), 0.0, 0.0); foe.position = p + Vector3(d * 5.0, 0, -3)
			"far": b.put(Vector3(g + d * randf_range(9.0, 11.0), 0, z)); foe.position = b.spot + Vector3(d * 12.0, 0, randf_range(-3, 3))
			"high": b.put(Vector3(g + d * 17.0, 0, z * 2.0)); var to := Vector3(g + d * randf_range(2.5, 5.0), 1.6, randf_range(-3, 3)); b.kick(atan2(to.x - b.spot.x, to.z - b.spot.z), b.lob(to, 0.7), 0.7, 0.0); foe.position = Vector3(g + d * 10.0, 0, z)
		f.last = i if kind == "back" else 1 - i; f._since = 1.0; var feet := false; f.kicked = i if kind == "back" else -1; var was := "nothing in 5 s"; var most := 0.0; var t := 0
		while t < fps * 5.0:
			m._idle = 50.0; m.tick(1.0 / fps); await process_frame; t += 1; most = maxf(most, absf(g - gk.position.x))
			if tell and t % int(fps / 5) == 0: print("  %d %.1f s out %.1f side %.1f %s | ball out %.1f z %.1f y %.1f v %.1f | gap %.1f claims %s hunts %s bold %.1f %s saw %d plan %s told %s | foe %s mine %s | gk %s mine %s asked %s" % [n, t / fps, absf(g - gk.position.x), gk.position.z, gk.mind.act, absf(g - b.spot.x), b.spot.z, b.spot.y, b.vel.length(), f.flat(b.spot - gk.position).length(), k.claims, k.hunts, k.bold, k._task, k._saw, "" if k._plan.is_empty() else k._plan[1], k.told, foe.state, foe.ball == b and foe.touch.mine(), gk.state, gk.ball == b and gk.touch.mine(), gk.touch.asked])
			if f.holder == gk and f.has(gk): feet = true
			if k.holds: was = "in his hands"; break
			if feet and f.holder and f.holder != gk and f.has(f.holder): was = "his feet, then " + ("his side" if f.team[f.holder] == i else "THEIRS"); break
			if f.phase == "goal": was = "GOAL"; break
			if absf(g - b.spot.x) > 16.0 and t > fps: was = "cleared" if not feet else "his feet, cleared"; break
			if f.holder and f.holder != gk and f.team[f.holder] == i and f.has(f.holder): was = "his side"; break
		if tell: print("  -> ", was)
		res[was] = res.get(was, 0) + 1; out += most; secs += t / fps
	print("COMES %s: %s | out by up to %.1f m on average, over after %.1f s" % [kind, res, out / int(a[1]), secs / int(a[1])]); quit()
