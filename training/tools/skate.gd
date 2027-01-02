extends SceneTree
## Do their boots skate? A picture counts when something of a man is on the ground (heel or toe of either foot) and none of it stands still: he glides. Split by movement and by how long it has run. args: seed seconds [why]
func _init() -> void: go()
func go() -> void:
	var a := OS.get_cmdline_user_args(); seed(int(a[0])); var m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame; m.set_process(false); m.league.file = ""; RenderingServer.render_loop_enabled = false; m.play_friendly(1.25); var f: Fives = m.fives; f.by_itself = true; var seen := {}
	for r in f.men:
		var sk: Skeleton3D = r.skel; var ids := ["L Toe0", "R Toe0", "L Foot", "R Foot"].map(func(n): return sk.find_bone("Bip01 " + n))
		sk.skeleton_updated.connect(func(): seen[r] = ids.map(func(i): return sk.global_transform * sk.get_bone_global_pose(i).origin))
	var was := {}; var by := {}; var age := {}; var tot := [0, 0, 0.0]; var ages := {}; var why := {}
	for i in int(float(a[1]) * 60):
		m._idle = 99.0; m._process(1.0 / 60); await process_frame
		if f.phase != "play": was = {}; continue
		for r in f.men:
			if r == f.of(r).men[0] or not seen.has(r): continue
			if r.state in ["slide", "down", "flail", "flailb", "hop"]: was.erase(r); continue
			var p: Array = seen[r]; var key: String = r.mind.act if r.state in ["turn", "cut", "run_start", "run_stop", "kick"] else r.state; var o: Array = was.get(r, []); var same: bool = o and o[1] == key and o[2] == r.mind.serial
			age[r] = age.get(r, 0) + 1 if same else 0; was[r] = [p, key, r.mind.serial]
			if not o: continue
			var low := 9.0; var which := -1
			for k in 4:
				var floor_: float = 0.045 if k < 2 else 0.155 # where toe and ankle are when a boot stands
				if p[k].y < floor_ and o[0][k].y < floor_: var v := Vector2(p[k].x - o[0][k].x, p[k].z - o[0][k].z).length() * 60; if v < low: low = v; which = k
			if which < 0: continue
			var t: Array = by.get_or_add(key, [0, 0, 0.0]); var bad: bool = low > 0.8 and low < maxf(r.pace * 1.2, 1.5) # faster than he goes: that foot swings
			for z in [t, tot]: z[0] += 1; z[1] += int(bad); z[2] += low / 60.0 if bad else 0.0
			var q := "%d-%d" % [age[r] / 6 * 100, age[r] / 6 * 100 + 100] if age[r] < 36 else "later"; var g: Array = ages.get_or_add(q, [0, 0]); g[0] += 1; g[1] += int(bad)
			if bad: var w := "%s pace %d, %s, boot held %s" % [key, int(r.pace), ["toe", "toe", "heel", "heel"][which], r.plant.down[which % 2]]; why[w] = why.get(w, 0) + 1
	var ks := by.keys(); ks.sort_custom(func(x, y): return by[x][1] > by[y][1])
	for k in ks.slice(0, 14): print("  %-14s %5d pictures, gliding %3d %%, %5.1f m in all" % [k, by[k][0], 100 * by[k][1] / by[k][0], by[k][2]])
	for q in ages: print("  ms since it began %-8s %3d %% of %d" % [q, 100 * ages[q][1] / ages[q][0], ages[q][0]])
	if a.size() > 2: var ws := why.keys(); ws.sort_custom(func(x, y): return why[x] > why[y]); for w in ws.slice(0, 16): print("    ", w, " ", why[w])
	print("SKATE %.1f %% of %d pictures with a boot on the ground, %.1f m in %s s" % [100.0 * tot[1] / maxi(tot[0], 1), tot[0], tot[2], a[1]]); quit()
