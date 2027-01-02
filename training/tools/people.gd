# -- folder place weather seed : how well do the men stand out from the ground, and how do they look from near? The match as it is played, nine moments, measured with the men and without them; then one man's head, hands and whole body (needs a screen, --fixed-fps 60; drawing is off between pictures)
extends SceneTree
var m
func _init() -> void: go()
func lab(c: Color) -> Vector3: # what the eye makes of a colour: light 0..100, and two for the hue
	var l := c.srgb_to_linear(); var f := func(t: float) -> float: return pow(t, 1.0 / 3.0) if t > 0.008856 else 7.787 * t + 16.0 / 116.0
	var x: float = f.call((0.4124 * l.r + 0.3576 * l.g + 0.1805 * l.b) / 0.9505); var y: float = f.call(0.2126 * l.r + 0.7152 * l.g + 0.0722 * l.b); var z: float = f.call((0.0193 * l.r + 0.1192 * l.g + 0.9505 * l.b) / 1.089)
	return Vector3(116.0 * y - 16.0, 500.0 * (x - y), 200.0 * (y - z))
func snap() -> Image:
	RenderingServer.render_loop_enabled = true; for i in 2: await process_frame
	await RenderingServer.frame_post_draw; var i := root.get_texture().get_image(); RenderingServer.render_loop_enabled = false; return i
func go() -> void:
	var a := OS.get_cmdline_user_args(); seed(int(a[3])); m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame; RenderingServer.render_loop_enabled = false; m.set_process(false); m.league.file = ""; m.where = a[1]; m.play_friendly(1.25); m.place.mood = a[2]; m.place.go(a[1]); m.fives.by_itself = true; m.hud.modulate.a = 0.0
	var tag := "%s/%s_%s" % [a[0], a[1], a[2]]; var far := 0.0; var light := 0.0; var low := 0.0; var n := 0
	for k in 9:
		for i in 260:
			m._idle = 99.0; m._process(1.0 / 60); if i % 8 == 0: await process_frame
		var with: Image = await snap(); with.save_jpg("%s_%d.jpg" % [tag, k], 0.93); var hid := []
		for r in m.fives.men: for i in 3: hid.append([r._parts[i], r._parts[i].visible]); r._parts[i].visible = false
		var flat_ := StandardMaterial3D.new(); flat_.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; flat_.albedo_color = Color(1, 0, 1); for h in hid: h[0].visible = h[1]; h[0].material_override = flat_
		var mask: Image = await snap(); for h in hid: h[0].visible = false; h[0].material_override = null # every man in one loud colour: only where he is counts, not the rain and the crowd, which move
		var without: Image = await snap(); for h in hid: h[0].visible = h[1]
		for y in range(0, with.get_height(), 2): for x in range(0, with.get_width(), 2):
			var p := with.get_pixel(x, y); var q := without.get_pixel(x, y)
			var o := mask.get_pixel(x, y); if o.r < 0.8 or o.b < 0.8 or o.g > 0.2: continue
			var u := lab(p); var v := lab(q); var e := u.distance_to(v); far += e; light += absf(u.x - v.x); low += float(e < 12.0); n += 1
	print("%s %s: men against the ground %.1f (light alone %.1f), %.0f %% of them nearly lost" % [a[1], a[2], far / n, light / n, 100.0 * low / n])
	if a.size() > 4: await near(tag, int(a[4]))
	quit()
func near(tag: String, k: int) -> void:
	var cam := Camera3D.new(); root.add_child(cam); cam.current = true; var r = m.fives.men[1]; r.recast(k); for o in m.fives.men: if o != r: o.visible = false
	for i in 30: m._idle = 99.0; r.seen_from(cam); cam.global_position = r.position + Vector3(0, 1.6, 2); m._process(1.0 / 60); cam.current = true; await process_frame
	var sk: Skeleton3D = r.skel; var g := func(b: String) -> Vector3: return sk.global_transform * sk.get_bone_global_pose(sk.find_bone("Bip01 " + b)).origin
	var ahead := Vector3(sin(r.facing), 0, cos(r.facing)); var side := ahead.cross(Vector3.UP)
	for q in [["face", "Head", 0.75, ahead + side * 0.45, 24.0], ["neck", "Neck", 0.8, -ahead * 0.8 + side * 0.8, 26.0], ["hand", "L Finger1", 0.6, side * -1.0 + ahead * 0.5, 24.0], ["hand2", "R Finger1", 0.6, side * 1.0 + ahead * 0.5, 24.0], ["body", "Spine", 3.2, ahead + side * 0.5, 36.0]]:
		var at: Vector3 = g.call(q[1]) + (Vector3(0, 0.05, 0) if q[0] == "face" else Vector3.ZERO); cam.fov = q[4]; cam.look_at_from_position(at + (q[3] as Vector3).normalized() * q[2] + Vector3(0, 0.08, 0), at); r.near = -1; r.see(0); var i: Image = await snap(); i.save_jpg("%s_%s.jpg" % [tag, q[0]], 0.93)
