# tricks.gd -- the overhead kick and the hard shot of the show before a match: is the boot at the ball when the ball flies off?
extends SceneTree
func _init() -> void: go()
func go() -> void:
	seed(3); var m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame; m.set_process(false); m.league.file = ""; m.show_.wants = 0; m.where = "roof"; m.go_home(); m._on_with_it(); m.menu.contest = null; m.menu.open("match"); m.menu.call("_go"); m.menu.close(); RenderingServer.render_loop_enabled = false
	var f = m.fives; var e = m.entrance; var got := {}
	for t in 3000:
		m._idle = 99.0; m._process(1.0 / 60); if t % 2 == 0: await process_frame
		if not e.on and f.phase == "play": break
		var k: String = e.shots[maxi(e._i, 0)][0]; if k not in ["bike", "blast"] or not e._plan or absi(e._n - e._plan[0][0]) > 1: continue
		var r: Runner = e._man(e.shots[e._i][1], e.shots[e._i][2]); var least := 9.0
		for b in ["Bip01 L Toe0", "Bip01 R Toe0", "Bip01 L Foot", "Bip01 R Foot"]: least = minf(least, (r.skel.global_transform * r.skel.get_bone_global_pose(r.skel.find_bone(b)).origin).distance_to(f.ball.position))
		got[k] = minf(got.get(k, 9.0), snappedf(least, 0.01))
	var bad: int = int(got.get("bike", 9.0) > 0.25) + int(got.get("blast", 9.0) > 0.25); print("TRICKS boot to the middle of the ball, m: %s %s" % [got, "WRONG" if bad else "fine"]); quit(int(bad > 0))
