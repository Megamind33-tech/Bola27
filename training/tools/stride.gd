extends SceneTree
## How his upper body works while he runs, over 4 s at each speed, on the man who is seen: how far each hand travels to the front and back of its shoulder (cm), how far
## the shoulders turn against the hips (degrees, from one side to the other), his lean (mean, and how much it changes), how high the elbow opens.
func _init() -> void: _go()
func _go() -> void:
	for with in [false, true]:
		for v in [[0.35, false], [0.6, false], [1.0, false], [1.0, true]]:
			var r := Runner.new(); root.add_child(r); await process_frame; r.see(0); r.watch = null
			if with: r.ball = Ball.new(); root.add_child(r.ball); r.ball.put(Vector3(0, 0.11, 0.8))
			var sk := r.skel; var id := func(n: String) -> int: return sk.find_bone("Bip01 " + n)
			var log := []; var on := [false]
			r.wear.modification_processed.connect(func() -> void:
				if not on[0]: return
				var i := r.global_transform.affine_inverse() * sk.global_transform; var at := func(n: String) -> Vector3: return i * sk.get_bone_global_pose(id.call(n)).origin
				var s: Vector3 = at.call("L UpperArm") - at.call("R UpperArm"); var h: Vector3 = at.call("L Thigh") - at.call("R Thigh"); var up: Vector3 = at.call("Neck") - at.call("Pelvis"); var o := []
				for q in ["L ", "R "]: var a: Vector3 = at.call(q + "UpperArm"); var e: Vector3 = at.call(q + "Forearm"); var w: Vector3 = at.call(q + "Hand"); o.append([w.z - a.z, e.z - a.z, rad_to_deg((a - e).angle_to(w - e)), w.y - a.y])
				log.append([o, rad_to_deg(wrapf(atan2(s.z, s.x) - atan2(h.z, h.x), -PI, PI)), rad_to_deg(atan2(up.z, up.y)), r.pace]))
			for i in 420:
				r.want = Vector2(0, v[0]); r.sprint = v[1]; on[0] = i >= 180; r.step(1.0 / 60)
				await process_frame
			var span := func(f: Callable) -> Array: var a := log.map(f); return [a.min(), a.max(), a.reduce(func(x, y): return x + y) / a.size()]
			var t: String = "STRIDE %d pictures, %s %.1f m/s" % [log.size(), "ball" if with else "free", span.call(func(l): return l[3])[2]]
			for k in 2: var q: Array = span.call(func(l): return l[0][k][0] * 100); var e: Array = span.call(func(l): return l[0][k][1] * 100); var b: Array = span.call(func(l): return l[0][k][2]); t += " | %s hand %.0f..%.0f elbow %.0f..%.0f bent %.0f..%.0f" % ["LR"[k], q[0], q[1], e[0], e[1], b[0], b[1]]
			var y: Array = span.call(func(l): return l[1]); var z: Array = span.call(func(l): return l[2]); print(t, " | shoulders %.0f | lean %.0f, moves %.0f" % [y[1] - y[0], z[2], z[1] - z[0]])
			if with: r.ball.free()
			r.free()
	quit()
