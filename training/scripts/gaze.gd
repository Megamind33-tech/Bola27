extends SkeletonModifier3D
## Turns chest, neck and head a little toward where he is going next. Added on top of the recording.
var yaw := 0.0
var _bones := [["Bip01 Spine2", 0.22], ["Bip01 Neck", 0.3], ["Bip01 Head", 0.4]]
func _process_modification_with_delta(_d: float) -> void:
	if absf(yaw) < 0.01: return
	var sk := get_skeleton()
	for b in _bones:
		var i := sk.find_bone(b[0]); if i < 0: continue
		var g := sk.get_bone_global_pose(i); g.basis = Basis(Vector3.UP, yaw * b[1]) * g.basis; sk.set_bone_global_pose(i, g)
