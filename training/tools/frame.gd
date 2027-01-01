extends SceneTree
## Balls struck straight at a post and at the bar, at every speed and from every moment of a tick: none may get through the iron.
func _init() -> void: go()
func go() -> void:
	Ball.court(true); Goal.court(true, true); var g := Goal.new(); root.add_child(g); g.position = Vector3(25, 0, 0); await process_frame
	var b := Ball.new(); b.box = Vector2(1e6, 1e6); b.goal = g; var R := Ball.R + Goal.POST; var all := 0
	for what in ["post", "bar"]:
		for v in [8.0, 12.0, 16.0, 20.0, 25.0, 30.0, 35.0]:
			var n := 0; var thru := 0; var goals := 0; var err := []
			for off in range(-14, 15):
				for a in [0.0]:
					for s in 6: # where in its step it stands
						var dir := Vector3(cos(a), 0, sin(a)) if what == "post" else Vector3(1, 0, 0); var e := off * 0.01
						var aim := Vector3(25, 0.9, Goal.W + Goal.POST) + Vector3(-sin(a), 0, cos(a)) * e if what == "post" else Vector3(25, Goal.H + Goal.POST + e, 0.3)
						b.put(aim - dir * (4.0 + s * v / 360.0)); b.spot.y = aim.y; b._was = b.spot; b.vel = dir * v; b._hop = 0.0; g._in.clear(); var hit: int = g.hit
						n += 1
						for i in 200:
							if b.spot.y != aim.y and g._in.is_empty() and b.spot.x < 24.84 and b.vel.x > 0.0: b.spot.y = aim.y if what == "post" else b.spot.y
							if b.spot.x < 24.84 and b.vel.x > 0.0: b._hop = 0.0; b.spot.y = aim.y # no gravity on the way: only the meeting with the frame is tested
							b.tick()
							if b.spot.x > 25.16 or b.vel.x < -0.3: break
						var side := e / R; var cosn := sqrt(1.0 - side * side); var should_back := 1.0 - cosn * cosn * 1.6 < 0.0 # exact: speed along its way after a bounce that keeps 0.6
						if should_back and b.spot.x > 25.16: thru += 1; all += 1; if g.hit > hit: goals += 1
						if not should_back: n -= 1
			print("%s %2.0f m/s: of %3d that must come back, %3d (%2d %%) went on past the line, %d of them counted as goals" % [what, v, n, thru, 100 * thru / n, goals])
	print("FRAME: %d went through" % all); quit()
