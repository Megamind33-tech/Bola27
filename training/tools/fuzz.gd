# -- seed seconds : random real touches on every key, smooth and very slow pictures by turns: does it stop, does anything stop being a number? One picture is worked out for every step, as on the phone.
# real touches at random, at a phone's pace: args seed seconds
extends SceneTree
func _init() -> void: _go()
func _go() -> void:
	var a := OS.get_cmdline_user_args(); seed(int(a[0])); var m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame; m.set_process(false); m.short = true; m._start(4); RenderingServer.render_loop_enabled = false
	var dice := RandomNumberGenerator.new(); dice.seed = int(a[0]) * 7; var down := {}; var size: Vector2 = m.get_viewport().get_visible_rect().size; Runner.thrift = int(a[0]) % 2 == 0; var stick: Vector2 = m.hud.stick.position; var n := 0
	var e0 := InputEventScreenTouch.new(); e0.index = 0; e0.pressed = true; e0.position = stick; m._input(e0)
	for t in int(a[1]) * 30:
		if a.size() > 2: m.fives.one = true; m.fives.goalie = true # a third word: the thumb is the goalkeeper
		if t % 12 == 0: var d := InputEventScreenDrag.new(); d.index = 0; d.position = stick + Vector2.from_angle(dice.randf() * TAU) * 90.0; m._input(d)
		for i in down.keys():
			down[i][0] -= 1
			if down[i][0] <= 0: var u := InputEventScreenTouch.new(); u.index = i; u.pressed = false; u.position = down[i][1]; m._input(u); down.erase(i)
		if dice.randf() < 0.08 and down.size() < 3:
			var k: String = ["PASS", "SHOOT", "LOB", "SPRINT", "TRICK", "CAMERA", "PASS", "SHOOT", "THROUGH", "THROUGH"][dice.randi() % 10] if dice.randf() < 0.985 else ["DRILL", "SKILL", "BALL"][dice.randi() % 3]
			if m.menu.visible: var p := InputEventScreenTouch.new(); p.index = 9; p.pressed = true; var all: Array = m.menu.hits.keys(); all.erase("QUIT" if dice.randf() < 0.8 else ""); p.position = m.menu.at("PLAY" if m.menu.hits.has("PLAY") and dice.randf() < 0.4 else "KICK OFF" if m.menu.hits.has("KICK OFF") and dice.randf() < 0.4 else all[dice.randi() % all.size()]); m._input(p); p = p.duplicate(); p.pressed = false; m._input(p); continue
			if k in ["DRILL", "SKILL", "BALL", "CAMERA"]: var p := InputEventScreenTouch.new(); p.index = 9; p.pressed = true; p.position = m.hud.pause.get_global_rect().get_center(); m._input(p); p = p.duplicate(); p.pressed = false; m._input(p); continue
			var i := 1; while down.has(i): i += 1
			var q := InputEventScreenTouch.new(); q.index = i; q.pressed = true; q.position = (m.hud.keys[k] as Control).get_global_rect().get_center(); m._input(q); down[i] = [dice.randi_range(1, 25), q.position]; n += 1
		m._process(dice.randf_range(0.015, 0.05) if (t / 600) % 2 == 0 else dice.randf_range(0.07, 0.125))
		if not m.ball.spot.is_finite() or m.fives.men.any(func(r): return not r.position.is_finite() or not r.plant.toes[0].is_finite()): print("SPOILT at ", t); quit(3); return
		await process_frame
		if t % 1800 == 0: print("FUZZ %s %d s keys %d score %s drill %d MB %.1f" % [a[0], t / 30, n, m.fives.board.text, m._which(), OS.get_static_memory_usage() / 1e6])
	print("FUZZ END"); quit()
