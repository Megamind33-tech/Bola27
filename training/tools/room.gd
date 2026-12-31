# -- seconds seed : how much room the man with the ball is given, how long a shot takes, and who gets the high balls in front of goal
extends SceneTree
func _init() -> void: _go()
func _go() -> void:
	var a := OS.get_cmdline_user_args(); seed(int(a[1])); var m = load("res://match.tscn").instantiate(); root.add_child(m)
	if m.get("user") == null: quit(1); return
	m.user = -1; m.idle = 99.0; RenderingServer.render_loop_enabled = false
	await process_frame
	var h_was = null; var since := 0.0; var room := {}; var shots := []; var asked := -1; var asker = null; var high := {"keeper": 0, "attack": 0, "defence": 0, "nobody": 0}; var cross := -1; var cs := 0
	for t in int(float(a[0]) * 60):
		await process_frame
		if m.phase == "over": break
		if m.phase != "play": h_was = null; asked = -1; cross = -1; continue
		var h = m.holder
		if h != h_was: h_was = h; since = 0.0; asked = -1
		if m.has(h) and h.job.no > 0:
			since += 1.0 / 60.0; var u: float = h.position.x * m.of(h).dir; var zone := "own" if u < -17.0 else "middle" if u < 17.0 else "last"; var k := "%s %d s" % [zone, mini(int(since), 3)]
			if not room.has(k): room[k] = []
			room[k].append(m._nearest(h.position, 1 - h.job.side).position.distance_to(h.position))
			var far: float = room[k][-1]
			if a.size() > 2 and zone == "last" and since > 1.0 and far > 4.0 and t % 20 == 0: var pr = m.sides[1 - h.job.side].press; print("  FREE %.1f s at %.0f %.0f pace %.1f %s room %.1f press %s" % [since, u, h.position.z, h.pace, h.state, far, "-" if pr == null else "%d %s %.1f m pace %.1f want %.1f sprint %s" % [pr.job.no, pr.state, pr.position.distance_to(h.position), pr.pace, pr.want.length(), pr.sprint]])
			if asked < 0 and h.touch.asked == "hard": asked = t; asker = h
		if asked >= 0 and asker.touch.away >= 0.0: shots.append((t - asked) / 60.0); asked = -1
		var b: Vector3 = m.ball.spot
		if cross < 0 and b.y > 2.0 and absf(b.x) > 39.0 and absf(b.z) < 11.0 and m.last >= 0 and b.x * m.sides[m.last].dir > 0.0: cross = t; cs = m.last; m.sides[0].keeper.told = ""; m.sides[1].keeper.told = ""
		elif cross >= 0:
			var who := ""
			for i in 2: if m.sides[i].keeper.holds or m.sides[i].keeper.told in ["PUNCHED", "SAVED", "CAUGHT", "FINGERTIPS"]: who = "keeper"
			if who == "" and m.has(h): who = "attack" if h.job.side == cs else "defence"
			if who == "" and t - cross > 180: who = "nobody"
			if who != "": high[who] += 1; cross = -1
	var keys := room.keys(); keys.sort(); var line := ""
	for k in keys: var l: Array = room[k]; l.sort(); line += "%s %.1f (%d) | " % [k, l[l.size() / 2], l.size() / 60]
	shots.sort(); print("ROOM seed %s %d-%d %s shots %s high %s" % [a[1], m.sides[0].score, m.sides[1].score, line, shots, high]); quit()
