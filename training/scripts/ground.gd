class_name Ground extends Node3D
## What stands round the pitch in a match, the light over it, and the colours of the teams.
const KITS := {
	"home": {"shirt": Color(0.05, 0.16, 0.50), "shorts": Color(0.05, 0.16, 0.50), "socks": Color(0.05, 0.16, 0.50), "boots": Color(0.7, 0.7, 0.68), "tone": Vector3(1.0, 1.0, 1.0)}, "home_b": {"shirt": Color(0.05, 0.16, 0.50), "shorts": Color(0.05, 0.16, 0.50), "socks": Color(0.05, 0.16, 0.50), "boots": Color(0.04, 0.04, 0.045), "tone": Vector3(1.55, 1.6, 1.62)}, "home_c": {"shirt": Color(0.05, 0.16, 0.50), "shorts": Color(0.05, 0.16, 0.50), "socks": Color(0.05, 0.16, 0.50), "boots": Color(0.75, 0.25, 0.04), "tone": Vector3(0.7, 0.66, 0.64)},
	"away": {"shirt": Color(0.72, 0.045, 0.05), "shorts": Color(0.75, 0.75, 0.74), "socks": Color(0.72, 0.045, 0.05), "boots": Color(0.04, 0.04, 0.045), "tone": Vector3(1.6, 1.68, 1.7)}, "away_b": {"shirt": Color(0.72, 0.045, 0.05), "shorts": Color(0.75, 0.75, 0.74), "socks": Color(0.72, 0.045, 0.05), "boots": Color(0.7, 0.7, 0.68), "tone": Vector3(0.95, 0.95, 0.95)}, "away_c": {"shirt": Color(0.72, 0.045, 0.05), "shorts": Color(0.75, 0.75, 0.74), "socks": Color(0.72, 0.045, 0.05), "boots": Color(0.55, 0.7, 0.05), "tone": Vector3(1.3, 1.3, 1.3)},
	"keeper1": {"shirt": Color(0.75, 0.68, 0.05), "shorts": Color(0.04, 0.04, 0.045), "socks": Color(0.75, 0.68, 0.05), "boots": Color(0.04, 0.04, 0.045), "tone": Vector3(1.0, 1.0, 1.0)}, "keeper2": {"shirt": Color(0.08, 0.5, 0.2), "shorts": Color(0.08, 0.5, 0.2), "socks": Color(0.08, 0.5, 0.2), "boots": Color(0.7, 0.7, 0.68), "tone": Vector3(1.5, 1.55, 1.58)}}

static func light(on: Node3D) -> DirectionalLight3D:
	var e := Environment.new(); var sky := Sky.new(); var pm := PanoramaSkyMaterial.new(); pm.panorama = load("res://assets/sky.jpg"); sky.sky_material = pm; e.background_mode = Environment.BG_SKY; e.sky = sky; e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.68, 0.76, 0.9); e.ambient_light_energy = 0.42; e.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED; e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new(); we.environment = e; on.add_child(we)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-48, 38, 0); sun.light_color = Color(1, 0.95, 0.86); sun.light_energy = 0.78; sun.shadow_enabled = false; on.add_child(sun); return sun

func _ready() -> void:
	var mt := StandardMaterial3D.new(); mt.albedo_color = Color(0.05, 0.12, 0.3); mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for q in [[Vector3(0, 0.45, -38.5), Vector3(112, 0.9, 0.1)], [Vector3(-57, 0.45, 0), Vector3(0.1, 0.9, 77)], [Vector3(57, 0.45, 0), Vector3(0.1, 0.9, 77)]]:
		var m := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = q[1]; m.mesh = b; m.position = q[0]; m.material_override = mt; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(m)
