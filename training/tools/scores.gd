# -- seconds seed : a match against itself: shots at goal, saves, goals for each keeper, and whether he was set when the ball was struck
extends SceneTree
func _init() -> void: _go()
func _go() -> void:
	var a := OS.get_cmdline_user_args(); seed(int(a[1])); var m = load("res://match.tscn").instantiate(); root.add_child(m); m.user = -1; m.idle = 99.0; RenderingServer.render_loop_enabled = false; await process_frame
	var was := [0, 0]; var set_ := 0; var n := 0
	for i in int(float(a[0]) * 60):
		await process_frame
		for q in 2:
			var k: Keeper = m.sides[q].keeper; if k.shots > was[q]: n += 1; set_ += int(m.sides[q].gk.state in ["gk_ready", "gk_side"])
			was[q] = k.shots
	var o := [0, 0, 0]
	for s in m.sides: o[0] += s.keeper.saves; o[1] += s.keeper.caught; o[2] += s.score
	print("M seed %s shots %d set %d saves %d caught %d goals %d" % [a[1], n, set_, o[0], o[1], o[2]]); quit()
