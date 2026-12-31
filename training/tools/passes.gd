# -- seconds seed [list] : every pass of a match against itself: how safe it looked when he decided and when he struck it, who got it, and how a lost one was lost
extends SceneTree
func _init() -> void: _go()
func _go() -> void:
	var a := OS.get_cmdline_user_args(); seed(int(a[1])); var m = load("res://match.tscn").instantiate(); root.add_child(m); m.user = -1; m.idle = 99.0; RenderingServer.render_loop_enabled = false; await process_frame
	var p := {}; var all := []
	for i in int(float(a[0]) * 60):
		await process_frame
		var h = m.holder
		if h and p.is_empty() and h.touch.asked != "" and h.touch.to and m.phase == "play" and not m._opening and h.touch.away < 0.0:
			var to = h.touch.to; p = {"by": h, "to": to, "at": i, "how": h.touch.asked, "safe": m._lane(m.ball.spot, to.position + to.mind.velocity() * 0.7, m.foes(h)), "l": h.position.distance_to(to.position), "u": m.ball.spot.x * m.of(h).dir, "hit": -1, "gain": (to.position.x - h.position.x) * m.of(h).dir, "press": m._nearest(h.position, 1 - h.job.side).position.distance_to(h.position), "near": 99.0, "trap": false, "turn": absf(wrapf(atan2(to.position.x - h.position.x, to.position.z - h.position.z) - h.facing, -PI, PI)), "pace": h.pace, "st": h.state, "why": {}, "gap": Vector2(m.ball.spot.x - h.position.x, m.ball.spot.z - h.position.z).length()}
		if p.is_empty(): continue
		var by = p.by
		if p.hit < 0:
			var y: String = "%s/%s" % [by.state, by.touch.why if by.state != "kick" else ""]; p.why[y] = p.why.get(y, 0) + 1
			if m._kicker == by and m._since < 0.06: p.hit = i; p.when = (i - p.at) / 60.0; p.v = m.ball.vel.length(); p.safe2 = m._lane(m.ball.spot, p.to.position + p.to.mind.velocity() * 0.7, m.foes(by)); p.from = m.ball.spot; p.free = m._nearest(p.to.position, 1 - by.job.side).position.distance_to(p.to.position)
			elif by.touch.asked == "" and by.state != "kick" and h == by: p = {} # he thought better of it
			elif i - p.at > 150 or m.phase != "play" or h != null and h.job.side != by.job.side: p.end = "robbed before he struck it" if h != null and h.job.side != by.job.side else "never struck"; all.append(p); p = {}
			continue
		var t: float = (i - p.hit) / 60.0; p.near = minf(p.near, m.ball.spot.distance_to(p.to.position + Vector3.UP * 0.1)); p.t = t
		if p.trap and (i - p.got) % 10 == 0: p.trail += "%s%s%s y%.1f %.1f/%.1f " % [p.who.state, "c" if p.who.touch.coming else "", "*" if p.who.touch.asked != "" else "", m.ball.spot.y, m.ball.spot.distance_to(p.who.position), m._nearest(p.who.position, 1 - by.job.side).position.distance_to(p.who.position)]
		if m.phase != "play": p.end = "out/whistle"
		elif t > 0.1 and h and m.has(h) and h != by:
			if h.job.side == by.job.side:
				if not p.trap: p.trap = true; p.got = i; p.who = h; p.gotfree = m._nearest(h.position, 1 - h.job.side).position.distance_to(h.position); p.trail = ""
				elif i - p.got > 75: p.end = "good"
			elif p.trap: p.end = "lost at the first touch"; p.how2 = "after %.2f s, had %.1f m when he got it, taker %s, he %s, ball %.1f from him v %.1f | %s" % [(i - p.got) / 60.0, p.gotfree, h.state, p.who.state, m.ball.spot.distance_to(p.who.position), m.ball.vel.length(), p.trail]
			else: p.end = "cut out"; p.d = h.position.distance_to(p.from); p.off = h.position.distance_to(p.to.position)
		elif p.trap and h and h.job.side == by.job.side and i - p.got > 75: p.end = "good"
		elif t > 5.0: p.end = "nobody"
		if p.has("end"): all.append(p); p = {}
	var c := {}
	for q in all: var k: String = ("lob " if q.how == "lob" else "safe " if q.safe > 0.8 else "risky ") + q.end; c[k] = c.get(k, 0) + 1
	if a.size() > 2:
		for q in all: if q.end != "good": print("PS seed %s %.0f s %s %s l %.0f gain %.0f u %.0f press %.1f safe %.2f | struck after %.2f v %.0f safe %.2f receiver free %.1f | in %.1f s nearest to him %.1f, taken %.0f m on, %.1f from him" % [a[1], q.at / 60.0, q.end, q.how, q.l, q.gain, q.u, q.press, q.safe, q.get("when", -1.0), q.get("v", 0.0), q.get("safe2", -1.0), q.get("free", -1.0), q.get("t", 0.0), q.near, q.get("d", -1.0), q.get("off", -1.0)])
	for q in all: if a.size() > 2 and q.has("how2"): print("L ", q.how2)
	for q in all: if a.size() > 2: print("W %.2f turn %.1f pace %.1f gap %.1f %s %s %s" % [q.get("when", -1.0), q.turn, q.pace, q.gap, q.end, q.how, q.why])
	print("PASSES seed %s %d %s" % [a[1], all.size(), JSON.stringify(c)]); quit()
