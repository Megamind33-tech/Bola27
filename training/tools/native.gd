# -- [seconds] [seed] : the bones' machine code (native/) beside the scripts it was made from: in a real match each correction is worked out both ways from the same bones, and the largest difference of any joint is printed. Run --headless --fixed-fps 60
extends SceneTree
const KINDS := ["settle", "gaze", "swing", "plant", "arms", "solid", "twist"]
class Side extends SkeletonModifier3D:
	var g; var n; var kind := ""; var after := false; var other; var props := []; var rot := []; var pos := []; var nr := []; var np := []; var used := false; var worst: Dictionary; var man; static var tape := {}
	func bones() -> Array:
		var sk := get_skeleton(); var r := []; var p := []; for i in sk.get_bone_count(): r.append(sk.get_bone_pose_rotation(i)); p.append(sk.get_bone_pose_position(i))
		return [r, p]
	func _process_modification_with_delta(dt: float) -> void:
		var sk := get_skeleton()
		if not after:
			used = g.active and dt > 0.0; if not used: return
			for k in props: n.set(k, g.get(k))
			if kind == "settle" and g._stage == 1: n.change(3.6 / g._rate)
			var b := bones(); rot = b[0]; pos = b[1]
			if kind == "settle":
				man._show(n); var c := bones()
				for i in rot.size():
					var x: Quaternion = rot[i]; var y: Quaternion = c[0][i]; var d := x.angle_to(y); if d > tape.get("a", 0.0): tape.a = d; tape.at = sk.get_bone_name(i); tape.act = man.mind.act; tape.t = man._moment; tape.gait = man.mind.gait
					if d > 0.01: tape[man.mind.act] = tape.get(man.mind.act, 0) + 1
					tape.p = maxf(tape.get("p", 0.0), pos[i].distance_to(c[1][i])); sk.set_bone_pose_rotation(i, x); sk.set_bone_pose_position(i, pos[i])
			n.run(dt); b = bones(); nr = b[0]; np = b[1]
			for i in rot.size(): sk.set_bone_pose_rotation(i, rot[i]); sk.set_bone_pose_position(i, pos[i])
			return
		if not other.used: return
		var b := bones(); var w: Dictionary = worst; w.n = w.get("n", 0) + 1; var most := 0.0
		for i in b[0].size():
			var q: Quaternion = b[0][i]; var m: Quaternion = other.nr[i]; var a := 2.0 * Vector4(q.x, q.y, q.z, q.w).distance_to(Vector4(m.x, m.y, m.z, m.w) * (1.0 if q.dot(m) >= 0.0 else -1.0)); most = maxf(most, a)
			if a > w.get("a", 0.0): w.a = a; w.at = sk.get_bone_name(i); w.t = w.n
			w.p = maxf(w.get("p", 0.0), b[1][i].distance_to(other.np[i]))
		if most > 0.002: w.over = w.get("over", 0) + 1
		if kind == "plant": for i in 2: w.toe = maxf(w.get("toe", 0.0), g.toes[i].distance_to(other.n.toes[i])); if g.down[i] != other.n.down[i]: w.down = w.get("down", 0) + 1
func _init() -> void: _go()
func _go() -> void:
	var a := OS.get_cmdline_user_args(); seed(int(a[1]) if a.size() > 1 else 5); Runner.native = false; var m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame; m.set_process(false); m._start(4); m.fives.by_itself = true; m = m.fives; Runner.native = false
	var W := {}; for k in KINDS: W[k] = {}
	for r in m.men:
		for k in KINDS:
			var g = r.wear if k == "twist" else r.get(k); var n = ClassDB.instantiate("Body" + k.capitalize()); n.active = false; r.skel.add_child(n); var s := Side.new(); var e := Side.new()
			for v in g.get_property_list(): if v.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and v.name not in ["toes", "down"] or v.name == "down" and k == "gaze": if n.get(v.name) != null or v.name in ["ball", "any"]: s.props.append(v.name)
			s.man = r; if k == "settle": Runner._learn(n, r.body.find_children("*", "AnimationPlayer", true, false)[0])
			s.g = g; s.n = n; s.kind = k; e.g = g; e.kind = k; e.after = true; e.other = s; e.worst = W[k]; r.skel.add_child(s); r.skel.move_child(s, g.get_index()); r.skel.add_child(e); r.skel.move_child(e, g.get_index() + 1)
			if r == m.men[0]: print(k, " ", s.props)
	for i in int(float(a[0]) * 60.0) if a else 900: m.main._idle = 50.0; m.main.tick(1.0 / 60.0); await process_frame
	for k in KINDS: print("%-7s %s" % [k, W[k]])
	print("poses   ", Side.tape); quit()
