# -- [seed] : what a picture of a match costs the processor here, all of it (play, and the bones that are put right afterwards), at 30 pictures a second on a slow phone. Run --headless --fixed-fps 30
extends SceneTree
func _init() -> void: _go()
func _go() -> void:
	var a := OS.get_cmdline_user_args(); seed(int(a[0]) if a else 5); var m = load("res://match.tscn").instantiate(); root.add_child(m); m.user = -1; m.idle = 99.0; Runner.thrift = true; await process_frame
	for i in 200: await process_frame
	var t := Time.get_ticks_usec(); var p := 0.0; for i in 1200: await process_frame; p += m.cost
	print("a picture %.2f ms, of it play %.2f" % [(Time.get_ticks_usec() - t) / 1200000.0, p / 1200.0]); quit()
