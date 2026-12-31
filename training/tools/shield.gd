# -- seconds seed : with an opponent within 2 m, is the man between him and the ball? And how often is it taken off him? Also: how long after a pass until the mark is on the man it goes to.
extends SceneTree
var m
func _init() -> void: _go()
static func flat(v: Vector3) -> Vector2: return Vector2(v.x, v.z)
func _go() -> void:
	var a := OS.get_cmdline_user_args(); seed(int(a[1])); m = load("res://match.tscn").instantiate(); root.add_child(m); RenderingServer.render_loop_enabled = false; await process_frame
	var near := 0; var good := 0; var bad := 0; var lost := 0; var spells := 0; var was = null; var since := 99; var ms := 0; var hold := 0
	for t in int(float(a[0]) * 60):
		await process_frame
		if m.phase != "play": was = null; continue
		var h = m.holder
		if h and m.has(h) and h.job.no > 0:
			hold += 1; var f = m._nearest(h.position, 1 - h.job.side); var o := flat(f.position - h.position)
			if o.length() < 2.0:
				near += 1; var b := flat(m.ball.spot - h.position).dot(o.normalized())
				if b < 0.05: good += 1
				elif b > 0.3: bad += 1
				if since > 60: spells += 1
				since = 0
			else: since += 1
			if was != null and was.job.side != h.job.side and since < 60: lost += 1
			was = h
	print("SHIELD %s held %d near %d between %d open %d spells %d lost %d passes %d good %d shots %d goals %d" % [a[1], hold, near, good, bad, spells, lost, m.stats.passes[0] + m.stats.passes[1], m.stats.good[0] + m.stats.good[1], m.stats.shots[0] + m.stats.shots[1], m.sides[0].score + m.sides[1].score]); quit()
