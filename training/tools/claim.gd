# -- dir which seed : the which-th corner he comes for, close up, every third picture from his jump to a second after
extends SceneTree
func _init() -> void: _go()
func _go() -> void:
	var a := OS.get_cmdline_user_args(); seed(int(a[2])); var m = load("res://match.tscn").instantiate(); root.add_child(m); m.user = -1; m.idle = 99.0; await process_frame
	var cam := Camera3D.new(); root.add_child(cam); cam.fov = 32.0; var n := 0
	for i in 40:
		var s := i % 2; m.kickoff(s); m.phase = "play"; m._drop(); m.last = 1 - s; var e: float = m.sides[s].dir; m._stop("corner", s, Vector3(e * 52.3, 0.11, 33.8 if i % 4 < 2 else -33.8)); var k = m.sides[1 - s].keeper; var gone := false; var since := -1; RenderingServer.render_loop_enabled = false; k.told = ""
		for t in 1500:
			await process_frame
			if not gone: gone = m.phase == "play" and m.ball.vel.length() > 8.0; continue
			if since < 0 and not k._spot.is_empty() and k._spot[0] < int(k._spot[3] * 60) + 22: since = 0
			if since >= 0:
				since += 1; if n == int(a[1]):
					RenderingServer.render_loop_enabled = true; var p: Vector3 = k.me.position; cam.position = p + Vector3(-e * 6.5, 1.9, 4.5); cam.look_at(p + Vector3.UP * 1.2); cam.current = true
					if since % 6 == 0: await RenderingServer.frame_post_draw; root.get_texture().get_image().save_jpg("%s/%03d.jpg" % [a[0], since], 0.9)
				if since > 140: break
			elif m.phase != "play" or m.has(m.holder): break
		if since >= 0: n += 1; if n > int(a[1]): break
	quit()
