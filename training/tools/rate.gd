# -- pictures a second : is the game the same game on a slow phone? How far a free ball rolls in a second, in training and in five a side, and how far a man runs.
extends SceneTree
func _init() -> void: _go()
func _go() -> void:
	var fps := float(OS.get_cmdline_user_args()[0]); seed(1); var m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame; m.set_process(false); RenderingServer.render_loop_enabled = false; var out := []
	for where in [0, 4]:
		m._start(where); await process_frame; m._idle = 0.0; m.driven = true; var b: Ball = m.ball; if m.fives.on: m.fives.opening = false
		if m.fives.on: m.fives._drop(); for r in m.fives.men: r.position.z = 14.0 if r.position.z >= 0.0 else -14.0
		else: m.man.position = Vector3(-20, 0, 10); m.man.ball = null; if m.mate: m.mate.position = Vector3(-20, 0, 14); m.mate.ball = null
		b.put(Vector3(-15, 0, 0)); b.visible = true; b.kick(PI / 2.0, 12.0, 0.0, 0.0); for i in int(fps): m._idle = 0.0; m.tick(1.0 / fps); await process_frame
		out.append(snappedf(b.spot.x + 15.0, 0.01))
	print("RATE %d a second: ball in training %.2f m, in five a side %.2f m in one second" % [fps, out[0], out[1]]); quit()
