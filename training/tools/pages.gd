# -- folder [pages] : a picture of every page and of the glass during play (needs a screen)
extends SceneTree
var m
func _init() -> void: go()
func shot(n: String) -> void:
	m._process(0.0); RenderingServer.render_loop_enabled = true; await process_frame; await process_frame; await RenderingServer.frame_post_draw; root.get_texture().get_image().save_jpg("%s/%s.jpg" % [OS.get_cmdline_user_args()[0], n], 0.92); RenderingServer.render_loop_enabled = false
func run(n: int, busy := true) -> void:
	for i in n: m._idle = 0.0 if busy else 60.0; m._process(1.0 / 60.0)
func go() -> void:
	RenderingServer.render_loop_enabled = false; seed(4); m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame; m.set_process(false); m.go_home(); run(90)
	await shot("1home"); m.menu.open("match"); await shot("2match"); m.league.finish(3, 1); m.league.open(); await shot("3league"); m.menu.open("player"); await shot("4player"); m.menu.open("training"); await shot("5training"); m.menu.open("settings"); await shot("6settings")
	m.play_friendly(0.5); run(60); var p: Vector2 = m.hud.stick.position; var e := InputEventScreenTouch.new(); e.index = 0; e.pressed = true; e.position = p + Vector2(70, -30); m._input(e); run(50); await shot("7play"); m.pause(); await shot("8pause"); m.menu.close(); m.fives.clock = 149.9; m.fives.opening = false; m.fives.ball.put(Vector3(0, 0, 2)); run(130); await shot("9half"); quit()
