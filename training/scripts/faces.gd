class_name Faces extends RefCounted
## Twenty-two men, not one man twenty-two times: from the master's head every man gets his own skull, jaw, nose, brow, hair and beard, for the two bodies a match shows.
## Places are the master's, in metres, standing: nose tip (0, 1.65, 0.17), mouth 1.613, chin 1.565, eyes 1.685, brows 1.70, hairline 1.74, ears z 0.05.
const SKIN := [Vector3(1.0, 1.0, 1.0), Vector3(0.62, 0.55, 0.50), Vector3(1.66, 1.58, 1.50), Vector3(0.80, 0.74, 0.70), Vector3(1.50, 1.44, 1.36), Vector3(1.25, 1.22, 1.18), Vector3(0.50, 0.43, 0.39), Vector3(1.86, 1.80, 1.72)]
const HAIR := [Color(0.012, 0.010, 0.009), Color(0.035, 0.020, 0.012), Color(0.085, 0.045, 0.022), Color(0.26, 0.165, 0.075), Color(0.15, 0.05, 0.018)]
static var _made := {}
static var _parts := {} ## per body: [arrays, head points, their nine movements, beard, scalp]

static func _bump(p: Vector3, at: Vector3, r: float) -> float: var d := p.distance_squared_to(at) / (r * r); return exp(-d * 1.6)

## What each of the nine traits does to a point of his head when it is 1.
static func _read(name: String, mesh: Mesh) -> void:
	var a := mesh.surface_get_arrays(0); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var c: PackedColorArray = a[Mesh.ARRAY_COLOR]; var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]; var who := PackedInt32Array(); var by := []; var beard := PackedFloat32Array(); var scalp := PackedFloat32Array()
	for i in v.size():
		var p := v[i]; if c[i].r > 0.1 or p.y < 1.5: continue
		var up := smoothstep(1.53, 1.60, p.y); var front := smoothstep(0.02, 0.11, p.z); var s := signf(p.x); var side := smoothstep(0.012, 0.05, absf(p.x)); var out := (p - Vector3(0, 1.71, 0.05)).normalized(); var m := PackedVector3Array(); var top := smoothstep(1.725, 1.76, p.y + maxf(0.0, 0.09 - p.z) * 0.55)
		var low := smoothstep(1.64, 1.60, p.y) * smoothstep(1.535, 1.56, p.y)
		m.append(Vector3(p.x * 0.11, 0, 0) * up * (1.0 - 0.6 * front)) # a broad skull
		m.append(Vector3(s * 0.008, 0, 0) * low * side) # a wide jaw
		m.append(Vector3(0, -0.009, 0.001) * low * front * smoothstep(1.61, 1.57, p.y)) # a long chin
		m.append(Vector3(0, 0, 0.007) * _bump(p, Vector3(0, 1.565, 0.15), 0.028)) # a strong chin
		m.append(Vector3(s * 0.0065 * smoothstep(0.004, 0.014, absf(p.x)), 0, 0) * _bump(p, Vector3(0, 1.645, 0.16), 0.024)) # a broad nose
		m.append(Vector3(0, -0.002, 0.009) * _bump(p, Vector3(0, 1.656, 0.172), 0.020)) # a long nose
		m.append(Vector3(0, -0.002, 0.005) * _bump(Vector3(p.x * 0.35, p.y, p.z), Vector3(0, 1.702, 0.15), 0.022)) # a heavy brow
		m.append(Vector3(s * 0.006, 0, 0.002) * side * _bump(p, Vector3(s * 0.055, 1.66, 0.12), 0.034)) # high cheeks
		m.append(out * top) # hair that stands up: 1 = a metre
		who.append(i); by.append(m)
		var jaw := smoothstep(1.64, 1.622, p.y) * smoothstep(1.545, 1.562, p.y) * smoothstep(0.045, 0.062, p.z); var lip := 1.0 - _bump(Vector3(p.x * 0.5, p.y, 0), Vector3(0, 1.611, 0), 0.0105); var by_ear := smoothstep(0.035, 0.05, p.z) * smoothstep(0.085, 0.07, p.z) * smoothstep(1.60, 1.62, p.y) * smoothstep(1.70, 1.68, p.y) * smoothstep(0.05, 0.06, absf(p.x))
		var on := maxf(jaw * lip, by_ear); if p.y > 1.628 and absf(p.x) < 0.012: on = 0.0
		beard.append(on * smoothstep(-0.02, 0.0, 0.5 - uv[i].x)); scalp.append(1.0 if p.y > 1.73 and p.z < 0.16 or p.z < 0.10 and p.y > 1.60 else smoothstep(0.13, 0.10, p.z) * smoothstep(1.69, 1.71, p.y))
	_parts[name] = [a, who, by, beard, scalp]

## The man with this number of his own: always the same man.
static func man(k: int) -> Dictionary:
	var g := RandomNumberGenerator.new(); g.seed = 9001 + k * 77; var t := PackedFloat32Array()
	for i in 8: var u := g.randf_range(-1.0, 1.0); t.append(signf(u) * pow(absf(u), 0.6) * 1.5)
	var skin := (k * 3 + k / 8) % SKIN.size(); var fair := skin in [2, 7]; var hair: Color = HAIR[[3, 2, 1, 2, 4, 3, 1][(k / 2) % 7]] if fair else HAIR[(k / 2) % 3 if skin in [0, 4, 5] else 0]; var cut := [0, 1, 2, 0, 3, 2, 0, 1][(k * 5 + k / 8) % 8] as int
	t.append([0.002, -0.004, 0.014, 0.03][cut]); return {"t": t, "skin": SKIN[skin] * g.randf_range(0.94, 1.06), "hair": hair.linear_to_srgb(), "shaved": cut == 1, "beard": [0.0, 0.0, 0.35, 0.8, 0.0, 0.55][g.randi_range(0, 5)]}

static func mesh(name: String, from: Mesh, k: int) -> Mesh:
	var key := "%s%d" % [name, k]; if _made.has(key): return _made[key]
	if not _parts.has(name): _read(name, from)
	var q: Array = _parts[name]; var a: Array = (q[0] as Array).duplicate(); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX].duplicate(); var c: PackedColorArray = a[Mesh.ARRAY_COLOR].duplicate(); var t: PackedFloat32Array = man(k).t; var who: PackedInt32Array = q[1]; var beard: PackedFloat32Array = q[3]; var scalp: PackedFloat32Array = q[4]
	for i in who.size():
		var m: PackedVector3Array = q[2][i]; var j := who[i]; v[j] += m[0] * t[0] + m[1] * t[1] + m[2] * t[2] + m[3] * t[3] + m[4] * t[4] + m[5] * t[5] + m[6] * t[6] + m[7] * t[7] + m[8] * t[8]; c[j] = Color(0, beard[i], scalp[i], 1)
	a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_COLOR] = c; var o := ArrayMesh.new(); o.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, from.surface_get_format(0) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS); _made[key] = o; return o
