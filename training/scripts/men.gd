class_name Men extends RefCounted
## The men of a match: one body in full kit, twenty-four heads (assets/men, made by art/rocket.py). Each man is put together once: his head on the kit, in three measures of detail, one draw each.
const HEADS := ["m007", "m301", "m016", "m019", "m300", "m026", "m006", "m027", "m008", "m176", "m013", "m001", "m025", "m011", "m021", "m024", "m175", "m014", "m005", "m017", "m020", "m003", "m002", "m106"]
## The skin of each head's cheeks beside the body's (art/rocket.py measures it).
const TONES := [Vector3(0.369, 0.314, 0.255), Vector3(1.43, 1.35, 1.44), Vector3(0.932, 0.906, 0.714), Vector3(1.32, 1.45, 1.49), Vector3(1.11, 1.05, 0.78), Vector3(1.37, 1.35, 1.32), Vector3(0.667, 0.644, 0.521), Vector3(1.15, 1.1, 1.27), Vector3(1.55, 1.82, 1.78), Vector3(1.37, 1.41, 1.56), Vector3(1.13, 1.03, 0.886), Vector3(1.72, 1.68, 1.75), Vector3(1.21, 1, 0.961), Vector3(1.26, 1.39, 1.39), Vector3(1.5, 1.55, 1.67), Vector3(1.44, 1.47, 0.961), Vector3(1.11, 1.28, 1.37), Vector3(1.29, 1.26, 1.25), Vector3(1.21, 1.22, 1.3), Vector3(1.3, 1.51, 1.44), Vector3(1.43, 1.49, 1.59), Vector3(1.22, 1.35, 1.39), Vector3(1.1, 1.26, 1.33), Vector3(1.22, 1.28, 1.37)]
## Some are browner than their picture.
const TINT := {1: Vector3(0.42, 0.33, 0.265), 11: Vector3(0.60, 0.50, 0.42), 16: Vector3(0.44, 0.32, 0.245), 9: Vector3(0.66, 0.56, 0.47), 5: Vector3(0.50, 0.41, 0.335), 0: Vector3(1.35, 1.32, 1.3)}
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
	g.free()

static func layer(k: int) -> int: return posmod(k, HEADS.size()) if k < 22 else 23
static func build(k: int) -> int: return [1, 0, 2, 4, 3, 1, 0, 2, 1, 4, 3][posmod(k * 3 + k / 11, 11)]

## Head and kit in one mesh. n: 0 all there is, 1 half, 2 for a distance.
static func body(k: int, n: int, keeps := false) -> Mesh:
	_read(); var l := layer(k); var key := l * 4 + n + (1000 if keeps else 0); if _made.has(key): return _made[key]
	var a: Array = _raw[("Keeper_%d" if keeps else "Body_%d") % n].surface_get_arrays(0); var h: Array = _raw["Head_%s_%d" % [HEADS[l], n]].surface_get_arrays(0); var o := []; o.resize(Mesh.ARRAY_MAX); var many: int = a[Mesh.ARRAY_VERTEX].size(); var more: int = h[Mesh.ARRAY_VERTEX].size()
	for i in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TANGENT, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_BONES, Mesh.ARRAY_WEIGHTS]: var q = a[i].duplicate(); q.append_array(h[i]); o[i] = q
	var u: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2].duplicate(); u.resize(many + more); o[Mesh.ARRAY_TEX_UV2] = u; var c: PackedColorArray = a[Mesh.ARRAY_COLOR].duplicate(); c.append_array(h[Mesh.ARRAY_COLOR])
	o[Mesh.ARRAY_COLOR] = c; var t: PackedInt32Array = h[Mesh.ARRAY_INDEX].duplicate(); for i in t.size(): t[i] += many
	var x: PackedInt32Array = a[Mesh.ARRAY_INDEX].duplicate(); x.append_array(t); o[Mesh.ARRAY_INDEX] = x; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, o); _made[key] = m; return m

## What throws his shadow: the same man in a few hundred corners, each on the bone that carries most of it. Flat on the grass nobody can tell.
static func outline(k: int, keeps := false) -> Mesh:
	var key := layer(k) * 4 + 3 + (1000 if keeps else 0); if _made.has(key): return _made[key]
	var a: Array = body(k, 2, keeps).surface_get_arrays(0); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var b: PackedInt32Array = a[Mesh.ARRAY_BONES]; var w: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]; var per := b.size() / v.size(); var ids := {}; var to := PackedInt32Array(); var sum := PackedVector3Array(); var n := PackedInt32Array(); var on := PackedInt32Array(); var wide := 0.0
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
	m.set_shader_parameter("digits", load("res://assets/men/digits.png")); m.set_shader_parameter("head", float(l)); m.set_shader_parameter("number", number); var t: Vector3 = TINT.get(l, Vector3.ONE); m.set_shader_parameter("face", t); m.set_shader_parameter("tone", (TONES[l] as Vector3).min(Vector3(1.3, 1.3, 1.3)) * t * 0.86)
	for q in ["shirt", "shorts", "socks", "boots"]: m.set_shader_parameter(q, who[q])
	for q in ["gloves", "palms", "strap"]: if who.has(q): m.set_shader_parameter(q, who[q])
	m.set_shader_parameter("second", who.get("second", who.shirt)); m.set_shader_parameter("trim", who.get("trim", who.get("print", Color(0.8, 0.8, 0.78)))); m.set_shader_parameter("print", who.get("print", Color(0.85, 0.85, 0.83))); m.set_shader_parameter("design", who.get("design", 0)); m.set_shader_parameter("worn", who.get("worn", 1.0)); return m
static func lock(k: int) -> ShaderMaterial: var m := ShaderMaterial.new(); m.shader = load("res://assets/men/hair.gdshader"); m.set_shader_parameter("locks", load("res://assets/men/heads_hair.png")); m.set_shader_parameter("head", float(layer(k))); return m
