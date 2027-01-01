extends SkeletonModifier3D
## Leaning into a bend is done by the legs and hips; the chest comes part of the way back up and the head stays nearly level.
## `down` drops his eyes to the ball. Turns chest, neck and head a little toward where he is going next. Added on top of the recording.
var yaw := 0.0
var down := 0.0
var lean := 0.0
var stoop := 0.0 ## chest over the ball, 0..1
var ahead := Vector3.BACK
var side := Vector3.RIGHT ## his left-right axis, in the skeleton's own directions
var eyes := 0.0 ## 1 = whatever the recording did with his head, it comes up or down until he sees what he looks at
var pitch := 0.0 ## how far up that is, in radians
var far := false ## seen from far away: only neck and head
const SIDE := 0.24 ## the most his head goes over to a shoulder, down and back, in radians, beside his chest
const FRONT := 0.72
const BACK := 0.62
var _ids := []
var _eyes := 0.0
var _by := 0.0
var _bones := [["Bip01 Spine", 0.0, 0.16], ["Bip01 Spine1", 0.0, 0.16], ["Bip01 Spine2", 0.22, 0.16], ["Bip01 Neck", 0.3, 0.15], ["Bip01 Head", 0.4, 0.2]]
func _process_modification_with_delta(dt: float) -> void:
	_eyes = move_toward(_eyes, eyes, dt * 4.0); if _eyes > 0.0: _look_up(dt)
	var sk := get_skeleton(); if _ids.is_empty(): for b in _bones: _ids.append(sk.find_bone(b[0]))
	if absf(yaw) < 0.01 and absf(lean) < 0.004 and absf(down) < 0.01 and stoop < 0.01: _hold(); return
	for n in range(3 if far else 0, 5):
		var b: Array = _bones[n]; var i: int = _ids[n]
		var g := sk.get_bone_global_pose(i); g.basis = Basis(Vector3.UP, yaw * b[1]) * Basis(side, down * b[1] + stoop * (0.1 if b[1] < 0.25 else -0.07)) * Basis(ahead, lean * b[2]) * g.basis; sk.set_bone_global_pose(i, g)
	_hold()
## A neck bends so far and no further: to a shoulder least of all. What is too much is taken back, half by the neck and half by the head.
func _hold() -> void:
	if far: return
	var sk := get_skeleton(); var chest := sk.get_bone_global_pose(_ids[2]).basis * sk.get_bone_global_rest(_ids[2]).basis.inverse(); var head := sk.get_bone_global_pose(_ids[4]).basis * sk.get_bone_global_rest(_ids[4]).basis.inverse()
	var u := (chest.inverse() * head * Vector3.UP).normalized(); var x := u.dot(side); var z := u.dot(ahead); var l := Vector2(x, z).length(); if l < 0.1: return
	var by := atan2(l, u.y); var most := 1.0 / Vector2(x / l / SIDE, z / l / (FRONT if z > 0.0 else BACK)).length(); var d := by - most; if d <= 0.0: return
	var a := (chest * u.cross(Vector3.UP)).normalized()
	for i in [_ids[3], _ids[4]]: var g := sk.get_bone_global_pose(i); g.basis = Basis(a, d * 0.5) * g.basis; sk.set_bone_global_pose(i, g)

func _look_up(dt: float) -> void:
	var sk := get_skeleton(); var h := sk.find_bone("Bip01 Head"); if h < 0: return
	var f := (sk.get_bone_global_pose(h).basis * (sk.get_bone_global_rest(h).basis.inverse() * ahead)).normalized(); var up := (sk.global_basis.inverse() * Vector3.UP).normalized()
	_by = lerpf(_by, clampf(pitch - asin(clampf(f.dot(up), -1.0, 1.0)), -0.9, 0.9), 1.0 - exp(-14.0 * dt)); var axis := f.cross(up); if axis.length() < 0.2: return
	for b in [["Bip01 Spine2", 0.12], ["Bip01 Neck", 0.36], ["Bip01 Head", 0.52]]:
		var i := sk.find_bone(b[0]); var g := sk.get_bone_global_pose(i); g.basis = Basis(axis.normalized(), _by * b[1] * _eyes) * g.basis; sk.set_bone_global_pose(i, g)
