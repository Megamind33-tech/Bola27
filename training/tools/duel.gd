extends SceneTree
func _init() -> void: _go()
func _go() -> void:
	seed(int(OS.get_cmdline_user_args()[0])); var m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame; m.set_process(false); m._duel(true); m._idle = 80.0; var on := 0; var gaps := []; var near := 9.0; var through := 0
	for i in 60 * 90:
		m.tick(1 / 60.0); var pd := 9.0
		if m.man.position.distance_to(m.mate.position) < 1.6: for u in ["Spine2", "Pelvis", "Head"]: for w in ["Spine2", "Pelvis", "Head"]: pd = minf(pd, at(m.man, u).distance_to(at(m.mate, w)) + (0.06 if u == "Head" or w == "Head" else 0.0))
		if pd < 0.27 and m.man.state != "slide" and m.mate.state not in ["down", "hop"]: through += 1
		if i % 200 == 0: await process_frame
		if m.duel.tries != on:
			if on > 0: gaps.append(snappedf(near, 0.01))
			on = m.duel.tries; near = 9.0; if OS.get_cmdline_user_args().size() > 1: print("slide at %.1f %s" % [i / 60.0, m.man.state if m.man.state in m.duel.REACH else "SHOULDER"])
		var sh: Array = m.duel.kinds.get("shoulder", [0, 0]); if sh[0] != get_meta("sh", 0): print("SH %.1f %s" % [i / 60.0, sh]); set_meta("sh", sh[0])
		var k := str(m.duel.ends); if k != get_meta("k", k) and OS.get_cmdline_user_args().size() > 1: print("  %.1f %s %s" % [i / 60.0, m.duel.told, k])
		set_meta("k", k)
		near = minf(near, m.duel.missed)
	print("DUEL tries %d won %d ends %s kinds %s through %d" % [m.duel.tries, m.duel.won, m.duel.ends, m.duel.kinds, through]); quit()

func at(r, b: String) -> Vector3: return r.skel.global_transform * r.skel.get_bone_global_pose(r.skel.find_bone("Bip01 " + b)).origin
