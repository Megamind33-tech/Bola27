# -- seed seconds rules : do men stand in each other? From their bones as shown: for how long anything of one man is more than 3 cm inside another's trunk while both are on their feet. Run with --fixed-fps 20.
extends SceneTree
const BITS := [["Bip01 Pelvis", "Bip01 Spine1", 0.13, "trunk"], ["Bip01 Spine1", "Bip01 Neck", 0.145, "trunk"], ["Bip01 Neck", "Bip01 Head", 0.10, "head"], ["Bip01 L Thigh", "Bip01 L Calf", 0.075, "leg"], ["Bip01 R Thigh", "Bip01 R Calf", 0.075, "leg"], ["Bip01 L Calf", "Bip01 L Foot", 0.05, "leg"], ["Bip01 R Calf", "Bip01 R Foot", 0.05, "leg"], ["Bip01 L UpperArm", "Bip01 L Forearm", 0.045, "arm"], ["Bip01 R UpperArm", "Bip01 R Forearm", 0.045, "arm"], ["Bip01 L Forearm", "Bip01 L Hand", 0.037, "arm"], ["Bip01 R Forearm", "Bip01 R Hand", 0.037, "arm"]]
func _init() -> void: go()
func lines(r: Runner) -> Array:
	var o := []; var g: Transform3D = r.skel.global_transform
	for b in BITS: o.append([g * r.skel.get_bone_global_pose(r.skel.find_bone(b[0])).origin, g * r.skel.get_bone_global_pose(r.skel.find_bone(b[1])).origin])
	return o
func go() -> void:
	var a := OS.get_cmdline_user_args(); seed(int(a[0])); var m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame; m.set_process(false); m.league.file = ""; m.show_.wants = 0; RenderingServer.render_loop_enabled = false; m.short = true; m.rules = a[2]; m.play_friendly([0.97, 1.5][int(a[0]) % 2]); var f: Fives = m.fives; f.by_itself = true; f.opening = false
	var bad := {}; var worst := {}; var n := 0; var any := 0; var by := {}; var close := 0
	for t in int(float(a[1]) * 20):
		m._idle = 99.0; m._process(1.0 / 20); await process_frame; if f.phase not in ["play"] or f.waits: continue
		n += 1; var hit := false
		for i in 8: for j in range(i + 1, 8):
			var p: Runner = f.men[i]; var q: Runner = f.men[j]; if p.position.distance_to(q.position) > 1.3: continue
			close += 1; var x := lines(p); var y := lines(q); var w := {}
			for u in x.size(): for v in y.size():
				var c := Geometry3D.get_closest_points_between_segments(x[u][0], x[u][1], y[v][0], y[v][1]); var deep: float = BITS[u][2] + BITS[v][2] - c[0].distance_to(c[1]); if deep > 0.03: var k := "-".join([BITS[u][3], BITS[v][3]] if BITS[u][3] > BITS[v][3] else [BITS[v][3], BITS[u][3]]); w[k] = maxf(w.get(k, 0.0), deep)
			for k in w: bad[k] = bad.get(k, 0) + 1; worst[k] = maxf(worst.get(k, 0.0), snappedf(w[k], 0.01))
			if w.has("trunk-trunk") or w.has("trunk-head") or w.has("head-head") or w.has("trunk-leg") or w.has("trunk-arm"):
				if p.state not in ["slide", "down"] and q.state not in ["slide", "down"]: hit = true
				var s := " ".join([p.state, q.state] if p.state < q.state else [q.state, p.state]); by[s] = by.get(s, 0) + 1
		any += int(hit)
	var o := {}; for k in bad: o[k] = [snappedf(bad[k] / 20.0, 0.1), worst[k]]
	print("BODIES %s: %d s, two within 1.3 m %.1f s, in each other %.2f s | seconds and metres: %s | %s" % [" ".join(a), n / 20, close / 20.0, any / 20.0, o, by]); quit()
