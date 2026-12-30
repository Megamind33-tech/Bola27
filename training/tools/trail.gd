extends SceneTree
## trail.gd -- [v] : stop, get a ball at his feet, go off another way, turn; does the ball ever trail behind while it is "his"?
func _init() -> void: _go()
func _go() -> void:
	var m = load("res://main.tscn").instantiate(); m.drill = "run"; root.add_child(m); await process_frame; m.set_process(false); await process_frame; var r = m.man; var v := OS.get_cmdline_user_args().size() > 0; var bad := 0; var worst := 0.0; var ghost := 0; var was := 0; var shown := 0
	for n in 60:
		seed(n); r.position = Vector3(0, 0, 0); m.ball = m.balls[3]; m.give(true); var way := Vector2.from_angle(n * 0.7); var hit := false
		for i in 260:
			if i == 130 + n % 30: way = way.rotated([PI / 2, PI, -PI / 2][n % 3])
			r.want = way if i < 215 else Vector2.ZERO; r.step(1 / 60.0); await process_frame
			var b = r.ball; var g := Vector2(b.spot.x - r.mind.pos.x, b.spot.z - r.mind.pos.z).length(); worst = maxf(worst, g)
			if r.touch.count != was:
				was = r.touch.count; if g > 1.0: ghost += 1; if v and shown < 12: print("  GHOST n %d i %d gap %.2f why %s foot %d act %s" % [n, i, g, r.touch.why, r.touch.last, r._act])
			if g > 1.7: hit = true
			if v and shown < 1 and n == 0 and i % 8 == 0: print("  n %d i %d %s pace %.1f gap %.2f ball v %.1f left %d %s face off %.0f" % [n, i, r._act, r.pace, g, b.vel.length(), r.touch.left, r.touch.why, rad_to_deg(wrapf(atan2(way.x, way.y) - r.facing, -PI, PI))])
		if hit: bad += 1; if v and shown < 3: shown += 1; print("  bad n ", n)
	print("TRAIL of 60: ball left behind %d, touched from more than 1 m away %d times, worst gap %.2f" % [bad, ghost, worst]); quit()
