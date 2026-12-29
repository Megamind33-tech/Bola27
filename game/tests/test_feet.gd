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
			for s in ["_L", "_R"]: # planted is down and staying down; a swinging toe only skims past
				var t: Vector3 = at.call("toe" + s); low = minf(low, t.y)
				if old.has(s) and t.y < 0.045 and absf(t.y - old[s].y) * 60.0 < 0.25: slide.append((t - old[s]).length() * 60.0); planted += 1
				old[s] = t
				var h: Vector3 = at.call("thigh" + s); var k: Vector3 = at.call("shin" + s); var f: Vector3 = at.call("foot" + s); knee = minf(knee, (k - (h + f) * 0.5).dot(p.facing))
		slide.sort(); var mid: float = slide[slide.size() / 2] if slide.size() else -1.0
		var ok: bool = mid >= 0.0 and mid < 0.12 + v * 0.14 and low > -0.03 and knee > -0.03; failed += int(not ok)
		print("%s %.1f m/s: planted foot moves %.2f m/s (median), lowest toe %.3f, knee %.3f in front, planted %d%%" % ["PASS" if ok else "FAIL", v, mid, low, knee, planted * 50 / n])
	quit(failed)
