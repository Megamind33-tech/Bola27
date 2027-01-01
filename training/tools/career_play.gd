# -- seed division place : one whole career match, a simple hand plays him: he goes for the ball, runs to goal, passes, shoots, calls. What mark does he get, how does his side do?
extends SceneTree
func _init() -> void: go()
func go() -> void:
	var a := OS.get_cmdline_user_args(); seed(int(a[0])); var m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame; m.set_process(false); var u: Career = m.career; var f: Fives = m.fives
	u.begin("KITE", 4, int(a[2])); u.division = int(a[1]); u.can = u.can.map(func(v): return v + 6.0 * u.division); m.play_contest(u); await process_frame; m.driven = true; var had := 0
	for t in 60 * 420:
		m._idle = 0.0; var me: Runner = m.man; var d: Vector2 = f.flat(m.ball.spot - me.position); var g: Vector2 = f.flat(f.sides[0].goal.position - me.position); var home := Vector2(-7.0 + 5.0 * (u.place - 1), 3.0) - Vector2(me.position.x, me.position.z); me.sprint = false
		if f.phase == "play" and f.holder == me:
			had += 1; me.want = Vector2.ZERO if me.touch.coming else g.normalized() * 0.8
			if me.touch.mine() and me.touch.asked == "" and had % 80 == 60: m._kick("hard" if g.length() < 11.0 else "side", 0.4)
		elif f.holder and f.team[f.holder] == 0:
			var to := Vector2(clampf(m.ball.spot.x + 5.0, -10, 13), -4.0 * signf(m.ball.spot.z)) - Vector2(me.position.x, me.position.z); me.want = to.limit_length(1.0) if to.length() > 1.0 else Vector2.ZERO; if t % 240 == 0: f.wants = 2.5
		else:
			var near: bool = f._nearest(m.ball.spot, 0) == me; var go_: Vector2 = d if near else home; me.want = go_.limit_length(1.0) if go_.length() > 0.6 else Vector2.ZERO; me.sprint = near and d.length() > 5.0
			if near and d.length() < 1.6 and t % 30 == 0: f.press()
		m.tick(1.0 / 60.0); if f.phase == "over": break
	print("PLAYED div %d place %d  %d:%d mark %.1f team %.1f %s learnt %s asked %s" % [u.division + 1, u.place, f.sides[0].score, f.sides[1].score, u.mark, u.team, f.tally, u.learnt, u.task]); quit()
