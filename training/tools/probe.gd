extends SkeletonModifier3D
var ids := []
var got := []
func _process_modification_with_delta(_d: float) -> void: got = ids.map(func(b): return (get_skeleton().global_transform.basis.orthonormalized() * get_skeleton().get_bone_global_pose(b).basis.orthonormalized()).get_rotation_quaternion())
