extends SceneTree
## warms.gd : one round of the warm-up: how long each part takes, joint jolts and slipping of a standing foot per exercise
func _init() -> void: _go()
func _go() -> void:
	seed(4); var m = load("res://main.tscn").instantiate(); m.set("drill", "warm"); root.add_child(m); await process_frame; m.set_process(false); await process_frame; var r = m.man; var sk: Skeleton3D = r.skel; var was := ""; var J := {}; var slip := {}
	var B := []; for n in ["Pelvis", "Spine2", "Head", "L Thigh", "R Thigh", "L Calf", "R Calf", "L Foot", "R Foot", "L UpperArm", "R UpperArm", "L Forearm", "R Forearm"]: B.append(sk.find_bone("Bip01 " + n))
	var pr = load("res://tools/probe.gd").new(); pr.ids = B; sk.add_child(pr); var q0 := []; var w0 := []; var toe0 := [Vector3.ZERO, Vector3.ZERO]
	for i in 60 * int(OS.get_cmdline_user_args()[0]):
		m.tick(1 / 60.0); await process_frame; var t := i / 60.0
		if r._act != was: print("%.1f %s (%s) at %s pace %.1f" % [t, r._act, m.warm.title(), r.position.snappedf(0.1), r.pace]); was = r._act
		var q: Array = pr.got.duplicate(); var w := []
		if q0:
			for k in B.size(): var d: Quaternion = q[k] * q0[k].inverse(); d = -d if d.w < 0 else d; w.append(Vector3(d.x, d.y, d.z) * 114.6)
			if w0: for k in B.size(): var a: float = (w[k] - w0[k]).length(); var l: Array = J.get_or_add(r._act, []); l.append([a, "%.2f t%.2f %s" % [t, r._t, sk.get_bone_name(B[k])]])
		q0 = q; w0 = w
		for k in 2:
			var p: Vector3 = r.plant.toes[k]; if r.plant.down[k] and i: slip.get_or_add(r._act, []).append(Vector2(p.x - toe0[k].x, p.z - toe0[k].z).length() * 60)
			toe0[k] = p
	for a in J: J[a].sort_custom(func(x, y): return x[0] > y[0]); var s: Array = slip.get(a, [0.0]); s.sort(); print("J %-14s worst %.1f (%s) 99%% %.1f | held foot slides median %.3f 95%% %.2f m/s" % [a, J[a][0][0], J[a][0][1], J[a][J[a].size() / 100][0], s[s.size() / 2], s[int(s.size() * 0.95)]])
	quit()
