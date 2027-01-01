# -- out part(0 joys and bands, 1 boots and balls) : photographs of what the store sells, each in its own colour, with the game's own men and ball, on nothing; art/wares.py cuts them out
extends SceneTree
func _init() -> void: _go()
func _shot(h: Hero, n: String, out: String) -> void:
	h.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	RenderingServer.render_loop_enabled = true
	for i in 3: await process_frame
	RenderingServer.render_loop_enabled = false; h.get_texture().get_image().save_png("%s/%s.png" % [out, n.replace(" ", "_")])
func _go() -> void:
	var out: String = OS.get_cmdline_user_args()[0]; var m = load("res://main.tscn").instantiate(); root.add_child(m); root.disable_3d = true; var part := int(OS.get_cmdline_user_args()[1]); RenderingServer.render_loop_enabled = false # only the pictures themselves are drawn; needs --fixed-fps
	for i in 3: await process_frame
	var h := Hero.new(); h.size = Vector2i(900, 900); root.add_child(h); await process_frame; var c: Club = m.club; var can := [80, 80, 80, 80, 80]; var kit := c.look()
	if part == 0: for q in [["joy_own", "warm_joy_up", 0.15], ["joy_up", "warm_joy_up", 0.9], ["joy_pump", "warm_joy_pump", 0.7], ["joy_wide", "warm_joy_wide", 0.9], ["joy_leap", "warm_joy_leap", 0.45]]:
		h.show_(c, 1, c.plays[1], can, kit, [q[1], q[2], 0.3]); RenderingServer.render_loop_enabled = true; for i in 16: await process_frame
		h.cam.look_at_from_position(Vector3(0, 1.3, 8.4), Vector3(0, 1.10, 0)); await _shot(h, q[0], out)
	h.show_(c, 1, c.plays[1], can, kit, ["idle", 0.9, 0.95]); RenderingServer.render_loop_enabled = true; for i in 16: await process_frame
	var t := h.man.skel.global_transform; var at := func(b: String) -> Vector3: return t * h.man.skel.get_bone_global_pose(h.man.skel.find_bone(b)).origin
	var foot: Vector3 = (at.call("Bip01 L Foot") + at.call("Bip01 R Foot")) / 2.0; var hand: Vector3 = at.call("Bip01 L Hand"); h.cam.fov = 12.0
	h.cam.look_at_from_position(foot + Vector3(0, 0.75, 3.0), foot + Vector3(0, 0.02, 0.0))
	if part == 1: for k: String in Goods.ALL.boots[1]: c.worn.boots = k; c.wear(h.man, 1, c.plays[1], can, kit); await _shot(h, "boots_" + k, out)
	c.worn.erase("boots"); var side := signf(hand.x); h.cam.look_at_from_position(hand + Vector3(side * 1.2, 0.3, 1.8), hand + Vector3(0, 0.0, 0))
	if part == 0: for k: String in Goods.ALL.band[1]: c.worn.band = k; c.wear(h.man, 1, c.plays[1], can, kit); await _shot(h, "band_" + k, out)
	c.worn.erase("band"); h.man.visible = false; h.ball.visible = true; h.ball.position = Vector3(0, 1, 0); h.ball.rotation = Vector3(0.5, 0.4, 0.2); h.cam.look_at_from_position(Vector3(0, 1.25, 1.35), Vector3(0, 1, 0))
	if part == 1: for k: String in Goods.ALL.ball[1]: h.ball.dye(Goods.ALL.ball[1][k][0], 0.75 if k == "GOLD" else 0.0); await _shot(h, "ball_" + k, out)
	print("done"); quit()
