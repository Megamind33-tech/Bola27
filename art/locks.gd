extends SceneTree
## godot --headless --path game -s ../art/locks.gd -- <folder art/hair.py wrote to>    Turns the locks into ready meshes, so a close-up starts without a stutter.
func _init() -> void:
	var from: String = OS.get_cmdline_user_args()[0]
	for file in DirAccess.get_files_at(from):
		if not file.ends_with(".bin"): continue
		var b := FileAccess.get_file_as_bytes(from.path_join(file))
		var n := b.decode_u32(0); var row := b.decode_u32(4); var f := b.slice(8).to_float32_array(); var count := n * row
		var v := PackedVector3Array(); var nn := PackedVector3Array(); var tt := PackedFloat32Array(); var uv := PackedVector2Array(); var c := PackedColorArray(); var ix := PackedInt32Array(); v.resize(count); nn.resize(count); uv.resize(count); c.resize(count); tt.resize(count * 4)
		for i in count:
			var o := i * 13; v[i] = Vector3(f[o], f[o + 1], f[o + 2]); nn[i] = Vector3(f[o + 3], f[o + 4], f[o + 5]); uv[i] = Vector2(f[o + 9], f[o + 10]); c[i] = Color(f[o + 11], f[o + 12], 0)
			for k in 3: tt[i * 4 + k] = f[o + 6 + k]
			tt[i * 4 + 3] = 1.0
		for i in n:
			for k in row / 2 - 1: var a := i * row + k * 2; ix.append_array([a, a + 1, a + 2, a + 1, a + 3, a + 2])
		var ar := []; ar.resize(Mesh.ARRAY_MAX); ar[Mesh.ARRAY_VERTEX] = v; ar[Mesh.ARRAY_NORMAL] = nn; ar[Mesh.ARRAY_TANGENT] = tt; ar[Mesh.ARRAY_TEX_UV] = uv; ar[Mesh.ARRAY_COLOR] = c; ar[Mesh.ARRAY_INDEX] = ix
		var mesh := ArrayMesh.new(); mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar, [], {}, Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
		print(file, " ", ResourceSaver.save(mesh, "res://assets/athlete/" + file.replace(".bin", ".res"), ResourceSaver.FLAG_COMPRESS))
	quit()
