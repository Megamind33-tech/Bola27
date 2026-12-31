# -- seed seconds [level] : how the men run in a real match: feet that slide, bodies that point elsewhere, dithering, stop and go
extends SceneTree
const LOW := 0.03
var _step := {}; var _at := {}; var _all := [[], [], [], [], [], [], [], []]
func _init() -> void: go()
func go() -> void:
	var a := OS.get_cmdline_user_args(); seed(int(a[0])); var m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame; m.set_process(false); m.play_friendly(float(a[2]) if a.size() > 2 else 1.25); var f: Fives = m.fives; f.by_itself = true
	var was := {}; var slip := [0.0, 0.0, 0.0, 0.0, 0.0]; var many := [0, 0, 0, 0, 0]; var along := [0.0, 0.0, 0.0, 0.0, 0.0]; var bad := [0, 0, 0, 0, 0]; var skew := [0, 0]; var n := 0; var flips := 0; var pumps := 0; var states := {}; var ids := []; var paces := [0, 0, 0, 0, 0]; var wob := 0.0; var changes := 0
	for i in int(float(a[1]) * 60):
		m._idle = 99.0; m._process(1.0 / 60); await process_frame
		if f.phase != "play": was = {}; continue
		if ids.is_empty(): ids = [f.men[0].skel.find_bone("Bip01 L Toe0"), f.men[0].skel.find_bone("Bip01 R Toe0")]
		for r in f.men:
			if r == f.men[0] or r == f.sides[1].men[0]: continue
			n += 1; states[r.state] = states.get(r.state, 0) + 1; var t := r.skel.global_transform; var p := [t * r.skel.get_bone_global_pose(ids[0]).origin, t * r.skel.get_bone_global_pose(ids[1]).origin]; var v := r.mind.velocity(); var o: Array = was.get(r, [])
			if o:
				if r.state == "move":
					for k in 2: # the stillest moment of each step
						var u: float = Vector2(p[k].x - o[0][k].x, p[k].z - o[0][k].z).dot(Vector2(v.x, v.z).normalized()) * 60; var key := [r, k]
						if p[k].y < 0.05: _step[key] = minf(_step.get(key, 99.0), u); _at[key] = v.length()
						elif _step.has(key): _all[clampi(int(_at[key]), 0, 7)].append(_step[key]); _step.erase(key)
					var b := clampi(int(v.length() / 1.6), 0, 4); paces[b] += 1
					for k in 2: if p[k].y < LOW and o[0][k].y < LOW: var s: float = Vector2(p[k].x - o[0][k].x, p[k].z - o[0][k].z).length() * 60; slip[b] += s; along[b] += Vector2(p[k].x - o[0][k].x, p[k].z - o[0][k].z).dot(Vector2(v.x, v.z).normalized()) * 60; many[b] += 1; bad[b] += int(s > 1.2)
					if v.length() > 1.5: skew[0] += 1; skew[1] += int(absf(wrapf(atan2(v.x, v.z) - r.rotation.y, -PI, PI)) > 0.45)
					if v.length() > 1.0: wob += absf(wrapf(r.rotation.y - o[4], -PI, PI))
				if o[5] != r.state: changes += 1
				var w := r.want; if w.length() > 0.2 and o[1].length() > 0.2 and absf(w.angle_to(o[1])) > 0.7: flips += 1
				var g: float = v.length() - o[2]; if signf(g) != signf(o[3]) and absf(g) > 0.03 and absf(o[3]) > 0.03: pumps += 1
				was[r] = [p, w, v.length(), g if absf(g) > 0.01 else o[3], r.rotation.y, r.state]
			else: was[r] = [p, r.want, v.length(), 0.0, r.rotation.y, r.state]
	var man := n / 60.0; var line := ""
	for b in 5: line += " | %.1f-%.1f m/s: time %d%%, foot slides %.2f (along %.2f), badly %d%%" % [b * 1.6, b * 1.6 + 1.6, 100 * paces[b] / maxi(n, 1), slip[b] / maxi(many[b], 1), along[b] / maxi(many[b], 1), 100 * bad[b] / maxi(many[b], 1)]
	print("GAIT %d man-seconds%s" % [man, line]); print("  body more than 26 degrees off his way %d%%; a man changes his mind sharply every %.1f s, changes action every %.1f s, speed hiccups every %.1f s" % [100 * skew[1] / maxi(skew[0], 1), man / maxi(flips, 1), man / maxi(changes, 1), man / maxi(pumps, 1)]); print("  ", states); var say := "  middle of the step, metres a second the boot still moves (half of them below, half above):"
	for b in 8:
		_all[b].sort(); if _all[b].size() > 4: say += "  %d-%d m/s %.2f (%d)" % [b, b + 1, _all[b][_all[b].size() / 2], _all[b].size()]
	print(say); print("  strides ", Mover.paces, Mover.strides); quit()
