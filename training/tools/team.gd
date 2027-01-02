extends SceneTree
## How the sides play as sides, led by the game on both: passes and through balls, where the shots come from and whether a mate stood better, who is left free in front of a goal, two men on one. args: seconds seeds [first seed]
## The chance of a shot: how near, how much of the goal he sees, who stands in the way; only to compare one place with another.
static func chance(f: Fives, p: Vector3, i: int) -> float:
	var g: Vector3 = f.sides[i].goal.position; var d := Fives.flat(g - p).length(); var see := absf(wrapf(atan2(p.z - Goal.W, absf(g.x - p.x) + 0.3) - atan2(p.z + Goal.W, absf(g.x - p.x) + 0.3), -PI, PI))
	return clampf(see * 0.55 * exp(-maxf(d - 5.0, 0.0) * 0.07), 0.0, 0.7) * lerpf(0.25, 1.0, f._open(p, Vector3(g.x, 0, 0), f.sides[1 - i]))
func _init() -> void: go()
func go() -> void:
	var a := OS.get_cmdline_user_args(); var first := int(a[2]) if a.size() > 2 else 1; var t := {"passes": 0, "good": 0, "shots": 0, "goals": 0, "ahead": 0, "free": 0, "def": 0, "pair": 0, "better": 0, "xg": 0.0, "sxg": 0.0, "balls": 0, "lost": 0, "open": 0, "held": 0, "run": 0, "thr": 0, "thrgood": 0, "beh": 0}; var far := []
	for s in range(first, first + int(a[1])):
		seed(s); var m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame; m.set_process(false); m.league.file = ""; RenderingServer.render_loop_enabled = false; m.play_friendly(1.25); var f: Fives = m.fives; f.by_itself = true; f.kickoff(1); var side := -1; var shots := 0; var thr := 0; var good := 0; var wait := 0
		for i in int(float(a[0]) * 60):
			m._idle = 99.0; m._process(1.0 / 60); if i % 20 == 0: await process_frame
			var th: int = f.stats.through[0] + f.stats.through[1] if f.stats.has("through") else 0; var go_: int = f.stats.good[0] + f.stats.good[1]
			if th > thr: wait = 1
			elif go_ > good and wait: t.thrgood += 1; wait = 0
			elif wait == 1 and f._since < 0.05: wait = 2
			elif wait == 2 and f.holder and f.has(f.holder) and f._since > 0.3: wait = 0
			thr = th; good = go_
			if f.phase != "play" or f.opening: shots = f.stats.shots[0] + f.stats.shots[1]; continue
			var now: int = f.stats.shots[0] + f.stats.shots[1]
			if now > shots and f._kicker:
				var k: Runner = f._kicker; var q: int = f.team[k]; var c := chance(f, f._shot, q); t.xg += c; far.append(Fives.flat(f.sides[q].goal.position - f._shot).length()); var b := 0.0
				for r in f.sides[q].men: if r != k and r != f.sides[q].men[0]: b = maxf(b, chance(f, r.position, q) * f._open(f._shot, r.position, f.sides[1 - q]))
				t.better += int(b > c * 1.3)
			shots = now; if f.holder == null or not f.has(f.holder) or i % 6: continue
			var h: int = f.team[f.holder]; if side != h: t.balls += 1; side = h
			t.held += 1; var s0: Fives.Five = f.sides[h]; var s1: Fives.Five = f.sides[1 - h]; var b := f.ball.spot
			for r in s0.men:
				if r == s0.men[0] or r == f.holder: continue
				t.open += int(f._open(b, r.position, s1) > 0.6); t.run += int(r.mind.velocity().x * s0.dir > 3.0 and (r.position.x - b.x) * s0.dir > 1.0)
				if (r.position - s1.own.position).length() < 16.0: # in front of their goal: who is with him?
					t.def += 1; var with := s1.men.filter(func(x): return x != s1.men[0] and Fives.flat(x.position - r.position).length() < 3.2 and Fives.flat(x.position - s1.own.position).length() < Fives.flat(r.position - s1.own.position).length() + 0.5); t.free += int(with.is_empty())
			var near := s1.men.filter(func(x): return x != s1.men[0] and Fives.flat(x.position - b).length() < 2.5); t.pair += int(near.size() > 1)
			t.beh += int(s1.men.filter(func(x): return x != s1.men[0] and Fives.flat(x.position - s1.own.position).length() < Fives.flat(b - s1.own.position).length()).size() >= 2)
		for j in 2: t.goals += f.sides[j].score; t.shots += f.stats.shots[j]; t.passes += f.stats.passes[j]; t.good += f.stats.good[j]; t.thr += f.stats.through[j] if f.stats.has("through") else 0
		m.queue_free(); await process_frame
	far.sort(); print("TEAM ", JSON.stringify(t), " far ", snappedf(far[far.size() / 2], 0.1) if far else 0); quit()
