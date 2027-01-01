# -- order seed seconds : a match led by the game under one passing order (0 SHORT, 1 MIXED, 2 DIRECT): how he plays it, and what comes of it
extends SceneTree
func _init() -> void: go()
func go() -> void:
	var a := OS.get_cmdline_user_args(); seed(int(a[1])); var m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame; m.set_process(false)
	var c = m.manager; m.league.file = "user://orders_check.cfg"; m.daily.list = []; m.short = true; c.dice.seed = int(a[1]); m.league.dice.seed = int(a[1]); c.begin("TEST", 2); m.fives.contest = c; m.fives.rival = c.foe(); m.fives.start(); var f = m.fives; if not f.watched: print("NOT WATCHED")
	c.plan.ball = int(a[0]); f.sides[0].plan = c.plan
	var o := {"passes": 0, "lobs": 0, "good": 0, "length": 0.0, "on": 0.0, "held": 0, "ticks": 0, "up": 0.0}; var was = null; var gave = null; var from := Vector3.ZERO; var spells := 0; var prev = null; var high := 0.0
	for t in int(a[2]) * 60:
		m._idle = 0.0; m._process(1.0 / 60.0)
		if f.phase != "play": gave = null; was = null; continue
		o.ticks += 1; var s = f.sides[0]; var h = f.holder; if h and f.team[h] == 0: o.held += 1
		if h and h != prev: if f.team[h] == 0: spells += 1
		if h: prev = h
		var top := -99.0; for r in s.men: if r != s.men[0]: top = maxf(top, r.position.x * s.dir)
		o.up += top
		for r in s.men:
			if r == s.men[0]: continue
			var kicks: bool = r.state == "kick"; if kicks and not r.get_meta("k", false):
				if f.ball.spot.distance_to(r.position) < 2.5: gave = r; from = f.ball.spot; high = 0.0; o.passes += 1
			r.set_meta("k", kicks)
		if gave: high = maxf(high, f.ball.spot.y)
		if gave and h and h != gave and f.has(h):
			o.lobs += int(high > 1.3)
			if f.team[h] == 0: o.good += 1; o.length += Vector2(f.ball.spot.x - from.x, f.ball.spot.z - from.z).length(); o.on += (f.ball.spot.x - from.x) * s.dir
			gave = null
	var n := maxf(o.good, 1); print("ORDER %s to a mate %d, metres each %.1f, forward %.1f, ball ours %.0f %%, seconds a spell %.2f, furthest man %.1f, score %d:%d  %s" % [a[0], o.good, o.length / n, o.on / n, 100.0 * o.held / maxf(o.ticks, 1), o.held / 60.0 / maxf(spells, 1), o.up / maxf(o.ticks, 1), f.sides[0].score, f.sides[1].score, o]); quit()
