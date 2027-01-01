# -- seed seconds level rules : how tired they are at the end, who is hurt, booked, sent off and changed. The game plays both sides.
extends SceneTree
func _init() -> void: go()
func go() -> void:
	var a := OS.get_cmdline_user_args(); seed(int(a[0])); var m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame; m.set_process(false); m.league.file = ""; m.rules = a[3] if a.size() > 3 else "street"; var f: Fives = m.fives
	f.rival = Fives.RIVAL.duplicate(); f.rival.level = float(a[2]); f.start(); f.by_itself = true; m.driven = true; await process_frame; var fast := 0.0; var said := []; var was := 0; var ill := []
	for r in f.men: r.able.brittle *= 1.0
	for t in int(a[1]) * 60:
		m._idle = 0.0; m.tick(1.0 / 60.0); for r in f.men: fast += float(r.mind.pace > 5.4)
		if f.fit.knocks != was: was = f.fit.knocks; said.append("%d:%02d hurt" % [int(f.clock) / 60, int(f.clock) % 60])
		if f.men.size() + (f.laws.sent[0].size() + f.laws.sent[1].size()) / 4 != 8 if f.laws else f.men.size() != 8: ill.append("men %d" % f.men.size())
		for r in f.men: if f.men.any(func(q): return q != r and q.face == r.face): ill.append("two of %d" % r.face)
		if f.phase == "over": break
	print("FIT seed %s clock %d  wind ours %s theirs %s  sprinting %.0f %% of the time, hurt %d, changed %d, fouls %s booked %s waiting %d %s ILL %s" % [a[0], f.clock, f.sides[0].men.map(func(r): return snappedf(r.able.wind, 0.01)), f.sides[1].men.map(func(r): return snappedf(r.able.wind, 0.01)), fast / maxf(f._n * 8.0, 1.0) * 100.0, f.fit.knocks, f.fit.changes, f.fit.fouls.values(), f.fit.cards.values(), f.fit.wait.size(), said, ill.slice(0, 3)]); quit()
