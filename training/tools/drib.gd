extends SceneTree
## drib.gd : every touch of the demo: which foot, real distance boot-ball, speed of ball after; ball through legs; time lost
func _init() -> void: _go()
func _go() -> void:
	seed(4); var m = load("res://main.tscn").instantiate(); m.drill = "run"; root.add_child(m); await process_frame; m.set_process(false); await process_frame; var r = m.man; var tc = r.touch; var n := 0; var last := 0; var thru := 0; var cost := 0; var worst := 0; var far := 0.0; var tw := 0.0; var miss := []
	for i in 60 * 34:
		var u := Time.get_ticks_usec(); m.tick(1 / 60.0); u = Time.get_ticks_usec() - u; cost += u; worst = maxi(worst, u); await process_frame; var t: float = i / 60.0; var b = r.ball
		var gap := Vector2(b.spot.x - r.mind.pos.x, b.spot.z - r.mind.pos.z).length(); far = maxf(far, gap)
		for k in 2:
			var d: Vector3 = r.plant.toes[k] - b.position; if d.length() < 0.15: thru += 1; print("  in %.2f %s foot %d %.2f since touch %.2f %s" % [t, r._act, k, d.length(), t - tw, tc.why])
		if tc.count != last:
			last = tc.count; tw = t; var toe: Vector3 = r.plant.toes[tc.last]; var d := Vector2(toe.x - b.position.x, toe.z - b.position.z).length(); miss.append(d); var f: Vector3 = tc._front(r.mind)
			print("T %.2f %s %s pace %.1f boot-ball %.2f height %.2f | ball %.1f m/s dir %d next in %.2f (%s) gap %.2f" % [t, "LR"[tc.last], r._act, r.pace, d, toe.y, b.vel.length(), rad_to_deg(wrapf(atan2(b.vel.x, b.vel.z) - r.facing, -PI, PI)), tc.left / 60.0, tc.why, gap])
		if tc.left < 0 and r.want.length() > 0.12 and i % 12 == 0: print("  lost %.2f %s gap %.2f ball %.1f want %s" % [t, r._act, gap, b.vel.length(), r.want.round()])
	miss.sort(); print("SUM touches %d boot-ball median %.2f worst %.2f | boot inside ball %d ticks | without plan %d | furthest %.2f | step mean %d us worst %d" % [last, miss[miss.size() / 2], miss[-1], thru, tc.lost, far, cost / 2040, worst]); quit()
