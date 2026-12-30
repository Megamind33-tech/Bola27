extends SceneTree
## each camera: push the stick up, down, left, right; does he move that way on the screen?
func _init() -> void: _go()
func _go() -> void:
	var m = load("res://main.tscn").instantiate(); root.add_child(m); m.set_process(false); await process_frame
	for v in 6:
		var out := "%s:" % m.VIEWS[v]
		for d: Vector2 in [Vector2(0, -1), Vector2(0, 1), Vector2(-1, 0), Vector2(1, 0)]:
			m.view = v; m.man.position = Vector3(25, 0, 0); m.give(false); m._idle = 0.0; m._stick = 1; m._thumb = d; m.tick(1 / 60.0); m.tick(1 / 60.0)
			var c: Camera3D = m.cam; var w := Vector3(m.man.want.x, 0, m.man.want.y); var r := c.global_basis.x; var f := -c.global_basis.z; f.y = 0; f = f.normalized(); out += " (%.1f %.1f)->(%.1f %.1f)" % [d.x, d.y, w.dot(r), -w.dot(f)]
		print("STICK ", out)
	quit()
