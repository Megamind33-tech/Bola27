# -- seed shots what [list] : the special shots, one after the other, from 8 to 18 m, each against a goalkeeper in his place. what = thunder banana ghost moon sky, or all
extends SceneTree
func _init() -> void: go()
func go() -> void:
	var a := OS.get_cmdline_user_args(); seed(int(a[0])); var m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame; m.set_process(false); m.league.file = ""; var f: Fives = m.fives; f.rival = Fives.RIVAL.duplicate(); f.rival.level = 1.25; f.start(); m.driven = true; await process_frame
	var what: Array = Trait.SHOTS.keys() if a[2] == "all" else [a[2]]; var out := {}
	for n in int(a[1]):
		var w: String = what[n % what.size()]; f.clock = 0.0; f.kickoff(0); f.phase = "play"; f.opening = false; f.waits = false; f._seats = {}; var h: Runner = f.sides[0].men[3]; var x := randf_range(8.0, 17.0); var z := randf_range(-6.0, 6.0)
		for r in f.men: if r != h and r != f.sides[1].men[0]: r.position = Vector3(-15.0 + randf() * 6.0, 0, randf_range(-9, 9))
		var k: Runner = f.sides[1].men[0]; k.position = Vector3(Fives.L - 1.6, 0, z * 0.15); h.position = Vector3(Fives.L - x, 0, z); f.ball.put(h.position + Vector3(0.5, 0, 0)); f._own(h, false); m.man = h; h.able.shot = w; h.facing = PI / 2; h.mind._go("idle", 0.1); f.flair.has[0] = Flair.NEED; h.want = Vector2(1, 0); h.sprint = false; var back := w == "sky" and n % 2; var did := ""; var score: int = f.sides[0].score; var saves: int = f.sides[1].keeper.saves; var t0 := -1; var fast := 0.0
		for t in 60 * 6:
			m._idle = 0.0; m.man.want = Vector2(-1.0 if back else 1.0, 0.0) * (0.5 if t < 40 else 0.3); if t == 40: f.kick("hard", 0.5, false)
			m.tick(1.0 / 60.0); if f.flair.last != "" and t0 < 0 and f.flair.shots[0] > 0: t0 = t; fast = f.fast; f.flair.shots[0] = 0
			if h.touch.told != did: did = h.touch.told; if a.size() > 3: print("  %d %s: %s  state %s ball %s" % [t, w, did, h.state, f.ball.spot])
			if a.size() > 4 and n == int(a[4]) and t > 40 and t % 6 == 0: print("    %d %s %s kind %s high %s coming %s at %d ball %s keeper %s holder %s ph %s passed %s away %.2f" % [t, h.state, h.position, h.touch._kind, h.touch.high, h.touch.coming, h.touch._air_at, f.ball.spot, k.position, f.holder == h, f.phase, h.touch.passed != null, h.touch.away])
			if f.sides[0].score > score or t0 >= 0 and t > t0 + 90: break
		var key := w; if not out.has(key): out[key] = {"shots": 0, "struck": 0, "goal": 0, "saved": 0, "wide": 0, "ms": 0.0, "wait": 0}
		var o: Dictionary = out[key]; o.shots += 1; if t0 >= 0: o.struck += 1; o.ms += fast; o.wait += t0 - 40
		if f.sides[0].score > score: o.goal += 1
		elif f.sides[1].keeper.saves > saves: o.saved += 1
		elif t0 >= 0: o.wide += 1
		if a.size() > 3: print("%d %s from %.1f m: %s" % [n, w, x, "GOAL" if f.sides[0].score > score else "struck" if t0 >= 0 else "NOT STRUCK"])
		f.flair.last = ""; f.phase = "play"
	for k in out: var o: Dictionary = out[k]; print("FLAIR %s shots %d struck %d goal %d saved %d wide %d  %.1f m/s, struck after %.2f s" % [k, o.shots, o.struck, o.goal, o.saved, o.wide, o.ms / maxf(o.struck, 1), o.wait / 60.0 / maxf(o.struck, 1)])
	quit()
