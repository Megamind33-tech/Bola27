# -- dir drill from seconds seed [close] : the app playing by itself, true speed, seen through its own camera
extends SceneTree
func _init() -> void: _go()
func _go() -> void:
	var a := OS.get_cmdline_user_args(); seed(int(a[4])); var m = load("res://main.tscn").instantiate(); m.drill = a[1] if a[1] in ["run", "warm"] else "pass"; root.add_child(m); await process_frame
	match a[1]:
		"keep": m._keep(true)
		"high": m._balls(true)
		"duel": m._duel(true)
	m._idle = 99.0; if a[1] == "warm": m._warm_up()
	for c in m.get_children(): if c is CanvasLayer: c.visible = false
	RenderingServer.render_loop_enabled = false; var n := 0; var from := int(float(a[2]) * 60); var cam := Camera3D.new(); m.add_child(cam); cam.fov = 26; var at := Vector3.ZERO # needs --fixed-fps 60
	for t in from + int(float(a[3]) * 60): # 30 pictures a second, true speed
		await process_frame
		if t < from or (t - from) % 2: continue
		if a.size() > 5 and a[5] != "none":
			var r = m.mate if a[5] == "mate" else m.man; var to: Vector3 = r.global_position + Vector3(0, 1.0, 0); at = to if at == Vector3.ZERO else at.lerp(to, 0.15); cam.global_position = at + Vector3(2.6, 0.35, 3.4); cam.look_at(at); cam.current = true
		RenderingServer.render_loop_enabled = true; await RenderingServer.frame_post_draw; root.get_texture().get_image().save_jpg("%s/%04d.jpg" % [a[0], n], 0.93); n += 1; RenderingServer.render_loop_enabled = false
	quit()
