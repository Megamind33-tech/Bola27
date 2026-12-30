extends SkeletonModifier3D
## A boot that has landed stays where it landed until the recording lifts it. Only the leg is adjusted, by a few centimetres, and never the timing.
var toes := [Vector3.ZERO, Vector3.ZERO] ## where the toes ended up, in the world
var down := [false, false]
var _raw := [Vector3.ZERO, Vector3.ZERO]
var _hold := [Vector3.ZERO, Vector3.ZERO]
var _off := [Vector3.ZERO, Vector3.ZERO]
var _ids: Array = []
var _new := true
const REACH := 0.17
func reset() -> void: _new = true
func _process_modification_with_delta(dt: float) -> void:
	var sk := get_skeleton(); if dt <= 0.0: return
	if _ids.is_empty():
		for s in ["L", "R"]: _ids.append(["Thigh", "Calf", "Foot", "Toe0"].map(func(n): return sk.find_bone("Bip01 %s %s" % [s, n])))
	var to_world := sk.global_transform; var to_sk := to_world.affine_inverse()
	for i in 2:
		var id: Array = _ids[i]; var toe := to_world * sk.get_bone_global_pose(id[3]).origin; var v: Vector3 = Vector3.ZERO if _new else (toe - _raw[i]) / dt; _raw[i] = toe
		var flat := Vector2(v.x, v.z).length(); var on: bool = toe.y < (0.055 if down[i] else 0.03) and flat < (3.2 if down[i] else 2.0) and v.y < 0.7
		if on and not down[i]: _hold[i] = toe + _off[i]
		if on:
			var o: Vector3 = _hold[i] - toe; o.y = 0.0
			if o.length() > REACH: on = false
			else: _off[i] = _off[i].lerp(o, 1.0 - exp(-45.0 * dt))
		if not on: _off[i] *= exp(-13.0 * dt)
		down[i] = on; var o: Vector3 = _off[i]; o.y = maxf(0.006 - toe.y, 0.0); toes[i] = toe + o
		if o.length_squared() < 0.000004: continue
		_bend(sk, id, to_sk.basis * o)
	_new = false

func _bend(sk: Skeleton3D, id: Array, shift: Vector3) -> void:
	var hip := sk.get_bone_global_pose(id[0]); var knee := sk.get_bone_global_pose(id[1]); var ankle := sk.get_bone_global_pose(id[2]); var toe := sk.get_bone_global_pose(id[3])
	var a := hip.origin; var b := knee.origin; var c := ankle.origin; var l1 := a.distance_to(b); var l2 := b.distance_to(c); var t := c + shift; var d := t - a; var len := minf(d.length(), maxf((l1 + l2) * 0.998, a.distance_to(c))); d = d.normalized(); t = a + d * len
	var front: Vector3 = hip.basis.orthonormalized() * (sk.get_bone_global_rest(id[0]).basis.orthonormalized().inverse() * Vector3(0, 0, 1)) # a nearly straight knee still knows which way it bends
	var was := (c - a).normalized(); var side := (b - a) - (b - a).dot(was) * was + front * 0.04; side -= side.dot(d) * d; if side.length_squared() < 1e-8: return
	side = side.normalized(); var x := (l1 * l1 - l2 * l2 + len * len) / (2.0 * len); var b2 := a + d * x + side * sqrt(maxf(l1 * l1 - x * x, 0.0))
	hip.basis = Basis(Quaternion((b - a).normalized(), (b2 - a).normalized())) * hip.basis; knee.basis = Basis(Quaternion((c - b).normalized(), (t - b2).normalized())) * knee.basis
	knee.origin = b2; toe.origin += t - c; ankle.origin = t
	sk.set_bone_global_pose(id[0], hip); sk.set_bone_global_pose(id[1], knee); sk.set_bone_global_pose(id[2], ankle); sk.set_bone_global_pose(id[3], toe)
