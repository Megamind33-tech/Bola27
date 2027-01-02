# globe.gd -- seed rounds : the two careers and the one world. An old save comes along; then both careers play rounds in turn (some with goals scored on the court by rule, some drawn by lot), and after each the books of the careers and of the world must say the same: matches, goals, goals set up, who is in which club. The game is closed in the middle and opened again; no note may be lost or count twice
extends SceneTree
var bad := 0; var n_ := {}
func ok(what: String, yes: bool) -> void:
	if not yes: bad += 1; if bad < 25: print("WRONG  ", what)
func has_(k: String, by := 1) -> void: n_[k] = n_.get(k, 0) + by
func _init() -> void: go()
var m; var f: Fives; var base := {}
func quiet() -> void:
	while not (m.globe.idle() and m.globe.waits.is_empty()): await process_frame
func start(c) -> void:
	m.go_home(); m.menu.contest = c; m.menu.call("_go"); m.menu.close(); while m.show_.on: m.show_._stop()
	m.entrance.on = false; f.phase = "play"; f.opening = false; f.waits = false; if f.half == 1: f.clock = 1.0
func goal_() -> void:
	var i := randi() % 2; var us := f.sides[i].men; var k: Runner = us[randi_range(1, 3)]; var k2: Runner = us.filter(func(r): return r != k and r != us[0]).pick_random(); var d: Runner = f.sides[1 - i].men[randi_range(1, 3)]
	f._offs = {}; f._gave = []; f._told_shot = false; f._last_t = null; f.tale._mine = {}; f.how = ""; f.fast = 15.0; f._shot = Vector3(3, 0, 1); f.clock = minf(f.clock + randf_range(8, 30), 299.0); var what := randi() % 4
	f._kicker = d if what == 0 else k; if what == 1: f._gave = [k2, k, f.clock - 2.0]
	f.sides[i].goal.hit += 1; f._ball(1.0 / 60); f.phase = "play"; f.opening = false; f._kicker = null
func round_of(c: Season, play: bool) -> void:
	if c.ended: (c.stay if c == m.career else c.next_).call()
	if c == m.career and c.offers and randf() < 0.7: c.join(randi() % c.offers.size()); has_("moves")
	if c == m.manager and c.squad.size() > 6 and randf() < 0.3: if c.sell(c.squad.pick_random().face) == "": has_("sold")
	if c == m.manager and c.market and randf() < 0.5: c.money += 5000; if c.buy(c.market.pick_random().face) == "": has_("bought")
	if play:
		if c == m.career: f.fit._rec("me", c.face).out = 0; c.mate.skill = c.skill() - 3.0; c.marks = [6.3, 6.3, 6.3]
		else: for q in c.squad: f.fit._rec("owner", q.face).out = 0
		start(c); for k in randi() % 7: goal_()
		f.clock = 299.0; f.half = 2; has_("played"); if randf() < 0.1: f.give_up(); has_("gave up")
		else: f._end(); f.phase = "done"; c.finish(f.sides[0].score, f.sides[1].score)
		f.stop()
	elif c == m.manager: c.lot(); has_("lots")
	else: c.mate.skill = c.skill() + 20.0; c.mate.form = 9.0; c.waits = 0; (c.sit_out if not c.plays_() else c.finish.bind(1, 2)).call(); has_("without him")
func same(where: String) -> void:
	var u: Universe = m.globe.u; for w in u.wrong(): ok(where + " " + w, false)
	var c: Career = m.career; var he: Universe.Man = u.who[u.me.career]; ok("%s: %s has %d goals, %d set up in the career, %d and %d in the world" % [where, c.name_, c.all.goals, c.all.assists, he.ever(1), he.ever(2)], int(he.ever(1)) == c.all.goals and int(he.ever(2)) == c.all.assists and int(he.ever(0)) == c.all.matches)
	ok(where + ": marks %.2f, %.2f" % [c.all.marks, he.ever(5)], absf(c.all.marks - he.ever(5)) < 0.01); ok(where + ": his club", u.clubs[he.club].name == c.me and he.face == c.face)
	var got: Array = u.clubs[u.street["@"]].men.filter(func(x): return x.id in u.me.values() and x.id != u.me.career); ok("%s: the owner has %d men, the world %d" % [where, m.manager.squad.size(), got.size()], got.size() == m.manager.squad.size())
	for q in m.manager.squad:
		var k := "owner %d %s" % [q.face, q.name]; var x: Universe.Man = u.who.get(u.me.get(k, -1)); ok(where + ": %s is not there" % k, x != null); if x == null: continue
		if not base.has(k): base[k] = [q.played - int(x.ever(0)), q.goals - int(x.ever(1))] # what he had done before he came into the world
		ok("%s: %s %d matches, %d goals; in the world %d and %d, before it %s" % [where, k, q.played, q.goals, x.ever(0), x.ever(1), base[k]], q.played - base[k][0] == int(x.ever(0)) and q.goals - base[k][1] == int(x.ever(1)))
func go() -> void:
	var a := OS.get_cmdline_user_args(); seed(int(a[0])); var cfg := "user://globe_%s.cfg" % a[0]; var sav := "user://globe_%s.sav" % a[0]; for p in [cfg, sav, cfg + ".before"]: if FileAccess.file_exists(p): DirAccess.remove_absolute(p)
	m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame; m.set_process(false); m.show_.wants = 0; m.short = true; f = m.fives; Globe.now = {}
	m.career.begin("CHANDA", 4, 3); m.manager.begin(); for i in 3: round_of(m.career, true); round_of(m.manager, i > 0) # from before there was a world
	n_ = {}; m.league.file = cfg; m.globe.file = sav; m.league.store(); var was_ := FileAccess.get_file_as_string(cfg); m.globe.start(); ok("the old save is kept as it was", was_ != "" and FileAccess.get_file_as_string(cfg + ".before") == was_); var t0 := Time.get_ticks_msec(); await quiet(); print("  the world stands after %d ms, two careers came along" % (Time.get_ticks_msec() - t0)); same("old save")
	var t1 := 0
	for i in int(a[1]):
		round_of(m.career, i % 3 != 2); round_of(m.manager, i % 2 == 0); t0 = Time.get_ticks_msec(); await quiet(); t1 = maxi(t1, Time.get_ticks_msec() - t0); same("round %d" % i)
		if i % 4 == 3: # closed while the world is at it, and opened again
			round_of(m.career, true); m.globe.stop(); var g: Globe = Globe.new(m); g.file = sav; var left: int = g.waits.size(); ok("what was not taken in is still there", left > 0 and g.count == m.globe.count); m.globe = g; g.start(); await quiet(); same("opened again %d" % i); has_("closed")
			var was := var_to_bytes(g.u.pack()); g.u.note({"n": g.count, "what": "round"}); ok("a note counts once", was == var_to_bytes(g.u.pack()))
	var land: int = Globe.now.land.size(); ok("countries with four men: %d of %d" % [land, Nations.ALL.size()], land == Nations.ALL.size()); ok("street clubs", Globe.now.street.size() == 36)
	for i in 6: round_of(m.manager, false) # six at once: each still has its own day
	await quiet(); same("six at once")
	# a cup of nations
	var w: WorldCup = m.world; w.enter("ma", "wq"); var played := 0; for i in 4:
		if w.state != "on": break
		start(w); for k in 3: goal_()
		f.clock = 299.0; f.half = 2; f._end(); f.phase = "done"; w.finish(f.sides[0].score, f.sides[1].score); f.stop(); played += 1
	await quiet(); same("countries"); ok("%d matches between countries, %d in the world" % [played, m.globe.u.abroad.size()], played == m.globe.u.abroad.size()); var caps := 0; for x in m.globe.u.who.values(): caps += x.caps
	ok("caps %d" % caps, caps >= played * 7)
	print("GLOBE %s, %s, the longest wait %d ms, %d KB" % [n_, m.globe.u.date_text(), t1, FileAccess.open(sav, FileAccess.READ).get_length() / 1024]); m.globe.stop(); for p in [cfg, sav, cfg + ".before"]: DirAccess.remove_absolute(p)
	print("GLOBE ", "all right" if bad == 0 else "%d WRONG" % bad); quit(int(bad > 0))
