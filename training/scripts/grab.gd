extends SkeletonModifier3D
## His hands go to the ball. The recording brings them near it; the arms reach the last few centimetres, elbows keeping to their side.
var at := Vector3.ZERO ## the middle of the ball, in the world
var hands := [0.0, 0.0] ## which hands go to it, 0..1: left, right
var ahead := Vector3(0, 0, 1)
var _w := [0.0, 0.0]
var _in := Vector3.ZERO
const PALM := 12.5 ## from the middle of the ball to the root of his middle finger, in centimetres

func _process_modification_with_delta(dt: float) -> void:
	var sk := get_skeleton(); if dt <= 0.0: return
	for i in 2: _w[i] = move_toward(_w[i], hands[i], dt * (9.0 if hands[i] > _w[i] else 4.0))
	if maxf(_w[0], _w[1]) <= 0.0: return
	if maxf(hands[0], hands[1]) > 0.0: _in = sk.global_transform.affine_inverse() * at
	var across := (sk.get_bone_global_pose(sk.find_bone("Bip01 L UpperArm")).origin - sk.get_bone_global_pose(sk.find_bone("Bip01 R UpperArm")).origin).normalized()
	for i in 2:
		if _w[i] <= 0.0: continue
		var s: String = ["Bip01 L ", "Bip01 R "][i]; var u := sk.find_bone(s + "UpperArm"); var f := sk.find_bone(s + "Forearm"); var p := sk.find_bone(s + "Hand")
		var up := sk.get_bone_global_pose(u); var fore := sk.get_bone_global_pose(f); var hand := sk.get_bone_global_pose(p); var palm := sk.get_bone_global_pose(sk.find_bone(s + "Finger2")).origin
		var a := up.origin; var b := fore.origin; var h := hand.origin; var l1 := a.distance_to(b); var l2 := b.distance_to(h)
		var side := (palm - _in).normalized() + across * (0.9 if i == 0 else -0.9); if hands[1 - i] <= 0.0 and _w[1 - i] <= 0.0: side = (palm - _in).normalized() + (a - _in).normalized() * 0.5 # one hand alone goes behind it
		var need := _in + side.normalized() * PALM - palm; need = need.limit_length(34.0) * smoothstep(0.0, 1.0, _w[i]); var t := h + need; t = a + (t - a).limit_length((l1 + l2) * 0.985)
		var d := t - a; var l := maxf(d.length(), absf(l1 - l2) + 0.5); d = d.normalized(); var bend := (b - a) - (b - a).dot(d) * d; if bend.length() < 0.5: bend = -ahead - (-ahead).dot(d) * d
		var x := (l1 * l1 - l2 * l2 + l * l) / (2.0 * l); var e := a + d * x + bend.normalized() * sqrt(maxf(l1 * l1 - x * x, 0.0))
		up.basis = Basis(Quaternion((b - a).normalized(), (e - a).normalized())) * up.basis; fore.basis = Basis(Quaternion((h - b).normalized(), (t - e).normalized())) * fore.basis; fore.origin = e; hand.origin = t
		sk.set_bone_global_pose(u, up); sk.set_bone_global_pose(f, fore); sk.set_bone_global_pose(p, hand)
