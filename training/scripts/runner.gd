class_name Runner extends Node3D
## One footballer, moved by recordings. Every walk and run clip is one stride pair long and starts on the same foot, so the strides stay in step
## while they blend; his pace over the ground sets how fast the stride plays. Starts, stops, cuts and turns move him exactly as the recorded man moved.

const GAITS := ["walk", "walk_fast", "trot", "jog", "run", "dash"]
const ACTS := ["run_start", "run_start_m", "run_stop", "run_stop_m", "cut", "cut_m", "cut_b", "cut_b_m", "turn_90", "turn_90_m", "turn_180", "turn_180_m", "idle_look", "idle_breathe", "idle_leg", "idle_arms", "idle_stretch", "idle_neck"]
const REST := ["idle_look", "idle_breathe", "idle_leg", "idle_arms", "idle_stretch", "idle_neck"]
const TOP := 6.4 ## m/s
var want := Vector2.ZERO ## where the stick points, length 0..1 (x = right, y = toward the camera)
var sprint := false
var pace := 0.0 ## m/s over the ground
var facing := 0.0
var phase := 0.0 ## 0..1 through the stride pair; 0 = left foot furthest forward
var state := "idle"
var lean := 0.0
var _act := ""
var _warp := 1.0 ## how much further than the recorded man he turns
var _fast := 1.0
var _wait := 0.0
var _still := 0.0
var _rest := 0.0 ## time since the last cut
var _cut := ""
var _running := false ## walking and running are never mixed: he changes from one to the other
var _last := ""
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
var settle
var plant

func _ready() -> void:
	_clips = JSON.parse_string(FileAccess.get_file_as_string("res://assets/clips.json"))
	body = load("res://assets/runner.glb").instantiate(); add_child(body)
	skel = body.find_children("*", "Skeleton3D", true, false)[0]
	for m: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		for s in m.mesh.get_surface_count():
			var k: String = ["body", "head"][s]; var mt := StandardMaterial3D.new(); mt.albedo_texture = load("res://assets/%s_color.jpg" % k); mt.albedo_color = Color(0.86, 0.84, 0.83); mt.normal_enabled = true; mt.normal_texture = load("res://assets/%s_normal.jpg" % k); mt.roughness = 0.85; mt.metallic_specular = 0.25; m.set_surface_override_material(s, mt)
	var player: AnimationPlayer = body.find_children("*", "AnimationPlayer", true, false)[0]
	for c in _clips: player.get_animation(c).loop_mode = Animation.LOOP_LINEAR if _clips[c].loop or c == "idle" else Animation.LOOP_NONE
	for g in GAITS: _paces.append(_clips[g].speed); _strides.append(_clips[g].stride)
	tree = AnimationTree.new(); var top := AnimationNodeBlendTree.new(); var gait := AnimationNodeBlendSpace1D.new(); gait.min_space = 0.0; gait.max_space = 10.0; gait.sync = true
	for i in GAITS.size(): var n := AnimationNodeAnimation.new(); n.animation = GAITS[i]; gait.add_blend_point(n, _paces[i], -1, GAITS[i])
	top.add_node("gait", gait); top.add_node("rate", AnimationNodeTimeScale.new()); top.add_node("foot", AnimationNodeTimeSeek.new()); top.connect_node("rate", 0, "gait"); top.connect_node("foot", 0, "rate")
	var acts := ACTS; var pick := AnimationNodeTransition.new(); pick.input_count = 2 + acts.size(); pick.xfade_time = 0.0; pick.allow_transition_to_self = true
	pick.set_input_name(0, "idle"); pick.set_input_name(1, "move"); top.add_node("pick", pick)
	var idle := AnimationNodeAnimation.new(); idle.animation = "idle"; top.add_node("idle", idle); top.connect_node("pick", 0, "idle"); top.connect_node("pick", 1, "foot"); pick.set_input_reset(1, false)
	for i in acts.size():
		var n := AnimationNodeAnimation.new(); n.animation = acts[i]; pick.set_input_name(2 + i, acts[i]); top.add_node(acts[i], n); top.add_node(acts[i] + "_x", AnimationNodeTimeScale.new()); top.add_node(acts[i] + "_at", AnimationNodeTimeSeek.new()); top.connect_node(acts[i] + "_x", 0, acts[i]); top.connect_node(acts[i] + "_at", 0, acts[i] + "_x"); top.connect_node("pick", 2 + i, acts[i] + "_at"); pick.set_input_reset(2 + i, false)
	top.connect_node("output", 0, "pick"); body.add_child(tree); tree.root_node = tree.get_path_to(player.get_node(player.root_node)); tree.anim_player = tree.get_path_to(player); tree.tree_root = top; tree.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL; tree.active = true
	settle = load("res://scripts/settle.gd").new(); skel.add_child(settle); gaze = load("res://scripts/gaze.gd").new(); skel.add_child(gaze); plant = load("res://scripts/plant.gd").new(); skel.add_child(plant); skel.modifier_callback_mode_process = Skeleton3D.MODIFIER_CALLBACK_MODE_PROCESS_MANUAL; _go("idle", 0.0)

func _go(to: String, fade: float) -> void:
	state = to if to in ["idle", "move"] else ("rest" if to in REST else to.trim_suffix("_m").trim_suffix("_b").trim_suffix("_90").trim_suffix("_180")); _act = to; _still = 0.0
	settle.change(fade); tree.set("parameters/pick/transition_request", to)

func _enter(clip: String, at: float, fade: float, fast := 1.0, warp := 1.0) -> void:
	_t = at; _fast = fast; _warp = warp; tree.set("parameters/%s_at/seek_request" % clip, at); tree.set("parameters/%s_x/scale" % clip, fast); _go(clip, fade)

func _move_from(p: float, fade: float) -> void: phase = fposmod(p, 1.0); tree.set("parameters/foot/seek_request", phase); _go("move", fade)

func _stride(v: float) -> float:
	for i in range(1, _paces.size()):
		if v < _paces[i]: var k := clampf((v - _paces[i - 1]) / (_paces[i] - _paces[i - 1]), 0.0, 1.0); return lerpf(_strides[i - 1], _strides[i], k)
	return _strides[-1] # past the recorded sprint he only quickens, or his boots would skate

func _at(clip: String, key: String, t: float) -> float:
	var r: Array = _clips[clip][key]; var k := clampf(t * 32.0, 0.0, r.size() - 1.0); var i := mini(int(k), r.size() - 2); return lerpf(r[i], r[i + 1], k - i)

func _meet(clip: String, t: float) -> float: var m: Array = _clips[clip].meets; return m[clampi(roundi(t * 32.0), 0, m.size() - 1)]

## The recording and moment whose legs are where his are now, or [] if none is close enough yet.
func _catch(clips: Array, until: float, near: float) -> Array:
	var best := []; var least := 1.0
	for c: String in clips:
		for i in int(until * 32.0) + 1:
			var t := i / 32.0; var e: float = absf(wrapf(phase - _meet(c, t), -0.5, 0.5)) / near + absf(pace - _at(c, "pace", t)) / 1.6 + _clips[c].off[i] * 8.0
			if e < least: least = e; best = [c, t]
	return best

## Plays the recording on by dt and moves him the way the recorded man moved.
func _follow(dt: float) -> void:
	var a := _t; _t += dt * _fast; var f0 := _at(_act, "face", a); var ahead := _at(_act, "road", _t) - _at(_act, "road", a); var side := _at(_act, "side", _t) - _at(_act, "side", a)
	var w := facing - f0; position += Vector3(sin(w), 0, cos(w)) * ahead + Vector3(cos(w), 0, -sin(w)) * side; pace = Vector2(ahead, side).length() / dt; facing += (_at(_act, "face", _t) - f0) * _warp

func _start(off: float) -> void: _enter("run_start" if off >= 0.0 else "run_start_m", 0.0, 0.25, 1.15)

func step(dt: float) -> void:
	var push := want.length(); var aim := atan2(want.x, want.y) if push > 0.12 else facing; var off := wrapf(aim - facing, -PI, PI); var before := pace; var go := 0.0; var steer := 0.0; var was := state
	var goal := 0.0 if push <= 0.12 else (TOP if sprint else lerpf(1.2, 4.2, smoothstep(0.25, 0.95, push)))
	match state:
		"idle", "rest":
			pace = move_toward(pace, 0.0, dt * 3.0); go = pace * dt; _still += dt; _t += dt
			if goal > 0.0 and absf(off) > 0.8:
				var big := absf(off) > 2.2; _enter(("turn_180" if big else "turn_90") + ("" if off >= 0.0 else "_m"), 0.12, 0.15, 2.0 if goal > 2.0 else 1.5, clampf(absf(off) / (PI if big else PI / 2), 0.5, 1.5))
			elif goal > 2.0: _start(off)
			elif goal > 0.0: pace = 0.55; _move_from(0.22 if off >= 0.0 else 0.72, 0.28)
			elif state == "rest" and _t > _clips[_act].length - 0.5: _go("idle", 0.45)
			elif state == "idle" and _still > 1.6: var pick: String = REST.filter(func(c): return c != _last).pick_random(); _last = pick; _enter(pick, 0.0, 0.45)
		"turn":
			_follow(dt); pace = 0.0
			if _t > _clips[_act].length * 0.78 or absf(off) < 0.12 and _t > 0.5:
				if goal > 2.0: _start(off)
				elif goal > 0.0: pace = 0.55; _move_from(0.22 if off >= 0.0 else 0.72, 0.28)
				elif _t > _clips[_act].length - 0.3: _go("idle", 0.3)
		"run_start":
			_follow(dt); steer = 2.5
			if goal == 0.0 and pace < 1.5: _go("idle", 0.3)
			elif _t > 1.0 or pace > goal or (absf(off) > 0.9 and pace > 2.0) or (goal == 0.0 and pace > 2.0): _move_from(_meet(_act, _t), 0.28)
		"run_stop":
			_follow(dt); steer = 1.5
			if goal > 0.0 and pace > 1.2 and _t < 0.9: _move_from(_meet(_act, _t), 0.2)
			elif goal > 0.0 and pace <= 1.2: pace = 0.0; _go("idle", 0.2)
			elif _t > _clips[_act].length - 0.25: _go("idle", 0.4)
		"cut":
			_follow(dt); var left: float = _clips[_act].face[-1] - _at(_act, "face", _t)
			if _t > _clips[_act].length - 0.12 or absf(left) < 0.2 or (goal == 0.0 and _t > 0.6): _move_from(_meet(_act, _t), 0.28)
		"move":
			_rest += dt; steer = 8.0; var sharp := absf(off) > 0.95 and pace > 1.9
			if sharp: # brake into the turn, and take it on the foot that can push him round
				_wait += dt; goal = 2.7; steer = 0.0 if _rest > 0.3 else 3.0
				if pace < 3.9 and _rest > 0.3:
					var c := _catch((["cut", "cut_b"] if off > 0.0 else ["cut_m", "cut_b_m"]).filter(func(n): return n != _cut or _rest > 0.8), 0.4, lerpf(0.12, 0.3, clampf(_wait / 0.5, 0.0, 1.0)))
					if not c.is_empty(): _cut = c[0]; _rest = 0.0; _enter(c[0], c[1], 0.3, clampf(pace / maxf(_at(c[0], "pace", c[1]), 0.5), 1.0, 1.3), clampf(absf(off) / absf(_clips[c[0]].face[-1]), 0.65, 1.5))
			else: _wait = 0.0
			if state == "move":
				var up := lerpf(4.5, 1.3, clampf(pace / TOP, 0.0, 1.0)); pace = move_toward(pace, goal, dt * (up if goal > pace else (7.0 if sharp else (5.0 if pace > 3.3 else 3.0))))
				if goal == 0.0 and before > 1.9:
					var c := _catch(["run_stop", "run_stop_m"], 0.45, 0.14)
					if not c.is_empty(): _enter(c[0], c[1], 0.28, 1.1)
				elif goal == 0.0 and pace < 0.75: _go("idle", 0.4)
				go = pace * dt
				if _running != (pace > (1.75 if _running else 2.0)): _running = not _running; if was == "move": settle.change(0.32)
				var gait := clampf(pace, _paces[2], _paces[-1]) if _running else clampf(pace, _paces[0], _paces[1])
				var rate := maxf(pace, 0.45) / _stride(gait); phase = fposmod(phase + rate * dt, 1.0); tree.set("parameters/rate/scale", rate); tree.set("parameters/gait/blend_position", gait)
	# he can only bend his run as hard as his boots grip
	var grip := minf(minf(8.0 / maxf(pace, 0.9), 5.5), steer); var spin := clampf(off * 7.0, -grip, grip)
	_turn = lerpf(_turn, spin, 1.0 - exp(-12.0 * dt)) if steer > 0.0 else _turn * exp(-12.0 * dt); facing = wrapf(facing + _turn * dt, -PI, PI); rotation.y = facing
	position += Vector3(sin(facing), 0, cos(facing)) * go
	lean = lerpf(lean, clampf(atan(pace * _turn / 9.8) * 0.6 * clampf(pace / 4.0, 0.25, 1.0), -0.3, 0.3), 1.0 - exp(-7.0 * dt)); var gain := clampf((pace - before) / maxf(dt, 0.001), -7.0, 7.0) if state == "move" and was == "move" else 0.0
	_pitch = lerpf(_pitch, gain * 0.022, 1.0 - exp(-7.0 * dt)); body.basis = Basis(Vector3(0, 0, 1), -lean) * Basis(Vector3(1, 0, 0), _pitch)
	gaze.yaw = lerpf(gaze.yaw, clampf(off, -1.0, 1.0) if push > 0.12 and state != "rest" else 0.0, 1.0 - exp(-8.0 * dt)); tree.advance(dt); skel.advance(dt)
