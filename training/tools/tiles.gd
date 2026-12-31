# -- folder [tiles] : pictures of our own footballers for the pages (needs a screen, --fixed-fps 60)
extends SceneTree
var m
func _init() -> void: go()
func shot(n: String, at: Vector3, look: Vector3, fov: float) -> void:
	m.hud.visible = false; m.word.visible = false; m.menu.visible = false; m.cam.position = at; m.cam.look_at(look); m.cam.fov = fov; RenderingServer.render_loop_enabled = true; await process_frame; await process_frame; await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png("%s/%s.png" % [OS.get_cmdline_user_args()[0], n]); RenderingServer.render_loop_enabled = false
func run(n: int) -> void: for i in n: m._process(1.0 / 60.0)
func go() -> void:
	RenderingServer.render_loop_enabled = false; seed(4); m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame; m.set_process(false)
	for i in 4:
		m._start(i); m._idle = 0.0; run(60); m._idle = 60.0
		for k in 5: run([50, 37, 31, 23, 29][k]); var o: Vector3 = m.keeper.position if i == 3 else m.man.position; var b: Vector3 = m.ball.spot; var q: Vector3 = o + Vector3(0, 0.95, 0); var side := Vector3(3.4, 0.35, 2.6) if i != 3 else Vector3(-4.6, 0.3, 2.0); await shot("d%d_%d" % [i, k], q + side, q, 34.0)
	m.place.go("beach"); m.fives.one = false; m.play_friendly(0.5); run(200)
	for k in 5: run(41); var o: Vector3 = m.fives.who().position + Vector3(0, 1.0, 0); await shot("d4_%d" % k, o + Vector3(2.6, 0.3, 3.0), o, 34.0)
	quit()
