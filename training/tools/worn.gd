extends RefCounted
## For the checks: every point of the man who is seen, where it really is.
var sk: Skeleton3D; var v: PackedVector3Array; var b: PackedInt32Array; var w: PackedFloat32Array; var binds := []; var per := 4; var many := 0; var col: PackedColorArray; var ix: PackedInt32Array
static func of(r, n := 0) -> RefCounted:
	var o = load("res://tools/worn.gd").new(); var mi: MeshInstance3D = r._parts[n]; var a := mi.mesh.surface_get_arrays(0); o.sk = r.skel; o.v = a[Mesh.ARRAY_VERTEX]; o.b = a[Mesh.ARRAY_BONES]; o.w = a[Mesh.ARRAY_WEIGHTS]; o.col = a[Mesh.ARRAY_COLOR]; o.ix = a[Mesh.ARRAY_INDEX]; o.many = o.v.size(); o.per = o.b.size() / o.many
	for i in mi.skin.get_bind_count(): o.binds.append([o.sk.find_bone(mi.skin.get_bind_name(i)), mi.skin.get_bind_pose(i)])
	return o
func bones(rest := false) -> Array: var g := sk.global_transform; return binds.map(func(q): return g * (sk.get_bone_global_rest(q[0]) if rest else sk.get_bone_global_pose(q[0])) * q[1])
func at(i: int, x: Array) -> Vector3:
	var p := v[i]; var s := Vector3.ZERO
	for k in range(i * per, i * per + per): if w[k] > 0.0: s += x[b[k]] * p * w[k]
	return s
func all(x: Array) -> PackedVector3Array:
	var o := PackedVector3Array(); o.resize(many); for i in many: o[i] = at(i, x)
	return o
