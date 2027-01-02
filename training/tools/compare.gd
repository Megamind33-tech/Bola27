# -- folder place weather [faces, as 7,4] : the same men in the same poses, lights and lenses each time, so that two versions of the game can be laid side by side (art/beside.py): standing from the front, side and back, the face, knees, a hand, boots, a run, a dribble and a shot in six moments each, all in the real stadium (needs a screen, --fixed-fps 60; drawing is off between pictures)
extends SceneTree
var m; var cam: Camera3D; var out := ""
func _init() -> void: go()
func snap(n: String) -> void:
	RenderingServer.render_loop_enabled = true; for i in 2: await process_frame
	await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png("%s/%s.png" % [out, n]); RenderingServer.render_loop_enabled = false
func go() -> void:
	var a := OS.get_cmdline_user_args(); out = a[0]; seed(4); m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame; RenderingServer.render_loop_enabled = false; m.set_process(false); m.league.file = ""; m.where = a[1]; m.play_friendly(1.25); m.place.mood = a[2]; m.place.go(a[1]); m.fives.by_itself = true; m.hud.modulate.a = 0.0; m.hud.visible = false; m.word.visible = false
	for i in 200: m._idle = 99.0; m._process(1.0 / 60); if i % 8 == 0: await process_frame
	cam = Camera3D.new(); root.add_child(cam); cam.current = true; var r: Runner = m.fives.men[1]; for o in m.fives.men: if o != r: o.visible = false
	for b in m.find_children("*", "Node3D", true, false): if b is Ball: b.visible = false
	for c in root.find_children("*", "Control", true, false): c.visible = false
	for k in (a[3].split(",") if a.size() > 3 else ["7"]):
		r.recast(int(k)); var t := "%s_" % k
		for q in [["front", "idle", 0.0, 0.0], ["side", "idle", 0.0, 1.5708], ["back", "idle", 0.0, 3.1416]]: pose(r, q[1], q[2], 0.0); view(r, q[3], 1.02, 3.6, 33.0); await snap(t + q[0])
		pose(r, "idle", 0.0, 0.0); for q in [["face", "Head", 0.03, 0.35, 1.1, 17.0], ["profile", "Head", 0.03, 1.45, 1.1, 17.0], ["knees", "L Calf", -0.08, 0.5, 1.4, 26.0], ["calves", "L Calf", -0.1, 2.7, 1.4, 26.0], ["hand", "L Hand", -0.03, 1.1, 0.8, 24.0], ["boots", "L Foot", 0.0, 0.8, 0.9, 30.0], ["chest", "Spine2", 0.0, 0.3, 1.3, 27.0]]: look(r, q[1], q[2], q[3], q[4], q[5]); await snap(t + q[0])
		for q in [["run", "warm_jog", 0.72], ["dribble", "cut", 0.9], ["shot", "kick_hard", 1.1]]:
			for i in 6: pose(r, q[1], i * q[2] / 6.0, 0.0); view(r, 1.0, 0.95, 4.2, 30.0); await snap("%s%s%d" % [t, q[0], i])
	quit()
func pose(r: Runner, act: String, at: float, facing: float) -> void:
	r.near = -1; r.see(0); r.facing = facing; r.rotation.y = facing; r.position = Vector3(2, 0, 4); r.mind.pos = r.position
	if r.mood: r.mood.set_ = Vector4.ZERO; r.mood.now = Vector4.ZERO; r.mood._next = 9.0; r.mood._blink = 0.0
	r.show_at(act, at); for o in r.skel.get_children(): if o is SkeletonModifier3D: o.active = o == r.settle or o == r.wear
	r.skel.advance(1.0 / 60.0)
func view(r: Runner, turn: float, high: float, far: float, fov: float) -> void:
	var c: Vector3 = bone(r, "Spine"); c.y = high; cam.fov = fov; cam.look_at_from_position(c + Vector3(sin(turn), 0.06, cos(turn)) * far, c)
func look(r: Runner, b: String, up: float, turn: float, far: float, fov: float) -> void:
	var c := bone(r, b) + Vector3(0, up, 0); cam.fov = fov; cam.look_at_from_position(c + Vector3(sin(turn), 0.08, cos(turn)) * far, c)
func bone(r: Runner, b: String) -> Vector3: return r.skel.global_transform * r.skel.get_bone_global_pose(r.skel.find_bone("Bip01 " + b)).origin
