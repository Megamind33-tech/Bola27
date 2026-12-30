extends SceneTree
# seed mode(thumbless|side|hard) : lobs from the mate and loose balls thrown at him; what he does, and how it ends
func _init() -> void: _go()
func _go() -> void:
	var a := OS.get_cmdline_user_args(); seed(int(a[0])); var m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame; m.set_process(false); var man: Runner = m.man; var tc: Touch = man.touch; var sum := {}; var off := []; var mine := 0; var n := 0
	for r in 45:
		tc.reset(); m.mate.touch.reset(); m.mate.ball = null; man.ball = null; man.pace = 0.0; man.mind._go("idle", 0.1); man.position = Vector3(35, 0, 0); man.facing = PI / 2 if a[1] == "hard" else -PI / 2; man.want = Vector2.ZERO; m.mate.position = Vector3(18, 0, 14); for x in m.balls: x.put(Vector3(-40, 0, 5.0 * m.balls.find(x)))
		for i in 20: m._idle = 0.0; m.tick(1 / 60.0)
		var b: Ball = m.balls[r % 6]; var th := randf_range(-0.6, 0.6); var far := randf_range(8, 15); var side := 1.0 if a[1] == "hard" else -1.0; b.put(man.position + Vector3(side * cos(th), 0, sin(th)) * far); b.spot.y = randf_range(0.11, 1.5); var to: Vector3 = man.position + Vector3(randf_range(-1.5, 1.5), 1.2, randf_range(-1.5, 1.5)); var lift := deg_to_rad(randf_range(15, 55)); var d := to - b.spot; b.kick(atan2(d.x, d.z), b.lob(to, lift), lift, 0.0); m._gone[b] = 0.0; b.visible = true; m._free = 9.0; m._looked = 0.0
		var tr := ""; var did := ""; var st := ""; var got := -1; var asked := false; var kk := tc.kicks
		for i in 240:
			m._idle = 0.0; m.tick(1 / 60.0)
			if i % 8 == 0 and i < 80: tr += " %s%s%s/%.1f/%.1f" % [man.state.left(3), "+" if tc.high else "-", tc._kind.left(2), Vector2(b.spot.x - man.position.x, b.spot.z - man.position.z).length(), b.spot.y]
			if tc.high and not asked and tc._air_at > 10 and a[1] != "free": asked = true; m._kick(a[1], 0.5)
			if man.state != st:
				st = man.state; if st in ["thigh", "chest", "head", "nod", "volley", "bike"]: did += st + " "; off.append(snappedf(tc._land.length(), 0.01))
			if tc.kicks > kk: got = i; break
			if man.ball and tc.mine() and got < 0 and i > 20: got = i; if a[1] == "free": break
		if did == "": did = "none "
		if got < 0: did += "LOST"
		sum[did] = sum.get(did, 0) + 1
		if tc.kicks > kk: n += 1
		if OS.has_environment("DBG") and did.begins_with("none"): print("  none:", tr, " ball ", b.spot.distance_to(man.position), " lift ", rad_to_deg(lift), " far ", far, " end state ", man.state, " no ", tc._no.keys(), " coming ", tc.coming)
	off.sort(); print("AIR ", a, " ", sum, " played on ", n, " shifted mid ", off[off.size() / 2] if off.size() else -1, " most ", off[-1] if off.size() else -1); quit()
