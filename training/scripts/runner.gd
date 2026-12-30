class_name Runner extends Node3D
## One footballer, moved by recordings. Every walk and run clip is one stride pair long and starts on the same foot, so the strides stay in step
## while they blend; his pace over the ground sets how fast the stride plays. Starting and stopping travel exactly as the recorded man travelled.

const GAITS := ["walk_slow", "walk", "walk_fast", "jog", "run", "sprint"]
const TOP := 7.2 ## m/s
var want := Vector2.ZERO ## where the stick points, length 0..1 (x = right, y = toward the camera)
var sprint := false
var pace := 0.0 ## m/s over the ground
var facing := 0.0
var phase := 0.0 ## 0..1 through the stride pair; 0 = left foot furthest forward
var state := "idle"
var lean := 0.0
var _act := ""
var _t := 0.0
var _pitch := 0.0
var _turn := 0.0
var _calm := 0.0
var _clips: Dictionary
var _strides: PackedFloat32Array = []
var _paces: PackedFloat32Array = []
var tree: AnimationTree
var body: Node3D
var skel: Skeleton3D
var gaze
var plant

func _ready() -> void:
	_clips = JSON.parse_string(FileAccess.get_file_as_string("res://assets/clips.json"))
	body = load("res://assets/runner.glb").instantiate(); add_child(body)
	skel = body.find_children("*", "Skeleton3D", true, false)[0]
	for m: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		for s in m.mesh.get_surface_count():
			var k: String = ["body", "head"][s]; var mt := StandardMaterial3D.new(); mt.albedo_texture = load("res://assets/%s_color.jpg" % k); mt.albedo_color = Color(0.86, 0.84, 0.83); mt.normal_enabled = true; mt.normal_texture = load("res://assets/%s_normal.jpg" % k); mt.roughness = 0.85; mt.metallic_specular = 0.25; m.set_surface_override_material(s, mt)
	var player: AnimationPlayer = body.find_children("*", "AnimationPlayer", true, false)[0]
	for c in _clips: player.get_animation(c).loop_mode = Animation.LOOP_LINEAR if _clips[c].loop else Animation.LOOP_NONE
	for g in GAITS: _paces.append(_clips[g].speed); _strides.append(_clips[g].stride)
	tree = AnimationTree.new(); var top := AnimationNodeBlendTree.new(); var gait := AnimationNodeBlendSpace1D.new(); gait.min_space = 0.0; gait.max_space = 10.0; gait.sync = true
	for i in GAITS.size(): var n := AnimationNodeAnimation.new(); n.animation = GAITS[i]; gait.add_blend_point(n, _paces[i], -1, GAITS[i])
	top.add_node("gait", gait); top.add_node("rate", AnimationNodeTimeScale.new()); top.add_node("foot", AnimationNodeTimeSeek.new()); top.connect_node("rate", 0, "gait"); top.connect_node("foot", 0, "rate")
	var acts := ["run_start", "run_start_m", "run_stop", "run_stop_m"]; var pick := AnimationNodeTransition.new(); pick.input_count = 2 + acts.size(); pick.xfade_time = 0.18; pick.allow_transition_to_self = true
	pick.set_input_name(0, "idle"); pick.set_input_name(1, "move"); top.add_node("pick", pick)
	var idle := AnimationNodeAnimation.new(); idle.animation = "idle"; top.add_node("idle", idle); top.connect_node("pick", 0, "idle"); top.connect_node("pick", 1, "foot"); pick.set_input_reset(1, false)
	for i in acts.size():
		var n := AnimationNodeAnimation.new(); n.animation = acts[i]; pick.set_input_name(2 + i, acts[i]); top.add_node(acts[i], n); top.add_node(acts[i] + "_at", AnimationNodeTimeSeek.new()); top.connect_node(acts[i] + "_at", 0, acts[i]); top.connect_node("pick", 2 + i, acts[i] + "_at"); pick.set_input_reset(2 + i, false)
	top.connect_node("output", 0, "pick"); body.add_child(tree); tree.root_node = tree.get_path_to(player.get_node(player.root_node)); tree.anim_player = tree.get_path_to(player); tree.tree_root = top; tree.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL; tree.active = true
	gaze = load("res://scripts/gaze.gd").new(); skel.add_child(gaze); plant = load("res://scripts/plant.gd").new(); skel.add_child(plant); skel.modifier_callback_mode_process = Skeleton3D.MODIFIER_CALLBACK_MODE_PROCESS_MANUAL; _go("idle", 0.0)

func _go(to: String, fade: float) -> void:
	state = to if to in ["idle", "move"] else to.trim_suffix("_m"); _act = to
	(tree.tree_root.get_node("pick") as AnimationNodeTransition).xfade_time = fade; tree.set("parameters/pick/transition_request", to)

func _enter(clip: String, at: float, fade: float) -> void: _t = at; tree.set("parameters/%s_at/seek_request" % clip, at); _go(clip, fade)

func _move_from(p: float, fade: float) -> void: phase = fposmod(p, 1.0); tree.set("parameters/foot/seek_request", phase); _go("move", fade)

func _stride(v: float) -> float:
	for i in range(1, _paces.size()):
		if v < _paces[i]: var k := clampf((v - _paces[i - 1]) / (_paces[i] - _paces[i - 1]), 0.0, 1.0); return lerpf(_strides[i - 1], _strides[i], k)
	return _strides[-1] # past the recorded sprint he only quickens, or his boots would skate

func _road(clip: String, t: float) -> float:
	var r: Array = _clips[clip].road; var k := clampf(t * 32.0, 0.0, r.size() - 1.0); var i := mini(int(k), r.size() - 2); return lerpf(r[i], r[i + 1], k - i)

func _meet(clip: String, t: float) -> float: var m: Array = _clips[clip].meets; return m[clampi(roundi(t * 32.0), 0, m.size() - 1)]

func step(dt: float) -> void:
	var push := want.length(); var aim := atan2(want.x, want.y) if push > 0.12 else facing; var off := wrapf(aim - facing, -PI, PI); var before := pace; var go := 0.0
	var goal := 0.0 if push <= 0.12 else (TOP if sprint else lerpf(1.2, 4.6, smoothstep(0.25, 0.95, push)))
	if absf(off) > 1.9 and pace > 2.2: goal = 1.9 # nobody turns back at full tilt: check the run first
	elif absf(off) > 0.9 and pace > 4.0: goal = minf(goal, 4.0)
	match state:
		"idle":
			pace = move_toward(pace, 0.0, dt * 3.0); go = pace * dt
			if goal > 2.0: _enter("run_start" if off >= 0.0 else "run_start_m", 0.07, 0.12)
			elif goal > 0.0: pace = 0.55; _move_from(0.22 if off >= 0.0 else 0.72, 0.28)
		"run_start":
			var a := _t; _t += dt; go = _road(_act, _t) - _road(_act, a); pace = maxf(go / dt, 0.0)
			if goal == 0.0: _go("idle", 0.25)
			elif _t > 0.33: pace = maxf(pace, 1.9); _move_from(0.219 if _act == "run_start" else 0.719, 0.16)
		"run_stop":
			var a := _t; _t += dt; go = _road(_act, _t) - _road(_act, a); pace = maxf(go / dt, 0.0)
			if goal > 0.0 and _t > 0.1 and _t < 0.8 and pace > 0.7: _move_from(_meet(_act, _t), 0.2)
			elif goal > 0.0 and _t >= 0.8: _enter("run_start" if off >= 0.0 else "run_start_m", 0.07, 0.15)
			elif _t > 1.2: _go("idle", 0.35)
		"move":
			var up := lerpf(5.2, 1.5, clampf(pace / TOP, 0.0, 1.0)); pace = move_toward(pace, goal, dt * (up if goal > pace else (6.5 if pace > 3.3 else 3.2)))
			if goal == 0.0 and pace > 2.0: # wait for the foot the recorded stop begins on
				pace = maxf(pace, 2.7) if before > 2.7 else before
				if pace < 3.6: for c: Array in [["run_stop", 0.75], ["run_stop_m", 0.25]]: if absf(wrapf(phase - c[1], -0.5, 0.5)) < 0.05: _enter(c[0], 0.0, 0.1); break
			elif goal == 0.0 and pace < 0.75: _go("idle", 0.4)
			go = pace * dt
			var rate := maxf(pace, 0.45) / _stride(pace); phase = fposmod(phase + rate * dt, 1.0); tree.set("parameters/rate/scale", rate); tree.set("parameters/gait/blend_position", clampf(pace, _paces[0], _paces[-1]))
	# he can only bend his run as hard as his boots grip
	var grip := minf(8.0 / maxf(pace, 0.9), 5.5) if state != "idle" else 0.0; var spin := clampf(off * 7.0, -grip, grip); if state == "run_stop": spin *= 0.4
	_turn = lerpf(_turn, spin, 1.0 - exp(-12.0 * dt)); facing = wrapf(facing + _turn * dt, -PI, PI); rotation.y = facing
	position += Vector3(sin(facing), 0, cos(facing)) * go
	lean = lerpf(lean, clampf(atan(pace * _turn / 9.8) * 0.6 * clampf(pace / 4.0, 0.25, 1.0), -0.3, 0.3), 1.0 - exp(-7.0 * dt)); var gain := clampf((pace - before) / maxf(dt, 0.001), -7.0, 7.0) if state == "move" else 0.0
	_pitch = lerpf(_pitch, gain * 0.022, 1.0 - exp(-7.0 * dt)); body.basis = Basis(Vector3(0, 0, 1), -lean) * Basis(Vector3(1, 0, 0), _pitch)
	gaze.yaw = lerpf(gaze.yaw, clampf(off, -1.0, 1.0) if push > 0.12 else 0.0, 1.0 - exp(-8.0 * dt)); tree.advance(dt); skel.advance(dt)
