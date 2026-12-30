extends SceneTree
## The limit is a guard, not a claim of perfection: 234 to 337 in ten thousand before joints had speed limits, 24 to 43 after. What is left is mostly the chest and head in quick turns.
## Every picture of every man: does any part of him jump? Turns of the trunk and head, and hands and feet against the hips, one picture to the next.
## godot --headless --path game -s tests/test_snaps.gd [-- seed seconds how_many_to_list]
const WATCH := ["hips", "chest", "head", "thigh_L", "thigh_R", "uparm_L", "uparm_R"]
func _init() -> void: _go()
func _go() -> void:
	await process_frame
	var a := OS.get_cmdline_user_args(); var F = load("res://scripts/fixture.gd"); F.all(); F.minutes = 6.0; F.human = -1; F.set_up(F.clubs[0], F.clubs[5]); F.night = false; var sd := int(a[0]) if a.size() else 7; seed(sd)
	var g = load("res://main.tscn").instantiate(); root.add_child(g); g.set_physics_process(false); g.set_process(false); g.demo = true; await process_frame; g.new_match(false, sd)
	var was := []; was.resize(22); var bad := []; var seen := 0; var over := {}; var speeds := {}; var acts := {}
	for n: String in WATCH: over[n] = 0; speeds[n] = PackedFloat32Array()
	over["drop"] = 0; var held := []; held.resize(22); held.fill(0)
	for f in int((float(a[1]) if a.size() > 1 else 40.0) * 60):
		g._physics_process(1.0 / 60.0); g._camera(0.08)
		for i in 22:
			var p = g.squad[i]; var now := {h = p.body.get_bone_global_pose(0).origin.y, act = int(g.s[24 + i * 104 + 5])}
			for n: String in WATCH: now[n] = (p.global_basis.orthonormalized() * p.body.get_bone_global_pose(p.body.find_bone(n)).basis.orthonormalized()).get_rotation_quaternion()
			if was[i] != null and g.set_piece == "" and g._reset <= 0.0 and f > 30:
				seen += 1; var worst := 0.0; var where := ""; var drop: float = absf(now.h - was[i].h)
				for n: String in WATCH:
					var d := rad_to_deg((was[i][n] as Quaternion).angle_to(now[n])); var limit := 11.0 if n in ["hips", "chest"] else 13.0 if n == "head" else 22.0 # 660, 780 and 1320 degrees a second: quicker than any footballer
					if f % 3 == 0: speeds[n].append(d)
					if d > limit:
						over[n] += 1
						if d / limit > worst: worst = d / limit; where = "%s %.0f deg" % [n, d]
				if drop > 0.045: over.drop += 1; if drop / 0.045 > worst: worst = drop / 0.045; where = "hips %.0f cm" % (drop * 100.0)
				if worst > 0.0: acts[now.act] = acts.get(now.act, 0) + 1; bad.append([worst, "%d man %d act %d->%d  %s" % [f, i, was[i].act, now.act, where]])
			was[i] = now
	bad.sort_custom(func(x, y): return x[0] > y[0])
	for k in mini(int(a[2]) if a.size() > 2 else 12, bad.size()): print("%.1f  %s" % bad[k])
	for n: String in WATCH: speeds[n].sort(); print("%-8s jumps %4d   99.9%% of pictures under %.1f deg" % [n, over[n], speeds[n][int(speeds[n].size() * 0.999)]])
	var rate := 10000.0 * bad.size() / maxf(seen, 1); print("hips drop ", over.drop, "   by what he is doing ", acts); print("%s %.1f pictures in ten thousand hold a jump (%d of %d)" % ["PASS" if rate < 60.0 else "FAIL", rate, bad.size(), seen]); quit(int(rate >= 60.0))
