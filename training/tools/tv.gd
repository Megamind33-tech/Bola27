# -- folder part : the moving graphics of a match, one picture in every five: a = line-ups, wipe, flight, kick-off; b = goal, wipe, replay, wipe; c = full time (needs --fixed-fps 60, not headless)
extends SceneTree
var m
var n := 0
var where := ""
func _init() -> void: go()
func film(frames: int, every: int) -> void:
	for i in frames:
		m._idle = 0.0
		if i % every == every - 1: RenderingServer.render_loop_enabled = true; await RenderingServer.frame_post_draw; root.get_texture().get_image().save_jpg("%s/%03d.jpg" % [where, n], 0.9); n += 1; RenderingServer.render_loop_enabled = false
		await process_frame
func go() -> void:
	seed(4); var a := OS.get_cmdline_user_args(); where = a[0]; m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame; RenderingServer.render_loop_enabled = false; m.land = "za"; m.guest = "fr"; m.rules = "futsal"; var f: Fives = m.fives
	if a[1] == "a": m.menu.open("match"); for i in 30: await process_frame
	if a[1] == "a": m.menu.open("lineups"); await film(80, 8); RenderingServer.render_loop_enabled = true; await process_frame; RenderingServer.render_loop_enabled = false; m.menu._go(); await film(54, 6); await film(190, 12)
	else:
		m.play_friendly(1.25)
		for i in 260: m._idle = 0.0; await process_frame
		f.laws.fresh(); f.phase = "play"; f.opening = false; f._drop(); var r: Runner = f.sides[0].men[3]
		if a[1] == "b": r.position = Vector3(15, 0, 1); r.mind.facing = PI / 2; f._own(r, false); f.ball.put(Vector3(15.6, 0.11, 1)); m.man = r; f.sides[1].men[0].position = Vector3(17, 0, 7); r.touch.ask("hard", 0.6, null, false, PI / 2 + 0.05); await film(60, 10); await film(270, 18); await film(110, 6); await film(150, 25); await film(170, 8)
		else: f.half = 2; f.clock = 299.9; f.sides[0].score = 2; f.sides[1].score = 1; f.stats.shots = [7, 4]; f.stats.good = [22, 17]; f.stats.won = [9, 8]; f.stats.saves = [2, 4]; f.ball.put(Vector3(1, 0.11, 0)); await film(20, 10); await film(90, 5)
	quit()
