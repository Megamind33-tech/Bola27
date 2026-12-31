class_name Looks extends RefCounted
## The master footballer's body for one man: skin, hair and training clothes. Hair that only counts close by is not drawn from further off.
static var KITS := {"": {"shirt": Color(0.07, 0.15, 0.40), "shorts": Color(0.05, 0.052, 0.06), "socks": Color(0.62, 0.62, 0.6), "boots": Color(0.035, 0.036, 0.04)}, "mate": {"shirt": Color(0.66, 0.23, 0.05), "shorts": Color(0.05, 0.052, 0.06), "socks": Color(0.62, 0.62, 0.6), "boots": Color(0.035, 0.036, 0.04)}}
static var _skin: Skin
## who: "" or "mate" on the training ground, or any name put into KITS. bare: only what is seen from further off, for a man who is never close to a camera.
static func make(who: String, bare := false, number := 0, face := -1) -> Node3D:
	var g: Node3D = (load("res://assets/man/man.glb") as PackedScene).instantiate(); var kit: Dictionary = KITS[who]; var tone: Vector3 = kit.get("tone", Vector3(0.84, 0.79, 0.77) if who == "mate" else Vector3.ONE); var one := ShaderMaterial.new()
	one.shader = load("res://assets/man/whole.gdshader"); one.set_shader_parameter("whole_map", load("res://assets/man/whole.jpg")); one.set_shader_parameter("weave", load("res://assets/man/cloth_normal.jpg")); one.set_shader_parameter("tone", tone); one.set_shader_parameter("digits", load("res://assets/man/digits.png")); one.set_shader_parameter("number", number); one.set_shader_parameter("print", kit.get("print", Color(0.85, 0.85, 0.83)))
	if face >= 0: var f := Faces.man(face); one.set_shader_parameter("own", 1.0); one.set_shader_parameter("tone", f.skin); one.set_shader_parameter("hair", f.hair); one.set_shader_parameter("beard", f.beard); one.set_shader_parameter("shaved", 1.0 if f.shaved else 0.0)
	for q in ["shirt", "shorts", "socks", "boots"]: one.set_shader_parameter(q, kit[q])
	for m: MeshInstance3D in g.find_children("*", "MeshInstance3D", true, false):
		var n := String(m.name); if bare and n != "Mid" and n != "Far": m.free(); continue
		if face >= 0 and (n == "Mid" or n == "Far"): m.mesh = Faces.mesh(n, m.mesh, face)
		m.custom_aabb = AABB(Vector3(-1.5, -0.4, -1.5), Vector3(3.0, 3.1, 3.0)); var k := ShaderMaterial.new(); var small := false
		match n:
			"BodySkin", "HeadSkin":
				k.shader = load("res://assets/man/skin.gdshader"); k.set_shader_parameter("tone", tone); for q in ["color", "normal", "orm"]: k.set_shader_parameter(q + "_map", load("res://assets/man/%s_%s.jpg" % [n.left(4).to_lower(), q]))
			"Shirt", "Shorts", "Socks", "Boots":
				k.shader = load("res://assets/man/cloth.gdshader"); k.set_shader_parameter("normal_map", load("res://assets/man/cloth_normal.jpg")); k.set_shader_parameter("folds", 0.1 if n == "Boots" else 0.35)
				k.set_shader_parameter("dye", kit[n.to_lower()])
			"Mid", "Far": k = one; m.visible = false; if n == "Far": small = true
			"LeftEyeball", "RightEyeball": k.shader = load("res://assets/man/eye.gdshader"); k.set_shader_parameter("eye_map", load("res://assets/man/eye.jpg")); small = true
			"Curls": k.shader = load("res://assets/man/hair.gdshader"); k.set_shader_parameter("hair_map", load("res://assets/man/hair.jpg")); small = true
			"Brows": k.shader = load("res://assets/man/curl.gdshader"); small = true; m.visibility_range_end = 3.5; k.set_shader_parameter("width", 0.00017); k.set_shader_parameter("open_root", 0.8)
			"Lashes":
				small = true; m.visibility_range_end = 6.0; var l := StandardMaterial3D.new(); l.albedo_texture = load("res://assets/man/lashes.png"); l.albedo_color = Color(0.25, 0.2, 0.18); l.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; l.cull_mode = BaseMaterial3D.CULL_DISABLED; m.set_surface_override_material(0, l)
		if k.shader: m.set_surface_override_material(0, k)
		if small: m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.set_meta("small", true)
	return g

## The man for a distance hangs on the training skeleton itself: nothing has to be carried over to the master's bones for him, and he throws everyone's shadow on the grass.
static func far(form: Node3D, sk: Skeleton3D) -> Array:
	var all := form.find_children("*", "MeshInstance3D", true, false); var near := []; var mid: MeshInstance3D; var away: MeshInstance3D
	for m: MeshInstance3D in all:
		if m.name == "Mid": mid = m
		elif m.name == "Far": away = m
		if m.name == "Mid": m.lod_bias = 6.0
		else: near.append(m)
	if _skin == null and ResourceLoader.exists("res://assets/man/far.res"): _skin = load("res://assets/man/far.res")
	if _skin == null: return [near, mid, null, null]
	away.get_parent().remove_child(away); sk.add_child(away); away.transform = Transform3D.IDENTITY; away.skeleton = NodePath(".."); away.skin = _skin; away.custom_aabb = AABB(Vector3(-150, -150, -150), Vector3(300, 300, 300)); away.extra_cull_margin = 2.0; away.lod_bias = 100.0
	var shade: MeshInstance3D = away.duplicate(); shade.name = "Shade"; sk.add_child(shade); shade.material_override = Pitch.shade; shade.set_surface_override_material(0, null); shade.visible = Pitch.shade != null; shade.set_meta("small", true); return [near, mid, away, shade]
