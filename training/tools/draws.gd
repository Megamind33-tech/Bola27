# what the card has to draw in the broadcast view, and what it saves to leave each part out: xvfb-run -a godot --audio-driver Dummy --resolution 1640x720 --path . -s res://tools/draws.gd
extends SceneTree
func _init() -> void: _go()
func _go() -> void:
	seed(5); var m = load("res://match.tscn").instantiate(); root.add_child(m); m.user = -1; m.idle = 99.0; Runner.thrift = true; await process_frame
	m.set_process(false); RenderingServer.render_loop_enabled = false; for i in 240: m.tick(1.0 / 30); await process_frame
	for c in root.get_children() + m.get_children(): if c is Quality: c.set_process(false); print("quality off")
	for c in m.find_children("*", "", true, false): if c is Quality: c.set_process(false)
	root.scaling_3d_scale = 0.42; RenderingServer.render_loop_enabled = true; RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	var go := func(what: String) -> void:
		for i in 4: await process_frame
		var g := 0.0; var c := 0.0; var f := Time.get_ticks_usec()
		for i in 8: await process_frame; g += RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()); c += RenderingServer.viewport_get_measured_render_time_cpu(root.get_viewport_rid())
		print("%-26s calls %4d objects %4d triangles %7d cpu %.1f gpu %.1f frame %.1f" % [what, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), c / 8, g / 8, (Time.get_ticks_usec() - f) / 8000.0])
	await go.call("all")
	for r in m.men + [m.law.man]: r.visible = false
	await go.call("without men"); m.hud.visible = false; await go.call("without buttons")
	var kids: Array = m.ground.get_children(); 
	for k in kids:
		if k is Node3D and k.visible: k.visible = false; await go.call("without " + k.name + " " + k.get_class())
	for k in m.get_children(): if k is Node3D and k.visible and k != m.cam: k.visible = false; await go.call("without " + k.name + " " + k.get_class())
	var r = m.men[14]; for p in r._parts: print(p.name, " triangles ", range(p.mesh.get_surface_count()).map(func(s): return p.mesh.surface_get_array_len(s)), " surfaces, vertices")
	quit()
