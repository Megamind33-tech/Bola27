# -- seed seconds : a match by the laws of futsal, played by the game itself: is each of them kept?
extends SceneTree
func _init() -> void: go()
func go() -> void:
	var a := OS.get_cmdline_user_args(); seed(int(a[0])); var m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame; m.set_process(false); m.rules = "futsal"; m.play_friendly(float(OS.get_environment("LEVEL")) if OS.has_environment("LEVEL") else 1.25); var f: Fives = m.fives; f.by_itself = true; m.driven = false
	var beyond := 0; var wrong := {}; var was := ""; var near := 9.0; var waits := {}; var took := {}; var dead := 0; var n := 0; var free := {}; var goals := 0; var by := {}
	for i in int(float(a[1]) * 60):
		m._idle = 99.0; m._process(1.0 / 60); if i % 3 == 0: await process_frame
		var l := f.laws; n += 1
		if l == null: wrong["no laws"] = 1; break
		if f.phase == "out" or l.kind != "": dead += 1
		beyond = beyond + 1 if f.phase == "play" and l.kind == "" and not f.ball.held and (absf(f.ball.spot.z) > Fives.B + 0.35 or absf(f.ball.spot.x) > Fives.L + 0.35 and absf(f.ball.spot.z) > Goal.W + 0.3) else 0 # a hard shot is called one step after it has crossed the line
		if beyond == 2: wrong["ball out and played on"] = wrong.get("ball out and played on", 0) + 1
		if f.phase == "play" and l.kind in ["in", "corner", "free", "ten", "penalty"]:
			near = 9.0
			for r in f.men: if f.team[r] != l.side and r != f.sides[1 - l.side].men[0]: near = minf(near, Fives.flat(r.position - l.spot).length())
		if l.kind != was:
			if was != "" and l.kind == "" and f.phase == "play":
				took[was] = took.get(was, 0) + 1
				if was != "clear": free[snappedf(near, 0.5)] = free.get(snappedf(near, 0.5), 0) + 1
				if was in ["ten", "penalty"]: by[was] = by.get(was, "") + ("shot " if not l.taker or not l.taker.touch.passed else "PASS ")
			was = l.kind; waits["n"] = 0
		if l.kind != "": waits["n"] += 1; waits[l.kind] = maxi(waits.get(l.kind, 0), waits["n"])
		if l.first and f.holder == l.first and f.has(l.first) and f._since > 0.5: wrong["touched it twice"] = wrong.get("touched it twice", 0) + 1
		if OS.has_environment("FOUL") and i % 700 == 699 and f.phase == "play" and l.kind == "": f._foul(i / 700 % 2)
		if f.phase == "goal" and f._t < 0.02: goals += 1
	waits.erase("n"); for k in waits: waits[k] = snappedf(waits[k] / 60.0, 0.1)
	print("FUTSAL %s called %s taken %s, longest wait %s, nearest opponent %s, waiting %d %% of the time, goals %d, fouls %s, %s WRONG %s" % [a[0], l_(f), took, waits, free, 100 * dead / n, goals, f.laws.fouls if f.laws else [], by, wrong]); quit()
func l_(f: Fives) -> String: return str(f.laws.given) if f.laws else ""
