extends SceneTree
## kwild.gd -- seed fps : 60 s of random running and random kicks. Wait from order to strike, contact, direction error.
func _init() -> void: _go()
func _go() -> void:
	var a := OS.get_cmdline_user_args(); var fps := float(a[1]); var m = load("res://main.tscn").instantiate(); m.drill = "run"; root.add_child(m); await process_frame; m.set_process(false); await process_frame; seed(int(a[0])); var r = m.man; var tc = r.touch; m.goal.position.x = 400
	var t0 := -1.0; var how := ""; var n := 0; var waits := []; var gaps := []; var next := 1.5; var stick := 0.0; var late := false; var at := Vector3.ZERO; var bad := 0; var wrong := 0; var feet := [0, 0]
	for i in int(60 * fps):
		var t := i / fps; m._idle = 0.0
		if t > stick and tc.asked == "": stick = t + randf_range(0.4, 2.0); r.want = Vector2.ZERO if randf() < 0.25 else Vector2.from_angle(randf() * TAU) * randf_range(0.4, 1.0); r.sprint = randf() < 0.35
		if r.position.length() > 30 and r.state != "kick" and tc.asked == "": r.position = Vector3.ZERO; m.give(true)
		if tc.away > 0.9: m.give(true); next = t + randf_range(0.2, 2.5)
		if t > next and tc.asked == "" and tc.mine() and r.state != "kick":
			tc.prefer = randi() % 3 - 1; if randf() < 0.5: r.want = Vector2.from_angle(randf() * TAU)
			tc.ask("hard" if randf() < 0.5 else "side", randf()); t0 = t; how = "%s pace %.1f off %d foot %d gap %.2f" % [r.state, r.pace, rad_to_deg(wrapf(tc.way - r.facing, -PI, PI)), tc.prefer, tc.man.ball.spot.distance_to(r.mind.pos)]
		m.tick(1 / fps); await process_frame
		if r.plant.ball and r.state == "kick": for q in 2: if r.plant.toes[q].distance_to(m.ball.position) < 0.14: print("   IN t%.2f %s foot %d up %d dist %.2f rel %s" % [t, r._act, q, r.mind.run_up, r.plant.toes[q].distance_to(m.ball.position), (Basis(Vector3.UP, -r.facing) * (r.plant.toes[q] - m.ball.position)).snappedf(0.01)])
		if late: late = false; var toe: Vector3 = r.plant.toes[tc.last]; gaps.append(Vector2(toe.x - at.x, toe.z - at.z).length())
		if tc.kicks != n:
			n = tc.kicks; late = fps == 60.0; at = r.mind.spot(); waits.append(t - t0); feet[tc.last] += 1; var off: float = tc.missed; if off > 0.15: wrong += 1; print("  MISS off plan %.2f %s" % [off, how])
			if tc.prefer >= 0 and tc.last != tc.prefer: print("  other foot: ", how)
			if t - t0 > 1.6: print("  LATE %.2f %s %s" % [t - t0, r._act, how])
		if tc.asked != "" and t - t0 > 4.0: bad += 1; print("  NEVER ", how, " now ", r.state, " pace %.1f gap %.2f left %d" % [r.pace, m.ball.spot.distance_to(r.mind.pos), tc.left]); tc.asked = ""; m.give(true)
	waits.sort(); gaps.sort(); print("KWILD seed %s fps %d kicks %d left/right %s wait median %.2f 90%% %.2f worst %.2f | contact median %.2f worst %.2f | never %d off %d" % [a[0], fps, n, feet, waits[waits.size() / 2], waits[int(waits.size() * 0.9)], waits[-1], gaps[gaps.size() / 2] if gaps else -1.0, gaps[-1] if gaps else -1.0, bad, wrong]); quit()
