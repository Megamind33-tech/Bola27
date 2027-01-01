# the power shot: by a real thumb (slid up on SHOOT, and taken back), and against the plain shot from three distances with a goalkeeper: speed, time to the strike, on target, goals. -- seed shots level
extends SceneTree
var m
func _init() -> void: _go()
func touch(i: int, p: Vector2, down: bool) -> void: var e := InputEventScreenTouch.new(); e.index = i; e.position = p; e.pressed = down; m._input(e)
func run(n: int) -> void: for i in n: m.tick(1.0 / 60.0)
func slide(p: Vector2) -> void: var d := InputEventScreenDrag.new(); d.index = 1; d.position = p; m._input(d)
func set_(f: Fives, d: float, z: float) -> void: # a man with the ball this far from goal, the others out of the way
	f._drop(); f.kickoff(0); f.opening = false; f.phase = "play"; var h: Runner = f.sides[0].men[3]
	for i in [1, 2]: f.sides[0].men[i].position = Vector3(-12, 0, 5.0 * (i * 2 - 3)); f.sides[1].men[i].position = Vector3(-10, 0, 4.0 * (i * 2 - 3))
	f.sides[1].men[3].position = Vector3(-8, 0, 0); f.sides[1].men[0].position = Vector3(Fives.L - 1.6, 0, z * 0.1); h.position = Vector3(Fives.L - d, 0, z); h.facing = PI / 2; m.man = h; f._own(h, false); m.ball.put(h.position + Vector3(0.6, 0, 0)); h.want = Vector2(0.5, 0); m._thumb = Vector2.ZERO
func _go() -> void:
	var a := OS.get_cmdline_user_args(); seed(int(a[0]) if a else 1); var shots := int(a[1]) if a.size() > 1 else 16; m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame; m.set_process(false); m.league.file = ""; m.daily.list = []
	m._start(4); await process_frame; var f: Fives = m.fives; var bad := 0; run(5); if a.size() > 2: f.level = float(a[2])
	var at: Vector2 = (m.hud.keys["SHOOT"] as Control).get_global_rect().get_center()
	for back in [false, true]:
		set_(f, 10.0, 1.0); run(4); touch(1, at, true); run(6); slide(at - Vector2(0, 60)); run(4); m.hud.show_(); var hot: bool = m.hud.keys["SHOOT"].hot
		if back: slide(at - Vector2(0, 5))
		var h: Runner = m.man; touch(1, at, false); var said: bool = h.touch.blast; var k: int = h.touch.kicks; for i in 120: run(1); if h.touch.kicks > k: break
		print("thumb up%s: key lit %s, power shot %s, struck %s, %d km/h" % [" and back down" if back else "", hot, said, h.touch.kicks > k, roundi(m.ball.vel.length() * 3.6)]); bad += int(not hot or said == back or h.touch.kicks == k); run(40)
	for d in [7.0, 11.0, 15.0]:
		for blast in [false, true]:
			var n := 0; var v := 0.0; var t := 0.0; var on := 0; var goals := 0; var worst := 0.0
			for q in shots:
				set_(f, d, randf_range(-3.0, 3.0)); run(6); var h: Runner = m.man; var k: int = h.touch.kicks; var g0: int = f.sides[0].score; f.kick("hard", randf_range(0.25, 0.6), false, blast); var w := 0
				while w < 120 and h.touch.kicks == k: run(1); w += 1
				if h.touch.kicks == k: continue
				n += 1; t += w / 60.0; v += m.ball.vel.length() * 3.6; worst = maxf(worst, h.touch.missed); var through := false; var x: float = m.ball.spot.x
				for i in 80:
					run(1); if f.sides[0].score > g0: through = true; break
					if m.ball.vel.x < 3.0: break
				var p: Vector3 = m.ball.spot; goals += int(through); on += int(through or f.sides[1].keeper.told in ["SAVED", "CAUGHT", "TIPPED"] and m.ball.spot.x > 15.0 or absf(p.z) < Goal.W and p.y < Goal.H)
			print("%4.0f m %s struck %d of %d after %.2f s, %d km/h, on target %d, goals %d, boot to ball at most %.2f m" % [d, "POWER" if blast else "plain", n, shots, t / maxi(n, 1), roundi(v / maxi(n, 1)), on, goals, worst]); bad += int(n < shots * 0.8)
	print("POWER " + ("all right" if bad == 0 else "WRONG %d" % bad)); quit()
