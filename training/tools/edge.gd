extends SceneTree
## edge.gd : from the middle he dribbles straight to the right, off the end of the pitch, at several distances from the goal
func _init() -> void: _go()
func _go() -> void:
	var m = load("res://main.tscn").instantiate(); m.drill = "run"; root.add_child(m); await process_frame; m.set_process(false); await process_frame; var r = m.man
	for z in [3.0, 9.0, -14.0]:
		r.position = Vector3(38, 0, z); r.facing = PI / 2; m.ball = m.balls[3]; m.give(true); m._stick = 1; m._thumb = Vector2(1, 0); m.view = 2; var first := ""
		var was := 0; var ghost := 0; var apart := 0
		for i in 900:
			m.tick(1 / 60.0); await process_frame; var b = r.ball
			if b == null: first = "no ball"; continue
			var d: Vector3 = b.spot - r.mind.pos; var g := Vector2(d.x, d.z).length(); apart += int(g > 1.3)
			if r.touch.count != was: was = r.touch.count; ghost += int(g > 1.2)
			if i == 500: m._thumb = Vector2(-1, 0)
			if Vector2(d.x, d.z).length() > 1.3 and first == "": first = "gap %.1f at x %.1f ball x %.1f v %.1f left %d %s mine %s" % [Vector2(d.x, d.z).length(), r.position.x, b.spot.x, b.vel.length(), r.touch.left, r.touch.why, r.touch.mine()]
		print("ghost touches %d, apart %.1f s " % [ghost, apart / 60.0], "EDGE z %.0f ends x %.1f | %s" % [z, r.position.x, first])
	quit()
