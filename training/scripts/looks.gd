class_name Looks extends RefCounted
## The master footballer's body for one man: skin, hair and training clothes. Hair that only counts close by is not drawn from further off.
static func make(who: String) -> Node3D:
	var g: Node3D = (load("res://assets/man/man.glb") as PackedScene).instantiate(); var second := who != ""; var tone := Vector3(0.84, 0.79, 0.77) if second else Vector3.ONE
	for m: MeshInstance3D in g.find_children("*", "MeshInstance3D", true, false):
		var n := String(m.name); m.custom_aabb = AABB(Vector3(-1.5, -0.4, -1.5), Vector3(3.0, 3.1, 3.0)); var k := ShaderMaterial.new(); var small := false
		match n:
			"BodySkin", "HeadSkin":
				k.shader = load("res://assets/man/skin.gdshader"); k.set_shader_parameter("tone", tone); for q in ["color", "normal", "orm"]: k.set_shader_parameter(q + "_map", load("res://assets/man/%s_%s.jpg" % [n.left(4).to_lower(), q]))
			"Shirt", "Shorts", "Socks", "Boots":
				k.shader = load("res://assets/man/cloth.gdshader"); k.set_shader_parameter("normal_map", load("res://assets/man/cloth_normal.jpg")); k.set_shader_parameter("folds", 0.1 if n == "Boots" else 0.35)
				k.set_shader_parameter("dye", (Color(0.66, 0.23, 0.05) if second else Color(0.07, 0.15, 0.40)) if n == "Shirt" else {"Shorts": Color(0.05, 0.052, 0.06), "Socks": Color(0.62, 0.62, 0.6), "Boots": Color(0.035, 0.036, 0.04)}[n])
			"LeftEyeball", "RightEyeball": k.shader = load("res://assets/man/eye.gdshader"); k.set_shader_parameter("eye_map", load("res://assets/man/eye.jpg")); small = true
			"HairCrop": k.shader = load("res://assets/man/crop.gdshader"); k.set_shader_parameter("color_map", load("res://assets/man/head_color.jpg"))
			"Hair", "Brows": k.shader = load("res://assets/man/curl.gdshader"); small = true; m.visibility_range_end = 4.5 if n == "Hair" else 6.0; if n == "Brows": k.set_shader_parameter("width", 0.00017); k.set_shader_parameter("open_root", 0.8)
			"Lashes":
				small = true; m.visibility_range_end = 6.0; var l := StandardMaterial3D.new(); l.albedo_texture = load("res://assets/man/lashes.png"); l.albedo_color = Color(0.25, 0.2, 0.18); l.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; l.cull_mode = BaseMaterial3D.CULL_DISABLED; m.set_surface_override_material(0, l)
		if k.shader: m.set_surface_override_material(0, k)
		if small: m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.set_meta("small", true)
	return g
