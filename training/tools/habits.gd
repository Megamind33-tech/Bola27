# -- habit seconds seed [level] : how the others play with one habit ("" none), both sides led by the game. What a habit should change is counted for side 1.
extends SceneTree
func _init() -> void: _go()
func _go() -> void:
	var a := OS.get_cmdline_user_args(); seed(int(a[2])); var m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame; m.set_process(false); var f: Fives = m.fives
	f.rival = Fives.RIVAL.duplicate(); f.rival.level = float(a[3]) if a.size() > 3 else 0.8; f.rival.star = 3; var h := a[0] if a[0] != "none" else ""; f.rival.habit = h; var plan := {"style": 1, "press": 1, "ball": 1}; var i := 0
	for k in plan:
		if h and Clubs.HABITS[h][2][i] >= 0: plan[k] = Clubs.HABITS[h][2][i]
		i += 1
	f.rival.plan = plan; f.start(); await process_frame; f.by_itself = true; m.driven = false
	var o := {"have": 0, "wide": 0, "star": 0, "back": 0, "passes": 0, "slides": 0, "far": 0, "shots": 0, "deep": 0.0, "quick": 0, "won": 0, "near": 0.0, "nears": 0, "fast": [], "went": 0}; var lastk: Runner = null; var before: Runner = null; var had := -1; var at := 0; var slid := false; var shots := 0; var two: Array = []
	for t in int(float(a[1]) * 60):
		m._idle = 90.0; m.tick(1.0 / 60.0); if f.phase != "play": had = -1; continue
		var s: Fives.Five = f.sides[1]; var b: Vector3 = f.ball.spot; var now: int = f.team[f.holder] if f.holder else -1
		if now == 1:
			o.have += 1; o.wide += int(absf(b.z) > 7.5); o.star += int(f.holder == s.star)
			if f.holder != before:
				if before != null and had == 1:
					o.passes += 1; two.append(before); if two.size() > 1 and two[-2] == f.holder: o.back += 1
				elif had != 1: two.clear()
				before = f.holder
		if now == 0: for r in s.men: if r != s.men[0]: o.deep += r.position.distance_to(s.own.position) / 3.0; 
		if now == 0: o.nears += 1; o.near += s.men.filter(func(r): return r.position.distance_to(b) < 5.0).size()
		if now >= 0 and now != had:
			if had >= 0:
				if now == 0: at = t
				elif t - at < 300: o.quick += 1
				if now == 1: o.won += 1; at = t; o.went = b.x * s.dir
			had = now
		if now == 1 and had == 1 and t - at == 180: o.fast.append(snappedf(b.x * s.dir - o.went, 0.1))
		var sl: bool = s.dc.man != null and String(s.dc.man.state).begins_with("slide"); o.slides += int(sl and not slid); slid = sl
		if f.stats.shots[1] != shots: shots = f.stats.shots[1]; o.shots += 1; o.far += int(Vector2(f._shot.x - s.goal.position.x, f._shot.z).length() > 13.0)
	o.score = [f.sides[0].score, f.sides[1].score]; o.fouls = f.stats.get("fouls", [0, 0]); print("HABIT ", a[0], " ", JSON.stringify(o)); quit()
