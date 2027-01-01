# -- place seed seconds : how often the ball goes over the fence, and is play on again properly; and does it ever turn round in the open air?
extends SceneTree
func _init() -> void: _go()
func _go() -> void:
	var a := OS.get_cmdline_user_args(); seed(int(a[1])); var m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame; m.set_process(false); m.league.file = ""; m.daily.list = []; RenderingServer.render_loop_enabled = false; m.where = a[0] if a[0] in Place.COURTS else m.where; if a[0] in Place.VENUES: m.land = Nations.ALL.keys()[3]; m.big = a[0]
	m.play_friendly(1.25); var f: Fives = m.fives; f.by_itself = true; var b: Ball = m.ball
	var dice := RandomNumberGenerator.new(); dice.seed = int(a[1]) * 7; var next := 4.0; var t := 0.0; var k := 0; var was := Vector3.ZERO; var air := []; var outs := []; var far := 0.0; var high := 0.0; var since := 0.0; var bad := 0; var slow := []; var over := 0; var goals := 0
	while t < float(a[2]):
		if a.size() > 3 and t > next and f.phase == "play" and f.laws == null and not f.opening and not b.held: next = t + 9.0; f._drop(); f._since = 0.0; b.kick(dice.randf() * TAU, dice.randf_range(13, 24), dice.randf_range(0.35, 0.8), 0.0); b.spot.y = 0.3; f.last = dice.randi() % 2
		m._idle = 0.0; var y := b.spot.y; var v := b.vel; m.tick(1.0 / 60.0); t += 1.0 / 60.0; k += 1; if k % 4 == 0: await process_frame
		var turned := (absf(b.spot.x) > b.box.x - 0.3 and b.vel.x * v.x < 0.0 or absf(b.spot.z) > b.box.y - 0.3 and b.vel.z * v.z < 0.0) and not b.held
		if turned and not b.out and not (absf(b.spot.x) > b.box.x - 0.3 and absf(b.spot.z) < Goal.W + 0.3) and y > (b.tops.z if absf(b.spot.x) > b.box.x - 0.3 else b.tops.x if b.spot.z < 0.0 else b.tops.y) + 0.02: air.append("%.1f %s" % [t, b.spot])
		if f.overs > over: over = f.overs; outs.append([t, f.laws.kind, b.spot]); since = t; high = 0.0
		if b.out: far = maxf(far, maxf(absf(b.spot.x) - Fives.L, absf(b.spot.z) - Fives.B)); high = maxf(high, b.spot.y)
		if since > 0.0 and f.laws == null and f.phase == "play": slow.append(t - since); since = 0.0
		if since > 0.0 and t - since > 16.0: bad += 1; print("STUCK at %.1f: %s %s" % [t, f.phase, f.laws.kind if f.laws else ""]); since = 0.0
	slow.sort(); var by := {}; for o in outs: by[o[1]] = by.get(o[1], 0) + 1
	print("OVERS %s seed %s: %d in %d s %s, back in play after %.1f s (longest %.1f), furthest %.1f m out, score %d-%d, in the sky %d %s %s" % [m.ground(), a[1], over, t, by, slow[slow.size() / 2] if slow else 0.0, slow[-1] if slow else 0.0, far, f.sides[0].score, f.sides[1].score, air.size(), air.slice(0, 3), "WRONG" if air or bad else "ok"]); quit()
