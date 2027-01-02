extends SceneTree
## How much the men run in a match led by the game: metres a minute and how they move, split by what each is doing. Aim: 110 to 150 m a minute, 8 to 15 % of the time faster than 5 m/s. args: seconds seeds [first seed]
func _init() -> void: go()
func go() -> void:
	var a := OS.get_cmdline_user_args(); var first := int(a[2]) if a.size() > 2 else 1; var by := {}; var all := [0, 0.0, 0, 0, 0]; var goals := [0, 0]; var shots := [0, 0]; var passes := [0, 0]; var good := [0, 0]
	for s in range(first, first + int(a[1])):
		seed(s); var m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame; m.set_process(false); m.league.file = ""; RenderingServer.render_loop_enabled = false; m.play_friendly(1.25); var f: Fives = m.fives; f.by_itself = true; f.kickoff(1); var was := {}
		for i in int(float(a[0]) * 60):
			m._idle = 99.0; m._process(1.0 / 60); if i % 20 == 0: await process_frame
			if f.phase != "play": was = {}; continue
			for r in f.men:
				var q: Fives.Five = f.of(r); if r == q.men[0]: continue
				var ours: bool = f.holder != null and f.team[f.holder] == f.team[r] or f.holder == null and f.last == f.team[r]
				var k := "on the ball" if r == f.holder else "after a loose ball" if f.by_ball(r) else "pressing" if r == q.press and not ours else "in attack" if ours else "in defence"
				var step: float = (r.position - was.get(r, r.position)).length(); was[r] = r.position
				if not by.has(k): by[k] = [0, 0.0, 0, 0, 0]
				for z in [all, by[k]]: z[0] += 1; z[1] += step; z[2] += int(step * 60 > 5.0); z[3] += int(step * 60 < 2.0); z[4] += int(step * 60 < 0.3)
		for j in 2: goals[j] += f.sides[j].score; shots[j] += f.stats.shots[j]; passes[j] += f.stats.passes[j]; good[j] += f.stats.good[j]
		m.queue_free(); await process_frame
	for k in by: var z: Array = by[k]; print("  %-20s %2d %% of the time %4d m/min  sprint %2d %%  walk %2d %%  stand %2d %%" % [k, 100 * z[0] / all[0], int(z[1] / z[0] * 3600), 100 * z[2] / z[0], 100 * z[3] / z[0], 100 * z[4] / z[0]])
	print("PACE %d m a minute, sprint %d %%, walk or stand %d %%; passes %s good %s shots %s goals %s" % [int(all[1] / all[0] * 3600), 100 * all[2] / all[0], 100 * all[3] / all[0], passes, good, shots, goals]); quit()
