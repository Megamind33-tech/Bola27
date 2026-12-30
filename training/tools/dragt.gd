extends SceneTree
## dragt.gd -- skill stick from [v] : asks him to go back at `from`..+19 ticks later moments; was it a drag-back, time till he runs back at 3 m/s, widest gap, jolts
func _init() -> void: _go()
func _go() -> void:
	var a := OS.get_cmdline_user_args(); var m = load("res://main.tscn").instantiate(); m.drill = "run"; root.add_child(m); await process_frame; m.set_process(false); await process_frame; var r = m.man; var b = m.balls[0]; r.mind.skill = float(a[0]); var D := []; var O := []; var far := 0.0
	for n in 20:
		seed(n); r.position = Vector3(-30, 0, 8); r.facing = PI / 2; r.ball = b; b.put(r.position + Vector3(0.5, 0, 0.1)); r.touch.reset(); r.mind._go("idle", 0.2); r.pace = 0.0; r.mind.timing = 0.0; var st := float(a[1]); var at := int(a[2]) + n; var ang := PI + (n % 5 - 2) * 0.2; var way := Vector2(1, 0).rotated(ang); var d0: int = r.touch.drags; var got := -1.0; var went := 0.0; var p0 := Vector3.ZERO; var gap := 0.0; var l0 := 0
		for i in at + 200:
			if i == at: l0 = r.touch.left; p0 = r.position
			if i >= at: went = maxf(went, r.position.x - p0.x)
			if a.size() > 3 and a[3] == "t" and i >= at - 2 and i < at + 90 and n < 3 and i % 3 == 0: print("  %d %s t %.2f pace %.1f gap %.2f ball %.1f left %d %s" % [i - at, r._act, r.mind.t, r.pace, Vector2(b.position.x - r.position.x, b.position.z - r.position.z).length(), b.vel.length(), r.touch.left, r.touch.why])
			r.sprint = a.size() > 4; r.want = (way if i >= at else Vector2(1, 0)) * st; r.step(1 / 60.0); await process_frame
			if i >= at:
				var w := atan2(way.x, way.y); gap = maxf(gap, Vector2(b.position.x - r.position.x, b.position.z - r.position.z).length()); if got < 0 and r.pace > 3.0 and absf(wrapf(r.facing - w, -PI, PI)) < 0.3: got = (i - at) / 60.0
		var dr: bool = r.touch.drags > d0; if got < 0: got = 9.0
		(D if dr else O).append(got); far = maxf(far, gap if dr else 0.0); if a.size() > 3: print("n %d left %d %s %s %.2f gap %.2f overrun %.1f" % [n, l0, r.touch.graded, "DRAG" if dr else "-", got, gap, went])
	D.sort(); O.sort(); print("SUM skill %s stick %s: drag-backs %d of 20, median %.2f worst %.2f gap %.2f | other turns median %.2f worst %.2f" % [a[0], a[1], D.size(), D[D.size() / 2] if D else 0.0, D[-1] if D else 0.0, far, O[O.size() / 2] if O else 0.0, O[-1] if O else 0.0]); quit()
