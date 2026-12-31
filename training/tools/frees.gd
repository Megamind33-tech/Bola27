# -- how-many seed [dir which] : free kicks in front of goal, every third with a card first. Counts what becomes of them; with dir: pictures of the which-th, as the match shows it
extends SceneTree
func _init() -> void: _go()
func _go() -> void:
	var a := OS.get_cmdline_user_args(); seed(int(a[1])); var m = load("res://match.tscn").instantiate(); root.add_child(m)
	if m.get("user") == null: quit(1); return
	m.user = -1; m.idle = 99.0; RenderingServer.render_loop_enabled = false; await process_frame; var got := {}; var rg := RandomNumberGenerator.new(); rg.seed = int(a[1]); var waits := []; var heights := []; var n := 0; var pics := a.size() > 2
	for i in int(a[0]):
		var s := i % 2; m.kickoff(s); m.phase = "play"; m._drop(); m.last = 1 - s; var e: float = m.sides[s].dir; var off := rg.randf_range(18.0, 28.0); var at := Vector3(e * (52.5 - off), 0, rg.randf_range(-12.0, 12.0)); var show_: bool = pics and i == int(a[3]); if pics and i > int(a[3]): break
		var by = m.sides[1 - s].men[6]; by.position = at + Vector3(e * 2.0, 0, 1.0); for k in 2: for r in m.sides[k].men: if r.job.no > 0 and r != by: r.position.x = clampf(at.x + (r.job.home.x * 12.0) * m.sides[k].dir, -46.0, 46.0)
		m._foul("FOUL", s, at); if i % 3 == 0: m.law.place(at + Vector3(-e * 6.0, 0, -6.0)); by.job.yellow = 1 if i % 6 == 0 else 0; m.law.book(by, by.job.yellow == 1); by.job.yellow += 1
		var k = m.sides[1 - s].keeper; var end := "nothing"; var t0 := -1; var hit: int = m.goals[0].hit + m.goals[1].hit; k.told = ""; var top := -1.0; var v := 0.0
		for t in 1800:
			await process_frame
			if show_ and t % int(a[4]) == 0:
				RenderingServer.render_loop_enabled = true; await RenderingServer.frame_post_draw; root.get_texture().get_image().save_jpg("%s/%04d.jpg" % [a[2], n], 0.92); n += 1; RenderingServer.render_loop_enabled = false
			if t0 < 0:
				if m._set.is_empty() and m._since < 0.1: t0 = t; v = Vector3(m.ball.vel.x, m.ball._hop, m.ball.vel.z).length()
				continue
			if top < 0.0 and Vector2(m.ball.spot.x - at.x, m.ball.spot.z - at.z).length() > 9.2: top = m.ball.spot.y
			if m.goals[0].hit + m.goals[1].hit > hit: end = "goal"; break
			if k.told in ["CAUGHT", "SAVED", "FINGERTIPS"]: end = "saved"; break
			if m.phase != "play": end = "past"; break
			if t - t0 > 6 and m.ball.vel.length() < 11.0: end = "wall" if absf(m.ball.spot.x - at.x) < 13.0 else "blocked"; break
			if t - t0 > 150: break
		if show_: for t in 40: await process_frame
		got[end] = got.get(end, 0) + 1; waits.append(t0 / 60); heights.append("%s %.0fm %.1f %.0f" % [end, off, top, v])
	print("FREES seed %s: %s, seconds until taken %s\n   %s\n   out %s" % [a[1], got, waits, heights, m.men.filter(func(r): return r.job.out).size()]); quit()
