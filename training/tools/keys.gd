# five a side by real touches on the glass, and in and out of every drill: does each key do what it says?
extends SceneTree
var m
func _init() -> void: _go()
func touch(i: int, p: Vector2, down: bool) -> void: var e := InputEventScreenTouch.new(); e.index = i; e.position = p; e.pressed = down; m._input(e)
func at(k: String) -> Vector2: return (m._buttons[k] as Panel).get_global_rect().get_center()
func run(n: int) -> void: for i in n: m.tick(1.0 / 60.0)
func _go() -> void:
	seed(int(OS.get_cmdline_user_args()[0]) if OS.get_cmdline_user_args() else 5); m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame; m.set_process(false); m._start(4); await process_frame; var f = m.fives; var bad := 0
	touch(1, at("PASS"), true); run(12); touch(1, at("PASS"), false); var from = m.man; run(50); print("PASS from the kick-off: passes %s, thumb moved on to another man %s" % [f.stats.passes, m.man != from]); bad += int(f.stats.passes[0] < 1 or m.man == from)
	run(40); var p0: Vector3 = m.man.position; touch(0, Vector2(200, 400), true); var d := InputEventScreenDrag.new(); d.index = 0; d.position = Vector2(290, 400); m._input(d); run(70); print("STICK right: he went %.1f m that way" % (m.man.position.x - p0.x)); bad += int(m.man.position.x - p0.x < 1.0)
	f._own(m.man, false); m.ball.put(m.man.position + Vector3(0.6, 0, 0)); touch(1, at("SHOOT"), true); run(25); var he = m.man; var k0: int = he.touch.kicks; touch(1, at("SHOOT"), false); var n := 0; var say := "asked %s, he %s, ball %s off" % [he.touch.asked, he.state, m.ball.spot.distance_to(he.position)]
	while n < 90 and he.touch.kicks == k0: run(1); n += 1; if he.ball == null and he.touch.kicks == k0: say += ", LOST at %d" % n; break
	print("SHOOT: struck after %.2f s at %.0f m/s (%s)" % [n / 60.0, m.ball.vel.length(), say]); bad += int(he.touch.kicks == k0); run(30)
	touch(0, Vector2(290, 400), false); f._drop(); f._own(f.sides[1].men[2], false); m.ball.put(f.sides[1].men[2].position + Vector3(-0.6, 0, 0)); run(5); var who = m.man; touch(1, at("LOB"), true); touch(1, at("LOB"), false); print("LOB without the ball: another man %s" % (m.man != who)); bad += int(m.man == who)
	m.man.position = f.holder.position + Vector3(-1.3, 0, 0.2) if f.holder else m.man.position; m.man.facing = PI / 2; run(1); var tries: int = f.sides[0].duel.tries; touch(1, at("PASS"), true); touch(1, at("PASS"), false); print("PASS without the ball: tackles %d" % (f.sides[0].duel.tries - tries)); bad += int(f.sides[0].duel.tries == tries and m.man.ball == null)
	for i in [0, 4, 1, 4, 2, 4, 3, 4, 0]:
		m._start(i); m._idle = 50.0; run(240); var ok: bool = m._which() == i and m.man.visible and m.pitch.lines.visible == (i != 4) and absf(m.goal.position.x - (24.0 if i == 4 else 52.5)) < 0.01 and (i == 4) == (m.mate == null); print("%s: %s" % [m.DRILLS[i], "fine" if ok else "WRONG"]); bad += int(not ok)
	print("KEYS ", "all right" if bad == 0 else "%d WRONG" % bad); quit()
