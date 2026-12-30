extends SkeletonModifier3D
## His hands go to the ball. The recording brings them near it; the arms reach the last few centimetres, the palms turn to the ball, the fingers close round it and the wrists bend no further than wrists do.
var at := Vector3.ZERO ## the middle of the ball, in the world
var hands := [0.0, 0.0] ## which hands go to it, 0..1: left, right
var hug := 0.0 ## 1 = he carries it against his chest: a hand on each side, fingers forward, elbows in
var _w := [0.0, 0.0]
var _hug := 0.0
var _in := Vector3.ZERO
const BEND := 0.7
const PALM := 12.5 ## from the middle of the ball to the root of his middle finger, in centimetres
var REACH := 44.0 ## a throw-in asks for more

func _frame(a: Vector3, c: Vector3) -> Basis: a = a.normalized(); c = (c - a * c.dot(a)).normalized(); return Basis(a, c, a.cross(c))

func _process_modification_with_delta(dt: float) -> void:
	var sk := get_skeleton(); if dt <= 0.0: return
	for i in 2: _w[i] = move_toward(_w[i], hands[i], dt * (9.0 if hands[i] > _w[i] else 4.0))
	_hug = move_toward(_hug, hug, dt * 4.0); if maxf(_w[0], _w[1]) <= 0.0: return
	var home := sk.global_transform.affine_inverse(); if maxf(hands[0], hands[1]) > 0.0: _in = home * at
	var across := (sk.get_bone_global_pose(sk.find_bone("Bip01 L UpperArm")).origin - sk.get_bone_global_pose(sk.find_bone("Bip01 R UpperArm")).origin).normalized(); var above := (home.basis * Vector3.UP).normalized(); var ahead := across.cross(above).normalized(); var k := _hug * _hug * (3.0 - 2.0 * _hug)
	for i in 2:
		if _w[i] <= 0.0: continue
		var w := smoothstep(0.0, 1.0, _w[i]); var out := across * (1.0 if i == 0 else -1.0)
		var s: String = ["Bip01 L ", "Bip01 R "][i]; var u := sk.find_bone(s + "UpperArm"); var f := sk.find_bone(s + "Forearm"); var p := sk.find_bone(s + "Hand")
		var up := sk.get_bone_global_pose(u); var fore := sk.get_bone_global_pose(f); var hand := sk.get_bone_global_pose(p); var palm := sk.get_bone_global_pose(sk.find_bone(s + "Finger2")).origin; var row := sk.get_bone_global_pose(sk.find_bone(s + "Finger1")).origin - sk.get_bone_global_pose(sk.find_bone(s + "Finger4")).origin
		var a := up.origin; var b := fore.origin; var h := hand.origin; var l1 := a.distance_to(b); var l2 := b.distance_to(h)
		var side := (palm - _in).normalized() + out * 0.9; if hands[1 - i] <= 0.0 and _w[1 - i] <= 0.0: side = (palm - _in).normalized() + (a - _in).normalized() * 0.5 # one hand alone goes behind it
		side = side.normalized().slerp((out * 0.88 - above * 0.42 - ahead * 0.12).normalized(), k).normalized()
		var need := _in + side * PALM - palm; var near := smoothstep(REACH + 6.0, 12.0, need.length()); need = need.limit_length(REACH) * w
		# the palm on the ball, the fingers along it
		var fd := (palm - h).normalized().lerp(ahead * 0.8 + above * 0.45 - out * 0.1, k); fd = fd - side * fd.dot(side); var turn := Quaternion.IDENTITY
		if fd.length() > 0.1:
			var thumb := fd.cross(side) if i == 0 else side.cross(fd) # where his forefinger lies
			turn = Quaternion.IDENTITY.slerp((_frame(fd, thumb) * _frame(palm - h, row).inverse()).get_rotation_quaternion(), w * near * maxf(0.7, k))
		var t := palm + need - turn * (palm - h); t = a + (t - a).limit_length((l1 + l2) * 0.985)
		var d := t - a; var l := maxf(d.length(), absf(l1 - l2) + 0.5); d = d.normalized(); var was := (b - a).normalized().lerp((out * 0.3 - above - ahead * 0.35).normalized(), k * w); var bend := was - was.dot(d) * d; if bend.length() < 0.05: bend = -above - (-above).dot(d) * d
		var x := (l1 * l1 - l2 * l2 + l * l) / (2.0 * l); var e := a + d * x + bend.normalized() * sqrt(maxf(l1 * l1 - x * x, 0.0)); var arm := Quaternion((h - b).normalized(), (t - e).normalized())
		var line := (t - e).normalized(); var rest := turn * arm.inverse(); var twist := 2.0 * atan2(Vector3(rest.x, rest.y, rest.z).dot(line), rest.w) # the forearm turns half of the way with the hand
		up.basis = Basis(Quaternion((b - a).normalized(), (e - a).normalized())) * up.basis; fore.basis = Basis(line, wrapf(twist, -PI, PI) * 0.5) * Basis(arm) * fore.basis; fore.origin = e; hand.origin = t; hand.basis = Basis(turn) * hand.basis
		var hd := (turn * (palm - h)).normalized(); var by := hd.angle_to(line) - BEND
		if by > 0.0: hand.basis = Basis(hd.cross(line).normalized(), by) * hand.basis
		sk.set_bone_global_pose(u, up); sk.set_bone_global_pose(f, fore); sk.set_bone_global_pose(p, hand)
		if k * w <= 0.0: continue
		for q in ["1", "2", "3", "4"]: # they close round it
			for j in ["", "1", "2"]:
				var n := sk.find_bone(s + "Finger" + q + j); if n < 0: continue
				var g := sk.get_bone_global_pose(n); var axis := (sk.get_bone_global_pose(p).basis * (hand.basis.inverse() * side)).cross(g.origin - hand.origin).normalized(); g.basis = Basis(axis, CURL * k * w) * g.basis; sk.set_bone_global_pose(n, g)
const CURL := 0.16
