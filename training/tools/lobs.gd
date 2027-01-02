extends SceneTree
# -- seed seconds [lob|side|through|hard|key] : matches led by the game on both sides; whenever a man has had the ball at his feet for a moment he is told to play it to the mate a thumb would choose. Who has it next? For high balls also how far he was and what became of it in the air.
func _init() -> void: go()
func go() -> void:
	var a := OS.get_cmdline_user_args(); var kind := a[2] if a.size() > 2 else "lob"; seed(int(a[0])); var d := RandomNumberGenerator.new(); d.seed = int(a[0]); var m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame; m.set_process(false); m.league.file = ""; RenderingServer.render_loop_enabled = false; m.play_friendly(1.25); var f: Fives = m.fives; f.by_itself = true
	var n := {"asked": 0, "before": 0, "him": 0, "mate": 0, "theirs": 0, "out": 0, "nobody": 0}; var late := []; var bins := {"to 9 m": [0, 0], "to 14 m": [0, 0], "on": [0, 0]}; var who: Runner = null; var to: Runner = null; var gone := false; var t := 0; var rest := 0; var k := 0; var far := 0.0; var turn := 0.0; var how := ""; var slow := [[], [], []]; var began := 0; var wait := []; var off := []; var swing := []
	for i in int(a[1]) * 60:
		m._idle = 99.0; m.tick(1.0 / 60); if i % 20 == 0: await process_frame
		rest -= 1; var h := f.holder
		if who:
			t += 1; if not gone and who.state != "kick": began = t
			var side: int = f.team[who]; var end := ""
			if not gone:
				if who.touch.kicks > k: gone = true; late.append(t / 60.0); wait.append(began / 60.0); swing.append((t - began) / 60.0); off.append(who.touch.off_balance); (slow[0 if turn < 0.8 else 1 if turn < 1.6 else 2] as Array).append(t / 60.0); if a.size() > 3: print("  D %.2f turned %.1f %s struck with %s" % [t / 60.0, turn, how, who.mind.act])
				if gone: t = 0
				elif h != who or f.phase != "play" or t > 150: end = "before"
			elif f.phase != "play": end = "out"
			elif h and h != who and f.has(h) or h and f.has(h) and t > 40: end = "him" if h == to else "mate" if f.team[h] == side else "theirs"
			elif t > 300: end = "nobody"
			if end != "":
				n[end] += 1; var b: String = "to 9 m" if far < 9.0 else "to 14 m" if far < 14.0 else "on"; bins[b][1] += 1; bins[b][0] += int(end in ["him", "mate"]); who = null; rest = 60
				if a.size() > 3: print("  %.1f s %s %.0f m %s" % [i / 60.0, end, far, m.ball.spot])
		elif rest < 0 and h and (kind != "key" or f.team[h] == 0) and h != f.sides[0].men[0] and h != f.sides[1].men[0] and f.phase == "play" and not f.opening and f.has(h) and f._since > 0.4 and h.touch.mine() and h.touch.asked == "" and h.state != "kick":
			var way := Vector2(f.sides[f.team[h]].dir, d.randf_range(-1.2, 1.2)); to = f.sides[f.team[h]].men[0]; var best := 9.0
			for r in f.sides[f.team[h]].men:
				if r == h or r == f.sides[f.team[h]].men[0]: continue
				var g := Fives.flat(r.position - h.position); if absf(way.angle_to(g)) < best and g.length() > 5.0: best = absf(way.angle_to(g)); to = r
			if best > 1.2: rest = 10; continue
			who = h; k = h.touch.kicks; gone = false; t = 0; began = 0; far = Fives.flat(to.position - h.position).length(); n.asked += 1
			if kind == "key": m.man = h; var w0: Vector2 = h.want; h.want = way.normalized(); to = f.aim(way); f.kick("through", 0.4, false); h.want = w0; to = h.touch.to if h.touch.to else to
			elif kind == "through": h.touch.ask("side", 0.4, to, true, Fives.up(Fives.flat(to.position + to.mind.velocity() * 0.4) + Vector2(f.sides[f.team[h]].dir, 0) * 4.0))
			elif kind == "hard": var g := f.sides[f.team[h]].goal.position; h.touch.ask("hard", 0.4, null, false, atan2(g.x - h.position.x, g.z - h.position.z))
			else: h.touch.ask(kind, 0.4, to, true)
			turn = absf(wrapf(h.touch.way - h.facing, -PI, PI)); how = "%s left %d pace %.1f" % [h.state, h.touch.left, h.mind.pace]
	var mid := func(x: Array) -> String: x.sort(); return "%d: %.2f" % [x.size(), x[x.size() / 2]] if x else "-"
	print("  delay by turn: ahead %s, side %s, behind %s | wait for the kick to begin %s, then swing %s, off balance %s" % (slow.map(mid) + [mid.call(wait), mid.call(swing), mid.call(off)])); late.sort(); print("LOBS %s %s by distance %s delay %.2f / 80%% %.2f" % [kind, JSON.stringify(n), bins, late[late.size() / 2] if late else 0.0, late[late.size() * 4 / 5] if late else 0.0]); quit()
