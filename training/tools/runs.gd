# -- folder seed count [pace] [turn|ball] : men running (or turning sharply, or with the ball) in a real match, seen square from the side, 14 pictures a man, 20 a second (needs a screen, --fixed-fps 60)
extends SceneTree
func _init() -> void: go()
func go() -> void:
	var a := OS.get_cmdline_user_args(); seed(int(a[1])); var least := float(a[3]) if a.size() > 3 else 3.5; var kind := a[4] if a.size() > 4 else ""; RenderingServer.render_loop_enabled = false; var m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame; m.set_process(false); m.play_friendly(0.97); var f: Fives = m.fives; f.by_itself = true
	var c := Camera3D.new(); root.add_child(c); c.fov = 24; var who: Runner = null; var side := Vector3.BACK; var k := 0; var took := 0; var since := 0; m.hud.visible = false; m.hud.modulate.a = 0.0
	for i in 60 * 150:
		m._idle = 99.0; m._process(1.0 / 60); await process_frame; since += 1
		if who == null and since > 40 and f.phase == "play":
			for r in f.men: if (r.state in ["turn", "cut"] if kind == "turn" else r.ball != null and r.touch.mine() if kind == "ball" else r.state == "move") and r.mind.pace > least and r != f.men[0] and r != f.sides[1].men[0] and absf(r.position.z) < Fives.B - 2.0: who = r; k = 0; since = 0; break
			if who: print("%d number %d pace %.1f %s" % [took, who.number, who.mind.pace, who.mind.act])
		if who and since % 3 == 0:
			if k == 0: var v := who.mind.velocity(); side = Vector3(-v.z, 0, v.x).normalized(); if side.z < 0: side = -side # the camera keeps to one side, so a turn is seen as a turn
			var s := side
			c.global_position = who.position + s * 5.0 + Vector3(0, 1.1, 0); c.look_at(who.position + Vector3(0, 0.95, 0)); c.current = true
			RenderingServer.render_loop_enabled = true; await process_frame; await RenderingServer.frame_post_draw; root.get_texture().get_image().save_jpg("%s/%02d_%02d.jpg" % [a[0], took, k], 0.9); RenderingServer.render_loop_enabled = false; k += 1
			if k == 14: who = null; since = 0; took += 1; if took == int(a[2]): break
	quit()
