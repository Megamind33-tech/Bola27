extends Node3D
## One footballer (Microsoft Rocketbox body, MIT) moved by recorded walking, jogging, sprinting and kicking.
const DIR := "res://assets/athlete/"
static var info: Dictionary
static var _mats := {}
var body: Skeleton3D
var shade: MeshInstance3D
var tree: AnimationTree
var _rig: Node3D
var _act: AnimationNodeAnimation
var _head: MeshInstance3D
var _face := 0
var _cut := false              ## skin fade instead of the head's own hairstyle
var _groomed := false
var _extra: Array[MeshInstance3D] = []
var _parts: Array[MeshInstance3D] = []

func _init() -> void:
	if info.is_empty(): info = (load(DIR + "athlete.json") as JSON).data
	_rig = (load(DIR + "athlete.glb") as PackedScene).instantiate(); add_child(_rig)
	var anim: AnimationPlayer = _rig.find_children("*", "AnimationPlayer", true, false)[0]; body = _rig.find_children("*", "Skeleton3D", true, false)[0]
	for m: MeshInstance3D in _rig.find_children("*", "MeshInstance3D", true, false):
		m.extra_cull_margin = 1.0; m.layers = 2; _parts.append(m)
		if m.name == "Shade": shade = m
	for n in ["walk", "jog", "run", "idle", "idle2"]: anim.get_animation(n).loop_mode = Animation.LOOP_LINEAR
	_motion(anim)

## idle <-> (walk, jog, sprint matched step for step), then kick, stop or celebration on top.
func _motion(anim: AnimationPlayer) -> void:
	var b := AnimationNodeBlendTree.new(); var clip := func(n: String) -> AnimationNodeAnimation:
		var a := AnimationNodeAnimation.new(); a.animation = n; return a
	var space := AnimationNodeBlendSpace1D.new(); space.min_space = 0.0; space.max_space = 9.0; space.sync = true
	for n in ["walk", "jog", "run"]: space.add_blend_point(clip.call(n), info.stride[n].stride / info.stride[n].time, -1, n)
	b.add_node("gait", space); b.add_node("gait_at", AnimationNodeTimeSeek.new()); b.add_node("idle", clip.call("idle")); b.add_node("idle_at", AnimationNodeTimeSeek.new()); b.add_node("going", AnimationNodeBlend2.new())
	_act = clip.call("kick"); b.add_node("act", _act); b.add_node("act_at", AnimationNodeTimeSeek.new()); b.add_node("acting", AnimationNodeBlend2.new())
	b.connect_node("gait_at", 0, "gait"); b.connect_node("idle_at", 0, "idle"); b.connect_node("going", 0, "idle_at"); b.connect_node("going", 1, "gait_at")
	b.connect_node("act_at", 0, "act"); b.connect_node("acting", 0, "going"); b.connect_node("acting", 1, "act_at"); b.connect_node("output", 0, "acting")
	tree = AnimationTree.new(); tree.tree_root = b; tree.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL; anim.get_parent().add_child(tree); tree.anim_player = tree.get_path_to(anim); tree.root_node = NodePath(".."); tree.active = true

var side := 0                  ## 0 home, attacking +x; 1 away
var slot := 0                  ## 0 is the goalkeeper
var pname := ""
var number := 0
var stamina := 1.0
var think := 0.0
const FACES := [[3, 4, 1, 0, 7, 5, 2, 9, 4, 8, 6], [8, 6, 0, 10, 5, 4, 11, 3, 9, 7, 2]]
const DARKER := {8: 0.86} ## second use of a face gets its own skin tone
const FADED := [[3, 6, 8, 9], [1, 3, 4, 7, 8, 9]] ## slots with the fade, so no two teammates sharing a face share a haircut
const BOOTS := [Vector3(1.0, .28, .05), Vector3(.10, .10, .11), Vector3(.92, .94, .96), Vector3(.10, .42, .92), Vector3(.82, .95, .10)]
const MARKS := [Vector3(.93, .94, .92), Vector3(.82, .66, .32), Vector3(.02, .02, .025), Vector3(.93, .92, .90)]

static func _tex(n: String) -> Texture2D: return load(DIR + n)
static func _mat(key: String, shader: String, p: Dictionary) -> ShaderMaterial:
	if not _mats.has(key):
		var m := ShaderMaterial.new(); m.shader = load("res://shaders/" + shader + ".gdshader")
		for k in p: m.set_shader_parameter(k, p[k])
		_mats[key] = m
	return _mats[key]

func dress(s: int, i: int, n: String, num: int) -> void:
	side = s; slot = i; pname = n; number = num; var keeper := i == 0; var face: int = FACES[s][i]; var kit := s + 2 if keeper else s; var tone: Array = info.tones[face]; var deep := 0.82 if i > 7 else 1.0
	var tall := 1.05 if keeper else 0.965 + fmod(i * 0.618 + s * 0.3, 1.0) * 0.075; var wide := tall * (0.97 + fmod(i * 0.377 + s * 0.21, 1.0) * 0.08); scale = Vector3(wide, tall, wide)
	_face = face; _cut = i in FADED[s]
	for m in _parts.duplicate():
		var name_ := String(m.name)
		if name_ == "Body": m.material_override = _mat("b%d_%d" % [s, i], "athlete", {albedo_tex = _tex("body_%d.jpg" % kit), normal_tex = _tex("body_nor.jpg"), mask_tex = _tex("body_mask.png"), mark_tex = _tex("mark_%d_%d.png" % [s, i]), mark_colour = MARKS[kit], tone = Vector3(tone[0], tone[1], tone[2]) * deep, boot = BOOTS[(i * 3 + s) % 5]})
		elif name_ == "Head%d" % face: _head = m; _look("cut", float(_cut)); m.material_override = _mat("h%d_%d" % [face, i], "face", {albedo_tex = _tex("head_%d.jpg" % face), normal_tex = _tex("head_%d_nor.jpg" % face), hair_tex = _tex(("fade_%d.png" if _cut else "hair_%d.png") % face), skin_tex = _tex("skin.png"), deep = deep, cropped = float(_cut), bare_tex = _tex("bare_%d.png" % face), dye = _dye()})
		elif name_ == "Lock%d" % face and not _cut: m.material_override = _mat("l%d" % face, "lock", {albedo_tex = _tex("lock_%d.png" % face)})
		elif name_ != "Shade": _parts.erase(m); m.free()
	_idle = fmod(i * 1.7 + s * 0.9, 1.0) * 10.0

## Close-ups only: hair as fine layered strands, and full sweat.
func groom(on: bool) -> void:
	if on == _groomed: return
	_groomed = on; var tight := _face in [4, 5] or _face == 1; var base: ShaderMaterial = _head.material_override; base.next_pass = null; base.set_shader_parameter("close", float(on))
	if not on:
		for k in LOOKS: _look(k, 0.0); _mood[k] = 0.0
		return
	var last := base
	for k in 16:
		var m := _mat("c%d_%s_%d" % [_face, _cut, k], "crop", {albedo_tex = _tex("head_%d.jpg" % _face), hair_tex = _tex(("fade_%d.png" if _cut else "hair_%d.png") % _face), skin_tex = _tex("skin.png"), layer = (k + 1) / 16.0, reach = (0.009 if tight else 0.013) if _cut else 0.007 if _face == 1 else 0.015 if tight else 0.010, curl = 1.0 if tight else 0.0, dye = _dye()})
		m.render_priority = 101 + k; last.next_pass = m; last = m

const LOOKS := ["shout", "smile", "strain", "breathe", "blink"]
var _mood := {shout = 0.0, smile = 0.0, strain = 0.0, breathe = 0.0, blink = 0.0}
var _since := 0.0              ## seconds the celebration has run
var _blink := 2.0
func _look(shape: String, v: float) -> void:
	var i := _head.find_blend_shape_by_name(shape)
	if i >= 0: _head.set_blend_shape_value(i, v)

## Face follows the moment, for the player seen close up: strain in a strike, open-mouthed breath when running hard, a shout then a grin after scoring.
func feel(dt: float) -> void:
	if not _groomed: return
	_since = _since + dt if cheering else 0.0; _blink -= dt; if _blink < -0.16: _blink = 1.6 + fmod(_idle * 7.31, 3.2)
	var want := {shout = 0.0, smile = 0.0, strain = 0.0, breathe = 0.0, blink = 0.0}
	if cheering:
		var yell := smoothstep(0.05, 0.3, _since) * (1.0 - smoothstep(1.7, 2.3, _since)); want.shout = yell * (0.88 + 0.12 * sin(_since * 17.0)); want.smile = smoothstep(1.8, 2.5, _since)
	elif busy: want.strain = 0.85
	elif pace > 3.0: want.breathe = smoothstep(3.0, 7.5, pace) * (0.65 + 0.35 * sin(phase * TAU)); want.strain = smoothstep(7.0, 8.5, pace) * 0.25
	for k in LOOKS: _mood[k] = move_toward(_mood[k], want[k], dt * (9.0 if want[k] > _mood[k] else 4.5)); _look(k, _mood[k])
	if _blink < 0.0: _look("blink", (1.0 - absf(_blink + 0.08) / 0.08) * (1.0 - 0.6 * _mood.shout))

func _dye() -> Vector3:
	if _face == 1: return Vector3(.012, .009, .008)
	var h: Array = info.hair[_face]; var v := Vector3(h[0], h[1], h[2]) * (0.6 if _face in [4, 5] else 0.95); return v / (1.0 + 3.0 * v.y)

func eyes() -> Vector3: return body.global_transform * body.get_bone_global_pose(body.find_bone("head")) * Vector3(0, 0.085, 0.07)

## One flattened copy of a low-detail body per floodlight direction.
func light_from(dirs: Array) -> void:
	for m in _extra: m.queue_free()
	_extra.clear()
	for d in dirs:
		var m := shade
		if d != dirs[0]: m = shade.duplicate(); shade.get_parent().add_child(m); m.skeleton = shade.skeleton; _extra.append(m)
		var sm := ShaderMaterial.new(); sm.shader = load("res://shaders/shadow.gdshader"); sm.set_shader_parameter("to_light", d[0]); sm.set_shader_parameter("dark", d[1]); m.material_override = sm; m.sorting_offset = -5.0; m.extra_cull_margin = 4.0

# ---- movement on the pitch
var pace := 0.0                 ## m/s
var facing := Vector3(1, 0, 0)
var busy := false               ## striking the ball
var phase := 0.0                ## 0..1 through one stride pair; the right foot is furthest ahead at 0.10
var _t := 0.0
var _hit := 0.0
var _drift := Vector3.ZERO
var _goal := Vector3.ZERO       ## strike direction
var _rate := 1.0
var _idle := 0.0
var _going := 0.0
var _acting := 0.0
var _yaw := 0.0
var _turn := 0.0                ## rad/s
var _lean := Vector2.ZERO
var _gait := 1.35

func turn_to(d: Vector3, k: float) -> void:
	if d.length() < 0.01: return
	var a := lerp_angle(atan2(facing.x, facing.z), atan2(d.x, d.z), k); facing = Vector3(sin(a), 0, cos(a)); rotation.y = a

func _root(t: float) -> Vector3:
	var p: Array = info.root; var x := clampf(t * 60.0, 0.0, p.size() - 1.001); var a: Array = p[int(x)]; var b: Array = p[int(x) + 1]; var k := x - int(x)
	return Vector3(lerpf(a[0], b[0], k), 0, lerpf(a[1], b[1], k))

## Metres covered by one stride pair at this speed, from the recordings.
static func stride(v: float) -> float:
	var g: Dictionary = info.stride; var w: float = g.walk.stride / g.walk.time; var j: float = g.jog.stride / g.jog.time; var r: float = g.run.stride / g.run.time
	if v < j: return lerpf(g.walk.stride, g.jog.stride, clampf((v - w) / (j - w), 0, 1))
	return lerpf(g.jog.stride, g.run.stride, (v - j) / (r - j)) if v < r else g.run.stride * (1.0 + (v - r) * 0.03)

func _pose(dt: float) -> void:
	_idle = fposmod(_idle + dt, 11.0); feel(dt)
	tree.set("parameters/gait/blend_position", _gait); tree.set("parameters/gait_at/seek_request", phase); tree.set("parameters/idle_at/seek_request", _idle); tree.set("parameters/going/blend_amount", _going)
	tree.set("parameters/act_at/seek_request", clampf(_t, 0.0, info.kick_len - 0.02 if not cheering else 4.9)); tree.set("parameters/acting/blend_amount", smoothstep(0.0, 1.0, _acting)); tree.advance(0.0)

## want: direction times speed in m/s.
func move(want: Vector3, dt: float) -> void:
	if diving > 0.0: _dive_step(dt); return
	if busy: _strike_step(dt); return
	if cheering: want = Vector3.ZERO; _acting = move_toward(_acting, 1.0, dt / 0.25 + dt / 0.24)
	var before := pace; var top := want.length(); pace = move_toward(pace, top, (6.0 if top > pace else 9.0) * dt)
	if top > 0.1: turn_to(want, 1.0 - exp(-lerpf(12.0, 5.5, clampf(pace / 8.0, 0, 1)) * dt))
	settle(before, dt)

func settle(before: float, dt: float) -> void: ## feet follow the ground covered; the body leans into turns and sprints
	position += facing * pace * dt
	if dt > 0.0:
		var k := 1.0 - exp(-9.0 * dt); _turn = lerpf(_turn, clampf(angle_difference(_yaw, rotation.y) / dt, -9.0, 9.0), k)
		_lean = _lean.lerp(Vector2(clampf(_turn * pace / 9.8, -0.34, 0.34), clampf((pace - before) / dt / 9.8, -0.22, 0.20) * 0.55), 1.0 - exp(-7.0 * dt)); _gait = lerpf(_gait, maxf(pace, 1.35), 1.0 - exp(-12.0 * dt))
	_yaw = rotation.y; var step := maxf(pace, minf(absf(_turn) * 0.30, 1.1)) # turning on the spot takes small steps
	_going = move_toward(_going, clampf(step / 0.9, 0.0, 1.0), dt * 5.0); phase = fposmod(phase + step / stride(maxf(step, 1.0)) * dt, 1.0); _acting = move_toward(_acting, 0.0, dt / 0.24)
	if _acting > 0.0: _t += dt
	_rig.rotation = Vector3(_lean.y, 0, -_lean.x); _pose(dt)

var cheering := false
func cheer(on: bool) -> void:
	if on == cheering: return
	cheering = on; _act.animation = "cheer" if on else "kick"; _t = 0.0; _acting = 0.0

## Starts the strike `lead` seconds before the foot meets the ball. Returns where the ball will be met.
func strike(dir: Vector3, lead: float, rate := 1.0) -> Vector3:
	cheer(false); busy = true; _rate = rate; _hit = info.hit; _t = _hit - lead * rate; _goal = dir; _drift = facing * pace * 0.55
	var b := Basis(Vector3.UP, atan2(dir.x, dir.z)); var toe: Array = info.hit_toe
	return position + b * (_root(_hit) - _root(_t)) + _drift * (1.0 - exp(-4.0 * lead)) / 4.0 + b * Vector3(toe[0], 0, toe[2] + 0.14)

func _strike_step(dt: float) -> void:
	var a := _root(_t); _t += dt * _rate; var b := Basis(Vector3.UP, atan2(_goal.x, _goal.z)); position += b * (_root(_t) - a) + _drift * dt; _drift *= exp(-4.0 * dt)
	turn_to(_goal, 1.0 - exp(-22.0 * dt)); _acting = move_toward(_acting, 1.0, dt / 0.11); _lean = _lean.lerp(Vector2.ZERO, 0.2); _rig.rotation = Vector3(_lean.y, 0, -_lean.x); _pose(dt)
	if _t > _hit + 0.46: busy = false; pace = 1.8; _gait = 1.8; phase = 0.62; _going = 1.0

# ---- goalkeeping
var diving := 0.0               ## seconds since take-off, 0 when on his feet
var _side := 1.0                ## +1 dives to his own left
var _reach := 0.0
var _high := 0.0
func dive(to_side: float, metres: float, height: float) -> void: diving = 0.001; _side = to_side; _reach = clampf(metres, 0.2, 2.1); _high = height;
func hands() -> Vector3: ## where his gloves are now, for the save
	var k := clampf(diving / 0.42, 0.0, 1.0); var l := facing.cross(Vector3.UP) * -_side
	return position + l * (0.05 + minf(_reach, 1.4) * k) + Vector3(0, lerpf(1.25, clampf(_high, 0.25, 2.3), k), 0)
func _dive_step(dt: float) -> void:
	var was := diving; diving += dt; var a := clampf(diving / 0.42, 0.0, 1.0); var b := clampf(was / 0.42, 0.0, 1.0); var ease := a * a * (3.0 - 2.0 * a)
	position += facing.cross(Vector3.UP) * -_side * maxf(_reach - 1.4, 0.0)  * (ease - b * b * (3.0 - 2.0 * b)); var up := smoothstep(1.15, 1.7, diving); var lean := ease * (1.0 - up) * clampf(_reach / 0.9, 0.25, 1.0)
	var rig := _rig; rig.rotation.z = -_side * lean * 1.45; rig.position.y = lean * 0.16 + maxf(_high - 0.6, 0.0) * 0.55 * sin(PI * clampf(diving / 0.75, 0.0, 1.0)); _going = move_toward(_going, 0.0, dt * 6.0); _acting = 0.0; _pose(dt)
	for n in ["_L", "_R"]:
		var i := body.find_bone("uparm" + n); var j := body.find_bone("loarm" + n); var d := body.get_bone_rest(j).origin.normalized(); var s := signf(d.x); var q := Quaternion(d, Vector3(s * 0.18, 1.0, 0.25).normalized()); var pg := body.get_bone_global_pose(body.get_bone_parent(i)).basis.get_rotation_quaternion()
		body.set_bone_pose_rotation(i, body.get_bone_pose_rotation(i).slerp(pg.inverse() * q, ease * (1.0 - up))); body.set_bone_pose_rotation(j, body.get_bone_pose_rotation(j).slerp(Quaternion.IDENTITY, ease * (1.0 - up)))
	if diving > 1.75: diving = 0.0; rig.rotation = Vector3.ZERO; rig.position = Vector3.ZERO; pace = 0.0
