# how thin clothes and skin get round each limb. -- acts part parts | play drill seconds seed
extends SceneTree
var m; var rings := []; var worst := {}
const LIMB := {"Shorts": [["LeftUpperLeg", "LeftLowerLeg"], ["RightUpperLeg", "RightLowerLeg"]], "Shirt": [["LeftUpperArm", "LeftLowerArm"], ["RightUpperArm", "RightLowerArm"], ["Hips", "Neck"]], "Socks": [["LeftLowerLeg", "LeftFoot"], ["RightLowerLeg", "RightFoot"]], "BodySkin": [["LeftUpperLeg", "LeftLowerLeg"], ["RightUpperLeg", "RightLowerLeg"], ["LeftUpperArm", "LeftLowerArm"], ["RightUpperArm", "RightLowerArm"], ["LeftLowerArm", "LeftHand"], ["RightLowerArm", "RightHand"], ["LeftLowerLeg", "LeftFoot"], ["RightLowerLeg", "RightFoot"]]}
func prepare(r) -> void:
	var mn: Skeleton3D = r.wear.man
	for n in LIMB:
		var mi: MeshInstance3D = r.form.find_child(n, true, false); var ar := mi.mesh.surface_get_arrays(0); var v: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]; var per: int = ar[Mesh.ARRAY_BONES].size() / v.size(); var id := []
		for b in mi.skin.get_bind_count(): id.append([mn.find_bone(mi.skin.get_bind_name(b)) if mi.skin.get_bind_name(b) != &"" else mi.skin.get_bind_bone(b), mi.skin.get_bind_pose(b)])
		for l in LIMB[n]:
			var a: Vector3 = mn.get_bone_global_rest(r.wear._id[l[0]]).origin; var z: Vector3 = mn.get_bone_global_rest(r.wear._id[l[1]]).origin
			for s in 6: # slices along the limb
				var pick := []; var lo := 0.10 + 0.13 * s
				for i in v.size():
					var u := (v[i] - a).dot(z - a) / (z - a).length_squared(); var off := v[i].distance_to(a + (z - a) * u)
					if absf(u - lo) < 0.09 and off < (0.17 if l[0] == "Hips" else 0.13): pick.append(i)
				if pick.size() < 8: continue
				var e := [n, l[0], lo, []]
				for i in pick:
					var w := []; for k in per: if ar[Mesh.ARRAY_WEIGHTS][i * per + k] > 0.0: w.append([id[ar[Mesh.ARRAY_BONES][i * per + k]][0], id[ar[Mesh.ARRAY_BONES][i * per + k]][1] * v[i], ar[Mesh.ARRAY_WEIGHTS][i * per + k]])
					e[3].append(w)
				e.append(width(e[3], func(b): return mn.get_bone_global_rest(b))); rings.append(e)
func width(pts: Array, at: Callable) -> float: # the ring's mean distance from its own middle line
	var p := []; var c := Vector3.ZERO; var memo := {}
	for w in pts:
		var q := Vector3.ZERO
		for x in w:
			if not memo.has(x[0]): memo[x[0]] = at.call(x[0])
			q += memo[x[0]] * x[1] * x[2]
		p.append(q); c += q
	c /= p.size(); var d := 0.0; for q in p: d += q.distance_to(c)
	return d / p.size()
func look(r) -> void:
	var mn: Skeleton3D = r.wear.man
	for e in rings:
		var k: float = width(e[3], func(b): return mn.get_bone_global_pose(b)) / e[4]; var key: String = e[0] + " " + e[1].replace("Left", "").replace("Right", "")
		if not worst.has(key) or k < worst[key][0]: worst[key] = [k, "%s t %.2f at %.2f %s" % [r.mind.act if tag == "" else tag, clock, e[2], e[1]]]
var tag := ""; var clock := 0.0; var n_ := 0
func _init() -> void: _go()
func _go() -> void:
	var a := OS.get_cmdline_user_args(); m = load("res://main.tscn").instantiate(); m.drill = "pass" if a[1] == "keep" or a[0] == "acts" else a[1]; seed(int(a[3]) if a.size() > 3 else 1); root.add_child(m); await process_frame; prepare(m.man)
	if a[0] == "play":
		if a[1] == "keep": m._keep(true)
		m._idle = 99.0; var f := func(r): n_ += 1; clock = r.mind.t; if n_ % 5 == 0: look(r)
		m.man.wear.did.connect(f.bind(m.man)); if m.mate: m.mate.wear.did.connect(f.bind(m.mate))
		for t in int(a[2]) * 60: await process_frame
	else:
		m.set_process(false); m.give(false); var r = m.man; var acts: Array = r.ACTS; var p: AnimationPlayer = r.body.find_children("*", "AnimationPlayer", true, false)[0]
		r.wear.did.connect(func(): if n_ % 4 == 0: look(r))
		for ai in range(int(a[1]), acts.size(), int(a[2])):
			tag = acts[ai]; r.settle.change(0.15); r.tree.set("parameters/pick/transition_request", tag)
			for f in int(p.get_animation(tag).length * 60) + 1: clock = f / 60.0; n_ = f; r.tree.set("parameters/%s_at/seek_request" % tag, clock); r.tree.advance(1 / 60.0); r.skel.advance(1 / 60.0); await process_frame
	for k in worst: print("SQ %3.0f%% %-26s %s" % [100 * worst[k][0], k, worst[k][1]])
	quit()
