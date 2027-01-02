# [-- folder] : whoever owns a club is asked things. Every question with every answer: what it costs and brings, that nothing leaves its bounds, and that the save is read again; then a season, to see how often and what. Pictures if a folder is given (not headless).
extends "res://tools/world.gd"
func state(c: Manager) -> String: return str([c.money, roundi(c.trust * 10), c.squad.map(func(q): return [q.face, snappedf(q.fresh, 0.01), q.can.map(func(v): return snappedf(v, 0.01))]), c.bids, c.plays, c.word, c.work])
func sound_(c: Manager) -> bool: return c.money >= 0 and c.trust >= 0.0 and c.trust <= 100.0 and c.squad.size() <= Manager.MOST and c.squad.all(Manager._sound) and Manager._team({"squad": c.squad, "plays": c.plays})
func go() -> void:
	seed(5); m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame; m.set_process(false); RenderingServer.render_loop_enabled = false; m.daily.list = []; var l: League = m.league; l.file = "user://desk_test.cfg"; Told.open_(""); var c: Manager = m.manager; var h: Show = m.show_; var f: Fives = m.fives; h.wants = 0; c.begin(); m.play_contest(c); var same := []; var broke := []; var poor := 0; var faces := 0
	for k in Desk.WHO:
		for i in 3:
			for rich in [true, false]:
				c.dice.seed = 7 + i; c.begin(); c.money = 900 if rich else 0; c.trust = 99.0 if i == 0 else 1.0; for q in c.squad: q.played = 3; q.age = 20; q.fresh = 0.6
				l.store()
				var was := state(c); h._begin([h._desk.bind(k, c)], func(): pass); h.tick(0.5); if not (h.on and h._whom.size() == 2): broke.append(k + " does not play")
				h._go_on(); var q: Dictionary = h.beats[h.at]; if not q.has("pick"): broke.append(k + " has no answers"); continue
				if q.pick[i].dear: poor += 1; if h.hits.size() != 3 : broke.append("%s: what cannot be paid can be touched" % k)
				if c.face_() in c.squad.map(func(z): return z.face): faces += 1
				if rich and i == 0: await process_frame; await shot(k)
				h._answer(i, q.pick[i]); if rich and i == 0: await shot(k + "_said")
				if rich and str(h.beats[-1].get("note", "")) == "": broke.append("%s%d says nothing of what comes of it" % [k, i])
				if rich and state(c) == was: same.append("%s%d" % [k, i])
				if not sound_(c): broke.append("%s%d leaves its bounds" % [k, i])
				var then_ := state(c); c.fetch(); if state(c) != then_: broke.append("%s%d is not read again" % [k, i])
				h._stop()
	ok("%d questions, 3 answers each, with money and without: %s" % [Desk.WHO.size(), broke if broke else "all sound, saved and read again"], broke.is_empty())
	ok("answers that change nothing: %s (only what was left to luck or to the clouds)" % [same], same.all(func(q): return q in ["bar1", "scout1"])); ok("%d answers could not be paid, and could not be given" % poor, poor > 0); ok("nobody on the squad has the owner's face", faces == 0)
	# an older save knows neither his word nor his face
	c.begin(); c.money = 77; l.store(); var cf := ConfigFile.new(); cf.load(l.file); for k in ["word", "boss"]: cf.erase_section_key("manager", k)
	cf.save(l.file); c.money = 0; c.fetch(); ok("an older save is still read: %d coins" % c.money, c.money == 77 and not c.word)
	c.word = true; c.trust = 50.0; c.finish(0, 3); var low := c.trust; c.word = true; c.trust = 50.0; c.finish(3, 0); ok("he gave his word: kept %.0f, broken %.0f" % [c.trust, low], c.trust > 62.0 and low < 40.0 and not c.word)
	var asked := []; var games := 0; c.begin()
	for n in 60:
		if c.ended: c.next_()
		var a: int = c.dice.randi() % 4; var b: int = c.dice.randi() % 4; for q in c.squad: if q.face in c.plays: q.fresh = maxf(q.fresh - 0.35, 0.1); q.played += 1
		Told.result("x", a, b); Told.form["desk"] = (str(Told.form.get("desk", "")) + ("W" if a > b else "D" if a == b else "L")).right(8); c.finish(a, b); games += 1; var k := Desk.due(c); if k: Desk.heard(k); Desk.answer(c, k, c.dice.randi() % 3); asked.append(k)
		if not sound_(c): ok("after match %d something is out of its bounds" % n, false); break
	var near := 99; for i in asked.size(): for j in range(i + 1, asked.size()): if asked[i] == asked[j]: near = mini(near, j - i)
	var sorts := {}; for k in asked: sorts[k] = true
	ok("%d matches: asked %d times, %d different things %s, the same again after %d others at the earliest; %d coins, %.0f trust, %d men" % [games, asked.size(), sorts.size(), sorts.keys(), near - 1, c.money, c.trust, c.squad.size()], asked.size() > 14 and sorts.size() >= 9 and near > 3)
	# the whole way: matches played to the last whistle, and what comes after them
	var came := 0; var home := 0; c.begin(); Told.open_(""); h.wants = 2
	for n in 3:
		m.play_contest(c); while h.on: h._stop()
		f.opening = false; f.phase = "play"; f.half = 2; f.clock = Fives.HALF * 2.0 - 1.0; f.sides[0].score = 2; f.sides[1].score = 1; var guard := 0; var seen := ""
		while not h.on and guard < 60 * 90: guard += 1; m._process(1.0 / 60); if guard % 240 == 0: await process_frame
		guard = 0
		while h.on and guard < 4000:
			guard += 1; if h._whom.get("Y", [""])[0] == "YOU" and h.beats and h.at >= 0 and h.beats[h.at].has("pick"): seen = h.beats[h.at].pick[0].desk; h._answer(2, h.beats[h.at].pick[2])
			elif h._long == INF and h.beats and h.at >= 0: h._answer(0, h.beats[h.at].pick[0])
			elif h.beats.is_empty() and m.replay.on: m.replay.stop()
			h.tick(0.25)
		came += int(seen != ""); home += int(not h.on); print("  match %d: round %d, asked: %s" % [n + 1, c.round_, seen])
	ok("after three real matches he was asked %d times, and every show ended: %d" % [came, home], came == 2 and home == 3)
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://desk_test.cfg")); print("DESK ", "all right" if bad == 0 else "%d WRONG" % bad); quit()
