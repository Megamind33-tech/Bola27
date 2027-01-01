# [-- folder] : national sides and the world's cup: by touch from the page to the match and back, groups, knock-out, every way out, saving, broken files; every country against every other: eight different faces, shirts that can be told apart. Pictures if a folder is given (not headless).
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
	var l: League = m.league; var u: WorldCup = m.world; var f: Fives = m.fives; u.dice.seed = 5; l.dice.seed = 5; l.file = "user://world_check.cfg"; m.daily.list = []; m.daily.day = Daily.date()
	var poor := []; for a in Nations.ALL: for b in Nations.ALL:
		if a == b: continue
		var x := Nations.faces(a); var q := Nations.side(b, Nations.ALL[a][3], x); var all: Array = x + q.faces; if x.size() != 4 or q.faces.size() != 4 or all.any(func(k): return all.count(k) > 1): poor.append([a, b, all])
		if Club._off(Nations.ALL[a][3], q.shirt) < 0.4: poor.append([a, b, "shirts %.2f" % Club._off(Nations.ALL[a][3], q.shirt)])
	ok("992 meetings: eight faces, shirts apart %s" % [poor.slice(0, 5)], poor.is_empty()); ok("every flag is there", Nations.ALL.keys().all(func(k): return Nations.flag(k) != null))
	m.go_home(); run(5); fits(); await shot("home"); tap("WORLD CUP"); await shot("pick"); tap("ma"); tap("jp"); tap("PLAY"); ok("in: sixteen, he is number 0", u.state == "on" and u.teams.size() == 16 and u.teams[0] == "jp" and u.teams.all(func(k): return u.teams.count(k) == 1)); await shot("groups")
	tap("LEAVE"); ok("leaving: asked first", u.state == "on"); tap("LEAVE"); ok("then out of it", u.state != "on"); u.enter("jp"); m.menu.open("world")
	tap("PLAY"); ok("face to face: " + u.name_of(u.rival()), m.menu.page == "match"); tap("FUTSAL RULES"); await shot("match"); tap("KICK OFF"); await shot("lineups"); tap("PLAY"); run(100); ok("the match is on, by the laws", f.on and f.contest == u and m._which() == 8 and f.name_ == "JAPAN" and f.laws != null); var fs := Nations.faces("jp"); ok("his own men are Japan's", range(4).all(func(i): return f.sides[0].men[i].face == fs[i])); ok("theirs are the others'", range(4).all(func(i): return f.sides[1].men[i].face == f.rival.faces[i]))
	await process_frame; await process_frame; run(5); await shot("play"); ok("names: %s, %s" % [f.named(f.sides[0].men[3]), f.named(f.sides[1].men[3])], f.named(f.sides[0].men[3]) == "DAIKI"); var grown: Dictionary = m.club.grown.duplicate(true); f.half = 2; f.clock = 299.95; f.opening = false; f.sides[0].score = 1; f.sides[1].score = 1; f.did = {4: [1.0, 1.0, 1.0, 1.0, 1.0]}; f.laws.fresh(); f.phase = "play"; f._drop(); f.ball.put(Vector3(1, 0, 0))
	for t in 60 * 9: run(1); if f.phase == "over": break
	ok("a draw stands in the groups", f.phase == "over" and not f.golden); ok("his club learns nothing from it", m.club.grown == grown); run(60 * 7); ok("back on the page: %s" % u.said.replace("\n", " / "), m.menu.page == "world" and u.day() == 1 and l.stars == 1 and u.table(0).any(func(r): return r[0] == 0 and r[1] == 1)); await shot("day2")
	var u2 := WorldCup.new(m); ok("saved and read again", u2.teams == u.teams and u2.played == u.played and u2.me == "jp" and u2.state == "on")
	u.finish(3, 0); u.finish(2, 0); ok("through the groups: %s" % u.said.replace("\n", " / "), u.state == "on" and u.ties.size() == 1 and u.ties[0][0][0] == 0 and u.ties[0].size() == 4); u.open(); await shot("tree"); var who := []; for t in u.ties[0]: who += [t[0], t[1]]
	ok("eight different ones", who.size() == 8 and who.all(func(q): return who.count(q) == 1)); m.play_contest(u); f.half = 2; f.clock = 299.95; f.opening = false; f.sides[0].score = 1; f.sides[1].score = 1; f._drop(); f.ball.put(Vector3(1, 0, 0))
	for t in 60 * 9: run(1); if f.phase != "play": break
	ok("level in a quarter-final: golden goal", f.golden); f.stop(); u.finish(2, 1); ok("semi-final", u.stage() == 2 and u.when_() == "SEMI-FINAL"); u.finish(1, 0); ok("final", u.stage() == 3); u.finish(1, 0); ok("won: %d stars" % l.stars, u.state == "won" and u.won == {"jp": 1} and u.champion() == 0 and l.stars == 1 + 2 + 2 + 4 + 6 + 20); u.open(); await shot("won"); tap("PLAY"); ok("a new one", u.state == "")
	for n in 300: # any way it can go
		var k: String = Nations.ALL.keys()[n % 32]; u.enter(k); var steps := 0
		while u.state == "on" and steps < 9:
			var r := u.rival(); if r == 0 or r < 0 or r > 15: ok("he meets himself", false); break
			if u.grouped() and r > 3: ok("not of his group", false); break
			var a := u.dice.randi() % 4; var b := u.dice.randi() % 4; if not u.grouped() and a == b: a += 1
			u.finish(a, b); steps += 1
		if u.state == "on" or u.champion() < 0 or (u.champion() == 0) != (u.state == "won") or u.played.size() != 24 or u.ties.size() != 3: ok("ended badly: %s %s" % [u.state, u.ties], false)
		var u3 := WorldCup.new(m); if u3.ties != u.ties or u3.state != u.state: ok("not read back: %s" % u.state, false)
	var champs := {}; for n in 200: u.enter("ke"); u.finish(0, 9); u.finish(0, 9); u.finish(0, 9); var c := u.name_of(u.champion()); champs[c] = champs.get(c, 0) + 1
	print("       who wins 200 of them: ", champs); u.leave(); u.enter("br"); u.finish(0, 5); u.finish(0, 5); u.finish(0, 5); u.open(); fits(); await shot("out"); ok("out in the groups", u.state == "out")
	u.leave(); m.menu.contest = null; m.menu.open("match"); tap("YOU ARE"); await shot("lands"); tap("zm"); tap("AGAINST"); ok("not against himself", not m.menu.hits.has("zm")); tap("br"); await shot("friendly"); ok("Zambia against Brazil", m.land == "zm" and m.guest == "br"); tap("KICK OFF"); await shot("lineups2"); tap("PLAY"); run(60); await process_frame; await process_frame; await shot("friendly_play"); ok("a friendly of countries", f.on and f.contest == null and f.name_ == "ZAMBIA" and f.rival.name == "BRAZIL")
	m.go_home(); m.menu.open("match"); tap("YOU ARE"); tap("CLUB"); tap("AGAINST"); tap("CLUB"); tap("STREET RULES"); tap("KICK OFF"); tap("PLAY"); run(5); ok("and back to his club and RED", f.name_ == League.YOU and f.rival.name == "RED CLAY" and range(4).all(func(i): return f.sides[1].men[i].face == f.rival.faces[i] and f.sides[0].men[i].face == m.club.plays[i]) and f.laws == null)
	for t in ["[world]\nme=\"jp\"\nteams=[\"jp\"]\nstate=\"on\"\n", "[world]\nme=7\nteams=3\nplayed=\"x\"\nties=[[1]]\nstate=\"on\"\nwon=[1]\n", "[world]\nme=\"xx\"\nstate=\"won\"\nwon={\"xx\":1}\n"]: var w := FileAccess.open(l.file, FileAccess.WRITE); w.store_string(t); w.close(); var b := WorldCup.new(m); ok("a broken file does no harm", b.state == "" and b.me == "")
	DirAccess.remove_absolute(l.file); print("WORLD ", "all right" if bad == 0 else "%d WRONG" % bad); quit()
