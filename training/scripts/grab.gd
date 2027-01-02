extends SkeletonModifier3D
## His hands go to the ball. The recording brings them near it; the arms reach the last few centimetres, the palms turn to the ball, the fingers close round it and the wrists bend no further than wrists do.
var at := Vector3.ZERO ## the middle of the ball, in the world
var hands := [0.0, 0.0] ## which hands go to it, 0..1: left, right
var hug := 0.0 ## 1 = he carries it against his chest: a hand on each side, fingers forward, elbows in
var empty := 0.0 ## 1 = he went for it and has nothing: his hands do not close on the air, they come apart
var close := [0.0, 0.0] ## how far he closes each hand when there is nothing in it: every joint of his fingers, in radians; under 0 he opens it
var wide := 0.0 ## and how far he spreads his fingers
var _close := [0.0, 0.0]
var _wide := 0.0
var easy := 0.0 ## 1 = no hand of his bends at the wrist further than an easy arm lets it
var _easy := 0.0
var _empty := 0.0
var _drop := 0.0 ## then his arms come down
var _w := [0.0, 0.0]
var _hug := 0.0
var _in := Vector3.ZERO
const BEND := 0.7
var PALM := 12.5 ## from the middle of the ball to the root of his middle finger, in centimetres
var sure := 0.0 ## 1 = what he holds is not a ball: his palms lie on it whatever way they come from
var above_ := 0.0 ## 1 = he holds it over his head: his fingers point up
var REACH := 44.0 ## a throw-in asks for more

## Has he anything to do with his hands? Most men never have.
func busy() -> bool: return hands[0] + hands[1] + _w[0] + _w[1] + empty + _empty + _drop + hug + _hug + easy + _easy > 0.0 or absf(close[0]) + absf(close[1]) + absf(_close[0]) + absf(_close[1]) + wide + _wide > 0.01

func _frame(a: Vector3, c: Vector3) -> Basis: a = a.normalized(); c = (c - a * c.dot(a)).normalized(); return Basis(a, c, a.cross(c))

func _process_modification_with_delta(dt: float) -> void:
	var sk := get_skeleton(); if dt <= 0.0: return
	_empty = move_toward(_empty, empty, dt * (5.0 if empty > _empty else 2.5)); _drop = move_toward(_drop, empty, dt * 1.7); if _empty > 0.0: _part(sk)
	_easy = move_toward(_easy, easy, dt * 6.0); if _easy > 0.0: _wrists(sk)
	for i in 2: _w[i] = move_toward(_w[i], hands[i], dt * (9.0 if hands[i] > _w[i] else 4.0))
	_wide = move_toward(_wide, wide, dt * 1.2)
	for i in 2:
		_close[i] = lerpf(_close[i], close[i], 1.0 - exp(-11.0 * dt)); var free := (1.0 - maxf(_w[i], _easy)) * (1.0 - _empty); if free * (absf(_close[i]) + _wide) < 0.01: continue
		var s: String = ["Bip01 L ", "Bip01 R "][i]; _fingers(sk, s, i, sk.get_bone_global_pose(sk.find_bone(s + "Hand")), _close[i], _wide, free)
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
		var low := smoothstep(0.55, 0.25, at.y) * (1.0 - k) # down on the ground: his hands go behind it and under it, never on top
		if low > 0.0: side = side.normalized().lerp((out * 0.8 - ahead * 0.55 - above * 0.12).normalized(), low)
		side = side.normalized().slerp((out * 0.88 - above * 0.42 * (1.0 - 0.6 * above_) - ahead * 0.12).normalized(), k).normalized()
		var need := _in + side * PALM - palm; var near := maxf(smoothstep(REACH + 6.0, 12.0, need.length()), 0.8 * (1.0 - k)); near = maxf(near, sure); need = need.limit_length(REACH) * w # out of reach or not, his palms look at it
		# the palm on the ball, the fingers along it
		var fd := (palm - h).normalized().lerp(ahead * 0.8 + above * 0.45 - out * 0.1, k); fd = fd.lerp(ahead * 0.55 - above * 0.75 - out * 0.15, low).lerp(above + ahead * 0.15, above_); fd = fd - side * fd.dot(side); var turn := Quaternion.IDENTITY
		if fd.length() > 0.1:
			var thumb := fd.cross(side) if i == 0 else side.cross(fd) # where his forefinger lies
			turn = Quaternion.IDENTITY.slerp((_frame(fd, thumb) * _frame(palm - h, row).inverse()).get_rotation_quaternion(), w * near * maxf(0.7, k))
		var t := palm + need - turn * (palm - h); t = a + (t - a).limit_length((l1 + l2) * 0.985)
		var bow := _elbow(i, up, a, b, h, t, l1, l2, (out * 0.45 - ahead * 0.8 - above * 0.4) if low > k else (out * 0.3 - above - ahead * 0.35), maxf(k * w, 0.75 * low * w)); var e: Vector3 = bow[0]; var arm: Quaternion = (bow[2] as Basis).get_rotation_quaternion()
		var line := (t - e).normalized(); var rest := turn * arm.inverse(); var twist := 2.0 * atan2(Vector3(rest.x, rest.y, rest.z).dot(line), rest.w) # the forearm turns half of the way with the hand
		up.basis = bow[1] * up.basis; fore.basis = Basis(line, clampf(wrapf(twist, -PI, PI), -2.4, 2.4) * 0.5) * Basis(arm) * fore.basis; fore.origin = e; hand.origin = t; hand.basis = Basis(turn) * hand.basis
		var hd := (turn * (palm - h)).normalized(); var by := hd.angle_to(line) - BEND
		if by > 0.0: hand.basis = Basis(hd.cross(line).normalized(), by) * hand.basis
		sk.set_bone_global_pose(u, up); sk.set_bone_global_pose(f, fore); sk.set_bone_global_pose(p, hand)
		if k < 1.0: _fingers(sk, s, i, hand, 0.05, 0.1, w * (1.0 - k)) # open wide for it
		if k * w <= 0.0: continue
		for q in ["1", "2", "3", "4"]: # they close round it
			for j in ["", "1", "2"]:
				var n := sk.find_bone(s + "Finger" + q + j); if n < 0: continue
				var g := sk.get_bone_global_pose(n); var axis := (sk.get_bone_global_pose(p).basis * (hand.basis.inverse() * side)).cross(g.origin - hand.origin).normalized(); g.basis = Basis(axis, CURL * k * w) * g.basis; sk.set_bone_global_pose(n, g)
## An elbow is a hinge, and it always lies the same way in the arm: which way that is, in the bone of his upper arm.
const HINGE: Array[Vector3] = [Vector3(0.0, -0.27, -0.963), Vector3(0.0, 0.29, -0.957)]
## His hand is to go from h to t. Where does the elbow go, and how do both halves of the arm turn? The whole arm turns about the shoulder with its hinge, so that it bends only as an elbow bends. pole: where the elbow would rather point, as far as much.
func _elbow(i: int, up: Transform3D, a: Vector3, b: Vector3, h: Vector3, t: Vector3, l1: float, l2: float, pole: Vector3, much: float) -> Array:
	var d := t - a; var l := maxf(d.length(), absf(l1 - l2) + 0.5); d = d.normalized(); var n0: Vector3 = (up.basis.orthonormalized() * HINGE[i]).normalized()
	var n: Vector3 = Quaternion((h - a).normalized(), d) * n0; n = (n - d * n.dot(d)).normalized(); var like := pole.cross(d)
	if much > 0.0 and like.length() > 0.05: like = like.normalized(); n = n.rotated(d, clampf(n.signed_angle_to(like, d), -1.2, 1.2) * much)
	var x := (l1 * l1 - l2 * l2 + l * l) / (2.0 * l); var e := a + d * x + d.cross(n) * sqrt(maxf(l1 * l1 - x * x, 0.0))
	return [e, _frame(e - a, n) * _frame(b - a, n0).inverse(), _frame(t - e, n) * _frame(h - b, n0).inverse()]

const CURL := 0.16

## A hand that has nothing to do lies nearly in line with its forearm.
func _wrists(sk: Skeleton3D) -> void:
	for i in 2:
		var s: String = ["Bip01 L ", "Bip01 R "][i]; var p := sk.find_bone(s + "Hand"); var hand := sk.get_bone_global_pose(p); var line := (hand.origin - sk.get_bone_global_pose(sk.find_bone(s + "Forearm")).origin).normalized(); var fd := (sk.get_bone_global_pose(sk.find_bone(s + "Finger2")).origin - hand.origin).normalized()
		var by := fd.angle_to(line) - 0.3; var w: float = _easy * (1.0 - _w[i]); if by <= 0.0 or w <= 0.0: continue
		hand.basis = Basis(fd.cross(line).normalized(), by * w) * hand.basis; sk.set_bone_global_pose(p, hand); _fingers(sk, s, i, hand, 0.12, 0.03, w)

## The man who was recorded had caught a ball and held it before him. This one has not: each hand goes out to its own side and a little down, as far as his shoulder and past it.
func _part(sk: Skeleton3D) -> void:
	var g := func(n: String) -> Transform3D: return sk.get_bone_global_pose(sk.find_bone("Bip01 " + n))
	var l: Vector3 = g.call("L UpperArm").origin; var r: Vector3 = g.call("R UpperArm").origin; var across := (l - r).normalized(); var mid := (l + r) / 2.0; var above := (sk.global_transform.basis.inverse() * Vector3.UP).normalized(); var w := smoothstep(0.0, 1.0, _empty)
	for i in 2:
		var s := "L " if i == 0 else "R "; var out := across * (1.0 if i == 0 else -1.0); var u := sk.find_bone("Bip01 " + s + "UpperArm"); var f := sk.find_bone("Bip01 " + s + "Forearm"); var p := sk.find_bone("Bip01 " + s + "Hand")
		var up := sk.get_bone_global_pose(u); var fore := sk.get_bone_global_pose(f); var hand := sk.get_bone_global_pose(p); var a := up.origin; var b := fore.origin; var h := hand.origin; var l1 := a.distance_to(b); var l2 := b.distance_to(h)
		var t := h + out * maxf(33.0 - (h - mid).dot(out), 0.0) * w; var ahead := across.cross(above).normalized(); var bent := smoothstep(0.3, 0.8, (mid - sk.get_bone_global_pose(sk.find_bone("Bip01 Pelvis")).origin).normalized().angle_to(above)) # bent over, an arm that hangs straight would trail on the ground
		t = t.lerp(a + out * 17.0 - above * (l1 + l2) * lerpf(0.86, 0.58, bent) + ahead * lerpf(12.0, 26.0, bent), 0.85 * smoothstep(0.0, 1.0, _drop) * w)
		if t.distance_to(h) < 0.5: continue
		t = a + (t - a).limit_length((l1 + l2) * 0.985); var bow := _elbow(i, up, a, b, h, t, l1, l2, out * 0.5 - above * 0.6 - ahead * 0.6, smoothstep(0.0, 0.35, _drop) * w); var e: Vector3 = bow[0]; var arm: Basis = bow[2]
		up.basis = bow[1] * up.basis; fore.basis = arm * fore.basis; fore.origin = e; hand.basis = arm * hand.basis; hand.origin = e + (t - e).normalized() * l2
		# the hand in line with the forearm, its back outward, as an arm hangs
		var palm := arm * (sk.get_bone_global_pose(sk.find_bone("Bip01 " + s + "Finger2")).origin - h); var row := arm * (sk.get_bone_global_pose(sk.find_bone("Bip01 " + s + "Finger1")).origin - sk.get_bone_global_pose(sk.find_bone("Bip01 " + s + "Finger4")).origin)
		var line := (t - e).normalized(); var fd := palm.normalized().lerp(line, 0.7).normalized(); var back := out * 0.9 + ahead * 0.3 + above * 0.1; back = (back - fd * back.dot(fd)).normalized(); var thumb := fd.cross(back) if i == 0 else back.cross(fd)
		var turn := Quaternion.IDENTITY.slerp((_frame(fd, thumb) * _frame(palm, row).inverse()).get_rotation_quaternion(), w * 0.85); var twist := wrapf(2.0 * atan2(Vector3(turn.x, turn.y, turn.z).dot(line), turn.w), -PI, PI)
		fore.basis = Basis(line, twist * 0.5) * fore.basis; hand.basis = Basis(turn) * hand.basis
		sk.set_bone_global_pose(u, up); sk.set_bone_global_pose(f, fore); sk.set_bone_global_pose(p, hand); _fingers(sk, "Bip01 " + s, i, hand, 0.26, 0.03, w) # and nobody's fingers are straight

## Bends every joint of his four fingers this much further towards the palm, and spreads them this much, as much of it as w.
func _fingers(sk: Skeleton3D, s: String, i: int, hand: Transform3D, curl: float, spread: float, w: float) -> void:
	var fd := (sk.get_bone_global_pose(sk.find_bone(s + "Finger2")).origin - hand.origin).normalized(); var row := sk.get_bone_global_pose(sk.find_bone(s + "Finger1")).origin - sk.get_bone_global_pose(sk.find_bone(s + "Finger4")).origin
	var back := (row.cross(fd) if i == 0 else fd.cross(row)).normalized(); var hinge := back.cross(fd).normalized()
	for q in 4:
		for j in ["", "1", "2"]:
			var n := sk.find_bone("%sFinger%d%s" % [s, q + 1, j]); if n < 0: continue
			var g := sk.get_bone_global_pose(n); g.basis = Basis(hinge, (curl + 0.05 * q * signf(curl)) * w) * g.basis
			if j == "": g.basis = Basis(back, (q - 1.5) * spread * w * (1.0 if i == 0 else -1.0)) * g.basis
			sk.set_bone_global_pose(n, g)
