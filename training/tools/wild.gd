extends SceneTree
## wild.gd -- seed fps : 90 s of random stick, uneven frames; how well he keeps the ball
func _init() -> void: _go()
func _go() -> void:
	var a := OS.get_cmdline_user_args(); seed(int(a[0])); var m = load("res://main.tscn").instantiate(); m.drill = "run"; root.add_child(m); await process_frame; m.set_process(false); await process_frame; var r = m.man; var t := 0.0; var next := 0.0; var far := 0.0; var away := 0.0; var stuck := 0.0; var worst := 0; var bad := ""; var lag := []; var asked := -1.0; var lostt := 0.0; var run_ := 0.0; var maxstuck := 0.0
	while t < 90.0:
		m._idle = 0.0; var dt := randf_range(0.7, 1.4) / float(a[1])
		if t > next:
			next = t + randf_range(0.15, 2.2); r.want = Vector2.from_angle(randf() * TAU) * [0.0, 0.4, 0.8, 1.0, 1.0].pick_random(); r.sprint = randf() < 0.4
			if absf(r.position.x) > 40 or absf(r.position.z) > 30: r.want = -Vector2(r.position.x, r.position.z).normalized()
			asked = t
		var u := Time.get_ticks_usec(); m.tick(dt); worst = maxi(worst, Time.get_ticks_usec() - u); t += dt; await process_frame
		var gap := Vector2(r.ball.spot.x - r.mind.pos.x, r.ball.spot.z - r.mind.pos.z).length(); far = maxf(far, gap); if gap > 1.3: away += dt
		if asked >= 0 and r.mind.want.distance_to(r.want) < 0.1: lag.append(t - asked); asked = -1.0
		if r.want.length() > 0.12 and r.touch.left < 0:
			stuck += dt; lostt += dt; maxstuck = maxf(maxstuck, stuck); if stuck > 1.5 and stuck - dt <= 1.5: bad += " %.1f/%s/gap%.1f" % [t, r._act, gap]
		elif r.touch.why != "reach" or r.want.length() < 0.12: stuck = 0.0
	lag.sort(); print("WILD seed %s fps %s touches %d furthest %.2f away>1.3m %.1fs no plan %.1fs longest %.1f | stick answered median %.2f 90%% %.2f worst %.2f | worst step %d us |%s" % [a[0], a[1], r.touch.count, far, away, lostt, maxstuck, lag[lag.size() / 2], lag[int(lag.size() * 0.9)], lag[-1], worst, bad]); quit()
