# goals that nobody shot: how often does the ball go in more than a second after the last kick, and did the side it went in against have it? The game leads both sides. -- seed seconds level
extends SceneTree
func _init() -> void: go()
func go() -> void:
	var a := OS.get_cmdline_user_args(); seed(int(a[0])); var m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame; m.set_process(false); m.league.file = ""; var f: Fives = m.fives
	f.by_itself = false; var u: Manager = m.manager; u.dice.seed = int(a[0]); u.begin("COACH REY", int(a[0]) % 5); for q in u.squad: for i in q.can.size(): q.can[i] = 76.0 + 20.0 * (float(a[2]) - 1.0)
	m.play_contest(u); f.level = minf(float(a[2]), 1.0); f.edge = clampf(float(a[2]) - 1.0, 0.0, 1.0); var was := [0, 0]; var own := 0; var late := 0; var all_ := 0
	for i in int(a[1]) * 60:
		m.tick(1.0 / 60); if i % 30 == 0: await process_frame
		for s in 2: if f.sides[s].score > was[s]: was[s] = f.sides[s].score; all_ += 1; late += int(f._since > 1.0); own += int(f.holder != null and f.team[f.holder] != s)
	print("OWN seed %s: goals %d, more than a second after a kick %d, the other side on the ball %d" % [a[0], all_, late, own]); quit()
