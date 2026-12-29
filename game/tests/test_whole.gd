extends SceneTree
## Whole matches from kick-off to the last whistle: halves, change of ends, added time, substitutions, extra time and penalties.
## godot --headless --path . -s tests/test_whole.gd -- <seed> [minutes] [penalty]
func _init() -> void: _run()
func _run() -> void:
	await process_frame
	var a := OS.get_cmdline_user_args(); var F = load("res://scripts/fixture.gd"); F.all(); F.minutes = float(a[1]) if a.size() > 1 else 2.0; F.must_win = true; F.human = -1
	F.set_up(F.clubs[0], F.clubs[104]); if a.size() > 2: F.kind = "penalty"
	seed(int(a[0])); var g = load("res://main.tscn").instantiate(); root.add_child(g); g.set_physics_process(false); g.set_process(false); g.demo = true; await process_frame
	if a.size() <= 2: g.new_match(false, int(a[0]))
	var said := ""; var was := -1; var out := {}; var far := 0.0
	F.result = {}
	for f in 60 * 60 * 20:
		g._physics_process(1.0 / 60.0)
		if g.banner != said: said = g.banner; print("%s  %s  %s" % [g.log.clock_text(), said, g.banner_sub if "banner_sub" in g else ""]) if said != "" else null
		if g.log.period != was: was = g.log.period; print("-- period %d, turned %s, clock %.0f" % [was, g.flipped, g.clock])
		if not F.result.is_empty(): break
	print(JSON.stringify(F.result)); print("changes ", g.log.changes, " windows ", g.log.windows); quit()
