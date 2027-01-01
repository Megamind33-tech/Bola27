# a man without the ball runs at full pace and is asked for another way: how long until his body looks there, and until he runs there at 2.5 m/s
extends SceneTree
func _init() -> void: go()
func go() -> void:
	var fps := 60.0; var m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame; m.set_process(false)
	for run in [3.0, 5.0, 7.0]:
		for deg in [90, 135, 180]:
			var looks := []; var runs := []; var lost := []; var q0 := 0.0
			for n in 8:
				var q := Mover.new(); q.match_ = true; q.facing = 0.0; q.pace = run; q.state = "move"; q.running = true; var w := Vector3(0, 0, 1); var goal := Vector3(sin(deg_to_rad(deg)), 0, cos(deg_to_rad(deg))); var t := 0.0
				for i in int((0.9 + n * 0.07) * fps): q.want = Vector2(0, clampf(run / 5.2, 0.0, 1.0)); q.sprint = run > 6; q.tick()
				q0 = q.pace; var from := q.pos; var seen := -1.0; var gone := -1.0
				while t < 3.0 and gone < 0.0:
					q.want = Vector2(goal.x, goal.z); q.sprint = false; q.tick(); t += 1.0 / fps
					if seen < 0.0 and absf(wrapf(atan2(goal.x, goal.z) - q.facing, -PI, PI)) < 0.35: seen = t
					if seen > 0.0 and q.velocity().dot(goal) > 2.5: gone = t
				looks.append(seen); runs.append(gone); lost.append((q.pos - from).dot(w))
			looks.sort(); runs.sort(); lost.sort(); print("ABOUT at %.1f m/s, %3d degrees: looks there after %.2f s, runs there after %.2f s (slowest %.2f), carried on %.1f m" % [q0, deg, looks[4], runs[4], runs[7], lost[4]])
	quit()
