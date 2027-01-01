class_name Mood extends RefCounted
## His face: he blinks, his eyes go where his mind is, he shouts for joy, grits his teeth, breathes with his mouth open. Only when somebody is near enough to see it.
static var _dice := RandomNumberGenerator.new() ## its own, so that a blink never changes a match
var r: Runner
var now := Vector4.ZERO ## eyes shut, joy, grin, fierce
var eyes := Vector2.ZERO
var mirror: Variant = null ## a place he looks at instead of the ball: the camera
var set_: Variant = null ## a face somebody asked for (the show before a match)
var _blink := 0.0
var _next := 1.0
var _dart := Vector2.ZERO
var _hold := 0.0
var _head := -1
var _bind := Basis.IDENTITY
var _rest := Vector4.ZERO
func _init(who: Runner) -> void: r = who; _next = fmod(who.get_instance_id() * 0.37, 3.0)
func wanted() -> Vector4:
	if set_ != null: return set_
	var a: String = r.mind.act; if a.begins_with("warm_joy"): return Vector4(0, 1.0, 0, 0)
	if a.begins_with("kick") or a in ["volley", "volley_m", "bike", "head", "head_m"]: return Vector4(0.1, 0.12, 0, 0.9)
	if r.state in ["duel", "slide", "poke", "gk", "dive", "air"]: return Vector4(0.0, 0.15, 0, 0.8)
	var run := clampf((r.pace - 2.5) / 4.5, 0.0, 1.0); return Vector4(0, _rest.y + 0.30 * run, _rest.z * (1.0 - run), _rest.w + 0.45 * run)
func tick(dt: float) -> void:
	if r.near > 1 or r.near < 0: return
	if _head < 0:
		_head = r.skel.find_bone("Bip01 Head"); var k: int = maxi(r.face, 0); _rest = Vector4(0.0, 0.0, [0.0, 0.16, 0.0, 0.25, 0.08][k % 5], [0.22, 0.0, 0.35, 0.05][k % 4])
		var s: Skin = (r._parts[0] as MeshInstance3D).skin; for i in s.get_bind_count(): if s.get_bind_name(i) == &"Bip01 Head" or s.get_bind_bone(i) == _head: _bind = s.get_bind_pose(i).basis
	now = now.lerp(wanted(), 1.0 - exp(-9.0 * dt)); _next -= dt
	if _next < 0.0: _next = _dice.randf_range(1.6, 5.0); _blink = 0.17
	_blink = maxf(_blink - dt, 0.0); var shut := clampf(1.3 * sin(PI * _blink / 0.17), 0.0, 1.0) if _blink > 0.0 else 0.0
	var turn := r.skel.get_bone_global_pose(_head).basis * _bind; var at := r.skel.global_transform * r.skel.get_bone_global_pose(_head).origin; var to: Vector3 = mirror if mirror != null else (r.watch.position if r.watch else r.ball.position if r.ball else at + r.skel.global_basis * turn * Vector3(0, 0, 9))
	var d := ((r.skel.global_basis * turn).orthonormalized().inverse() * (to - at)).normalized(); _hold -= dt
	if _hold < 0.0: _hold = _dice.randf_range(0.25, 1.3); _dart = Vector2(_dice.randf_range(-0.07, 0.07), _dice.randf_range(-0.04, 0.04))
	var go := Vector2(clampf(atan2(d.x, maxf(d.z, 0.05)), -0.42, 0.42), clampf(asin(clampf(d.y, -1, 1)), -0.32, 0.22)) if d.z > -0.2 else Vector2.ZERO; eyes = eyes.lerp(go + _dart, 1.0 - exp(-28.0 * dt))
	var c: ShaderMaterial = (r._parts[0] as MeshInstance3D).get_surface_override_material(0); c.set_shader_parameter("mood", Vector4(maxf(now.x + clampf(-eyes.y * 0.9, 0.0, 0.35), shut), now.y, now.z, now.w)); c.set_shader_parameter("turn", turn); c.set_shader_parameter("look", Vector2(eyes.x * 0.0245, -eyes.y * 0.0245))
