# -- seconds seed [list] : plays as somebody who has just picked the phone up: points roughly, holds the keys any length of time, passes, plays it through, lobs and shoots. Where do his balls end, and can he score?
extends SceneTree
func _init() -> void: _go()
static func flat(v: Vector3) -> Vector2: return Vector2(v.x, v.z)
func _go() -> void:
	Touch.training = OS.has_environment("PLAIN"); var a := OS.get_cmdline_user_args(); var sd := int(a[1]); seed(sd); Match.level = int(OS.get_environment("LEVEL")) if OS.has_environment("LEVEL") else 0
	var m = load("res://match.tscn").instantiate(); root.add_child(m); m.user = 0; await process_frame
	var dice := RandomNumberGenerator.new(); dice.seed = sd * 13 + 5; var s = m.sides[0]; var _plan := []; var out := {}; for k in ["side", "through", "lob"]: out[k] = {"mate": 0, "theirs": 0, "out": 0, "robbed": 0}
	var ball_ := []; var shot := {"asked": 0, "struck": 0, "on": 0, "goal": 0}; var shots := []; var next := 40; var hold := ""; var charge := 0.0; var until := 0.0; var noise := 0.0; var was_goals := 0; var mine := 0; var play := 0; var ph := ""; var box := 0; var tries := []; var last_shot := -999; var set_for := 0; var blind := false
	for t in int(float(a[0]) * 60):
		m.idle = 0.0; var b = m.ball; var h = m.holder; var me = m.me; var stick := Vector2.ZERO; var g: Vector2 = flat(s.goal.position - me.position)
		if t % 25 == 0: noise = dice.randfn(0.0, 0.3)
		if m.phase == "play" or m.phase == "set":
			var have: bool = h == me and h != null or m.phase == "set" and m._set.get("man") == me; if m.phase == "play": play += 1; mine += int(h != null and h.job.side == 0)
			if have:
				stick = g.normalized().rotated(noise); m.sprint = (t / 200) % 3 == 1; if g.length() < 20.0 and m.phase == "play": box += 1
				if m.phase == "set": set_for += 1
				next -= 1
				if hold == "" and next <= 0 and (m.phase == "play" and me.touch.asked == "" and me.state != "kick" and ball_.is_empty() or set_for > 90):
					set_for = 0; until = dice.randf_range(0.06, 0.8)
					if g.length() < 25.0 and m.phase == "play": hold = "hard"
					else: var q := dice.randf(); hold = "side" if q < 0.62 else "through" if q < 0.88 else "lob"
					charge = 0.0; blind = dice.randf() < 0.3 # and three times in ten he just plays it forward
				if hold != "":
					if hold != "hard": # he looks for somebody and points at him, roughly
						var list := []; for r in s.men: var e: Vector2 = flat(r.position - me.position); if r != me and r.job.no > 0 and not r.job.out and e.length() > 5.0 and e.length() < 28.0: list.append([absf(g.angle_to(e)) + e.length() / 30.0, e])
						if not list.is_empty() and not blind: list.sort_custom(func(x, y): return x[0] < y[0]); stick = list[0][1].normalized().rotated(noise)
					charge += 1.0 / 54.0
					if charge >= until:
						_plan = []
						m.stick = stick; m.hud._thumb = stick; if hold == "hard": shot.asked += 1; last_shot = t; tries.append(roundi(g.length()))
						else: ball_ = [hold, t, me, false]
						m.kick(hold, charge); if me.touch.to: var x: Vector3 = me.touch.into if me.touch.into else me.touch.to.position; _plan = [me.touch.to, m._lane(b.spot, x, m.sides[1], 0.4), m._nearest(x, 1).position.distance_to(x), t, x, me.touch.to.position]
						hold = ""; next = dice.randi_range(50, 130)
			else:
				hold = ""; var d: Vector2 = flat(b.spot + b.vel * 0.3 - me.position); stick = d.normalized().rotated(noise * 0.5) if d.length() > 1.0 else Vector2.ZERO; m.sprint = d.length() > 6.0; next = maxi(next, 25)
				if h and h.job.side == 1 and t % 60 == 0: m.press(true)
				if t % 60 == 40: m.press(false)
		else: hold = ""
		var struck0: int = m.stats.shots[0]
		m.hud._thumb = stick; m.stick = stick; await process_frame
		if m.stats.shots[0] > struck0 and t - last_shot < 150: shot.struck += 1; last_shot = t; shots.append(t)
		if s.score > was_goals: was_goals = s.score; shot.goal += 1
		if not ball_.is_empty():
			var k: String = ball_[0]; if not ball_[3] and m._kicker == ball_[2] and m._since < 0.1 and t > ball_[1] + 2: ball_[3] = true; ball_.append_array([m._kicker.touch.passed, flat(b.spot), flat(b.vel), t, _plan, 0.0])
			var end := ""; h = m.holder
			if m.phase in ["dead", "goal"]: end = "out" if ball_[3] else "robbed"
			elif h and m.has(h) and h != ball_[2]: end = ("mate" if h.job.side == 0 else "theirs") if ball_[3] else "robbed"
			elif m.b_held() and ball_[3]: end = "theirs"
			elif t > ball_[1] + 480: end = "robbed"
			elif ball_[3] and h == ball_[2] and m.has(h) and m._since > 0.8: end = "mate"
			if end != "":
				var had := ball_; out[k][end] += 1; ball_ = []; if a.size() > 2: _say(m, sd, t, k, end, had)
	print("EASY ", JSON.stringify({"seed": sd, "balls": out, "shot": shot, "score": [m.sides[0].score, m.sides[1].score], "saves": m.sides[1].keeper.saves, "shots": m.stats.shots, "play": play, "mine": mine, "box": box, "from": tries})); quit()

func _say(m, sd: int, t: int, k: String, end: String, had: Array) -> void:
	if had.size() < 6: print("BALL %d %.1f %-7s %s not struck" % [sd, t / 60.0, k, end]); return
	var p: Array = had[8]; var h = m.holder; var b := flat(m.ball.spot); var to = p[0] if p else null
	print("BALL %d %.1f %-7s %-6s struck after %.2f at %.1f m/s, then %.2f s, rolled %.0f m%s | taken by %s" % [sd, t / 60.0, k, end, (had[7] - had[1]) / 60.0, had[6].length(), (t - had[7]) / 60.0, b.distance_to(had[5]), " | meant %d at %.0f m lane %.2f foe there %.1f, he was %.1f m off, now %.1f from ball, asked place %.1f, %s pace %.1f" % [to.job.no, flat(p[4]).distance_to(had[5]), p[1], p[2], flat(p[5]).distance_to(flat(p[4])), flat(to.position).distance_to(b), flat(p[4]).distance_to(b), to.state, to.pace] if to else " | nobody meant", "%d of %d" % [h.job.no, h.job.side] if h else "-"])
