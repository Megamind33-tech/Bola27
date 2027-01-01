# -- seconds seed [auto|list [folder for pictures, 30 a second]] : five a side, played as somebody who has just picked the phone up: points roughly, holds the keys any length of time, passes, lobs and shoots. "auto" = both sides led by the game.
extends SceneTree
var way_ := []
func _init() -> void: _go()
static func flat(v: Vector3) -> Vector2: return Vector2(v.x, v.z)
func _go() -> void:
	var a := OS.get_cmdline_user_args(); var sd := int(a[1]); seed(sd); var auto := a.size() > 2 and a[2] == "auto"; var says := a.size() > 2 and a[2] == "list"; var m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame
	m.set_process(false); m.fives.rival = Fives.RIVAL.duplicate(); if OS.get_environment("LEVEL") != "": m.fives.rival.level = float(OS.get_environment("LEVEL")) # how good the others are
	var hb := OS.get_environment("HABIT"); if hb: m.fives.rival.habit = hb; m.fives.rival.star = 3; var pl := {"style": 1, "press": 1, "ball": 1}; m.fives.rival.plan = pl; for hi in 3: if Clubs.HABITS[hb][2][hi] >= 0: pl[pl.keys()[hi]] = Clubs.HABITS[hb][2][hi]
	m.fives.start(); await process_frame; var f = m.fives; f.by_itself = auto; m.driven = not auto; var dice := RandomNumberGenerator.new(); dice.seed = sd * 13 + 5
	var film := a[3] if a.size() > 3 else ""; var next := 60; var hold := ""; var charge := 0.0; var until := 0.0; var noise := 0.0; var out := {"side": [0, 0, 0, 0], "lob": [0, 0, 0, 0]}; var mine := 0; var play := 0; var box := 0; var given := []; var asked := 0; var longest := 0; var quiet := 0; var near := 0.0; var waits := []; var shot := []; var touch0 := 0; var ends := {"hold": 0, "stuck": 0}; var where := Vector3.ZERO; var still := 0; var kept := 0; var fired := []; var lost := 0; var keeps := 0
	for t in int(float(a[0]) * 60):
		m._idle = 0.0 if not auto else 90.0; var b = m.ball; var me = m.man; var g: Vector2 = flat(f.sides[0].goal.position - me.position); var stick := Vector2.ZERO
		if t % 25 == 0: noise = dice.randfn(0.0, 0.3)
		if f.phase == "play":
			play += 1; mine += int(f.holder != null and f.team[f.holder] == 0); quiet = quiet + 1 if f.holder == null and not b.held else 0; longest = maxi(longest, quiet); keeps = keeps + 1 if b.held else 0; kept = maxi(kept, keeps)
			if quiet == 240 and says: print("NOBODY'S %.1f at %s moving %s, keepers %s %s" % [t / 60.0, b.spot, b.vel, f.sides[0].keeper.told + f.sides[0].keeper._task, f.sides[1].keeper.told + f.sides[1].keeper._task])
			if b.spot.distance_to(where) > 0.4: where = b.spot; still = 0
			still += 1
			if still == 480: ends.stuck += 1; if says: print("STUCK %.1f ball %s held %s holder %s %s opening %s" % [t / 60.0, b.spot, b.held, f.men.find(f.holder), f.holder.state if f.holder else "", f.opening])
		if not auto and f.phase == "play":
			if f.holder == me:
				f.pressing = false
				stick = g.normalized().rotated(noise); me.sprint = (t / 200) % 3 == 1; box += int(g.length() < 14.0); next -= 1
				if hold == "" and next <= 0 and me.touch.mine() and me.touch.asked == "" and me.state != "kick" and given.is_empty():
					until = dice.randf_range(0.06, 0.8); charge = 0.0; hold = "hard" if g.length() < 15.0 else ("side" if dice.randf() < 0.8 else "lob"); if dice.randf() < 0.3 and hold != "hard": next = -1
				if hold != "":
					if hold != "hard" and next != -1:
						var list := []; for r in f.sides[0].men: var e: Vector2 = flat(r.position - me.position); if r != me and r != f.sides[0].men[0] and e.length() > 4.0: list.append([absf(g.angle_to(e)) + e.length() / 25.0, e])
						if not list.is_empty(): list.sort_custom(func(x, y): return x[0] < y[0]); stick = list[0][1].normalized().rotated(noise)
					charge += 1.0 / 54.0
					if charge >= until:
						me.want = stick; m._kick(hold, charge); if hold == "hard": asked += 1; shot = [t, me, roundi(g.length()), f.sides[0].score]
						else: given = [hold, t, me, false]
						hold = ""; next = dice.randi_range(40, 120)
			else:
				hold = ""; var d: Vector2 = flat(b.spot + b.vel * 0.3 - me.position); stick = d.normalized().rotated(noise * 0.5) if d.length() > 0.8 else Vector2.ZERO; me.sprint = d.length() > 5.0; next = maxi(next, 20)
				if f.hands(): # his goalkeeper has it: he looks about, then throws it, now and then kicks it
					if f.sides[0].keeper._since > 1.0 and dice.randf() < 0.03: f.order("PASS" if dice.randf() < 0.8 else "LOB")
				elif f.holder and f.team[f.holder] == 1 and d.length() < 9.0:
					if not f.pressing and dice.randf() < 0.05: f.press()
					elif f.pressing and dice.randf() < 0.008: f.pressing = false
				else: f.pressing = false
			me.want = stick; m._stick = -1
		var s0: Array = f.stats.shots.duplicate(); m.tick(1.0 / 60.0)
		if shot.size() == 4: # how long from the key to the boot
			if f._kicker == shot[1] and f._since < 0.1 and t > shot[0] + 1: fired.append((t - shot[0]) / 60.0); shot = []
			elif shot[1].ball != b or f.phase != "play": lost += 1; if says: print("SHOT NOT STRUCK %.1f after %.2f s" % [t / 60.0, (t - shot[0]) / 60.0])
			if shot.size() == 4 and (shot[1].ball != b or f.phase != "play"): shot = []
		m.word.modulate.a = maxf(m.word.modulate.a - 0.8 / 60.0, 0.0)
		if film != "" and t % 2 == 0: RenderingServer.render_loop_enabled = true; await process_frame; await RenderingServer.frame_post_draw; root.get_texture().get_image().save_jpg("%s/%04d.jpg" % [film, t / 2], 0.92); RenderingServer.render_loop_enabled = false
		if not given.is_empty():
			var end := -1; if f._kicker == given[2] and f._since < 0.1 and t > given[1] + 1 and not given[3]: given[3] = true; waits.append((t - given[1]) / 60.0)
			if given[3] and f.has(f.holder) and f.holder != given[2]: end = 0 if f.team[f.holder] == 0 else 1
			elif given[3] and f.sides.any(func(s): return s.keeper.holds): end = 0 if f.sides[0].keeper.holds else 1
			elif not given[3] and (f.holder == null or f.team[f.holder] == 1): end = 3
			elif t - given[1] > 420 or f.phase != "play": end = 2
			if end >= 0: out[given[0]][end] += 1; if says and end > 0: print("%.1f %s %s" % [t / 60.0, given[0], ["", "theirs", "nobody", "robbed"][end]])
			if end >= 0: given = []
		if says and f.stats.shots != s0: print("%.1f SHOT %s from %.0f at %.0f m/s" % [t / 60.0, f.stats.shots, flat(f.sides[0].goal.position - b.spot).length(), b.vel.length()])
		if f.phase == "goal" and f._t == 0.0: print("GOAL %d %.1f %d" % [sd, t / 60.0, f.last])
		if says and f.phase == "goal" and f._t == 0.0:
			var i: int = 0 if f.ball.spot.x * f.sides[0].dir > 0.0 else 1; var k: Keeper = f.sides[1 - i].keeper; var gk: Runner = f.sides[1 - i].men[0]; var w: Vector3 = way_[-1][0] if way_ else Vector3.ZERO; var j := way_.size() - 1
			while j > 0 and way_[j][1] > 5.0 and (way_[j - 1][0] as Vector3).distance_to(way_[j][0]) < 1.0 and way_[j - 1][1] < way_[j][1] + 1.5: j -= 1
			var q: Array = way_[mini(j + 1, way_.size() - 1)]; var sw := -1; var pl := -1
			for c in range(j + 1, way_.size()): if sw < 0 and way_[c][5] >= 0: sw = c - j
			for c in range(j + 1, way_.size()): if pl < 0 and way_[c][6]: pl = c - j
			print("SEEN from %.1f after %d, went after %d (slow %d) of %d, states %s" % [flat(Vector3(f.sides[i].goal.position.x, 0, 0) - q[0]).length(), sw, pl, way_[-1][7], way_.size() - j, str(way_.slice(j, j + 30).map(func(c): return "%s/%d/%s" % [c[2], c[5], c[8]])).left(500)]); print("HOW by %d from %.1f m, %.1f m/s, in at %.1f m/s z %.1f y %.2f after %.2f s | keeper when struck: %s %.1f out z %.1f ball z %.1f saw %d; at the end %s %.1f out z %.1f told %s plan %s by %s own %s" % [i, flat(Vector3(f.sides[i].goal.position.x, 0, 0) - q[0]).length(), q[1], f.ball.vel.length(), f.ball.spot.z * f.sides[i].dir, f.ball.spot.y, (way_.size() - j) / 60.0, q[2], q[3], q[4], q[0].z * f.sides[i].dir, q[5], gk.state, Fives.L - absf(gk.position.x), gk.position.z * f.sides[i].dir, k.told, str(k.log).left(60), f._kicker.state if f._kicker else "-", f._kicker and f.team[f._kicker] != i])
		if says:
			var i: int = 0 if f.ball.spot.x * f.sides[0].dir > 0.0 else 1; var k: Keeper = f.sides[1 - i].keeper; var gk: Runner = f.sides[1 - i].men[0]
			way_.append([f.ball.spot, f.ball.vel.length(), gk.state, Fives.L - absf(gk.position.x), gk.position.z * f.sides[i].dir, k._saw, k._plan.size() > 0, k._slow, has_(f)]); if way_.size() > 120: way_.pop_front()
	print("FIVES ", JSON.stringify({"seed": sd, "play": play, "mine": mine, "box": box, "side": out.side, "lob": out.lob, "asked": asked, "stats": f.stats, "saves": [f.sides[0].keeper.saves, f.sides[1].keeper.saves], "score": [f.sides[0].goal.hit, f.sides[1].goal.hit], "longest": longest, "waits": waits, "stuck": ends.stuck, "kept": kept, "fired": fired, "lost": lost})); print("DID ", m.fives.did); quit()

func has_(f: Fives) -> String: return ("H" if f.has(f.holder) else "h") if f.holder else "-"
