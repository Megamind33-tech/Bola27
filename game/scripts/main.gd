extends Node3D
## The match. The open match engine in ../engine decides what happens on the pitch; this scene feeds it the thumbs and shows its players, ball and score.
const Stage := preload("res://scripts/stage.gd")
const Player := preload("res://scripts/player.gd")
const Hud := preload("res://scripts/hud.gd")
const Talent := preload("res://scripts/talent.gd")
const VIEWS := ["Broadcast", "Close", "Player"]
const CLUBS := ["VDN", "KST"]
const COLOURS := [Color(0.05, 0.55, 0.36), Color(0.84, 0.72, 0.42)]
const NAMES := [["ADDAE", "OSEI", "MBEKI", "LINDQVIST", "RUANO", "TAVARES", "KEITA", "BRANDT", "NAKO", "SOLEKO", "MARSH"], ["STROM", "HALDEN", "VARGA", "ILIC", "PERRIN", "OKORO", "SANTIN", "WOLFE", "DEMBA", "DUARTE", "REYES"]]
const NUMBERS := [[1, 2, 4, 5, 3, 8, 6, 14, 7, 10, 11], [1, 2, 5, 4, 3, 8, 6, 16, 7, 9, 11]]
const LEVELS := {"crowd": -17.0, "roar": -7.0, "ooh": -13.0, "clap": -15.0, "kick": -9.0, "pass": -13.0, "touch": -25.0, "whistle": -19.0}
const RADIUS := 0.11
const PASS := 1
const THROUGH := 2
const LOFT := 4
const SHOOT := 8
const SPRINT := 16
const CLOSE := 32
const PRESS := 64
const TEAM_PRESS := 128
const SLIDE := 256
const SWITCH := 512
const KEEPER := 1024
const PIECES := ["", "kickoff", "goalkick", "free", "corner", "throw", "penalty"] ## as the engine numbers them, less one
const TITLES := {goalkick = "GOAL KICK", free = "FREE KICK", corner = "CORNER", throw = "THROW-IN", penalty = "PENALTY"}
enum Act {NONE, MOVE, CONTROL, TRAP, PASSED, LONG, HIGH, HEADER, SHOT, DEFLECT, CATCH, BLOCK, TRIP, SLIDING, SPECIAL}
const HEAD := 24               ## numbers about the match, then these for every person
const PERSON := 100
const HALF := 150.0            ## engine units: 45 minutes on the clock, about three real minutes

class Ball:
	var pos := Vector3(0, RADIUS, 34)
	var vel := Vector3.ZERO
	var rot := Quaternion.IDENTITY

var core: Object               ## MatchCore, see engine/bridge
var s := PackedFloat32Array()  ## what the engine last said
var sim := Ball.new()
var stage: Node3D
var ball: MeshInstance3D
var ball_shade: Array[MeshInstance3D] = []
var cam := Camera3D.new()
var hud := Hud.new()
var view := "Broadcast"
var _shot := Vector3.ZERO      ## which way the celebrating player's chest points
var squad: Array[Player] = []
var me: Player                 ## the player under your thumb
var owner_of_ball: Player
var score := [0, 0]
var clock := 0.0
var banner := ""
var banner_note := ""
var banner_side := 0
var _banner_left := 0.0
var demo := false
var set_piece := ""            ## what the ball is dead for, "" in play
var next_up: Player            ## the man Switch would give you
var _toucher: Array = [null, null] ## last man of each side to play the ball
var _last := 0                 ## side that touched it last
var _before: Array = []        ## each man's move and frame, to hear his boot
var _shot_age := 9.0
var _phase := 0
var _tap := {}                 ## buttons held for a set time: bit -> seconds
var _reset := 0.0              ## seconds of celebration left
var _over := 0.0               ## seconds until a new match after full time
var _hero: Player              ## in close-up after a goal
var _lens: MeshInstance3D
var _hero_on := false
var _buzz := 0.0
var _look_at := Vector3.ZERO
var _slow := 0.0
var _step_down := 0
var _seed := 0
var readout := Label.new()
var menu := PanelContainer.new()
var sounds := {}

func _ready() -> void:
	stage = Stage.new(); add_child(stage)
	ball = MeshInstance3D.new(); ball.mesh = stage.model("ball"); ball.layers = 2; add_child(ball)
	ball.material_override = stage.shader("ball", {albedo_tex = stage.tex("ball_col.png"), normal_tex = stage.tex("ball_nor.png"), orm_tex = stage.tex("ball_orm.png")})
	for i in 22:
		var p := Player.new(); squad.append(p); add_child(p); p.dress(i / 11, i % 11, NAMES[i / 11][i % 11], NUMBERS[i / 11][i % 11])
	for n: String in LEVELS:
		var a := AudioStreamPlayer.new(); a.stream = load("res://assets/sound/%s.ogg" % n); a.volume_db = LEVELS[n]; a.max_polyphony = 2; add_child(a); sounds[n] = a
	(sounds.crowd.stream as AudioStreamOggVorbis).loop = true; sounds.crowd.play()
	_shadows(); cam.near = 0.05; cam.far = 400.0; add_child(cam); cam.make_current()
	_ui(); core = ClassDB.instantiate("MatchCore"); core.data(FileAccess.get_file_as_bytes("res://assets/match.bin").decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP)); core.body(squad[0].bones()); new_match(); show_view("Broadcast")

func _exit_tree() -> void:
	if core: core.stop(); core.free()

func new_match(human := true, seed_ := 0) -> void:
	if _hero_on: _close_up(false)
	_seed = seed_ if seed_ else randi() % 1000000; _hero = null; _reset = 0.0; _over = 0.0; _phase = 0; banner = ""; _toucher = [null, null]; score = [0, 0]
	for side in 2: core.team(side, _sheet(side))
	core.start(_seed, 0.75, 0.75, HALF, human); s = core.read(); _before.clear()
	for p in squad: p.cheer(false); _before.append([0, 0])
	_show(0.0); _look_at = flat(sim.pos); play("whistle")

## A side as the engine wants it: post (-9 keeps its own 4-3-3), height, then 22 abilities from 0 to 1.
func _sheet(side: int) -> PackedFloat32Array:
	var a := PackedFloat32Array()
	for i in 11:
		var p := squad[side * 11 + i]; var c: Dictionary = p.can; var up := 0.5 + 0.5 * float(i in [8, 9, 10])
		a.append_array([-9.0, -9.0, p.scale.y * 1.81])
		for v: float in [c.strength, (c.tackling + c.passing) * 0.5, c.pace, c.pace, c.stamina, (c.pace + c.dribbling) * 0.5, c.shooting, c.tackling, c.tackling, c.dribbling, c.dribbling, c.passing, c.passing, (c.strength + c.shooting) * 0.5, c.shooting, c.shooting,
			75.0, c.stamina, 75.0, c.tackling if i > 0 else 85.0, 60.0 + 30.0 * up, c.passing]: a.append(v / 100.0)
	return a

func _shadows() -> void:
	for m in ball_shade: m.queue_free()
	ball_shade.clear()
	for d in stage.shadow_dirs():
		var m := MeshInstance3D.new(); var s := SphereMesh.new(); s.radius = RADIUS; s.height = RADIUS * 2; s.radial_segments = 16; s.rings = 8; m.mesh = s; m.extra_cull_margin = 6.0
		m.material_override = stage.shader("shadow", {to_light = d[0], dark = d[1]}); add_child(m); ball_shade.append(m)
	for p in squad: p.light_from(stage.shadow_dirs())

func _ui() -> void:
	var layer := CanvasLayer.new(); layer.process_mode = Node.PROCESS_MODE_ALWAYS; add_child(layer)
	hud.g = self; hud.safe = DisplayServer.get_display_safe_area().position.x * 1600.0 / maxf(DisplayServer.window_get_size().x, 1.0) if OS.has_feature("mobile") else 0.0
	layer.add_child(hud); hud.pressed.connect(_press); hud.released.connect(_release); hud.dashed.connect(func(): _tap[CLOSE] = 0.35)
	var pause := _button("II", 60); layer.add_child(pause); pause.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 28); pause.offset_left -= hud.safe; pause.offset_right -= hud.safe; pause.pressed.connect(_pause)
	var box := StyleBoxFlat.new(); box.bg_color = Color(0.035, 0.045, 0.06, 0.94); box.set_content_margin_all(28); menu.add_theme_stylebox_override("panel", box); layer.add_child(menu); menu.hide()
	var col := VBoxContainer.new(); col.add_theme_constant_override("separation", 10); menu.add_child(col)
	var title := Label.new(); title.text = "Paused"; title.add_theme_font_override("font", hud.bold); title.add_theme_font_size_override("font_size", 40); col.add_child(title)
	for t in ["Resume", "Camera", "Light", "Restart match"]:
		var b := _button(t, 380); b.name = t.get_slice(" ", 0); b.alignment = HORIZONTAL_ALIGNMENT_LEFT; col.add_child(b)
	(col.get_node("Resume") as Button).pressed.connect(_pause)
	(col.get_node("Camera") as Button).pressed.connect(func(): show_view(VIEWS[(VIEWS.find(view) + 1) % VIEWS.size()]))
	(col.get_node("Light") as Button).pressed.connect(_swap_light)
	(col.get_node("Restart") as Button).pressed.connect(func(): new_match(); _pause())
	readout.add_theme_font_override("font", hud.body); readout.add_theme_font_size_override("font_size", 20); readout.modulate.a = 0.6; col.add_child(readout); _label()

func _button(t: String, w: float) -> Button:
	var b := Button.new(); b.text = t; b.custom_minimum_size = Vector2(w, 60); b.focus_mode = Control.FOCUS_NONE; b.add_theme_font_override("font", hud.bold); b.add_theme_font_size_override("font_size", 28)
	for s in ["normal", "hover", "pressed"]:
		var box := StyleBoxFlat.new(); box.bg_color = Color(0.03, 0.05, 0.07, 0.62) if s != "pressed" else Color(1, 1, 1, 0.3); box.set_corner_radius_all(6); box.content_margin_left = 18; b.add_theme_stylebox_override(s, box)
	return b

func _label() -> void:
	var c := menu.get_child(0); (c.get_node("Camera") as Button).text = "Camera:  " + view; (c.get_node("Light") as Button).text = "Kick-off:  " + ("Night" if stage.night else "Day")

func _pause() -> void:
	var on := not get_tree().paused; get_tree().paused = on; hud.let_go(); menu.visible = on; _specs(); menu.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)

func _swap_light() -> void:
	var was: bool = stage.night
	remove_child(stage); stage.queue_free(); stage = Stage.new(); stage.night = not was; add_child(stage); _shadows(); show_view(view)

func play(n: String, loud := 0.0) -> void: ## small pitch changes, so no two touches sound the same
	var a: AudioStreamPlayer = sounds[n]; a.pitch_scale = dice_fx.randf_range(0.93, 1.07) if n in ["kick", "pass", "touch"] else 1.0; a.volume_db = LEVELS[n] + loud; a.play()
var dice_fx := RandomNumberGenerator.new()
func _mood_of_crowd(dt: float) -> void: ## the stadium swells as the ball nears a goal
	var near := 1.0 - clampf((flat(goal_of(0 if sim.pos.x > 0 else 1)) - flat(sim.pos)).length() / 34.0, 0.0, 1.0); _buzz = lerpf(_buzz, near, 1.0 - exp(-1.5 * dt)); sounds.crowd.volume_db = LEVELS.crowd + 5.0 * _buzz


func show_view(v: String) -> void: view = v; _label(); _camera(1.0)

# ---- helpers
func fwd(s: int) -> float: return 1.0 if s == 0 else -1.0
func goal_of(s: int) -> Vector3: return Vector3(52.5 * fwd(s), 0, 34) ## the goal side `s` attacks
func flat(v: Vector3) -> Vector3: return Vector3(v.x, 0, v.z)
func nearest(side: int, to: Vector3, but: Player = null) -> Player:
	var best: Player = null; var d := INF
	for p in squad:
		if p.side == side and p.slot > 0 and p != but and flat(p.position - to).length() < d: d = flat(p.position - to).length(); best = p
	return best

func _close_up(on: bool) -> void: ## long-lens shot of the scorer, background out of focus
	_hero_on = on; hud.visible = not on
	if _lens == null: _lens = stage.lens(cam, 4.2)
	_lens.visible = on
	_combed = null
	if _hero: _hero.groom(on); _hero.cheer(on)
	if not on:
		for p in squad: p.visible = true
	_shot = Vector3.ZERO
	if on: _look_at = _hero.eyes()
	else: _hero = null; _look_at = flat(sim.pos)

# ---- controls
func wish() -> Vector3:
	var t := hud.stick
	if t == Vector2.ZERO: return Vector3.ZERO
	var f := -cam.global_basis.z; f.y = 0; f = f.normalized(); return (Vector3(-f.z, 0, f.x) * t.x - f * t.y).limit_length(1.0)

func crossing(p: Player) -> bool: return set_piece == "" and owner_of_ball == p and absf(p.position.z - 34.0) > 13.0 and 52.5 - p.position.x < 26.0
func clearing(p: Player) -> bool: return set_piece == "" and p.position.x < -20.5

## Kicks are made when the button is let go: how long it was held is the weight, a flick upwards lofts it. The engine keeps a kick asked for
## before the ball arrives and plays it first time. Without the ball the buttons act at once.
func _press(slot: String) -> void:
	if hud.attacking: return
	if slot == "north": _tap[SWITCH] = 0.05
	elif slot == "west": _tap[SLIDE] = 0.40

func _release(slot: String, power: float, flick := Vector2.ZERO) -> void:
	if slot == "east" or _reset > 0.0: return
	var up := flick.y < -0.5
	if not hud.attacking:
		if up and slot == "south": _tap[TEAM_PRESS] = 3.5
		elif up and slot == "north": _tap[KEEPER] = 2.0
		return
	if slot == "west": core.kick(SHOOT, power)
	elif up or slot == "north" and set_piece in ["corner", "goalkick"] or slot == "west" and set_piece == "goalkick": core.kick(LOFT, power)
	else: core.kick(PASS if slot == "south" or set_piece == "throw" else THROUGH, power)

func _thumbs(dt: float) -> void:
	var go := wish(); var bits := 0
	if hud.held("east"): bits |= SPRINT
	if not hud.attacking and hud.held("south"): bits |= PRESS
	if go.length() > 0.05 and go.length() < 0.55 and not hud.held("east"): bits |= CLOSE
	for b: int in _tap.keys():
		bits |= b; _tap[b] -= dt
		if _tap[b] <= 0.0: _tap.erase(b)
	if bits & SLIDE: # the engine listens to one defensive button at a time: let go of Press first
		bits &= ~(PRESS | TEAM_PRESS)
		if _tap.get(SLIDE, 0.0) > 0.35: bits &= ~SLIDE
	core.input(go.x, -go.z, bits)
	_waited = _waited + dt if s[10] > 0.5 and owner_of_ball == me and hud.power <= 0.0 else 0.0
	if _waited > (3.0 if set_piece == "kickoff" else 7.0): _waited = 0.0; core.kick(LOFT if set_piece in ["corner", "goalkick"] else SHOOT if set_piece == "penalty" else PASS, 0.45) # a sleepy thumb does not stop the match

# ---- each picture
func _physics_process(dt: float) -> void:
	_banner_left -= dt
	if _banner_left <= 0.0: banner = ""
	if _over > 0.0:
		_over -= dt
		if _over <= 0.0: new_match()
		return
	_thumbs(dt); core.run(dt); s = core.read(); _show(dt); _listen(); _mood_of_crowd(dt); _shot_age += dt
	if _reset > 0.0:
		_reset -= dt
		if _reset < 5.2 and not _hero_on and _hero: _close_up(true)
		if _reset <= 0.0: _close_up(false)

## Puts everyone and the ball where the engine has them.
func _show(dt: float) -> void:
	var was := sim.pos; sim.pos = Vector3(s[1], maxf(s[3], RADIUS), 34.0 - s[2]); sim.vel = Vector3(s[4], s[6], -s[5]); var moved := flat(sim.pos - was); clock = s[19]
	if moved.length() > 0.001 and moved.length() < 1.2: sim.rot = (Quaternion(Vector3.UP.cross(moved).normalized(), moved.length() / RADIUS) * sim.rot).normalized()
	owner_of_ball = null; _last = clampi(int(s[17]), 0, 1); set_piece = PIECES[clampi(int(s[11]) - 0, 0, 6)] if s[9] < 0.5 or s[10] > 0.5 else ""
	for i in 22:
		var at := HEAD + i * PERSON; var p := squad[i]; p.visible = s[at] > 0.5 and (p.visible or not _hero_on)
		if s[at + 9] > 0.5: me = p
		if s[at + 10] > 0.5: owner_of_ball = p
		p.stamina = s[at + 12]; p.resting = s[9] < 0.5; p.alert = clampf(1.15 - flat(p.position - sim.pos).length() / 26.0, 0.0, 1.0); p.follow(s, at, dt)
	if me == null: me = squad[9]
	me.holding = me.slot == 0 and owner_of_ball == me and sim.pos.y > 0.6 and set_piece == ""
	var ours := int(s[12]) == 0
	if s[10] > 0.5 and ours and owner_of_ball == null and flat(me.position - sim.pos).length() < 2.5: owner_of_ball = me # he stands over it, waiting for you
	hud.attacking = ours if set_piece != "" else owner_of_ball.side == 0 if owner_of_ball else _last == 0
	if absf(sim.pos.x) > 57.4 or absf(sim.pos.z - 34.0) > 38.4: # past the advertising boards it is the crowd's
		ball.visible = sim.pos.y < 1.0; sim.pos = Vector3(clampf(sim.pos.x, -57.4, 57.4), RADIUS, clampf(sim.pos.z, -4.4, 72.4))
	else: ball.visible = true
	if moved.length() > 3.0 and dt > 0.0 and not _hero_on: _look_at = flat(sim.pos); _camera(1.0) # a set piece is a cut, as on television

## Boots on the ball, the whistle, the crowd and the scoreboard, all read from what the engine did.
func _listen() -> void:
	for i in 22:
		var at := HEAD + i * PERSON; var act := int(s[at + 5]); var frame := int(s[at + 6]); var hit := int(s[at + 8]); var old: Array = _before[i]
		if hit >= 0 and act > Act.MOVE and frame >= hit and (old[0] != int(s[at + 13]) or old[1] < hit or frame < old[1]):
			_toucher[i / 11] = squad[i]
			if act == Act.SHOT: play("kick"); _shot_age = 0.0
			elif act in [Act.LONG, Act.HIGH]: play("kick", -3.0)
			elif act in [Act.PASSED, Act.HEADER, Act.DEFLECT]: play("pass")
			elif act in [Act.CONTROL, Act.TRAP, Act.BLOCK]: play("touch")
		_before[i] = [int(s[at + 13]), frame]
	for side in 2:
		if int(s[7 + side]) > score[side]:
			score[side] = int(s[7 + side]); _hero = _toucher[side] if _toucher[side] else nearest(side, sim.pos); _reset = 6.15; play("roar", 0.0 if side == 0 else -8.0); _say("GOAL", "%s  %d'" % [CLUBS[side], int(clock / 60) + 1], side)
			var net: ShaderMaterial = stage.nets[0 if sim.pos.x < 0 else 1].material_override; var punch := clampf(absf(sim.vel.x) / 22.0, 0.15, 1); var z := sim.pos.z - 34.0
			net.set_shader_parameter("hit", Vector4(0, sim.pos.y, z, punch)); create_tween().tween_property(net, "shader_parameter/hit", Vector4(0, sim.pos.y, z, 0), 0.7)
	var piece := int(s[11]) if s[9] < 0.5 else 0
	if piece > 0 and piece != _piece and _reset <= 0.0:
		var kind: String = PIECES[clampi(piece, 0, 6)]
		if kind in ["free", "penalty"]: play("whistle")
		if kind == "goalkick" and _shot_age < 4.0: play("ooh", 3.0)
		if TITLES.has(kind): _say(TITLES[kind], CLUBS[clampi(int(s[12]), 0, 1)], clampi(int(s[12]), 0, 1), 2.2)
	_piece = piece
	if clock >= 2700.0 and _phase == 0: _phase = 1; play("whistle"); _say("HALF TIME", "%s %d  %d %s" % [CLUBS[0], score[0], score[1], CLUBS[1]], 0)
	if clock >= 5400.0: _over = 6.0; play("whistle"); _say("FULL TIME", "%s %d  %d %s" % [CLUBS[0], score[0], score[1], CLUBS[1]], 0, 6.0)
var _piece := 0
var _waited := 0.0

func _say(t: String, note: String, side: int, long := 4.0) -> void: banner = t; banner_note = note; banner_side = side; _banner_left = long

func _sync() -> void:
	ball.position = sim.pos; ball.quaternion = sim.rot; stage.track_ball(sim.pos)
	for m in ball_shade: m.position = sim.pos
	stage.body_shade(cam.position.distance_to(_look_at))

func _process(dt: float) -> void:
	_sync(); _camera(1.0 - exp(-4.5 * dt)); _pace_check(dt)

var _combed: Player
func _comb(p: Player) -> void: ## strand hair for the one player seen close up
	if _combed: _combed.groom(false)
	_combed = p
	if p: p.groom(true)

func _camera(k: float) -> void:
	if view != "Close" and _combed: _comb(null)
	(stage.sides.far as Node3D).visible = view != "Broadcast" or _hero_on; var lawn := cam.position
	if _hero_on: # from the front quarter, a little below the eyes, easing in
		var e := _hero.eyes()
		for p in squad: # nobody walks through the shot
			var to := flat(p.position - _hero.position); var front := _shot if _shot != Vector3.ZERO else _hero.facing; var ahead := to.dot(front); p.visible = p == _hero or ahead < 0.6 or ahead > 7.0 or absf(to.dot(front.cross(Vector3.UP))) > 2.6
		_look_at = _look_at.lerp(e, clampf(k * 2.0, 0, 1)); var f := flat(_hero.body.global_transform.basis * _hero.body.get_bone_global_pose(2).basis.z).normalized(); _shot = f if _shot == Vector3.ZERO else _shot.slerp(f, clampf(k * 0.6, 0.0, 1.0)).normalized(); f = _shot; cam.position = _hero.position + Vector3(0, 1.55, 0) + f * 4.0 + f.cross(Vector3.UP) * 1.2; cam.look_at(_look_at + Vector3(0, -0.10, 0)); cam.fov = lerpf(10.0, 14.0, clampf(_reset / 4.2, 0, 1)); stage.grow_blades(cam.position, 0.0); return
	match view:
		"Broadcast": # high side-on camera on the halfway side, following play
			var f := flat(sim.pos); f.x = clampf(f.x + (owner_of_ball.facing.x * 3.0 if owner_of_ball else 0.0) + 5.0 * smoothstep(22.0, 38.0, f.x), -41, 46.5); f.z = clampf(f.z, 10, 63); _look_at = _look_at.lerp(f, k)
			cam.position = _look_at + Vector3(0, 10.8, 28.5); cam.look_at(_look_at + Vector3(0, 0.4, lerpf(-9.0, 1.6, smoothstep(40.0, 62.0, _look_at.z)))); cam.fov = 28 # near the touchline it tips down, so play never hides under the radar
		"Close": # low tracking shot from the front quarter
			if _combed != me: _comb(me)
			_look_at = _look_at.lerp(me.position + Vector3(0, 1.0, 0), clampf(k * 2.5, 0, 1)); cam.position = _look_at + Vector3(3.4 * (1.0 if me.position.x < 45 else -1.0), -0.35, 4.4); cam.look_at(_look_at + Vector3(0, 0.05, 0)); cam.fov = 34; lawn = cam.position.lerp(_look_at, 0.72); lawn.y = 0.5
		"Player":
			_look_at = _look_at.lerp(me.position, clampf(k * 2.5, 0, 1)); var want := _look_at - me.facing * 6.5 + Vector3(0, 2.6, 0); cam.position = cam.position.lerp(want, k) if cam.position.distance_to(want) < 25.0 else want; cam.look_at(_look_at + me.facing * 5.0 + Vector3(0, 0.7, 0)); cam.fov = 48; lawn = cam.position
	stage.grow_blades(lawn if view != "Broadcast" else Vector3(0, 9, 0), 5.0 if _step_down < 2 else 0.0)

## Phones differ. If play drops under 28 frames a second, trade sharpness for speed.
func _pace_check(dt: float) -> void:
	_slow = _slow + dt if dt > 1.0 / 28.0 else maxf(_slow - dt * 2.0, 0.0)
	if _slow > 3.0 and _step_down < 3 and OS.has_feature("mobile"):
		_step_down += 1; _slow = 0.0; get_viewport().scaling_3d_scale = [1.0, 0.8, 0.65, 0.5][_step_down]
		if _step_down == 2: get_viewport().msaa_3d = Viewport.MSAA_DISABLED

func _specs() -> void: readout.text = "%s\n%s\n%d fps, sharpness %d%%" % [RenderingServer.get_video_adapter_name(), RenderingServer.get_video_adapter_api_version().left(40), Engine.get_frames_per_second(), roundi(get_viewport().scaling_3d_scale * 100)]

