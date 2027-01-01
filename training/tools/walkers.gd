# The people who walk past: does anybody ever come near anybody? All of them over a whole round, and against those who stand about.
extends SceneTree
func _init() -> void:
	Folk._read()
	for k in Place.ROADS: for q in Place.ROADS[k]:
		var folk := Folk.new([], Vector2(25, 13), Place.LIST[k], Vector3.UP, [[q[0], q[1], range(q[2]).map(func(i): return (i * 7 + int(q[0].z) + 48) % 24), q[3], q[4]]]); var who: Array = folk.walks_[0]; var least := 99.0; var t := 0.0; var wide := [99.0, -99.0]
		while t < 400.0:
			var at := []; for w in who: at.append(Folk.where(w, t))
			for i in at.size():
				wide[0] = minf(wide[0], at[i].z); wide[1] = maxf(wide[1], at[i].z)
				for j in i: least = minf(least, at[i].distance_to(at[j]))
			t += 0.1
		print("WALKERS %s z %.1f: %d of them, never closer than %.2f m, on the strip z %.2f to %.2f, pace %.2f m/s %s" % [k, q[0].z, who.size(), least, wide[0], wide[1], who[0][5][2], "WRONG" if least < 0.66 else "ok"]); folk.free()
	quit()
