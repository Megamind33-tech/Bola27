extends SceneTree
## A career as a goalkeeper: shots are struck at the man under the thumbs, who does nothing, dives in time, or dives to the wrong side; then he plays the ball out.
## godot --headless --path game -s tests/test_keeper.gd [-- shots]   (180 take about six minutes; fewer say little, the count swings by chance)
const DIVE := 32768
var F
func _init() -> void: _go()
func _go() -> void:
	await process_frame
	F = load("res://scripts/fixture.gd"); F.all(); F.set_up(F.clubs[10], F.clubs[40]); var a := OS.get_cmdline_user_args(); var n := int(a[0]) if a.size() else 180; var failed := 0
	var got := {}
	for how: String in ["computer", "still", "quick", "dive", "wrong"]: got[how] = _shots(how, n); print("%-9s lets in %d of %d on target, holds %d" % [how, got[how][0], n, got[how][1]])
	for q: Array in [[got.dive[0] < got.still[0], "diving in time saves more than standing still"], [got.wrong[0] > got.dive[0], "the wrong way is worse than the right one"], [got.quick[0] <= got.computer[0] + n / 6, "a quick thumb keeps goal nearly as well as the computer"], [got.dive[0] <= got.still[0] - n / 6, "one a sixth of a second late still saves plenty"], [got.dive[0] > 0, "and still is beaten now and then"]]: print("PASS " if q[0] else "FAIL ", q[1]); failed += int(not q[0])
	var out := _plays_out(); print("PASS " if out[0] >= 4 and out[1] == out[0] and out[2] * 10 >= out[1] * 6 else "FAIL ", "he holds the ball %d times and lets it go %d times when told to, %d to a team-mate" % out); failed += int(out[0] < 4 or out[1] < out[0] or out[2] * 10 < out[1] * 6)
	quit(failed)
func _core(human: bool, seed_: int) -> Object:
	var c: Object = ClassDB.instantiate("MatchCore"); c.data(FileAccess.get_file_as_bytes("res://assets/match.bin").decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP)); var p = load("res://scripts/player.gd").new(); root.add_child(p); c.body(p.bones()); p.queue_free()
	for side in 2:
		c.shape(side, F.posts(side)); var s := PackedFloat32Array(); var f: Dictionary = F.sides[side]
		for i in 11: s.append_array([-9.0, -9.0]); s.append_array(F.sheet(f.men[i], F.FORMS[f.form][i][3]))
		c.team(side, s)
	c.only(0 if human else -1); c.start(seed_, 0.75, 0.75, 9000.0, human); return c
func _run(c: Object, t: float) -> PackedFloat32Array:
	for i in int(t * 60.0): c.run(1.0 / 60.0)
	return c.read()
## A single match swings by a third either way with the men who happen to stand about, so the shots are spread over three.
func _shots(how: String, n: int) -> Array:
	var all := [0, 0]
	for k: int in [11, 21, 31]: var x := _series(how, n / 3, k); all[0] += x[0]; all[1] += x[1]
	return all
func _series(how: String, n: int, seed_: int) -> Array:
	var c := _core(how != "computer", seed_); var r := RandomNumberGenerator.new(); r.seed = seed_; var let := 0; var held := 0; var s := _run(c, 6.0)
	for k in n:
		for w in 1200: # play must be on
			if s[9] > 0.5 and s[10] < 0.5 and s[18] < 0.5 and s[24 + 10] < 1.5: break
			if s[24 + 10] > 1.5 and w % 60 == 0: c.kick(4, 0.8)
			c.input(0, 0, 0); s = _run(c, 1 / 60.0)
		c.input(0, 0, 0); c.toss(PackedFloat32Array([-10.0, 0.0, 0.11, 0.0, 0.0, 0.0])); s = _run(c, 1.6) # time to take his place
		var from := Vector2(r.randf_range(-36, -30), r.randf_range(-9, 9)); var to := Vector2(-52.5, r.randf_range(-3.2, 3.2)); var v := r.randf_range(17.0, 25.0); var go := (to - from).normalized() * v; var fly := from.distance_to(to) / v
		c.toss(PackedFloat32Array([from.x, from.y, 0.15, go.x, go.y, 4.905 * fly + r.randf_range(0.0, 1.7) / fly])); var was: float = s[8]; var y: float = s[24 + 2]; var got_ := false
		for i in 150:
			var side := signf(to.y - y); c.input(0.0, side * 0.9 if how in ["dive", "quick"] else -side * 0.9 if how == "wrong" else 0.0, DIVE if how in ["dive", "wrong"] and i == 10 or how == "quick" and i == 4 else 0); c.run(1 / 60.0); s = c.read()
			if s[24 + 10] > 1.5: got_ = true
		let += int(s[8] > was); held += int(got_)
	c.stop(); c.free(); return [let, held]
func _plays_out() -> Array:
	var c := _core(true, 3); var s := _run(c, 6.0); var gone := 0; var reached := 0; var holds := 0
	for k in 90: # a ball his own man kicked last he may not pick up, so not every one of these ends in his arms
		if holds == 14: break
		for w in 1200:
			if s[9] > 0.5 and s[10] < 0.5 and s[18] < 0.5 and s[17] == 1.0: break
			if s[9] > 0.5 and w % 90 == 0: c.kick(1, 0.5)
			elif s[10] > 0.5 and w % 60 == 0: c.kick(1, 0.5)
			s = _run(c, 1 / 60.0)
		c.toss(PackedFloat32Array([s[24 + 1] + 7.0, s[24 + 2], 0.2, -7.0, 0.0, 0.0])) # it rolls into his arms
		for w in 200:
			s = _run(c, 1 / 60.0)
			if s[24 + 10] > 1.5: break
		if s[24 + 10] < 1.5: continue
		holds += 1; s = _run(c, 0.8); c.input(1.0, 0.3, 0); c.kick([1, 4, 2][holds % 3], 0.6)
		for w in 300:
			s = _run(c, 1 / 60.0)
			if s[24 + 10] < 1.5: break
		if s[24 + 10] > 1.5: continue
		gone += 1; c.input(0, 0, 0)
		var ok := 1 # good if none of theirs is on it first and it stays on the pitch: until one of his own has it at his feet, or for three seconds
		for w in 180:
			s = _run(c, 1 / 60.0); var by := -1
			for i in range(1, 22): if s[24 + i * 104 + 10] > 0.5: by = i
			if s[17] == 1.0 or by > 10 or s[9] < 0.5: ok = 0; break
			if by > 0: break
		reached += ok
	c.stop(); c.free(); return [holds, gone, reached]
