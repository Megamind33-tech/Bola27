# -- file [more] : the corners of every head as the engine has stored them, for art/faces.py (order)
extends SceneTree
func _init() -> void:
	var g: Node = (load("res://assets/men/%s.glb" % ("more" if OS.get_cmdline_user_args().size() > 1 else "men")) as PackedScene).instantiate(); var d := {}
	for m: MeshInstance3D in g.find_children("Head*", "MeshInstance3D", true, false): var a := m.mesh.surface_get_arrays(0); d[String(m.name)] = [Array(a[0]).map(func(v): return [v.x, v.y, v.z]), Array(a[4]).map(func(v): return [v.x, v.y])]
	var o := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE); o.store_string(JSON.stringify(d, "", true, true)); o.close(); g.free(); quit()
