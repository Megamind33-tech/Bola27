# godot --headless --path . --fixed-fps 60 -s tools/ankles.gd -- [all]: every move of every man, how far his feet bend at the ankle against a man who stands: up (toes towards the shin), side (sole turned), turn (toes out or in), in degrees.
extends SceneTree
var now_ := {}
func seen(sk: Skeleton3D) -> void: for z in ["L", "R"]: now_[z] = bent(sk, z) # as it is drawn: after the last of his modifiers
const MOST := [32.0, 56.0, 30.0, 40.0] ## up, down, side, turn: what an ankle can do, with the little that the shoe gives
func _init() -> void: go()
func bent(sk: Skeleton3D, z: String) -> Array: # as scripts/plant.gd counts it
	var ci := sk.find_bone("Bip01 " + z + " Calf"); var fi := sk.find_bone("Bip01 " + z + " Foot"); var ti := sk.find_bone("Bip01 " + z + " Toe0"); var b0 := sk.get_bone_rest(fi).basis.orthonormalized(); var s0 := sk.get_bone_rest(fi).origin.normalized(); var f0 := b0 * sk.get_bone_rest(ti).origin.normalized(); var x := f0.cross(s0).normalized(); var y := s0.cross(x)
	var now := (sk.get_bone_global_pose(ci).basis.orthonormalized().inverse() * sk.get_bone_global_pose(fi).basis.orthonormalized()) * b0.inverse(); var q := Quaternion(now.orthonormalized()); if q.w < 0.0: q = -q
	var v := q.get_axis() * q.get_angle() if q.get_angle() > 0.0001 else Vector3.ZERO; return [rad_to_deg(-v.dot(x)), rad_to_deg(v.dot(y)), rad_to_deg(v.dot(s0))]
func go() -> void:
	var m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame; m.set_process(false); var r: Runner = m.man; r.ball = null; r.want = Vector2.ZERO; r.step(0.0, false); r.skel.force_update_all_bone_transforms() if r.skel.has_method("force_update_all_bone_transforms") else null
	r.skel.skeleton_updated.connect(seen.bind(r.skel)); r.mind._go("idle", 0.0); for i in 40: r.step(1.0 / 60, true); await process_frame
	for z in ["L", "R"]: print("standing ", z, " ", now_[z])
	var bad := 0; var all := "all" in OS.get_cmdline_user_args(); var names: Array = Mover.clips.keys(); names.sort()
	for k: String in names:
		r.touch.reset(); r.position = Vector3.ZERO; r.mind._go("idle", 0.0); r.step(1.0 / 60, true); await process_frame; r.mind._enter(k, 0.0, 0.0, 1.0); var w := {"up": [0.0, 0.0], "down": [0.0, 0.0], "side": [0.0, 0.0], "turn": [0.0, 0.0]}; var t := 0.0; var n := 0
		while r.state == k or n < 3:
			r.step(1.0 / 60, true); await process_frame; t += 1.0 / 60; n += 1
			for z in ["L", "R"]:
				var b: Array = now_[z]; for q in [["up", b[0]], ["down", -b[0]], ["side", absf(b[1])], ["turn", absf(b[2])]]: if q[1] > w[q[0]][0]: w[q[0]] = [q[1], t, z]
			if n > 200: break
		var ill := ""
		for i in 4: var q: String = ["up", "down", "side", "turn"][i]; if w[q][0] > MOST[i]: ill += "  %s %.0f at %.2f %s" % [q.to_upper(), w[q][0], w[q][1], w[q][2]]
		if ill: bad += 1
		if ill or all: print("%-18s up %3.0f  down %3.0f  side %3.0f  turn %3.0f %s" % [k, w.up[0], w.down[0], w.side[0], w.turn[0], ill])
	print("ANKLES: ", bad, " of ", names.size(), " moves go beyond what an ankle can do"); quit()
