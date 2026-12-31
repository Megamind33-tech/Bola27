# one player: seeds; he calls for the ball whenever a mate has it. Does he ever become another man, and does the ball come?
extends SceneTree
func _init() -> void: go()
func go() -> void:
	var a := OS.get_cmdline_user_args(); seed(int(a[0])); var m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame
	m.set_process(false); m._start(4); await process_frame; var f = m.fives; f.choose(); m.driven = true; var me = m.man; var fps := int(a[1]); var swaps := 0; var calls := 0; var came := []; var asked := -1; var had := 0; var given := 0; var keeperled := 0; var mates := 0; var why := []; var sent := false; var by = null; var path := []; var k0 := 0
	for t in fps * 60:
		m._idle = 0.0; var b = m.ball; swaps += int(m.man != me); var d: Vector2 = f.flat(b.spot - me.position); var g: Vector2 = f.flat(f.sides[0].goal.position - me.position); m._names(); var pass_: String = m._buttons["PASS"].get_meta("label").text
		keeperled += int(f.hands() != null); mates += int(f.holder != null and f.team[f.holder] == 0 and f.holder != me)
		if f.phase == "play" and f.holder == me: had += 1; me.want = Vector2.ZERO if me.touch.coming else g.normalized() * 0.8
		elif f.holder and f.team[f.holder] == 0: me.want = Vector2(0.5, -signf(b.spot.z)) * (0.6 if absf(me.position.z) < 6.0 else 0.0)
		else: me.want = d.normalized() if d.length() > 1.0 else Vector2.ZERO
		if f.holder == me and me.touch.mine() and me.touch.asked == "" and had % (fps * 2) == fps: m._kick("hard" if g.length() < 12.0 else "side", 0.4); given += 1
		if asked < 0 and f.has(f.holder) and f.team[f.holder] == 0 and f.holder != me and pass_ == "CALL": f.wants = 2.5; calls += 1; asked = t; sent = false; by = f.holder; k0 = by.touch.kicks; path = ["%.1f m off, open %.1f, turned %.1f" % [f.flat(by.position - me.position).length(), f._open(b.spot, me.position, f.sides[1]), absf(wrapf(atan2(me.position.x - by.position.x, me.position.z - by.position.z) - by.facing, -PI, PI))]]
		elif asked >= 0 and f.holder == me and f.has(me): came.append(snappedf(float(t - asked) / fps, 0.1)); asked = -1
		elif asked >= 0 and t - asked > fps * 4: why.append(path); asked = -1
		sent = sent or asked >= 0 and f.holder == me and me.touch.coming
		if asked >= 0 and path.size() == 1 and by.touch.asked != "": path.append("asked %.1f" % (float(t - asked) / fps))
		if asked >= 0 and by.touch.kicks > k0: k0 = 9999; path.append("kicked %.1f" % (float(t - asked) / fps))
		if asked >= 0 and f.holder and f.team[f.holder] == 1 and not str(path[-1]).begins_with("theirs"): path.append("theirs %.1f" % (float(t - asked) / fps))
		m.tick(1.0 / fps)
	print("ONE %s: other man %d, keeper led %d, had it %.0f s, mates %.0f s, called %d, came after %s, goals %d:%d  %s" % [a[0], swaps, keeperled, had / float(fps), mates / float(fps), calls, came, f.sides[0].goal.hit, f.sides[1].goal.hit, why]); quit()
