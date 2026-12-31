# -- folder which(a|b) [pages] : a picture of every page and of the glass during play (needs a screen, --fixed-fps 60)
extends SceneTree
var m
func _init() -> void: go()
func shot(n: String) -> void:
	for i in 70: await process_frame # the page comes in
	RenderingServer.render_loop_enabled = true; for i in 16 if m.menu.page in ["home", "player"] else 3: await process_frame
	await RenderingServer.frame_post_draw; root.get_texture().get_image().save_jpg("%s/%s.jpg" % [OS.get_cmdline_user_args()[0], n], 0.92); RenderingServer.render_loop_enabled = false # needs --fixed-fps
func run(n: int, busy := true) -> void:
	for i in n: m._idle = 0.0 if busy else 60.0; m._process(1.0 / 60.0); await process_frame # his bones are read when the picture is made
func go() -> void:
	RenderingServer.render_loop_enabled = false; seed(4); m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame; m.set_process(false)
	if OS.get_cmdline_user_args()[1] == "a":
		m.go_home(); m.league.finish(3, 1); m.league.stars = 30; await shot("01home"); m.menu.open("match"); await shot("02match"); m.menu.contest = m.league; m.menu.open("match"); await shot("03league match"); m.menu.open("lineups"); await shot("04lineups"); m.league.open(); await shot("05league")
		m.menu.open("club"); await shot("06squad"); m.menu.tab = "MARKET"; m.menu.chosen = 18; m.menu.open("club"); await shot("07market"); m.club.found = [16, 12]; m.menu.tab = "SCOUT"; m.menu.open("club"); await shot("08scout"); m.menu.tab = "STORE"; m.menu.open("club"); await shot("09store"); m.menu.open("player"); await shot("10player"); m.menu.open("training"); await shot("11training"); m.menu.open("settings"); await shot("12settings"); m.daily.list = ["won6", "same", "air"]; m.daily.have = {"won6": 4, "same": 1}; m.daily.done = ["air"]; m.menu.open("daily"); await shot("13daily"); m.go_home(); await shot("14home")
	else:
		m.play_friendly(0.5); await run(260); var f: Fives = m.fives; f.opening = false; f._drop(); f.ball.put(Vector3(13, 0, 1.0)); f.ball.vel = Vector3(17, 2, 1.0); f._kicker = f.sides[0].men[3]; f.last = 0; f.fast = 21.0; await run(48); await shot("20net"); m.daily.fresh = [["Score with a shot of 80 km/h", 2]]; m.hud._toast = 0.0; await run(110); await shot("21goal"); var n := 0
		while not m.replay.on and n < 500: await run(1); n += 1
		print("replay after %d, %s tape %d balls %d t %.2f shown %s phase %s" % [n, m.replay.on, m.replay.tape.size(), m.replay.balls.size(), f._t, f.again, f.phase]); await run(50); await shot("22replay"); await run(70); await shot("23replay"); n = 0
		while m.replay.on and n < 600: await run(1); n += 1
		await run(40); await shot("24after"); m.pause(); await shot("25pause"); m.menu.close(); f.clock = 149.9; f.opening = false; n = 0
		while f.phase != "half" and n < 900: await run(1); n += 1
		await run(20); await shot("26half")
	quit()
