# -- seed tries [nohelp] : a pass to the man under the thumb, and a ball that runs loose past him, while the thumb points somewhere else: how often does he get it? Nobody disturbs him.
extends SceneTree
var m
func _init() -> void: go()
func go() -> void:
	var a := OS.get_cmdline_user_args(); var s0 := int(a[0]) if a else 1; var tries := int(a[1]) if a.size() > 1 else 12; seed(s0); m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame; m.set_process(false); m._start(4); await process_frame; var f: Fives = m.fives; var dice := RandomNumberGenerator.new(); dice.seed = s0; RenderingServer.render_loop_enabled = false
	if a.size() > 2: f.helps = false
	for kind in ["pass", "loose", "theirs"]:
		for off: float in [-1.0, 0.0, 35.0, 70.0, 110.0, 180.0]:
			for fast in [false, true]:
				if off < 0.0 and fast: continue
				var got := 0; var time := 0.0
				for n in tries:
					f.clock = 0.0; f.half = 1; f._drop(); f.kickoff(0); f.opening = false; m._idle = 0.0; var he: Runner = f.sides[0].men[2]; var to: Runner = f.sides[0].men[3]; var way := Vector2.from_angle(dice.randf() * TAU); var far := dice.randf_range(7.0, 11.0); var at := Vector2(dice.randf_range(-3, 3), dice.randf_range(-2, 2))
					to.position = Fives.up(at); to.facing = dice.randf() * TAU; to.pace = 0.0; f.sides[0].men[1].position = Vector3(-15, 0, -8 * signf(at.y)); he.position = Fives.up(at - way * far * 0.75); he.facing = atan2(way.x, way.y)
					var foes := func(): for k in 4: f.sides[1].men[k].position = Vector3(18.5, 0, [0, -7, 7, 4][k]); f.sides[1].men[k].pace = 0.0
					foes.call(); var stick := func(v: Vector2): m._stick = 0 if v != Vector2.ZERO else -1; m._thumb = v.rotated(-m._view_turn())
					if kind == "pass": f._own(he, false); f.ball.put(he.position + Fives.up(way) * 0.5); m.man = he; he.touch.ask("side", dice.randf_range(0.2, 0.5), to, false)
					elif kind == "theirs": # one of them plays it to another past him, half a metre to two and a half away
						var side := way.orthogonal() * dice.randf_range(0.5, 2.5) * (1.0 if dice.randf() < 0.5 else -1.0); he.position = Vector3(-14, 0, 6); f.ball.put(to.position - Fives.up(way * 6.0 - side)); f.ball.kick(atan2(way.x, way.y), dice.randf_range(7.0, 10.0), 0.0, 0.0); f._kicker = f.sides[1].men[1]; f._since = 0.0; f.last = 1; f._lead(to)
					else: f.holder = null; var side := way.orthogonal() * dice.randf_range(0.8, 2.6) * (1.0 if dice.randf() < 0.5 else -1.0); he.position = Vector3(-14, 0, 6); f.ball.put(to.position - Fives.up(way * 5.0 - side)); f.ball.kick(atan2(way.x, way.y), dice.randf_range(4.0, 7.0), 0.0, 0.0); f._kicker = null; f._since = 1.0; f._lead(to)
					var swing := (1.0 if dice.randf() < 0.5 else -1.0) * deg_to_rad(maxf(off, 0.0)); var v := (-way).rotated(swing); var t := 0
					var calm := 0; var ran := 0.0
					while t < 200:
						foes.call(); if m.man != to and f.holder == to: f._lead(to)
						if m.man == to and off >= 0.0: stick.call(v); m.man.sprint = fast
						else: stick.call(Vector2.ZERO)
						m.tick(1.0 / 60.0); t += 1; if t % 8 == 0: await process_frame
						var gap := Fives.flat(f.ball.spot - to.position).length(); calm = calm + 1 if f.has(to) and gap < 1.5 else 0 # his, and it stays with him for half a second
						if f.has(to) and calm == 0 or calm > 0 and gap > 1.5: ran = maxf(ran, gap)
						if calm >= 30: got += 1; time += t / 60.0; break
				stick_off()
				print("GETS %s thumb %s%s: %d of %d, after %.1f s" % [kind, "off" if off < 0.0 else "%d deg" % off, " + sprint" if fast else "", got, tries, time / maxf(got, 1)])
	print("GETS END"); quit()
func stick_off() -> void: m._stick = -1; m._thumb = Vector2.ZERO
