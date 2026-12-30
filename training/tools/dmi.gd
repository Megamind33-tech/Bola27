extends SceneTree
## dm.gd -- seed fps : 25 s each of jog and sprint straight, then 40 s of random stick. touch rhythm, how far the ball gets, jolts, time from a new stick direction to the ball going that way
func _init() -> void: _go()
func _go() -> void:
	var a := OS.get_cmdline_user_args(); var fps := float(a[1]); seed(int(a[0])); var m = load("res://main.tscn").instantiate(); m.drill = "run"; root.add_child(m); await process_frame; m.set_process(false); await process_frame; var r = m.man; var sk: Skeleton3D = r.skel; var b = m.balls[0]
	var B := ["Pelvis", "Spine2", "Head", "L Thigh", "R Thigh", "L Calf", "R Calf", "L Foot", "R Foot", "L UpperArm", "R UpperArm", "L Forearm", "R Forearm"]; var pr = load("res://tools/probe.gd").new(); pr.ids = B.map(func(n): return sk.find_bone("Bip01 " + n)); sk.add_child(pr)
	for mode in (["jog", "sprint", "random"] if a.size() < 3 else ["random"]):
		seed(int(a[0])); r.position = Vector3(-30, 0, 8); r.facing = PI / 2; r.ball = b; b.put(r.position + Vector3(0.5, 0, 0.1)); r.touch.reset(); r.mind._go("idle", 0.2); var q0 := {}; var w0 := {}; var J := []; var gaps := []; var far := 0.0; var was: int = r.touch.count; var last := 0.0; var feet := [0, 0]; var inside := 0; var want := Vector2(0.75, 0); var ask := -1.0; var waits := []; var away := 0.0; var lost0: int = r.touch.lost
		for i in int((25 if mode != "random" else (40 if a.size() < 3 else 150)) * fps):
			var t := i / fps; r.sprint = mode == "sprint" or mode == "random" and fmod(t, 9.0) > 5.0
			if mode == "sprint": want = Vector2(1, 0)
			if mode == "random" and i % int(1.6 * fps) == 0: want = Vector2.from_angle(randf() * TAU) * [0.0, 0.4, 0.8, 1.0, 1.0][randi() % 5]; ask = t if want.length() > 0.5 else -1.0
			r.want = want; r.step(1 / fps); await process_frame
			if absf(r.position.x) > 50 or absf(r.position.z) > 36: var d: Vector3 = Vector3(-30, 0, 8) - r.position; d.y = 0; r.position += d; b.spot += d; b._was += d; b.position += d
			var gap := Vector2(b.position.x - r.position.x, b.position.z - r.position.z).length(); if t > 3.0: far = maxf(far, gap); away += 1.0 / fps if gap > 1.9 else 0.0
			if ask >= 0.0 and b.vel.length() > 0.8 and absf(wrapf(atan2(b.vel.x, b.vel.z) - atan2(want.x, want.y), -PI, PI)) < 0.45: waits.append(t - ask); if a.size() > 2 and t - ask > 1.6: pass
			if ask >= 0.0 and waits and b.vel.length() > 0.8 and absf(wrapf(atan2(b.vel.x, b.vel.z) - atan2(want.x, want.y), -PI, PI)) < 0.45: ask = -1.0
			for k in 2: if r.plant.ball and r.plant.toes[k].distance_to(b.position) < 0.14: inside += 1; print("IN %.2f %s foot %d d %.2f pace %.1f ball %.1f since %.2f left %d %s want %.1f" % [t, r._act, k, r.plant.toes[k].distance_to(b.position), r.pace, b.vel.length(), t - last, r.touch.left, r.touch.why, want.length()])
			if r.touch.count != was: was = r.touch.count; feet[r.touch.last] += 1; gaps.append(t - last); last = t
			for n in B.size():
				var q: Quaternion = pr.got[n]
				if q0.has(n):
					var d: Quaternion = q * q0[n].inverse(); if d.w < 0: d = -d
					var v: Vector3 = d.get_axis() * rad_to_deg(d.get_angle()) if d.get_angle() > 0.0001 else Vector3.ZERO
					if w0.has(n) and t > 1.0: J.append([snappedf((v - w0[n]).length(), 0.1), B[n], snappedf(t, 0.01), r._act])
					w0[n] = v
				q0[n] = q
		J.sort_custom(func(x, y): return x[0] > y[0]); gaps.sort(); waits.sort()
		print("DM %s touches L%d R%d every %s s | ball furthest %.2f, beyond 1.9 m %.1f s | inside %d | no plan %d | stick->ball median %s 90%% %s | jolts " % [mode, feet[0], feet[1], [snappedf(gaps[0], 0.01), snappedf(gaps[gaps.size() / 2], 0.01), snappedf(gaps[-1], 0.01)] if gaps else [], far, away, inside, r.touch.lost - lost0, snappedf(waits[waits.size() / 2], 0.01) if waits else "-", snappedf(waits[int(waits.size() * 0.9)], 0.01) if waits else "-"], J.slice(0, 3))
	quit()
