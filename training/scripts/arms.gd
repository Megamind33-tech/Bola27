extends SkeletonModifier3D
## The chest is solid. The recorded people were slimmer than this body, so an arm swung across the front would pass through it:
## the elbow slides round the chest instead, the hand still goes where the recording put it, and nothing else is touched. In centimetres, like the skeleton.
var on := true
var ahead := Vector3(0, 0, 1) ## his front, in the skeleton's own directions
const UPPER := [[1.0, 4.4], [0.8, 4.8], [0.6, 5.2]] ## how far along the bone, and how thick the arm is there
const FORE := [[0.3, 4.2], [0.6, 3.4], [1.0, 3.2], [1.35, 2.6]]
const OUT := 45.0
const BACK := 9.0
var _arm := []
var _chest := -1
var _waist := -1
var _chest_in: Transform3D
var _waist_in: Transform3D
var _mid: Vector3
var _across: Vector3
var _up: Vector3
var _was := [[Vector3.ZERO, Vector3.ZERO], [Vector3.ZERO, Vector3.ZERO]] ## how far each upper arm and forearm is turned out of the way now, seen from the chest
func _process_modification_with_delta(dt: float) -> void:
	if not on: return
	var sk := get_skeleton()
	if _chest < 0: _measure(sk)
	var c := sk.get_bone_global_pose(_chest) * _chest_in; var w := sk.get_bone_global_pose(_waist) * _waist_in
	for i in 2:
		var id: Array = _arm[i]; var side := 1.0 if i == 0 else -1.0
		var up := sk.get_bone_global_pose(id[0]); var fore := sk.get_bone_global_pose(id[1]); var hand := sk.get_bone_global_pose(id[2])
		var a := up.origin; var b := fore.origin; var h := hand.origin; var arm := b - a; var low := h - b
		var view := c.basis.orthonormalized(); var arm2 := _ease(i, 0, arm, _round(a, arm, UPPER, c, w, side), view, dt); var b2 := a + arm2
		# in front the hand stays where it was; behind him the forearm just moves along with the elbow
		var front := smoothstep(-8.0, 4.0, (c.affine_inverse() * b - _mid).dot(ahead)); var low2 := (h + (b2 - b) * (1.0 - front) - b2).normalized() * low.length() if arm2 != arm else low
		low2 = _ease(i, 1, low, _round(b2, low2, FORE, c, w, side), view, dt)
		if arm2 == arm and low2 == low: continue
		up.basis = Basis(Quaternion(arm.normalized(), arm2.normalized())) * up.basis
		var q := Basis(Quaternion(low.normalized(), low2.normalized())); fore.basis = q * fore.basis; fore.origin = b2
		hand.basis = q * hand.basis; hand.origin = b2 + low2
		sk.set_bone_global_pose(id[0], up); sk.set_bone_global_pose(id[1], fore); sk.set_bone_global_pose(id[2], hand)

## Out of the way quickly, back gently: the recorded arm may leave the body through his back in a single frame.
func _ease(i: int, part: int, bone: Vector3, clear: Vector3, view: Basis, dt: float) -> Vector3:
	var q := Quaternion(bone.normalized(), clear.normalized()) if clear != bone else Quaternion.IDENTITY; var turn := q.get_angle()
	var need: Vector3 = view.inverse() * (q.get_axis() * turn) if turn > 0.0005 else Vector3.ZERO; var was: Vector3 = _was[i][part]
	var now := was.lerp(need, 1.0 - exp(-(OUT if need.length() > was.length() else BACK) * dt)); _was[i][part] = now
	return bone.rotated((view * now).normalized(), now.length()) if now.length() > 0.0005 else bone

func _measure(sk: Skeleton3D) -> void:
	var at := func(n: String) -> Transform3D: return sk.get_bone_global_rest(sk.find_bone("Bip01 " + n))
	_chest = sk.find_bone("Bip01 Spine2"); _waist = sk.find_bone("Bip01 Spine1"); _chest_in = at.call("Spine2").affine_inverse(); _waist_in = at.call("Spine1").affine_inverse()
	for s in ["L", "R"]: _arm.append(["UpperArm", "Forearm", "Hand"].map(func(n): return sk.find_bone("Bip01 %s %s" % [s, n])))
	_across = (at.call("L UpperArm").origin - at.call("R UpperArm").origin).normalized(); _up = _across.cross(ahead).normalized()
	if _up.dot(at.call("Neck").origin - at.call("Spine").origin) < 0.0: _up = -_up
	_mid = at.call("Spine2").origin

## Turns a bone about its upper end until no part of it is inside the chest.
func _round(from: Vector3, bone: Vector3, parts: Array, c: Transform3D, w: Transform3D, side: float) -> Vector3:
	var d := bone; var l := bone.length()
	for part in parts:
		var p: Vector3 = from + d * part[0]; var out: Vector3 = _out(p, part[1], c, w, side)
		if out != p: d = (out - from).normalized() * l
	return d

## The nearest place outside the chest for the middle of an arm this thick; p itself if it is clear.
func _out(p: Vector3, thick: float, c: Transform3D, w: Transform3D, side: float) -> Vector3:
	var q := c.affine_inverse() * p - _mid; var frame := c
	if q.dot(_up) < -12.0: frame = c.interpolate_with(w, smoothstep(-12.0, -24.0, q.dot(_up))); q = frame.affine_inverse() * p - _mid
	var u := q.dot(_up); var x := q.dot(_across) * side; var f := q.dot(ahead) - 3.5 # the chest's middle lies a little ahead of the spine
	var in_reach := 1.0 - smoothstep(9.0, 19.0, u); if in_reach <= 0.0: return p
	var wide := 17.2 + thick; var deep := (11.3 if f > 0.0 else 12.3) + thick
	var g := pow(pow(absf(x) / wide, 2.3) + pow(absf(f) / deep, 2.3), 1.0 / 2.3); if g > 1.2: return p
	var push := (maxf(1.0 - g, 0.0) if absf(1.0 - g) > 0.2 else 0.04 * log(1.0 + exp((1.0 - g) / 0.04)) * (1.0 - smoothstep(0.1, 0.2, g - 1.0))) * in_reach
	# outward from a point behind and beyond the middle, so that an arm in front goes ahead and one at the side goes sideways
	var way := Vector2(x + 4.0, f + 5.0); way = way.normalized() if way.length() > 0.5 else Vector2(0, 1)
	var far := lerpf(deep, wide, absf(way.x)); return p + frame.basis.orthonormalized() * ((_across * way.x * side + ahead * way.y) * push * far)
