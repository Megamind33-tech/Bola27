# every recording worn by the man who is seen: what goes into the grass, how far cloth and skin are stretched, how thin a limb gets. -- part of parts
extends SceneTree
const Worn = preload("res://tools/worn.gd")
const LIMB := [["Thigh", "Calf"], ["Calf", "Foot"], ["UpperArm", "Forearm"], ["Forearm", "Hand"]]
var seen := [] ## as he is drawn: Godot puts the bones back afterwards
func _init() -> void: _go()
func _go() -> void:
	var a := OS.get_cmdline_user_args(); var m = load("res://main.tscn").instantiate(); m.drill = "run"; root.add_child(m); await process_frame; m.set_process(false); m.give(false); var r = m.man; r.position = Vector3(0, 0, 4); r.see(0)
	var p: AnimationPlayer = r.body.find_children("*", "AnimationPlayer", true, false)[0]; var acts: Array = r.ACTS; var o: Worn = Worn.of(r); var rest := o.all(o.bones(true)); var e := {}
	for i in range(0, o.ix.size(), 3): for k in 3: e[Vector2i(mini(o.ix[i + k], o.ix[i + (k + 1) % 3]), maxi(o.ix[i + k], o.ix[i + (k + 1) % 3]))] = true
	var edges := e.keys(); var rings := []; var sk: Skeleton3D = r.skel; var g := sk.global_transform
	for l in LIMB:
		for s in ["L ", "R "]:
			var p0: Vector3 = g * sk.get_bone_global_rest(sk.find_bone("Bip01 " + s + l[0])).origin; var p1: Vector3 = g * sk.get_bone_global_rest(sk.find_bone("Bip01 " + s + l[1])).origin
			for u0 in [0.15, 0.3, 0.45, 0.6, 0.75, 0.9]:
				var pick := []; for i in o.many:
					var u := (rest[i] - p0).dot(p1 - p0) / (p1 - p0).length_squared(); if absf(u - u0) < 0.07 and rest[i].distance_to(p0 + (p1 - p0) * u) < 0.15: pick.append(i)
				if pick.size() >= 8: rings.append([s + l[0], u0, pick, _wide(pick, rest)])
	var thin := {}; r.wear.did.connect(func(): seen = o.bones())
	for ai in range(int(a[0]), acts.size(), int(a[1])):
		var act: String = acts[ai]; var lg: float = p.get_animation(act).length; r.settle.change(0.0); r.tree.set("parameters/pick/transition_request", act); var under := 9.0; var uw := 0; var ut := 0.0; var st := 0.0; var sw := ""
		for f in int(lg * 60) + 1:
			r.tree.set("parameters/%s_at/seek_request" % act, f / 60.0); r.tree.advance(1 / 60.0); r.skel.advance(1 / 60.0); await process_frame
			if f % 7: continue
			var q := o.all(seen)
			for i in o.many: if q[i].y < under: under = q[i].y; uw = i; ut = f / 60.0
			for x in edges: var d: float = q[x.x].distance_to(q[x.y]) - rest[x.x].distance_to(rest[x.y]); if d > st: st = d; sw = "@%.2f y %.2f x %.2f zone %.1f" % [f / 60.0, rest[x.x].y, rest[x.x].x - r.position.x, o.col[x.x].r]
			for x in rings: var k: float = _wide(x[2], q) / x[3]; if k < thin.get(x[0], [9.0])[0]: thin[x[0]] = [k, "%s t %.2f at %.2f" % [act, f / 60.0, x[1]]]
		print("%-14s under %5.1f cm %-20s  toe  0.0  stretch %4.1f cm %s" % [act, under * 100, "y%.2f,f%.2f@%.2f" % [rest[uw].y, rest[uw].z - r.position.z, ut], st * 100, sw])
	for k in thin: print("SQ %3.0f%% %-26s %s" % [100 * thin[k][0], k, thin[k][1]])
	quit()
func _wide(pick: Array, q: PackedVector3Array) -> float:
	var c := Vector3.ZERO; for i in pick: c += q[i]
	c /= pick.size(); var d := 0.0; for i in pick: d += q[i].distance_to(c)
	return d / pick.size()
