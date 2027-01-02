# astray.gd -- seed secs : a thumb plays that pushes on for a while in the way it pushed for the man before. Who runs away from the ball until he stands at the boards, and how often does the marker jump?
extends SceneTree
func _init() -> void: go()
func go() -> void:
	var a := OS.get_cmdline_user_args(); seed(int(a[0])); var m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame; m.set_process(false); m.league.file = ""; m.show_.wants = 0; m.short = true; m.where = "roof"; m.rules = "street"; RenderingServer.render_loop_enabled = false; m.play_friendly(1.5); while m.show_.on: m.show_._stop()
	var f = m.fives; var next := 1.0; var late := {}; var out := []; var led := 0; var others := 0; var jumps := 0; var was = m.man; var now := 0.0; var slow := 0.0; var push := Vector2.RIGHT; var run := 0.0
	for t in int(float(a[1]) * 60):
		now = t / 60.0; m._idle = 0.0; m._stick = 1; var me = m.man; var b: Vector3 = f.ball.spot
		if me != was: was = me; jumps += 1; slow = 0.45 # he sees it, and only then his thumb moves
		slow -= 1.0 / 60; if slow <= 0.0: var to := Vector2(f.sides[0].dir, -b.z * 0.03) if f.mine() else Fives.flat(b - me.position).normalized(); push = to
		m._thumb = push.rotated(-m._view_turn())
		if f.mine() and f.phase == "play" and now > next: next = now + 1.3; f.kick(["side", "side", "through", "lob", "hard"][randi() % 5], 0.5, false)
		m.tick(1.0 / 60); if t % 2 == 0: await process_frame
		if f.phase != "play" or f.opening or f.ball.held: late = {}; continue
		run += 1.0 / 60
		for r in f.men:
			if r == f.of(r).men[0] or r == f.holder: late.erase(r); continue
			var v: Vector2 = Fives.flat(r.mind.velocity()); var d: Vector2 = Fives.flat(b - r.position); var edge: float = minf(Fives.B - absf(r.position.z), Fives.L - absf(r.position.x)); var off: bool = v.length() > 2.2 and v.normalized().dot(d.normalized()) < -0.35 and (absf(r.position.z + v.y) > absf(r.position.z) + 0.8 and Fives.B - absf(r.position.z) < 6.0 or absf(r.position.x + v.x) > absf(r.position.x) + 0.8 and Fives.L - absf(r.position.x) < 6.0)
			late[r] = late.get(r, 0.0) + 1.0 / 60 if off else 0.0
			if late[r] > 0.6 and edge < 3.0: late[r] = -3.0; var his: bool = r == m.man; led += int(his); others += int(not his); out.append([snappedf(now, 0.1), f.named(r), "LED" if his else "", f.team[r], "has %s" % (f.named(f.holder) if f.holder else "-"), snappedf(d.length(), 0.1), r.position.snappedf(0.1), v.snappedf(0.1)])
	print("ASTRAY in %.0f s of play: led %d, the others %d, marker %d times" % [run, led, others, jumps]); for q in out: print("   ", q)
	quit()
