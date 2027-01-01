# the career: made by touch, a match in his place, the bench, marks, seasons, offers from the street to the professionals, saving and broken files. Pictures if a folder is given (not headless).
extends SceneTree
var m
var bad := 0
func _init() -> void: go()
func ok(what: String, yes: bool) -> void: print(("fine   " if yes else "WRONG  ") + what); bad += int(not yes)
func tap(k: String) -> void:
	if not m.menu.hits.has(k): ok("no %s on %s" % [k, m.menu.page], false); return
	var p: Vector2 = m.menu.at(k)
	for down in [true, false]: var e := InputEventScreenTouch.new(); e.index = 3; e.pressed = down; e.position = p; m._input(e)
	fits()
func fits() -> void:
	var s: Rect2 = m.get_viewport().get_visible_rect(); var all: Array = m.menu.hits.keys()
	for a in all.size():
		var r: Rect2 = (m.menu.hits[all[a]][0] as Control).get_global_rect(); if not s.encloses(r): ok("%s is outside, page %s" % [all[a], m.menu.page], false)
		for b in range(a + 1, all.size()): if r.grow(-1).intersects((m.menu.hits[all[b]][0] as Control).get_global_rect()): ok("%s lies on %s, page %s" % [all[a], all[b], m.menu.page], false)
func shot(n: String) -> void:
	var a := OS.get_cmdline_user_args(); if a.is_empty(): return
	for i in 80: await process_frame # what moves in has arrived
	RenderingServer.render_loop_enabled = true; await process_frame; await process_frame; await RenderingServer.frame_post_draw; root.get_texture().get_image().save_jpg("%s/%s.jpg" % [a[0], n], 0.92); RenderingServer.render_loop_enabled = false
func run(n: int) -> void: for t in n: m._idle = 0.0; m._process(1.0 / 60.0)
func go() -> void:
	seed(4); m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame; m.set_process(false); m.short = true; RenderingServer.render_loop_enabled = false # needs --fixed-fps 60
	var l: League = m.league; var u: Career = m.career; var f: Fives = m.fives; m.daily.list = []; m.daily.day = Daily.date(); u.dice.seed = 5; l.dice.seed = 5; l.file = "user://career_check.cfg"; f.one = false
	m.go_home(); run(5); await shot("home"); tap("CAREER"); ok("no man yet: he is made", m.menu.page == "career" and m.menu.hits.has("BEGIN")); tap("face 6"); tap("DEFENCE"); tap("NEXT NAME"); await shot("made"); tap("BEGIN"); ok("he is there: %s, %d, %s" % [u.name_, u.skill(), u.name_of(0)], u.on and u.face == 6 and u.place == 1 and u.name_ == "TANGO"); await shot("hub")
	ok("six teams, all different", range(6).map(func(i): return u.name_of(i)).all(func(n): return range(6).filter(func(i): return u.name_of(i) == n).size() == 1)); var t := u.four(); ok("his four: %s" % [t.map(func(q): return q[1])], t.size() == 4 and t[1][0] == 6 and range(4).all(func(i): return t.filter(func(q): return q[0] == t[i][0] or q[1] == t[i][1]).size() == 1) and u.four() == t)
	tap("PLAY"); ok("face to face", m.menu.page == "match"); await shot("match"); tap("KICK OFF"); await shot("lineups"); tap("PLAY"); run(150); ok("he is one player, in his place", f.on and f.contest == u and f.one and m._which() == 7 and m.man == f.sides[0].men[1] and m.man.face == 6 and is_equal_approx(m.man.able.of("strength"), 0.76)); run(600); ok("and stays it", m.man == f.sides[0].men[1]); await shot("play"); m.pause(); fits(); await shot("pause"); m.menu.close()
	f._drop(); f.phase = "play"; f.opening = false; f.half = 2; f.clock = 250.0; f.sides[0].score = 1; f.sides[1].score = 0; f.tally = Fives.NONE.duplicate(); f.did = {6: [1.0, 0.5, 1.5, 0.8, 1.2]}; f.tally.passes = 14; f.tally.won = 15; var a: Runner = f.sides[0].men[3]; f._gave = [m.man, a, 249.0]; f.ball.put(Vector3(Fives.L - 2.0, 0, 0.8)); f.ball.vel = Vector3(16, 0, 0); f._kicker = a; f.last = 0; run(30); ok("he set it up", f.tally.assists == 1 and f.tally.goals == 0 and f.sides[0].score == 2); await shot("goal")
	f._t = 99.0
	for q in 60 * 20: run(1); if f.phase == "play": break
	f.clock = 299.95; f.opening = false; f._drop(); f.ball.put(Vector3(1, 0, 0)); for q in 60 * 9: run(1); if f.phase == "over": break
	run(30); await shot("sums"); run(60 * 8); ok("counted: mark %.1f, %s" % [u.mark, u.said.replace("\n", " / ")], m.menu.page == "career" and u.round_ == 1 and u.now.matches == 1 and u.now.assists == 1 and u.mark > 7.0 and u.can[2] > 70.0 and u.rows.all(func(r): return r[0] + r[1] + r[2] == 1)); await shot("after")
	m.go_home(); run(5); ok("a friendly is his own again", not f.one); u.trust = 20.0; u.open(); await shot("bench"); tap("PLAY"); tap("KICK OFF"); tap("PLAY"); run(5); ok("on the bench: he comes on at half time, %d : %d" % [f.sides[0].score, f.sides[1].score], f.half == 2 and f.clock >= 150.0 and f.late); m._start(4); ok("left half way: nothing lost, his club again", u.round_ == 1 and f.contest == null and not f.one and f.shirt() == m.club.shirt()); m.go_home()
	u.trust = 60.0; u.open(); tap("PLAY"); tap("KICK OFF"); tap("PLAY"); run(300); m.pause(); tap("QUIT"); ok("quit: asked first", m.menu.page == "pause" and f.on); tap("QUIT"); ok("then it is lost: %s, round %d, trust %.1f, %s, %s, %s" % [u.said.replace("\n", " "), u.round_, u.trust, m.menu.page, u.rows[0], f.on], not f.on and u.round_ == 2 and m.menu.page == "home" and u.rows[0][2] == 1 and is_equal_approx(u.trust, 48.0)); u.round_ = 1; u.rows[0][2] -= 1
	u.trust = 60.0; u.open(); tap("PLAY"); tap("KICK OFF"); tap("PLAY"); run(300); f.phase = "play"; f.clock = 120.0; f.off = true; f.tally.reds = 1; f.opening = false; run(2); ok("sent off: over for him, %d : %d, mark %.1f" % [f.sides[0].score, f.sides[1].score, u.mark], f.phase == "over" and u.mark < 6.0 and not f.off); m.go_home(); l.store()
	var u2 := Career.new(m)
	ok("saved and read again", u2.on and u2.name_ == u.name_ and u2.can == u.can and u2.rows == u.rows and u2.now.assists == u.now.assists and is_equal_approx(u2.now.marks, u.now.marks) and u2.task == u.task)
	u.begin("KITE", 4, 0); ok("a goalkeeper: four things he can", u.can.size() == 4 and u.place == 0 and u.task in Career.GLOVES); u.open(); fits(); await shot("gloves"); tap("PLAY"); tap("KICK OFF"); tap("PLAY"); run(420); ok("he keeps goal", f.gloved() and m.man == f.sides[0].men[0]); await shot("in goal"); m.go_home(); var u3 := Career.new(m); ok("he is read again", u3.on and u3.place == 0 and u3.can == u.can)
	# whole careers, by marks as a good and as a poor player gets them
	for kind in [["good", {"goals": 1, "assists": 1, "passes": 12, "won": 14, "lost": 7, "shots": 4}, 2, 1], ["middling", {"goals": 0, "assists": 0, "passes": 11, "won": 12, "lost": 7, "shots": 2}, 1, 1], ["poor", {"goals": 0, "assists": 0, "passes": 3, "won": 4, "lost": 10, "shots": 0}, 0, 2]]:
		u.begin("KITE", 4, 3); var way := []
		for y in 12:
			for k in 5: u.played(kind[1], [1.0, 0.8, 1.5, 1.8, 3.5], kind[2], kind[3], 1.0 if u.starts() else 0.5, u.level(u.rival())); u.finish(kind[2], kind[3])
			ok("season over", u.ended and u.offers.size() >= 1); if y == 0: u.open(); fits(); await shot("offers " + kind[0])
			way.append("%d%s" % [u.division + 1, "" if u.kept() else "-"]); var best := -1
			for n in u.offers.size(): if u.offers[n][0] > u.division or not u.kept(): best = n
			u.sign_(best); if u.ended: ok("no way on", false); break
		print("       %s: divisions %s, skill %d, mean mark %.1f, titles %d" % [kind[0], way, u.skill(), u.mean(u.all), u.all.titles])
		if kind[0] == "good": ok("he becomes a professional", u.division == 3 and u.all.get("pro", false)); ok("nobody past the top", u.can.all(func(v): return v <= Career.TOP)); u.open(); await shot("pro")
		if kind[0] == "poor": ok("he never does", u.division <= 1)
	tap("NEW CAREER"); ok("asked twice", u.on); tap("NEW CAREER"); ok("a new one", not u.on and m.menu.hits.has("BEGIN"))
	for bad_ in ["on=true", "on=true\nname_=\"X\"\nface=99\nplace=7", "can=[1]\nrows=3"]: var w := FileAccess.open(l.file, FileAccess.WRITE); w.store_string("[career]\n" + bad_ + "\n"); w.close(); ok("a broken file: no career", not Career.new(m).on)
	DirAccess.remove_absolute(l.file); print("CAREER ", "all right" if bad == 0 else "%d WRONG" % bad); quit()
