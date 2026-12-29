extends Node3D
## One footballer (Microsoft Rocketbox body, MIT) moved by recorded walking, jogging, sprinting and kicking.
const Moves := preload("res://scripts/moves.gd")
const Talent := preload("res://scripts/talent.gd")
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
var can := {}                  ## abilities 0..100, see talent.gd
var style := ""
var run_on := 0.0              ## seconds left of a run after giving a pass
var burst := 0.0               ## seconds left of a sudden acceleration
var think := 0.0
var cool := 0.0                 ## seconds before he may challenge again
var seen := 0.0                 ## how long the keeper has watched this shot
var plan := {}
var face := Vector3.ZERO        ## keep looking this way while moving, ZERO to run normally
var press := 0.0                ## how long he has held a man up; he steps in as it grows
var leading := false            ## first man to the ball last time it was asked
var frozen := false             ## hold the first frame of an action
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
	side = s; slot = i; pname = n; number = num; Talent.give(self); var keeper := i == 0; var face: int = FACES[s][i]; var kit := s + 2 if keeper else s; var tone: Array = info.tones[face]; var deep := 0.82 if i > 7 else 1.0
	var tall := 1.05 if keeper else 0.965 + fmod(i * 0.618 + s * 0.3, 1.0) * 0.075; var wide := tall * (0.97 + fmod(i * 0.377 + s * 0.21, 1.0) * 0.08); scale = Vector3(wide, tall, wide)
	_face = face; _cut = i in FADED[s]
	for m in _parts.duplicate():
		var name_ := String(m.name)
		if name_ == "Body": m.material_override = _mat("b%d_%d" % [s, i], "athlete", {albedo_tex = _tex("body_%d.jpg" % kit), normal_tex = _tex("body_nor.jpg"), mask_tex = _tex("body_mask.png"), cloth_tex = _tex("cloth.png"), skin_tex = _tex("skin.png"), seed = fmod(i * 0.377 + s * 0.5, 1.0), mark_tex = _tex("mark_%d_%d.png" % [s, i]), mark_colour = MARKS[kit], tone = Vector3(tone[0], tone[1], tone[2]) * deep, boot = BOOTS[(i * 3 + s) % 5]})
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
		var m := _mat("c%d_%s_%d" % [_face, _cut, k], "crop", {albedo_tex = _tex("head_%d.jpg" % _face), hair_tex = _tex(("fade_%d.png" if _cut else "hair_%d.png") % _face), skin_tex = _tex("skin.png"), layer = (k + 1) / 16.0, reach = (0.006 if tight else 0.012) if _cut else 0.007 if _face == 1 else 0.015 if tight else 0.010, curl = 1.0 if tight else 0.0, fading = float(_cut), dye = _dye()})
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
	if _face == 1: return Vector3(.017, .014, .012)
	var h: Array = info.hair[_face]; var v := Vector3(h[0], h[1], h[2]) * (1.4 if _face == 4 else 1.4 if _face == 5 else 0.95); return v / (1.0 + 3.0 * v.y)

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

var kind := "kick"
func _root(t: float) -> Vector3:
	var p: Array = info.moves[kind].root; var x := clampf(t * 60.0, 0.0, p.size() - 1.001); var a: Array = p[int(x)]; var b: Array = p[int(x) + 1]; var k := x - int(x)
	return Vector3(lerpf(a[0], b[0], k), 0, lerpf(a[1], b[1], k))

## Metres covered by one stride pair at this speed, from the recordings.
static func stride(v: float) -> float:
	var g: Dictionary = info.stride; var w: float = g.walk.stride / g.walk.time; var j: float = g.jog.stride / g.jog.time; var r: float = g.run.stride / g.run.time
	if v < j: return lerpf(g.walk.stride, g.jog.stride, clampf((v - w) / (j - w), 0, 1))
	return lerpf(g.jog.stride, g.run.stride, (v - j) / (r - j)) if v < r else g.run.stride * (1.0 + (v - r) * 0.03)

var _cloth: ShaderMaterial
func _pose(dt: float) -> void:
	_idle = fposmod(_idle + dt, 11.0); feel(dt)
	if _cloth == null: for m in _parts: if m.name == "Body": _cloth = m.material_override
	if _cloth: _cloth.set_shader_parameter("beat", phase); _cloth.set_shader_parameter("flow", clampf(pace / 7.5, 0.0, 1.0))
	tree.set("parameters/gait/blend_position", _gait); tree.set("parameters/gait_at/seek_request", phase); tree.set("parameters/idle_at/seek_request", _idle); tree.set("parameters/going/blend_amount", _going)
	tree.set("parameters/act_at/seek_request", clampf(_t, 0.0, info.moves[kind].len - 0.02 if info.moves.has(kind) else 4.9)); tree.set("parameters/acting/blend_amount", smoothstep(0.0, 1.0, _acting)); tree.advance(0.0)
	if guarding > 0.01: _stance()
	elif doing == "" and diving <= 0.0 and not cheering: _poise(dt)
	if cheering: for i in [3, 4]: var q := body.get_bone_pose_rotation(i); var a := q.get_angle(); body.set_bone_pose_rotation(i, Quaternion.IDENTITY.slerp(q, minf(1.0, 0.20 / maxf(a, 0.001)))) # chin up, but the neck stays in the collar
	if doing == "" and diving <= 0.0 and (holding or _hold > 0.0): _cradle(dt); _gloves(_hold)

## How a footballer stands: weight on one leg, knees soft, chest over the toes. `alert` 1 is up on his toes near play, 0 is catching his breath.
var alert := 0.5
var _ready_ := 0.5
var resting := false            ## play is dead
func _poise(dt: float) -> void:
	_ready_ = move_toward(_ready_, alert, dt * 1.6); var w := (1.0 - _going) * (1.0 - _acting); if w < 0.01: return
	var a := _ready_; var s := 1.0 if (slot + side) % 2 == 0 else -1.0; var air := sin(_idle * TAU / 11.0 * 4.0); var sway := sin(_idle * TAU / 11.0) * 0.012
	var p := {h = Vector3(s * lerpf(0.035, 0.0, a) + sway, 0.850 - 0.045 * a, -0.015 - 0.03 * a), r = Vector3(0.07 + 0.21 * a, -s * 0.14, -s * 0.05 * (1.0 - a)), c = Vector3(-0.02 + 0.12 * a + air * 0.012, s * 0.16, s * 0.06 * (1.0 - a)), n = Vector3(-0.03 - 0.26 * a, 0, 0), flat = 1.0}
	for i in 2:
		var o := 1.0 if i == 0 else -1.0; var hip := resting and a < 0.35 and (slot % 3 == 1 or slot % 5 == 2)
		p["al" if i == 0 else "ar"] = Vector3(o * 0.70, -0.62, -0.35) if hip else Vector3(o * (0.27 + 0.20 * a), -1, -0.10 - 0.10 * a + o * s * 0.06)
		p["fl" if i == 0 else "fr"] = Vector3(-o * 0.24, -0.22, 0.16) if hip else Vector3(o * (0.03 + 0.10 * a), -0.95 + 0.42 * a, 0.36 + 0.45 * a)
	var stand := Vector3(s * (0.105 + 0.045 * a), 0.102, -0.05); var free := Vector3(-s * (0.155 + 0.03 * a), 0.102, 0.10); p.feet = [stand, free] if s > 0.0 else [free, stand]
	wear(p, w * 0.9)

## want: direction times speed in m/s.
## 1.0 is an ordinary professional; tired legs lose up to a tenth.
func swift() -> float: return (0.88 + can.pace * 0.0015) * lerpf(0.90, 1.0, smoothstep(0.0, 0.5, stamina)) * (1.10 if burst > 0.0 else 1.0)

func move(want: Vector3, dt: float) -> void:
	if diving > 0.0: _dive_step(dt); return
	if doing != "": _act_step(dt); return
	guarding = move_toward(guarding, 0.0, dt * 5.0); _slip = Vector2(0, pace)
	if busy: _strike_step(dt); return
	if cheering:
		if kind != "cheer": position += Basis(Vector3.UP, rotation.y) * (_root(_t + dt) - _root(_t))
		want = Vector3.ZERO; _acting = move_toward(_acting, 1.0, dt / 0.25 + dt / 0.24)
	var before := pace; var top := want.length(); pace = move_toward(pace, top, (lerpf(11.0, 4.5, clampf(pace / 7.0, 0, 1)) * (1.9 if burst > 0.0 else 0.72 + can.pace * 0.0036) if top > pace else 10.0) * dt)
	if top > 0.1: turn_to(want, 1.0 - exp(-lerpf(12.0, 5.5, clampf(pace / 8.0, 0, 1)) * (0.62 + can.dribbling * 0.005) * dt))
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
	cheering = on; kind = ["cheer", "cheer_arms", "cheer_leap", "cheer_knees"][(slot + number) % 4] if on else "kick"; _act.animation = kind; _t = 0.0; _acting = 0.0

## Starts the strike `lead` seconds before the foot meets the ball. Returns where the ball will be met.
func strike(dir: Vector3, lead: float, rate := 1.0, how := "kick") -> Vector3:
	cheer(false); kind = how; _act.animation = how; busy = true; _rate = rate; _hit = info.moves[how].hit; _t = _hit - lead * rate; _goal = dir; _drift = facing * pace * 0.55
	var b := Basis(Vector3.UP, atan2(dir.x, dir.z)); var toe: Array = info.moves[how].toe
	return position + b * (_root(_hit) - _root(_t)) + _drift * (1.0 - exp(-4.0 * lead)) / 4.0 + b * Vector3(toe[0], 0, toe[2] + 0.14)

func _strike_step(dt: float) -> void:
	var a := _root(_t); _t += dt * _rate; var b := Basis(Vector3.UP, atan2(_goal.x, _goal.z)); position += b * (_root(_t) - a) + _drift * dt; _drift *= exp(-4.0 * dt)
	turn_to(_goal, 1.0 - exp(-22.0 * dt)); _acting = move_toward(_acting, 1.0, dt / 0.11); _lean = _lean.lerp(Vector2.ZERO, 0.2); _rig.rotation = Vector3(_lean.y, 0, -_lean.x); _pose(dt)
	if _t > _hit + (0.46 if kind == "kick" else 0.32): busy = false; pace = 1.8; _gait = 1.8; phase = 0.62; _going = 1.0

# ---- actions made of keyed poses: tackles, headers, throw-ins, stumbles, catches and dives
var doing := ""                 ## clip being played, "" when none
var _at := 0.0
var _push := Vector3.ZERO       ## ground speed carried through the action
var _fade := 0.0
var _last_pose := {}
var _hold := 0.0                ## 0..1 hands closed round the ball at the chest
var grab := Vector3.INF         ## world point the gloves go to
var guarding := 0.0             ## 0..1 low, side-stepping stance facing the ball
var _step := 0.0
var _slip := Vector2.ZERO       ## sideways and forward speed in the player's own frame
var diving := 0.0               ## seconds since the dive began, 0 when on his feet
var _dive := {}

func act(clip: String, push := Vector3.ZERO) -> void:
	doing = clip; _at = 0.0; frozen = false; _push = push; busy = false; _acting = 0.0
func idle_() -> bool: return doing == "" and diving <= 0.0 and not busy
func airborne() -> float: ## how far the feet are off the grass
	if not Moves.AIR.has(doing): return 0.0
	var a: Array = Moves.AIR[doing]; var k := clampf((_at - a[0]) / (a[1] - a[0]), 0.0, 1.0); return 4.0 * k * (1.0 - k) * a[2]

func _act_step(dt: float) -> void:
	_at = 0.0 if frozen else _at + dt; var slow := 3.2 if doing == "slide" else 5.0 if doing in ["fall", "stumble"] else 3.5
	position += _push * dt; _push *= exp(-slow * dt * (0.4 if doing == "slide" and _at < 0.35 else 1.0)); _going = move_toward(_going, 0.0, dt * 4.0); guarding = move_toward(guarding, 0.0, dt * 4.0)
	_lean = _lean.lerp(Vector2.ZERO, 0.2); _rig.rotation = Vector3(_lean.y, 0, -_lean.x); _yaw = rotation.y; _turn = 0.0; _pose(dt)
	var pose := Moves.at(doing, _at); pose.lift = airborne(); wear(pose, pose.w)
	if grab != Vector3.INF:
		_cradle(dt); _gloves(_hold if _hold > 0.0 else smoothstep(0.02, 0.2, _at) * pose.w)
	if doing in ["slide", "fall", "stumble", "scoop"]: _on_grass()
	if _at >= Moves.LENGTH[doing]: pace = minf(_push.length(), 2.0); doing = ""; _gait = 1.4

## Sideways and backward steps while watching the ball, for keepers and for defenders who hold a man up.
func guard(want: Vector3, look: Vector3, dt: float, low := 1.0) -> void:
	if diving > 0.0 or doing != "" or busy or cheering: move(want, dt); return
	turn_to(look, 1.0 - exp(-10.0 * dt)); var now := facing.cross(Vector3.UP) * -_slip.x + facing * _slip.y; now = now.move_toward(want, 11.0 * dt); position += now * dt; pace = now.length()
	_slip = Vector2(-now.dot(facing.cross(Vector3.UP)), now.dot(facing)); guarding = move_toward(guarding, low, dt * 5.0); _going = move_toward(_going, 0.0, dt * 6.0); _acting = move_toward(_acting, 0.0, dt / 0.24); _gait = 1.4; _yaw = rotation.y; _turn = 0.0
	_lean = _lean.lerp(Vector2.ZERO, 0.15); _rig.rotation = Vector3(_lean.y, 0, -_lean.x); _step = fposmod(_step + dt * clampf(1.5 + pace * 0.55, 1.5, 3.4), 1.0) if pace > 0.15 else 0.0; _pose(dt)

## The set stance. Feet are planted by leg geometry: each foot stays put on the grass while the body passes over it, then steps.
func _stance() -> void:
	var g := guarding; var keeper := slot == 0; var wide := 0.20 if keeper else 0.15; var deep := (0.15 if keeper else 0.10) * g; var rate := clampf(1.5 + pace * 0.55, 1.5, 3.4)
	var p := {h = Vector3(0, 0.895 - deep, -0.03 * g), r = Vector3(0.30, 0, 0), c = Vector3(0.14, 0, 0), n = Vector3(-0.32, 0, 0), flat = 1.0, w = g, lift = 0.0, feet = []}
	if keeper: p.al = Vector3(.62, -.85, .22); p.fl = Vector3(.10, -.35, 1); p.ar = Vector3(-.62, -.85, .22); p.fr = Vector3(-.10, -.35, 1)
	else: p.al = Vector3(.60, -.95, -.05); p.fl = Vector3(.35, -.55, .8); p.ar = Vector3(-.60, -.95, -.05); p.fr = Vector3(-.35, -.55, .8)
	for i in 2:
		var s := 1.0 if i == 0 else -1.0; var f := fposmod(_step + i * 0.5, 1.0); var on := pace > 0.15; var reach := _slip / rate * 0.5; var k := 0.0; var up := 0.0
		if on: k = 0.5 - f / 0.55 if f < 0.55 else -0.5 + smoothstep(0.0, 1.0, (f - 0.55) / 0.45); up = sin(PI * (f - 0.55) / 0.45) * 0.06 if f >= 0.55 else 0.0
		p.feet.append(Vector3(s * wide + reach.x * k * 1.1, 0.102 + up, (0.0 if keeper else s * 0.08) + reach.y * k * 1.1))
	wear(p, g)

func _arc(a: Vector3, b: Vector3) -> Quaternion: return Quaternion(a.normalized(), b.normalized()) if a.normalized().dot(b.normalized()) > -0.999 else Quaternion(Vector3.RIGHT, PI)
## The collar bone and shoulder blade carry about a third of every raised arm, or the shoulder caves in.
func _shrug(dir: Vector3, c: int) -> Quaternion:
	var q := _arc(_rest(c + 2), dir); var a := q.get_angle(); if a > PI: a = TAU - a; q = -q
	return Quaternion(q.get_axis().normalized(), clampf((a - 0.45) * 0.40, 0.0, 0.62)) if a > 0.46 else Quaternion.IDENTITY
func _rest(i: int) -> Vector3: return body.get_bone_rest(i).origin
static func _turned(e: Vector3) -> Quaternion: return Quaternion.from_euler(e)

## Puts a keyed pose on the skeleton, blended by `w` over whatever the recordings gave.
func wear(p: Dictionary, w: float) -> void:
	if w <= 0.0: return
	var g: Array[Quaternion] = []; g.resize(21); var h := _turned(p.r); var base: Vector3 = Moves.BASE.h
	g[0] = h; g[1] = h * _turned(p.c * 0.45); g[2] = h * _turned(p.c); g[3] = g[2] * _turned(p.get("n", Vector3.ZERO) * 0.5); g[4] = g[2] * _turned(p.get("n", Vector3.ZERO))
	var hips: Vector3 = p.h; var ball := (body.global_transform.affine_inverse() * grab) if grab != Vector3.INF else Vector3.INF
	for s in 2: # arms
		var c := 5 + s * 4; var ua: Vector3 = p.get("al" if s == 0 else "ar", Moves.BASE.al if s == 0 else Moves.BASE.ar); var la: Vector3 = p.get("fl" if s == 0 else "fr", Moves.BASE.fl if s == 0 else Moves.BASE.fr)
		g[c] = g[2] * _shrug(ua, c); g[c + 1] = g[c] * _arc(_rest(c + 2), g[c].inverse() * (g[2] * ua)); g[c + 2] = g[c + 1] * _arc(_rest(c + 3), g[c + 1].inverse() * (g[2] * la)); g[c + 3] = g[c + 2]
	var legs: Array = p.get("feet", [])
	for s in 2:
		var t := 13 + s * 4; var th: Vector3 = p.get("tl" if s == 0 else "tr", Moves.BASE.tl); var sh: Vector3 = p.get("sl" if s == 0 else "sr", Moves.BASE.sl)
		if legs.is_empty(): th = h * th; sh = h * sh
		else: # reach the planted foot: law of cosines, knee forward
			var root := hips + h * _rest(t); var d: Vector3 = legs[s] - root; var a := _rest(t + 1).length(); var b := _rest(t + 2).length(); var l := clampf(d.length(), 0.3, a + b - 0.004); var u := d.normalized(); var x := (a * a - b * b + l * l) / (2.0 * l); var pole := (Vector3((1.0 if s == 0 else -1.0) * 0.28, 0, 1) - u * u.dot(Vector3((1.0 if s == 0 else -1.0) * 0.28, 0, 1))).normalized(); th = u * x + pole * sqrt(maxf(a * a - x * x, 0.0)); sh = u * l - th
		g[t] = h * _arc(_rest(t + 1), h.inverse() * th); g[t + 1] = g[t] * _arc(_rest(t + 2), g[t].inverse() * sh); g[t + 2] = g[t + 1].slerp(_turned(Vector3(0, h.get_euler().y + (0.25 if s == 0 else -0.25), 0)), p.get("flat", 1.0)); g[t + 3] = g[t + 2]
	if legs.is_empty() and p.get("lift", 0.0) >= 0.0 and not p.has("held"): # rest the lowest part on the grass
		var low := INF; var spots := {0: 0.13}; var pos := {0: hips}
		for s in 2: var t := 13 + s * 4; pos[t] = hips + h * _rest(t); pos[t + 1] = pos[t] + g[t] * _rest(t + 1); pos[t + 2] = pos[t + 1] + g[t + 1] * _rest(t + 2); pos[t + 3] = pos[t + 2] + g[t + 2] * _rest(t + 3); spots[t + 1] = 0.07; spots[t + 2] = 0.10; spots[t + 3] = 0.02
		for i in spots: low = minf(low, pos[i].y - spots[i])
		hips.y += maxf(-low, 0.0) if doing in ["slide", "fall"] else p.get("lift", 0.0) - low
	body.set_bone_pose_position(0, body.get_bone_pose_position(0).lerp(hips, w))
	var made: Array[Quaternion] = []; made.resize(21); made[0] = body.get_bone_pose_rotation(0).slerp(g[0], w); body.set_bone_pose_rotation(0, made[0])
	for i in range(1, 21):
		var up := body.get_bone_parent(i); var was := made[up] * body.get_bone_pose_rotation(i); made[i] = was.slerp(g[i], w); body.set_bone_pose_rotation(i, made[up].inverse() * made[i])

## Bends each arm so the palm meets the ball, from whatever the arms were doing.
func _gloves(k: float, spread := 0.11, trail := 1.0, near := 0) -> void: ## `trail` weakens the arm furthest from the ball
	if grab == Vector3.INF or k <= 0.0: return
	var to := body.global_transform.affine_inverse() * grab; var chest := body.get_bone_global_pose(2); var cq := chest.basis.get_rotation_quaternion(); var cx := cq * Vector3.RIGHT; var cy := cq * Vector3.UP; var cz := cq * Vector3.BACK; var gap := (to - chest.origin).normalized(); var raised := smoothstep(-0.1, 0.7, gap.dot(cy))
	for s in 2:
		var w := k * (trail if near != 0 and (s == 0) != (near > 0) else 1.0); var c := 5 + s * 4; var out := cx * (1.0 if s == 0 else -1.0); var aim := to + out * spread - gap * 0.05
		if gap.dot(cz) < 0.25: aim += cz * 0.10 # arms pass in front of the face, not through it
		var first := (aim - chest * (_rest(c) + _rest(c + 1))).normalized(); body.set_bone_pose_rotation(c, body.get_bone_pose_rotation(c).slerp(_shrug(cq.inverse() * first, c), w))
		var par := body.get_bone_global_pose(c); var root := par * _rest(c + 1); var d := aim - root; var a := _rest(c + 2).length(); var b := _rest(c + 3).length() + 0.06; var l := clampf(d.length(), 0.18, a + b - 0.01); var u := d.normalized()
		var x := (a * a - b * b + l * l) / (2.0 * l); var hint := (out * 0.6 - cy * 0.9 - cz * 0.2).lerp(out * 1.0 + cz * 0.35, raised); var pole := (hint - u * u.dot(hint)).normalized(); var ua := u * x + pole * sqrt(maxf(a * a - x * x, 0.0)); var la := u * l - ua; var q := par.basis.get_rotation_quaternion()
		var q1 := q * _arc(_rest(c + 2), q.inverse() * ua); var q2 := q1 * _arc(_rest(c + 3), q1.inverse() * la)
		body.set_bone_pose_rotation(c + 1, body.get_bone_pose_rotation(c + 1).slerp(q.inverse() * q1, w)); body.set_bone_pose_rotation(c + 2, body.get_bone_pose_rotation(c + 2).slerp(q1.inverse() * q2, w)); body.set_bone_pose_rotation(c + 3, body.get_bone_pose_rotation(c + 3).slerp(Quaternion.IDENTITY, w * 0.7))

var holding := false            ## the keeper has the ball
func _cradle(dt: float) -> void: ## a caught ball is drawn in to the chest
	_hold = move_toward(_hold, float(holding), dt * 6.0)
	if holding: grab = grab.lerp(chest_ball(), 1.0 - exp(-7.0 * dt)) if grab != Vector3.INF else chest_ball()
	elif _hold <= 0.0 and doing == "" and diving <= 0.0: grab = Vector3.INF
const FLESH := {head = 0.115, uparm_L = 0.095, uparm_R = 0.095, chest = 0.12, hips = 0.13, thigh_L = 0.105, thigh_R = 0.105, shin_L = 0.062, shin_R = 0.062, foot_L = 0.055, foot_R = 0.055} ## half-thickness of the body round each joint
static var _ids := {}
## Nothing goes through the grass: the body rests on whatever is lowest, and an arm that would be under it slides out in front.
func _on_grass(k := 1.0) -> void:
	if _ids.is_empty(): for n: String in FLESH: _ids[body.find_bone(n)] = FLESH[n]
	var low := 0.0; for i: int in _ids: low = minf(low, body.get_bone_global_pose(i).origin.y - _ids[i])
	if low < 0.0: body.set_bone_pose_position(0, body.get_bone_pose_position(0) + Vector3(0, -low * k, 0))
	for s in 2:
		var c := 5 + s * 4; var a := body.get_bone_global_pose(c + 1).origin; var e := body.get_bone_global_pose(c + 2).origin; var h := body.get_bone_global_pose(c + 3).origin
		if e.y > 0.055 and h.y > 0.045: continue
		var d := e - a; var l := d.length(); var y := maxf(0.06 - a.y, d.y); var fl := Vector3(d.x, 0, d.z + 0.08); fl = fl.normalized() * sqrt(maxf(l * l - y * y, 0.0)); var ua := fl + Vector3(0, y, 0); var g := h - e; var ll := g.length(); var y2 := maxf(0.05 - (a.y + ua.y), g.y); var f2 := Vector3(g.x, 0, g.z + 0.05).normalized() * sqrt(maxf(ll * ll - y2 * y2, 0.0)); var la := f2 + Vector3(0, y2, 0)
		var q := body.get_bone_global_pose(c).basis.get_rotation_quaternion(); var q1 := q * _arc(_rest(c + 2), q.inverse() * ua); var q2 := q1 * _arc(_rest(c + 3), q1.inverse() * la); body.set_bone_pose_rotation(c + 1, q.inverse() * q1); body.set_bone_pose_rotation(c + 2, q1.inverse() * q2)

func bone(n: String) -> Vector3: return body.global_transform * body.get_bone_global_pose(body.find_bone(n)).origin
func hands() -> Vector3: return (bone("hand_L") + bone("hand_R")) * 0.5
func chest_ball() -> Vector3: ## where he cradles a ball
	var c := body.global_transform * body.get_bone_global_pose(2); return c.origin + c.basis.z.normalized() * 0.27 - c.basis.y.normalized() * 0.10

# ---- diving: crouch, push off, fly to the point the ball will pass, land on the side, get up
const UP_AT := 1.05            ## seconds on the ground before rising
## `to`: world point to reach. `time`: seconds until the ball is there. He goes only as far as his legs can take him.
func dive(to: Vector3, time: float) -> void:
	var left := -facing.cross(Vector3.UP); var off := (to - position).dot(left); var s := signf(off) if off != 0.0 else 1.0; var y := clampf(to.y, 0.15, 2.45) / scale.y; off = absf(off)
	var tilt := lerpf(1.50, 0.62, smoothstep(0.5, 2.1, y)); tilt = lerpf(tilt, 0.25, smoothstep(0.9, 0.3, off)) if y > 1.2 else tilt; var u := Vector2(off, maxf(y - 0.8, -0.5)).normalized()
	var hip_y := clampf(y - u.y * 0.60 - cos(tilt) * 0.62, 0.20, 1.28); var hip_x := maxf(off - u.x * 0.62 - sin(tilt) * 0.62, 0.0); var t := clampf(time, 0.26, 0.62); hip_x = minf(hip_x, 3.9 * maxf(t - 0.10, 0.0))
	diving = 0.001; doing = ""; busy = false; _dive = {s = s, left = left, far = hip_x, y = hip_y, tilt = tilt, t = t, done = 0.0}; grab = to

func _dive_step(dt: float) -> void:
	diving += dt; var d := _dive; var t: float = d.t; var s: float = d.s; var fly := clampf((diving - 0.10) / (t - 0.10), 0.0, 1.0); var land := t + 0.16 + sqrt(maxf(d.y - 0.2, 0.0) / 4.9); var fall := clampf((diving - t) / (land - t), 0.0, 1.0); var rise := smoothstep(land + UP_AT * 0.45, land + UP_AT, diving)
	var slide := 0.35 * smoothstep(t, land + 0.25, diving); var way: float = d.far * (fly * (1.6 - 0.6 * fly)) + slide * minf(d.far + 0.15, 1.0); position += d.left * s * (way - d.done); d.done = way
	var crouch := smoothstep(0.0, 0.10, diving); var hy := lerpf(0.76, d.y, smoothstep(0.0, 1.0, fly)); if fall > 0.0: hy = lerpf(d.y, 0.17, fall * fall)
	var tilt := lerpf(0.10, d.tilt, smoothstep(0.0, 0.95, fly)); tilt = lerpf(tilt, 1.52, fall); var curl := smoothstep(0.0, 0.5, diving - land)
	var lead := lerpf(0.35, 0.85, fly) - curl * 0.1; var L := "l" if s > 0.0 else "r"; var R := "r" if s > 0.0 else "l"
	var p := {h = Vector3(0, hy, 0), r = Vector3(0.10 + curl * 0.25, s * 0.18 * fly, -s * tilt), c = Vector3(0.05 + curl * 0.2, 0, s * 0.18 * sin(PI * minf(diving / land, 1.0))), n = Vector3(-0.05, 0, s * 0.35 * fly * (1.0 - fall)), flat = 0.0, w = crouch, held = true}
	p["t" + L] = Vector3(s * .10, -1.0 + lead * 0.45, lead); p["s" + L] = Vector3(0, -.75, -.75 * fly - .2); p["t" + R] = Vector3(-s * lerpf(.30, .10, fall), -1, lerpf(.25, -.12, fly) + curl * .45); p["s" + R] = Vector3(-s * .05, -1, -.18 - curl * .6)
	p["a" + L] = Vector3(s * lerpf(.75, .35, fly), lerpf(.25, 1.0, fly), .40 + smoothstep(t, land, diving) * .9); p["f" + L] = Vector3(s * .10, 1.0, .45 + curl * .3); p["a" + R] = Vector3(-s * lerpf(.75, .30, fly), lerpf(-.1, 1.0, fly) - curl * .75, .55); p["f" + R] = Vector3(s * lerpf(.0, .35, fly), 1.0 - curl * .4, .55 + curl * .4)
	if rise > 0.0: # roll to the knees, a hand down, then up
		var up := smoothstep(land + UP_AT, land + UP_AT + 0.45, diving); var kneel := {h = Vector3(0, .50, 0), r = Vector3(.45, 0, -s * .12), c = Vector3(.30, 0, 0), n = Vector3(-.4, 0, 0), tl = Vector3(.16, -.30, .95), sl = Vector3(0, -1, -.2), tr = Vector3(-.12, -1, .1), sr = Vector3(0, -.2, -1), al = Vector3(.35, -.8, .6), fl = Vector3(0, -.4, .9), ar = Vector3(-.35, -.8, .6), fr = Vector3(0, -.4, .9), flat = .5}
		p = Moves.mix(p, kneel, rise); p.w = 1.0 - up; p.held = true
	_going = move_toward(_going, 0.0, dt * 6.0); _acting = 0.0; guarding = move_toward(guarding, 0.0, dt * 3.0); _rig.rotation = Vector3.ZERO; _pose(dt); wear(p, p.w)
	if grab != Vector3.INF: _cradle(dt); _gloves(smoothstep(0.10, 0.85, fly) * (1.0 if holding else 1.0 - smoothstep(t + 0.06, land + 0.05, diving)), 0.11, maxf(smoothstep(0.55, 1.0, fly) * 0.9, _hold), int(s))
	_on_grass()
	if diving > land + UP_AT + 0.45: diving = 0.0; pace = 0.0; if _hold < 0.5: grab = Vector3.INF
