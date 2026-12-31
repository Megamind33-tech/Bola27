# -- drill seconds seed : how well the master wears the movement
extends SceneTree
var worst := {}
func note(k: String, v: float, what: String) -> void:
	if not worst.has(k): worst[k] = [v, what, 0, 0]
	if v > worst[k][0]: worst[k][0] = v; worst[k][1] = what
	worst[k][2] += 1; worst[k][3] += v
func _init() -> void: _go()
func _go() -> void:
	var a := OS.get_cmdline_user_args(); seed(int(a[2])); var m = load("res://main.tscn").instantiate(); m.drill = "pass" if a[0] == "keep" else a[0]; root.add_child(m); await process_frame
	if a[0] == "keep": m._keep(true)
	m._idle = 99.0; var men := [m.man]; if m.mate: men.append(m.mate)
	for r in men: r.wear.did.connect(measure.bind(r, m))
	for t in int(float(a[1]) * 60): await process_frame
	for k in worst: print("%-6s %-18s worst %6.1f at %-40s mean %.2f" % [a[0], k, worst[k][0], worst[k][1], worst[k][3] / worst[k][2]])
	for r in men: r.wear.did.disconnect(measure)
	var u := Time.get_ticks_usec(); for i in 500: m.man.wear._process_modification_with_delta(0.0)
	print("%s cost per man %.0f us" % [a[0], (Time.get_ticks_usec() - u) / 500.0]); quit()
var was := {}
func measure(r, m) -> void:
	var w = r.wear; var sk: Skeleton3D = r.skel; var mn: Skeleton3D = w.man; var act: String = r.mind.act + "@%.2f" % r.mind.t + (" M" if r == m.mate else "")
	var g := func(n: String) -> Vector3: return mn.global_transform * mn.get_bone_global_pose(w._id[n]).origin
	var o := func(n: String) -> Vector3: return sk.global_transform * sk.get_bone_global_pose(sk.find_bone("Bip01 " + n)).origin
	for s in [["Left", "L"], ["Right", "R"]]:
		note("toe gap cm", 100 * (g.call(s[0] + "Toes") - o.call(s[1] + " Toe0")).length(), act); var palm: Vector3 = o.call(s[1] + " Finger2"); palm.y = maxf(palm.y, 0.024) # on the grass, not in it: Wear lifts it that far on purpose
		note("palm gap cm", 100 * (g.call(s[0] + "MiddleProximal") - palm).length(), act)
		var l: Array = w._len[s[0]]; note("leg stretch cm", 100 * maxf(0.0, (g.call(s[0] + "Foot") - g.call(s[0] + "UpperLeg")).length() - l[0] - l[1]), act)
		note("hand under cm", 100 * maxf(0.0, -g.call(s[0] + "MiddleDistal").y), act); note("knee under cm", 100 * maxf(0.0, 0.045 - g.call(s[0] + "LowerLeg").y), act); note("elbow under cm", 100 * maxf(0.0, 0.035 - g.call(s[0] + "LowerArm").y), act)
	var low := 0.0; for q in w._points: low = minf(low, (mn.global_transform * (mn.get_bone_global_pose(q[0]) * q[1])).y)
	note("trunk under cm", -100 * low, act); note("head from head cm", 100 * (g.call("Head") - o.call("Head")).length(), act); note("chest gap cm", 100 * (g.call("UpperChest") - o.call("Spine2")).length(), act)
	var key: int = r.get_instance_id()
	if was.has(key):
		var jump := {}; var mx := 0.0; var who := ""; var ox := 0.0
		for i in w._b.size():
			var q: Quaternion = mn.get_bone_global_pose(i).basis.get_rotation_quaternion(); var d: float = rad_to_deg(q.angle_to(was[key][0][i])); var od := 0.0; jump[i] = d
			if w._b[i][0] >= 0: od = rad_to_deg(sk.get_bone_global_pose(w._b[i][0]).basis.orthonormalized().get_rotation_quaternion().angle_to(was[key][1][i]))
			else: od = float(jump.get(w._b[i][2], 0.0))
			if d - od > mx: mx = d - od; who = mn.get_bone_name(i)
		note("extra jump deg", mx, act + " " + who)
		if mx > 15.0: print("JUMP %.0f %s %s" % [mx, who, act])
	var x := []; var y := []
	for i in w._b.size(): x.append(mn.get_bone_global_pose(i).basis.get_rotation_quaternion()); y.append(sk.get_bone_global_pose(w._b[i][0]).basis.orthonormalized().get_rotation_quaternion() if w._b[i][0] >= 0 else Quaternion.IDENTITY)
	was[key] = [x, y]
