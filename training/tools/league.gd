# the league: the fixtures, a real match by touch from the page and back to it, saving, a broken file, up and down. Pictures if a folder is given (not headless).
extends SceneTree
var m
var bad := 0
func _init() -> void: go()
func ok(what: String, yes: bool) -> void: print(("fine   " if yes else "WRONG  ") + what); bad += int(not yes)
func tap(k: String) -> void:
	for down in [true, false]: var e := InputEventScreenTouch.new(); e.index = 3; e.pressed = down; e.position = m.menu.at(k) if down else Vector2.ZERO; m._input(e)
func shot(n: String) -> void:
	var a := OS.get_cmdline_user_args(); if a.is_empty(): return
	for i in 80: await process_frame # what moves in has arrived
	RenderingServer.render_loop_enabled = true; await process_frame; await RenderingServer.frame_post_draw; root.get_texture().get_image().save_jpg("%s/%s.jpg" % [a[0], n], 0.92); RenderingServer.render_loop_enabled = false
func go() -> void:
	seed(4); m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame; m.set_process(false); m.short = true; RenderingServer.render_loop_enabled = false; var l: League = m.league; var f: Fives = m.fives; m.daily.list = []; m.daily.day = Daily.date(); l.dice.seed = 9; l.file = "user://league_check.cfg"; if FileAccess.file_exists(l.file): DirAccess.remove_absolute(l.file)
	var met := {}
	for r in 5:
		var seen := {}
		for p in l.pairs(r): met["%d-%d" % [mini(p[0], p[1]), maxi(p[0], p[1])]] = 1; seen[p[0]] = 1; seen[p[1]] = 1
		ok("round %d: everybody plays, he first" % (r + 1), seen.size() == 6 and l.pairs(r)[0][0] == 0)
	ok("everybody meets everybody once", met.size() == 15); m._start(5); var on := func(): tap("PLAY"); tap("KICK OFF"); ok("the line-ups", m.menu.page == "lineups"); tap("PLAY")
	ok("LEAGUE opens the page", (m.menu.page == "league")); await shot("page")
	tap("PLAY"); tap("ONE PLAYER"); ok("one player", l.one); m.menu.open("league"); on.call(); await process_frame; ok("the match is on, he is one player", f.on and f.contest and f.one and not (m.menu.page == "league") and m._which() == 5); ok("the other team has its name", f.board != null and f.rival.name == l.name_of(l.rival()))
	for t in 240: m._idle = 0.0; m._process(1.0 / 60.0)
	await shot("match"); ok("on the board: " + f.board.text, f.board.text.contains(f.rival.name))
	m._start(4); f.name_ = "BLUE"; ok("left half way: nothing is counted", l.round_ == 0 and not f.contest and f.on and f.rival.name == "RED CLAY"); m._start(5); on.call(); f.sides[0].score = 3; f.half = 2; f.clock = 299.9; f.opening = false; f.ball.put(Vector3(1, 0, 0))
	for t in 60 * 12: m._idle = 0.0; m._process(1.0 / 60.0); if (m.menu.page == "league"): break
	ok("full time: back to the page", (m.menu.page == "league") and f.phase == "done"); ok("counted: %s, stars %d" % [l.rows[0], l.stars], l.round_ == 1 and l.stars == 5 and l.rows[0][0] == 1 and l.rows.all(func(r): return r[0] + r[1] + r[2] == 1)); await shot("after")
	var again := League.new(m); again.file = l.file; again.fetch(); ok("saved and read again", again.rows == l.rows and again.stars == l.stars and again.round_ == 1 and again.one)
	var c: Club = m.club; l.stars = 40; c.send(); ok("the scout goes", c.away and l.stars == 38); ok("buys", c.buy(18) != "" and 18 in c.squad and l.stars == 38 - c.price(18)); c.pick(18); ok("cannot sell who plays", c.sell(18) == "HE IS IN THE TEAM"); ok("sells the other", c.sell(4) != "" and 4 not in c.squad); ok("not twice", c.buy(18) == ""); var was := l.stars; c.cut(14); c.shoe("RED"); c.emblem.sign = 15; League.YOU = "IRON XI"; c.store(); ok("shirt and boots", c.design.design == 14 and l.stars == was - 7); l.stars = 0; ok("no stars, no man", c.buy(14) == "NOT ENOUGH STARS" and 14 not in c.squad)
	League.YOU = "BOLA 27"; var d := Club.new(l); ok("his design is saved", League.YOU == "IRON XI" and d.emblem.sign == 15 and d.has_cut(14)); League.YOU = "BOLA 27"; ok("the club is saved: %s" % [d.plays], d.plays == c.plays and d.squad == c.squad and d.design.design == 14 and d.away)
	for k in 4: l.finish(2, 0)
	ok("the scout is back with somebody", not c.away and c.found.size() == 1 and c.found[0] in c.market())
	m._start(5); m.menu.contest = null; m.play_friendly(0.5); ok("he plays: %d" % f.sides[0].men[2].face, f.sides[0].men[2].face == 18 and is_equal_approx(f.sides[0].men[2].able.of("control"), 0.95)); l.open()
	ok("five wins: first, up", l.ended == "UP" and l.order()[0] == 0 and l.titles == 1); l.open(); await shot("end"); l.finish(9, 0); ok("no sixth match", l.round_ == 5); tap("PLAY"); ok("next season, a division up", l.division == 1 and l.round_ == 0 and l.season == 2 and (m.menu.page == "league"))
	l.finish(0, 6); var foe: String = l.sore[0] if l.sore else ""; ok("%s beat him" % foe, l.sore.size() == 1); l.round_ -= 1; var had := l.stars; l.finish(2, 1); ok("revenge: 2 stars more", l.stars == had + 5 and l.sore.is_empty() and l.said.begins_with("REVENGE")); l._fresh(); l.stars = 0; ok("something to go for: " + m.club.next_(), m.club.next_() != "")
	m.play_friendly(0.5); var end := func() -> void:
		f.opening = false; f.ball.put(Vector3(1, 0, 0))
		for t in 60 * 9: m._idle = 0.0; m._process(1.0 / 60.0); if f.phase != "play" and f.phase != "goal": break
	f.half = 2; f.clock = 299.95; f.sides[0].score = 1; f.sides[1].score = 1; end.call(); ok("level: golden goal", f.golden and f.phase == "golden"); await shot("golden")
	for t in 200: m._process(1.0 / 60.0)
	ok("they play on", f.phase == "play" and f.board.text.contains("GOLD")); f.opening = false; f._drop(); f.ball.put(Vector3(18, 0, 0.8)); f.ball.vel = Vector3(16, 0, 0); f._kicker = f.sides[0].men[3]; f.last = 0; var real := 0
	for t in 60 * 25: m._idle = 0.0; m._process(1.0 / 60.0); await process_frame; real += int(f.phase == "goal"); if f.phase == "over": break
	ok("the next goal ends it, %d : %d, %.1f s" % [f.sides[0].score, f.sides[1].score, real / 60.0], f.phase == "over" and f.sides[0].score == 2); l.open()
	l._fresh(); m.play_friendly(0.5); f.contest = l; f.half = 2; f.clock = 299.95; end.call(); ok("in the league a draw stands", not f.golden and f.phase in ["over", "done"]); l._fresh(); l.open()
	for k in 5: l.finish(0, 6)
	ok("five defeats: last, down", l.ended == "DOWN"); l.next_season(); ok("in the first again", l.division == 0)
	var w := FileAccess.open(l.file, FileAccess.WRITE); w.store_string("[league]\nrows=[1,\"x\"]\ndivision=77\n"); w.close(); var b := League.new(m); b.file = l.file; b.fetch(); ok("a broken file: a new league", b.rows.size() == 6 and b.division == 0)
	DirAccess.remove_absolute(l.file); m.menu.close(); m._start(0); await process_frame; ok("back to the drills", not f.on and m.man.visible); print("LEAGUE ", "all right" if bad == 0 else "%d WRONG" % bad); quit()
