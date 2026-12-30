extends SceneTree
## ppops.gd -- seconds seed : during passing play, the worst jolts of every joint of both men (degrees change of turning between frames) and foot slide of the standing foot while trapping
func _init() -> void: _go()
func _go() -> void:
	var a := OS.get_cmdline_user_args(); seed(int(a[1])); var m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame; m.set_process(false); var men := [m.man, m.mate]; var N := ["Pelvis", "Spine2", "Head", "L Thigh", "R Thigh", "L Calf", "R Calf", "L Foot", "R Foot", "L UpperArm", "R UpperArm", "L Forearm", "R Forearm"]; var was := [{}, {}]; var spin := [{}, {}]; var W := []; var slip := 0.0; var toe := Vector3.ZERO; var low := 9.0; var pr := []
	for r in men: var q = load("res://tools/probe.gd").new(); q.ids = N.map(func(n): return r.skel.find_bone("Bip01 " + n)); r.skel.add_child(q); pr.append(q)
	for i in int(float(a[0]) * 60):
		m.tick(1.0 / 60.0); await process_frame
		for k in 2:
			var r = men[k]; var sk: Skeleton3D = r.skel
			if pr[k].got.is_empty(): continue
			for n in N:
				var q: Quaternion = pr[k].got[N.find(n)]
				if was[k].has(n):
					var d: Quaternion = q * was[k][n].inverse(); if d.w < 0: d = -d
					var v := d.get_axis() * rad_to_deg(d.get_angle()) if d.get_angle() > 0.0001 else Vector3.ZERO
					if spin[k].has(n) and i > 30: W.append([(v - spin[k][n]).length(), n, r._act, i / 60.0, k, r.touch.trap])
					spin[k][n] = v
				was[k][n] = q
	W.sort_custom(func(x, y): return x[0] > y[0]); var tw := W.filter(func(x): return x[5] > -99); print("PPOPS worst ", W.slice(0, 10)); print("PPOPS while trapping ", tw.slice(0, 5)); quit()
