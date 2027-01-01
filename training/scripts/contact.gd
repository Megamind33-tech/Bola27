class_name Contact extends MultiMeshInstance3D
## Soft darkness under every boot, every body and the ball, so that nobody floats. All of it is one drawing.
var main: Node3D
var _bones := {}
func _init(m: Node3D) -> void:
	main = m; process_priority = 100; cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var q := PlaneMesh.new(); q.size = Vector2.ONE; var mat := ShaderMaterial.new(); mat.shader = load("res://contact.gdshader"); mat.render_priority = 0; q.material = mat
	multimesh = MultiMesh.new(); multimesh.transform_format = MultiMesh.TRANSFORM_3D; multimesh.use_colors = true; multimesh.mesh = q; multimesh.instance_count = 40; multimesh.visible_instance_count = 0; custom_aabb = AABB(Vector3(-60, -1, -60), Vector3(120, 4, 120))

func _spot(i: int, at: Vector3, along: Vector3, long: float, wide: float, dark: float) -> void:
	var f := Vector3(along.x, 0, along.z); f = f.normalized() if f.length() > 0.02 else Vector3.BACK
	multimesh.set_instance_transform(i, Transform3D(Basis(Vector3(f.z, 0, -f.x) * wide, Vector3.UP, f * long), Vector3(at.x, 0.012, at.z))); multimesh.set_instance_color(i, Color(1, 1, 1, dark))

func work(men: Array, ball: Vector3) -> void:
	var i := 0
	for r in men:
		if i > 36 or not r.visible: continue
		var sk: Skeleton3D = r.skel
		if not _bones.has(sk): _bones[sk] = [sk.find_bone("Bip01 L Foot"), sk.find_bone("Bip01 L Toe0"), sk.find_bone("Bip01 R Foot"), sk.find_bone("Bip01 R Toe0"), sk.find_bone("Bip01 Pelvis")]
		var b: Array = _bones[sk]; var t: Transform3D = sk.global_transform
		for k in [0, 2]:
			var heel: Vector3 = t * sk.get_bone_global_pose(b[k]).origin; var toe: Vector3 = t * sk.get_bone_global_pose(b[k + 1]).origin
			var end: Vector3 = r.plant.toes[k / 2]; if end.distance_to(toe) < 0.5: heel += end - toe; toe = end # his boots are held to the ground after the recording has been played
			var low := minf(heel.y - 0.07, toe.y); _spot(i, heel.lerp(toe, 0.55), toe - heel, 0.46, 0.27, 0.62 * clampf(1.0 - low / 0.22, 0.0, 1.0)); i += 1
		var hip: Vector3 = t * sk.get_bone_global_pose(b[4]).origin; _spot(i, hip, Vector3.BACK, 1.25, 1.25, 0.26 * clampf(1.5 - hip.y * 0.6, 0.4, 1.0)); i += 1
	if ball.y < 0.6: _spot(i, ball, Vector3.BACK, 0.30, 0.30, 0.6 * clampf(1.0 - (ball.y - 0.11) / 0.4, 0.0, 1.0)); i += 1
	multimesh.visible_instance_count = i
