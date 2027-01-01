# -- seed tries : he runs with the ball a little off his foot and is told to shoot. How long until the boot is at it?
extends SceneTree
var m
func _init() -> void: go()
func run(n: int) -> void: for i in n: m._idle = 0.0; m.tick(1.0 / 60.0)
func go() -> void:
	var a := OS.get_cmdline_user_args(); var d := RandomNumberGenerator.new(); d.seed = int(a[0]); seed(d.seed); m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame; m.set_process(false); m.league.file = ""; m.daily.list = []; m._start(4); await process_frame
	var f: Fives = m.fives; var all := []; var lost := 0; var wide := 0.0; var on := 0; var bins := [[], [], []]
	for q in int(a[1]):
		f._drop(); f.kickoff(0); f.opening = false; f.waits = false; f.phase = "play"; var h: Runner = f.sides[0].men[3]
		for i in [1, 2]: f.sides[0].men[i].position = Vector3(-14, 0, 5.0 * (i * 2 - 3)); f.sides[1].men[i].position = Vector3(-16, 0, 4.0 * (i * 2 - 3))
		f.sides[1].men[3].position = Vector3(-18, 0, 0); f.sides[1].men[0].position = Vector3(Fives.L - 1.0, 0, 0); var face := d.randf_range(-PI, PI); var run_ := Vector2(sin(face), cos(face)); h.position = Vector3(Fives.L - d.randf_range(7.0, 13.0), 0, d.randf_range(-5.0, 5.0)) - Vector3(run_.x, 0, run_.y) * 3.0; h.facing = face; m.man = h; f._own(h, false); m.ball.put(h.position + Vector3(run_.x, 0, run_.y) * 0.5)
		for i in 45: m._stick = 0; m._thumb = run_.rotated(-m._view_turn()); h.sprint = q % 2 == 0; run(1)
		if f.holder != h or f.phase != "play": continue
		var off := Vector2(d.randf_range(0.45, 1.2), 0).rotated(d.randf_range(-PI, PI) if q % 4 == 0 else atan2(cos(h.facing), sin(h.facing)) + d.randf_range(-0.9, 0.9)); m.ball.put(h.position + Vector3(off.x, 0, off.y)); var go_ := h.mind.velocity() * d.randf_range(0.5, 1.15); m.ball.vel = Vector3(go_.x, 0, go_.z); h.touch.left = -1; m._stick = -1; m._thumb = Vector2.ZERO
		var k: int = h.touch.kicks; f.kick("hard", 0.4, false); var t := 0
		while t < 150 and h.touch.kicks == k: run(1); t += 1; if f.holder != h and h.touch.kicks == k: break
		if h.touch.kicks == k: lost += 1; continue
		all.append(t / 60.0); wide = maxf(wide, h.touch.missed); var turn := absf(wrapf(atan2(Fives.L - h.position.x, -h.position.z) - face, -PI, PI)); bins[0 if turn < 1.0 else 1 if turn < 2.0 else 2].append(t / 60.0)
	all.sort(); var mid := func(x: Array) -> String: x.sort(); return "%d: middle %.2f, 1 in 10 %.2f" % [x.size(), x[x.size() / 2], x[x.size() * 9 / 10]] if x else "-"
	print("LATE struck %d, never %d, over 0.8 s %d, over 1.0 s %d, %s | goal ahead %s | to the side %s | behind %s | boot to ball at most %.2f m" % [all.size(), lost, all.filter(func(x): return x > 0.8).size(), all.filter(func(x): return x > 1.0).size(), mid.call(all), mid.call(bins[0]), mid.call(bins[1]), mid.call(bins[2]), wide]); quit()
