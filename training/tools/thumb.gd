# -- seconds seed [list [dir from]] : plays the match as a thumb would (stick, pass and shoot keys) and asks what the player feels: is the mark on the man nearest the ball, does a ball go past or under a man who could have had it, and do passes and shots go where he pointed?
extends SceneTree
var m; var talk := false; var sd := ""; var eye := Camera3D.new(); var pics := 0
func _init() -> void: _go()
static func flat(v: Vector3) -> Vector2: return Vector2(v.x, v.z)
func _go() -> void:
	Touch.training = OS.has_environment("PLAIN"); var a := OS.get_cmdline_user_args(); sd = a[1]; seed(int(sd)); talk = a.size() > 2; m = load("res://match.tscn").instantiate(); root.add_child(m); m.user = 0; RenderingServer.render_loop_enabled = false; await process_frame
	var dice := RandomNumberGenerator.new(); dice.seed = int(sd) * 7 + 1
	var off := 0; var on := 0; var mine := 0.0; var near := 0.0; var late := 0; var longest := 0; var swaps := 0; var was_me = null
	var open := {}; var past := {"own": 0, "to him": 0, "loose": 0, "of the others": 0}; var under := 0; var met := 0; var had := {}
	var pass_ := []; var passes := 0; var right := 0; var other := 0; var gone := 0; var turn := []; var next := 60; var shots := []; var shot := []; var stick := Vector2.ZERO; var noise := 0.0; var v0 := Vector2.ZERO; var kicks0 := 0
	var bend := 0.0; var bend_for := 0; var bend_in := 100; var turn_ := []; var late_ball := []; var late_body := []; var robbed := 0; var delay := []; var peaks := []; var peak := 0.0; var fast_ := 0.0; var touched := -1
	for t in int(float(a[0]) * 60):
		m.idle = 0.0; var b = m.ball; var h = m.holder; var me = m.me; var s = m.sides[0]
		if t % 20 == 0: noise = dice.randfn(0.0, 0.18)
		if h and h.job.side == 0 and h == me: # he has it: towards goal, away from the nearest man
			var g: Vector2 = flat(s.goal.position - me.position); var f = m._nearest(me.position, 1); var o: Vector2 = flat(me.position - f.position); stick = (g.normalized() + (o.normalized() * 1.1 if o.length() < 4.0 else Vector2.ZERO)).normalized().rotated(noise)
			bend_in -= 1; bend_for -= 1 # now and then he wants to go quite another way
			if bend_in <= 0 and m.has(h) and me.touch.asked == "" and me.state == "move" and me.pace > 1.5: bend = dice.randf_range(1.3, 2.5) * (1.0 if dice.randf() < 0.5 else -1.0); bend = me.facing + bend; bend_for = 60; bend_in = dice.randi_range(100, 170); turn_ = [t, me, -1, -1]; next = maxi(next, 62)
			if bend_for > 0: stick = Vector2(sin(bend), cos(bend))
			next -= 1
			if next <= 0 and m.has(h) and me.touch.asked == "" and me.state != "kick":
				if g.length() < 24.0 and absf(me.position.z) < 16.0:
					var z := (1.0 if dice.randf() < 0.5 else -1.0) * 2.6; stick = Vector2(g.x, z - me.position.z).normalized(); m.hud._thumb = stick; m.stick = stick; m.kick("hard", dice.randf_range(0.3, 0.7)); shot = [t, z, g.length(), me, false]; next = 90
				else:
					var list := []
					for r in s.men: var e: Vector2 = flat(r.position - me.position); if r != me and r.job.no > 0 and e.length() > 7.0 and e.length() < 26.0: list.append([absf(g.angle_to(e)) + e.length() / 40.0 + dice.randf() * 0.7 + (0.8 if m._lane(b.spot, r.position, m.sides[1], 0.35) < 0.4 else 0.0), r])
					if not list.is_empty():
						list.sort_custom(func(x, y): return x[0] < y[0]); var to = list[0][1]; stick = flat(to.position + to.mind.velocity() * 0.5 - me.position).normalized().rotated(dice.randfn(0.0, 0.12)); m.hud._thumb = stick; m.stick = stick; m.kick("side", clampf((flat(to.position - me.position).length() - 5.0) / 28.0, 0.1, 1.0)); passes += 1; right += 1 if me.touch.to == to else 0; pass_ = [t, to, me.touch.to, me, m._lane(b.spot, to.position, m.sides[1], 0.35), g.length(), 0, (flat(to.position - me.position)).length()]; next = dice.randi_range(50, 110)
		else:
			var d: Vector2 = flat(b.spot + b.vel * 0.3 - me.position); stick = d.normalized().rotated(noise) if d.length() > 1.0 else Vector2.ZERO; m.sprint = d.length() > 6.0; next = 45
		if h == me: m.sprint = (t / 240) % 2 == 1 and bend_for <= 0
		m.hud._thumb = stick; m.stick = stick; await process_frame
		if m.phase != "play" or m._opening: open.clear(); was_me = null; late = 0; continue
		if a.size() > 4 and t >= float(a[4]) * 60 and t % 2 == 0:
			if pics == 0: root.add_child(eye); eye.fov = 9.0; m.hud.visible = false
			var at: Vector3 = Vector3(b.spot.x, 0.8, b.spot.z); eye.global_position = at + Vector3(0, 13.0, 19.0); eye.look_at(at); eye.make_current(); RenderingServer.render_loop_enabled = true; await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png("%s/%03d.png" % [a[3], pics]); pics += 1; RenderingServer.render_loop_enabled = false
			if pics >= 45: quit(); return
		h = m.holder; me = m.me
		if me != was_me and was_me != null: swaps += 1
		was_me = me
		if not turn_.is_empty():
			var bv := flat(b.vel); if h == null or h != turn_[1]: robbed += 1; turn_ = []
			else:
				if turn_[2] < 0 and bv.length() > 0.8 and absf(bv.angle_to(stick)) < 0.6: turn_[2] = t - turn_[0]; late_ball.append(turn_[2] / 60.0)
				if turn_[3] < 0 and absf(wrapf(me.facing - bend, -PI, PI)) < 0.6: turn_[3] = t - turn_[0]; late_body.append(turn_[3] / 60.0)
				if turn_[2] >= 0 and turn_[3] >= 0: turn_ = []
				elif t > turn_[0] + 58:
					if turn_[2] < 0: late_ball.append(1.0)
					if turn_[3] < 0: late_body.append(1.0)
					turn_ = []
		if h and m.has(h) and h.job.side == 0 and h.touch.asked == "" and h.state != "kick": # how far each touch sends it from him
			if h.touch.count != touched:
				if peak > 0.0: peaks.append([peak, fast_])
				peak = 0.0; touched = h.touch.count
			peak = maxf(peak, flat(b.spot - h.mind.pos).length()); fast_ = h.pace
		else: peak = 0.0
		if not (h and h.job.side == 0) and not b.held: # the others have it, or nobody
			var l := 99.0; for r in s.men: if r.job.no > 0 and r.state in m.READY: l = minf(l, flat(r.position - b.spot).length())
			var d := flat(me.position - b.spot).length(); off += 1; mine += d; near += l
			if d <= l + 1.5: on += 1; late = 0
			else: late += 1; longest = maxi(longest, late)
		if not shot.is_empty():
			if me.touch.kicks and b.vel.length() > 14.0 and b.spot.distance_to(shot[3].position) > 2.0:
				var x := signf(s.dir) * 52.5; if b.vel.x * s.dir > 1.0: var k: float = (x - b.spot.x) / b.vel.x; shots.append([absf(b.spot.z + b.vel.z * k), signf(b.spot.z + b.vel.z * k) == signf(shot[1]), shot[2]])
				shot = []
			elif t > shot[0] + 100: shot = []
		if not pass_.is_empty() and pass_[6] == 0 and m._kicker == pass_[3] and m._since < 0.1 and t >= pass_[0] + 6: pass_[6] = t - pass_[0]; if t > 200: delay.append(pass_[6] / 60.0)
		if not pass_.is_empty() and pass_[6] == 0 and h and h.job.side == 1 and m.has(h): delay.append(9.0) # robbed before he struck it
		if not pass_.is_empty() and t > pass_[0] + 10 and h and h != pass_[3] and m.has(h):
			if talk: print("PASS %s %.2f s to %d, meant %d, %.0f m, lane %.2f, struck after %.2f s, ended with %d of %d after %.2f s" % [sd, pass_[0] / 60.0, pass_[2].job.no if pass_[2] else -1, pass_[1].job.no, pass_[7], pass_[4], pass_[6] / 60.0, h.job.no, h.job.side, (t - pass_[0]) / 60.0])
			if h == pass_[1]: other += 1
			elif h.job.side == 1: gone += 1
			pass_ = []
		# a ball that comes within reach of a man and goes on as if he were not there
		var v := flat(b.vel)
		if b.spot.y < 0.6 and v.length() > 1.5 and not b.held:
			for r in m.men:
				if r.job.no == 0 or r.job.out or r.state not in m.READY or r == m._kicker and m._since < 0.6 or r == m._once: continue
				var d := flat(b.spot - r.mind.pos).length(); var kind: String = "own" if h == r and r.touch.mine() else "to him" if h == r else "loose" if h == null or not m.has(h) else "of the others"
				if kind == "of the others": open.erase(r); continue
				if d < 0.6 and not open.has(r): open[r] = [d, v, t, kind, r.touch.count + r.touch.traps + r.touch.kicks, flat(b.spot - r.mind.pos), false]
				elif open.has(r): open[r][0] = minf(open[r][0], d)
				if open.has(r) and d < 0.32 and minf(r.plant.toes[0].y, r.plant.toes[1].y) > b.spot.y + 0.06: open[r][6] = true
		for r in open.keys():
			var q: Array = open[r]; var d: Vector2 = flat(b.spot - r.mind.pos)
			if r.touch.count + r.touch.traps + r.touch.kicks != q[4] or v.distance_to(q[1]) > 1.2: met += 1; open.erase(r)
			elif d.length() > 0.95 or t > q[2] + 60:
				if d.dot(q[5]) < 0.0 and q[0] < 0.5: # it went in on one side and out on the other
					past[q[3]] += 1; under += 1 if q[6] else 0
					if talk: print("PAST %s %.2f s no %d of %d%s %s, he is %s want %.2f pace %.1f, ball %.1f m/s, nearest %.2f %s" % [sd, t / 60.0, r.job.no, r.job.side, " (led)" if r == me else "", q[3], r.state, r.want.length(), r.pace, v.length(), q[0], "UNDER HIM" if q[6] else ""])
				open.erase(r)
	var ok := 0; var side := 0; for x in shots: ok += 1 if x[0] < 3.66 else 0; side += 1 if x[1] else 0
	print("THUMB %s | without the ball: mark on the nearest %d of %d ticks, he is %.1f m from it, the nearest %.1f m, longest wrong %.1f s, changes %d | ball past him: own %d, to him %d, loose %d, under him %d, met %d | passes %d, chose the man meant %d, he got it %d, theirs %d | shots %d, between the posts %d, to the side meant %d" % [sd, on, off, mine / maxf(off, 1), near / maxf(off, 1), longest / 60.0, swaps, past.own, past["to him"], past.loose, under, met, passes, right, other, gone, shots.size(), ok, side])
	print("LATE ", JSON.stringify({"kick": delay, "ball": late_ball, "body": late_body, "robbed": robbed, "peaks": peaks})); quit()
