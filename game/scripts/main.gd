extends Node3D
## The match. The open match engine in ../engine decides what happens on the pitch; this scene feeds it the thumbs and shows its players, ball and score.
const Stage := preload("res://scripts/stage.gd")
const Player := preload("res://scripts/player.gd")
const Hud := preload("res://scripts/hud.gd")
const Crew := preload("res://scripts/crew.gd")
const Gear := preload("res://scripts/gear.gd")
const Screens := preload("res://scripts/screens.gd")
const Log := preload("res://scripts/log.gd")
const Report := preload("res://scripts/report.gd")
const VIEWS := ["Broadcast", "Close", "Player"]
const Fixture := preload("res://scripts/fixture.gd")
var CLUBS := ["", ""]             ## three letters each, from the fixture
var COLOURS := [Color.WHITE, Color.WHITE]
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
const FLICK := 2048
const OVER_RIGHT := 4096        ## step-overs, right foot first: he leaves to his left
const OVER_LEFT := 8192
const DIVE := 32768 ## the goalkeeper under the thumbs goes for it now
const CALL := 16384 ## one man under the thumbs asks a team-mate for the ball
const PIECES := ["", "kickoff", "goalkick", "free", "corner", "throw", "penalty"] ## as the engine numbers them, less one
const TITLES := {kickoff = "KICK-OFF", goalkick = "GOAL KICK", free = "FREE KICK", corner = "CORNER", throw = "THROW-IN", penalty = "PENALTY"}
enum Act {NONE, MOVE, CONTROL, TRAP, PASSED, LONG, HIGH, HEADER, SHOT, DEFLECT, CATCH, BLOCK, TRIP, SLIDING, SPECIAL}
const HEAD := 24               ## numbers about the match, then these for every person
const PERSON := 104
            ## engine units: 45 minutes on the clock, about three real minutes

class Ball:
	var pos := Vector3(0, RADIUS, 34)
	var vel := Vector3.ZERO
	var rot := Quaternion.IDENTITY

var core: Object               ## MatchCore, see engine/bridge
var s := PackedFloat32Array()  ## what the engine last said
var sim := Ball.new()
var stage: Node3D
var ball: MeshInstance3D
var officials: Array[Player] = []  ## referee, then his two assistants
var crew: Node3D                ## benches
var ring := MeshInstance3D.new() ## under the man you control
var card: MeshInstance3D
var whistle: Node3D
var screens := Screens.new()
var posts := Node3D.new()      ## corner flags
var thrifty := OS.has_feature("mobile") ## joints of men out of the picture can wait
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
var log := Log.new()           ## the referee's notebook, which also keeps the halves
var report := Report.new()     ## sheets over the picture
var flipped := false           ## the sides have changed ends: the ground is turned, the engine never notices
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
var _carry := Vector3.ZERO     ## from the engine's ball to the hands that hold it
var readout := Label.new()
var menu := PanelContainer.new()
var sounds := {}

func _ready() -> void:
	Fixture.ready(); Player._mats.clear(); Player.choose_referee([Fixture.sides[0].kit.main, Fixture.sides[1].kit.main, Fixture.sides[0].kit.second, Fixture.sides[1].kit.second].slice(0, 2) + [Fixture.sides[0].keeper.main, Fixture.sides[1].keeper.main]); Fixture.print_kits(self)
	for i in 2: CLUBS[i] = Fixture.sides[i].club.short; COLOURS[i] = Fixture.sides[i].kit.main
	if Fixture.far(COLOURS[0], COLOURS[1]) < 0.3: COLOURS[1] = Fixture.sides[1].kit.second
	stage = Stage.new(); stage.night = Fixture.night; stage.club = Fixture.host_side().club; stage.ground = Fixture.ground(); stage.guest = Fixture.sides[1 - Fixture.host].club; add_child(stage)
	ball = MeshInstance3D.new(); ball.mesh = stage.model("ball"); ball.layers = 2; add_child(ball)
	ball.material_override = stage.shader("ball", {albedo_tex = stage.tex("ball_col.png"), normal_tex = stage.tex("ball_nor.png"), orm_tex = stage.tex("ball_orm.png")})
	for i in 22:
		var p := Player.new(); squad.append(p); add_child(p); _dress_man(p, i / 11, i % 11)
	_others()
	for n: String in LEVELS:
		var a := AudioStreamPlayer.new(); a.stream = load("res://assets/sound/%s.ogg" % n); a.volume_db = LEVELS[n]; a.max_polyphony = 2; add_child(a); sounds[n] = a
	(sounds.crowd.stream as AudioStreamOggVorbis).loop = true; sounds.crowd.play()
	_shadows(); cam.near = 0.05; cam.far = 400.0; add_child(cam); cam.make_current()
	_ui(); core = ClassDB.instantiate("MatchCore"); core.data(FileAccess.get_file_as_bytes("res://assets/match.bin").decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP)); core.body(squad[0].bones()); new_match(); show_view("Player" if Fixture.only == 0 else "Broadcast")
	if Fixture.kind == "penalty": log.period = 4; shoot_out()

func _dress_man(p: Player, side: int, i: int) -> void:
	var f: Dictionary = Fixture.sides[side]; var k := side * 2 + int(f.men[i].pos == "GK"); p.dress_man(side, i, f.men[i], f.keeper if k % 2 else f.kit, Fixture.marks[side][i], Fixture.fronts[k])

## The people who are not playing: three officials, two benches, and the ring on the grass.
func _others() -> void:
	for i in 3:
		var p := Player.new(); officials.append(p); add_child(p); p.dress_official(i)
		Gear.close_hand(p, p._parts.filter(func(m: MeshInstance3D) -> bool: return m.name == "Body")[0])
		if i == 0: var got := Gear.referee(p); card = got.card; whistle = got.whistle
		else: cloths.append(Gear.assistant(p, i))
	crew = Crew.new(); crew.fixture(Fixture.sides); add_child(crew)
	var q := PlaneMesh.new(); q.size = Vector2(0.92, 0.92); ring.mesh = q; ring.sorting_offset = -4.0; ring.material_override = stage.shader("ring", {}); add_child(ring)
	add_child(screens); screens.setup(self); add_child(posts); Gear.corner_flags(posts, Fixture.host_side().kit.main, Fixture.host_side().kit.second)

func _exit_tree() -> void:
	if core: core.stop(); core.free()

func new_match(human := true, seed_ := 0) -> void:
	if _hero_on: _close_up(false)
	if Fixture.human < 0: human = false
	_seed = seed_ if seed_ else randi() % 1000000; _hero = null; _reset = 0.0; _over = 0.0; banner = ""; _toucher = [null, null]; score = [0, 0]; log = Log.new(); log.start(self)
	for side in 2: core.shape(side, Fixture.posts(side)); core.team(side, _sheet(side))
	core.only(Fixture.only if human else -1)
	core.start(_seed, 0.75, 0.75, Fixture.minutes * 30.0, human); _whistle = 1.6; _piece = 0; _play = -1.0; _tape.clear(); _goal_at = -1; _tag.hide()
	for i in 8: core.run(0.1) # both sides take their places before the first picture
	s = core.read(); _before.clear()
	for p in squad: p.cheer(false); _before.append([0, 0])
	_show(0.0); _look_at = flat(sim.pos)
	if not Fixture.from.is_empty() and human: _come_on(Fixture.from)
var _whistle := 0.0             ## seconds until the referee starts it

## A side as the engine wants it: post (-9 keeps the one core.shape gave), height, then 22 abilities from 0 to 1.
func _sheet(side: int) -> PackedFloat32Array:
	var a := PackedFloat32Array(); var f: Dictionary = Fixture.sides[side]
	for i in 11: a.append_array([-9.0, -9.0]); a.append_array(Fixture.sheet(f.men[i], Fixture.FORMS[f.form][i][3]))
	return a

func _shadows() -> void:
	for m in ball_shade: m.queue_free()
	ball_shade.clear()
	for d in stage.shadow_dirs():
		var m := MeshInstance3D.new(); var s := SphereMesh.new(); s.radius = RADIUS; s.height = RADIUS * 2; s.radial_segments = 16; s.rings = 8; m.mesh = s; m.extra_cull_margin = 6.0
		m.material_override = stage.shader("shadow", {to_light = d[0], dark = d[1]}); add_child(m); ball_shade.append(m)
	for p in squad + officials: p.light_from(stage.shadow_dirs())
	crew.light_from(stage.shadow_dirs())
	for n in posts.get_children(): var sm: ShaderMaterial = (n.get_node("Shade") as MeshInstance3D).material_override; sm.set_shader_parameter("to_light", stage.shadow_dirs()[0][0]); sm.set_shader_parameter("dark", stage.shadow_dirs()[0][1])

func _ui() -> void:
	var layer := CanvasLayer.new(); layer.process_mode = Node.PROCESS_MODE_ALWAYS; add_child(layer)
	hud.g = self; hud.safe = DisplayServer.get_display_safe_area().position.x * 1600.0 / maxf(DisplayServer.window_get_size().x, 1.0) if OS.has_feature("mobile") else 0.0
	layer.add_child(hud); hud.pressed.connect(_press); hud.released.connect(_release); hud.dashed.connect(func(): _tap[CLOSE] = 0.35)
	var pause := _button("II", 60); layer.add_child(pause); pause.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 28); pause.offset_left -= hud.safe; pause.offset_right -= hud.safe; pause.pressed.connect(_pause)
	var box := StyleBoxFlat.new(); box.bg_color = Color(0.035, 0.045, 0.06, 0.94); box.set_content_margin_all(28); menu.add_theme_stylebox_override("panel", box); layer.add_child(menu); menu.hide()
	var col := VBoxContainer.new(); col.add_theme_constant_override("separation", 10); menu.add_child(col)
	var title := Label.new(); title.text = "Paused"; title.add_theme_font_override("font", hud.bold); title.add_theme_font_size_override("font_size", 40); col.add_child(title)
	for t in ["Resume", "Team changes", "Watch replay", "Camera", "Light", "Restart match", "Leave match"]:
		var b := _button(t, 380); b.name = t.get_slice(" ", 0); b.alignment = HORIZONTAL_ALIGNMENT_LEFT; col.add_child(b)
	(col.get_node("Resume") as Button).pressed.connect(_pause)
	(col.get_node("Watch") as Button).pressed.connect(func(): _pause(); show_replay(0, TAPE))
	var tb := StyleBoxFlat.new(); tb.bg_color = Color(0.035, 0.045, 0.06, 0.88); tb.border_color = COLOURS[0]; tb.border_width_left = 8; tb.set_content_margin_all(12); tb.content_margin_left = 24; tb.content_margin_right = 24; _tag.add_theme_stylebox_override("panel", tb); layer.add_child(_tag); _tag.mouse_filter = Control.MOUSE_FILTER_IGNORE; _tag.hide(); _tag.position = Vector2(36 + hud.safe, 28)
	var tl := Label.new(); tl.text = "REPLAY    Tap to skip"; tl.add_theme_font_override("font", hud.bold); tl.add_theme_font_size_override("font_size", 34); _tag.add_child(tl)
	(col.get_node("Camera") as Button).pressed.connect(func(): show_view(VIEWS[(VIEWS.find(view) + 1) % VIEWS.size()]))
	(col.get_node("Light") as Button).pressed.connect(_swap_light)
	(col.get_node("Restart") as Button).pressed.connect(func(): new_match(); _pause()); (col.get_node("Restart") as Button).visible = Fixture.home == ""
	(col.get_node("Team") as Button).pressed.connect(func(): _pause(); get_tree().paused = true; report.open("team")); (col.get_node("Leave") as Button).pressed.connect(_leave); (col.get_node("Leave") as Button).visible = Fixture.home != ""; (col.get_node("Leave") as Button).text = "Leave match" if Fixture.kind != "career" else "Give up: lose 0-3" if Fixture.only < 0 else "Come off now"; report.g = self; layer.add_child(report)
	readout.add_theme_font_override("font", hud.body); readout.add_theme_font_size_override("font_size", 20); readout.modulate.a = 0.6; col.add_child(readout); _label()

func _button(t: String, w: float) -> Button:
	var b := Button.new(); b.text = t; b.custom_minimum_size = Vector2(w, 60); b.focus_mode = Control.FOCUS_NONE; b.add_theme_font_override("font", hud.bold); b.add_theme_font_size_override("font_size", 28)
	for s in ["normal", "hover", "pressed"]:
		var box := StyleBoxFlat.new(); box.bg_color = Color(0.03, 0.05, 0.07, 0.62) if s != "pressed" else Color(1, 1, 1, 0.3); box.set_corner_radius_all(6); box.content_margin_left = 18; b.add_theme_stylebox_override(s, box)
	return b

func _label() -> void:
	var c := menu.get_child(0); (c.get_node("Camera") as Button).text = "Camera:  " + view; (c.get_node("Light") as Button).text = "Kick-off:  " + ("Night" if stage.night else "Day")

func _pause() -> void:
	if report.visible: return
	var on := not menu.visible; get_tree().paused = on; hud.let_go(); menu.visible = on; _specs(); menu.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)

func _swap_light() -> void:
	var was: bool = stage.night
	remove_child(stage); stage.queue_free(); stage = Stage.new(); stage.night = not was; stage.club = Fixture.host_side().club; stage.ground = Fixture.ground(); stage.guest = Fixture.sides[1 - Fixture.host].club; add_child(stage); turn_round(flipped); show_view(view)

func play(n: String, loud := 0.0) -> void: ## small pitch changes, so no two touches sound the same
	if n == "whistle": _blow = 0.0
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

func _clear(r: float) -> void: ## nobody else stands in the scorer's picture
	for p in squad:
		if p != _hero and not p in _joy and flat(p.position - _hero.position).length() < r: p.visible = false
## Three team-mates come running from behind to share it: one at each shoulder and one a step back.
var _joy: Array[Player] = []
const SPOTS := [Vector2(1.05, 0.45), Vector2(-1.15, 0.55), Vector2(-2.15, 1.3)] ## to his side, behind him
func _gather() -> void:
	var men := squad.filter(func(p: Player) -> bool: return p.side == _hero.side and p.slot > 0 and p != _hero and s[HEAD + squad.find(p) * PERSON] > 0.5)
	men.sort_custom(func(a: Player, b: Player) -> bool: return flat(a.position - _hero.position).length() < flat(b.position - _hero.position).length())
	var back := -_shot; var left := back.cross(Vector3.UP)
	for k in mini(3, men.size()):
		var p: Player = men[k]; p.position = flat(_hero.position) + left * SPOTS[k].x * 1.8 + back * (4.0 + 1.0 * k); p.turn_to(-back, 1.0); p.visible = true; _joy.append(p)
func _join(dt: float) -> void:
	if _joy.is_empty():
		if _shot != Vector3.ZERO and _reset < 4.0: _gather() # by then he has turned to where he will stay
		return
	var front := _shot; var left := (-front).cross(Vector3.UP)
	for k in _joy.size():
		var p := _joy[k]; var way: Vector3 = flat(_hero.position) + left * SPOTS[k].x - front * SPOTS[k].y - flat(p.position)
		if p.cheering or way.length() < 0.7: p.cheer(true, ["cheer_arms", "cheer", "cheer_leap"][k])
		p.move(way.normalized() * clampf(way.length() * 2.6, 1.0, 6.0 - 0.4 * k), dt)
		if p.cheering: p.turn_to(front, 1.0 - exp(-5.0 * dt))
func _close_up(on: bool) -> void: ## long-lens shot of the scorer, background out of focus
	_hero_on = on; hud.visible = not on
	if _lens == null: _lens = stage.lens(cam, 4.2)
	_lens.visible = on
	_combed = null
	if _hero: _hero.groom(on); _hero.cheer(on)
	if on: _clear(4.0)
	else:
		for p in _joy: p.cheer(false)
		_joy.clear()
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

## A sideways flick on Dash: two step-overs, and he goes past on the side the thumb went. Running straight that way, he goes round the nearest man.
var tricks := 0
func over_way(flick: Vector2) -> int:
	var f := -cam.global_basis.z; f.y = 0; f = f.normalized(); var to := Vector3(-f.z, 0, f.x) * flick.x - f * flick.y
	var left := Vector3(me.facing.z, 0, -me.facing.x); var side := to.normalized().dot(left)
	if absf(side) < 0.35:
		var near: Player = null
		for p: Player in squad:
			if p.side != me.side and (near == null or p.position.distance_to(me.position) < near.position.distance_to(me.position)): near = p
		side = -(near.position - me.position).dot(left) if near else 1.0
	return OVER_RIGHT if side >= 0.0 else OVER_LEFT

## Kicks are made when the button is let go: how long it was held is the weight, a flick upwards lofts it. The engine keeps a kick asked for
## before the ball arrives and plays it first time. Without the ball the buttons act at once.
func _press(slot: String) -> void:
	if hud.attacking: return
	if Fixture.only >= 0 and slot == "far": return
	if Fixture.only == 0:
		if slot == "west": _tap[DIVE] = 0.02
		return
	if slot == "far": _tap[SWITCH] = 0.05
	elif slot == "west": _tap[SLIDE] = 0.40

var _shout := 0.0
func calling() -> bool: return Fixture.only >= 0 and hud.attacking and set_piece == "" and owner_of_ball != null and owner_of_ball != me and owner_of_ball.side == 0
func _release(slot: String, power: float, flick := Vector2.ZERO) -> void:
	if calling() and slot != "east": _tap[CALL] = 0.05; _shout = 0.9; return
	var up := flick.y < -0.5
	if slot == "east" and up and hud.attacking: _tap[FLICK] = 0.05
	elif slot == "east" and hud.attacking and flick != Vector2.ZERO and flick.y < 0.7: _tap[over_way(flick)] = 0.05; tricks += 1
	if slot == "east" or _reset > 0.0: return
	if not hud.attacking:
		if up and slot == "south": _tap[TEAM_PRESS] = 3.5
		return
	if slot == "west" or set_piece == "penalty": core.kick(SHOOT, power)
	elif up or slot == "far" or slot == "north" and set_piece in ["corner", "goalkick"] or slot == "west" and set_piece == "goalkick": core.kick(LOFT, power)
	else: core.kick(PASS if slot == "south" or set_piece == "throw" else THROUGH, power)

func _thumbs(dt: float) -> void:
	var go := wish(); var bits := 0
	if hud.held("east"): bits |= SPRINT
	if Fixture.only == 0: # off his line, but never up the pitch after the ball
		if not hud.attacking and hud.held("south") and sim.pos.x < -28.0 and flat(sim.pos - me.position).length() < 24.0: bits |= PRESS
	elif not hud.attacking and hud.held("south"): bits |= PRESS
	if not hud.attacking and hud.held("north") and Fixture.only < 0: bits |= KEEPER
	if go.length() > 0.05 and go.length() < 0.55 and not hud.held("east"): bits |= CLOSE
	for b: int in _tap.keys():
		bits |= b; _tap[b] -= dt
		if _tap[b] <= 0.0: _tap.erase(b)
	if bits & SLIDE: # the engine listens to one defensive button at a time: let go of Press first
		bits &= ~(PRESS | TEAM_PRESS)
		if _tap.get(SLIDE, 0.0) > 0.35: bits &= ~SLIDE
	if facing_penalty(): var d := dive(); core.input(-1.0 if d.y > 0 else 0.0, float(d.x) * 0.9, 0) # to his side, high or low (see Decide in the engine)
	elif taking_penalty(): core.input(1.0, -hud.stick.x, 0)
	else: core.input(go.x, -go.z, bits)
	_waited = _waited + dt if s[10] > 0.5 and owner_of_ball == me and hud.power <= 0.0 else 0.0
	if _waited > (3.0 if set_piece == "kickoff" else 7.0): _waited = 0.0; core.kick(LOFT if set_piece in ["corner", "goalkick"] else SHOOT if set_piece == "penalty" else PASS, 0.45) # a sleepy thumb does not stop the match

## The other side has a penalty: you are the keeper until the ball is away. The camera stands behind the taker, so left on the stick is left on the screen.
var _pen_left := 0.0
var _pen_side := 1
func at_penalty() -> bool: return _pen_left > 0.0 and not replaying() and (_reset <= 0.0 or log.period == 4)
func facing_penalty() -> bool: return at_penalty() and _pen_side == 1
func taking_penalty() -> bool: return set_piece == "penalty" and at_penalty() and _pen_side == 0
## Where our penalty is meant to go, in the goal mouth: the stick is the side, the time the button is held the height.
func pen_aim() -> Vector3: return Vector3(52.5, 0.15 + 2.15 * pow(clampf(maxf(hud.power, 0.1), 0.0, 1.0), 1.4), 34.0 + clampf(hud.stick.x, -1.0, 1.0) * 3.35)
func dive() -> Vector2i: return Vector2i(0 if absf(hud.stick.x) < 0.35 else int(signf(hud.stick.x)), 1 if hud.stick.y < -0.38 else -1)

# ---- each picture
func _physics_process(dt: float) -> void:
	_banner_left -= dt
	if _banner_left <= 0.0: banner = ""
	if log.pause != "":
		if _over > 0.0:
			_over -= dt
			if _over <= 0.0: report.open("report")
		elif demo: log.go_on()
		return
	if log.period == 4: _duel(dt)
	if replaying(): _replay(dt); return
	if set_piece == "penalty": _pen_side = int(s[12]); _pen_left = 2.4 if log.period == 4 else 1.4
	else: _pen_left = maxf(_pen_left - dt, 0.0)
	_thumbs(dt); core.run(dt); s = core.read(); _record(); _due_ += dt; _listen(); _mood_of_crowd(dt); _shot_age += dt
	if not thrifty: _draw(); 
	if _reset > 0.0:
		_reset -= dt
		if _reset < 5.2 and not _hero_on and _hero: _close_up(true)
		if _reset <= 0.0:
			_close_up(false)
			if _goal_at > 0: show_replay(_goal_at - 190, _goal_at + 48)

## The match runs sixty times a second whatever the phone manages; the bodies are posed once for each picture it really shows.
var _due_ := 0.0
var _even := false
func _draw() -> void:
	if _due_ > 0.0: var dt := _due_; _due_ = 0.0; _even = not _even; _show(dt)

## Puts everyone and the ball where the engine has them.
func _show(dt: float) -> void:
	var was := sim.pos; sim.pos = Vector3(s[1], maxf(s[3], RADIUS), 34.0 - s[2]); sim.vel = Vector3(s[4], s[6], -s[5]); var moved := flat(sim.pos - was); clock = s[19]
	if moved.length() > 0.001 and moved.length() < 1.2: sim.rot = (Quaternion(Vector3.UP.cross(moved).normalized(), moved.length() / RADIUS) * sim.rot).normalized()
	owner_of_ball = null; _last = clampi(int(s[17]), 0, 1); set_piece = PIECES[clampi(int(s[11]) - 0, 0, 6)] if s[9] < 0.5 or s[10] > 0.5 else ""
	for i in 22:
		var at := HEAD + i * PERSON; var p := squad[i]
		if p in _joy: continue
		p.visible = s[at] > 0.5 and (p.visible or not _hero_on)
		if s[at + 9] > 0.5: me = p
		if s[at + 10] > 0.5: owner_of_ball = p
		p.stamina = s[at + 12]; p.resting = s[9] < 0.5; p.alert = clampf(1.15 - flat(p.position - sim.pos).length() / 26.0, 0.0, 1.0); p.thrower = set_piece == "throw" and s[at + 10] > 1.5
		p.down_ = lerpf(p.down_, 1.0 if _reset > 0.0 and _hero != null and p.side != _hero.side and log.period < 4 else 0.0, 1.0 - exp(-3.0 * dt))
		p.later = thrifty and _busy_ and (i % 2 == 0) == _even and p != me and flat(p.position - sim.pos).length() > 5.0; p.follow(s, at, dt, sim.pos)
		if thrifty and dt > 0.0: p.seen = cam.is_position_in_frustum(p.position + Vector3(0, 0.9, 0)) or p == me or p == owner_of_ball or p.holding or flat(p.position - _look_at).length() < 12.0
	if _hero_on and _hero: _clear(4.0); _join(dt)
	for i in 3:
		var at := HEAD + (22 + i) * PERSON; var p := officials[i]; p.visible = s[at] > 0.5 and not _hero_on; p.resting = false; p.alert = 0.2; p.follow(s, at, dt, sim.pos)
	var shown := int(s[15]) if int(s[HEAD + 22 * PERSON + 5]) == Act.SPECIAL else 0; card.visible = shown > 1; whistle.visible = shown < 2; _signals(dt)
	if shown > 1: (card.material_override as StandardMaterial3D).albedo_color = Color(0.98, 0.84, 0.05) if shown == 2 else Color(0.86, 0.05, 0.06)
	_room(dt)
	if me == null: me = squad[9]
	ring.position = me.position + Vector3(0, 0.017, 0); ring.visible = view != "Close" and not _hero_on and not replaying(); screens.show_now(self); crew.watch(sim.pos, dt, cam, _step_down > 0)
	var hands := false
	for p in squad: # a ball that is held is drawn between his palms, and leaves from there
		if p.holding and p._hug > 0.0 and p.seen and p.grip.distance_to(sim.pos) < (1.2 if not p.thrower else 2.0): _carry = p.grip - sim.pos if dt <= 0.0 else _carry.lerp(p.grip - sim.pos, clampf(p._hug * p._hug, 0.0, 1.0)); hands = true
	if not hands: _carry = _carry.move_toward(Vector3.ZERO, dt * 2.5) if _carry.length() < 1.2 else Vector3.ZERO
	var ours := int(s[12]) == 0
	if s[10] > 0.5 and ours and owner_of_ball == null and flat(me.position - sim.pos).length() < 3.5: owner_of_ball = me # he stands over it (a penalty taker three metres back), waiting for you
	var now_ := ours if set_piece != "" else owner_of_ball.side == 0 if owner_of_ball else _last == 0 and Fixture.only != 0 # the buttons change their meaning only once the ball is really won, and never under a thumb
	_turned = _turned + dt if now_ != hud.attacking else 0.0
	if _turned > (0.05 if set_piece != "" else 0.30) and hud.busy() == false or _turned > 1.2: hud.attacking = now_; _turned = 0.0
	var inside := absf(sim.pos.z - 34.0) < 3.66 and sim.pos.y < 2.44
	if absf(sim.pos.x) < 52.4 or absf(sim.pos.x) > 60.0: _netted = 0.0
	elif absf(was.x) <= 52.5 and inside: _netted = signf(sim.pos.x)
	if _netted != 0.0: # a goal stays in the net, however hard it was hit
		sim.pos = Vector3(clampf(absf(sim.pos.x), 0.0, 54.3 - 0.35 * clampf(sim.pos.y, 0.0, 2.3)) * _netted, minf(sim.pos.y, 2.3), clampf(sim.pos.z, 30.45, 37.55))
	if absf(sim.pos.x) > 57.4 or absf(sim.pos.z - 34.0) > 38.4: # past the advertising boards it is the crowd's
		ball.visible = sim.pos.y < 1.0; sim.pos = Vector3(clampf(sim.pos.x, -57.4, 57.4), RADIUS, clampf(sim.pos.z, -4.4, 72.4))
	else: ball.visible = true
	if moved.length() > 3.0 and dt > 0.0 and not _hero_on: _look_at = flat(sim.pos); _camera(1.0) # a set piece is a cut, as on television

## The referee lifts his whistle to blow it; the assistant on that side raises his flag when the ball has gone out.
func _signals(dt: float) -> void:
	_blow += dt; var g: Vector3 = Gear.grip() * Vector3(0.004, 0.050, 0); officials[0].to_lips(smoothstep(0.0, 0.16, _blow) * (1.0 - smoothstep(0.75, 1.15, _blow)) if not card.visible else 0.0, g)
	if _shout > 0.0: _shout -= dt; me.raise_card(sin(clampf(_shout / 0.9, 0.0, 1.0) * PI)) # his arm goes up
	_shown = move_toward(_shown, 1.0 if card.visible else 0.0, dt / 0.5); officials[0].raise_card(smoothstep(0.0, 1.0, _shown))
	if set_piece == "throw" or set_piece == "corner": _up = 2.0 if _was_piece != set_piece else _up
	_was_piece = set_piece; _up -= dt; var who := officials[1] if absf(officials[1].position.x - sim.pos.x) + absf(officials[1].position.z - sim.pos.z) < absf(officials[2].position.x - sim.pos.x) + absf(officials[2].position.z - sim.pos.z) else officials[2]
	var w := smoothstep(0.0, 0.3, _up) * (1.0 - smoothstep(1.7, 2.0, _up))
	for i in 2: officials[1 + i].carry_flag(w if who == officials[1 + i] else 0.0); Gear.hang(cloths[i], officials[1 + i].facing)
	# foam at a free kick within range of goal
	if set_piece == "free" and _foam_for != "free" and owner_side() >= 0:
		if _foam: _foam.queue_free(); _foam = null
		var goal := goal_of(int(s[12]))
		if flat(goal - sim.pos).length() < 32.0: _foam = Gear.foam(sim.pos, goal); add_child(_foam); _foam_age = 0.0
	_foam_for = set_piece
	if _foam:
		_foam_age += dt; var m: ShaderMaterial = _foam.material_override; m.set_shader_parameter("drawn", _foam_age / 1.5); m.set_shader_parameter("gone", maxf(_foam_age - 14.0, 0.0) * 0.05)
		if _foam_age > 34.0: _foam.queue_free(); _foam = null
func owner_side() -> int: return int(s[12])
var cloths: Array[Node3D] = []
var _blow := 9.0
var _shown := 0.0
var _up := 0.0
var _was_piece := ""
var _foam: MeshInstance3D
var _foam_age := 0.0
var _foam_for := ""

## ---- replay: the last seconds are kept as the engine told them, and shown again slowly from another place
const TAPE := 330
var _tape: Array[PackedFloat32Array] = []
var _play := -1.0
var _end := 0.0
var _goal_at := -1
var _tag := PanelContainer.new()
func replaying() -> bool: return _play >= 0.0

func _record() -> void:
	if _reset > 0.0 and _reset < 5.3: return
	_tape.append(s)
	if _tape.size() > TAPE: _tape.pop_front(); _goal_at = maxi(_goal_at - 1, -1)

func show_replay(from: int, to: int) -> void:
	if _tape.size() < 30: return
	_play = maxf(from, 0.0); _end = minf(to, _tape.size() - 2.0); hud.visible = false; _tag.visible = true; ring.visible = false; s = _tape[int(_play)]; _show(0.0); _look_at = flat(sim.pos); _side = signf(_tape[_goal_at if _goal_at > 0 and _goal_at < _tape.size() else int(_end)][1] + 0.01); _camera(1.0)
var _side := 1.0

func _replay(dt: float) -> void:
	var was := int(_play); _play += dt * 60.0 * 0.5
	if _play >= _end: _stop_replay(); return
	var a := _tape[int(_play)]; var b := _tape[int(_play) + 1]; var k := _play - floorf(_play); s = a.duplicate()
	for i in range(1, 7): s[i] = lerpf(a[i], b[i], k)
	for i in 25:
		var o := HEAD + i * PERSON
		if absf(a[o + 1] - b[o + 1]) + absf(a[o + 2] - b[o + 2]) > 0.8: continue
		for j in range(1, 5): s[o + j] = lerpf(a[o + j], b[o + j], k)
		if a[o + 5] <= 1.0 or a[o + 5] != b[o + 5]: continue
		for j in range(13, 100): s[o + j] = lerpf(a[o + j], b[o + j], k)
		for j in 21:
			var q := o + 16 + j * 4; var x := Quaternion(a[q], a[q + 1], a[q + 2], a[q + 3]); var y := Quaternion(b[q], b[q + 1], b[q + 2], b[q + 3]); var z := x.slerp(y, k); s[q] = z.x; s[q + 1] = z.y; s[q + 2] = z.z; s[q + 3] = z.w
	_show(dt * 0.5)
	if was < _goal_at and int(_play) >= _goal_at: _bulge()

func _stop_replay() -> void:
	_play = -1.0; _tape.clear(); _goal_at = -1; _tag.visible = false; hud.visible = true; s = core.read(); _show(0.0); _look_at = flat(sim.pos); _camera(1.0)

func _bulge() -> void: ## the net takes the ball
	var net: ShaderMaterial = stage.nets[int(sim.pos.x > 0) ^ int(flipped)].material_override; var punch := clampf(absf(sim.vel.x) / 22.0, 0.15, 1); var z := (sim.pos.z - 34.0) * (-1.0 if flipped else 1.0)
	net.set_shader_parameter("hit", Vector4(0, sim.pos.y, z, punch)); create_tween().tween_property(net, "shader_parameter/hit", Vector4(0, sim.pos.y, z, 0), 0.7)

func _input(e: InputEvent) -> void: # a tap ends the replay
	if replaying() and (e is InputEventScreenTouch and e.pressed or e is InputEventMouseButton and e.pressed): _stop_replay(); get_viewport().set_input_as_handled()

## Nobody stands inside anybody else, or inside a goalpost. The engine lets men overlap; here each is moved aside by what is missing.
const BODY := 0.60                ## metres between two men's middles when they stand shoulder to shoulder
const POST := 0.30                ## and between a man's trunk and the middle of a post
func _apart(a: Player, at: Vector3, b: Player, bt: Vector3) -> Vector3:
	var need := BODY; var d := flat(at - bt)
	if a.low() or b.low(): # a man on the ground is as long as he is tall: keep off his trunk, not off his feet
		var l := a if a.low() else b; var o := b if l == a else a; var lt := at if l == a else bt; var ot := bt if l == a else at
		var from := lt + flat(l.bone("hips") - l.position); var to := lt + flat(l.bone("head") - l.position)
		d = flat(ot - Geometry3D.get_closest_point_to_segment(ot, from, to)) * (-1.0 if l == a else 1.0); need = 0.42
		if o.low(): need = 0.34
	var gap := d.length()
	if gap >= need: return Vector3.ZERO
	return (d / gap if gap > 0.02 else a.facing.cross(Vector3.UP)) * (need - gap)
func _room(dt: float) -> void:
	var all := squad + officials; var n := all.size(); var push: Array[Vector3] = []; push.resize(n); push.fill(Vector3.ZERO)
	for turn in 2: # twice, so that making room for one man does not end inside another
		for i in n:
			var a: Player = all[i]
			for j in range(i + 1, n):
				var b: Player = all[j]
				if absf(a.position.x - b.position.x) > 2.4 or absf(a.position.z - b.position.z) > 2.4: continue
				var away := _apart(a, a.position + push[i], b, b.position + push[j])
				if away == Vector3.ZERO: continue
				var fa := 0.0 if a == owner_of_ball or a.low() else 0.15 if a._did > 1 else 1.0; var fb := 0.0 if b == owner_of_ball or b.low() else 0.15 if b._did > 1 else 1.0
				if fa + fb <= 0.0: fa = 1.0; fb = 1.0
				push[i] += away * fa / (fa + fb); push[j] -= away * fb / (fa + fb)
	for i in n:
		var p: Player = all[i]; push[i] += _posts(p, push[i]); p.aside = p.aside.move_toward(p.aside.lerp(push[i], 1.0 - exp(-22.0 * dt)), 4.0 * dt) if dt > 0.0 else push[i]; p.position += p.aside
	_press_nets(dt)
## In front of the post, as a keeper dives, never through it. The net gives where he leans on it, and holds him.
const REACH := 0.28                ## how far the net gives before it stops a man
var _pressed: Array = []           ## this picture: goal, where, which way, how deep
func _posts(p: Player, moved: Vector3) -> Vector3:
	if absf(p.position.x) < 49.5 or absf(p.position.z - 34.0) > 6.5: return Vector3.ZERO
	var e := signf(p.position.x); var out := 0.0; var back := Vector3.ZERO; var trunk := _in_goal(p.bone("chest") + moved, e); var within: bool = absf(trunk.z) < 3.7 and trunk.x < stage.net_back(trunk.y)
	for part: String in ["hips", "chest", "head", "hand_L", "hand_R", "loarm_L", "loarm_R", "foot_L", "foot_R"]:
		var big := part in ["hips", "chest"]; var at := _in_goal(p.bone(part) + moved, e); var room := POST if big else 0.20 if part == "head" else 0.13
		if at.y > 2.5: continue
		if part.begins_with("hand"): at += (at - _in_goal(p.bone(part.replace("hand", "loarm")) + moved, e)).normalized() * 0.12 # to the fingers
		var gap := absf(absf(at.z) - 3.72)
		if gap < room and absf(at.x) < room: out = maxf(out, at.x + sqrt(room * room - gap * gap))
		# the net: the side of it he is on is the side all of him stays on
		var thick := 0.17 if big else 0.13 if part == "head" else 0.06; var deep: float = stage.net_back(at.y); var s_ := signf(at.z); var push := 0.0; var way := Vector3.ZERO; var where := at
		if within:
			if at.x > 0.0 and absf(at.z) + thick > 3.66: push = absf(at.z) + thick - 3.66; way = Vector3(0, 0, s_); where.z = 3.7 * s_
			if at.x + thick - deep + 0.06 > push: push = at.x + thick - deep + 0.06; way = Vector3(1, 0, 0); where.x = deep
		elif at.x > 0.0 and absf(at.z) < 3.72 + thick and at.x < deep + thick:
			var a := 3.72 + thick - absf(at.z); var b: float = deep + thick - at.x
			if a < b: push = a; way = Vector3(0, 0, -s_); where.z = 3.7 * s_
			else: push = b; way = Vector3(-1, 0, 0); where.x = deep
		if push <= 0.0: continue
		_pressed.append([e, where, way, minf(push, 0.5)]); var over := push - (0.10 if big else REACH)
		if over > 0.0:
			var home := -way * over; back = Vector3(home.x if absf(home.x) > absf(back.x) else back.x, 0, home.z if absf(home.z) > absf(back.z) else back.z)
	for q: Array in [["uparm_L", "loarm_L"], ["loarm_L", "hand_L"], ["uparm_R", "loarm_R"], ["loarm_R", "hand_R"], ["thigh_L", "shin_L"], ["shin_L", "foot_L"], ["thigh_R", "shin_R"], ["shin_R", "foot_R"]]: # the length of the limb, not only its ends
		var a := _in_goal(p.bone(q[0]) + moved, e); var b := _in_goal(p.bone(q[1]) + moved, e); var ap := Vector2(a.x, absf(a.z) - 3.72); var ab := Vector2(b.x, absf(b.z) - 3.72) - ap
		var t := clampf(-ap.dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0); var c := ap + ab * t
		if lerpf(a.y, b.y, t) < 2.5 and c.length() < 0.12: out = maxf(out, c.x + sqrt(0.0144 - c.y * c.y))
	return Vector3(e * (back.x - out), 0, back.z)
func _in_goal(at: Vector3, e: float) -> Vector3: return Vector3(at.x * e - 52.5, at.y, at.z - 34.0)
func _press_nets(dt: float) -> void: ## tell both nets who is leaning on them; let go, they swing back
	for k in 2:
		var mine := _pressed.filter(func(q: Array) -> bool: return (q[0] > 0.0) == (k == 1)); mine.sort_custom(func(x: Array, y: Array) -> bool: return x[3] > y[3])
		for old: Array in _held[k]:
			if mine.size() < 6 and old[3] > 0.01 and not mine.any(func(q: Array) -> bool: return (q[1] as Vector3).distance_to(old[1]) < 0.4): mine.append([old[0], old[1], old[2], old[3] * exp(-9.0 * dt)])
		if mine.is_empty() and (_held[k] as Array).is_empty(): continue
		_held[k] = mine.slice(0, 6); var touch := PackedVector4Array(); var way := PackedVector3Array()
		for i in 6:
			if i < _held[k].size():
				var q: Array = _held[k][i]; var e := -1.0 if flipped else 1.0; touch.append(Vector4(q[1].x, q[1].y, q[1].z * e, q[3])); way.append(Vector3(q[2].x, q[2].y, q[2].z * e))
			else:
				touch.append(Vector4.ZERO); way.append(Vector3.ZERO)
		var net: ShaderMaterial = stage.nets[k ^ int(flipped)].material_override; net.set_shader_parameter("touch", touch); net.set_shader_parameter("way", way)
	_pressed.clear()
var _held: Array = [[], []]

## Boots on the ball, the whistle, the crowd and the scoreboard, all read from what the engine did.
func _listen() -> void:
	for i in 22:
		var at := HEAD + i * PERSON; var act := int(s[at + 5]); var frame := int(s[at + 6]); var hit := int(s[at + 8]); var old: Array = _before[i]
		if hit >= 0 and act > Act.MOVE and frame >= hit and (old[0] != int(s[at + 13]) or old[1] < hit or frame < old[1]):
			if squad[i] != _touched: _helper = _touched; _pass_ends(squad[i]); _touched = squad[i]
			if act in [Act.PASSED, Act.LONG, Act.HIGH]: log.n.passes[i / 11] += 1; _passing = squad[i]
			if act == Act.SHOT and log.period < 4: log.n.shots[i / 11] += 1; _aim_at = 4; _aim_by = i / 11
			_toucher[i / 11] = squad[i]; _alone = squad[i] if _fresh or _alone == squad[i] else null; _fresh = false
			if act == Act.SHOT: play("kick"); _shot_age = 0.0
			elif act in [Act.LONG, Act.HIGH]: play("kick", -3.0)
			elif act in [Act.PASSED, Act.HEADER, Act.DEFLECT]: play("pass")
			elif act in [Act.CONTROL, Act.TRAP, Act.BLOCK]: play("touch")
		_before[i] = [int(s[at + 13]), frame]
	for side in 2:
		if int(s[7 + side]) - _extra[side] > score[side]:
			if log.period == 4: score_pens(side); continue
			score[side] = int(s[7 + side]) - _extra[side]; _hero = _toucher[side] if _toucher[side] else nearest(side, sim.pos); _reset = 6.15; play("roar", 0.0 if side == 0 else -8.0); var own_: bool = _toucher[side] == null or _last != side; var by: Player = _toucher[1 - side] if own_ and _toucher[1 - side] else _hero; log.goal(side, by.man.name, own_ and by.side != side, _helper.man.name if _helper and not (own_ and by.side != side) and _helper.side == side and _helper != by else ""); _say("GOAL", "%s  %s" % [by.pname, log.stamp()], side)
			_bulge(); _goal_at = _tape.size() - 1
	var piece := int(s[11]) if s[9] < 0.5 else 0
	if piece > 0 and piece != _piece and log.period < 4: _changes()
	if piece > 0 and piece != _piece and _reset <= 0.0 and log.pause == "":
		var kind: String = PIECES[clampi(piece, 0, 6)]
		if kind in ["free", "penalty"]: play("whistle")
		if kind == "goalkick" and _shot_age < 4.0: play("ooh", 3.0)
		if kind == "corner": log.n.corners[clampi(int(s[12]), 0, 1)] += 1
		if log.period == 4: pass # a shoot-out has no free kicks
		elif kind == "free" and int(s[15]) == 0 and _alone != null and _alone.side == 1 - clampi(int(s[12]), 0, 1): _say("PLAYED TWICE", Fixture.surname(_alone.man.name), clampi(int(s[12]), 0, 1), 2.4)
		elif kind == "free" and int(s[16]) >= 0 and _offside(): log.n.offsides[1 - clampi(int(s[12]), 0, 1)] += 1; _say("OFFSIDE", CLUBS[1 - clampi(int(s[12]), 0, 1)], clampi(int(s[12]), 0, 1), 2.4)
		elif kind in ["free", "penalty"] and log.period < 4: log.n.fouls[1 - clampi(int(s[12]), 0, 1)] += 1; _say(TITLES[kind], CLUBS[clampi(int(s[12]), 0, 1)], clampi(int(s[12]), 0, 1), 2.4)
		elif log.period < 4 and TITLES.has(kind): _say(TITLES[kind], CLUBS[clampi(int(s[12]), 0, 1)], clampi(int(s[12]), 0, 1), 2.2)
	_piece = piece
	if piece > 0: _fresh = true
	if _whistle > 0.0:
		_whistle -= 1.0 / 60.0
		if _whistle <= 0.0: play("whistle")
	log.tick(1.0 / 60.0)
	if _aim_at > 0:
		_aim_at -= 1
		if _aim_at == 0: _aimed(_aim_by)
	if log.pause != "" and _over <= 0.0: _over = 0.01 if demo else 1.6; _say(log.pause, "%s %d  %d %s" % [CLUBS[Fixture.host], score[Fixture.host], score[1 - Fixture.host], CLUBS[1 - Fixture.host]], 0, 9.0)
var _piece := 0
var _fresh := false             ## the ball has been put down and nobody has played it yet
var _alone: Player             ## the only man to have played it since: he may not touch it twice (Laws 13 to 17)
var _netted := 0.0
var _waited := 0.0

func _changes() -> void: ## the ball is out: men waiting at the line may come on
	log.stoppage()
	for q: Array in report.asked: if log.change(Fixture.human, q[0], q[1]): _say("SUBSTITUTION", squad[Fixture.human * 11 + q[0]].pname, Fixture.human, 3.0)
	report.asked.clear()

## ---- who gave the ball to whom
var _touched: Player
var _helper: Player
var _passing: Player
var _turned := 0.0
var _extra := [0, 0]           ## goals of the shoot-out, which are no part of the score
func _pass_ends(p: Player) -> void:
	if _passing and _passing != p and _passing.side == p.side: log.n.reached[p.side] += 1
	_passing = null
var _aim_at := 0               ## pictures left until a shot has shown where it is going
var _aim_by := 0
func _aimed(side: int) -> void: ## on its way between the posts?
	var v := sim.vel; var x := 52.5 * fwd(side) - sim.pos.x
	if absf(v.x) < 1.0 or x / v.x < 0.0 or x / v.x > 3.0: return
	var t := x / v.x; var y := sim.pos.y + v.y * t - 4.9 * t * t
	if absf(sim.pos.z + v.z * t - 34.0) < 3.8 and y < 2.6: log.n.target[side] += 1
func _offside() -> bool: return int(s[15]) == 0 and _toucher[1 - clampi(int(s[12]), 0, 1)] != null

func turn_round(on: bool) -> void:
	flipped = on; var t := Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, 68)) if on else Transform3D()
	for n: Node3D in [stage, crew, posts, screens]: n.transform = t
	stage.turned(on); _shadows(); s = core.read(); _show(0.0); _look_at = flat(sim.pos); _camera(1.0)

func bring_on(side: int, slot: int) -> void:
	var i := side * 11 + slot; var old := squad[i]; var p := Player.new(); add_child(p); _dress_man(p, side, slot); p.light_from(stage.shadow_dirs()); p.position = old.position; p.turn_to(old.facing, 1.0); squad[i] = p
	if me == old: me = p
	if owner_of_ball == old: owner_of_ball = p
	if _touched == old: _touched = null
	if _helper == old: _helper = null
	if _passing == old: _passing = null
	if _behind == old: _behind = null
	for k in 2: if _toucher[k] == old: _toucher[k] = null
	if _combed == old: _combed = null
	old.queue_free(); _tape.clear(); _goal_at = -1

## Joined on the way: the first hour has been played on paper, your man stands on the touchline and the fourth official holds up his number.
func _come_on(f: Dictionary) -> void:
	log.period = 1; log.began = clock - (float(f.minute) - 45.0) * 60.0; log.goals = (f.goals as Array).duplicate(true); log.changes[0] = [[f.out, f.on, "%d'" % int(f.minute)]]; log.off[f.out] = true; log.windows[0] = 1
	for k in 2: score[k] = int(f.score[k]); _extra[k] = int(s[7 + k]) - score[k]
	turn_round(true); core.piece(5, 0, -4.0, 34.0, 2.0); _say("SUBSTITUTION", "%s for %s" % [Fixture.surname(f.on), Fixture.surname(f.out)], 0, 4.0)
## Nobody walks away from a career match and plays it again. A coach who takes his team off loses three-nil or by more; a player who comes off reads the rest in the paper.
func _leave() -> void:
	if Fixture.kind == "career" and not log.over:
		get_tree().paused = false; var pens: Array = []
		if Fixture.only < 0:
			if score[0] - score[1] > -3: score = [0, 3]; log.goals = []
		else:
			var left := maxf(0.0, 90.0 - log.at() / 60.0) if log.period < 2 else 0.0
			for k in 2:
				for j in preload("res://scripts/world.gd")._poisson(1.36 * left / 90.0): score[k] += 1; log.goals.append([k, (Fixture.sides[k].men[randi_range(7, 10)] as Dictionary).name, "%d'" % randi_range(90 - int(left), 90), false, ""])
		if Fixture.must_win and log.level(): pens = [0, 1] if Fixture.only < 0 or randf() < 0.5 else [4, 3]
		log.over = true; finish()
		if not pens.is_empty(): Fixture.result.pens = pens
		return
	Fixture.result = {}; get_tree().paused = false; get_tree().change_scene_to_file(Fixture.home)
func finish() -> void:
	var won := -1 if score[0] == score[1] else 0 if score[0] > score[1] else 1
	if not log.kicks.is_empty(): won = log.settled()
	Fixture.result = {score = score.duplicate(), goals = log.goals, cards = log.cards, changes = log.changes, n = log.n, winner = won, pens = [log.tally(0), log.tally(1)] if not log.kicks.is_empty() else [], share = log.share(0), minutes = log.period}
	if Fixture.home != "": get_tree().change_scene_to_file(Fixture.home)
	else:
		if flipped: turn_round(false)
		new_match()

## ---- the shoot-out. One goal is used: the ground turns, not the penalty spot.
var _next := 0.0
var _struck := false
var _order := [[], []]
func shoot_out() -> void:
	for side in 2:
		_extra[side] = int(s[7 + side]) - score[side]; var a := []
		for i in range(1, 11):
			if s[HEAD + (side * 11 + i) * PERSON] > 0.5: a.append([-squad[side * 11 + i].can.shooting, i])
		a.sort(); _order[side] = a.map(func(q: Array) -> int: return q[1])
	_kick_for = randi() % 2; _next = 0.6; _struck = false; _open_kick = false
var _kick_for := 0
var _open_kick := false
func score_pens(side: int) -> void:
	_extra[side] += 1
	if _open_kick: _settle(true)
func _settle(in_: bool, saved := false) -> void:
	_open_kick = false; log.kicks.append([_kick_for, squad[_kick_for * 11 + _slot_of].man.name, in_]); play("roar" if in_ else "ooh", 0.0); _say("SCORED" if in_ else "SAVED" if saved else "MISSED", "%d - %d" % [log.tally(0), log.tally(1)], _kick_for, 2.6); _kick_for = 1 - _kick_for; _next = 2.8
var _slot_of := 1
var _since_kick := 0.0
func _duel(dt: float) -> void:
	if _next > 0.0:
		_next -= dt
		if _next > 0.0: return
		if log.settled() >= 0: log.over = true; log.pause = "AFTER PENALTIES"; return
		_slot_of = _order[_kick_for][log.taken(_kick_for) % (_order[_kick_for] as Array).size()]; turn_round(_kick_for == 1); core.piece(6, _kick_for, 41.5 * fwd(_kick_for), 0.0, 100.0 * _slot_of + 1.4); _open_kick = true; _struck = false; _since_kick = 0.0
		return
	if not _open_kick: return
	if absf(sim.vel.x) > 6.0 and set_piece == "" and not _struck: _struck = true; _hands = false; _flight = Vector3.ZERO
	if _struck:
		if _flight.length() > 6.0 and (sim.vel.normalized().dot(_flight.normalized()) < 0.93 or sim.vel.length() < _flight.length() * 0.7) and flat(sim.pos).distance_to(flat(squad[(1 - _kick_for) * 11].bone("chest"))) < 2.6 and absf(absf(sim.pos.z - 34.0) - 3.66) > 0.32 and sim.pos.y < 2.3: _hands = true # turned away or stopped beside the keeper: that is a save, wherever it goes next
		_flight = sim.vel
		_since_kick += dt
		if absf(sim.pos.x) > 52.7 and _since_kick > 0.15 and (absf(sim.pos.z - 34.0) > 3.7 or sim.pos.y > 2.5) or _since_kick > 0.35 and sim.vel.x * fwd(_kick_for) < 0.5 or _since_kick > 3.0: _settle(false, _hands or squad[(1 - _kick_for) * 11].holding)
var _hands := false
var _flight := Vector3.ZERO

func _say(t: String, note: String, side: int, long := 4.0) -> void: banner = t; banner_note = note; banner_side = side; _banner_left = long

var _joy_ := 0.0
func _sync() -> void:
	var up := 1.0 if _reset > 0.0 and _hero != null and _hero.side == Fixture.host and log.period < 4 else 0.0; _joy_ = move_toward(_joy_, up, 0.03 if up > _joy_ else 0.004)
	if stage.fans: stage.fans.set_shader_parameter("joy", _joy_)
	var at := sim.pos + _carry; at.y = maxf(at.y, RADIUS); ball.position = at; ball.quaternion = sim.rot; stage.track_ball(sim.pos)
	for m in ball_shade: m.position = at
	stage.body_shade(cam.position.distance_to(_look_at))

func _process(dt: float) -> void:
	if thrifty and not replaying(): _draw()
	_sync(); _camera(1.0 - exp(-4.5 * dt)); _pace_check(dt)

var _combed: Player
func _comb(p: Player) -> void: ## strand hair for the one player seen close up
	if _combed: _combed.groom(false)
	_combed = p
	if p: p.groom(true)

var _cut := false
var _way := Vector3.RIGHT      ## the way the player camera looks
var _behind: Player
var _glide := 0.0
func _camera(k: float) -> void:
	if view != "Close" and _combed: _comb(null)
	(stage.sides.far as Node3D).visible = view != "Broadcast" or _hero_on or replaying(); var lawn := cam.position
	if _hero_on: # from the front quarter, a little below the eyes, easing in
		var e := _hero.eyes()
		for p in squad: # nobody walks through the shot
			var to := flat(p.position - _hero.position); var front := _shot if _shot != Vector3.ZERO else _hero.facing; var ahead := to.dot(front); p.visible = p == _hero or p in _joy or ahead < 0.6 and to.length() > 4.0 or ahead > 7.0 or absf(to.dot(front.cross(Vector3.UP))) > 2.6
		_look_at = _look_at.lerp(e, clampf(k * 2.0, 0, 1)); var f := flat(_hero.body.global_transform.basis * _hero.body.get_bone_global_pose(2).basis.z).normalized(); _shot = f if _shot == Vector3.ZERO else _shot.slerp(f, clampf(k * 0.6, 0.0, 1.0)).normalized(); f = _shot
		var in_ := Vector3(-signf(_hero.position.x), 0, 0) if absf(_hero.position.x + f.x * 4.0) > 50.5 else Vector3(0, 0, signf(34.0 - _hero.position.z)) if absf(_hero.position.z + f.z * 4.0 - 34.0) > 36.5 else Vector3.ZERO
		if in_ != Vector3.ZERO and f.dot(in_) < 0.35: f = (f - in_ * f.dot(in_) + in_ * 0.35).normalized() if f.dot(in_) > -0.9 else in_
		cam.position = _hero.position + Vector3(0, 1.55, 0) + f * 4.0 + f.cross(Vector3.UP) * 1.2; cam.position.x = clampf(cam.position.x, -51.5, 51.5); cam.look_at(_look_at + Vector3(0, lerpf(0.02, -0.10, smoothstep(2.2, 3.8, _reset)), 0)); cam.fov = lerpf(19.0, 12.5, smoothstep(2.2, 3.8, _reset)); stage.grow_blades(stage.to_local(cam.position), 0.0); return
	if replaying() and _goal_at > 0 and _play < _goal_at - 80: # how it came about: a camera on the touchline side runs along with the ball, close enough to see who does what
		_look_at = _look_at.lerp(sim.pos, clampf(k * 2.0, 0.0, 1.0)); cam.position = Vector3(clampf(_look_at.x - _side * 5.0, -50.0, 50.0), 2.9, minf(_look_at.z + 15.0, 72.5)); cam.look_at(_look_at + Vector3(0, 0.75, 0)); cam.fov = clampf(rad_to_deg(2.0 * atan(2.9 / cam.position.distance_to(_look_at))), 12.0, 40.0); stage.grow_blades(stage.to_local(cam.position), 0.0); _cut = true; return
	if replaying(): # low behind the corner of the box, as a pitch-side camera sees it
		if _cut: _cut = false; _look_at = sim.pos
		_look_at = _look_at.lerp(sim.pos, clampf(k * 1.6, 0.0, 1.0)); cam.position = Vector3(_side * 57.0, 2.6, 34.0 + 23.0); cam.look_at(_look_at + Vector3(0, 0.6, 0)); cam.fov = clampf(rad_to_deg(2.0 * atan(4.0 / cam.position.distance_to(_look_at))), 9.0, 40.0); stage.grow_blades(stage.to_local(cam.position), 0.0); return
	if at_penalty(): # behind the man who takes it, looking at the goal
		var e := -1.0 if _pen_side == 1 else 1.0; cam.position = Vector3(e * (52.5 - 11.0 - 7.5), 2.35, 34.0 - 0.9 * e); _look_at = flat(sim.pos); cam.look_at(Vector3(e * 52.5, 1.15, 34.0)); cam.fov = 34; stage.grow_blades(stage.to_local(cam.position), 5.0 if _step_down < 2 else 0.0); return
	match view:
		"Broadcast": # high side-on camera on the halfway side, following play
			var f := flat(sim.pos); f.x = clampf(f.x + (owner_of_ball.facing.x * 3.0 if owner_of_ball else 0.0) + (-5.0 * smoothstep(22.0, 38.0, -f.x) if flipped else 5.0 * smoothstep(22.0, 38.0, f.x)), -46.5 if flipped else -41.0, 41.0 if flipped else 46.5); f.x = clampf(f.x, -37.0, 37.0); f.z = clampf(f.z, 18.0 if flipped else 22.0, 46.0 if flipped else 50.0); _look_at = _look_at.lerp(f, k)
			var e := -1.0 if flipped else 1.0; cam.position = _look_at + Vector3(0, 22.0, 56.0 * e); cam.look_at(_look_at + Vector3(0, 0.4, e * lerpf(-3.0, -2.0, smoothstep(34.0, 54.0, 34.0 + (_look_at.z - 34.0) * e)))); cam.fov = 21.5 # a long lens from high up in the stand, as television and as as wide as television shows it: a man is a twelfth of the picture, and you see who is free; near the touchline it tips down, so play never hides under the radar
		"Close": # low tracking shot from the front quarter
			if _combed != me: _comb(me)
			_look_at = _look_at.lerp(me.position + Vector3(0, 1.0, 0), clampf(k * 2.5, 0, 1)); cam.position = _look_at + Vector3(3.4 * (1.0 if me.position.x < 45 else -1.0), -0.35, 4.4); cam.look_at(_look_at + Vector3(0, 0.05, 0)); cam.fov = 34; lawn = cam.position.lerp(_look_at, 0.72); lawn.y = 0.5
		"Player":
			var at := me.position; var ball_ := flat(sim.pos); var aim: Vector3
			if owner_side() == 0 and owner_of_ball == me or replaying(): # on the ball: up the pitch, leaning the way he runs
				var up := flat(goal_of(0) - at).normalized(); var run := flat(me.facing); aim = up + run * 0.55 if up.dot(run) > -0.2 else up
			elif Fixture.only == 0 and me.slot == 0: aim = Vector3.RIGHT.rotated(Vector3.UP, clampf(Vector3.RIGHT.signed_angle_to(ball_ - at, Vector3.UP), -0.95, 0.95)) if (ball_ - at).length() > 2.0 else _way # a goalkeeper sees the pitch from his own goal, never his goal from the pitch
			else: aim = ball_ - at if (ball_ - at).length() > 3.0 else _way # off the ball: he and the ball both in the picture
			aim = flat(aim).normalized() if aim.length() > 0.01 else _way; var step := -log(maxf(1.0 - k, 0.00001)) / 4.5
			if k >= 1.0: _way = aim; _look_at = at; _behind = me
			if _behind != me: _behind = me; _glide = at.distance_to(_look_at)
			var off := _way.signed_angle_to(aim, Vector3.UP); _way = _way.rotated(Vector3.UP, clampf(off * minf(step * 2.6, 1.0), -1.9 * step, 1.9 * step))
			_glide = maxf(_glide - step * maxf(_glide * 5.0, 3.0), 0.0); var gap := _look_at - at # stays with him; glides across when another man is yours
			_look_at = at + (gap.normalized() * minf(gap.length(), _glide) if gap.length() > 0.001 else Vector3.ZERO) if _glide > 0.0 else _look_at.lerp(at, 1.0 - exp(-14.0 * step))
			cam.position = _look_at - _way * 7.6 + Vector3(0, 3.3, 0); cam.look_at(_look_at + _way * 7.0 + Vector3(0, 0.55, 0)); cam.fov = 46; lawn = cam.position
	stage.grow_blades(stage.to_local(lawn) if view != "Broadcast" else Vector3(0, 9, 0), 5.0 if _step_down < 2 else 0.0)

## Phones differ. If play drops under 28 frames a second, trade sharpness for speed.
var _busy_ := false
func _pace_check(dt: float) -> void:
	_busy_ = Engine.get_frames_per_second() < 52.0
	_slow = _slow + dt if dt > 1.0 / 28.0 else maxf(_slow - dt * 2.0, 0.0)
	if _slow > 3.0 and _step_down < 3 and OS.has_feature("mobile"):
		_step_down += 1; _slow = 0.0; get_viewport().scaling_3d_scale = [1.0, 0.8, 0.65, 0.5][_step_down]
		if _step_down == 2: get_viewport().msaa_3d = Viewport.MSAA_DISABLED

func _specs() -> void: readout.text = "%d frames a second" % Engine.get_frames_per_second()

