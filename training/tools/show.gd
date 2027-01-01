extends SceneTree
## The television round a match, several matches of one career on end: every show must come to its end by itself, every sentence must have its voice, and nothing may be said twice within a few matches. args: seed matches [page]
func _init() -> void: go()
func go() -> void:
	var a := OS.get_cmdline_user_args(); seed(int(a[0])); var many := int(a[1]); var m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame; m.set_process(false); m.league.file = ""; Told.open_(""); m.daily.list = []; var c: Career = m.career; c.begin("CHANDA", 4, 3); var h: Show = m.show_; var heard := {}; var bad := 0; var twice := 0; var mute := 0; var beats := 0; var reels := 0; var longest := 0.0; var scenes := []; var f: Fives = m.fives
	for n in many:
		if c.ended: c.stay()
		while not c.plays_(): var w := Tale.stand(c); c.sit_out(); h.scene(c, w, func(): pass); while h.on: h.touch(Vector2(-9, -9)) if h._long < INF else h._answer(0, h.beats[h.at].pick[0]); h._t = 1.0
		m.menu.contest = c; m.menu.call("_go"); m.menu.close(); var t := 0.0
		for part in 2: # before it, and after it
			while h.on and t < 400.0:
				if h.beats and h.at >= 0 and h.at < h.beats.size():
					var q: Dictionary = h.beats[h.at]; var k := str(q.who) + str(q.text)
					if q.text != "" and not q.has("heard"):
						q.heard = true; beats += 1; if heard.has(k) and n - heard[k] < 2: twice += 1; print("  again after %d: %s" % [n - heard[k], q.text])
						heard[k] = n; if not ResourceLoader.exists("res://assets/say/%s%s.ogg" % [q.who.to_lower(), q.text.md5_text().left(9)]): mute += 1; print("  no voice: ", k)
					if h._long == INF: h._answer(randi() % 3, q.pick[randi() % 3])
				elif h.beats.is_empty() and m.replay.on and h._t != -5.0: h._t = -5.0
				h.tick(1.0 / 10); t += 0.1
			if h.on: bad += 1; print("  the show did not end"); h._stop()
			if part: break
			f._t = Entrance.CINEMA + 0.01; f.by_itself = false; f.one = false; var guard := 0; var was := str(f.contest)
			f.clock = Fives.HALF - 20.0 if f.half == 1 else Fives.HALF * 2.0 - 30.0
			while not h.on and f.phase != "done" and guard < 60 * 400:
				guard += 1; m._process(1.0 / 60); if guard % 240 == 0: await process_frame
				if f.half == 2 and f.phase == "play" and f.clock < Fives.HALF * 2.0 - 30.0: f.clock = Fives.HALF * 2.0 - 30.0
				if f.phase == "goal" and f._t > 1.0: m.replay.stop(); f.again = true; f._t = maxf(f._t, 20.0)
				if f.phase == "play" and guard % 900 == 0: # somebody scores, so that there is something to tell
					var s: Fives.Five = f.sides[int(randf() < 0.35)]; f._kicker = s.men[1 + randi() % 3]; f.fast = randf_range(14, 27); f._shot = s.goal.position + Vector3(-randf_range(4, 15) * s.dir, 0, randf_range(-6, 6)); f._gave = [s.men[1 + randi() % 3], f._kicker, f.clock]; f.tale.shot(f._kicker); s.goal.hit += 1
			if not h.on: print("  match not over: ", f.phase, " ", f.clock, " half ", f.half, " guard ", guard, " ", f.sides[0].score, "-", f.sides[1].score)
			reels += m.replay.reel.size(); t = 0.0; scenes.append(h.list.size())
		longest = maxf(longest, t)
	h._stage(); h.on = true; h._room_(false); h._stop(); if not h.frame.visible or not h.get_child(0).visible: bad += 1; print("  SKIP in the highlights leaves the next studio empty")
	print("show seed %s: %d matches, %d sentences, %d different, said again within two matches %d, without a voice %d, highlights %d, longest show %d s, not ended %d" % [a[0], many, beats, heard.size(), twice, mute, reels, int(longest), bad]); print("ok" if bad == 0 and mute == 0 and twice <= 1 else "FAILED"); quit(int(bad + mute > 0 or twice > 1))
