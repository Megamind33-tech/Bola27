# -- seed seconds pictures_a_second [list] : do the goalkeepers take part? Both sides led by the game. For each keeper: how far off his line, what he does with balls that come into his area, with men who come through, and with shots.
extends SceneTree
func _init() -> void: _go()
func _go() -> void:
	var a := OS.get_cmdline_user_args(); seed(int(a[0])); var m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame; m.set_process(false); m._start(4); var f: Fives = m.fives; f.by_itself = true; RenderingServer.render_loop_enabled = false; var b: Ball = m.ball
	var off := [[], [], []]; var loose := {"came": 0, "his": 0, "goal": 0, "mate": 0, "theirs": 0}; var through := {"came": 0, "out": 0, "won": 0, "shot": 0, "goal": 0, "else": 0}; var open_ := [null, null]; var men := [null, null]; var says := a.size() > 3; var fps := float(a[2]) if a.size() > 2 else 60.0; var had := [false, false]; var got := [0, 0]
	for t in int(float(a[1]) * fps):
		m._idle = 50.0; m.tick(1.0 / fps); if t % 3 == 0: await process_frame
		if f.phase != "play": open_ = [null, null]; if f.phase == "goal" and f._t < 0.05: for i in 2: if men[i] and f.last != i: through.goal += 1; if says: print("  goal, keeper out by %.1f" % men[i][1]); men[i] = null
		if f.phase != "play": men = [null, null]; continue
		for i in 2:
			var s = f.sides[i]; var k: Keeper = s.keeper; var gk: Runner = s.men[0]; var g: Vector3 = s.own.position; var out: float = L_() - absf(gk.position.x); var far := f.flat(b.spot - g).length()
			off[0 if far > 24 else 1 if far > 12 else 2].append(out)
			if k.holds and not had[i]: got[i] += 1
			had[i] = k.holds
			var near: bool = far < 11.0 and b.spot.y < 2.4
			if near and f.holder == null and open_[i] == null and not k.holds: open_[i] = t; loose.came += 1
			elif open_[i] != null:
				var sure: bool = f.holder != null and f.has(f.holder) and f.flat(f.holder.position - b.spot).length() < 0.8 # who only runs after it does not have it yet
				var who := "his" if k.holds else "" if not sure and near else ("mate" if f.team[f.holder] == i else "theirs") if f.holder else "x"
				if who != "": if loose.has(who): loose[who] += 1
				if who != "": open_[i] = null
			var h := f.holder
			if h and f.team[h] != i and h.touch.mine() and h.position.distance_to(g) < 13.0 and f._open(b.spot, g, s) > 0.6:
				if men[i] == null: men[i] = [t, 0.0, h]; through.came += 1
				men[i][1] = maxf(men[i][1], out)
			elif men[i] != null:
				if k.holds: through.won += 1; men[i] = null
				elif t - men[i][0] > 3.0 * fps or h and f.team[h] == i: through.else += 1; men[i] = null
			if men[i] != null and men[i][1] > 3.0 and men[i].size() == 3: through.out += 1; men[i].append(1)
	var mean := func(x): return snappedf(x.reduce(func(p, q): return p + q, 0.0) / maxf(x.size(), 1), 0.1)
	print("KEEPERS seed %s off his line, ball far %s middle %s near %s | loose balls near %s | men through %s | in his hands %s saves %s shots %s score %s" % [a[0], mean.call(off[0]), mean.call(off[1]), mean.call(off[2]), loose, through, got, [f.sides[0].keeper.saves, f.sides[1].keeper.saves], f.stats.shots, [f.sides[0].score, f.sides[1].score]]); quit()
func L_() -> float: return Fives.L
