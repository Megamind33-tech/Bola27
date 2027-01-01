class_name Cast extends Node3D
## Somebody who speaks: one of the ten grown-ups of assets/cast, or one of our footballers in what he wears. He sits or stands, talks with his hands, opens his mouth to what is heard, blinks, and looks at whom he speaks to.
static var _talk := {}
static var _bin := PackedByteArray()
const WOMEN := [2, 5, 6]
const FPS := 15.0
var who := -1 ## which of the ten, or -1: a footballer
var man: Runner
var skel: Skeleton3D
var player := AnimationPlayer.new()
var mouth := "" ## how wide it is open, fifteen times a second
var _spoke := -1.0
var at_ := Vector3(0, 1.3, 3) ## whom he looks at
var glad := 0.0 ## how much he smiles
var _sex := "m"
var _open := 0.0
var _blink := 0.0
var _next := 1.0
var _head := -1
var _neck := -1
var _bone := {}
var _turn := Vector2.ZERO
var _face := Vector3.BACK ## which way the face points, in the bone of the head
var _t := 0.0
static func _read() -> void:
	if _talk.is_empty(): _talk = JSON.parse_string(FileAccess.get_file_as_string("res://assets/cast/talk.json")); _bin = FileAccess.get_file_as_bytes("res://assets/cast/talk.bin")
func cast(k: int) -> Cast:
	_read(); who = k; _sex = "f" if k in WOMEN else "m"; var g: Node3D = load("res://assets/cast/p%d.glb" % k).instantiate(); add_child(g); skel = g.find_children("*", "Skeleton3D", true, false)[0]
	for m: MeshInstance3D in g.find_children("*", "MeshInstance3D", true, false):
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.custom_aabb = AABB(Vector3(-300, -300, -300), Vector3(600, 600, 600))
		for i in m.mesh.get_surface_count():
			var n := m.mesh.surface_get_material(i).resource_name.to_lower(); n = "hair" if "hair" in n else "head" if "head" in n else "body"; var q := StandardMaterial3D.new(); q.albedo_texture = Pic.of("res://assets/cast/p%d_%s.%s" % [k, n, "png" if n == "hair" else "jpg"]); q.roughness = 0.58 if n == "head" else 0.86 if n == "body" else 0.5; q.metallic_specular = 0.32 if n == "head" else 0.22; q.rim_enabled = n == "head"; q.rim = 0.25; q.rim_tint = 0.7
			if n == "hair": q.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS; q.cull_mode = BaseMaterial3D.CULL_DISABLED
			m.set_surface_override_material(i, q)
	_rig(); return self
## One of our own, as he stands there in his kit or his street clothes. He is in the tree already.
func own(r: Runner) -> Cast:
	_read(); man = r; add_child(r); r.see(0); skel = r.skel
	for c in skel.get_children(): if c is SkeletonModifier3D: c.active = false
	_rig(); return self
func _rig() -> void:
	add_child(player); player.root_node = player.get_path_to(skel); player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL; player.add_animation_library("", AnimationLibrary.new())
	_head = skel.find_bone("Bip01 Head"); _neck = skel.find_bone("Bip01 Neck"); for n in ["MJaw", "REyeBlinkTop", "LEyeBlinkTop", "REye", "LEye", "MBottomLip", "RMouthCorner", "LMouthCorner"]: _bone[n] = skel.find_bone("Bip01 " + n)
	_face = (skel.get_bone_global_rest(_head).basis.orthonormalized().inverse() * (skel.global_transform.basis.orthonormalized().inverse() * global_transform.basis.orthonormalized() * Vector3.BACK)).normalized()
	_low = (skel.get_bone_global_rest(_head).basis.orthonormalized().inverse() * (skel.global_transform.basis.orthonormalized().inverse() * global_transform.basis.orthonormalized() * Vector3.DOWN)).normalized()
	_next = fmod(get_instance_id() * 0.37, 2.0) + 0.5
## How he sits or stands now. clip: talk0-4, stand0-1, phone, nod, sit0-2, think, says0-3 (he talks sitting), walk.
func act(clip: String, fade := 0.35, from := -1.0) -> void:
	if not player.has_animation(clip): player.get_animation_library("").add_animation(clip, _made(clip))
	if player.current_animation == clip: return
	player.play(clip, fade); player.seek(from if from >= 0.0 else fmod(get_instance_id() * 0.61, player.current_animation_length), true)
func _made(clip: String) -> Animation:
	var c: Dictionary = _talk.clips[_sex + "_" + clip]; var bones: Array = _talk.bones; var n := int(c.n); var at := int(c.at); var a := Animation.new(); var fps: float = c.fps; a.length = (n - 1) / fps if clip != "walk" else n / fps; a.loop_mode = Animation.LOOP_LINEAR; var q := at + n * 12; var b := bones.size()
	var hip := skel.find_bone(bones[0]); var rest := skel.get_bone_rest(hip); var t := a.add_track(Animation.TYPE_POSITION_3D); a.track_set_path(t, NodePath(".:" + bones[0])); for i in n: a.position_track_insert_key(t, i / fps, rest.origin + rest.basis * Vector3(_bin.decode_float(at + i * 12), _bin.decode_float(at + i * 12 + 4), _bin.decode_float(at + i * 12 + 8)))
	for j in b:
		var k := skel.find_bone(bones[j]); if k < 0: continue
		t = a.add_track(Animation.TYPE_ROTATION_3D); a.track_set_path(t, NodePath(".:" + bones[j])); var r := skel.get_bone_rest(k).basis.get_rotation_quaternion()
		for i in n: var o := q + (i * b + j) * 8; a.rotation_track_insert_key(t, i / fps, (r * Quaternion(_bin.decode_s16(o) / 32767.0, _bin.decode_s16(o + 2) / 32767.0, _bin.decode_s16(o + 4) / 32767.0, _bin.decode_s16(o + 6) / 32767.0)).normalized())
	return a
func say(how: String) -> void: mouth = how; _spoke = 0.0
func hush() -> void: _spoke = -1.0
func _put(n: String, axis: Vector3, much: float) -> void:
	var k: int = _bone[n]; if k >= 0: skel.set_bone_pose_rotation(k, skel.get_bone_rest(k).basis.get_rotation_quaternion() * Quaternion(axis, much))
func tick(dt: float) -> void:
	_t += dt; player.advance(dt); var want := 0.0
	if _spoke >= 0.0: _spoke += dt; var i := int(_spoke * FPS); want = mouth[i].to_int() / 9.0 if i < mouth.length() else 0.0; if i >= mouth.length(): _spoke = -1.0
	_open = lerpf(_open, want, 1.0 - exp(-22.0 * dt)); _next -= dt
	if _next < 0.0: _next = randf_range(1.5, 4.5); _blink = 0.18
	_blink = maxf(_blink - dt, 0.0); var shut := sin(PI * _blink / 0.18) if _blink > 0.0 else 0.0
	# his face turns to whom he speaks to, as far as a neck goes; what the recording does with the head stays in it a little
	var w_ := global_transform.basis.orthonormalized(); var up := skel.global_transform.basis.orthonormalized().inverse() * w_; var h := skel.get_bone_global_pose(_head); var d := (w_.inverse() * (at_ - skel.global_transform * h.origin)).normalized(); var go := Vector2(clampf(atan2(d.x, d.z), -1.1, 1.1), clampf(asin(clampf(d.y, -1, 1)), -0.3, 0.3)); _turn = _turn.lerp(go, 1.0 - exp(-4.0 * dt))
	var is_ := (up.inverse() * h.basis.orthonormalized() * _face).normalized(); var by := Vector2(clampf(angle_difference(atan2(is_.x, is_.z), _turn.x), -0.9, 0.9), clampf(_turn.y - asin(clampf(is_.y, -1, 1)), -0.35, 0.35)) * 0.85
	for q in [[_neck, 0.4], [_head, 0.6]]: var g := skel.get_bone_global_pose(q[0]); var w := Basis(up * Vector3.UP, by.x * q[1]) * Basis(up * Vector3(cos(_turn.x), 0, -sin(_turn.x)), -by.y * q[1]); skel.set_bone_global_pose(q[0], Transform3D(w * g.basis, g.origin))
	if man and man.mood == null: man.mood = Mood.new(man)
	if man: man.mood.set_ = Vector4(0, 0.30 * _open, 0.55 * glad * (1.0 - 0.5 * _open), 0); man.mood.mirror = at_; man.mood.tick(dt); skel.advance(dt); return
	_put("MJaw", Vector3.BACK, 0.13 * _open)
	for k in ["REyeBlinkTop", "LEyeBlinkTop"]: var i: int = _bone[k]; if i >= 0: var p := skel.get_bone_parent(i); var down := (skel.get_bone_global_pose(p).basis.inverse() * (skel.get_bone_global_pose(_head).basis.orthonormalized() * _low)).normalized(); skel.set_bone_pose_position(i, skel.get_bone_rest(i).origin + down * shut * LID)
const LID := 1.05 ## centimetres
var _low := Vector3.DOWN
