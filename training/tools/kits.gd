# -- folder : men in their shirts on the court, from near and from the game's camera (needs a screen, --fixed-fps 60)
extends SceneTree
var m
func _init() -> void: go()
func shot(n: String, at: Vector3, look: Vector3, fov: float) -> void:
	m.set_process(false); m.hud.visible = false; m.word.visible = false; m.cam.position = at; m.cam.look_at(look); m.cam.fov = fov; for r in m.fives.men: r.seen_from(m.cam)
	RenderingServer.render_loop_enabled = true; for i in 4: await process_frame
	await RenderingServer.frame_post_draw; root.get_texture().get_image().save_jpg("%s/%s.jpg" % [OS.get_cmdline_user_args()[0], n], 0.92); RenderingServer.render_loop_enabled = false; m.set_process(true)
func go() -> void:
	seed(4); m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame; RenderingServer.render_loop_enabled = false; m.league.file = ""; var names := [["GOLDEN LIONS", {"design": 1, "shirt": 9, "second": 19, "trim": 7, "shorts": 19, "socks": 9, "ink": 16, "font": 1}, {"shape": 4, "field": 8, "sign": 0, "a": 9, "b": 10, "c": 7, "r": 7}], ["ICE WOLVES", {"design": 14, "shirt": 2, "second": 16, "trim": 0, "shorts": 0, "socks": 2, "ink": 0, "font": 2}, {"shape": 9, "field": 5, "sign": 2, "a": 0, "b": 2, "c": 16, "r": 17}], ["JUNGLE XI", {"design": 10, "shirt": 4, "second": 6, "trim": 6, "shorts": 19, "socks": 4, "ink": 16, "font": 0}, {"shape": 2, "field": 0, "sign": 15, "a": 4, "b": 6, "c": 16, "r": 6}]]
	for q in 3:
		League.YOU = names[q][0]; m.club.design = names[q][1]; m.club.emblem = names[q][2]; m.place.go(["roof", "beach", "school"][q]); m.fives.rival = {"name": ["CORNER SHOP", "BUS STOP BOYS", "CAGE MASTERS"][q], "shirt": League.SHIRTS[[3, 2, 0][q]][0], "shorts": League.SHIRTS[[3, 2, 0][q]][1], "level": 1.0}; m._on_with_it(); m._balls(false); m._duel(false); m._keep(false); m.fives.name_ = League.YOU; m.fives.start()
		for i in 100: m._idle = 0.0; await process_frame
		var a: Runner = m.fives.sides[0].men[3]; var b: Runner = m.fives.sides[1].men[2]; var o := a.position + Vector3(0, 1.1, 0); var f := Vector3(sin(a.facing), 0.05, cos(a.facing)); await shot("%d_a" % q, o + f.rotated(Vector3.UP, 0.45) * 3.0, o, 32.0); await shot("%d_b" % q, o - f.rotated(Vector3.UP, 0.3) * 3.0, o, 32.0)
		o = b.position + Vector3(0, 1.1, 0); f = Vector3(sin(b.facing), 0.05, cos(b.facing)); await shot("%d_c" % q, o + f.rotated(Vector3.UP, 0.3) * 3.0, o, 32.0); for i in 30: await process_frame
		RenderingServer.render_loop_enabled = true; for i in 4: await process_frame
		await RenderingServer.frame_post_draw; root.get_texture().get_image().save_jpg("%s/%d_d.jpg" % [OS.get_cmdline_user_args()[0], q], 0.92); RenderingServer.render_loop_enabled = false
	quit()
