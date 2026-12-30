extends SkeletonModifier3D
## What a full-blooded shot has and the recorded one, taken in a small hall, lacks: heel higher on the way back, chest over the ball,
## toes pointed so that the laces hit it, and the leg whipping through nearly straight. Grows with the power of the shot; the strike itself stays where it was.
var over := 9.0 ## seconds since the strike; below 0 = before it
var foot := 1
var force := 0.0 ## 0 = nothing added, 1 = as hard as he can
var side := Vector3.RIGHT ## his left-right axis, in the skeleton's own directions
var _ids := {}

## Rises from a to b, falls from c to d.
static func hump(x: float, a: float, b: float, c: float, d: float) -> float: return smoothstep(a, b, x) * (1.0 - smoothstep(c, d, x))

func _process_modification_with_delta(_d: float) -> void:
	if force < 0.01 or over > 0.6 or over < -0.5: return
	var sk := get_skeleton(); var s := "Bip01 %s " % ["L", "R"][foot]
	var chest := hump(over, -0.3, -0.05, 0.12, 0.5) * 0.12 * force # each of three joints
	for b in ["Bip01 Spine", "Bip01 Spine1", "Bip01 Spine2"]: _turn(sk, b, chest)
	_turn(sk, "Bip01 Head", hump(over, -0.02, 0.06, 0.12, 0.45) * 0.3 * force - chest)
	var back := hump(over, -0.32, -0.17, -0.15, -0.04) * force; var through := hump(over, 0.02, 0.14, 0.17, 0.44) * force
	_turn(sk, s + "Thigh", 0.16 * back - 0.42 * through)
	# the knee: folds further on the way back; comes nearly straight on the way through, never past straight
	var hip := _at(sk, s + "Thigh"); var knee := _at(sk, s + "Calf"); var ankle := _at(sk, s + "Foot")
	var bent := (knee - hip).angle_to(ankle - knee); _turn(sk, s + "Calf", 0.3 * back - maxf(bent - 0.2, 0.0) * 0.8 * through)
	_turn(sk, s + "Foot", 0.5 * hump(over, -0.16, -0.04, 0.1, 0.36) * force)

func _bone(sk: Skeleton3D, n: String) -> int:
	if not _ids.has(n): _ids[n] = sk.find_bone(n)
	return _ids[n]
func _at(sk: Skeleton3D, n: String) -> Vector3: return sk.get_bone_global_pose(_bone(sk, n)).origin
func _turn(sk: Skeleton3D, n: String, a: float) -> void: # a > 0: the upper end of a standing man goes ahead, the foot of a hanging leg goes back
	if absf(a) < 0.001: return
	var i := _bone(sk, n); var g := sk.get_bone_global_pose(i); g.basis = Basis(side, a) * g.basis; sk.set_bone_global_pose(i, g)
