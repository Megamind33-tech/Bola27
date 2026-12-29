extends SceneTree
## Planted boots must not slide, sink or float at any speed, and knees must only bend backwards.
const Player := preload("res://scripts/player.gd")
func _init() -> void: _go()
func _go() -> void:
	await process_frame
	var failed := 0; var p = Player.new(); root.add_child(p); p.dress(0, 3, "A", 4); p.scale = Vector3.ONE; p.turn_to(Vector3(1, 0, 0), 1.0) # look where he runs, or a knee is measured sideways
	var cur := [p]
	var at := func(n: String) -> Vector3: return cur[0].body.global_transform * cur[0].body.get_bone_global_pose(cur[0].body.find_bone(n)).origin
	for v in [0.0, 1.4, 2.2, 2.9, 4.0, 5.2, 6.4, 8.0]:
		for i in 90: p.move(Vector3(v, 0, 0), 1.0 / 60.0)
		var slide := []; var low := INF; var knee := INF; var old := {}; var planted := 0; var n := 240
		for i in n:
			p.move(Vector3(v, 0, 0), 1.0 / 60.0)
			for s in ["_L", "_R"]:
				var t: Vector3 = at.call("toe" + s); low = minf(low, t.y)
				if old.has(s) and t.y < 0.045 and old[s].y < 0.045: slide.append((t - old[s]).length() * 60.0); planted += 1
				old[s] = t
				var h: Vector3 = at.call("thigh" + s); var k: Vector3 = at.call("shin" + s); var f: Vector3 = at.call("foot" + s); knee = minf(knee, (k - (h + f) * 0.5).dot(p.facing))
		slide.sort(); var mid: float = slide[slide.size() / 2] if slide.size() else -1.0
		var ok: bool = mid >= 0.0 and mid < 0.12 + v * 0.14 and low > -0.03 and knee > -0.03; failed += int(not ok)
		print("%s %.1f m/s: planted foot moves %.2f m/s (median), lowest toe %.3f, knee %.3f in front, planted %d%%" % ["PASS" if ok else "FAIL", v, mid, low, knee, planted * 50 / n])
	# nobody sinks into the grass while diving, sliding or falling, and dives reach the ball
	for d in [[Vector3(2.3, .2, .3), .5], [Vector3(2.4, 1.1, .3), .5], [Vector3(-2.4, 2.0, .3), .55], [Vector3(-1.1, .3, .3), .4], [Vector3(0, 0, 0), 0.0, "slide"], [Vector3(0, 0, 0), 0.0, "fall"]]:
		p = Player.new(); root.add_child(p); p.dress(0, 0, "A", 1); p.scale = Vector3.ONE; p.turn_to(Vector3(0, 0, 1), 1.0); for i in 30: p.guard(Vector3.ZERO, Vector3(0, 0, 1), 1.0 / 60.0)
		cur[0] = p
		if d.size() > 2: p.act(d[2], Vector3(0, 0, 5))
		else: p.dive(d[0], d[1])
		var low := INF; var near := INF; var which := ""; var step := 0.0; var hip: Vector3 = at.call("hips")
		for i in 135:
			p.move(Vector3.ZERO, 1.0 / 60.0); var now: Vector3 = at.call("hips"); step = maxf(step, (now - hip).length() * 60.0); hip = now
			for n in ["head", "uparm_L", "uparm_R", "loarm_L", "loarm_R", "hand_L", "hand_R", "hips", "thigh_L", "thigh_R", "shin_L", "shin_R", "foot_L", "foot_R"]:
				var y: float = at.call(n).y - {"head": .10, "uparm": .08, "loarm": .04, "hand": .03, "hips": .11, "thigh": .09, "shin": .05, "foot": .04}[n.get_slice("_", 0)]
				if y < low: low = y; which = "%s at %.2f s" % [n, i / 60.0]
			if d.size() == 2: near = minf(near, minf((at.call("hand_L") - d[0]).length(), (at.call("hand_R") - d[0]).length()))
		var fine: bool = low > -0.015 and (d.size() > 2 or near < 0.26) and step < 9.0; failed += int(not fine)
		print("%s %s: lowest point %.3f (%s), gloves to ball %.2f m, fastest hips %.1f m/s" % ["PASS" if fine else "FAIL", d[2] if d.size() > 2 else "dive to %s" % d[0], low, which, near, step])
	quit(failed)
