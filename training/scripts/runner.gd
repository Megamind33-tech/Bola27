class_name Runner extends Node3D
## One footballer, moved by recordings. Every walk and run clip is one stride pair long and starts on the same foot, so the strides stay in step
## while they blend; his pace over the ground sets how fast the stride plays. Starts, stops, cuts and turns move him exactly as the recorded man moved.

const GAITS := Mover.GAITS
const REST := Mover.REST
const ACTS := ["run_start", "run_start_m", "run_stop", "run_stop_m", "cut", "cut_m", "cut_b", "cut_b_m", "drag", "drag_m", "step", "step_m", "roll", "roll_m", "turn_90", "turn_90_m", "turn_180", "turn_180_m", "kick_side", "kick_side_m", "kick_hard", "kick_hard_m", "kick_wide", "kick_wide_m", "kick_heel", "kick_heel_m", "thigh", "thigh_m", "chest", "chest_m", "head", "head_m", "nod", "nod_m", "volley", "volley_m", "gk_throw", "gk_throw_m", "gk_pick", "gk_pick_m", "bike", "bike_m", "rise", "rise_m", "slide", "slide_m", "down", "down_m", "flailb", "flailb_m", "flail", "flail_m", "hop", "hop_m", "poke", "poke_m", "block", "block_m", "hook", "hook_m", "gk_dive", "gk_dive_m", "gk_catch", "gk_catch_m", "gk_jump", "gk_jump_m", "gk_scoop", "gk_scoop_m", "gk_side", "gk_side_m", "gk_leap", "gk_leap_m", "gk_kick", "gk_kick_m", "gk_low", "gk_low_m", "gk_ready", "gk_ready_m", "warm_jog", "warm_arms", "warm_twist", "warm_reach", "warm_cross", "warm_knees", "warm_squat", "warm_legs", "warm_jacks", "warm_shuffle", "idle_look", "idle_breathe", "idle_leg", "idle_arms", "idle_stretch", "idle_neck"]
var mind := Mover.new()
var ball: Ball ## the ball he is running with, or null
var touch: Touch
var able := Able.new() ## what he is good at
var looks := "" ## "mate" = the other man
var meets: Runner ## the man he looks in the face just now
var watch: Ball ## the ball in play, which he keeps an eye on when it is not at his feet
var want := Vector2.ZERO ## where the stick points, length 0..1 (x = right, y = toward the camera)
var sprint := false
var keen_ := false ## somebody else wants this ball too: he runs for it as fast as he can
var pace: float: ## m/s over the ground
	get: return mind.pace
	set(v): mind.pace = v
var facing: float:
	get: return mind.facing
	set(v): mind.facing = v
var phase: float: ## 0..1 through the stride pair; 0 = left foot furthest forward
	get: return mind.phase
	set(v): mind.phase = v
var state: String:
	get: return mind.state
var lean := 0.0
var _chest := 0
var push := 0.0 ## how hard he leans into the man beside him: to his left above 0
var _pushes := 0.0
var _act: String:
	get: return mind.act
var _t: float:
	get: return mind.t
var _turn: float:
	get: return mind.turn
var _left := 0.0 ## time not yet moved
var _was_pos := Vector3.ZERO
var _was_facing := 0.0
var _shown := Vector3.ZERO
var _serial := -1
var _pitch := 0.0
var _round := 0.0 ## how far he is into a hard turn with the ball, 0..1
var _side := 0.0 ## and to which side: his left above 0
var tree: AnimationTree
var body: Node3D
var mood: Mood
var skel: Skeleton3D ## the training man: every movement and every touch is worked out on him
var form: Node3D ## where the man who is seen hangs
var wear
var gaze
var settle
var plant
var arms
var solid
var grab
var job: Job ## in a match: his place in the team
var fence: Goal = null ## the goal he has to walk round
var grab_man: Node3D = null ## whom he looks for when he has the ball in his hands
var swing

static var _top: AnimationNodeBlendTree ## every man plays the same recordings
static func _tree(_paces) -> AnimationNodeBlendTree:
	var top := AnimationNodeBlendTree.new(); var gait := AnimationNodeBlendSpace1D.new(); gait.min_space = 0.0; gait.max_space = 10.0; gait.sync = true
	for i in GAITS.size(): var n := AnimationNodeAnimation.new(); n.animation = GAITS[i]; gait.add_blend_point(n, _paces[i], -1, GAITS[i])
	top.add_node("gait", gait); top.add_node("rate", AnimationNodeTimeScale.new()); top.add_node("foot", AnimationNodeTimeSeek.new()); top.connect_node("rate", 0, "gait"); top.connect_node("foot", 0, "rate")
	var acts := ACTS; var pick := AnimationNodeTransition.new(); pick.input_count = 2 + acts.size(); pick.xfade_time = 0.0; pick.allow_transition_to_self = true
	pick.set_input_name(0, "idle"); pick.set_input_name(1, "move"); top.add_node("pick", pick)
	var idle := AnimationNodeAnimation.new(); idle.animation = "idle"; top.add_node("idle", idle); top.connect_node("pick", 0, "idle"); top.connect_node("pick", 1, "foot"); pick.set_input_reset(1, false)
	for i in acts.size():
		var n := AnimationNodeAnimation.new(); n.animation = acts[i]; pick.set_input_name(2 + i, acts[i]); top.add_node(acts[i], n); top.add_node(acts[i] + "_x", AnimationNodeTimeScale.new()); top.add_node(acts[i] + "_at", AnimationNodeTimeSeek.new()); top.connect_node(acts[i] + "_x", 0, acts[i]); top.connect_node(acts[i] + "_at", 0, acts[i] + "_x"); top.connect_node("pick", 2 + i, acts[i] + "_at"); pick.set_input_reset(2 + i, false)
	top.connect_node("output", 0, "pick"); return top

func _ready() -> void:
	Mover.read(); touch = Touch.new(self); var _clips := Mover.clips; var _paces := Mover.paces
	body = load("res://assets/runner.glb").instantiate(); add_child(body)
	skel = body.find_children("*", "Skeleton3D", true, false)[0]
	_chest = skel.find_bone("Bip01 Spine2")
	for m: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false): m.free() # the training man only moves; who is seen comes from Men
	_parts = Looks.make(skel, looks, number, face); mind.mass = Men.KILOS[Men.build(face)] if face >= 0 else 76.0; tall = Men.BUILDS[Men.build(face)][6] if face >= 0 else 1.0; form = skel
	var player: AnimationPlayer = body.find_children("*", "AnimationPlayer", true, false)[0]
	if _joys.is_empty() and ResourceLoader.exists("res://assets/joy.glb"):
		var g: Node = load("res://assets/joy.glb").instantiate(); var p: AnimationPlayer = g.find_children("*", "AnimationPlayer", true, false)[0]; for c in p.get_animation_list(): _joys[c] = p.get_animation(c)
	var _lib := player.get_animation_library("")
	for c in _joys: if not _lib.has_animation(c): _lib.add_animation(c, _joys[c])
	for c in _clips: player.get_animation(c).loop_mode = Animation.LOOP_LINEAR if _clips[c].loop or c == "idle" else Animation.LOOP_NONE
	if not native: _plant_tree(player, _paces)
	settle = _made("settle"); skel.add_child(settle); gaze = _made("gaze"); skel.add_child(gaze); swing = _made("swing"); skel.add_child(swing); plant = _made("plant"); skel.add_child(plant); arms = _made("arms"); skel.add_child(arms); grab = load("res://scripts/grab.gd").new(); skel.add_child(grab); solid = _made("solid"); skel.add_child(solid); wear = _made("twist"); skel.add_child(wear); var own := (body.global_transform.affine_inverse() * skel.global_transform).basis.orthonormalized().inverse(); gaze.side = own * Vector3.RIGHT; swing.side = gaze.side; swing.ahead = own * Vector3.BACK; plant.ahead = own * Vector3.BACK; gaze.ahead = plant.ahead; arms.ahead = plant.ahead; solid.ahead = plant.ahead; skel.modifier_callback_mode_process = Skeleton3D.MODIFIER_CALLBACK_MODE_PROCESS_MANUAL
	if native: _learn(settle, player)

	see(0)

## What puts his bones right runs as machine code where there is some for this device (native/), or else as the scripts it was made from.
static var native := ClassDB.class_exists("BodyPlant")
static func _made(what: String) -> Node: return ClassDB.instantiate("Body" + what.capitalize()) if native else load("res://scripts/%s.gd" % what).new()

func _plant_tree(player: AnimationPlayer, paces_) -> void:
	tree = AnimationTree.new(); if _top == null: _top = _tree(paces_)
	var top := _top; body.add_child(tree); tree.root_node = tree.get_path_to(player.get_node(player.root_node)); tree.anim_player = tree.get_path_to(player); tree.tree_root = top; tree.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL; tree.active = true
## The machine code has the recordings by number. (The tree works out every gait and passes through every node for one recording, for each man in each picture.)
static var _clip := {}
static func _learn(to, player: AnimationPlayer) -> void:
	if not _clip.is_empty(): return
	var sk: Skeleton3D = to.get_parent()
	for c in player.get_animation_list():
		var a := player.get_animation(c); _clip[c] = _clip.size(); to.clip(a.length, a.loop_mode != Animation.LOOP_NONE)
		for i in a.get_track_count():
			var kind := a.track_get_type(i); if kind == Animation.TYPE_POSITION_3D or kind == Animation.TYPE_ROTATION_3D: to.track(a, i, kind == Animation.TYPE_ROTATION_3D, sk.find_bone(a.track_get_path(i).get_concatenated_subnames()))
var _idle := 0.0 ## how long he has been standing there: that recording runs by itself
var _moment := 0.0 ## the moment of his recording that is shown
func _show(to) -> void:
	if mind.act == "idle": to.pose(_clip.idle, _clip.idle, 0.0, _idle)
	elif state == "move":
		var p := Mover.paces; var i := 0
		while i < p.size() - 2 and mind.gait > p[i + 1]: i += 1
		to.pose(_clip[GAITS[i]], _clip[GAITS[i + 1]], (mind.gait - p[i]) / (p[i + 1] - p[i]), _moment)
	else: to.pose(_clip[mind.act], _clip[mind.act], 0.0, _moment)

## For the tools: this recording at this moment.
func show_at(act: String, at: float) -> void:
	if native: settle.pose(_clip[act], _clip[act], 0.0, at)
	else: tree.set("parameters/pick/transition_request", act); tree.set("parameters/%s_at/seek_request" % act, at); tree.advance(1.0 / 60.0)

var number := 0
var says := false ## his owner has moved the thumb since the ball was played to him: that way, and no other
var lets := false ## and the ball cannot be had that way: he leaves it
var guards := false ## a goalkeeper: a pass back rolls at his goal, and he stops it with his foot
var at_leisure := false ## nobody is near: he can let the ball come to him
var hot := false ## somebody else is close to the ball that is coming to him
var face := -1 ## which of the men he is; -1 = the main man of the training ground
const PLAIN := ["move", "idle", "rest", "turn", "run_start", "run_stop", "cut"]
var drops := false ## he goes backwards because he wants to
var brisk := false ## opponents about: his kicks come at once
var playing := false ## in a match, not on the training ground
var _peek := fmod(get_instance_id() * 0.618, 1.0) * 2.9 ## when the ball is behind him he looks over his shoulder now and then
var light := false ## never seen from close by: he has no near body
var _parts := []
var near := -1 ## 0 = every hair of him, 1 = the whole man in one piece, 2 = the man for a distance
static var CLOSE := 4.8
static var _joys := {} ## the celebrations, packed by themselves
## Which of his bodies is shown, by how far the camera is away. (A long lens brings him nearer.)
func seen_from(cam: Camera3D) -> void:
	var d := cam.global_position.distance_to(position + Vector3.UP) * tan(deg_to_rad(cam.fov * 0.5)) / 0.3057
	var k := CLOSE + (0.4 if near == 0 else 0.0); var l := 13.0 + (1.0 if near == 1 else 0.0); see(0 if d < k and not light else 1 if d < l else 2)
func see(n: int) -> void:
	if light and n == 0: n = 1
	if n == near: return
	near = n; for i in 3: _parts[i].visible = i == n
	gaze.active = not taped; gaze.far = n == 2 and not mind.gloves; settle.far = n == 2

## Another man takes his place: head, build, skin and weight.
func recast(k: int) -> void:
	for m in _parts: skel.remove_child(m); m.queue_free()
	if mirror: mirror.queue_free(); mirror = null
	_sky.x = -1.0; _sweat = -1.0
	face = k; _parts = Looks.make(skel, looks, number, face); mind.mass = Men.KILOS[Men.build(face)]; tall = Men.BUILDS[Men.build(face)][6]; var n := maxi(near, 0); near = -1; see(n); if outfit >= 0: clothe(outfit)
## -1 his kit, 0 a T-shirt, 1 a track top, 2 a hoodie (with joggers and trainers).
var outfit := -1
const FLESH := [Vector3(1.134, 1.27, 1.306), Vector3(1.023, 1.031, 1.076), Vector3(1.023, 1.047, 1.056)] ## art/skin.py
func clothe(o: int) -> void:
	outfit = o; if face < 0 or mind.gloves: outfit = -1; return
	for i in 3: (_parts[i] as MeshInstance3D).mesh = Men.body(face, i, false, o)
	(_parts[3] as MeshInstance3D).mesh = Men.outline(face, false, o); _sky.x = -1.0
	paint({"street": o, "flesh": FLESH[o] if o >= 0 else Vector3.ONE, "kit": Pic.of("res://assets/men/" + ("wear%d_color.png" % o if o >= 0 else "athlete_color.png")), "kit_relief": Pic.of("res://assets/men/" + ("wear%d_normal.png" % o if o >= 0 else "athlete_relief.png"))})
var _sun := 1.0
var _flap := 0.0
func sway(dt: float) -> void: # the wind of his own running in loose clothes
	if outfit < 0 or near > 1: return
	var v := mind.velocity().length(); _flap = fmod(_flap + dt * (4.0 + 3.2 * v), TAU * 10.0); ((_parts[0] as MeshInstance3D).get_surface_override_material(0) as ShaderMaterial).set_shader_parameter("flap", Vector2(_flap, 0.011 * smoothstep(0.5, 7.0, v)))
static var sky := Vector4.ZERO ## the day over the court, and where its lamps stand (Place.go)
static var mast := Vector3.ZERO
static var plain := false ## the phone cannot keep up: no likeness in the wet court, one shadow at night (Quality)
var _plain := false
static var heat := 0.0 ## how long they have been at it, 0..1
var _sky := Vector4(-1, 0, 0, 0)
var _sweat := -1.0
var tall := 1.0 ## how tall he stands beside the man who was recorded
var mirror: MeshInstance3D ## himself in the wet court, only in the rain
func _air() -> void:
	_sky = sky; _plain = plain; paint({"sky": sky, "mast": mast}); var s: MeshInstance3D = _parts[3]; var four := sky.z > 0.5 and Pitch.masts != null and not plain; s.mesh = Men.outline(face if face >= 0 else 0 if looks == "mate" else 13, Looks.KITS[looks].has("gloves"), outfit, four); s.material_override = Pitch.masts if four else Pitch.shade
	if sky.w < 0.5 or plain:
		if mirror: mirror.queue_free(); mirror = null
		return
	if mirror == null:
		mirror = MeshInstance3D.new(); mirror.name = "Mirror"; var m := ShaderMaterial.new(); m.shader = load("res://mirror.gdshader"); m.render_priority = 1; m.set_shader_parameter("wear", Pic.of("res://assets/places/wear.jpg")); mirror.material_override = m; mirror.skin = s.skin; mirror.set_meta("small", true); mirror.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; skel.add_child(mirror); mirror.skeleton = NodePath(".."); Looks._loose(mirror)
	mirror.mesh = s.mesh; var c: ShaderMaterial = (_parts[0] as MeshInstance3D).get_surface_override_material(0); var q: ShaderMaterial = mirror.material_override; for n in ["shirt", "shorts", "socks"]: q.set_shader_parameter(n, c.get_shader_parameter(n))
	var skin_: Vector3 = (c.get_shader_parameter("tone") as Vector3) * Vector3(0.50, 0.25, 0.16); q.set_shader_parameter("skin_", skin_); var g = c.get_shader_parameter("gloves"); q.set_shader_parameter("hands", Vector3(g.r, g.g, g.b) if g is Color else skin_)
func shine(v: float) -> void: # how much of the sun reaches him where he runs
	if _sky != sky or _plain != plain: _air()
	var w := clampf(0.7 * heat + 0.5 * (1.0 - able.wind), 0.0, 1.0); if absf(w - _sweat) > 0.06: _sweat = w; paint({"sweat": w})
	if absf(v - _sun) < 0.02: return
	_sun = move_toward(_sun, v, 0.14); paint({"sunlit": _sun})
	for i in 3:
		for h in (_parts[i] as Node).get_children(): var q: ShaderMaterial = (h as MeshInstance3D).get_surface_override_material(0); q.set_shader_parameter("sunlit", _sun); if q.next_pass: (q.next_pass as ShaderMaterial).set_shader_parameter("sunlit", _sun)
func paint(what: Dictionary) -> void:
	for m: MeshInstance3D in _parts:
		var c: ShaderMaterial = null if m.name == "Shade" else m.get_surface_override_material(0) as ShaderMaterial
		if c: for q in what: c.set_shader_parameter(q, what[q])
	if mirror and what.has("shirt"): _sky.x = -1.0

## What his hands do while they have no ball: half closed when he runs, shut when he sprints or cheers, wide open when he falls, tackles or is about to jump. Only seen from near.
func _hands() -> void:
	var c := 0.10; var w := 0.0; var a := mind.act
	if state in ["slide", "down", "flail", "flailb", "hop", "poke", "block", "duel", "hook"] or a.begins_with("flail") or a.begins_with("down"): c = -0.34; w = 0.10
	elif a.begins_with("warm_joy"): c = 0.34
	elif state in ["kick", "cut", "drag", "chest", "head", "nod", "volley", "thigh", "bike"]: c = -0.20; w = 0.07
	elif mind.gloves and state in ["gk_ready", "gk_side"]: c = -0.05; w = 0.07
	elif state.begins_with("gk"): c = 0.0
	elif pace > 1.0: c = lerpf(0.14, 0.33, smoothstep(2.5, 6.5, pace))
	else: c = 0.12 + 0.04 * sin(_peek * 2.17) # nobody holds them still
	var own := 0.05 * sin(maxi(face, 0) * 2.4); grab.close = [c + own, c - own]; grab.wide = w

func chest() -> Vector3: return skel.global_transform * skel.get_bone_global_pose(_chest).origin
func _go(to: String, fade: float) -> void: mind._go(to, fade)
func _stride(v: float) -> float: return Mover.stride(v)

var taped := false ## he is being shown again, not moving by himself
static var thrift := false ## the phone cannot keep up
var easy := false ## nothing depends on him just now
var _owed := 0.0
var _off_beat := false
var _fair := 0.0 ## the time of a picture he sat out
var _posed := -1
## show = false: he moves on, but this moment is not the one that will be drawn.
func step(dt: float, show := true) -> void:
	if position != _shown: mind.pos += position - _shown; _was_pos = mind.pos # someone moved him by hand
	mind.ball = ball != null and touch.mine(); var before := pace; var was := state; _left += dt
	while _left >= Mover.TICK - 0.00001:
		_left -= Mover.TICK; _was_pos = mind.pos; _was_facing = mind.facing; var due: float = plant.kick_in
		if ball: touch.tick()
		else: mind.cap = 99.0; mind.want = want if not mind.back or mind.gloves or drops else Vector2.ZERO; mind.sprint = sprint; mind.tick()
		if plant.kick_in == due and due < 5.0: plant.kick_in = due - Mover.TICK if due > -0.4 else 9.0 # a leg put out to the ball comes back, whoever has it by then
		if fence: mind.pos = fence.block(_was_pos, mind.pos)
	var k := clampf(_left / Mover.TICK, 0.0, 1.0); position = _was_pos.lerp(mind.pos, k); _shown = position; rotation.y = lerp_angle(_was_facing, mind.facing, k)
	if not show: _fair += dt; return
	mind.match_ = (playing and not Touch.training or brisk) and not mind.gloves # brisk: every man of a match, with the ball or without
	if thrift and easy and mind.serial == _posed and _fair < 0.05: _off_beat = not _off_beat; if _off_beat: _fair += dt; return # far from the ball, on a slow phone: a new pose every other picture
	dt = maxf(dt + _fair, 0.0005); _fair = 0.0; # never nothing: without time his feet, ankles and hands are not put right
	if mood == null: mood = Mood.new(self)
	mood.tick(dt)
	plant.any = watch if watch is Ball and watch.visible and Vector2(watch.position.x - position.x, watch.position.z - position.z).length_squared() < 1.4 else ball; plant.ball = ball if ball and touch.mine() else null
	plant.hard = state == "cut" and mind.match_
	plant.strike = state == "kick"; plant.swing = mind.run_up < 14; if state == "kick": plant.kick = Mover.clips[mind.act].foot
	if state == "kick": # how hard he swings goes with the power; a side-foot is only leaned into
		var c: Dictionary = Mover.clips[mind.act]; swing.foot = c.foot; swing.over = (mind.t - (1.0 - k) * Mover.TICK * mind.fast - c.hit) / mind.fast; swing.force = (1.3 if touch.blast or touch.blew else lerpf(0.5, 1.0, touch.power)) if "hard" in mind.act else (0.0 if touch.to or touch.passed or "heel" in mind.act or "wide" in mind.act else 0.35 * touch.power)
		swing.strain = mind.strain() if mind.run_up > 0 else swing.strain; swing.falls = 1.0 if mind.twist > 0.0 else -1.0
		if mind.struck and swing.strain > 0.3: _fall += 0.9 * swing.strain
	else: swing.over += dt
	swing.free = move_toward(swing.free, smoothstep(1.8, 3.2, pace) if state == "move" else 0.0, dt * 4.0); swing.quick = lerpf(swing.quick, smoothstep(3.0, 6.0, pace), 1.0 - exp(-5.0 * dt))
	var mine: bool = ball != null and touch.mine(); swing.carry = move_toward(swing.carry, smoothstep(1.0, 2.5, pace) if mine and state == "move" else 0.0, dt * 3.0)
	if mine and touch.left >= 0 and touch.left < 10 and (swing.tap > 0.15 or swing.tap < 0.0): swing.tap = -touch.left * Mover.TICK; swing.tap_foot = touch.foot
	else: swing.tap = maxf(swing.tap, 0.0) + dt
	if ball: ball.show_at(k); plant.expect = touch.was_toe.lerp(touch.now_toe, k)
	wear.far = near == 2 and state in PLAIN; solid.active = (near < 2 or not thrift and state not in PLAIN) and grab.sure <= 0.0; # what he holds keeps his hands apart
	arms.active = near < 2 or not thrift or state not in PLAIN # far away and only running, his hands need no watching
	grab.easy = 1.0 if state in ["gk_hurl", "gk_bowl", "gk_low", "gk_scoop"] else 0.0
	if near == 0 and not taped: _hands() 
	else: grab.close = [0.0, 0.0]; grab.wide = 0.0
	grab.active = not taped and grab.busy()
	settle.low = 1.0 if mind.state == "slide" else 0.0
	if mind.serial != _serial: _serial = mind.serial; settle.change(mind.fade); _idle = -_owed - dt; if not native: tree.set("parameters/pick/transition_request", mind.act)
	_moment = fposmod(mind.phase - mind.ahead * (1.0 - k), 1.0) if state == "move" else maxf(mind.t - (1.0 - k) * Mover.TICK * mind.fast, 0.0)
	if native: pass
	elif state == "move": tree.set("parameters/foot/seek_request", _moment); tree.set("parameters/gait/blend_position", mind.gait)
	elif mind.act != "idle": tree.set("parameters/%s_at/seek_request" % mind.act, _moment)
	lean = lerpf(lean, clampf(atan(pace * _turn / 9.8) * 0.74 * clampf(pace / 4.0, 0.25, 1.0), -0.38, 0.38), 1.0 - exp(-7.0 * dt)); var gain := clampf((pace - before) / maxf(dt, 0.001), -7.0, 7.0) if state == "move" and was == "move" else 0.0
	# a hard turn with the ball: hips down between wide feet, the whole body leaning the way he is going, arms out
	var hard: float = (1.0 if state in ["cut", "drag"] else smoothstep(2.2, 4.5, absf(_turn)) if state == "move" else 0.0) * smoothstep(0.9, 1.8, pace) if mine and playing else 0.0
	hard *= smoothstep(1.7, 1.2, Vector2(ball.spot.x - mind.pos.x, ball.spot.z - mind.pos.z).length()) if hard > 0.0 else 0.0
	_round = move_toward(_round, hard, dt * (6.0 if hard > _round else 2.8)); swing.round = smoothstep(0.0, 1.0, _round)
	if hard > 0.0: _side = lerpf(_side, signf(mind.off) if absf(mind.off) > 0.2 else _side, 1.0 - exp(-14.0 * dt))
	_pitch = lerpf(_pitch, gain * 0.036, 1.0 - exp(-7.0 * dt)); _pushes = lerpf(_pushes, push, 1.0 - exp(-9.0 * dt)); body.basis = Basis.from_scale(Vector3.ONE * tall) * Basis(Vector3(0, 0, 1), -clampf(lean + 0.2 * swing.round * _side, -0.48, 0.48) - _pushes) * Basis(Vector3(1, 0, 0), _pitch)
	var off := wrapf(atan2(want.x, want.y) - facing, -PI, PI) if want.length() > 0.12 else 0.0
	var down := touch.look() if ball else 0.0; var see := clampf(off, -1.0, 1.0) if state not in ["rest", "kick", "warm", "bike", "rise", "thigh", "chest", "head", "nod", "volley"] else 0.0
	if watch and not (ball and touch.mine()) and state != "warm" and state != "bike" and (state != "rise" or mind.t > 3.0) and (state != "kick" or mind.run_up == 0) and not (state in ["chest", "head", "nod"] and mind.t < Mover.clips[mind.act].hit + 0.12):
		var d := (watch.position if meets == null else meets.position + Vector3.UP * 0.75) - position; var o := wrapf(atan2(d.x, d.z) - facing, -PI, PI); _peek = fmod(_peek + dt, 2.9); if absf(o) < 1.9 or _peek < 0.9: see = clampf(o, -1.1, 1.1); down = clampf(atan2(0.75 - d.y, maxf(Vector2(d.x, d.z).length(), 0.8)), -0.6, 0.6) if touch.high or d.y > 1.0 else minf(atan2(1.5, maxf(Vector2(d.x, d.z).length(), 0.8)) * 0.85, 0.75)
	gaze.eyes = 1.0 if mind.gloves and watch and (grab.empty > 0.0 or state in ["gk_ready", "gk_side", "gk_catch", "gk_scoop", "gk_kick", "gk_low", "gk_throw", "gk_hurl", "gk_bowl", "idle", "rest", "turn", "move", "run_start", "run_stop"]) else 0.0
	if gaze.eyes > 0.0: var o := (watch.position if not grab_man else grab_man.position + Vector3(0, 1.4, 0)) - (position + Vector3(0, 1.6, 0)); gaze.pitch = clampf(atan2(o.y, maxf(Vector2(o.x, o.z).length(), 0.7)), -0.75, 0.45); down = 0.0
	plant.alert = 0.0 if state not in ["idle", "rest"] and not (playing and state == "turn") or watch == null or pace > 0.3 else (0.45 if state == "turn" else 1.0 if touch.coming or playing else (0.4 if ball and touch.mine() else 0.6)); plant.game = lerpf(plant.game, 1.0 if playing and not mind.gloves and not (ball and touch.mine()) else 0.0, 1.0 - exp(-4.0 * dt))
	plant.soft = move_toward(plant.soft, 1.0 if state in ["step", "roll", "step_m", "roll_m"] else 0.0, dt * 7.0); plant.standing = state == "idle"; gaze.stoop = lerpf(gaze.stoop, maxf((0.35 + 0.55 * plant.game) * plant._wide, plant.trap) + 1.5 * plant.crouch, 1.0 - exp(-7.0 * dt))
	if state == "drag": see = minf(absf(wrapf(mind.way1 - mind.facing, -PI, PI)), 0.4) * (-1.0 if mind.act == "drag" else 1.0) # over the shoulder he turns to
	plant.brace = state == "drag"; plant.lead = mind.lead if state == "drag" else Vector3.ZERO
	gaze.lean = clampf(lean + 0.2 * swing.round * _side, -0.48, 0.48); gaze.yaw = lerpf(gaze.yaw, see, 1.0 - exp(-8.0 * dt)); gaze.down = lerpf(gaze.down, down, 1.0 - exp(-7.0 * dt)); _weigh(dt)
	_owed += dt
	_posed = mind.serial; _idle += _owed
	if native: _show(settle)
	else: tree.advance(_owed)
	skel.advance(_owed); _owed = 0.0; _land(dt)

# --- his weight
signal step_down(foot: int, hard: float)
var _sink := 0.0
## Something took his footing: his knees give and his arms go out.
func stumble(much: float) -> void: _fall += 1.2 * much; swing.strain = much; swing.over = 0.0; swing.foot = randi() % 2
var _fall := 0.0 ## how fast his hips are going down over his feet
var _felt := 0.0
var _speed_was := 0.0
var _since := [1.0, 1.0]
var _was_down := [false, false]
## Every landing pushes his hips down and his knees push them up again: a stiff spring, well damped. Braking, turning hard and pushing off keep him low.
func _weigh(dt: float) -> void:
	var a := (pace - _speed_was) / maxf(dt, 0.001); _speed_was = pace; _felt = lerpf(_felt, clampf(a, -8.0, 6.0), 1.0 - exp(-9.0 * dt)); var on := state in ["move", "run_stop", "run_start", "cut"]
	var rest_at: float = clampf(maxf(-_felt * 0.0095, _felt * 0.004) + absf(pace * _turn) * 0.004, 0.0, 0.075) + 0.07 * swing.round if on or swing.round > 0.0 else 0.0
	var n := ceili(dt / 0.02); var bit := dt / maxi(n, 1) # a spring this stiff, worked out once in a long picture, kicks harder each time until its numbers burst: in short bits it settles
	for i in n: _fall += ((rest_at - _sink) * 420.0 - _fall * 30.0) * bit; _sink = clampf(_sink + _fall * bit, -0.012, 0.09 + 0.06 * swing.round)
	plant.sink = _sink
func _land(dt: float) -> void:
	var down: Array = plant.down
	for i in 2:
		_since[i] += dt; if down[i] == _was_down[i]: continue
		if down[i] and _since[i] > 0.2 and state in ["move", "run_stop", "run_start", "cut", "step", "roll", "drag", "kick"]:
			_since[i] = 0.0; var hard := clampf(pace / Mover.TOP, 0.0, 1.0); step_down.emit(i, hard)
			if state in ["move", "run_stop", "run_start", "cut"]: _fall += (0.3 + 0.85 * hard) * mind.mass / 76.0
		_was_down[i] = down[i]
