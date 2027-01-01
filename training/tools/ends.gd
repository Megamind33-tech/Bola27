# -- seed level [futsal] : do the sides play toward the other goal after half time? The game plays itself; each goal is checked against the end it was scored at, each shot against the side that made it
extends SceneTree
func _init() -> void: go()
func go() -> void:
	var a := OS.get_cmdline_user_args(); seed(int(a[0])); var m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame; m.set_process(false); m.league.file = ""; var f: Fives = m.fives
	if a.size() > 2: m.rules = "futsal"
	m.play_friendly(float(a[1])); f.by_itself = true; m.driven = true; var was := [0, 0]; var ill := 0; var goals := [0, 0]; var side := [0.0, 0.0]; var n := [0, 0]; f.clock = 90.0; var skip := false
	for t in 60 * 260:
		m._idle = 0.0; m.tick(1.0 / 60.0); var h: int = f.half - 1
		if f.half == 2 and not skip: skip = true; f.clock = Fives.HALF + 60.0
		if f.phase == "play" and not f.opening:
			n[h] += 1; side[h] += f.sides[0].men[0].position.x
			if t % 60 == 0 and (absf(f.sides[0].men[0].position.x) < 8.0 or signf(f.sides[0].men[0].position.x) != (-1.0 if h == 0 else 1.0)): ill += 1; print("KEEPER at ", f.sides[0].men[0].position, " half ", h + 1, " ", f.sides[0].men[0].state)
		for i in 2:
			if f.sides[i].score > was[i]:
				was[i] = f.sides[i].score; goals[h] += 1; var at := signf(f.ball.spot.x); if at != (1.0 if (i == 0) == (h == 0) else -1.0): ill += 1; print("WRONG END ", i, " half ", h + 1, " ", f.ball.spot)
		if f.phase == "over": break
	print("ENDS keeper at %.1f then %.1f  goals %s  score %d:%d  shots %s saves %s ill %d" % [side[0] / maxf(n[0], 1), side[1] / maxf(n[1], 1), goals, f.sides[0].score, f.sides[1].score, f.stats.shots, f.stats.saves, ill]); quit()
