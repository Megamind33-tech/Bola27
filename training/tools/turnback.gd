# turnback.gd -- seed n : he runs forward, a mate passes to him, and then his owner pulls the stick back. How long until he runs that way, does he hit the boards, and how long does he stand there?
extends SceneTree
func _init() -> void: go()
func go() -> void:
	var a := OS.get_cmdline_user_args(); seed(int(a[0])); var m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame; m.set_process(false); m.league.file = ""; m.show_.wants = 0; m.short = true; m.where = "roof"; m.rules = "street"; RenderingServer.render_loop_enabled = false; m.play_friendly(1.0); while m.show_.on: m.show_._stop()
	var f = m.fives; var n := int(a[1]); var late := 0; var hit := 0; var stuck := 0.0; var got := 0; var sum := 0.0; var out := []; var far := 0; var most := 0.0
	for i in n:
		f.phase = "play"; f.kickoff(0); f.opening = false; f.clock = 5.0; f.laws = null; var s = f.sides[0]; var kind: String = ["side", "through", "lob"][i % 3]; var dir: float = s.dir
		var from = s.men[1]; var to = s.men[2]; to.position = Vector3(randf_range(2, 12) * dir, 0, randf_range(-8, 8)); from.position = to.position + Vector3(-randf_range(6, 13) * dir, 0, randf_range(-5, 5)); from.position.z = clampf(from.position.z, -11, 11); s.men[3].position = Vector3(-18 * dir, 0, -10); for q in f.sides[1].men: q.position = Vector3(-19 * dir, 0, 3 + 2 * f.sides[1].men.find(q))
		from.facing = atan2(to.position.x - from.position.x, to.position.z - from.position.z); to.facing = PI / 2 * dir; to.pace = 4.5; to.mind.keep("move", 0.0, 0.1); to.want = Vector2(dir, 0); to.sprint = true
		m.man = from; f._own(from, false); f.ball.put(from.position + Vector3(sin(from.facing), 0, cos(from.facing)) * 0.4); m._stick = 1; m._thumb = Vector2(dir, 0).rotated(-m._view_turn())
		for k in 8: to.want = Vector2(dir, 0); to.sprint = true; m._idle = 0.0; m.tick(1.0 / 60); await process_frame
		if kind == "through": from.touch.ask("side", 0.6, to, true, Vector3(minf(absf(to.position.x + 9.0 * dir), 23.0) * dir, 0, to.position.z))
		else: from.touch.ask(kind, 0.55, to, true)
		var led := -1; var turned := -1; var still := 0.0; var wall := false; var has_ := false; var path := []; var on := 0.0; var x0 := 0.0; var mine_ := 0
		for k in 300:
			m._idle = 0.0; if led < 0 and m.man == to and f.holder == to and to.touch.coming: led = k
			var back: bool = led >= 0 and k > led + 15; m._thumb = Vector2(-dir if back else dir, 0).rotated(-m._view_turn()); m.tick(1.0 / 60); await process_frame
			if f.holder == to and f.has(to): has_ = true
			var v: Vector3 = to.mind.velocity(); if Fives.L - absf(to.position.x) < 1.2 and to.position.x * dir > 0.0: wall = true; still += float(v.length() < 1.0) / 60
			if back and turned < 0 and v.x * dir < -1.0: turned = k - led - 15
			if back and mine_ == 0: x0 = to.position.x * dir
			if back: mine_ += 1; if m.man == to and turned < 0: on = maxf(on, to.position.x * dir - x0)
			if k % 20 == 0: path.append([snappedf(to.position.x * dir, 0.1), snappedf(f.ball.spot.x * dir, 0.1), to.state])
			if f.phase != "play" or turned >= 0 and k > led + 120: break
		var t := turned / 60.0 if turned >= 0 else 4.0; if led < 0: continue
		sum += t; far += int(on > 3.0); most = maxf(most, on); late += int(t > 1.3); hit += int(wall); stuck = maxf(stuck, still); got += int(has_); out.append([i, kind, "turned %.2f s" % t, "on %.1f m" % on, "WALL" if wall else "", "stood %.1f" % still, "has it" if has_ else "", path.slice(0, 9) if t > 1.3 else ""])
	var off := []
	for i in 6: # and off the boards: he has run up against them, and is pulled back
		f.phase = "play"; f.kickoff(0); f.opening = false; f.clock = 5.0; f.laws = null; var r = f.sides[0].men[2]; f.one = true; f._drop(); f.ball.put(Vector3(-15 * f.sides[0].dir, 0, 0)); var ends: bool = i % 2 == 0; var w := Vector2(1, 0) if ends else Vector2(0, 1); m.man = r; r.position = Vector3(20, 0, -6 + 2 * i) if ends else Vector3(-4 + 2 * i, 0, 8.5); r.facing = atan2(w.x, w.y); m._stick = 1; m._thumb = w.rotated(-m._view_turn())
		for k in 80: m._idle = 0.0; r.sprint = true; m.man = r; m.tick(1.0 / 60); await process_frame
		var k := 0; while k < 240 and Fives.flat(r.mind.velocity()).dot(w) > -1.0: m._thumb = (-w).rotated(-m._view_turn()); m._idle = 0.0; m.man = r; m.tick(1.0 / 60); await process_frame; k += 1
		off.append(snappedf(k / 60.0, 0.01))
	f.one = false; print("OFF THE BOARDS, seconds until he runs back: ", off)
	m._stick = -1; print("TURNBACK %d passes: runs back after %.2f s on average, later than 1.3 s %d, at the boards %d (stood there %.1f s at most), had the ball %d; ran on more than 3 m %d, furthest %.1f m" % [out.size(), sum / maxf(out.size(), 1), late, hit, stuck, got, far, most]); for q in out: print("   ", q)
	quit(int(most > 7.0 or off.max() > 1.2))
