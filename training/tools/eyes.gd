# -- seed seconds : do they see the ball? How they go for it: a ball nobody has (how long it stays so, how fast the nearest man of each side runs to it while it is more than 1.5 m away), and when a side has lost it (how far the nearest man is from it after one, two and three seconds). Nobody touches the glass.
extends SceneTree
func _init() -> void: go()
func go() -> void:
	var a := OS.get_cmdline_user_args(); seed(int(a[0])); var m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame; m.set_process(false); m.league.file = ""; m.daily.list = []; RenderingServer.render_loop_enabled = false; m.play_friendly(1.0); var f: Fives = m.fives; f.by_itself = a.size() < 3; f._t = Entrance.CINEMA + 0.01; var b: Ball = m.ball
	var n := 0; var run := [[], []]; var slow := [0, 0]; var away := [[], []]; var loose := 0; var longs := []; var had := -1; var since := 0; var lost := -1; var walk := 0; var near := 0; var goals := 0; var gaps := [[], [], []]
	while n < int(a[1]) * 60:
		n += 1; m._idle = 50.0 if f.by_itself else 0.0; m.tick(1.0 / 60.0); if n % 30 == 0: await process_frame
		if a.size() > 2 and f.holder and f.team[f.holder] == 0: f.opening = f.opening and n % 120 > 0; f._play(f.holder)
		if f.clock > Fives.HALF - 5.0: f.clock = 5.0; f.half = 1
		if f.phase == "goal" and f._t > 1.0: f.again = true; f._t = maxf(f._t, 20.0); goals += 1
		if f.phase != "play" or f.opening or b.held: loose = 0; had = -1; continue
		if f.holder and f.has(f.holder):
			if loose: longs.append(loose / 60.0); loose = 0
			var t: int = f.team[f.holder]
			if had >= 0 and t != had: lost = had; since = 0
			had = t
			if lost >= 0 and t == 1 - lost:
				since += 1; if since in [60, 120, 180]: gaps[since / 60 - 1].append(Fives.flat(f._nearest(b.spot, lost).position - b.spot).length())
			for i in 1: # he who is to go to the ball
				var p: Runner = f.sides[1 - t].press; if p == null or p.state != "move" and p.state not in Fives.READY: continue
				var g := Fives.flat(p.position - b.spot).length(); if g > 3.0: run[1 - t].append(p.pace); away[1 - t].append(g)
		elif f.holder == null or not f.holder.touch.coming:
			loose += 1; if loose < 15: continue
			for i in 2:
				var r: Runner = f._nearest(b.spot, i); if r.state not in Fives.READY: continue
				var g := Fives.flat(r.position - b.spot).length(); if g > 1.5 and g < 9.0: near += 1; walk += int(r.pace < 2.5)
	var mid := func(x: Array) -> String: x.sort(); return "%.1f" % x[x.size() / 2] if x else "-"
	print("EYES seed %s: %d s, goals %d | the man who goes to it, more than 3 m away: runs %s / %s m/s, is %s / %s m from it | nearest of those who lost it after 1, 2, 3 s: %s %s %s m | loose balls %d, middle %s s, longest %.1f | near a loose ball but walking: %d%% of %.1f s" % [a[0], n / 60, goals, mid.call(run[0]), mid.call(run[1]), mid.call(away[0]), mid.call(away[1]), mid.call(gaps[0]), mid.call(gaps[1]), mid.call(gaps[2]), longs.size(), mid.call(longs), longs.max() if longs else 0.0, walk * 100 / maxi(near, 1), near / 60.0]); quit()
