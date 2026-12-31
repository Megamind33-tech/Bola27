# -- seed seconds : a match played by the game itself, and men made to slide at the boards: how far does any boot, hand or head go through one?
extends SceneTree
func _init() -> void: go()
func go() -> void:
	var a := OS.get_cmdline_user_args(); seed(int(a[0])); var m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame; m.set_process(false); m.play_friendly(0.97); var f: Fives = m.fives; f.by_itself = true; m.driven = false
	var by := {}; var n := 0; var over := 0; var bones := ["Bip01 L Toe0", "Bip01 R Toe0", "Bip01 L Foot", "Bip01 R Foot", "Bip01 Head", "Bip01 L Hand", "Bip01 R Hand"]; var ids := []
	for i in int(float(a[1]) * 60):
		m._idle = 99.0; m._process(1.0 / 60)
		if i % 90 == 0 and f.phase == "play" and i > 300: # one of them slides at the nearest board
			var r: Runner = f.men[1 + (i / 90) % 3]; if r.state in ["move", "idle"]: r.position.z = signf(r.position.z + 0.01) * (Fives.B - randf_range(1.0, 2.4)); r.mind.pos = r.position; r.mind.facing = 0.0 if r.position.z > 0 else PI; r.mind._enter("slide", 0.0, 0.12)
		await process_frame
		if ids.is_empty(): for b in bones: ids.append(f.men[0].skel.find_bone(b))
		for r in f.men:
			if absf(r.position.z) < Fives.B - 2.5 and absf(r.position.x) < Fives.L - 2.5: continue
			var t := r.skel.global_transform; var w := 0.0
			for b in ids:
				var p := t * r.skel.get_bone_global_pose(b).origin; w = maxf(w, absf(p.z) - Fives.B - 0.08)
				if absf(p.z) > Goal.W + 0.1 and p.y < 1.0 and absf(r.position.z) > Goal.W: w = maxf(w, absf(p.x) - Fives.L - 0.08)
			n += 1; if w > 0.03: over += 1; by[r.state] = maxf(by.get(r.state, 0.0), snappedf(w, 0.01))
	print("WALLS looked %d times, through a board by more than 3 cm %d times, worst by action (m): %s" % [n, over, by]); quit()
