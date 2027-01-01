# -- seed shots level [list] : placed shots at a goalkeeper on the small court, nobody in the way: how many go in, by height, by how far from the middle, by distance. level: 0.97 easy ... 2.0 legends
extends SceneTree
func _init() -> void: _go()
func _go() -> void:
	var a := OS.get_cmdline_user_args(); seed(int(a[0])); var d := RandomNumberGenerator.new(); d.seed = int(a[0]) * 13; var m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame; m.set_process(false); m.league.file = ""; m.daily.list = []; RenderingServer.render_loop_enabled = false; m.where = "estate"; m.play_friendly(float(a[2])); var f: Fives = m.fives; m.driven = true; var b: Ball = m.ball
	for i in 400: m._idle = 0.0; m.tick(1.0 / 60.0)
	var k: Keeper = f.sides[1].keeper; var gk: Runner = f.sides[1].men[0]; var dir: float = f.sides[0].dir; var n := {}; var told := {}; var wides := ["middle", "side", "corner"]; var highs := ["low", "half", "high"]; var fars := [5.0, 7.5, 10.0, 13.0]
	var count := func(key: String, goal: bool) -> void: if not n.has(key): n[key] = [0, 0]
	for s in int(a[1]):
		var h: int = s % 3; var w: int = (s / 3) % 3; var q: int = (s / 9) % 4; var far: float = fars[q]; var ang := d.randf_range(-0.6, 0.6); var from := Vector3((Fives.L - far * cos(ang)) * dir, 0, far * sin(ang)); var v := d.randf_range(15.0, 30.0)
		var z := d.randf_range([0.0, 0.6, 1.25][w], [0.6, 1.25, 1.85][w]) * (1.0 if d.randf() < 0.5 else -1.0); var y := d.randf_range([0.12, 0.55, 1.3][h], [0.45, 1.2, 1.95][h]); var shooter: Runner = f.sides[0].men[1]
		if k.me: k.stop()
		k.holds = false; b.held = false; f._drop(); f.phase = "play"; f.opening = false; f._seats = {}; f.waits = false; f.clock = 1.0; k._plan = []; k._task = ""; f.sides[1].hits = f.sides[0].goal.hit; f.sides[0].goal._in.clear(); gk.position = Vector3((Fives.L - 2.0) * dir, 0, 0); gk.pace = 0.0; gk.facing = -PI / 2 * dir; gk.mind._go("idle", 0.01)
		var at0 := ""; var hit: int = f.sides[0].goal.hit; var out := ""; var t := 0; k.told = ""
		while true:
			var j := 0
			for r in f.men:
				if r == gk: continue
				r.position = from + Vector3(-0.5 * dir, 0, 0) if r == shooter and t < 90 else Vector3((-Fives.L + 1.0) * dir, 0, -B() + 2.0 + j * 2.5); r.pace = 0.0; r.want = Vector2.ZERO; j += 1
			if t < 90: f._drop(); k._task = ""; k._dull = -1.0; k.barred = true; b.put(from); b.vel = Vector3.ZERO; f._since = 0.0
			if t == 90:
				at0 = "%s out %.1f z %.1f ball z %.1f" % [gk.state, Fives.L - absf(gk.position.x), gk.position.z * dir, from.z * dir]
				f._drop(); var to := Vector3(Fives.L * dir - from.x, 0, z - from.z); f._kicker = shooter; f._since = 0.0; f.last = 0; var lift := b.rise(v, to.length(), y); b.kick(atan2(to.x, to.z), v, lift, 0.0)
			m._idle = 0.0; f.phase = "play"; f.tick(1.0 / 60.0); m.man = shooter; t += 1; if a.size() > 4 and s == int(a[4]) and t > 88: print("t %d ball %.1f,%.2f,%.1f v %.1f keeper %s z %.2f out %.1f saw %d slow %d since %.2f dull %.2f task '%s' plan %s man.ball %s away %.2f holder %s bold %.2f" % [t, b.spot.x, b.spot.y, b.spot.z, b.vel.length(), gk.state, gk.position.z, Fives.L - absf(gk.position.x), k._saw, k._slow, k._since, k._dull, k._task, str(k._plan).left(40), f.sides[1].kc.man.ball == b, f.sides[1].kc.man.touch.away, f.holder, k.bold])
			if t % 30 == 0: await process_frame
			if t > 90 and f.sides[0].goal.hit > hit: out = "goal"; break
			if t > 90 and (k.holds or t > 110 and b.vel.x * dir < 1.0 or t > 190 or b.out): out = "kept"; break
		for key in [highs[h] + " " + wides[w], highs[h], "%d m" % far, "all", highs[h] + " %d m" % far]: count.call(key, out == "goal"); n[key][0] += 1; n[key][1] += 1 if out == "goal" else 0
		if h == 0: var what := "%s %s" % [str(k.log[1]).trim_suffix("_m") if k.log else "-", k.told if k.told else "nothing"]; if not told.has(what): told[what] = [0, 0]
		if h == 0: var what := "%s %s" % [str(k.log[1]).trim_suffix("_m") if k.log else "-", k.told if k.told else "nothing"]; told[what][0] += 1; told[what][1] += 1 if out == "goal" else 0
		if a.size() > 3: print("%s %s %.0f m [%s] v %.0f z %.2f y %.2f: %s, %s %s" % [highs[h], wides[w], far, at0, v, z, y, out, str(k.log).left(90), k.told])
		k.log = []
	var line := "SHOTS level %s seed %s:" % [a[2], a[0]]; var ks := n.keys(); ks.sort()
	for x in ks: line += "\n  %-12s %3d %%  (%d/%d)" % [x, 100 * n[x][1] / n[x][0], n[x][1], n[x][0]]
	print(line); print("  low ones: ", told); quit()
func B() -> float: return Fives.B
