# -- seed tries [list] : he runs with the ball in a match and the thumb swings round, by 60 to 180 degrees, at a walk, a run and a sprint, nobody near him. How long until the ball goes the new way, and until he does?
extends SceneTree
var m
func _init() -> void: go()
func go() -> void:
	var a := OS.get_cmdline_user_args(); var d := RandomNumberGenerator.new(); d.seed = int(a[0]); seed(d.seed); m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame; m.set_process(false); m.league.file = ""; m.daily.list = []; m._start(4); await process_frame; RenderingServer.render_loop_enabled = false
	var f: Fives = m.fives; var all := {}; var him := []; var far := 0.0; var lost := 0
	for q in int(a[1]):
		f._drop(); f.kickoff(0); f.opening = false; f.waits = false; f.phase = "play"; f.clock = 0.0; f.half = 1; var h: Runner = f.sides[0].men[3]; var face := d.randf_range(-PI, PI); var to := Vector2(sin(face), cos(face)); var gait: int = q % 3; var big: float = [60.0, 90.0, 135.0, 180.0][q / 3 % 4]
		h.position = Vector3(-to.x, 0, -to.y) * 5.0; h.facing = face; m.man = h; f._own(h, false); m.ball.put(h.position + Vector3(to.x, 0, to.y) * 0.5); var wait := d.randi_range(70, 110); var t := 0; var new := to.rotated(deg_to_rad(big) * (1.0 if d.randf() < 0.5 else -1.0)); var ball := -1.0; var man := -1.0; var most := 0.0; var log_ := ""
		while t < wait + 150:
			for i in [1, 2]: f.sides[0].men[i].position = Vector3(-22, 0, 10.0 * (i * 2 - 3)); f.sides[1].men[i].position = Vector3(22, 0, 10.0 * (i * 2 - 3))
			f.sides[1].men[3].position = Vector3(23, 0, 0); m._stick = 0; m._thumb = (to if t < wait else new).rotated(-m._view_turn()) * [0.45, 1.0, 1.0][gait]; h.sprint = gait == 2; m._idle = 0.0; m.tick(1.0 / 60.0); t += 1
			if f.holder != h: break
			if t <= wait: continue
			var s := (t - wait) / 60.0; var v := f.flat(m.ball.vel); most = maxf(most, f.flat(m.ball.spot - h.position).length())
			if ball < 0.0 and v.length() > 0.7 and absf(v.angle_to(new)) < 0.5: ball = s
			if man < 0.0 and h.pace > 0.7 and absf(f.flat(h.mind.velocity()).angle_to(new)) < 0.5: man = s
			if "list" in a and t % 4 == 0: log_ += " %s%.1f@%d ball%.1f@%d/%.1f:%s%d m%d" % [h.state.left(4), h.pace, int(rad_to_deg(f.flat(h.mind.velocity()).angle_to(new))), v.length(), int(rad_to_deg(v.angle_to(new))), f.flat(m.ball.spot - h.position).length(), h.touch.why.left(3), h.touch.left, h.touch.missed_it]
			if ball >= 0.0 and man >= 0.0: break
		if ball < 0.0 or man < 0.0: lost += 1; ball = 2.5 if ball < 0.0 else ball; man = 2.5 if man < 0.0 else man
		far = maxf(far, most); him.append(man); for k in ["all", ["walk", "run", "sprint"][gait], "%d deg" % int(big)]: all.get_or_add(k, []).append(ball)
		if "list" in a and maxf(ball, man) > 0.9: print("SLOW %s %d: ball %.2f man %.2f far %.2f%s" % [["walk", "run", "sprint"][gait], int(big), ball, man, most, log_])
	all["he himself"] = him; for k in all: var x: Array = all[k]; x.sort(); print("TURNS %s %d: middle %.2f, 1 in 10 %.2f, over 1 s %d" % [k, x.size(), x[x.size() / 2], x[x.size() * 9 / 10], x.filter(func(y): return y > 1.0).size()])
	print("TURNS never %d, ball at most %.2f m away" % [lost, far]); quit()
