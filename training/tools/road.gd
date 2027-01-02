# The way of the ball, remembered, must be the way worked out afresh, to the last digit.
extends SceneTree
func _init() -> void: go()
func fresh(b: Ball, n: int) -> PackedVector3Array: b._road_key = []; return b.flight(n)
func go() -> void:
	seed(4); var b := Ball.new(); root.add_child(b); await process_frame; var bad := 0; var many := 0; var kept := 0
	for k in 60:
		b.boards = k % 2 == 0; b.box = Vector2(25, 13) if b.boards else Ball.BOX; b.put(Vector3(randf_range(-20, 20), 0, randf_range(-10, 10))); b.kick(randf() * TAU, randf_range(3, 24), randf_range(0, 0.7), randf_range(-1, 1) * float(k % 3 == 0))
		if k % 5 == 0: b.sly = 9; b.sway = 0.6; b.trail = 0.4
		for t in 150:
			if t == 70 and k % 4 == 1: b.strike(Vector3(4, 0, 3))
			var n: int = [30, 110, 150, 84][t % 4]; var at := b._road_at; var a := b.flight(n); kept += int(b._road_at > 0); var road := b._road; var i := b._road_at; var key := b._road_key; var end := b._road_end; var true_ := b._true
			var c := fresh(b, n); many += 1; bad += int(a != c); b._road = road; b._road_at = i; b._road_key = key; b._road_end = end; b._true = true_; b.tick()
	print("ROAD: %d of %d ways differ, %d taken from memory" % [bad, many, kept]); quit()
