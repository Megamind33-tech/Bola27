# -- seconds seed [dir from_time] : every sharp turn with the ball (70 degrees or more in 0.9 s): how long it takes, how low and how far he leans, how wide he stands, where the ball goes. With a dir and a time: thirty pictures a second of that one
extends SceneTree
var log_ := {}
var m
func _init() -> void: _go()
func _at(sk: Skeleton3D, n: String) -> Vector3: return sk.global_transform * sk.get_bone_global_pose(sk.find_bone("Bip01 " + n)).origin
func _see(r) -> void:
	if m.holder != r: return
	var sk: Skeleton3D = r.skel; var hip := _at(sk, "Pelvis"); var neck := _at(sk, "Neck"); var l := _at(sk, "L Foot"); var q := _at(sk, "R Foot"); var h := _at(sk, "L Hand"); var h2 := _at(sk, "R Hand"); var up := neck - hip
	log_[r] = {"hip": hip.y, "lean": rad_to_deg(up.angle_to(Vector3.UP)), "wide": Vector2(l.x - q.x, l.z - q.z).length(), "arms": Vector2(h.x - h2.x, h.z - h2.z).length(), "ball": minf(r.plant.toes[0].distance_to(m.ball.spot), r.plant.toes[1].distance_to(m.ball.spot))}
func _go() -> void:
	var a := OS.get_cmdline_user_args(); seed(int(a[1])); m = load("res://match.tscn").instantiate(); root.add_child(m); m.user = -1; m.idle = 99.0; RenderingServer.render_loop_enabled = false; await process_frame
	for r in m.men: r.skel.skeleton_updated.connect(_see.bind(r))
	var row := []; var who = null; var cool := 0; var wait := []; var many := 0; var film := a.size() > 3; var from := float(a[3]) if film else 0.0; var c := Camera3D.new(); root.add_child(c); c.fov = 9.0; var n := 0; var star = null
	if film: m.hud.visible = false
	for t in int(float(a[0]) * 60):
		await process_frame; var now := t / 60.0; var h = m.holder; cool -= 1
		if film and now >= from and n < 45:
			if star == null: star = h
			if star and t % 2 == 0:
				var p: Vector3 = star.position + Vector3(0, 0.85, 0); c.global_position = p + Vector3(0, 13.0, 19.0); c.look_at(p); c.make_current(); RenderingServer.render_loop_enabled = true; await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png("%s/%03d.png" % [a[2], n]); n += 1; RenderingServer.render_loop_enabled = false
			if n >= 45: quit(); return
		for w in wait.duplicate():
			if t >= w[0] + 60: wait.erase(w); _tell(a[1], w, h != null and h.job.side == w[2].job.side)
		if m.phase != "play" or h == null or not log_.has(h): row = []; who = null; continue
		if h != who: row = []; who = h
		var d: Dictionary = log_[h].duplicate(); d.f = h.facing; d.v = h.pace; d.s = h.state; d.touch = h.touch.count; d.act = h.mind.act; d.want = h.want.length(); row.append(d); if row.size() > 54: row.pop_front()
		for w in wait: if w[2] == h and w[3].size() < 96: w[3].append(d)
		if cool <= 0 and row.size() > 20 and h.touch.mine() and h.job.no > 0:
			for i in row.size():
				if absf(wrapf(d.f - row[i].f, -PI, PI)) > deg_to_rad(70.0): cool = 60; many += 1; wait.append([t, now, h, row.duplicate()]); break
	print("TURNS seed %s: %d" % [a[1], many]); quit()
func _tell(sd: String, w: Array, kept: bool) -> void:
	var r: Array = w[3]; var i0 := 0; var i1 := r.size() - 1; var end: float = r[mini(r.size() - 1, 53 + 12)].f; var all := 0.0
	for i in range(1, mini(r.size(), 72)): all += wrapf(r[i].f - r[i - 1].f, -PI, PI)
	var go := 0.0; var done := false
	for i in range(1, mini(r.size(), 72)): # from the first tenth of the turn to the last
		go += wrapf(r[i].f - r[i - 1].f, -PI, PI); if absf(go) < absf(all) * 0.1: i0 = i
		if absf(go) > absf(all) * 0.9 and not done: i1 = i; done = true
	var low := 9.0; var lean := 0.0; var wide := 0.0; var arms := 0.0; var slow := 99.0; var gap := 0.0; var states := []; var spin := 0.0
	for i in range(maxi(i0 - 12, 0), mini(i1 + 12, r.size())):
		low = minf(low, r[i].hip); lean = maxf(lean, r[i].lean); wide = maxf(wide, r[i].wide); arms = maxf(arms, r[i].arms); slow = minf(slow, r[i].v); gap = maxf(gap, r[i].ball)
		if i > 6: spin = maxf(spin, absf(wrapf(r[i].f - r[i - 6].f, -PI, PI)) * 10.0)
		if states.is_empty() or states[-1] != r[i].act: states.append(r[i].act)
	print("T %s %.2f no %d turn %d in %.2f s (fastest %d deg/s) speed %.1f > %.1f > %.1f hip %.2f lean %d wide %.2f arms %.2f ball %.2f touches %d %s %s" % [sd, w[1], w[2].job.no, rad_to_deg(absf(all)), (i1 - i0) / 60.0, rad_to_deg(spin), r[maxi(i0 - 12, 0)].v, slow, r[mini(i1 + 12, r.size() - 1)].v, low, lean, wide, arms, gap, r[mini(i1, r.size() - 1)].touch - r[maxi(i0 - 20, 0)].touch, "kept" if kept else "LOST", states])
