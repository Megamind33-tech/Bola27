extends SceneTree
## Do they fight for the ball? While the other side has it, or nobody: the nearest of ours further than 2.5 m from it ought to be running for it. Once with nobody at the stick, once with a thumb that wanders. args: seconds seeds
func _init() -> void: go()
func go() -> void:
	var a := OS.get_cmdline_user_args()
	for how in ["no thumb", "wandering thumb", "by itself"]:
		var t := 0; var slow := 0; var walk := 0; var gaps := 0.0; var spells := []; var spell := 0; var loose := 0; var loose_slow := 0; var far := 0.0; var n := 0
		for s in range(1, int(a[1]) + 1):
			seed(s); var m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame; m.set_process(false); m.league.file = ""; RenderingServer.render_loop_enabled = false; m.play_friendly(1.25); var f: Fives = m.fives; f.by_itself = how == "by itself"; f.one = false; if how == "no thumb": f.kickoff(1)
			var way := Vector2.RIGHT; var was := {}; spell = 0
			for i in int(float(a[0]) * 60):
				m._idle = 99.0
				if how == "wandering thumb":
					if i % 50 == 0: way = Vector2.from_angle(randf() * TAU)
					m._idle = 0.0; m._stick = 0; m._thumb = way
				m._process(1.0 / 60); if i % 20 == 0: await process_frame
				if f.phase != "play" or f.opening or f.laws and f.laws.kind != "" or f.ball.held: spell = 0; was = {}; continue
				for r in f.men: if r != f.of(r).men[0]: far += (r.position - was.get(r, r.position)).length(); was[r] = r.position; n += 1
				var b := Fives.flat(f.ball.spot); var h: Runner = f.holder; if h and f.team[h] == 0 and f.has(h) or not f.has(h) and f.last == 0 and f._since < 2.5: spell = 0; continue # ours, or a pass of ours on its way
				var best: Runner = null
				for r in f.sides[0].men: if r != f.sides[0].men[0] and (best == null or Fives.flat(r.position).distance_to(b) < Fives.flat(best.position).distance_to(b)): best = r
				var gap := Fives.flat(best.position).distance_to(b); gaps += gap; t += 1; if gap < 2.5: spell = 0; continue
				var top := 0.0 # does any of the two nearest close it down?
				for r in f.sides[0].men: if r != f.sides[0].men[0] and Fives.flat(r.position).distance_to(b) < gap + 3.0: top = maxf(top, 9.0 if r.state not in ["idle", "rest", "move"] else Fives.flat(r.mind.velocity()).dot((b - Fives.flat(r.position)).normalized()))
				walk += 1; if not f.has(h): loose += 1
				if top < 2.0:
					slow += 1; spell += 1; if not f.has(h): loose_slow += 1
				elif spell: spells.append(spell / 60.0); spell = 0
			m.queue_free(); await process_frame
		spells.sort(); print("LAZY %-16s ball not ours %4d s, nearest man %.1f m from it; further than 2.5 m: %3d s, nobody running for it %2d %% of that (loose ball %2d %%), longest %.1f s; run by each %d m a minute" % [how, t / 60, gaps / t, walk / 60, 100 * slow / maxi(walk, 1), 100 * loose_slow / maxi(loose, 1), spells[-1] if spells else 0.0, int(far / n * 3600)])
	quit()
