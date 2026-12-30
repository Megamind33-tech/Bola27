# -- drill seed seconds : how deep the ball goes into the man who is seen
extends SceneTree
var m; var parts := {}; var worst := {}
func _init() -> void: _go()
func _go() -> void:
	var a := OS.get_cmdline_user_args(); seed(int(a[1])); m = load("res://main.tscn").instantiate(); m.drill = "pass"; root.add_child(m); await process_frame
	if a[0] == "keep": m._keep(true)
	if a[0] == "high": m._balls(true)
	if a[0] == "duel": m._duel(true)
	m._idle = 99.0
	for r in [m.man, m.mate]: r.wear.did.connect(see.bind(r))
	for n in ["Shirt", "Shorts", "BodySkin", "HeadSkin", "Boots", "Socks"]:
		var mi: MeshInstance3D = m.man.form.find_child(n, true, false); var ar := mi.mesh.surface_get_arrays(0); var b := []; for i in mi.skin.get_bind_count(): b.append([m.man.wear.man.find_bone(mi.skin.get_bind_name(i)) if mi.skin.get_bind_name(i) != &"" else mi.skin.get_bind_bone(i), mi.skin.get_bind_pose(i)])
		parts[n] = [ar[Mesh.ARRAY_VERTEX], ar[Mesh.ARRAY_BONES], ar[Mesh.ARRAY_WEIGHTS], b]
	for mi: MeshInstance3D in m.man.body.find_children("*", "MeshInstance3D", true, false):
		if mi.get_parent() != m.man.skel and not m.man.skel.is_ancestor_of(mi) or m.man.form.is_ancestor_of(mi): continue
		for su in mi.mesh.get_surface_count():
			var ar := mi.mesh.surface_get_arrays(su); var b := []; for i in mi.skin.get_bind_count(): b.append([m.man.skel.find_bone(mi.skin.get_bind_name(i)) if mi.skin.get_bind_name(i) != &"" else mi.skin.get_bind_bone(i), mi.skin.get_bind_pose(i)])
			parts["OLD%d" % su] = [ar[Mesh.ARRAY_VERTEX], ar[Mesh.ARRAY_BONES], ar[Mesh.ARRAY_WEIGHTS], b]
	for t in int(a[2]) * 60: await process_frame
	for k in worst: print("DEPTH %5.1f cm %-28s %s" % [worst[k][0] * 100, k, worst[k][1]])
	print("DEPTH mean new %.2f old %.2f cm" % [100 * sum[1] / sum[0], 100 * sum[2] / sum[0]]); quit()
var n_ := 0
func see(r) -> void:
	n_ += 1; if n_ % 6 > 1: return
	for b in m.balls:
		if not b.visible or b.global_position.distance_to(r.global_position + Vector3(0, 0.9, 0)) > 1.35: continue
		var ds := {}; var mn: Skeleton3D; var at: Vector3
		for n: String in parts:
			mn = r.skel if n.begins_with("OLD") else r.wear.man; at = mn.global_transform.affine_inverse() * b.global_position; var sc: float = mn.global_basis.get_scale().x
			var p: Array = parts[n]; var x := []; for q in p[3]: x.append(mn.get_bone_global_pose(q[0]) * q[1])
			var c: int = p[0].size(); var near := 9.0; var per: int = p[1].size() / c
			for i in c:
				var v: Vector3 = x[p[1][i * per]] * p[0][i]; if v.distance_squared_to(at) > 0.06 / sc / sc: continue
				v = Vector3.ZERO; for k in per: if p[2][i * per + k] > 0.0: v += x[p[1][i * per + k]] * p[0][i] * p[2][i * per + k]
				near = minf(near, v.distance_to(at))
			var d := 0.11 - near * sc; var g := "old" if n.begins_with("OLD") else "new"; if d > ds.get(g, 0.0): ds[g] = d; ds[g + "n"] = n
		var key: String = r.mind.act.trim_suffix("_m") + (" held" if b.held else "")
		if ds.get("new", 0.0) > 0.02 and (not worst.has(key) or ds.new > worst[key][0]): worst[key] = [ds.new, "%-9s old man then %4.1f, t %.2f" % [ds.newn, 100 * ds.get("old", 0.0), r.mind.t]]
		sum[0] += 1; sum[1] += ds.get("new", 0.0); sum[2] += ds.get("old", 0.0)
var sum := [0, 0.0, 0.0]
