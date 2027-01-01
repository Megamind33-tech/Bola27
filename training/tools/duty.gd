# [-- folder] : a man's career beside his country: call-ups, who is left at home, the cups of the summer, by touch and by lot; twenty seasons of it; saved and read again. Pictures if a folder is given (not headless).
extends "res://tools/world.gd"
func go() -> void:
	seed(4); m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame; m.set_process(false); m.short = true; RenderingServer.render_loop_enabled = false
	var l: League = m.league; var c: Career = m.career; var f: Fives = m.fives; l.file = "user://duty_check.cfg"; l.dice.seed = 5; m.daily.list = []; m.show_.wants = 0; c.begin("CHANDA", 4, 3); c.dice.seed = 9; var d := c.duty; d.dice.seed = 3
	ok("nobody has called him", not d.due and d.me == ""); c.open(); tap("COUNTRY"); await shot("choose"); tap("zm"); await shot("chosen"); tap("PLAY"); ok("a country, and its qualifiers: %s" % d.title(), d.me == "zm" and d.kind == "cq" and d.state == "on" and d.teams.size() == 4); await shot("left_out")
	c.finish(1, 0); c.finish(1, 0); c.finish(1, 0); ok("too weak as yet: %d of %d" % [d.worth(), d.asks_for()], not d.due and d.caps == 0 and d.day() == 1)
	c.can = c.can.map(func(v): return v + 12.0); c.finish(2, 0); ok("good enough: called", d.due and d.news == "CALL"); m.menu.pages.tab = "NEXT"; c.open(); ok("told on every page", m.menu.hits.has("COUNTRY_")); await shot("called"); tap("COUNTRY"); await shot("call"); tap("PLAY"); await shot("match")
	tap("KICK OFF"); await shot("lineups"); tap("PLAY"); run(60); await process_frame; run(5); ok("on the court for Zambia, as one man", f.on and f.contest == d and f.one and f.land() == "zm" and m.man.face == c.face and f.named(m.man) == "CHANDA"); ok("eight faces", f.men.all(func(r): return f.men.filter(func(q): return q.face == r.face).size() == 1)); await shot("play")
	var was: Array = c.can.duplicate(); f.half = 2; f.clock = Fives.HALF * 2.0 - 0.05; f.opening = false; f.sides[0].score = 2; f.sides[1].score = 1; f.tally.goals = 1; if f.laws: f.laws.fresh()
	f.phase = "play"; f._drop(); f.ball.put(Vector3(1, 0, 0)); for t in 60 * 9: run(1); if f.phase == "over": break
	ok("full time", f.phase == "over"); run(60 * 8); ok("back on the page of the country; cap %d, goals %d, mark %.1f" % [d.caps, d.goals, d.mark], m.menu.page == "career" and m.menu.pages.tab == "COUNTRY" and d.caps == 1 and d.goals == 1 and not d.due and c.can != was); await shot("after")
	l.store(); var e := Career.new(m); ok("saved and read again", e.duty.me == "zm" and e.duty.caps == 1 and e.duty.teams == d.teams and e.duty.played == d.played and e.duty.due == d.due)
	var seen := {}; var cups := 0; var called := 0; var left := 0
	for n in 24 * 12:
		if d.due:
			called += 1; seen[d.kind] = seen.get(d.kind, 0) + 1; if d.state != "on": ok("called to nothing", false); break
			var a: int = l.dice.randi() % 4 + 1; var b: int = l.dice.randi() % 3; if not d.grouped() and a == b: a += 1
			if l.dice.randf() < 0.9: d.rated({"goals": 1, "assists": 0, "shots": 3, "passes": 10, "won": 12, "lost": 8}, [1, 1, 1, 1, 1], a, b, 1.0, 1.3); d.finish(a, b); cups += int(d.state == "won")
			else: left += 1
		if c.ended:
			if not d.due or l.dice.randf() < 0.1: c.stay()
		elif c.plays_(): c.played({"goals": 1, "assists": 1, "shots": 3, "passes": 10, "won": 12, "lost": 8}, [1, 1, 1, 1, 1], 2, 1, 1.0, 1.0); c.finish(2, 1)
		else: c.sit_out()
		if d.due and d.rival() <= 0: ok("against himself", false)
	ok("seasons %d: called %d times %s, cups won %d, caps %d" % [c.season, called, seen, cups, d.caps], seen.size() == 5 and d.caps > 20)
	c.ended = true; d.enter("zm", "world"); d.due = true; l.fresh_cup = []; c.open(); tap("COUNTRY"); await shot("world"); d.finish(3, 0); d.finish(3, 0); d.finish(3, 0); c.open(); tap("COUNTRY"); await shot("tree")
	c.begin("NOVA", 6, 2); ok("another man, another country", c.duty.me == "" and c.duty.caps == 0); DirAccess.remove_absolute(l.file); print("DUTY ", "all right" if bad == 0 else "%d WRONG" % bad); quit()
