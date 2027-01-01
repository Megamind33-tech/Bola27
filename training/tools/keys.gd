# five a side by real touches on the glass, and in and out of every drill: does each key do what it says?
extends SceneTree
var m
func _init() -> void: _go()
func touch(i: int, p: Vector2, down: bool) -> void: var e := InputEventScreenTouch.new(); e.index = i; e.position = p; e.pressed = down; m._input(e)
func at(k: String) -> Vector2: return (m.hud.keys[k] as Control).get_global_rect().get_center()
func run(n: int) -> void: for i in n: m.tick(1.0 / 60.0)
func _go() -> void:
	seed(int(OS.get_cmdline_user_args()[0]) if OS.get_cmdline_user_args() else 5); m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame; m.set_process(false); m._start(4); await process_frame; var f = m.fives; var bad := 0
	f._go(f.men[1], Vector3.ZERO); touch(1, at("PASS"), true); run(12); touch(1, at("PASS"), false); var early: int = f.stats.passes[0]; var w := 0
	while f.waits and w < 600: run(1); w += 1
	print("before the whistle nobody kicks (%d), it goes after %.1f s" % [early, (w + 12) / 60.0]); bad += int(early != 0 or w >= 400); var from = m.man; run(50); print("PASS from the kick-off: passes %s, thumb moved on to another man %s" % [f.stats.passes, m.man != from]); bad += int(f.stats.passes[0] < 1 or m.man == from)
	w = 0
	while not f.has(m.man) and w < 200: run(1); w += 1
	run(20); var p0: Vector3 = m.man.position; touch(0, m.hud.stick.position, true); var d := InputEventScreenDrag.new(); d.index = 0; d.position = (m.hud.stick.position + Vector2(88, 0)); m._input(d); run(70); print("STICK right: he went %.1f m that way" % (m.man.position.x - p0.x)); bad += int(m.man.position.x - p0.x < 1.0)
	f._own(m.man, false); m.ball.put(m.man.position + Vector3(0.6, 0, 0)); touch(1, at("SHOOT"), true); run(25); var he = m.man; var k0: int = he.touch.kicks; touch(1, at("SHOOT"), false); var n := 0; var say := "asked %s, he %s, ball %s off" % [he.touch.asked, he.state, m.ball.spot.distance_to(he.position)]
	while n < 90 and he.touch.kicks == k0: run(1); n += 1; if he.ball == null and he.touch.kicks == k0: say += ", LOST at %d" % n; break
	print("SHOOT: struck after %.2f s at %.0f m/s (%s)" % [n / 60.0, m.ball.vel.length(), say]); bad += int(he.touch.kicks == k0); run(30)
	if f.phase != 'play' or f.waits: print("  the shot ended in %s%s: he waits until play goes on" % [f.phase, ' before the whistle' if f.waits else ''])
	w = 0
	while (f.phase != 'play' or f.waits or f.opening) and w < 2400: run(1); w += 1
	touch(0, (m.hud.stick.position + Vector2(88, 0)), false); f._drop(); f._own(f.sides[1].men[2], false); m.man.position = f.sides[1].men[2].position + Vector3(-3.5, 0, 2.0); m.ball.put(f.sides[1].men[2].position + Vector3(-0.6, 0, 0)); run(5); m._names(); var names := func(): return ["PASS", "LOB", "SHOOT", "THROUGH"].map(func(k): return m.hud.keys[k].word)
	print("without the ball the keys say %s" % [names.call()]); bad += int(names.call() != ["PRESS", "SLIDE", "CLEAR", "KEEPER"])
	var who = m.man; touch(1, at("TRICK"), true); touch(1, at("TRICK"), false); print("SWITCH: another man %s" % (m.man != who)); bad += int(m.man == who)
	var gk = f.sides[0].men[0]; f.sides[1].men[2].position = Vector3(-4, 0, 0); m.ball.put(Vector3(-4.6, 0, 0)); var x0: float = gk.position.x; f.last = 1; touch(1, at("THROUGH"), true); run(70); print("KEEPER: he came out %.1f m" % (gk.position.x - x0)); bad += int(gk.position.x - x0 < 1.0); touch(1, at("THROUGH"), false)
	f._drop(); f._own(f.sides[1].men[2], false); f.sides[1].men[2].position = Vector3(6, 0, 0); m.ball.put(Vector3(5.4, 0, 0)); m.man.position = Vector3(0, 0, 1); m.man.facing = PI / 2; run(3); var tries: int = f.sides[0].duel.tries; var won: int = f.stats.won[0]; touch(1, at("PASS"), true); var near := 99.0
	for i in 240: run(1); near = minf(near, m.man.position.distance_to(m.ball.spot)); if f.stats.won[0] > won or f.sides[0].duel.tries > tries: break
	touch(1, at("PASS"), false); print("PRESS held: nearest %.1f m, tackles %d, won %d" % [near, f.sides[0].duel.tries - tries, f.stats.won[0] - won]); bad += int(near > 1.5 and f.sides[0].duel.tries == tries and f.stats.won[0] == won or f.pressing)
	f._drop(); f.kickoff(0); m.ball.put(gk.position + Vector3(0.4, 0, 0)); f.sides[0].keeper.me.grab.at = m.ball.spot; f.sides[0].keeper._take(m.ball); f.opening = false; run(200); m._names(); print("GOALKEEPER has it for 3.3 s: still in his hands %s, keys %s" % [f.hands() != null, names.call()]); bad += int(f.hands() == null)
	bad += int(names.call() != ["THROW", "KICK", "LONG", "THROUGH"])
	touch(0, m.hud.stick.position, true); d.position = (m.hud.stick.position + Vector2(88, 0)); m._input(d); var g0: Vector3 = gk.position; run(40); print("  the stick moves him %.1f m" % gk.position.distance_to(g0)); bad += int(gk.position.distance_to(g0) < 0.3); touch(0, d.position, false)
	touch(1, at("PASS"), true); touch(1, at("PASS"), false); n = 0
	while n < 200 and f.hands(): run(1); n += 1
	run(2); print("  THROW: gone after %.2f s, thumb on the man it is for %s" % [n / 60.0, f.holder == m.man]); bad += int(n >= 200); run(60)
	f._drop(); f.kickoff(0); f.opening = false; m._idle = 60.0; var kicks: int = m.man.touch.kicks; run(600); print("nobody touches the glass for 10 s: his man kicked it %d times by himself" % (m.man.touch.kicks - kicks)); bad += int(f.stats.passes[0] > 1)
	f._drop(); f.kickoff(0); while f.waits: run(1)
	run(30); touch(1, at("THROUGH"), true); run(20); touch(1, at("THROUGH"), false); from = m.man; run(80); print("THROUGH: thumb moved on to another man %s" % (m.man != from)); bad += int(m.man == from)
	f._drop(); f.kickoff(0); f.opening = false; run(2); f._drop(); f.last = 1; m.man.position = Vector3(-14, 0, 2); m.ball.put(Vector3(-11, 0.1, 2.5)); run(1); m._names(); touch(1, at("SHOOT"), true); touch(1, at("SHOOT"), false); var high := 0.0; var out := -99.0
	for i in 200: run(1); high = maxf(high, m.ball.spot.y); out = maxf(out, m.ball.spot.x)
	print("CLEAR: the loose ball went %.1f m high, to x %.1f" % [high, out]); bad += int(high < 1.0 or out < -2.0)
	for i in [0, 4, 1, 4, 2, 4, 3, 4, 0]:
		m._start(i); m._idle = 50.0; run(240); var ok: bool = m._which() == i and m.man.visible and m.pitch.lines.visible == (i != 4) and absf(m.goal.position.x - (Fives.L if i == 4 else 52.5)) < 0.01 and (i == 4) == (m.mate == null); print("%s: %s" % [m.DRILLS[i], "fine" if ok else "WRONG"]); bad += int(not ok)
	print("KEYS ", "all right" if bad == 0 else "%d WRONG" % bad); quit()
