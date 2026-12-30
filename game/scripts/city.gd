extends RefCounted
## The town round a ground: real houses (assets/city, packed by art/city.py), set in rows along streets. One mesh for each side of the ground.
static var _all := {}
static var _names: Array = []
static func _load() -> void:
	if not _all.is_empty(): return
	var b := FileAccess.get_file_as_bytes("res://assets/city/city.bin").decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP); var n := b.decode_u32(0); var f := b.slice(4 + n).to_float32_array(); var k := 0
	for q: Dictionary in JSON.parse_string(b.slice(4, 4 + n).get_string_from_utf8()):
		var p := PackedVector3Array(); var m := PackedVector3Array(); var u := PackedVector2Array(); var c := int(q.count); p.resize(c); m.resize(c); u.resize(c); var o := int(q.at)
		for i in c: p[i] = Vector3(f[o], f[o + 1], f[o + 2]); m[i] = Vector3(f[o + 3], f[o + 4], f[o + 5]); u[i] = Vector2(f[o + 6], f[o + 7]); o += 8
		_all[q.n] = {p = p, m = m, u = u, size = Vector3(q.size[0], q.size[1], q.size[2]), layer = k}; _names.append(q.n); k += 1
static func size(n: String) -> Vector3: _load(); return _all[n].size
## Adds one house to the arrays: its middle at `at`, its front towards `yaw`.
static func put(to: Array, n: String, at: Vector3, yaw: float, tall := 1.0) -> void:
	_load(); var h: Dictionary = _all[n]; var t := Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3(1.0, tall, 1.0)), at); var b := Basis(Vector3.UP, yaw)
	to[0].append_array(t * (h.p as PackedVector3Array)); to[1].append_array(Transform3D(b, Vector3.ZERO) * (h.m as PackedVector3Array)); to[2].append_array(h.u); var v := PackedVector2Array(); v.resize(h.p.size()); v.fill(Vector2(h.layer, fmod(at.x * 1.37 + at.z * 0.71, 60.0))); to[3].append_array(v)
static func empty() -> Array: return [PackedVector3Array(), PackedVector3Array(), PackedVector2Array(), PackedVector2Array()]
static func mesh(from: Array) -> ArrayMesh:
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = from[0]; a[Mesh.ARRAY_NORMAL] = from[1]; a[Mesh.ARRAY_TEX_UV] = from[2]; a[Mesh.ARRAY_TEX_UV2] = from[3]
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); return m
