class_name Men extends RefCounted
## The men of a match: one body in full kit, twenty-four heads (assets/men, made by art/rocket.py). Each man is put together once: his head on the kit, in three measures of detail, one draw each.
const HEADS := ["m007", "m301", "m016", "m019", "m300", "m026", "m006", "m027", "m008", "m176", "m013", "m001", "m025", "m011", "m021", "m024", "m175", "m014", "m005", "m017", "m020", "m003", "m002", "m106"]
## The skin of each head's cheeks beside the body's (art/rocket.py measures it).
const TONES := [Vector3(0.315, 0.31, 0.294), Vector3(0.373, 0.334, 0.303), Vector3(0.942, 0.906, 0.714), Vector3(1.332, 1.451, 1.489), Vector3(1.121, 1.049, 0.78), Vector3(0.498, 0.45, 0.405), Vector3(0.675, 0.644, 0.521), Vector3(1.159, 1.099, 1.275), Vector3(1.564, 1.815, 1.776), Vector3(0.667, 0.651, 0.62), Vector3(1.146, 1.033, 0.886), Vector3(0.668, 0.701, 0.634), Vector3(1.224, 1, 0.961), Vector3(1.277, 1.392, 1.391), Vector3(1.519, 1.553, 1.668), Vector3(1.46, 1.471, 0.961), Vector3(0.289, 0.283, 0.283), Vector3(1.304, 1.259, 1.252), Vector3(1.224, 1.222, 1.298), Vector3(1.318, 1.512, 1.439), Vector3(1.445, 1.491, 1.59), Vector3(1.237, 1.353, 1.391), Vector3(1.109, 1.259, 1.332), Vector3(1.237, 1.277, 1.368)]
const BROWN := [0, 1, 2, 4, 5, 6, 9, 11, 15, 16] ## brown eyes
## lean, standard, strong, compact, tall: how wide chest (across, deep), waist, thighs, calves, arms are
const BUILDS := [[0.99, 0.97, 0.96, 0.98, 0.98, 0.97, 0.985], [1.03, 1.01, 0.99, 1.05, 1.04, 1.05, 1.0], [1.10, 1.09, 1.04, 1.13, 1.10, 1.17, 1.02], [1.07, 1.06, 1.035, 1.14, 1.13, 1.11, 0.97], [1.05, 1.03, 0.99, 1.05, 1.03, 1.05, 1.035]]
const KILOS := [69.0, 76.0, 88.0, 75.0, 84.0] ## what each build weighs
static var _raw := {}
static var _made := {}
static var _skin: Skin
static var _skins := {}

static func _read() -> void:
	if not _raw.is_empty(): return
	var g: Node = (load("res://assets/men/men.glb") as PackedScene).instantiate()
	for m: MeshInstance3D in g.find_children("*", "MeshInstance3D", true, false): _raw[String(m.name)] = m.mesh; _skin = m.skin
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

static func layer(k: int) -> int: return posmod(k, HEADS.size()) if k < 22 else 23
static func build(k: int) -> int: return [1, 0, 2, 4, 3, 1, 0, 2, 1, 4, 3][posmod(k * 3 + k / 11, 11)]

## Head and kit in one mesh. n: 0 all there is, 1 half, 2 for a distance.
## wear: -1 in his kit, 0 to 2 in the clothes of the street (assets/men/wear.glb).
const WEAR := ["m019", "m022", "m027"]
static func body(k: int, n: int, keeps := false, wear := -1) -> Mesh:
	_read(); var l := layer(k); var key := l * 4 + n + (1000 if keeps else 0) + 2000 * (wear + 1); if _made.has(key): return _made[key]
	var a: Array = _raw["Wear_%s_%d" % [WEAR[wear], n] if wear >= 0 else ("Keeper_%d" if keeps else "Body_%d") % n].surface_get_arrays(0); var h: Array = _raw["Head_%s_%d" % [HEADS[l], n]].surface_get_arrays(0); var o := []; o.resize(Mesh.ARRAY_MAX); var many: int = a[Mesh.ARRAY_VERTEX].size(); var more: int = h[Mesh.ARRAY_VERTEX].size()
	for i in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TANGENT, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_BONES, Mesh.ARRAY_WEIGHTS]: var q = a[i].duplicate(); q.append_array(h[i]); o[i] = q
	var u: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2].duplicate(); u.resize(many + more); o[Mesh.ARRAY_TEX_UV2] = u; var c: PackedColorArray = a[Mesh.ARRAY_COLOR].duplicate(); c.append_array(h[Mesh.ARRAY_COLOR])
	o[Mesh.ARRAY_COLOR] = c; var t: PackedInt32Array = h[Mesh.ARRAY_INDEX].duplicate(); for i in t.size(): t[i] += many
	var x: PackedInt32Array = a[Mesh.ARRAY_INDEX].duplicate(); x.append_array(t); o[Mesh.ARRAY_INDEX] = x; var f := 0
	if n < 2 and _faces() and _faces().heads.has("Head_%s_%d" % [HEADS[l], n]) and _faces().many["Head_%s_%d" % [HEADS[l], n]] == more: # what his face can do
		var at: int = _faces().heads["Head_%s_%d" % [HEADS[l], n]];
		for q in 4: var c_ := PackedByteArray(); c_.resize(many * 4); c_.append_array((_faces().data as PackedByteArray).slice(at + q * more * 4, at + (q + 1) * more * 4)); o[Mesh.ARRAY_CUSTOM0 + q] = c_; f |= Mesh.ARRAY_CUSTOM_RGBA8_SNORM << (Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT + q * Mesh.ARRAY_FORMAT_CUSTOM_BITS)
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, o, [], {}, f); _made[key] = m; return m
static var _face := {}
## assets/men/faces.bin, made by art/faces.py: for every corner of every head, where four faces would put it.
static func _faces() -> Dictionary:
	if _face.is_empty():
		var b := FileAccess.get_file_as_bytes("res://assets/men/faces.bin"); var n := b.decode_u32(0); _face = JSON.parse_string(b.slice(4, 4 + n).get_string_from_utf8()); _face.many = _face.heads.duplicate(); var at := 4 + n; var names: Array = _face.heads.keys(); names.sort()
		for k in names: var w := int(_face.many[k]); _face.many[k] = w; _face.heads[k] = at; at += w * 16
		_face.data = b
	return _face

## What throws his shadow: the same man in a few hundred corners, each on the bone that carries most of it. Flat on the grass nobody can tell.
static func outline(k: int, keeps := false, wear := -1) -> Mesh:
	var key := layer(k) * 4 + 3 + (1000 if keeps else 0) + 2000 * (wear + 1); if _made.has(key): return _made[key]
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
	o[Mesh.ARRAY_VERTEX] = sum; o[Mesh.ARRAY_BONES] = bo; o[Mesh.ARRAY_WEIGHTS] = we; o[Mesh.ARRAY_INDEX] = x; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, o, [], {}, Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if per == 8 else 0); _made[key] = m; return m

static func hair(k: int) -> Mesh: _read(); return _raw.get("Hair_" + HEADS[layer(k)])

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
	for q in [["heads", "heads_color.jpg"], ["heads_relief", "heads_normal.jpg"], ["kit", "kit_color.png"], ["kit_relief", "kit_normal.png"], ["badge", "print.png"]]: m.set_shader_parameter(q[0], load("res://assets/men/" + q[1]))
	m.set_shader_parameter("digits", load("res://assets/men/digits.png")); m.set_shader_parameter("head", float(l)); m.set_shader_parameter("number", number); m.set_shader_parameter("brown", 1.0 if l in BROWN else 0.0); m.set_shader_parameter("pores", load("res://assets/men/pores.png")); m.set_shader_parameter("step_", _faces().step if _faces() else 0.0); m.set_shader_parameter("tone", (TONES[l] as Vector3).min(Vector3(1.3, 1.3, 1.3)) * 0.86)
	for q in ["shirt", "shorts", "socks", "boots"]: m.set_shader_parameter(q, who[q])
	for q in ["gloves", "palms", "strap"]: if who.has(q): m.set_shader_parameter(q, who[q])
	m.set_shader_parameter("second", who.get("second", who.shirt)); m.set_shader_parameter("trim", who.get("trim", who.get("print", Color(0.8, 0.8, 0.78)))); m.set_shader_parameter("print", who.get("print", Color(0.85, 0.85, 0.83))); m.set_shader_parameter("design", who.get("design", 0)); m.set_shader_parameter("worn", who.get("worn", 1.0)); return m
static func lock(k: int) -> ShaderMaterial: var m := ShaderMaterial.new(); m.shader = load("res://assets/men/hair.gdshader"); m.set_shader_parameter("locks", load("res://assets/men/heads_hair.png")); m.set_shader_parameter("head", float(layer(k))); return m
