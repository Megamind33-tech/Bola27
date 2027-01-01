# the manager: takes a club by touch, changes men, buys and sells, trains, watches a match and gives orders, sends a man on, seasons up and down, saving and broken files. Pictures if a folder is given (not headless).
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
	var l: League = m.league; var u: Manager = m.manager; var f: Fives = m.fives; m.daily.list = []; m.daily.day = Daily.date(); u.dice.seed = 5; l.dice.seed = 5; l.file = "user://manager_check.cfg"
	m.go_home(); run(5); fits(); await shot("home"); tap("MANAGER"); ok("no club yet", m.menu.page == "manager" and m.menu.hits.has("BEGIN")); tap("club 2"); tap("NEXT NAME"); await shot("hired"); tap("BEGIN"); ok("he has a club: %s, %s, %d coins, skill %d" % [u.name_, u.own(), u.money, u.team_skill()], u.on and u.club == 2 and u.squad.size() == 8)
	var fs := u.squad.map(func(q): return q.face); ok("eight different men", fs.all(func(k): return fs.count(k) == 1)); fits(); await shot("team")
	var was := u.plays.duplicate(); var sub: Dictionary = u.squad.filter(func(q): return q.face not in u.plays and q.spot > 0)[0]; tap("man %d" % was[3]); await shot("man"); tap("man %d" % sub.face); ok("two touches: another one starts", u.plays[3] == sub.face)
	tap("man %d" % u.plays[0]); tap("man %d" % u.plays[2]); ok("no outfield man in goal: %s" % m.menu._told, u.of(u.plays[0]).spot == 0 and m.menu._told != "")
	tap("ATTACK"); ok("he wants them to attack", u.plan.style == 2); tap("PRESS HIGH"); tap("SHORT"); tap("WORK"); ok("his plan stands", u.plan == {"style": 2, "press": 2, "ball": 0} and u.work == 1)
	tap("MARKET"); await shot("market"); var q: Dictionary = u.market[1]; u.money = 0; tap("buy %d" % q.face); await shot("buy"); tap("DEAL"); ok("no money, no man: %s" % m.menu._told, u.squad.size() == 8 and m.menu._told != ""); u.money = 500; tap("DEAL"); ok("bought for %d" % Manager.price(q), u.squad.size() == 9 and u.money == 500 - Manager.price(q)); var had := u.money
	tap("sell %d" % sub.face); tap("DEAL"); ok("sold, and somebody else starts", u.squad.size() == 8 and u.money > had and sub.face not in u.plays and u.plays.size() == 4); tap("TABLE"); await shot("table"); tap("TEAM")
	# a match from the line
	tap("PLAY"); ok("face to face", m.menu.page == "match"); await shot("match"); tap("KICK OFF"); await shot("lineups"); tap("PLAY"); run(150); ok("the game plays both sides", f.on and f.watched and f.contest == u and m._which() == 9 and range(4).all(func(i): return f.sides[0].men[i].face == u.plays[i])); var all_ := f.men.map(func(r): return r.face); ok("eight different faces on the court", all_.all(func(k): return all_.count(k) == 1))
	var ours := 0; var moved := 0.0; var at: Vector3 = f.sides[0].men[3].position; for i in 60 * 30: run(1); ours += int(f.holder != null and f.team[f.holder] == 0); moved = maxf(moved, at.distance_to(f.sides[0].men[3].position))
	ok("his men play by themselves (the ball %d%% of the time, %d passes)" % [ours / 18, f.stats.passes[0]], ours > 200 and moved > 5.0 and f.stats.passes[0] > 1); ok("and they tire", u.of(u.plays[2]).fresh < 0.99)
	for i in 600: run(1); if f.phase == "play" and m.hud.bench.visible: break
	await shot("watch"); var p0: int = u.plan.style; _at("style"); ok("an order from the line counts at once", u.plan.style == (p0 + 1) % 3 and f.sides[0].plan.style == u.plan.style); _at("quick"); ok("twice as fast", m.hud.quick == 2.0); _at("quick"); _at("quick"); _at("men"); ok("the play stands while he changes a man", m.menu.page == "bench"); await shot("bench")
	var out: int = u.plays[2]; var in_: int = u.squad.filter(func(k): return k.face not in u.plays and k.spot > 0)[0].face; tap("man %d" % in_); tap("man %d" % out); tap("GO ON"); run(5); ok("not yet: the play goes on", not m.menu.visible and f.sides[0].men[2].face == out); f.kickoff(1); run(5); ok("at the next kick-off he is there", f.sides[0].men[2].face == in_)
	var k_: Keeper = f.sides[0].keeper; u.put(out, 2); f._drop(); f.opening = false; f.phase = "play"; f.waits = false; f.ball.put(k_.me.position + Vector3(4.0, 0, 0)); f.ball.vel = Vector3(-3.0, 0, 0); var took := -1; for i in 60 * 40: run(1); if f.sides[0].men[2].face == out: took = i; break
	ok("or when play stops, after %.1f s" % (took / 60.0), took >= 0 and not u.waits)
	m.hud.quick = 1.0; f.half = 2; f.clock = 299.9; f.sides[0].score = 2; f.sides[1].score = 1; f.opening = false; f._drop(); f.ball.put(Vector3(1, 0, 0)); for i in 60 * 9: run(1); if f.phase == "over": break
	run(60 * 8); ok("counted: %s" % u.said, m.menu.page == "manager" and u.round_ == 1 and u.rows[0][0] == 1 and u.all.won == 1); await shot("after"); var u2 := Manager.new(m); ok("saved and read again", u2.on and u2.own() == u.own() and u2.squad.size() == u.squad.size() and u2.plays == u.plays and u2.money == u.money and u2.plan == u.plan)
	tap("AT ONCE"); ok("the result at once: %s" % u.said, u.round_ == 2); while not u.ended: u.lot()
	u.open(); tap("SEASON"); await shot("board"); tap("STAY" if m.menu.hits.has("STAY") else "TAKE 1"); ok("next season: %s" % u.said, u.season == 2 and u.round_ == 0 and not u.ended)
	# careers on the bench: one who keeps his men fresh and buys well, one who does nothing
	for kind in ["careful", "idle"]:
		var ends := []
		for n in 6:
			u.dice.seed = n; l.dice.seed = n; u.begin("COACH REY", n % 5); var gone := 0
			for y in 10:
				while not u.ended:
					if kind == "careful":
						u._best(); var w: Array = u.market.duplicate(); w.sort_custom(func(a, b): return Manager.worth(a) > Manager.worth(b))
						for k in w:
							var same := u.squad.filter(func(v): return v.spot == k.spot); same.sort_custom(func(a, b): return Manager.worth(a) < Manager.worth(b)); if same and Manager.worth(k) > Manager.worth(same[-1]) and u.money + u.back_for(same[0]) >= Manager.price(k): u.sell(same[0].face); u.buy(k.face)
						u._best()
					u.lot()
				gone += int(u.gone); u.sign_(-1 if not u.gone and u.offers.is_empty() else 0)
			ends.append([u.division, u.all.titles, gone, u.money, u.team_skill()])
		print("       %s, ten seasons: [division, titles, sacked, coins, skill] %s" % [kind, ends]); ok("%s: the squads stay whole" % kind, u.squad.size() >= 6 and u.squad.all(Manager._sound))
	# broken files
	u.begin("COACH REY", 1); var c := ConfigFile.new(); var bad_ := {"plays": [1, 2], "squad": [], "money": -4, "division": 9, "rows": 3, "home": ["X"], "plan": {}}
	for k in bad_: l.store(); c = ConfigFile.new(); c.load(l.file); c.set_value("manager", k, bad_[k]); c.save(l.file); var u3 := Manager.new(m); ok("a broken %s is not read" % k, not u3.on)
	l.store(); DirAccess.remove_absolute("user://manager_check.cfg"); print("MANAGER " + ("all right" if bad == 0 else "WRONG %d" % bad)); quit()
func _at(k: String) -> void:
	var p: Vector2 = (m.hud._bench[k] as Control).get_global_rect().get_center()
	for down in [true, false]: var e := InputEventScreenTouch.new(); e.index = 3; e.pressed = down; e.position = p; m._input(e)
