extends SceneTree
func f(o: FileAccess, a: Array) -> void: for x in a: o.store_float(x)
func t(o, q: Transform3D) -> void: f(o, [q.basis.x.x, q.basis.y.x, q.basis.z.x, q.basis.x.y, q.basis.y.y, q.basis.z.y, q.basis.x.z, q.basis.y.z, q.basis.z.z, q.origin.x, q.origin.y, q.origin.z])
class Tap extends SkeletonModifier3D:
	var o; var man; var tool; var n := 0
	func _process_modification_with_delta(_d) -> void:
		var sk := get_skeleton(); if n >= 400: return
		n += 1; tool.t(o, sk.global_transform); for i in sk.get_bone_count(): var p := sk.get_bone_pose_position(i); var q := sk.get_bone_pose_rotation(i); var s := sk.get_bone_pose_scale(i); tool.f(o, [p.x, p.y, p.z, q.x, q.y, q.z, q.w, s.x, s.y, s.z])
func _init() -> void: _go()
func _go() -> void:
	seed(5); var m = load("res://match.tscn").instantiate(); root.add_child(m); m.user = -1; m.idle = 99.0; await process_frame
	var r = m.men[8]; var sk: Skeleton3D = r.skel; var o := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE); o.store_32(sk.get_bone_count())
	for i in sk.get_bone_count(): var b := sk.get_bone_name(i).to_ascii_buffer(); b.resize(32); o.store_buffer(b); o.store_32(sk.get_bone_parent(i)); t(o, sk.get_bone_rest(i)); t(o, sk.get_bone_global_rest(i))
	var x := Tap.new(); x.o = o; x.tool = self; sk.add_child(x); sk.move_child(x, r.settle.get_index()); for i in 420: await process_frame
	o.close(); quit()
