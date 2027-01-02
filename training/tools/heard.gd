# heard.gd -- seed secs where : a match is watched; what is heard of the ball and the men, how often in a minute and how hard.
extends SceneTree
func _init() -> void: go()
func go() -> void:
	var a := OS.get_cmdline_user_args(); seed(int(a[0])); var m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame; m.set_process(false); m.league.file = ""; m.show_.wants = 0; m.short = true; m.where = a[2]; m.rules = "street"; RenderingServer.render_loop_enabled = false; m.play_friendly(1.0)
	while m.show_.on: m.show_._stop()
	var f = m.fives; f.watched = true; f.phase = "play"; f.kickoff(0); f.opening = false; var n := {}; var all := int(float(a[1]) * 60); var goals := 0; var was := ""
	for i in all:
		m.tick(1.0 / 60); await process_frame
		if f.phase == "goal" and was != "goal": goals += 1
		was = f.phase
		for q in m.sounds.told: n[q[0]] = n.get(q[0], []) + [q[1]]
		m.sounds.told.clear()
	var o := []
	for k in Sounds.OF: var l: Array = n.get(k, []); l.sort(); o.append("%s %.1f (%s)" % [k, l.size() * 3600.0 / all, "%.1f m/s, at most %.1f" % [l[l.size() / 2], l[-1]] if l else "-"])
	print("HEARD in a minute, %s: %s | goals %d" % [a[2], ", ".join(o), goals]); quit()
