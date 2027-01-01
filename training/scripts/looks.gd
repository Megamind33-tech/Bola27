class_name Looks extends RefCounted
## What each man wears, and his body hung on the skeleton that moves him (see Men).
static var KITS := {"": {"shirt": Color(0.07, 0.15, 0.40), "shorts": Color(0.05, 0.052, 0.06), "socks": Color(0.62, 0.62, 0.6), "boots": Color(0.035, 0.036, 0.04)}, "mate": {"shirt": Color(0.66, 0.23, 0.05), "shorts": Color(0.05, 0.052, 0.06), "socks": Color(0.62, 0.62, 0.6), "boots": Color(0.035, 0.036, 0.04)}}
## Three bodies, one for each distance, and his shadow on the grass. who: a name in KITS; face: which man, -1 for the two of the training ground.
static func make(sk: Skeleton3D, who: String, number := 0, face := -1) -> Array:
	Twist.grow(sk); var keeps: bool = KITS[who].has("gloves"); var k := face if face >= 0 else (0 if who == "mate" else 13); var coat := Men.coat(KITS[who], k, number); var skin := Men.skin(Men.build(k) if face >= 0 else 1); var wig := Men.hair(k); var fur := Men.fur(k); var lock: ShaderMaterial = Men.lock(k) if wig else null; var out := []
	for n in 3:
		var m := MeshInstance3D.new(); m.name = ["Near", "Mid", "Far"][n]; m.mesh = Men.body(k, n, keeps); sk.add_child(m); m.skin = skin; m.skeleton = NodePath(".."); m.set_surface_override_material(0, coat); _loose(m); out.append(m); if n == 2: m.set_meta("small", true); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if wig: var h := MeshInstance3D.new(); h.name = "Hair"; h.mesh = wig; m.add_child(h); h.skin = skin; h.skeleton = NodePath("../.."); h.set_surface_override_material(0, lock); h.set_meta("small", true); h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _loose(h)
		if n == 0 and fur: var d := MeshInstance3D.new(); d.name = "Short"; d.mesh = fur; m.add_child(d); d.skin = skin; d.skeleton = NodePath("../.."); d.set_surface_override_material(0, Men.down(k)); d.set_meta("small", true); d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _loose(d)
		m.visible = false
	var shade := MeshInstance3D.new(); shade.name = "Shade"; shade.mesh = Men.outline(k, keeps); sk.add_child(shade); shade.skin = skin; shade.skeleton = NodePath(".."); shade.material_override = Pitch.shade; shade.visible = Pitch.shade != null; shade.set_meta("small", true); _loose(shade); out.append(shade); return out
static func _loose(m: MeshInstance3D) -> void: m.custom_aabb = AABB(Vector3(-150, -150, -150), Vector3(300, 300, 300)); m.extra_cull_margin = 2.0; m.lod_bias = 100.0
