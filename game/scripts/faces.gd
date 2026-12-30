extends RefCounted
## No two men share a face. The twelve scanned heads are twelve starting points: every man's own nose, brow, cheeks, jaw, chin, lips and ears are shaped
## from his name, always the same for him, and with them his beard, the weight of his brows, his hair colour and his eyes.
const TOPS := [ # where, how wide (metres, on the unscaled head), which way it goes at 1, and whether both sides do it
	[Vector3(0, 1.732, 0.146), Vector3(0.016, 0.017, 0.030), Vector3(0, 0, 0.0085), false],        # nose, out
	[Vector3(0, 1.734, 0.146), Vector3(0.014, 0.016, 0.026), Vector3(0, 0.0060, 0.0005), false],    # nose, tip up or down
	[Vector3(0.017, 1.730, 0.126), Vector3(0.012, 0.014, 0.022), Vector3(0.0052, 0, -0.0008), true], # nostrils
	[Vector3(0, 1.758, 0.128), Vector3(0.012, 0.016, 0.022), Vector3(0, 0, 0.0055), false],         # hump on the bridge
	[Vector3(0.034, 1.788, 0.115), Vector3(0.034, 0.013, 0.030), Vector3(0, -0.0012, 0.0045), true], # brow
	[Vector3(0.062, 1.742, 0.080), Vector3(0.024, 0.021, 0.034), Vector3(0.0075, 0.0005, 0.0015), true], # cheekbones
	[Vector3(0.050, 1.706, 0.088), Vector3(0.022, 0.022, 0.030), Vector3(0.0070, 0, 0.0030), true],  # cheeks, full or hollow
	[Vector3(0.062, 1.676, 0.058), Vector3(0.030, 0.026, 0.040), Vector3(0.0100, -0.0010, 0), true], # corner of the jaw
	[Vector3(0, 1.665, 0.120), Vector3(0.028, 0.021, 0.032), Vector3(0, 0, 0.0085), false],         # chin, out
	[Vector3(0, 1.660, 0.112), Vector3(0.034, 0.022, 0.038), Vector3(0, -0.0090, 0), false],        # chin, long
	[Vector3(0.022, 1.664, 0.112), Vector3(0.018, 0.019, 0.028), Vector3(0.0068, 0, 0), true],       # chin, broad
	[Vector3(0, 1.701, 0.134), Vector3(0.024, 0.011, 0.020), Vector3(0, 0, 0.0040), false],         # lips
	[Vector3(0.026, 1.701, 0.122), Vector3(0.014, 0.012, 0.022), Vector3(0.0042, 0, 0), true],       # wide mouth
	[Vector3(0.088, 1.760, 0.002), Vector3(0.016, 0.034, 0.024), Vector3(0.0080, 0, 0.0035), true],  # ears
	[Vector3(0, 1.822, 0.112), Vector3(0.050, 0.022, 0.030), Vector3(0, 0, 0.0040), false],         # forehead
]
static var _pushes := {} ## head: for each top, the points it moves, how, and how their normals turn
static var _made := {}
static var _raw := {}

static func _u(h: int, n: int) -> float: return float(absi(hash(h * 37 + n * 613)) % 2001) / 1000.0 - 1.0

static func _learn(face: int, src: ArrayMesh) -> void:
	var a := src.surface_get_arrays(0); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]; var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]; var out := []
	for t: Array in TOPS:
		var at := PackedInt32Array(); var by := PackedVector3Array(); var turn := PackedVector3Array(); var r: Vector3 = t[1]
		for s: float in ([1.0, -1.0] if t[3] else [1.0]):
			var c: Vector3 = t[0] * Vector3(s, 1, 1); var d: Vector3 = t[2] * Vector3(s, 1, 1)
			for i in v.size():
				if uv[i].y > 0.62 and uv[i].distance_to(Vector2(0.262, 0.932)) < 0.13: continue # his eyes stay where they are; teeth and gums go with the jaw
				var q := (v[i] - c) / r; var l := q.length_squared()
				if l > 5.5: continue
				var w := exp(-l); at.append(i); by.append(d * w); turn.append(q / r * (2.0 * w * d.dot(n[i])))
		out.append([at, by, turn])
	_pushes[face] = out
	var lods := {}; for x: Dictionary in RenderingServer.mesh_get_surface(src.get_rid(), 0).get("lods", []): # far away he is drawn with fewer triangles, as before
		var bytes: PackedByteArray = x.index_data; var ix := PackedInt32Array(); ix.resize(bytes.size() / 2)
		for i in ix.size(): ix[i] = bytes.decode_u16(i * 2)
		lods[float(x.edge_length)] = ix
	_raw[face] = [a, src.surface_get_blend_shape_arrays(0), lods, src.surface_get_format(0) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS]

## His own head, from the scan he starts from. `h` is the number his name gives.
static func own(face: int, src: ArrayMesh, h: int) -> ArrayMesh:
	var key := "%d_%d" % [face, h]
	if _made.has(key): return _made[key]
	if not _raw.has(face): _learn(face, src)
	if _made.size() > 64: _made.clear()
	var q: Array = _raw[face]; var a: Array = q[0].duplicate(); var shapes: Array = []; var by := PackedVector3Array(); var turn := PackedVector3Array(); var count: int = a[Mesh.ARRAY_VERTEX].size(); by.resize(count); turn.resize(count)
	for k in TOPS.size():
		var g := _u(h, k); g = signf(g) * pow(absf(g), 0.75) * 0.85; var p: Array = _pushes[face][k]; var at: PackedInt32Array = p[0]; var d: PackedVector3Array = p[1]; var e: PackedVector3Array = p[2] # few men are average everywhere
		for i in at.size(): var j := at[i]; by[j] += d[i] * g; turn[j] += e[i] * g
	var some := PackedInt32Array()
	for i in count: if by[i] != Vector3.ZERO: some.append(i)
	var all: Array = [a]; for x: Array in q[1]: all.append(x.duplicate())
	for s: Array in all:
		var v: PackedVector3Array = s[Mesh.ARRAY_VERTEX].duplicate(); var n: PackedVector3Array = s[Mesh.ARRAY_NORMAL].duplicate()
		for i in some: v[i] += by[i]; n[i] = (n[i] + turn[i]).normalized()
		s[Mesh.ARRAY_VERTEX] = v; s[Mesh.ARRAY_NORMAL] = n
	shapes = all.slice(1); var out := ArrayMesh.new(); out.blend_shape_mode = src.blend_shape_mode
	for i in src.get_blend_shape_count(): out.add_blend_shape(src.get_blend_shape_name(i))
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, shapes, q[2], q[3]); out.custom_aabb = src.get_aabb().grow(0.02); _made[key] = out; return out

## What the skin shader needs to know of him: beard (how much, and 1 when only chin and lip), brows, eyes and hair colour.
static func skin(h: int, face: int, dark: bool, age: int) -> Dictionary:
	var u := absf(_u(h, 40)); var beard: float = 0.0 if age < 19 else [0.0, 0.0, 0.22, 0.35, 0.55, 0.8, 1.0][clampi(int(u * 7.0), 0, 6)]
	var eyes := Vector3.ONE if dark else [Vector3(1, 1, 1), Vector3(0.62, 0.95, 1.55), Vector3(0.80, 1.20, 0.85), Vector3(1.25, 0.95, 0.65)][absi(hash(h + 5)) % 4] as Vector3
	return {beard = beard, chin_only = float(beard > 0.3 and _u(h, 41) > 0.45), brows = 1.0 + 0.7 * _u(h, 42), iris = eyes, tint = hair(h, face, dark)}
## Lighter or darker than the scan: fair men run from nearly black to blond, the odd one is red.
static func hair(h: int, face: int, dark: bool) -> Vector3:
	if dark: return Vector3.ONE
	var u := _u(h, 43); return Vector3(1.5, 0.92, 0.62) if u > 0.93 else Vector3.ONE * (0.55 if u < -0.45 else 0.85 if u < 0.1 else 1.15) if u < 0.55 else Vector3(1.85, 1.62, 1.30)
