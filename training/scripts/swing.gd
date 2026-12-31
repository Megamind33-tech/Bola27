extends SkeletonModifier3D
## What a full-blooded shot has and the recorded one, taken in a small hall, lacks: heel higher on the way back, chest over the ball,
## toes pointed so that the laces hit it, and the leg whipping through nearly straight. Grows with the power of the shot; the strike itself stays where it was.
var over := 9.0 ## seconds since the strike; below 0 = before it
var foot := 1
var force := 0.0 ## 0 = nothing added, 1 = as hard as he can
var strain := 0.0 ## 0..1: how far out of position he is for this kick
var falls := 1.0 ## the side he is twisting to
var side := Vector3.RIGHT ## his left-right axis, in the skeleton's own directions
var ahead := Vector3(0, 0, 1)
# running with the ball:
var carry := 0.0 ## 0..1: a little lower over it, elbows out for balance
var tap := 9.0 ## seconds since a touch; below 0 = before it
var tap_foot := 1
# running at all:
var free := 0.0 ## 0..1: he runs, and his upper body works with it
var quick := 0.0 ## 0..1: from a jog to a sprint
var _mean := [0.0, 0.0, 0.0, 0.0] ## the middle of his shoulders' turn, his lean, and each upper arm's swing: what goes to and fro about them is made as large as the real runner's
var _known := false
var _ids := {}

## Rises from a to b, falls from c to d.
static func hump(x: float, a: float, b: float, c: float, d: float) -> float: return smoothstep(a, b, x) * (1.0 - smoothstep(c, d, x))

func _process_modification_with_delta(_d: float) -> void:
	var sk := get_skeleton(); if free > 0.01: _work(sk, _d)
	else: _known = false
	if carry > 0.01: _dribble(sk)
	if strain > 0.05 and over > -0.4 and over < 0.95: _off_balance(sk)
	if force < 0.01 or over > 0.6 or over < -0.5: return
	var s := "Bip01 %s " % ["L", "R"][foot]
	var chest := hump(over, -0.3, -0.05, 0.12, 0.5) * 0.12 * force # each of three joints
	for b in ["Bip01 Spine", "Bip01 Spine1", "Bip01 Spine2"]: _turn(sk, b, chest)
	_turn(sk, "Bip01 Head", hump(over, -0.02, 0.06, 0.12, 0.45) * 0.3 * force - chest)
	var back := hump(over, -0.32, -0.17, -0.15, -0.04) * force; var through := hump(over, 0.02, 0.14, 0.17, 0.44) * force
	_turn(sk, s + "Thigh", 0.16 * back - 0.42 * through)
	# the knee: folds further on the way back; comes nearly straight on the way through, never past straight
	var hip := _at(sk, s + "Thigh"); var knee := _at(sk, s + "Calf"); var ankle := _at(sk, s + "Foot")
	var bent := (knee - hip).angle_to(ankle - knee); _turn(sk, s + "Calf", 0.3 * back - maxf(bent - 0.2, 0.0) * 0.8 * through)
	_turn(sk, s + "Foot", 0.5 * hump(over, -0.16, -0.04, 0.1, 0.36) * force)

## A kick he was not set for: he falls away from it, his arms fly out to save him, and he needs a moment to get his body back over his feet.
func _off_balance(sk: Skeleton3D) -> void:
	var w := hump(over, -0.3, 0.02, 0.2, 0.9) * strain; var after := hump(over, 0.1, 0.32, 0.4, 0.9) * strain; var away := 1.0 if foot == 1 else -1.0 # over the standing leg
	for b in ["Bip01 Spine", "Bip01 Spine1", "Bip01 Spine2"]:
		var i := _bone(sk, b); var g := sk.get_bone_global_pose(i); g.basis = Basis(ahead, -away * 0.13 * w) * Basis(side, -0.11 * w + 0.17 * after) * g.basis; sk.set_bone_global_pose(i, g)
	_turn(sk, "Bip01 Head", 0.2 * w - 0.3 * after)
	for i in 2:
		var arm := _bone(sk, "Bip01 %s UpperArm" % ["L", "R"][i]); var g := sk.get_bone_global_pose(arm); g.basis = Basis(ahead, (0.75 if i != foot else 0.5) * w * (1.0 if i == 0 else -1.0)) * g.basis; sk.set_bone_global_pose(arm, g)
		var fore := _bone(sk, "Bip01 %s Forearm" % ["L", "R"][i]); g = sk.get_bone_global_pose(fore); g.basis = Basis(ahead, 0.35 * w * (1.0 if i == 0 else -1.0)) * g.basis; sk.set_bone_global_pose(fore, g)

## The shoulders turn against the hips, the chest rises and falls, the arms go through. (His thighs hang from the lowest joint of the spine and his arms from the neck: neither is touched.) The recording had 24 and 7 degrees, half of it was lost on the way to this body.
func _work(sk: Skeleton3D, dt: float) -> void:
	var up := ahead.cross(side).normalized(); var spine := _at(sk, "Bip01 Pelvis"); var neck := _at(sk, "Bip01 Neck") - spine; if up.dot(neck) < 0.0: up = -up
	var l := _at(sk, "Bip01 L UpperArm"); var r := _at(sk, "Bip01 R UpperArm"); var s := l - r; var h := _at(sk, "Bip01 L Thigh") - _at(sk, "Bip01 R Thigh"); var a := [l, r]
	var now := [wrapf(atan2(s.dot(ahead), s.dot(side)) - atan2(h.dot(ahead), h.dot(side)), -PI, PI), atan2(neck.dot(ahead), neck.dot(up)), 0.0, 0.0]
	for i in 2: var e: Vector3 = _at(sk, "Bip01 %s Forearm" % ["L", "R"][i]) - a[i]; now[2 + i] = atan2(e.dot(ahead), -e.dot(up))
	if not _known: _known = true; _mean = [0.0, now[1], now[2], now[3]]
	for i in 4: _mean[i] += wrapf(now[i] - _mean[i], -PI, PI) * (1.0 - exp(-dt / 0.7))
	var turn := clampf(wrapf(now[0] - _mean[0], -PI, PI) * lerpf(0.9, 1.2, quick), -0.3, 0.3) * free; var nod := (clampf((now[1] - _mean[1]) * (1.1 - 0.7 * carry), -0.09, 0.09) - 0.085 * quick) * free
	var about := up * (1.0 if side.cross(ahead).dot(up) > 0.0 else -1.0)
	for b in ["Bip01 Spine1", "Bip01 Spine2"]: var i := _bone(sk, b); var g := sk.get_bone_global_pose(i); g.basis = Basis(about, turn / 2.0) * Basis(side, nod / 2.0) * g.basis; sk.set_bone_global_pose(i, g)
	var n := _bone(sk, "Bip01 Head"); var g2 := sk.get_bone_global_pose(n); g2.basis = Basis(about, -turn) * Basis(side, -nod * 0.8) * g2.basis; sk.set_bone_global_pose(n, g2) # his eyes stay where he is going
	for i in 2: _turn(sk, "Bip01 %s UpperArm" % ["L", "R"][i], -(clampf(wrapf(now[2 + i] - _mean[2 + i], -PI, PI) * lerpf(0.25, 0.65, quick), -0.4, 0.4) + (0.12 if i == 1 else 0.0) * (0.5 + 0.5 * quick)) * free)

func _dribble(sk: Skeleton3D) -> void:
	var push := hump(tap, -0.14, -0.02, 0.02, 0.16) * carry
	for b in ["Bip01 Spine", "Bip01 Spine1", "Bip01 Spine2"]: _turn(sk, b, (0.035 if b == "Bip01 Spine" else 0.0) * carry + 0.03 * push)
	_turn(sk, "Bip01 Head", -0.03 * carry)
	for i in 2:
		var arm := _bone(sk, "Bip01 %s UpperArm" % ["L", "R"][i]); var g := sk.get_bone_global_pose(arm); g.basis = Basis(ahead, (0.2 + (0.12 * push if i == tap_foot else 0.2 * push)) * carry * (1.0 if i == 0 else -1.0)) * g.basis; sk.set_bone_global_pose(arm, g)
	var s := "Bip01 %s " % ["L", "R"][tap_foot]; _turn(sk, s + "Thigh", -0.1 * push); _turn(sk, s + "Foot", 0.45 * push) # the boot is pointed and pushes through the ball

func _bone(sk: Skeleton3D, n: String) -> int:
	if not _ids.has(n): _ids[n] = sk.find_bone(n)
	return _ids[n]
func _at(sk: Skeleton3D, n: String) -> Vector3: return sk.get_bone_global_pose(_bone(sk, n)).origin
func _turn(sk: Skeleton3D, n: String, a: float) -> void: # a > 0: the upper end of a standing man goes ahead, the foot of a hanging leg goes back
	if absf(a) < 0.001: return
	var i := _bone(sk, n); var g := sk.get_bone_global_pose(i); g.basis = Basis(side, a) * g.basis; sk.set_bone_global_pose(i, g)
