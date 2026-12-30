extends SceneTree
var Z: Array = []
var spin := 0.0
var f0 := 0.0
## neck.gd -- skill : during drag-backs and running: neck bend (head against chest) forward/sideways in degrees, boot in ball, standing foot slide, biggest jump of hips speed
func _init() -> void: _go()
func _go() -> void:
	var a := OS.get_cmdline_user_args(); var m = load("res://main.tscn").instantiate(); m.drill = "run"; root.add_child(m); await process_frame; m.set_process(false); await process_frame; var r = m.man; var b = m.balls[0]; r.mind.skill = float(a[0]); var sk: Skeleton3D = r.plant.get_skeleton(); var P := {}; var hd := sk.find_bone("Bip01 Head"); var ch := sk.find_bone("Bip01 Spine2"); var pel := sk.find_bone("Bip01 Pelvis"); var rel0: Quaternion = (sk.get_bone_global_rest(ch).basis.orthonormalized().inverse() * sk.get_bone_global_rest(hd).basis.orthonormalized()).get_rotation_quaternion()
	sk.skeleton_updated.connect(func(): Z = [sk.global_transform * sk.get_bone_global_pose(pel).origin, sk.get_bone_global_pose(ch), sk.get_bone_global_pose(hd)])
	for n in 16:
		seed(n); r.position = Vector3(-30, 0, 8); r.facing = PI / 2; r.ball = b; b.put(r.position + Vector3(0.5, 0, 0.1)); r.touch.reset(); r.mind._go("idle", 0.2); r.pace = 0.0; r.mind.timing = 0.0; var way := Vector2(1, 0).rotated(PI + (n % 5 - 2) * 0.2); var h1 := Vector3.ZERO; var v1 := Vector3.ZERO; var bv := Vector3.ZERO; var bp := Vector3.ZERO; var since := 99; var was := [false, false]; var ft := [Vector3.ZERO, Vector3.ZERO]
		for i in 150 + n * 2 + 90:
			r.want = (way if i >= 150 + n * 2 else Vector2(1, 0)) * 0.85; r.step(1 / 60.0); await process_frame
			var g := (Z[0] as Vector3); var v := (g - h1) * 60.0; var q := ((Z[1] as Transform3D).basis.orthonormalized().inverse() * (Z[2] as Transform3D).basis.orthonormalized()).get_rotation_quaternion() * rel0.inverse(); var bend := rad_to_deg(q.get_angle()); if bend > 180: bend = 360 - bend
			if r.state == "drag": spin = maxf(spin, rad_to_deg(absf(wrapf(r.mind.facing - f0, -PI, PI))) * 60)
			f0 = r.mind.facing
			since = 0 if r.state == "drag" else since + 1; var k := "drag" if since == 0 else "after" if since < 20 else "run"
			if i > 100:
				var e: Array = P.get(k, [0.0, 0.0, 0.0, 0, 0.0, 0.0, 0.0]); e[0] = maxf(e[0], bend); e[1] += bend; e[2] += 1.0; e[4] = maxf(e[4], (v - v1).length()); var fwd: float = rad_to_deg(asin(clampf(-(sk.global_transform.basis.orthonormalized() * (Z[2] as Transform3D).basis.orthonormalized() * sk.get_bone_global_rest(hd).basis.orthonormalized().inverse() * Vector3.UP).y, -1, 1))) + 90.0; e[5] = maxf(e[5], fwd)
				if a.size() > 1 and k == "drag" and n < 8 and bend > 50: print("BEND n %d t %.2f bend %.0f down %.2f" % [n, r.mind.t, bend, r.gaze.down])
				for f in 2:
					var d: Vector3 = r.plant.toes[f] - b.position; if d.length() < 0.115 and d.y < 0.1:
						e[3] += 1
						if a.size() > 1 and k == 'drag': print('IN n %d t %.2f foot %s dist %.3f y %.2f pull %d' % [n, r.mind.t, 'sole' if f == r.plant.sole_foot else 'standing', d.length(), d.y, r.touch._pull])
					if r.plant.down[f] and was[f] and r.plant.toes[f].y < 0.05:
						if a.size() > 1 and k == "drag" and n < 8 and Vector2(r.plant.toes[f].x - ft[f].x, r.plant.toes[f].z - ft[f].z).length() > 0.02: print("SLIDE n %d t %.2f foot %d sole %d by %.3f y %.3f" % [n, r.mind.t, f, r.plant.sole_foot, Vector2(r.plant.toes[f].x - ft[f].x, r.plant.toes[f].z - ft[f].z).length(), r.plant.toes[f].y])
						e[6] = maxf(e[6], Vector2(r.plant.toes[f].x - ft[f].x, r.plant.toes[f].z - ft[f].z).length() * 60.0)
					ft[f] = r.plant.toes[f]; was[f] = r.plant.down[f]
				P[k] = e
			h1 = g; v1 = v
	for k in P: print("NECK %s bend worst %.0f mean %.0f deg | head off upright worst %.0f | boot in ball %d of %d | hips speed jump %.2f m/s a frame | planted boot slides %.2f m/s" % [k, P[k][0], P[k][1] / P[k][2], P[k][5], P[k][3], P[k][2], P[k][4], P[k][6]])
	print("NECK fastest turn in a drag-back %.0f deg/s" % spin); quit()
