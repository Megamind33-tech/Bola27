# -- folder : the five builds side by side as they stand, from the front and from behind, then a goalkeeper and the clothes of the street, in the stadium (needs a screen, --fixed-fps 60; drawing is off between pictures)
extends SceneTree
func _init() -> void: go()
func go() -> void:
	var out := OS.get_cmdline_user_args()[0]; seed(4); var m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame; RenderingServer.render_loop_enabled = false; m.set_process(false); m.league.file = ""; m.where = "stadium"; m.play_friendly(1.25); m.place.mood = "clear"; m.place.go("stadium"); m.fives.by_itself = true
	for i in 120: m._idle = 99.0; m._process(1.0 / 60); if i % 8 == 0: await process_frame
	for c in root.find_children("*", "Control", true, false): c.visible = false
	var cam := Camera3D.new(); root.add_child(cam); cam.current = true; cam.fov = 26.0; var all: Array = m.fives.men; for o in all: o.visible = false
	var who := [1, 7, 2, 4, 3]; var line := [1, 2, 3, 5, 6] # one of each build: lean, standard, tall, strong, compact as Men.build has them
	var want_ := [0, 1, 2, 3, 4]; for b in 5: for k in 24: if Men.build(k) == want_[b]: who[b] = k; break
	print("SHAPES ", who)
	for b in 5: var r: Runner = all[line[b]]; r.visible = true; r.recast(who[b]); stand(r, Vector3(-1.9 + b * 0.95, 0, 4), 0.0)
	for q in [["front", 0.0], ["back", PI]]:
		for b in 5: stand(all[line[b]], Vector3(-1.9 + b * 0.95, 0, 4), q[1])
		cam.look_at_from_position(Vector3(0, 1.1, 9.6), Vector3(0, 0.98, 4)); await snap("%s/shapes_%s.png" % [out, q[0]])
	for b in 5: all[line[b]].visible = b < 4; if b > 0 and b < 4: all[line[b]].clothe(b - 1)
	var g: Runner = all[0]; g.visible = true; all[line[0]].visible = false
	for b in 4: stand([g, all[line[1]], all[line[2]], all[line[3]]][b], Vector3(-1.5 + b, 0, 4), 0.35)
	await snap("%s/shapes_others.png" % out); quit()
func snap(p: String) -> void:
	RenderingServer.render_loop_enabled = true; for i in 2: await process_frame
	await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png(p); RenderingServer.render_loop_enabled = false
func stand(r: Runner, at: Vector3, turn: float) -> void:
	r.near = -1; r.see(0); r.facing = turn; r.rotation.y = turn; r.position = at; r.mind.pos = at; r.show_at("idle", 0.0)
	for o in r.skel.get_children(): if o is SkeletonModifier3D: o.active = o == r.settle or o == r.wear
	r.skel.advance(1.0 / 60.0)
