# what one man costs here, with each part of his body work switched off in turn: run --headless
extends SceneTree
func _init() -> void: _go()
func _go() -> void:
	var main := Node3D.new(); root.add_child(main); var men := []
	for i in 6: var r := Runner.new(); main.add_child(r); r.position = Vector3(i * 2, 0, 0); r.want = Vector2(1, 0.2 * i).normalized() * 0.8; men.append(r)
	await process_frame
	RenderingServer.render_loop_enabled = false
	var go := func() -> float:
		for k in 30: await process_frame; for r in men: r.step(1.0 / 60.0)
		var sum := 0
		for k in 150:
			var t := Time.get_ticks_usec(); await process_frame; for r in men: r.step(1.0 / 60.0)
			sum += Time.get_ticks_usec() - t
		return sum / 150.0 / men.size()
	print("all %.0f us" % await go.call())
	for n in ["wear", "solid", "grab", "arms", "plant", "swing", "gaze", "settle"]:
		for r in men: r[n].active = false
		print("without %s as well: %.0f us" % [n, await go.call()])
	var t := Time.get_ticks_usec(); for k in 240: for r in men: r.mind.want = r.want; r.mind.tick()
	print("mover alone %.0f us" % ((Time.get_ticks_usec() - t) / 240.0 / men.size()))
	t = Time.get_ticks_usec(); for k in 240: for r in men: r.tree.advance(1.0 / 60.0)
	print("tree alone %.0f us" % ((Time.get_ticks_usec() - t) / 240.0 / men.size()))
	t = Time.get_ticks_usec(); for k in 240: for r in men: r.skel.advance(1.0 / 60.0)
	print("skel alone %.0f us" % ((Time.get_ticks_usec() - t) / 240.0 / men.size()))
	print("tracks ", men[0].body.find_children("*", "AnimationPlayer", true, false)[0].get_animation("jog").get_track_count(), " bones ", men[0].skel.get_bone_count()); quit()
