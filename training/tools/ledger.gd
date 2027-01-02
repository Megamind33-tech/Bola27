# ledger.gd -- seed part : does everything that speaks of a match say the same as its ledger?
#   draws n : matches in which goals fall every which way (off defenders, off mates, own goals, a goalkeeper who lets it go, men changed in between), by rule and not by play; the score, the report, the statistics, the marks of a career and the books of a manager against the ledger
#   play n  : whole matches played by themselves, the same questions
#   cards n : a card belongs to the man and not to his body; who was sent off or hurt does not come back; and how long a change takes
extends SceneTree
var bad := 0; var n_ := {}
func ok(what: String, yes: bool) -> void:
	if not yes: bad += 1; if bad < 25: print("WRONG  ", what)
func _init() -> void: go()
var m; var f: Fives
func go() -> void:
	var a := OS.get_cmdline_user_args(); seed(int(a[0])); m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame; m.set_process(false); m.league.file = ""; m.show_.wants = 0; m.short = true; f = m.fives
	if a[1] == "draws": await draws(int(a[2]))
	elif a[1] == "cards": await cards(int(a[2]))
	else: await play(int(a[2]))
	print("LEDGER %s %s" % [a[1], n_]); print("LEDGER ", "all right" if bad == 0 else "%d WRONG" % bad); quit(int(bad > 0))
func has_(k: String, by := 1) -> void: n_[k] = n_.get(k, 0) + by
func start(c) -> void:
	m.go_home(); m.menu.contest = c; m.menu.call("_go"); m.menu.close(); while m.show_.on: m.show_._stop()
	m.entrance.on = false; f.phase = "play"; f.opening = false; f.waits = false; if f.half == 1: f.clock = 1.0
func same(where: String) -> void:
	for w in f.ledger.wrong(): ok(where + " " + w, false)
	ok(where + " nothing set by hand", f.ledger.of("set").is_empty()); has_("matches")
	for i in 2:
		var gs := f.tale.goals.filter(func(g): return g.side == i); has_("goals", gs.size()); has_("own", gs.filter(func(g): return g.own).size()); has_("unseen", gs.filter(func(g): return g.get("unseen", false)).size())
		var listed := 0; for l: String in f.tale.scorers(i): listed += l.count(":")
		ok("%s report lists %d of %d" % [where, listed, f.ledger.made(i)], listed == f.ledger.made(i))
		if f.ledger.of("award").is_empty(): ok("%s side %d score %d, goals %d" % [where, i, f.sides[i].score, gs.size()], f.sides[i].score == gs.size())
		ok("%s side %d shots %d, in the book %d" % [where, i, f.stats.shots[i], f.tale.shots.filter(func(q): return q.side == i).size()], f.stats.shots[i] == f.tale.shots.filter(func(q): return q.side == i).size())
		ok("%s goals that are shots too" % where, f.tale.shots.filter(func(q): return q.side == i and q.end == "GOAL").size() == gs.filter(func(g): return not g.own).size())
## The ball is in the net of the other side: by whom, and whose goal must it be?
func scores() -> void:
	var i := randi() % 2; var us := f.sides[i].men; var them := f.sides[1 - i].men; var k: Runner = us[randi_range(1, us.size() - 1)]; var k2: Runner = us.filter(func(r): return r != k and r != us[0]).pick_random(); var d: Runner = them[randi_range(1, them.size() - 1)]; f._offs = {}; f._gave = []; f._told_shot = false; f._last_t = null; f.tale._mine = {}; f.how = ""; f.fast = 15.0; f._shot = Vector3(3, 0, 1); f.clock += randf_range(0.2, 3.0); f.holder = null; f.ball.held = false
	var want: Runner; var by: Runner = null; var what: String = ["shot", "off_foe", "off_mate", "own", "own_off_mate", "clears_on_him", "keeper", "given"].pick_random(); has_(what)
	match what:
		"shot": f._kicker = k; want = k
		"given": f._kicker = k; f._gave = [k2, k, f.clock - 2.0]; want = k; by = k2
		"off_foe": f._kicker = k; f._off(d); want = k
		"off_mate": f._kicker = k; f._off(k2); want = k2; by = k
		"own": f._kicker = d; want = d
		"own_off_mate": f._kicker = d; f._off(them[0]); want = them[0]
		"clears_on_him": f._kicker = d; f._off(k); want = k
		"keeper": f._kicker = null; f._last_t = them[0]; want = them[0]
	if f._kicker and f.team[f._kicker] == i and randf() < 0.6: f._told_shot = true; f.stats.shots[i] += 1; f.tale.shot(f._kicker)
	var id := f.id_of(want); var who := f.named(want); var had: int = f.sides[i].score; f.sides[i].goal.hit += 1; f._ball(1.0 / 60); var g := f.tale.last()
	ok("%s: %s, not %s" % [what, who, g.get("name", "nobody")], f.phase == "goal" and g.id == id and g.name == who and g.own == (f.team[want] != i) and g.side == i); ok(what + ": set up by", g.by.get("id", "") == (f.id_of(by) if by else "")); ok(what + ": one more", f.sides[i].score == had + 1)
	f.phase = "play"; f.opening = false; f._kicker = null
func draws(n: int) -> void:
	for t in n:
		var c = null; var kind := t % 5; var man: Career = m.career
		if kind == 1 or kind == 2:
			if not man.on or man.ended: man.begin("CHANDA", 4, 3)
			c = man; var e: Dictionary = f.fit._rec("me", man.face); e.out = 0; man.mate.skill = man.skill() + (3.5 if kind == 2 else -3.0); man.marks = [6.3, 6.3, 6.3]
			if kind == 2 and man.starts(): man.mate.skill += 30.0; man.mate.form = 8.0
		elif kind >= 3:
			if not m.manager.on or m.manager.ended: m.manager.begin()
			c = m.manager; for q in c.squad: var e: Dictionary = f.fit._rec("owner", q.face); e.out = 0
		else: c = m.league; if c.ended: c.next_season()
		start(c); if kind == 2 and f.half == 2: has_("bench")
		var before := [man.now.goals, man.now.assists] if c == man else []; var books := {}; if kind >= 3: for q in c.squad: books[q.face] = [q.goals, q.played]
		for k in randi() % 7:
			scores()
			if kind >= 3 and randf() < 0.3: # somebody is changed: by the bench, or hurt
				if randf() < 0.5:
					var spot := 1 + randi() % 3; var free: Array = c.squad.filter(func(q): return q.spot > 0 and q.face not in c.plays and c.fit_(q)); if free and c.put(free.pick_random().face, spot) == "": f._asked = 99.0; f._comes = 0.01; f._change(0.02); has_("changed")
				else:
					f._drop(); var r: Runner = f.sides[0].men[1 + randi() % 3]; r.able.hurt = INF; f.fit.hurts[r.face] = 1; f.fit.wait.append([r, "INJURED", 0.0, r.face]); var was := r.face; f.fit.change(); ok("the hurt man is the one who was hurt: %s %d -> %d %s" % [f.fit.of("owner", was), was, r.face, c.plays], f.fit.out_("owner", was) and r.face != was); has_("hurt")
		var said := f.sides.map(func(s): return s.score); f.clock = maxf(f.clock, Fives.HALF * 2.0 - 1.0); f.half = 2; var row: Array = c.rows[0].duplicate()
		if kind == 1 and randf() < 0.4: f.clock = Fives.HALF; f.off = true; f.why_off = ["INJURED", "SENT OFF"].pick_random(); f._without_him(); has_("off"); said = f.sides.map(func(s): return s.score)
		elif randf() < 0.1: f.give_up(); has_("gave up"); ok("given up: booked as shown", c.rows[0][3] - row[3] == f.sides[0].score and c.rows[0][4] - row[4] == f.sides[1].score and f.sides[1].score >= f.sides[0].score + 3); same("gave up"); continue
		else: f._end()
		same("match %d kind %d" % [t, kind]); ok("the score stays", f.sides.map(func(s): return s.score) == said)
		if c == man: ok("career goals %d, book %d" % [man.now.goals - before[0], f.ledger.count("goal", "me#%d" % man.face)], man.now.goals - before[0] == f.ledger.count("goal", "me#%d" % man.face) and man.now.assists - before[1] == f.ledger.count("assist", "me#%d" % man.face))
		if kind >= 3:
			var ids: Array = f.ledger.played(0).filter(func(e): return str(e.id).begins_with("owner#") and str(e.id).get_slice("#", 1).is_valid_int()).map(func(e): return e.face)
			for q in c.squad: ok("%s: goals and matches in the manager's book" % q.name, q.goals - books[q.face][0] == f.ledger.count("goal", "owner#%d" % q.face) and q.played - books[q.face][1] == int(q.face in ids))
		f.phase = "done"; c.finish(f.sides[0].score, f.sides[1].score); ok("table", c.rows[0][3] - row[3] == f.sides[0].score and c.rows[0][4] - row[4] == f.sides[1].score)
		if t % 10 == 0: await process_frame
func cards(n: int) -> void:
	var c: Manager = m.manager; var long := []
	for t in n:
		if not c.on or c.ended: c.begin()
		for q in c.squad: f.fit._rec("owner", q.face).out = 0
		for law in ["street", "futsal"]:
			c.watch = true; start(c); f.laws = Futsal.new(f) if law == "futsal" else null; f._drop(); var r: Runner = f.sides[0].men[2]; var first := r.face; f.fit.card(r, "YELLOW"); ok("he is booked", f.fit.cards.get(f.id_of(r), 0) == 1)
			var free: Array = c.squad.filter(func(q): return q.spot > 0 and q.face not in c.plays); ok("put on: " + c.put(free[0].face, 2), c.waits); f.swap(); ok("the other man stands there", r.face == free[0].face and r.face != first); ok("and has no card", f.fit.cards.get(f.id_of(r), 0) == 0)
			c.put(first, 2); f.swap(); ok("the first one comes back and is still booked", r.face == first and f.fit.cards.get(f.id_of(r), 0) == 1)
			f.fit.card(r, "RED"); f.fit.wait.append([r, "SENT OFF", 0.0, r.face]); f.fit.change(); ok("sent off: somebody else stands there", r.face != first); ok("and he may not come on again", c.put(first, 3) == "HE WAS SENT OFF" and first not in c.plays)
			for i in 2: f._drop(); f.kickoff(i); ok("nor at the next kick-off", f.sides[0].men.all(func(q): return q.face != first))
			for w in f.ledger.wrong(): ok("cards " + w, false)
			f._end(); ok("he is banned for the next one", f.fit.out_("owner", first)); f.phase = "done"; f.fit._rec("owner", first).out = 0
		# how long he waits who is sent on
		start(c); f.kickoff(t % 2); var asked := -1.0
		for k in 60 * 110:
			m._idle = 99.0; m.tick(1.0 / 60); if k % 4 == 0: await process_frame
			if f.phase == "goal" and f._t > 1.0: f._t = 99.0
			if asked < 0.0 and k < 60 * 80 and k % 900 == 600 and f.phase == "play": var free: Array = c.squad.filter(func(q): return q.spot > 0 and q.face not in c.plays and c.fit_(q) and not f.fit.hurts.has(q.face) and not f.fit.off_(q.face)); if free and c.put(free.pick_random().face, 1 + randi() % 3) == "": asked = k / 60.0
			if asked >= 0.0 and not c.waits: long.append(snappedf(k / 60.0 - asked, 0.1)); asked = -1.0
		if asked >= 0.0: long.append(99.0)
	long.sort(); n_ = {"changes": long.size(), "middle": long[long.size() / 2], "longest": long[-1]}; ok("a change within 25 s: %s" % [long], long[-1] <= 25.0)
func play(n: int) -> void:
	for t in n:
		var c = [m.manager, m.league, m.career][t % 3]; if c != m.league and not c.on: (c.begin.bind("CHANDA", 4, 3) if c == m.career else c.begin).call()
		m.rules = ["street", "futsal"][t % 2]; if c == m.manager: c.watch = true
		start(c); f.by_itself = c != m.manager; m.replay.on = false; var subs := 0
		for k in 60 * 700:
			m._idle = 99.0; m.tick(1.0 / 60); if k % 4 == 0: await process_frame
			if c == m.manager and k % 2400 == 1200: var free: Array = c.squad.filter(func(q): return q.spot > 0 and q.face not in c.plays and c.fit_(q)); if free and c.put(free.pick_random().face, 1 + randi() % 3) == "": subs += 1
			if f.phase == "goal" and f._t > 1.0: f._t = 99.0
			if f.phase in ["over", "done"]: break
		ok("it ends", f.phase in ["over", "done"]); same("played %d" % t); print("  %s %s %d-%d  %s  ids %s  subs asked %d, on %d, fouls %d, cards %d, saves %d" % [c.title(), m.rules, f.sides[0].score, f.sides[1].score, f.tale.goals.map(func(g): return [g.name, g.own, g.by.get("name", "")]), f.stats.shots, subs, f.ledger.of("on").size() - 8, f.ledger.of("foul").size(), f.ledger.of("card").size(), f.ledger.of("save").size()])
