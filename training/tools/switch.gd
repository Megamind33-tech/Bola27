# switch.gd -- seed n : the marker goes to another man while the thumb still pushes the way it pushed for the one before, away from the ball and towards the boards. Where does the new one go in the second that follows, and does he obey as soon as the thumb moves?
extends SceneTree
func _init() -> void: go()
func go() -> void:
	var a := OS.get_cmdline_user_args(); seed(int(a[0])); var m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame; m.set_process(false); m.league.file = ""; m.show_.wants = 0; m.short = true; m.where = "roof"; m.rules = "street"; RenderingServer.render_loop_enabled = false; m.play_friendly(1.0); while m.show_.on: m.show_._stop()
	var f = m.fives; var away := 0; var obeys := 0; var n := int(a[1]); var worst := 0.0
	for i in n:
		f.phase = "play"; f.kickoff(1); f.opening = false; f.clock = 5.0; f.laws = null; m._stick = -1
		for k in 50: m._idle = 99.0; m.tick(1.0 / 60); if k % 2 == 0: await process_frame
		var foe = f.sides[1].men[1 + randi() % 3]; f._own(foe, false); f.ball.put(foe.position + Vector3(sin(foe.facing), 0, cos(foe.facing)) * 0.4); var b: Vector3 = f.ball.spot
		var him = f.sides[0].men[1 + i % 3]; var other = f.sides[0].men[1 + (i + 1) % 3]; m.man = other; var d := Fives.flat(him.position - b).normalized(); m._stick = 1; m._thumb = d.rotated(-m._view_turn()); m.tick(1.0 / 60); f._lead(him); var from: Vector3 = him.position
		for k in 50: f._picked = minf(f._picked, 0.6 + k * 0.01); m._idle = 0.0; m.tick(1.0 / 60); if k % 2 == 0: await process_frame
		var went := Fives.flat(him.position - from).dot(d); worst = maxf(worst, went); away += int(went > 1.0)
		if m.man == him: var w := Vector2(-d.y, d.x); m._thumb = w.rotated(-m._view_turn()); m.tick(1.0 / 60); m.tick(1.0 / 60); obeys += int(him.want.normalized().dot(w) > 0.9)
		else: obeys += 1
	print("SWITCH %d times: ran on away from the ball %d, furthest %.1f m; obeys a thumb that moves %d" % [n, away, worst, obeys]); quit(int(away > n / 10 or obeys < n - n / 10))
