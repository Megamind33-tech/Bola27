# -- place weather : does a slow phone let go of what rain and lamps add, and get it back never in the same match? Counts the drawings before and after (headless)
extends SceneTree
func _init() -> void: go()
func go() -> void:
	var a := OS.get_cmdline_user_args(); seed(3); var m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame; m.set_process(false); m.league.file = ""; m.where = a[0]; m.play_friendly(1.25); m.place.mood = a[1]; m.place.go(a[0]); m.fives.by_itself = true
	var count := func() -> Array:
		var mir := 0; var four := 0
		for r in m.fives.men: mir += int(r.mirror != null and not r.mirror.is_queued_for_deletion()); four += int(r._parts[3].material_override == Pitch.masts)
		return [mir, four, Pitch._casts.filter(func(c): return is_instance_valid(c) and c.get_node_or_null("Lamps") and c.get_node("Lamps").visible).size()]
	for i in 30: m._process(1.0 / 60); await process_frame
	var one: Array = count.call(); root.scaling_3d_scale = 0.5; var q := Quality.new(DirectionalLight3D.new()); root.add_child(q); q.set_process(false); root.scaling_3d_scale = 0.5
	q._t = 0.0; q._n = 0; for i in 12: q._process(0.1)
	for i in 5: m._process(1.0 / 60); await process_frame
	print("PLAIN %s %s: mirrors, men with four shadows, ball and goals with four: %s -> %s, picture %.2f" % [a[0], a[1], one, count.call(), root.scaling_3d_scale]); quit()
