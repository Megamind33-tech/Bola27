# every recording worn by the master: feet, grass, joints and stretched cloth. -- part of parts
extends SceneTree
var under := 0.0
var toe := 0.0
var wrung := 0.0
var ww := ''
var uw := ''
var turn := 0.0
var tw := ''
var was := []
func _init() -> void: _go()
func _go() -> void:
	var a := OS.get_cmdline_user_args(); var m = load("res://main.tscn").instantiate(); m.drill = "run"; root.add_child(m); await process_frame; m.set_process(false); m.give(false); var r = m.man; r.position = Vector3(0, 0, 4); var w = r.wear; var mn: Skeleton3D = w.man
	var p: AnimationPlayer = r.body.find_children("*", "AnimationPlayer", true, false)[0]; var acts: Array = r.ACTS
	var cloth := []
	for n in ["Shirt", "Shorts", "Socks", "BodySkin"]:
		var mi: MeshInstance3D = r.form.find_child(n, true, false); var ar := mi.mesh.surface_get_arrays(0); var e := {}; var ix: PackedInt32Array = ar[Mesh.ARRAY_INDEX]
		for i in range(0, ix.size(), 3): for k in 3: e[Vector2i(mini(ix[i + k], ix[i + (k + 1) % 3]), maxi(ix[i + k], ix[i + (k + 1) % 3]))] = true
		cloth.append([n, ar[Mesh.ARRAY_VERTEX], ar[Mesh.ARRAY_BONES], ar[Mesh.ARRAY_WEIGHTS], e.keys(), mi.skin])
	for ai in range(int(a[0]), acts.size(), int(a[1])):
		var act: String = acts[ai]; var lg: float = p.get_animation(act).length; r.settle.change(0.0); r.tree.set("parameters/pick/transition_request", act); under = 9.0; wrung = 0.0; uw = ""; toe = 0.0; var st := 0.0; var sw := ""; var hand := 0.0; turn = 0.0; tw = ""; was = []
		var see := func():
			var gl := mn.global_transform
			for b in w._b.size(): if not "Eye" in mn.get_bone_name(b): 
				var h: float = (gl * mn.get_bone_global_pose(b).origin).y; if h < under: under = h; uw = mn.get_bone_name(b)
			for q in [["LeftToes", "L Toe0"], ["RightToes", "R Toe0"]]: toe = maxf(toe, (gl * mn.get_bone_global_pose(w._id[q[0]]).origin - r.skel.global_transform * r.skel.get_bone_global_pose(r.skel.find_bone("Bip01 " + q[1])).origin).length())
			for b in w._roll: if absf(w._roll[b]) > wrung: wrung = absf(w._roll[b]); ww = mn.get_bone_name(b)
			var now := []; for b in w._b.size(): now.append(mn.get_bone_pose_rotation(b))
			if was.size(): for b in range(2, now.size()): var d: float = rad_to_deg((now[b] as Quaternion).angle_to(was[b])); if d > turn: turn = d; tw = mn.get_bone_name(b)
			was = now
		w.did.connect(see)
		for f in range(0, int(lg * 60) + 1):
			r.tree.set("parameters/%s_at/seek_request" % act, f / 60.0); r.tree.advance(1 / 60.0); r.skel.advance(1 / 60.0); await process_frame
			if f % 6: continue
			for c in cloth:
				var bm := []; for b in c[5].get_bind_count(): bm.append(mn.get_bone_global_pose(mn.find_bone(c[5].get_bind_name(b)) if c[5].get_bind_name(b) != &"" else c[5].get_bind_bone(b)) * c[5].get_bind_pose(b))
				var v := PackedVector3Array(); var n: int = c[1].size(); v.resize(n); var per: int = c[2].size() / n
				for i in n:
					var s := Vector3.ZERO
					for k in per:
						var we: float = c[3][i * per + k]; if we > 0.0: s += bm[c[2][i * per + k]] * c[1][i] * we
					v[i] = s
				for e in c[4]: var d: float = v[e.x].distance_to(v[e.y]) - c[1][e.x].distance_to(c[1][e.y]); if d > st: st = d; sw = "%s @%.2f y %.2f x %.2f" % [c[0], f / 60.0, c[1][e.x].y, c[1][e.x].x]
		w.did.disconnect(see)
		print("WRUNG %3.0f %s %s" % [rad_to_deg(wrung), ww, act]); print("%-14s under %5.1f cm %-20s  toe %4.1f  turn %3.0f %-20s stretch %4.1f cm %s" % [act, under * 100, uw, toe * 100, turn, tw, st * 100, sw])
	quit()
