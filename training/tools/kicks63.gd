extends SceneTree
## kicks.gd: every kick in 60 s of the drill: wait from order to strike, boot-ball at the strike, speed of the boot, result
func _init() -> void: _go()
func _go() -> void:
	seed(4); var m = load("res://main.tscn").instantiate(); m.drill = "shoot"; root.add_child(m); await process_frame; m.set_process(false); await process_frame; var r = m.man; var tc = r.touch; var n := 0; var t0 := -1.0; var was := ""; var inside := 0; var prev := [Vector3.ZERO, Vector3.ZERO]; var goals := 0; var worst := 0; var log := {}; var from := ""; var held := 0; var at := Vector3.ZERO; var late := false
	for i in 60 * 63:
		var u := Time.get_ticks_usec(); m.tick(1 / 60.0); worst = maxi(worst, Time.get_ticks_usec() - u); await process_frame; var t := i / 60.0; var b = r.ball
		if tc.asked != "" and was == "": t0 = t
		was = tc.asked
		if r.state == "kick" and r.mind.run_up > 0 and from == "": from = "%s from %.2f pace %.1f ball %.1f away slide %.3f twist %d" % [r._act, r._t, r.pace, b.spot.distance_to(r.mind.pos), r.mind.slide.length() * r.mind.n, rad_to_deg(r.mind.twist * r.mind.n)]
		if b and r.plant.ball: for k in 2: if r.plant.toes[k].distance_to(b.position) < 0.15: inside += 1; print("   in ball %.2f foot %d %s %.2f run up %d" % [t, k, r._act, r.plant.toes[k].distance_to(b.position), r.mind.run_up])
		if tc.kicks != n: n = tc.kicks; at = b._was; at = r.mind.spot(); late = true
		elif late:
			late = false; var f: int = tc.last; var toe: Vector3 = r.plant.toes[f]; var sp := Vector3.ZERO
			print("KICK %.2f %s | %s | waited %.2f | toe-ball %.2f boot %.1f m/s | plant foot-ball %.2f | %s" % [t, tc.told, from, t - t0, Vector2(toe.x - at.x, toe.z - at.z).length(), (toe - prev[f]).length() * 60, r.plant.toes[1 - f].distance_to(at), "toe height %.2f" % toe.y]); from = ""
		if m.goal.hit != goals: goals = m.goal.hit; print("   GOAL %.2f" % t)
		for k in 2: prev[k] = r.plant.toes[k]
	print("SUM kicks %d goals %d inside %d worst step %d us" % [n, goals, inside, worst]); quit()
