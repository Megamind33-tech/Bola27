extends SceneTree
# what spin does to the ball: how far it carries and how high it goes with backspin, none and topspin, where it goes after it has come down, and off the post.
func _init() -> void:
	Ball.court(true); var b := Ball.new(); root.add_child(b); var bad := []
	for v: float in [12.0, 18.0, 25.0]:
		for lift: float in [0.15, 0.4, 0.7]:
			var far := []; var o := []
			for spin: float in [0.25, 0.0, -0.25]:
				b.put(Vector3(-40, 0, 0)); b.kick(PI / 2, v, lift, 0.0, spin); var top := 0.0; var at := 0.0; var after := 0.0
				for i in 400:
					b._move(); top = maxf(top, b.spot.y)
					if b.spot.y <= Ball.R + 0.001: at = b.spot.x + 40.0; after = b.vel.x; break
				far.append(at); o.append("%.1f m, %.1f high, then %.1f m/s" % [at, top, after])
			print("SPIN v %.0f lift %.2f back/none/top: %s" % [v, lift, o])
			if not (far[0] > far[1] * 1.03 and far[1] > far[2] * 1.03): bad.append([v, lift])
	b.put(Vector3(-40, 0, 0)); b.kick(PI / 2, 25.0, 0.3, 0.0, -0.2); var seen := b.flight(60); var d := 0.0
	for i in 60: b._move(); d = maxf(d, b.spot.distance_to(seen[i]))
	print("SPIN foreseen and real flight differ by %.4f m, no difference made by spin: %s" % [d, bad]); quit()
