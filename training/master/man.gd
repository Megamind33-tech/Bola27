## The master footballer, dressed in his skin. Every player will be made from him.
class_name MasterMan extends Node3D
var skeleton: Skeleton3D
static func _skin(what: String, clothed: float) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://master/skin.gdshader")
	for k in ["color", "normal", "orm"]: m.set_shader_parameter(k + "_map", load("res://master/%s_%s.png" % [what, k]))
	m.set_shader_parameter("clothes", clothed); return m
static func _brow(c: ShaderMaterial, m: Node) -> void:
	if m.name == "Brows": c.set_shader_parameter("width", 0.00017); c.set_shader_parameter("open_root", 0.8)
func _ready() -> void:
	var g: Node3D = (load("res://master/master.glb") as PackedScene).instantiate(); add_child(g); skeleton = g.find_children("*", "Skeleton3D", true, false)[0]
	var eye := ShaderMaterial.new(); eye.shader = load("res://master/eye.gdshader"); eye.set_shader_parameter("eye_map", load("res://master/eye.png"))
	var lash := StandardMaterial3D.new(); lash.albedo_texture = load("res://master/lashes.png"); lash.albedo_color = Color(0.25, 0.2, 0.18); lash.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; lash.cull_mode = BaseMaterial3D.CULL_DISABLED; lash.roughness = 0.7
	for m: MeshInstance3D in g.find_children("*", "MeshInstance3D", true, false):
		var mat: Material
		match String(m.name):
			"Body": mat = _skin("body", 1.0)
			"Head": mat = _skin("head", 0.0)
			"LeftEyeball", "RightEyeball": mat = eye
			"Lashes": mat = lash; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			"Hair", "Brows": var c := ShaderMaterial.new(); c.shader = load("res://master/curl.gdshader"); mat = c; _brow(c, m); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			"HairCrop": var k := ShaderMaterial.new(); k.shader = load("res://master/crop.gdshader"); k.set_shader_parameter("color_map", load("res://master/head_color.png")); mat = k
			_: var h := ShaderMaterial.new(); h.shader = load("res://master/hair.gdshader"); h.set_shader_parameter("mask_map", load("res://master/head_hair.png")); mat = h; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in m.mesh.get_surface_count(): m.set_surface_override_material(i, mat)
