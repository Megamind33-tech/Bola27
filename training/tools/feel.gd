# feel.gd -- seed who(keeper|man) secs [how far the stick is pushed] [log] : a led man with the ball is steered about with an opponent at him, as in the owner's recording of 2 January 2027.
# Does the ball live? How long does it lie still while the stick is pushed, how far does it roll from the boot between two touches, and does a boot that reaches it move it?
extends SceneTree
func _init() -> void: go()
func go() -> void:
	var a := OS.get_cmdline_user_args(); seed(int(a[0])); var m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame; m.set_process(false); m.league.file = ""; m.show_.wants = 0; m.short = true; m.where = "roof"; m.rules = "street"; RenderingServer.render_loop_enabled = false; m.play_friendly(1.0); while m.show_.on: m.show_._stop()
	var f = m.fives; var s = f.sides[0]; var keeper: bool = a[1] == "keeper"; var soft := float(a[3]) if a.size() > 3 else 1.0; var log_: bool = a.size() > 4; var dt := 1.0 / 60
	var dead := 0.0; var run := 0.0; var worst := 0.0; var pushed := 0.0; var apart := []; var close := 0; var n := 0; var touches := 0; var lost := 0; var boots := 0; var through := 0; var starts := 0; var secs := 0.0; var moved := 0.0; var swings := []; var lo := 9.0; var hi := 0.0; var last_ := 0; var since := 0.0; var last_why := ""; var paces := []
	while secs < float(a[2]):
		starts += 1; f.phase = "play"; f.kickoff(0); f.opening = false; f.clock = 5.0; f.laws = null; var r = s.men[0 if keeper else 2]; var p := Vector3(-15.5 * s.dir, 0, randf_range(-3, 3)) if keeper else Vector3(randf_range(-8, 8), 0, randf_range(-6, 6)); r.position = p; r.facing = PI / 2 * s.dir; r.mind.keep("idle", 0.0, 0.1)
		f.ball.put(p + Vector3(s.dir * 0.45, 0, 0)); m.man = r; f._own(r, false); var foe = f.sides[1].men[3]; foe.position = p + Vector3(5.0 * s.dir, 0, randf_range(-2, 2)); foe.facing = -PI / 2 * s.dir
		var turn := 0.0; var way := Vector2(s.dir, 0); var was := {}; var t0 := secs; var inside := {}; var c0: int = r.touch.count; var gone := 0.0
		while secs - t0 < 12.0 and secs < float(a[2]):
			turn -= dt; if turn <= 0.0: turn = randf_range(0.5, 2.4); way = way.rotated(randf_range(0.5, 2.6) * (1.0 if randf() < 0.5 else -1.0)) if randf() < 0.85 else way * 0.0 + Vector2.from_angle(randf() * TAU)
			var l := clampf(Fives.L - absf(r.position.x), 0, 99); if l < 2.0: way = Vector2(-signf(r.position.x), randf_range(-0.5, 0.5)).normalized()
			if Fives.B - absf(r.position.z) < 2.0: way = Vector2(randf_range(-0.5, 0.5), -signf(r.position.z)).normalized()
			m._stick = 1; m._thumb = way.rotated(-m._view_turn()) * soft; m._idle = 0.0; m.man = r; var held: bool = f.ball.held; m.tick(dt); await process_frame; secs += dt
			if f.holder != r or not f.has(r):
				gone += dt; if gone > 0.5 or f.phase != "play": lost += 1; break
				continue
			gone = 0.0; if held: break
			n += 1; pushed += dt; var b: Ball = f.ball; var v := Vector2(b.vel.x, b.vel.z).length(); var near := 9.0
			for k in 2: var q: Vector3 = r.plant.toes[k]; near = minf(near, Vector2(q.x - b.spot.x, q.z - b.spot.z).length())
			apart.append(near); close += int(near < 0.22); moved += v * dt
			var far_ := Vector2(r.position.x - b.spot.x, r.position.z - b.spot.z).length(); lo = minf(lo, far_); hi = maxf(hi, far_)
			if r.touch.count != last_: last_ = r.touch.count; swings.append(hi - lo); (print("TOUCH after %.2f s, %s, pace %.1f, swing %.2f, next %s in %d" % [secs - since, last_why, r.pace, hi - lo, r.touch.why, r.touch.left]) if log_ else null); last_why = r.touch.why; since = secs; paces.append(r.pace); lo = far_; hi = far_
			if v < 0.45: run += dt; dead += dt; worst = maxf(worst, run)
			else: run = 0.0
			for q in f.sides[1].men: # a boot of his that gets to it
				for k in 2:
					var toe: Vector3 = q.plant.toes[k]; var at := Vector3(b.spot.x - toe.x, 0, b.spot.z - toe.z).length() < 0.2 and toe.y < 0.3; var key := [q, k]
					if at and not inside.get(key, false): boots += 1; inside[key] = true; was[key] = [b.vel, 8]
					elif not at: inside[key] = false
			for key in was.keys():
				was[key][1] -= 1
				if (b.vel - was[key][0]).length() > 1.2: was.erase(key)
				elif was[key][1] <= 0: through += 1; was.erase(key)
			if log_ and n % 6 == 0: print("%5.1f stick %4d  man %-9s %4d pace %.1f cap %4.1f | ball %.1f  boot %.2f  man %.2f  %s %d pulls %d rests %d foe %.1f" % [secs, rad_to_deg(way.angle()), r.state, rad_to_deg(atan2(cos(r.facing), sin(r.facing))), r.pace, minf(r.mind.cap, 99), v, near, Vector2(r.position.x - b.spot.x, r.position.z - b.spot.z).length(), r.touch.why, r.touch.left, r.touch._pulls, r.touch._rests, Vector2(foe.position.x - b.spot.x, foe.position.z - b.spot.z).length()])
		touches += r.touch.count - c0
	print("brushes ", f.brushes); apart.sort(); swings.sort(); paces.sort(); m._stick = -1
	print("FEEL %s seed %s stick %s: %.0f s with the ball in %d goes, lost it %d | lay still %d %% of the time, longest %.1f s, rolled %.1f m/s | from the boot: middle %.2f, 90 of 100 %.2f, most %.2f m; at the boot %d %% | it goes and comes back by %.2f m (90 of 100: %.2f), his pace %.1f | touches %.1f a second | a foe's boot at it %d, without effect %d" % [a[1], a[0], soft, pushed, starts, lost, 100.0 * dead / maxf(pushed, 0.01), worst, moved / maxf(pushed, 0.01), apart[n / 2], apart[int(n * 0.9)], apart[-1], 100 * close / n, swings[swings.size() / 2], swings[int(swings.size() * 0.9)], paces[paces.size() / 2], touches / maxf(pushed, 0.01), boots, through]); quit()
