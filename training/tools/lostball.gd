# -- [pictures a second...] : is the ball drawn where it is, after a goal is shown again, on a slow phone too?
extends SceneTree
func _init() -> void: go()
func go() -> void:
	var bad := false
	for fps: int in (Array(OS.get_cmdline_user_args()).map(func(v): return int(v)) if OS.get_cmdline_user_args() else [30]):
		seed(5); var m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame; m.set_process(false); m.league.file = ""; m.play_friendly(0.97); var f: Fives = m.fives; var most := 0.0; var shown := 0; var far := 0.0; var was := false; var goals := 0; var told := false
		for i in fps * 60:
			m._idle = 99.0; m._process(1.0 / fps); await process_frame
			if f.phase == "play" and f._t > 3.0 and goals < 3 and not told: told = true; f.ball.held = false; f.ball.put(Vector3(f.sides[0].dir * (Fives.L - 2.0), 0, 0.9)); f._own(f.sides[0].men[3], false); f.holder = null; f.ball.kick(atan2(f.sides[0].dir, 0.0), 20.0, 0.0, 0.0)
			if f.phase == "goal" and told: told = false; goals += 1
			if m.replay.on and not was: shown += 1
			was = m.replay.on
			if was: far = maxf(far, f.ball._mesh.global_position.distance_to(m.replay._aim))
			else: most = maxf(most, f.ball._mesh.global_position.distance_to(f.ball.global_position))
		print("BALL at %d a second: goals %d shown again %d, drawn at most %.2f m from where it is%s" % [fps, goals, shown, most, "   WRONG" if most > 0.05 or shown == 0 else ""]); bad = bad or most > 0.05 or shown == 0; m.free(); await process_frame
	print("BALL " + ("WRONG" if bad else "all right")); quit()
