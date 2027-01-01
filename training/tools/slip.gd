# -- seed seconds : how fast the foot he stands on slides over the ground, for every movement in a real match (cm a second: the middle, and one in ten)
extends SceneTree
func _init() -> void: go()
func go() -> void:
	var a := OS.get_cmdline_user_args(); seed(int(a[0])); var m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame; m.set_process(false); m.league.file = ""; m.play_friendly(1.25); var f: Fives = m.fives; f.by_itself = true; var seen := {}; for r in f.men: var sk: Skeleton3D = r.skel; var ids := [sk.find_bone("Bip01 L Toe0"), sk.find_bone("Bip01 R Toe0")]; sk.skeleton_updated.connect(func(): seen[r] = [sk.global_transform * sk.get_bone_global_pose(ids[0]).origin, sk.global_transform * sk.get_bone_global_pose(ids[1]).origin]) # as he is drawn, after his boots are held to the ground
	var was := {}; var all := {}; var long := {}; var since := {}; var from := {}; var drift := {}
	for i in int(float(a[1]) * 60):
		m._idle = 99.0; m._process(1.0 / 60); await process_frame
		if f.phase != "play": was = {}; continue
		for r in f.men:
			if r == f.men[0] or r == f.sides[1].men[0]: continue
			if not seen.has(r): continue
			var p: Array = seen[r]
			var key: String = r.mind.act if r.state in ["turn", "cut", "run_start", "run_stop", "kick", "idle"] else r.state; var o: Array = was.get(r, [])
			if o and o[2] == key:
				var low := 9.0; for k in 2: if p[k].y < 0.045 and o[k].y < 0.045: low = minf(low, Vector2(p[k].x - o[k].x, p[k].z - o[k].z).length() * 60)
				if low < 9.0: all.get_or_add(key, []).append(low)
				since[r] = since.get(r, 0) + 1
			else:
				if o: long.get_or_add(o[2], []).append(since.get(r, 0))
				since[r] = 0
			for k in 2: # a whole stand: where it landed, how far it went until it lifted
				var id := [r, k]; var on: bool = p[k].y < 0.04 and o and o[2] == key and Vector2(p[k].x - o[k].x, p[k].z - o[k].z).length() * 60 < 2.5
				if on and not from.has(id): from[id] = [p[k], 0, key]
				elif on: from[id][1] += 1; from[id].resize(3); from[id].append(p[k])
				elif from.has(id): var g: Array = from[id]; from.erase(id); if g.size() > 3 and g[1] > 4: drift.get_or_add(g[2], []).append(Vector2(g[3].x - g[0].x, g[3].z - g[0].z).length())
			was[r] = [p[0], p[1], key]
	var ks := all.keys(); ks.sort_custom(func(x, y): return all[x].size() > all[y].size())
	for k in ks.slice(0, 26): var q: Array = all[k]; q.sort(); var l: Array = long.get(k, [0]); l.sort(); print("SLIP %-14s %5d pictures  middle %4d  one in ten %4d cm/s   lasts %.2f s, %d times" % [k, q.size(), q[q.size() / 2] * 100, q[q.size() * 9 / 10] * 100, l[l.size() / 2] / 60.0, l.size()])
	for k in ks.slice(0, 12): if drift.has(k): var q: Array = drift[k]; q.sort(); print("STAND %-14s %4d times  the boot went  middle %4.1f  one in ten %4.1f cm" % [k, q.size(), q[q.size() / 2] * 100, q[q.size() * 9 / 10] * 100])
	quit()
