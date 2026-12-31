# -- seed seconds [grass] : both sides led by the game: how often does a man swing and the ball is not there?
extends SceneTree
func _init() -> void: go()
func go() -> void:
	var a := OS.get_cmdline_user_args(); seed(int(a[0])); var m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame; m.set_process(false); m._start(4); await process_frame; var f = m.fives; f.by_itself = true; if a.size() > 2: Ball.ROLL = 1.2; Ball.GRASS = 0.04
	var was := {}; var kicks := 0; var missed := 0; var how := {}; for r in f.men: was[r] = [r.touch.kicks, r.touch.missed_it]
	for t in int(a[1]) * 60:
		m._idle = 90.0; m.tick(1.0 / 60.0)
		for r in f.men:
			kicks += r.touch.kicks - was[r][0]
			if r.touch.missed_it > was[r][1]:
				missed += 1; var s: Vector3 = f.ball.spot - r.mind.spot(); var w := Vector3(sin(r.facing), 0, cos(r.facing)); how[r.mind.act.trim_suffix("_m")] = how.get(r.mind.act.trim_suffix("_m"), 0) + 1
				if r.mind.state == "kick": print("  %s ahead %.2f side %.2f ball %.1f m/s skid %.1f" % [r.mind.act, s.dot(w), s.dot(w.cross(Vector3.UP)), f.ball.vel.length(), f.ball.skid])
			was[r] = [r.touch.kicks, r.touch.missed_it]
	print("MISSES %d of %d %s" % [missed, kicks, how]); quit()
