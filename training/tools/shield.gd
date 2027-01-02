# -- seed tries how [seconds] : a man has the ball and an opponent comes at him from any side, nobody else near. how: let go (the thumb does nothing) or held (it points straight past the opponent's side). Does he keep his body between, and how long does he keep the ball (at most 5 s, or as many as told)?
extends SceneTree
var m
func _init() -> void: go()
func go() -> void:
	var a := OS.get_cmdline_user_args(); var d := RandomNumberGenerator.new(); d.seed = int(a[0]); seed(d.seed); m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame; m.set_process(false); m.league.file = ""; m.daily.list = []; m._start(4); await process_frame; RenderingServer.render_loop_enabled = false
	var f: Fives = m.fives; f.level = 1.0; var most := int(float(a[3]) * 60) if a.size() > 3 else 300; var held := a[2] == "held"; var kept := 0; var time := 0.0; var near := 0; var between := 0; var side := 0.0
	for q in int(a[1]):
		f._drop(); f.kickoff(0); f.opening = false; f.waits = false; f.phase = "play"; f.clock = 0.0; f.half = 1; var h: Runner = f.sides[0].men[3]; var o: Runner = f.sides[1].men[3]; var face := d.randf_range(-PI, PI); var from := Vector2.from_angle(d.randf() * TAU)
		h.position = Vector3(d.randf_range(-5, 5), 0, d.randf_range(-3, 3)); h.facing = face; o.position = h.position + Vector3(from.x, 0, from.y) * 5.0; o.facing = atan2(-from.x, -from.y); o.pace = 2.0; m.man = h; f._leans_on = null; f._own(h, false); m.ball.put(h.position + Vector3(sin(face), 0, cos(face)) * 0.5)
		var park := func(): for i in [1, 2]: f.sides[0].men[i].position = Vector3(-22, 0, 10.0 * (i * 2 - 3)); f.sides[1].men[i].position = Vector3(22, 0, 10.0 * (i * 2 - 3))
		var go_ := from.orthogonal() * (1.0 if d.randf() < 0.5 else -1.0); var t := 0
		while t < most:
			park.call(); m._stick = 0 if held else -1; m._thumb = go_.rotated(-m._view_turn()) * 0.8 if held else Vector2.ZERO; m._idle = 0.0; m.tick(1.0 / 60.0); t += 1
			if f.phase != "play" or f.holder == o or f.holder == null and f.flat(m.ball.spot - h.position).length() > 3.0: break
			var w: Vector2 = f.flat(o.position - h.position); var b: Vector2 = f.flat(m.ball.spot - h.position)
			if w.length() < 2.0 and b.length() < 1.2 and w.length() > 0.1: near += 1; var s := -b.dot(w.normalized()); side += s; between += int(s > 0.0)
		time += t / 60.0; kept += int(t >= most)
	print("SHIELD %s: kept to the end %d of %s, %.2f s on average, body between %d %% of %d pictures with him near, ball %.2f m on the far side" % [a[2], kept, a[1], time / int(a[1]), 100 * between / maxi(near, 1), near, side / maxi(near, 1)]); quit()
