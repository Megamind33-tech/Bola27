# the cups and the men who grow: by touch from the page to the match and back, won and lost, the golden goal without an end, saving, broken files, the limits of what a man can learn. Pictures if a folder is given (not headless).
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
	var l: League = m.league; var u: Cup = m.cup; var f: Fives = m.fives; var c: Club = m.club; m.daily.list = []; m.daily.day = Daily.date(); u.dice.seed = 5; l.dice.seed = 5; l.file = "user://cup_check.cfg"
	m.go_home(); run(5); await shot("home"); tap("CUP"); ok("the page", m.menu.page == "cup"); await shot("cups"); ok("only the first is open", m.menu.hits.has("ENTER 1") and not m.menu.hits.has("ENTER 2")); u.enter(2); ok("no way into a closed one", u.state == "")
	tap("ENTER 1"); ok("in: seven others, all different", u.state == "on" and u.teams.size() == 7 and range(7).all(func(i): return u.teams.count(u.teams[i]) == 1)); await shot("tree"); var lev := u.level(u.rival())
	tap("PLAY"); ok("face to face: " + u.name_of(u.rival()), m.menu.page == "match"); await shot("match"); tap("WHOLE TEAM"); tap("KICK OFF"); await shot("lineups"); tap("PLAY"); run(200); ok("the match is on", f.on and f.contest == u and m._which() == 6 and f.rival.name == u.name_of(u.rival()) and is_equal_approx(f.rival.level, lev))
	m.pause(); ok("PAUSE in a cup: no starting again", m.menu.page == "pause" and not m.menu.hits.has("START AGAIN")); fits(); tap("RESUME"); run(5)
	m._start(4); ok("left half way: nothing lost", u.state == "on" and u.ties[-1][0][2] < 0); u.open(); tap("PLAY"); tap("KICK OFF"); tap("PLAY"); f.phase = "play"; f.half = 2; f.clock = 299.95; f.opening = false; f.sides[0].score = 1; f.sides[1].score = 1; f.ball.put(Vector3(1, 0, 0))
	for t in 60 * 9: run(1); if f.phase != "play": break
	ok("level: golden goal", f.golden and f.phase == "golden"); run(200); f.clock = 299.0 + 900.0; run(120); ok("and it never ends without one", f.phase == "play" or f.phase == "goal"); f.opening = false; f._drop(); f.did = {4: [1.0, 1.0, 3.0, 1.0, 1.0], 10: [0.0, 9.0, 0.0, 0.0, 0.0]}; f.ball.put(Vector3(18, 0, 0.8)); f.ball.vel = Vector3(16, 0, 0); f._kicker = f.sides[0].men[3]; f.last = 0
	for t in 60 * 25: run(1); if f.phase == "over": break
	run(30); await shot("sums"); ok("learnt: %s" % [c.learnt], f.phase == "over" and c.learnt.size() >= 2 and c.learnt.all(func(q): return q[2] <= Club.A_MATCH)); run(60 * 7); ok("through, back on the page: %s" % u.said.replace("\n", " / "), m.menu.page == "cup" and u.stage() == 1 and u.state == "on" and l.stars == 2); ok("nobody of the other ties is level", u.ties[0].all(func(t): return t[2] != t[3])); ok("the others get harder", u.level(1) > Cup.CUPS[0][1] + 0.02); await shot("through")
	var u2 := Cup.new(m); ok("saved and read again", u2.ties == u.ties and u2.teams == u.teams and u2.state == "on"); var c2 := Club.new(l); ok("what they learnt too", c2.can(4) == c.can(4) and c2.can(4) != Club.MEN[4][2])
	m.play_contest(u); ok("he plays better: %.2f" % f.sides[0].men[3].able.of("finishing"), is_equal_approx(f.sides[0].men[3].able.of("finishing"), c.can(10)[1] / 100.0)); f.stop(); u.finish(2, 0); u.finish(1, 0); ok("won: 2 + 3 + 5 stars", u.state == "won" and l.stars == 10 and u.won[0] == 1); u.finish(4, 0); ok("nothing after the final", l.stars == 10); u.open(); await shot("won"); tap("PLAY"); ok("all cups again, the second is open", u.state == "" and m.menu.hits.has("ENTER 2")); await shot("cups2")
	tap("ENTER 2"); u.finish(0, 1); ok("out, and the others play it to the end", u.state == "out" and u.ties.size() == 3 and u.ties[2][0][2] >= 0 and u.ties[2][0][2] != u.ties[2][0][3] and l.stars == 10); u.open(); await shot("out"); tap("PLAY"); ok("he may try again", u.state == "" and u.open_(1))
	for i in 4: # every cup from end to end
		u.won = [1, 1, 1, 1]; u.enter(i); var way := []
		for k in 3: way.append(snappedf(u.level(u.rival()), 0.01)); u.finish(1, 0)
		ok("%s: %s" % [Cup.CUPS[i][0], way], u.state == "won" and way[2] > way[0]); u.leave()
	# growing
	c.grown = {}; var many := [{}, {}]
	for n in 60:
		c.learn({4: [0.6, 1.0, 1.6, 0.6, 1.5]}, 1.2)
		if n in [0, 9, 29]: print("       after %d matches: %s" % [n + 1, c.can(4)])
	ok("nobody goes past his limit: %s" % [c.can(4)], range(5).all(func(i): return c.can(4)[i] == Club.MEN[4][2][i] + c.room(4, i) and c.can(4)[i] <= Club.BEST)); m.menu.tab = "SQUAD"; m.menu.chosen = 4; c.grown = {4: [1.3, 2.7, 4.2, 0.6, 3.1]}; m.menu.open("club"); await shot("man"); c.learn({99: [9.0], 21: [9.0, 0.0, 0.0, 0.0, 0.0]}, 1.0); ok("nobody else learns", not c.grown.has(99) and not c.grown.has(21)); l.stars = 99; c.buy(18); c.pick(18); c.sell(4); ok("a man sold is forgotten", not c.grown.has(4))
	var w := FileAccess.open(l.file, FileAccess.WRITE); w.store_string("[cup]\ncup=2\nstate=\"on\"\nteams=[[0,1],[9,9]]\nties=[[1]]\nwon=[1,\"x\"]\n[club]\nsquad=[0,2,4,10]\nplays=[0,2,4,10]\ngrown={4:[1.0,\"x\"],2:[99.0,1.0,1.0,1.0,1.0],7:[1.0,1.0,1.0,1.0,1.0]}\n"); w.close(); var b := Cup.new(m); var d := Club.new(l); ok("a broken file: no cup, no false growth", b.state == "" and b.won == [0, 0, 0, 0] and not d.grown.has(4) and not d.grown.has(7) and d.can(2)[0] == 90)
	DirAccess.remove_absolute(l.file); print("CUP ", "all right" if bad == 0 else "%d WRONG" % bad); quit()
