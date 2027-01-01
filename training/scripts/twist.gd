class_name Twist extends SkeletonModifier3D
## The last touch before he is drawn: a turn of the hand is shared out along the forearm and a turn of the upper arm fades out towards the shoulder, as muscle does, so that no arm is wrung.
var _b := [] ## per side: forearm twist, hand, its rest turn, upper arm twist, upper arm, its rest turn
var _feet := [] ## foot or toe bone, where it ends, how near the ground that may come
var _was := [0.0, 0.0, 0.0, 0.0]
## Four more bones for the skeleton, before anything is bound to it.
static func grow(sk: Skeleton3D) -> void:
	for s in ["L ", "R "]:
		for q in [["Forearm", "ForeTwist"], ["UpperArm", "UpTwist"]]:
			if sk.find_bone("Bip01 " + s + q[1]) < 0: var p := sk.find_bone("Bip01 " + s + q[0]); var i := sk.add_bone("Bip01 " + s + q[1]); sk.set_bone_parent(i, p); sk.set_bone_rest(i, Transform3D.IDENTITY); sk.set_bone_pose(i, Transform3D.IDENTITY)
	for s in ["L ", "R "]:
		for q in HALF:
			if sk.find_bone("Bip01 " + s + q[0]) < 0: var b := sk.find_bone("Bip01 " + (s if q[3] else "") + q[1]); var i := sk.add_bone("Bip01 " + s + q[0]); sk.set_bone_parent(i, b); var r := sk.get_bone_global_rest(b).affine_inverse() * sk.get_bone_global_rest(sk.find_bone("Bip01 " + s + q[2])); sk.set_bone_rest(i, r); sk.set_bone_pose(i, r)
## A bone half way round each big joint, which holds the flesh and the cloth out there: its name, what it hangs on, what it follows, whether that is on his left and right.
const HALF := [["HipHalf", "Pelvis", "Thigh", false], ["KneeHalf", "Thigh", "Calf", true], ["ShoulderHalf", "Spine2", "UpperArm", false], ["ElbowHalf", "UpperArm", "Forearm", true]]
const LIE := [["Pelvis", 0.115], ["Spine1", 0.115], ["Spine2", 0.125], ["L UpperArm", 0.085], ["R UpperArm", 0.085], ["Head", 0.07], ["L Forearm", 0.045], ["R Forearm", 0.045]] ## how thick he is there, in metres
var _half := []
## A back bends all the way up. Where a recording folds it in one place, the rest is given to the joints above; the chest faces as it did, the legs stay.
static var _sp := [] ## his three back joints and his thighs, and how the lowest lies at rest: the same for every man
static func back(sk: Skeleton3D) -> void:
	if _sp.is_empty(): _sp = ["Spine", "Spine1", "Spine2", "L Thigh", "R Thigh"].map(func(n): return sk.find_bone("Bip01 " + n)); _sp.append(sk.get_bone_rest(_sp[0]).basis.get_rotation_quaternion())
	var a: int = _sp[0]; var r: Quaternion = _sp[5]; var q := r.inverse() * sk.get_bone_pose_rotation(a); var w := q.get_angle(); if w > PI: q = -q; w = q.get_angle()
	if w < 0.5: return
	var legs := []; for i: int in [_sp[3], _sp[4]]: legs.append([i, sk.get_bone_global_pose(i)])
	var k := (0.5 + (w - 0.5) * 0.3) / w; var part := Quaternion.IDENTITY.slerp(q, (1.0 - k) * 0.5); var b: int = _sp[1]; var c: int = _sp[2]; var q1 := sk.get_bone_pose_rotation(b)
	sk.set_bone_pose_rotation(a, r * Quaternion.IDENTITY.slerp(q, k)); sk.set_bone_pose_rotation(b, part * q1); sk.set_bone_pose_rotation(c, q1.inverse() * part * q1 * sk.get_bone_pose_rotation(c))
	var g := sk.get_bone_global_pose(a).affine_inverse(); for l in legs: var t: Transform3D = g * l[1]; sk.set_bone_pose_position(l[0], t.origin); sk.set_bone_pose_rotation(l[0], t.basis.orthonormalized().get_rotation_quaternion())
## An arm no higher than this over his shoulder (sine), eased, for a slide: it balances him, it does not point at the sky. how: 0 to 1.
static func lower(sk: Skeleton3D, how: float) -> void:
	var up := sk.global_basis.orthonormalized().inverse() * Vector3.UP
	for s in ["L ", "R "]:
		var i := sk.find_bone("Bip01 " + s + "UpperArm"); var t := sk.get_bone_global_pose(i); var d := (sk.get_bone_global_pose(sk.find_bone("Bip01 " + s + "Forearm")).origin - t.origin).normalized(); var h := asin(clampf(d.dot(up), -1.0, 1.0)); if h < 0.0: continue
		var ax := d.cross(up); if ax.length() < 0.05: ax = sk.get_bone_global_pose(sk.find_bone("Bip01 Spine2")).basis.y.cross(up)
		t.basis = Basis(ax.normalized(), -(h - 0.15 * tanh(h / 0.15)) * how) * t.basis; var par := sk.get_bone_global_pose(sk.get_bone_parent(i)).basis.orthonormalized(); sk.set_bone_pose_rotation(i, (par.transposed() * t.basis.orthonormalized()).get_rotation_quaternion())
func _halves(sk: Skeleton3D) -> void:
	if _half.is_empty():
		for s in ["L ", "R "]: for q in HALF: var b := sk.find_bone("Bip01 " + (s if q[3] else "") + q[1]); var c := sk.find_bone("Bip01 " + s + q[2]); _half.append([sk.find_bone("Bip01 " + s + q[0]), b, c, (sk.get_bone_global_rest(b).affine_inverse() * sk.get_bone_global_rest(c)).basis.orthonormalized().get_rotation_quaternion(), sk.get_bone_parent(c) == b])
	for h in _half:
		var t: Transform3D = sk.get_bone_pose(h[2]) if h[4] else sk.get_bone_global_pose(h[1]).affine_inverse() * sk.get_bone_global_pose(h[2]); var rest: Quaternion = h[3]; var q := rest.inverse() * t.basis.orthonormalized().get_rotation_quaternion(); if q.w < 0.0: q = -q
		var roll := Quaternion(q.x, 0, 0, q.w); q = q * roll.normalized().inverse() if roll.length() > 0.05 else q
		sk.set_bone_pose_position(h[0], t.origin); sk.set_bone_pose_rotation(h[0], rest * Quaternion.IDENTITY.slerp(q, 0.5) * (Quaternion.IDENTITY.slerp(roll.normalized(), 0.3) if roll.length() > 0.05 else Quaternion.IDENTITY))
var _held: Array = [null, null]
func _calm(i: int, v: float) -> float: # muscle does not snap round: at most 17 degrees a picture
	_held[i] = v if _held[i] == null else move_toward(_held[i], v, 0.3); return _held[i]
func _roll(i: int, q: Quaternion) -> float:
	var a := 2.0 * atan2(q.x, q.w); a = _was[i] + wrapf(a - _was[i], -PI, PI)
	if absf(a) > PI * 1.15: a = wrapf(a, -PI, PI)
	_was[i] = a; return a
var far := false ## a small man a long way off, only running: every other time will do, and his hands are nowhere near the grass
var _odd := false
var _kept := []
func _process_modification_with_delta(_dt: float) -> void:
	var sk := get_skeleton()
	if far:
		_odd = not _odd
		if _odd and not _kept.is_empty():
			for k in _kept: sk.set_bone_pose_position(k[0], k[1]); sk.set_bone_pose_rotation(k[0], k[2])
			_ground(sk); return
	if _b.is_empty():
		for s in ["L ", "R "]: var h := sk.find_bone("Bip01 " + s + "Hand"); var u := sk.find_bone("Bip01 " + s + "UpperArm"); _b.append([sk.find_bone("Bip01 " + s + "ForeTwist"), h, sk.get_bone_rest(h).basis.get_rotation_quaternion().inverse(), sk.find_bone("Bip01 " + s + "UpTwist"), u, sk.get_bone_rest(u).basis.get_rotation_quaternion().inverse()])
	if _feet.is_empty():
		for n in ["L ", "R "]: var i := sk.find_bone("Bip01 " + n + "Toe0"); var r := sk.get_bone_global_rest(i); var g0 := sk.global_transform; var o := g0 * r.origin; var a := o - g0 * sk.get_bone_global_rest(sk.get_bone_parent(i)).origin; a.y = 0.0; var tip := o + a.normalized() * 0.085; tip.y = o.y - 0.014; var up := sk.get_bone_parent(i); _feet.append([up, (g0 * sk.get_bone_global_rest(up)).affine_inverse() * o, 0.021]); _feet.append([i, (g0 * r).affine_inverse() * tip, 0.018])
		for n in ["L ", "R "]: # a forearm, a hand and the fingers, the same way
			var c: Array = ["Forearm", "Hand", "Finger2", "Finger22"].map(func(q): return sk.find_bone("Bip01 " + n + q)); var at := c.map(func(q): return sk.get_bone_global_rest(q).origin); var end: Vector3 = at[3] + (at[3] - at[2]).normalized() * 0.025 / sk.global_basis.get_scale().x
			_feet.append([c[0], sk.get_bone_global_rest(c[0]).affine_inverse() * at[1], 0.034]); _feet.append([c[1], sk.get_bone_global_rest(c[1]).affine_inverse() * end, 0.014])
	for i in 2:
		var b: Array = _b[i]; var a := _roll(i * 2, sk.get_bone_pose_rotation(b[1]) * b[2]); sk.set_bone_pose_rotation(b[0], Quaternion(Vector3.RIGHT, a * 0.5))
		a = _roll(i * 2 + 1, b[5] * sk.get_bone_pose_rotation(b[4])); sk.set_bone_pose_rotation(b[3], Quaternion(Vector3.RIGHT, _calm(i, -1.15 * sin(a))))
	_ground(sk)
	_halves(sk); _kept.clear()
	if far:
		for h in _half: _kept.append([h[0], sk.get_bone_pose_position(h[0]), sk.get_bone_pose_rotation(h[0])])
		for b in _b: for i in [0, 3]: _kept.append([b[i], Vector3.ZERO, sk.get_bone_pose_rotation(b[i])])
## He stands on the grass, not in it: in every picture, however far away he is.
func _ground(sk: Skeleton3D) -> void:
	var g := sk.global_transform; var hips := g * sk.get_bone_global_pose(0).origin
	if hips.y < 0.45: # he lies on the grass, not in it
		var up := 0.0
		for q in LIE: up = maxf(up, q[1] - (g * sk.get_bone_global_pose(sk.find_bone("Bip01 " + q[0])).origin).y)
		if up > 0.0: up = minf(up, 0.09) * (1.0 - smoothstep(0.35, 0.45, hips.y)); sk.set_bone_pose_position(0, sk.get_bone_pose_position(0) + g.basis.inverse() * Vector3(0, up, 0))
	elif hips.y > 0.6 and not _feet.is_empty(): # between two recordings a whole foot may dip
		var dip := 0.0; for i in [0, 2]: var ft: Transform3D = g * sk.get_bone_global_pose(_feet[i][0]); dip = maxf(dip, maxf(0.084 - ft.origin.y, 0.034 - (ft * (_feet[i][1] as Vector3)).y))
		if dip > 0.0: sk.set_bone_pose_position(0, sk.get_bone_pose_position(0) + g.basis.inverse() * Vector3(0, minf(dip, 0.1), 0))
	for f in (_feet if hips.y < 0.75 else _feet.slice(0, 4)): # his toes bend up on the grass, they do not go into it
		var t: Transform3D = g * sk.get_bone_global_pose(f[0]); var tip: Vector3 = t * (f[1] as Vector3); if tip.y > f[2]: continue
		var way := tip - t.origin; var l := way.length(); var flat := Vector3(way.x, 0, way.z); if f == _feet[1] or f == _feet[3]: flat += t.basis.orthonormalized() * (sk.get_bone_global_rest(f[0]).basis.orthonormalized().inverse() * Vector3(0, l, 0)); flat.y = 0.0
		if flat.length() < l * 0.25: continue
		var to := flat.normalized() * sqrt(maxf(l * l - pow(minf(t.origin.y - f[2], l * 0.9), 2.0), 0.0)); to.y = f[2] - t.origin.y; var q := Quaternion(way.normalized(), to.normalized()); q = Quaternion.IDENTITY.slerp(q, minf(1.0, 1.25 / maxf(q.get_angle(), 0.001)) * (1.0 if f[2] != 0.021 else smoothstep(0.085, 0.115, t.origin.y)))
		var par := (g * sk.get_bone_global_pose(sk.get_bone_parent(f[0]))).basis.orthonormalized(); sk.set_bone_pose_rotation(f[0], (par.transposed() * Basis(q) * t.basis.orthonormalized()).get_rotation_quaternion())
	if hips.y > 0.6: # a boot on the ground lies flat on it: it does not cut in with its edge
		for k in [0, 2]:
			var t: Transform3D = g * sk.get_bone_global_pose(_feet[k][0]); var way: Vector3 = (t * (_feet[k][1] as Vector3) - t.origin); var side: Vector3 = (t.basis.orthonormalized() * (sk.get_bone_global_rest(_feet[k][0]).basis.orthonormalized().inverse() * Vector3(0, 0, 1))); var may := clampf((t.origin.y + way.y - 0.018) / 0.09, 0.03, 1.0); if absf(side.y) <= may: continue
			way = way.normalized(); var lift := way.cross(side).y; if absf(lift) < 0.3: continue
			var q := Basis(way, clampf((clampf(side.y, -may, may) - side.y) / lift, -0.7, 0.7)); var par := (g * sk.get_bone_global_pose(sk.get_bone_parent(_feet[k][0]))).basis.orthonormalized(); sk.set_bone_pose_rotation(_feet[k][0], (par.transposed() * q * t.basis.orthonormalized()).get_rotation_quaternion())
