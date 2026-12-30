extends Node3D
## The two technical areas: substitutes and staff on the benches, coach and assistant on their feet, physio ready.
## Models are Microsoft Rocketbox (MIT), movement is recorded (art/extras.py); each of them is worth a few joints every fourth picture only.
const Reel := preload("res://scripts/reel.gd")
const DIR := "res://assets/athlete/"
const DUGOUTS := [-18.5, 11.5]
var TINTS := [Vector3(0.02, 0.19, 0.11), Vector3(0.022, 0.03, 0.10)]
var names := ["HOME", "AWAY"]; var tints := [Color.GREEN, Color.BLUE]; var trims := [Color.WHITE, Color.WHITE]; var seats_ := [Color.WHITE, Color.WHITE]
func fixture(sides: Array) -> void: ## both clubs in their own colours, before they sit down
	_mats.clear()
	for s in 2:
		var c: Dictionary = sides[s].club; var a := Color(c.a as String); var b := Color(c.b as String); var l := a.srgb_to_linear(); TINTS[s] = Vector3(l.r, l.g, l.b) * 0.8; names[s] = (c.name as String).to_upper(); tints[s] = a; trims[s] = Color("#f6f6f2") if a.get_luminance() < 0.6 else Color("#121418"); seats_[s] = b if absf(b.get_luminance() - a.get_luminance()) > 0.1 else a
var men: Array[Dictionary] = []
var _n := 0
static var _mats := {}

const TRACK := -5.25          ## middle of the warm-up strip: behind the advertising boards, never in the game's way
const Player := preload("res://scripts/player.gd")
var warming: Array[Dictionary] = []

func _ready() -> void:
	var pack: PackedScene = load(DIR + "staff.glb")
	for e: float in [-1.0, 1.0]: _strip(e)
	for side in 2:
		var x0: float = DUGOUTS[side]; var chairs := [0, 1, 3, 4] if side == 0 else [2, 4, 5, 8]; var staff := [["Track", 6], ["Physio", 8]] if side == 0 else [["Physio", 0], ["Suit2", 6], ["Track", 9]]
		for i in 4: _sub(side, i, "sit%d" % ((i * 2 + side * 3) % 6), Vector3(x0 + 0.5 + chairs[i] * 0.665, 0.0, -5.93))
		for i in staff.size(): _man(pack, staff[i][0], side, "sit%d" % ((i * 2 + side + 1) % 6), Vector3(x0 + 0.5 + staff[i][1] * 0.665, 0.0, -5.93), 0.0, true, i + 4)
		# on their feet: home, a coach in a suit with his assistant beside him; away, a coach in a tracksuit out on his own
		if side == 0: _man(pack, "Suit", side, "talk0", Vector3(x0 + 4.4, 0, -1.45), 0.35, false, 7); _man(pack, "Track", side, "cross", Vector3(x0 + 3.2, 0, -1.6), 0.2, false, 8)
		else: _man(pack, "Track", side, "cross", Vector3(x0 + 2.0, 0, -1.45), -0.4, false, 7)
		for i in 3: # and three warming up on the track
			var p := Player.new(); add_child(p); p.dress_sub(side, 4 + i % 2 + i / 2 * -4); var out := -1.0 if side == 0 else 1.0
			p.position = Vector3(out * (28.0 + i * 6.0), 0, TRACK - 0.55 + (i % 2) * 1.10); p.turn_to(Vector3(out, 0, 0), 1.0); warming.append({p = p, way = out, out = out, wait = 0.0, legs = i, lane = p.position.z})
		_front(x0, side)
	for i in 8: _photographer(pack, -1.0 if i < 4 else 1.0, i)

func _strip(e: float) -> void: ## red rubber with three white lanes, where the substitutes run
	var st := ImmediateMesh.new(); st.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var quad := func(x0: float, x1: float, z0: float, z1: float, c: Color) -> void:
		for v: Vector2 in [Vector2(x0, z0), Vector2(x1, z0), Vector2(x1, z1), Vector2(x0, z0), Vector2(x1, z1), Vector2(x0, z1)]: st.surface_set_color(c); st.surface_set_normal(Vector3.UP); st.surface_add_vertex(Vector3(v.x, 0.012 if c.g < 0.5 else 0.016, v.y))
	var a := minf(e * 23.0, e * 50.0); quad.call(a, a + 27.0, TRACK - 1.3, TRACK + 1.3, Color(0.42, 0.10, 0.06))
	for z: float in [-1.22, 0.0, 1.22]: quad.call(a, a + 27.0, TRACK + z - 0.025, TRACK + z + 0.025, Color(0.85, 0.85, 0.82))
	st.surface_end(); var m := StandardMaterial3D.new(); m.vertex_color_use_as_albedo = true; m.vertex_color_is_srgb = true; m.roughness = 0.95; var x := MeshInstance3D.new(); x.mesh = st; x.material_override = m; x.sorting_offset = -8.0; add_child(x)

## Behind the boards at both ends: the photographers on their stools, in the orange bibs of the press, long lenses on a single leg.
func _photographer(pack: PackedScene, e: float, i: int) -> void:
	var z: float = 34.0 + [-15.5, -9.0, 8.6, 14.0][i % 4] + 0.7 * float((i * 5) % 3); var at := Vector3(e * 56.75, 0.0, z); var to := Vector3(e * 38.0, 0.6, 34.0 + (z - 34.0) * 0.3); var way := (to - at).normalized(); var yaw := atan2(way.x, way.z)
	_man(pack, "Track", 0, "sit%d" % ((i * 2 + 1) % 6), at - Vector3(0, 0.20, 0), yaw, true, i + 9); var r: Node3D = men[-1].root; men[-1]["lens"] = true; _lay(men[-1], 0.0)
	for m: MeshInstance3D in r.find_children("*", "MeshInstance3D", true, false):
		if String(m.name).ends_with("Body"): var bib: ShaderMaterial = m.material_override.duplicate(); bib.set_shader_parameter("club", Vector3(0.62, 0.13, 0.01)); m.material_override = bib
	var black := StandardMaterial3D.new(); black.albedo_color = Color("#141519"); black.roughness = 0.5; var pale := black.duplicate(); pale.albedo_color = Color("#d9d8d2")
	var n := Node3D.new(); add_child(n); var sk: Skeleton3D = men[-1].sk; var eyes := r.transform * (r.global_transform.affine_inverse() * sk.global_transform * sk.get_bone_global_pose(sk.find_bone("head")).origin) + way * 0.19 + Vector3(0, 0.05, 0); n.look_at_from_position(eyes, to); var parts := []
	var b := BoxMesh.new(); b.size = Vector3(0.15, 0.12, 0.09); parts.append([b, Vector3.ZERO, black, 0.0])
	for q: Array in [[0.045, 0.20, -0.14, pale], [0.062, 0.18, -0.32, pale], [0.068, 0.05, -0.43, black]]: var c := CylinderMesh.new(); c.top_radius = q[0]; c.bottom_radius = q[0]; c.height = q[1]; c.radial_segments = 12; c.rings = 0; parts.append([c, Vector3(0, 0, q[2]), q[3], PI / 2])
	var leg := CylinderMesh.new(); leg.top_radius = 0.014; leg.bottom_radius = 0.011; leg.height = eyes.y; leg.radial_segments = 6; leg.rings = 0; parts.append([leg, Vector3(0, -eyes.y * 0.5, -0.20), black, 0.0])
	for q: Array in parts: var x := MeshInstance3D.new(); x.mesh = q[0]; x.position = q[1]; x.rotation.x = q[3]; x.material_override = q[2]; x.layers = 2; n.add_child(x)
	var s := BoxMesh.new(); s.size = Vector3(0.36, 0.24, 0.32); var seat := MeshInstance3D.new(); seat.mesh = s; seat.material_override = black; seat.position = at + Vector3(0, 0.12, 0); seat.rotation.y = yaw; seat.layers = 2; add_child(seat)

func _sub(side: int, i: int, clip: String, at: Vector3) -> void:
	var p := Player.new(); add_child(p); p.dress_sub(side, i); Reel.ready(p.body); p.position = at; p.shade.visible = false
	men.append({sk = p.body, clip = clip, t = i * 5.3 + side * 3.1, sits = true, root = p, yaw = 0.0, shade = []}); _lay(men[-1], 0.0)

## Each dugout in its club's colours: name over the front edge and dyed seat covers.
func _front(x0: float, side: int) -> void:
	var tint: Color = tints[side]; var trim: Color = trims[side]
	var m := StandardMaterial3D.new(); m.albedo_color = tint; m.roughness = 0.6; var b := BoxMesh.new(); b.size = Vector3(7.0, 0.34, 0.05); var x := MeshInstance3D.new(); x.mesh = b; x.material_override = m; x.position = Vector3(x0 + 3.5, 2.22, -5.0); add_child(x)
	var l := Label3D.new(); l.text = names[side]; l.font = load("res://assets/ui/BarlowCondensed-Bold.ttf"); l.font_size = 96; l.pixel_size = 0.0031; l.modulate = trim; l.outline_size = 0; l.position = Vector3(x0 + 3.5, 2.22, -4.965); add_child(l)
	var c := BoxMesh.new(); c.size = Vector3(0.50, 0.66, 0.02); var cm := StandardMaterial3D.new(); cm.albedo_color = seats_[side]; cm.roughness = 0.8
	for i in 10: var s := MeshInstance3D.new(); s.mesh = c; s.material_override = cm; s.position = Vector3(x0 + 0.5 + i * 0.665, 1.10, -6.105); add_child(s)

## Jog a length, walk one, stop and shake the legs out.
func _warm(dt: float, cam: Camera3D, slow: bool) -> void:
	for d in warming:
		var p: Player = d.p; d.wait -= dt; var go := Vector3.ZERO
		if d.wait <= 0.0:
			go = Vector3(d.way, 0, (d.lane - p.position.z) * 0.8) * [2.9, 1.5, 3.4][d.legs % 3]; var x: float = p.position.x * d.out
			if (x > 47.0 and d.way == d.out) or (x < 24.0 and d.way != d.out): d.way = -d.way; d.legs += 1; d.wait = 3.5 if d.legs % 3 == 0 else 0.0; go = Vector3.ZERO
		if cam.is_position_in_frustum(to_global(p.position + Vector3(0, 1, 0))): p.visible = true; p.move(go, dt)
		else: p.visible = false; p.position += go * dt

func _man(pack: PackedScene, who: String, side: int, clip: String, at: Vector3, yaw: float, sits: bool, i: int) -> void:
	var r: Node3D = pack.instantiate(); add_child(r); var sk: Skeleton3D = r.find_children("*", "Skeleton3D", true, false)[0]; Reel.ready(sk)
	for m: MeshInstance3D in r.find_children("*", "MeshInstance3D", true, false):
		var part := String(m.name).trim_prefix(who)
		if part not in ["Body", "Head", "Opacity"]: m.get_parent().remove_child(m); m.free(); continue
		m.layers = 2; m.extra_cull_margin = 1.0; m.material_override = _mat(String(m.name), who == "Track" and part == "Body", side)
	var k := 0.97 + 0.02 * float((i * 7 + side * 3) % 4); r.scale = Vector3.ONE * k; r.position = at; r.rotation.y = yaw
	men.append({sk = sk, clip = clip, t = i * 4.7 + side * 2.3, sits = sits, root = r, yaw = yaw, shade = []}); _lay(men[-1], 0.0)

func _mat(n: String, club: bool, side: int) -> ShaderMaterial:
	var key := n + (str(side) if club or n.begins_with("Physio") else "")
	if not _mats.has(key):
		var m := ShaderMaterial.new(); m.shader = load("res://shaders/staff.gdshader"); m.set_shader_parameter("albedo_tex", load(DIR + "staff_" + n.to_lower() + (".png" if n.ends_with("Opacity") else ".jpg")))
		m.set_shader_parameter("club", TINTS[side]); m.set_shader_parameter("dye", 1.0 if club else 0.0); m.set_shader_parameter("swap", float(side == 1 and n.begins_with("Physio"))); m.set_shader_parameter("cut", 0.4 if n.ends_with("Opacity") else 0.0); _mats[key] = m
	return _mats[key]

## Shadows under the men on their feet; the bench has a roof.
func light_from(dirs: Array) -> void:
	for d in warming: (d.p as Player).light_from([dirs[0]])
	for d in men:
		if d.sits: continue
		for m: MeshInstance3D in d.shade: m.queue_free()
		d.shade = []
		for m: MeshInstance3D in d.root.find_children("*", "MeshInstance3D", true, false):
			if not (String(m.name).ends_with("Body") or String(m.name).ends_with("Head")): continue
			var x: MeshInstance3D = m.duplicate(); m.get_parent().add_child(x); x.skeleton = m.skeleton; var sm := ShaderMaterial.new(); sm.shader = load("res://shaders/shadow.gdshader")
			sm.set_shader_parameter("to_light", dirs[0][0]); sm.set_shader_parameter("dark", dirs[0][1]); x.material_override = sm; x.sorting_offset = -5.0; x.extra_cull_margin = 4.0; d.shade.append(x)

func _lay(d: Dictionary, dt: float) -> void:
	d.t += dt; var sk: Skeleton3D = d.sk; Reel.lay(sk, d.clip, d.t, 1.0)
	if d.sits: var h := sk.get_bone_pose_position(0); sk.set_bone_pose_position(0, Vector3(0, 0.845, 0) / (d.root as Node3D).scale.y + Vector3(h.x * 0.3, 0, 0))
	if d.get("lens", false): _hands_up(sk)

func _hands_up(sk: Skeleton3D) -> void: ## both hands on a camera before the eyes
	var head := sk.get_bone_global_pose(sk.find_bone("head")).origin; for x: float in [1.0, -1.0]: _reach(sk, x, head + Vector3(x * 0.07, 0.03, 0.17), Vector3(x * 0.55, -1.0, 0.1))
func _reach(sk: Skeleton3D, x: float, to: Vector3, bend: Vector3) -> void: ## one hand to a point, the elbow towards `bend`
	var s := "_L" if x > 0.0 else "_R"; var u := sk.find_bone("uparm" + s); var f := sk.find_bone("loarm" + s); var h := sk.find_bone("hand" + s); var a := sk.get_bone_global_pose(u).origin; var l1 := sk.get_bone_rest(f).origin.length(); var l2 := sk.get_bone_rest(h).origin.length(); var d := minf(a.distance_to(to), l1 + l2 - 0.01)
	var n := (to - a).normalized(); var c := clampf((l1 * l1 + d * d - l2 * l2) / (2.0 * l1 * d), -1.0, 1.0); var elbow := a + (n * c + (bend - n * bend.dot(n)).normalized() * sqrt(1.0 - c * c)) * l1
	var par := sk.get_bone_global_pose(sk.get_bone_parent(u)).basis.get_rotation_quaternion(); var q1 := Quaternion(sk.get_bone_rest(f).origin.normalized(), (par.inverse() * (elbow - a)).normalized()); sk.set_bone_pose_rotation(u, q1); var g := par * q1; var q2 := Quaternion(sk.get_bone_rest(h).origin.normalized(), (g.inverse() * (to - elbow)).normalized()); sk.set_bone_pose_rotation(f, q2); sk.set_bone_pose_rotation(h, Quaternion.IDENTITY)

## `eye` is the ball: the men on their feet turn to follow it.
func watch(eye: Vector3, dt: float, cam: Camera3D, slow: bool) -> void:
	_warm(dt, cam, slow); eye = to_local(eye)
	_n += 1; var every := 8 if slow else 4
	for i in men.size():
		if (_n + i) % every: continue
		var d := men[i]; var r: Node3D = d.root
		if dt > 0.0 and not cam.is_position_in_frustum(to_global(r.position + Vector3(0, 1, 0))): continue
		if not d.sits: r.rotation.y = lerp_angle(r.rotation.y, d.yaw + clampf(atan2(eye.x - r.position.x, eye.z - r.position.z), -1.1, 1.1), 0.06)
		_lay(d, dt * every)
		var to := sk_turn(d.sk, to_global(eye)); var sk: Skeleton3D = d.sk
		for b in [3, 4]: sk.set_bone_pose_rotation(sk.find_bone(["neck", "head"][b - 3]), sk.get_bone_pose_rotation(sk.find_bone(["neck", "head"][b - 3])) * Quaternion(Vector3.UP, to * 0.45))

func sk_turn(sk: Skeleton3D, eye: Vector3) -> float:
	var h := sk.global_transform * sk.get_bone_global_pose(sk.find_bone("chest")); var l := (h.basis.orthonormalized().inverse() * (eye - h.origin)); return clampf(atan2(l.x, l.z), -1.0, 1.0)
