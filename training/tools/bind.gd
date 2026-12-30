# how the man for a distance hangs on the training skeleton: read off a man standing at ease. Writes assets/man/far.res
extends SceneTree
func _init() -> void: _go()
func _go() -> void:
	Pitch.new(Vector3(0, -1, 0)); var r := Runner.new(); root.add_child(r); r.see(0)
	for i in 40: await process_frame; r.step(1.0 / 60.0)
	var got := []; r.wear.did.connect(func():
		var sk: Skeleton3D = r.skel; var man: Skeleton3D = r.wear.man; got.clear()
		for i in man.get_bone_count():
			var o := i; while o >= 0 and r.wear._b[o][0] < 0: o = man.get_bone_parent(o)
			if o < 0: o = man.find_bone("Hips")
			var old: int = r.wear._b[o][0]; var m := man.global_transform * man.get_bone_global_pose(i); var b := (sk.global_transform * sk.get_bone_global_pose(old)).affine_inverse() * m * man.get_bone_global_rest(i).affine_inverse()
			got.append([old, b]))
	r.step(1.0 / 60.0); await process_frame; await process_frame
	var s := Skin.new(); for g in got: s.add_bind(g[0], g[1])
	print("binds ", s.get_bind_count(), " ", ResourceSaver.save(s, "res://assets/man/far.res")); quit()
