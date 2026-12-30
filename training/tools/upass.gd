extends SceneTree
## upass.gd -- seed fps n : passes from the thumb at any moment and stick, to a team mate standing or moving; does it reach him, and does the ball come back?
func _init() -> void: _go()
func _go() -> void:
	var a := OS.get_cmdline_user_args(); seed(int(a[0])); var fps := float(a[1]); var m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame; m.set_process(false); var asked := 0; var got := 0; var trapped := 0; var was := false; var come := 0; var since := 0.0; var far := 0.0; var back := 0; var lostt := 0.0; var bad := []; var close := 9.0; var t := 0.0; var next := 1.0; var way := Vector2.ZERO; var wait := false; var ta := 0.0
	while asked < int(a[2]) and t < 400.0:
		m._idle = 0.0; t += 1.0 / fps; m.man.want = way if not m.man.touch.coming or int(t) % 3 else Vector2.ZERO
		if t > next: next = t + randf_range(0.4, 2.0); way = Vector2.ZERO if randf() < 0.35 else Vector2.from_angle(randf() * TAU) * randf_range(0.3, 1.0); m.man.sprint = randf() < 0.12; if m.man.position.length() > 38 : way = Vector2(-m.man.position.x, -m.man.position.z).normalized()
		if not wait and m.man.ball == m.ball and m.man.touch.mine() and randf() < 0.8 / fps and m.man.touch.asked == "": var d: Vector3 = m.mate.position - m.man.position; way = Vector2.ZERO if randf() < 0.5 else Vector2(d.x, d.z).normalized() * 0.8; m.man.want = way; next = t + 1.5; m._kick("side", randf()); asked += 1; wait = true; ta = t; trapped += 0
		if wait and m.mate.ball == m.ball and m.mate.touch.mine() : wait = false; got += 1
		if wait and t - ta > 9.0: wait = false; bad.append([snappedf(ta, 0.1), snappedf(m.mate.position.distance_to(m.ball.position), 0.1), m.mate.state, m.man.ball == m.ball])
		close = minf(close, m.man.position.distance_to(m.mate.position)); lostt = maxf(lostt, m._free); if m.man.touch.coming and not was: come += 1
		if was and not m.man.touch.coming: since = t
		was = m.man.touch.coming; far = maxf(far, m.man.position.distance_to(m.ball.position)) if m.man.ball == m.ball and m.man.touch.mine() and t > since + 3.0 and since > 0.0 else far; m.tick(1.0 / fps); await process_frame
	print("UPASS come back %d, furthest from his feet 3 s after %.1f m, seed %s fps %s: asked %d, reached him %d, not in 9 s: %s | men never nearer than %.2f m | ball nobody's for at most %.1f s | %.0f s" % [come, far, a[0], a[1], asked, got, str(bad), close, lostt, t]); quit()
