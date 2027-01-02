class_name Men extends RefCounted
## The men of a match: one body in full kit, twenty-four heads (assets/men, made by art/rocket.py). Each man is put together once: his head on the kit, in three measures of detail, one draw each.
const HEADS := ["m007", "m301", "m016", "m019", "m300", "m026", "m006", "m027", "m008", "m176", "m013", "m001", "m025", "m011", "m021", "m024", "m175", "m014", "m005", "m017", "m020", "m003", "m002", "m106",
	"n24", "n25", "n26", "n27", "n28", "n29", "n30", "n31", "n32", "n33", "n34", "n35", "n36", "n37", "n38", "n39"] ## the last sixteen from art/more.py
## Eight more out of six of those, black men all of them: whose face, whose locks (-1 his own), how deep his skin is beside his, and his shape: how wide, how strong the jaw, how long, how broad the nose.
const KIN := {40: [4, -1, 0.46, [0.01, 0.04, 0.03, 0.24]], 41: [34, -1, 0.72, [0.05, 0.10, -0.02, 0.16]], 42: [0, -1, 0.74, [-0.05, -0.08, 0.06, 0.04]], 43: [28, -1, 0.66, [0.055, 0.07, -0.05, 0.10]], 44: [34, -1, 1.18, [-0.05, -0.03, 0.08, -0.08]], 45: [26, -1, 0.50, [0.02, 0.05, 0.03, 0.20]], 46: [0, -1, 0.78, [0.06, 0.09, 0.03, 0.10]], 47: [6, -1, 0.50, [-0.01, 0.03, 0.02, 0.22]]}
const MANY := 48
static func of(l: int) -> int: return KIN[l][0] if KIN.has(l) else l
## A corner of a head, moved as his shape asks. The neck stays where the shirt expects it.
static func shape(p: Vector3, q: Array) -> Vector3:
	var on := smoothstep(1.545, 1.60, p.y); if on <= 0.0: return p
	var front := smoothstep(-0.03, 0.06, p.z); var low := 1.0 - smoothstep(1.60, 1.665, p.y); var n := exp(-pow(p.x / 0.021, 2.0) - pow((p.y - 1.643) / 0.016, 2.0)) * smoothstep(0.085, 0.115, p.z)
	return Vector3(p.x * (1.0 + on * (q[0] + q[1] * low * (0.35 + 0.65 * front) + q[3] * n * 1.6)), p.y - on * q[2] * front * maxf(1.668 - p.y, 0.0) + on * q[2] * 0.3 * maxf(p.y - 1.70, 0.0), p.z + on * front * low * q[1] * 0.02 - n * q[3] * 0.008)
## The skin of each face beside the arms of the kit's picture (art/skin.py measures it: the two lightest of neck, cheeks, under the eyes and forehead, so that no beard counts).
const TONES := [Vector3(0.192, 0.189, 0.174), Vector3(0.297, 0.268, 0.233), Vector3(0.614, 0.595, 0.524), Vector3(1.037, 1.168, 1.178), Vector3(0.663, 0.608, 0.535), Vector3(0.362, 0.326, 0.286), Vector3(0.419, 0.399, 0.319), Vector3(0.885, 0.871, 0.981), Vector3(0.987, 1.149, 1.072), Vector3(0.446, 0.434, 0.393), Vector3(0.916, 0.867, 0.763), Vector3(0.493, 0.52, 0.458), Vector3(0.831, 0.71, 0.648), Vector3(0.938, 1.016, 0.98), Vector3(1.135, 1.2, 1.196), Vector3(1.004, 1.007, 0.886), Vector3(0.219, 0.213, 0.199), Vector3(0.874, 0.849, 0.793), Vector3(0.853, 0.866, 0.87), Vector3(0.81, 0.923, 0.85), Vector3(1.07, 1.103, 1.125), Vector3(0.932, 1.05, 1.036), Vector3(0.805, 0.914, 0.931), Vector3(0.932, 0.982, 0.989), Vector3(0.765, 0.672, 0.647), Vector3(0.954, 0.876, 0.866), Vector3(0.497, 0.395, 0.316), Vector3(0.883, 0.779, 0.686), Vector3(0.181, 0.135, 0.109), Vector3(0.978, 0.918, 0.907), Vector3(0.458, 0.408, 0.326), Vector3(0.679, 0.697, 0.701), Vector3(0.484, 0.438, 0.35), Vector3(0.636, 0.607, 0.534), Vector3(0.192, 0.135, 0.108), Vector3(0.733, 0.755, 0.664), Vector3(0.481, 0.455, 0.364), Vector3(0.192, 0.17, 0.141), Vector3(0.293, 0.272, 0.232), Vector3(0.775, 0.865, 0.88)]
const BROWN := [0, 1, 2, 4, 5, 6, 9, 11, 15, 16, 26, 28, 30, 31, 32, 33, 34, 35, 36, 37, 38] ## brown eyes
## lean, standard, strong, compact, tall: how wide chest (across, deep), waist, thighs, calves, arms are
const BUILDS := [[0.96, 0.94, 0.93, 0.94, 0.95, 0.92, 0.975], [1.02, 1.01, 0.99, 1.04, 1.03, 1.04, 1.0], [1.12, 1.10, 1.05, 1.15, 1.11, 1.20, 1.035], [1.07, 1.07, 1.05, 1.15, 1.14, 1.11, 0.955], [1.02, 1.00, 0.97, 1.01, 1.00, 1.01, 1.02]]
## And how he is shaped beyond that, in millimetres: shoulders, chest, belly, seat, thighs in front, calves, upper arms, forearms, neck. `own` gives each man of a build something of his own.
const FORM := [[-3, -4, -4, -3, -3, 0, -3, -1, -3], [2, 3, 0, 2, 3, 3, 2, 1, 0], [13, 14, 6, 9, 11, 7, 10, 5, 8], [6, 8, 15, 10, 13, 11, 6, 4, 6], [4, 2, -3, 1, 3, 4, 1, 1, -1]]
static func form(l: int) -> Array:
	var o := []; for i in 9: o.append((FORM[build(l)][i] + (fposmod(sin(l * 12.9898 + i * 78.233) * 43758.5453, 1.0) - 0.5) * [6, 7, 9, 6, 6, 6, 5, 3, 4][i]) * 0.001)
	return o
## One corner of head or kit as he is built, standing as he was modelled, arms half out. By its place alone, so that two sides of a seam go together.
const ALONG := Vector3(0.681, -0.732, 0.0)
static func grown(p: Vector3, f: Array) -> Vector3:
	var s := 1.0 if p.x >= 0.0 else -1.0; var q := Vector3(absf(p.x), p.y, p.z); var h := func(at: float, c: float, w: float) -> float: return exp(-pow((at - c) / w, 2.0))
	var a := q - Vector3(0.185, 1.43, -0.02); var t := a.dot(ALONG); var off := a - ALONG * t; var arm := smoothstep(-0.03, 0.04, t) * smoothstep(0.15, 0.10, off.length()) * smoothstep(0.17, 0.21, q.x + 0.25 * t) # on his arm
	var move := Vector3.ZERO
	if arm > 0.0 and t < 0.56: move += off.normalized() * arm * (f[0] * h.call(t, 0.04, 0.07) + f[6] * h.call(t, 0.17, 0.08) + f[7] * h.call(t, 0.36, 0.07))
	var trunk := 1.0 - arm
	if trunk > 0.0 and q.x < 0.30:
		var front := smoothstep(0.0, 0.08, q.z); var back := smoothstep(0.0, -0.07, q.z)
		if q.y > 0.80: move += trunk * Vector3(0, 0, front * (f[1] * h.call(q.y, 1.33, 0.08) * h.call(q.x, 0.08, 0.08) + f[2] * h.call(q.y, 1.07, 0.11) * h.call(q.x, 0.0, 0.13)))
		if q.y > 0.80: move.x += trunk * (f[1] * 0.45 * h.call(q.y, 1.32, 0.10) + f[2] * 0.6 * h.call(q.y, 1.06, 0.09)) * smoothstep(0.06, 0.14, q.x)
		move.z -= trunk * back * f[3] * h.call(q.y, 0.93, 0.08) * h.call(q.x, 0.08, 0.07)
		if q.y < 0.95:
			var leg := Vector2(q.x - 0.10, q.z - 0.01); var out := leg / maxf(leg.length(), 0.02); var th: float = f[4] * h.call(q.y, 0.68, 0.11) * (0.55 + 0.45 * front); var ca: float = f[5] * h.call(q.y, 0.34, 0.07) * (0.35 + 0.65 * back); move.x += out.x * (th + ca); move.z += out.y * (th + ca)
		if q.y > 1.44: var neck := Vector2(q.x, q.z + 0.015); var r := neck.length(); if r < 0.13: var k: float = f[8] * smoothstep(1.45, 1.50, q.y) * smoothstep(1.60, 1.54, q.y) * smoothstep(0.13, 0.08, r); neck /= maxf(r, 0.02); move.x += neck.x * k; move.z += neck.y * k
	return Vector3((q.x + move.x) * s, q.y + move.y, q.z + move.z)
const KILOS := [69.0, 76.0, 88.0, 75.0, 84.0] ## what each build weighs
static var _raw := {}
static var _made := {}
static var _skin: Skin
static var _skins := {}

static func _read() -> void:
	if not _raw.is_empty(): return
	var g: Node = (load("res://assets/men/men.glb") as PackedScene).instantiate()
	for m: MeshInstance3D in g.find_children("*", "MeshInstance3D", true, false): _raw[String(m.name)] = m.mesh; _skin = m.skin
	g.free(); g = (load("res://assets/men/more.glb") as PackedScene).instantiate()
	for m: MeshInstance3D in g.find_children("*", "MeshInstance3D", true, false): _raw[String(m.name)] = _same(m.mesh, m.skin)
	g.free(); g = (load("res://assets/men/wear.glb") as PackedScene).instantiate()
	for m: MeshInstance3D in g.find_children("*", "MeshInstance3D", true, false): _raw[String(m.name)] = _same(m.mesh, m.skin)
	g.free()

## The clothes come with a skeleton of their own, whose bones may be numbered in another order.
static func _same(m: Mesh, from: Skin) -> Mesh:
	var to := {}; for i in _skin.get_bind_count(): to[String(_skin.get_bind_name(i))] = i
	var map := []; for i in from.get_bind_count(): map.append(to[String(from.get_bind_name(i))])
	if map == range(map.size()): return m
	var a := m.surface_get_arrays(0); var b: PackedInt32Array = a[Mesh.ARRAY_BONES]; for i in b.size(): b[i] = map[b[i]]
	a[Mesh.ARRAY_BONES] = b; var o := ArrayMesh.new(); o.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); return o

static func layer(k: int) -> int: return posmod(k, 24) if k < 22 else k if k > 23 and k < MANY else 23
static func build(k: int) -> int: return [1, 0, 2, 4, 3, 1, 0, 2, 1, 4, 3][posmod(k * 3 + k / 11, 11)]

## Head and kit in one mesh. n: 0 all there is, 1 half, 2 for a distance.
## wear: -1 in his kit, 0 to 2 in the clothes of the street (assets/men/wear.glb).
const WEAR := ["m019", "m022", "m027"]
static func body(k: int, n: int, keeps := false, wear := -1) -> Mesh:
	_read(); var l := layer(k); var key := l * 4 + n + (1000 if keeps else 0) + 2000 * (wear + 1); if _made.has(key): return _made[key]
	var a: Array = _raw["Wear_%s_%d" % [WEAR[wear], n] if wear >= 0 else ("Keeper_%d" if keeps else "Body_%d") % n].surface_get_arrays(0); var h: Array = _raw["Head_%s_%d" % [HEADS[of(l)], n]].surface_get_arrays(0); _bend(h, l); var o := []; o.resize(Mesh.ARRAY_MAX); var many: int = a[Mesh.ARRAY_VERTEX].size(); var more: int = h[Mesh.ARRAY_VERTEX].size()
	for i in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TANGENT, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_BONES, Mesh.ARRAY_WEIGHTS]: var q = a[i].duplicate(); q.append_array(h[i]); o[i] = q
	var v_: PackedVector3Array = o[Mesh.ARRAY_VERTEX]; var f_ := form(l); for i in v_.size(): if v_[i].y < 1.62: v_[i] = grown(v_[i], f_)
	o[Mesh.ARRAY_VERTEX] = v_
	var u: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2].duplicate(); u.resize(many + more); o[Mesh.ARRAY_TEX_UV2] = u; var c: PackedColorArray = a[Mesh.ARRAY_COLOR].duplicate(); c.append_array(h[Mesh.ARRAY_COLOR])
	o[Mesh.ARRAY_COLOR] = c; var t: PackedInt32Array = h[Mesh.ARRAY_INDEX].duplicate(); for i in t.size(): t[i] += many
	var x: PackedInt32Array = a[Mesh.ARRAY_INDEX].duplicate(); x.append_array(t); o[Mesh.ARRAY_INDEX] = x; var f := 0
	var name_ := "Head_%s_%d" % [HEADS[of(l)], n]; var can := _faces(of(l) > 23)
	if n < 2 and can.heads.has(name_) and can.many[name_] == more: # what his face can do
		for q in 4: var c_ := PackedByteArray(); c_.resize(many * 4); c_.append_array((can.data as PackedByteArray).slice(can.heads[name_] + q * more * 4, can.heads[name_] + (q + 1) * more * 4)); o[Mesh.ARRAY_CUSTOM0 + q] = c_; f |= Mesh.ARRAY_CUSTOM_RGBA8_SNORM << (Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT + q * Mesh.ARRAY_FORMAT_CUSTOM_BITS)
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, o, [], {}, f); _made[key] = m; return m
static func _bend(a: Array, l: int) -> void:
	if not KIN.has(l): return
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var q: Array = KIN[l][3]; for i in v.size(): v[i] = shape(v[i], q)
	a[Mesh.ARRAY_VERTEX] = v
static var _face := [{}, {}]
## assets/men/faces.bin (more.bin for the last sixteen), made by art/faces.py: for every corner of every head, where four faces would put it.
static func _faces(late := false) -> Dictionary:
	var d: Dictionary = _face[int(late)]; if not d.is_empty(): return d
	var b := FileAccess.get_file_as_bytes("res://assets/men/more.bin" if late else "res://assets/men/faces.bin"); var n := b.decode_u32(0); d = JSON.parse_string(b.slice(4, 4 + n).get_string_from_utf8()); d.many = d.heads.duplicate(); var at := 4 + n; var names: Array = d.heads.keys(); names.sort()
	for k in names: var w := int(d.many[k]); d.many[k] = w; d.heads[k] = at; at += w * 16
	d.data = b; _face[int(late)] = d; return d

## What throws his shadow: the same man in a few hundred corners, each on the bone that carries most of it. Flat on the grass nobody can tell.
## COLOR.g: what it is of him, for his likeness on a wet court. four: he is in it four times, COLOR.r 0, 0.25, 0.5, 0.75, a shadow for every lamp.
static func outline(k: int, keeps := false, wear := -1, four := false) -> Mesh:
	var key := layer(k) * 4 + 3 + (1000 if keeps else 0) + 2000 * (wear + 1) + (20000 if four else 0); if _made.has(key): return _made[key]
	var a: Array = body(k, 2, keeps, wear).surface_get_arrays(0); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var b: PackedInt32Array = a[Mesh.ARRAY_BONES]; var w: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]; var per := b.size() / v.size(); var ids := {}; var to := PackedInt32Array(); var sum := PackedVector3Array(); var n := PackedInt32Array(); var on := PackedInt32Array(); var wide := 0.0
	for p in v: wide = maxf(wide, absf(p.y))
	var cell := wide / 1.8 * 0.05
	for i in v.size():
		var top := 0; for j in per: if w[i * per + j] > w[i * per + top]: top = j
		var bone := b[i * per + top]; var id := [bone, Vector3i((v[i] / cell).round())]
		if not ids.has(id): ids[id] = sum.size(); sum.append(Vector3.ZERO); n.append(0); on.append(i)
		var q: int = ids[id]; to.append(q); sum[q] += v[i]; n[q] += 1
	var o := []; o.resize(Mesh.ARRAY_MAX); var bo := PackedInt32Array(); var we := PackedFloat32Array(); for q in sum.size(): sum[q] /= n[q]; bo.append_array(b.slice(on[q] * per, (on[q] + 1) * per)); we.append_array(w.slice(on[q] * per, (on[q] + 1) * per))
	var x := PackedInt32Array(); var old: PackedInt32Array = a[Mesh.ARRAY_INDEX]; var seen := {}
	for i in range(0, old.size(), 3):
		var t := [to[old[i]], to[old[i + 1]], to[old[i + 2]]]; if t[0] == t[1] or t[1] == t[2] or t[0] == t[2]: continue
		var s := t.duplicate(); s.sort(); if seen.has(s): continue
		seen[s] = true; for q in t: x.append(q)
	var zone: PackedColorArray = a[Mesh.ARRAY_COLOR]; var c_ := PackedColorArray(); for r in (4 if four else 1): for q in on: c_.append(Color(r * 0.25 if four else 1.0, zone[q].r, 0))
	if four:
		var p1 := sum.duplicate(); var b1 := bo.duplicate(); var w1 := we.duplicate(); var x1 := x.duplicate()
		for r in range(1, 4):
			sum.append_array(p1); bo.append_array(b1); we.append_array(w1)
			for q in x1: x.append(q + r * p1.size())
	o[Mesh.ARRAY_VERTEX] = sum; o[Mesh.ARRAY_COLOR] = c_; o[Mesh.ARRAY_BONES] = bo; o[Mesh.ARRAY_WEIGHTS] = we; o[Mesh.ARRAY_INDEX] = x; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, o, [], {}, Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if per == 8 else 0); _made[key] = m; return m

## Whose hair he wears, if it is made of locks.
const WIG := {29: 18, 32: 8, 35: 10, 38: 4}
static func hair(k: int) -> Mesh: _read(); return _raw.get("Hair_" + HEADS[_wig(k)])
static func _wig(k: int) -> int: var l := layer(k); return KIN[l][1] if KIN.has(l) and KIN[l][1] >= 0 else WIG.get(of(l), of(l))
## Short hair: how long in millimetres, and whether it curls. The scalp of his head six times over, drawn by locks.gdshader, for a man who is seen from near.
const DYE := [Color(0.056, 0.037, 0.026), Color(0.062, 0.031, 0.015), Color(0.124, 0.085, 0.059), Color(0.618, 0.469, 0.328), Color(0.023, 0.017, 0.011), Color(0.067, 0.034, 0.021), Color(0.096, 0.066, 0.049), Color(0.145, 0.081, 0.056), Color(0.061, 0.051, 0.039), Color(0.039, 0.023, 0.013), Color(0.090, 0.050, 0.029), Color(0.155, 0.095, 0.055), Color(0.074, 0.060, 0.042), Color(0.162, 0.101, 0.064), Color(0.237, 0.170, 0.111), Color(0.051, 0.027, 0.009), Color(0.042, 0.021, 0.012), Color(0.169, 0.111, 0.074), Color(0.114, 0.071, 0.047), Color(0.127, 0.113, 0.099), Color(0.087, 0.068, 0.054), Color(0.090, 0.063, 0.045), Color(0.117, 0.067, 0.038), Color(0.030, 0.021, 0.013), Color(0.060, 0.040, 0.030), Color(0.194, 0.120, 0.078), Color(0.007, 0.005, 0.003), Color(0.044, 0.020, 0.008), Color(0.062, 0.038, 0.025), Color(0.115, 0.071, 0.048), Color(0.037, 0.017, 0.005), Color(0.125, 0.110, 0.089), Color(0.044, 0.036, 0.028), Color(0.059, 0.042, 0.028), Color(0.062, 0.038, 0.023), Color(0.082, 0.047, 0.024), Color(0.060, 0.040, 0.030), Color(0.060, 0.040, 0.030), Color(0.021, 0.014, 0.010), Color(0.163, 0.098, 0.057)] ## the colour of his hair
const SHORT := {0: [7, 1], 1: [5, 0], 2: [3, 0], 23: [0, 0], 24: [0, 0], 26: [0, 0], 27: [0, 0], 28: [5, 1], 31: [0, 0], 33: [8, 1], 34: [5, 1], 36: [0, 0], 37: [0, 0], 39: [3, 0], 40: [5, 1], 41: [3, 1], 42: [10, 1], 43: [3, 1], 44: [9, 1], 45: [0, 0], 46: [5, 1], 47: [5, 0]}
static func fur(k: int) -> Mesh:
	_read(); var l := layer(k); var key := 10000 + l; if _made.has(key): return _made[key]
	if SHORT.get(l, [5, 0])[0] == 0: return null
	var a: Array = _raw["Head_%s_0" % HEADS[of(l)]].surface_get_arrays(0); _bend(a, l); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var x: PackedInt32Array = a[Mesh.ARRAY_INDEX]; var on := PackedByteArray(); on.resize(v.size()); var ids := PackedInt32Array(); ids.resize(v.size()); ids.fill(-1); var take := PackedInt32Array(); var tri := PackedInt32Array()
	for i in v.size(): var p := v[i]; on[i] = int(p.y + maxf(0.0, 0.05 - p.z) * 0.6 > 1.700 or p.z < 0.01 and p.y > 1.60)
	for i in range(0, x.size(), 3):
		if on[x[i]] + on[x[i + 1]] + on[x[i + 2]] == 0: continue
		for j in 3: var q := x[i + j]; if ids[q] < 0: ids[q] = take.size(); take.append(q)
		for j in 3: tri.append(ids[x[i + j]])
	var per: int = a[Mesh.ARRAY_BONES].size() / v.size(); var o := []; o.resize(Mesh.ARRAY_MAX); var p_ := PackedVector3Array(); var n_ := PackedVector3Array(); var u_ := PackedVector2Array(); var c_ := PackedColorArray(); var b_ := PackedInt32Array(); var w_ := PackedFloat32Array(); var t_ := PackedInt32Array(); const MANY := 6
	for s in MANY:
		for q in take:
			p_.append(v[q]); n_.append(a[Mesh.ARRAY_NORMAL][q]); u_.append(a[Mesh.ARRAY_TEX_UV][q]); c_.append(Color(0, 0, 0, (s + 1.0) / MANY)); for j in per: b_.append(a[Mesh.ARRAY_BONES][q * per + j]); w_.append(a[Mesh.ARRAY_WEIGHTS][q * per + j])
		for q in tri: t_.append(q + s * take.size())
	o[Mesh.ARRAY_VERTEX] = p_; o[Mesh.ARRAY_NORMAL] = n_; o[Mesh.ARRAY_TEX_UV] = u_; o[Mesh.ARRAY_COLOR] = c_; o[Mesh.ARRAY_BONES] = b_; o[Mesh.ARRAY_WEIGHTS] = w_; o[Mesh.ARRAY_INDEX] = t_
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, o, [], {}, Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if per == 8 else 0); _made[key] = m; return m
static func down(k: int) -> ShaderMaterial:
	var l := layer(k); var m := ShaderMaterial.new(); m.shader = load("res://assets/men/locks.gdshader"); var q := _pictures(of(l)); m.set_shader_parameter("heads", q[0]); m.set_shader_parameter("heads_relief", q[1]); m.set_shader_parameter("head", float(q[2])); var s: Array = SHORT.get(l, [5, 0]); m.set_shader_parameter("long_", s[0] * 0.001); m.set_shader_parameter("curl", float(s[1])); m.set_shader_parameter("dye", DYE[of(l)]); return m
## The photograph of his head, its relief, and which of the sheet it is.
static func _pictures(l: int) -> Array: return [Pic.of("res://assets/men/heads_color.jpg"), Pic.of("res://assets/men/heads_normal.jpg"), l] if l < 24 else [Pic.of("res://assets/men/more_color.jpg"), Pic.of("res://assets/men/more_normal.jpg"), l - 24]

## His build: every bone carries its part of the body a little wider or slimmer. It costs nothing while he moves.
static func skin(kind: int) -> Skin:
	_read(); if _skins.has(kind): return _skins[kind]
	var b: Array = BUILDS[kind]; var s := Skin.new()
	for i in _skin.get_bind_count():
		var n := String(_skin.get_bind_name(i)).trim_prefix("Bip01 ").trim_prefix("L ").trim_prefix("R "); var g := _skin.get_bind_pose(i); var w := Vector3.ONE
		match n: # along the bone, deep, across
			"Head": w = Vector3.ONE * 0.945
			"Spine2", "ShoulderHalf": w = Vector3(1, b[1], b[0])
			"Spine1": w = Vector3(1, lerpf(b[1], b[2], 0.4), lerpf(b[0], b[2], 0.4))
			"Spine", "Pelvis": w = Vector3(1, b[2], b[2])
			"Thigh", "HipHalf": w = Vector3(1, b[3], b[3])
			"KneeHalf": w = Vector3(1, sqrt(b[3] * b[4]), sqrt(b[3] * b[4]))
			"Calf": w = Vector3(1, b[4], b[4])
			"UpperArm", "UpTwist", "ElbowHalf", "Forearm", "ForeTwist": var q: float = b[5] if n.begins_with("Up") else sqrt(b[5]); w = Vector3(1, q, q)
			"Clavicle": w = Vector3(1, sqrt(b[1]), sqrt(b[1]))
		s.add_named_bind(_skin.get_bind_name(i), Transform3D(Basis.from_scale(w)) * g)
	_skins[kind] = s; return s

static func coat(who: Dictionary, k: int, number: int) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://assets/men/man.gdshader"); var l := layer(k)
	var deep: float = KIN[l][2] if KIN.has(l) else 1.0; l = of(l); var his := _pictures(l); m.set_shader_parameter("deep", Vector3(deep, deep * lerpf(1.0, deep, 0.12), deep * lerpf(1.0, deep, 0.22))); m.set_shader_parameter("heads", his[0]); m.set_shader_parameter("heads_relief", his[1]); for q in [["kit", "kit_color.png"], ["kit_relief", "kit_normal.png"], ["badge", "print.png"]]: m.set_shader_parameter(q[0], Pic.of("res://assets/men/" + q[1]))
	m.set_shader_parameter("digits", Pic.of("res://assets/men/digits.png")); m.set_shader_parameter("head", float(his[2])); m.set_shader_parameter("number", number); m.set_shader_parameter("brown", 1.0 if l in BROWN else 0.0); m.set_shader_parameter("pores", Pic.of("res://assets/men/pores.png")); m.set_shader_parameter("step_", _faces(l > 23).step); m.set_shader_parameter("tone", (TONES[l] as Vector3) * Vector3(deep, deep * lerpf(1.0, deep, 0.12), deep * lerpf(1.0, deep, 0.22)))
	for q in ["shirt", "shorts", "socks", "boots"]: m.set_shader_parameter(q, who[q])
	for q in ["gloves", "palms", "strap"]: if who.has(q): m.set_shader_parameter(q, who[q])
	m.set_shader_parameter("second", who.get("second", who.shirt)); m.set_shader_parameter("trim", who.get("trim", who.get("print", Color(0.8, 0.8, 0.78)))); m.set_shader_parameter("print", who.get("print", Color(0.85, 0.85, 0.83))); m.set_shader_parameter("design", who.get("design", 0)); m.set_shader_parameter("worn", who.get("worn", 1.0)); return m
static func lock(k: int) -> ShaderMaterial:
	var out := []; for n in ["hair", "hair_soft"]: var m := ShaderMaterial.new(); m.shader = load("res://assets/men/%s.gdshader" % n); m.set_shader_parameter("locks", Pic.of("res://assets/men/heads_hair.png")); m.set_shader_parameter("head", float(_wig(k))); out.append(m)
	out[0].next_pass = out[1]; return out[0]
