extends Node3D
## The match: two small sides, one ball, a broadcast camera and touch controls.
const BallSim := preload("res://scripts/ball_sim.gd")
const Stage := preload("res://scripts/stage.gd")
const Player := preload("res://scripts/player.gd")
const Hud := preload("res://scripts/hud.gd")
const Talent := preload("res://scripts/talent.gd")
const MINDS := {-1: "Defend", 0: "Balanced", 1: "Attack"}
const VIEWS := ["Broadcast", "Close", "Player"]
const CLUBS := ["VDN", "KST"]
const COLOURS := [Color(0.05, 0.55, 0.36), Color(0.84, 0.72, 0.42)]
const NAMES := [["ADDAE", "OSEI", "MBEKI", "LINDQVIST", "RUANO", "TAVARES", "KEITA", "BRANDT", "NAKO", "SOLEKO", "MARSH"], ["STROM", "HALDEN", "VARGA", "ILIC", "PERRIN", "OKORO", "SANTIN", "WOLFE", "DEMBA", "DUARTE", "REYES"]]
const NUMBERS := [[1, 2, 4, 5, 3, 8, 6, 14, 7, 10, 11], [1, 2, 5, 4, 3, 8, 6, 16, 7, 9, 11]]
const SHAPE := [Vector2(-50, 0), Vector2(-28, -21), Vector2(-32, -7), Vector2(-32, 7), Vector2(-28, 21), Vector2(-12, -13), Vector2(-18, 0), Vector2(-12, 13), Vector2(7, -21), Vector2(12, 0), Vector2(7, 21)] ## 4-3-3, attacking +x
const RUN := 5.6
const SPRINT := 7.7
const WITH_BALL := 0.93        ## a dribbler is a little slower than a free runner
const REACH := 0.95
const MATCH := 360.0           ## real seconds for 90 minutes
const LEVELS := {"crowd": -17.0, "roar": -7.0, "ooh": -13.0, "clap": -15.0, "kick": -9.0, "pass": -13.0, "touch": -25.0, "whistle": -19.0}
var sim := BallSim.new()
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
var demo := false
var dice := RandomNumberGenerator.new()
var _strike := {}
var _target: Player
var _scorer: Player
var _hero: Player             ## in close-up after a goal
var _lens: MeshInstance3D
var _hero_on := false
var _last := 0                 ## side that touched it last
var _free := 0.0
var _hold := 0.0               ## the new owner cannot be robbed at once
var _reset := 0.0
var _next := {}                ## restart after a stoppage
var _shot_by := -1
var _tackle := 0.0
var _touch := 0.0
var set_piece := ""            ## "kickoff", "throw", "corner", "goalkick", "free" or "penalty" while the ball is dead
var _waited := 0.0
var _throw := {}               ## ball leaving the hands: who, to whom, when
var _duels: Array = []         ## tackles in progress
var _air: Array = []           ## players going up for a header
var _path: Array[Vector3] = [] ## where a free ball will be, every 0.1 s
var _path_age := 9.0
var _wait_switch := 0.0
var next_up: Player            ## who you get if you press Switch
var _buzz := 0.0
var mind: Array[int] = [0, 0]             ## each side: -1 sit back, 0 balanced, 1 push up
var mind_button: Button
var _ready_kick := {}          ## a kick asked for before the ball arrives, played first time
var _swarm := 0.0              ## seconds the whole side presses
var _look_at := Vector3.ZERO
var _slow := 0.0
var _step_down := 0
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
	_ui(); kick_off(0); show_view("Broadcast"); play("whistle")
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="): _shots(a.trim_prefix("--shots="))

func _shadows() -> void:
	for m in ball_shade: m.queue_free()
	ball_shade.clear()
	for d in stage.shadow_dirs():
		var m := MeshInstance3D.new(); var s := SphereMesh.new(); s.radius = BallSim.R; s.height = BallSim.R * 2; s.radial_segments = 16; s.rings = 8; m.mesh = s; m.extra_cull_margin = 6.0
		m.material_override = stage.shader("shadow", {to_light = d[0], dark = d[1]}); add_child(m); ball_shade.append(m)
	for p in squad: p.light_from(stage.shadow_dirs())

func _ui() -> void:
	var layer := CanvasLayer.new(); layer.process_mode = Node.PROCESS_MODE_ALWAYS; add_child(layer)
	hud.g = self; hud.safe = DisplayServer.get_display_safe_area().position.x * 1600.0 / maxf(DisplayServer.window_get_size().x, 1.0) if OS.has_feature("mobile") else 0.0
	layer.add_child(hud); hud.pressed.connect(_press); hud.released.connect(_release); hud.dashed.connect(dash_twice)
	var pause := _button("II", 60); layer.add_child(pause); pause.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 28); pause.offset_left -= hud.safe; pause.offset_right -= hud.safe; pause.pressed.connect(_pause)
	mind_button = _button("Balanced", 150); layer.add_child(mind_button); mind_button.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 28); mind_button.offset_left -= hud.safe + 76; mind_button.offset_right -= hud.safe + 76; mind_button.pressed.connect(func(): set_mind(0, 0 if mind[0] == 1 else -1 if mind[0] == 0 else 1))
	var box := StyleBoxFlat.new(); box.bg_color = Color(0.035, 0.045, 0.06, 0.94); box.set_content_margin_all(28); menu.add_theme_stylebox_override("panel", box); layer.add_child(menu); menu.hide()
	var col := VBoxContainer.new(); col.add_theme_constant_override("separation", 10); menu.add_child(col)
	var title := Label.new(); title.text = "Paused"; title.add_theme_font_override("font", hud.bold); title.add_theme_font_size_override("font_size", 40); col.add_child(title)
	for t in ["Resume", "Camera", "Light", "Restart match"]:
		var b := _button(t, 380); b.name = t.get_slice(" ", 0); b.alignment = HORIZONTAL_ALIGNMENT_LEFT; col.add_child(b)
	(col.get_node("Resume") as Button).pressed.connect(_pause)
	(col.get_node("Camera") as Button).pressed.connect(func(): show_view(VIEWS[(VIEWS.find(view) + 1) % VIEWS.size()]))
	(col.get_node("Light") as Button).pressed.connect(_swap_light)
	(col.get_node("Restart") as Button).pressed.connect(func(): score = [0, 0]; clock = 0.0; kick_off(0); _pause())
	readout.add_theme_font_override("font", hud.body); readout.add_theme_font_size_override("font_size", 20); readout.modulate.a = 0.6; col.add_child(readout); _label()

func set_mind(s: int, m: int) -> void:
	mind[s] = m
	if s == 0: mind_button.text = MINDS[m]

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
func nearest(s: int, to: Vector3, but: Player = null) -> Player:
	var best: Player = null; var d := INF
	for p in squad:
		if p.side == s and p.slot > 0 and p != but and flat(p.position - to).length() < d: d = flat(p.position - to).length(); best = p
	return best
func post(p: Player) -> Vector3: ## where he belongs while play is elsewhere
	var s: Vector2 = SHAPE[p.slot]; var f := fwd(p.side); var lift: float = (7.0 if _last == p.side else -4.0) + mind[p.side] * (5.0 if p.slot > 4 else 3.5)
	return Vector3(clampf(sim.pos.x * 0.55 + (s.x + lift) * f, -46, 46), 0, clampf(34 + (sim.pos.z - 34) * 0.38 + s.y * f * (1.1 if _last == p.side else 0.8), 3, 65))

func _close_up(on: bool) -> void: ## long-lens shot of the scorer, background out of focus
	_hero_on = on; hud.visible = not on
	if _lens == null: _lens = stage.lens(cam, 4.2)
	_lens.visible = on
	_combed = null
	if _hero: _hero.groom(on); _hero.busy = false; _hero.cheer(on)
	if not on:
		for p in squad: p.visible = true
	_shot = Vector3.ZERO
	if on: _look_at = _hero.eyes()
	else: _hero = null; _look_at = flat(sim.pos)

func kick_off(s: int) -> void: restart(s, Vector3(0, 0, 34), true)

func restart(s: int, at: Vector3, centre := false, kind := "") -> void:
	if _hero_on: _close_up(false)
	_hero = null; _duels.clear(); _air.clear(); _throw = {}; _path_age = 9.0
	sim = BallSim.new(); sim.pos = Vector3(at.x, BallSim.REST_Y, at.z); _strike = {}; _free = 0.0; _reset = 0.0; _next = {}; banner = ""; _target = null; _last = s; _shot_by = -1; _hold = 1.2
	var taker := squad[s * 11 + 9] if centre or kind == "penalty" else squad[s * 11] if kind == "goalkick" else nearest(s, at); set_piece = "kickoff" if centre else kind; _waited = 0.0; var f := fwd(s)
	for p in squad:
		p.busy = false; p.doing = ""; p.diving = 0.0; p.holding = false; p.grab = Vector3.INF; p.plan = {}; p.cool = 0.0; p.face = Vector3.ZERO
		if centre:
			var q: Vector2 = SHAPE[p.slot]; p.position = Vector3(minf(q.x - 6.0, -10.0 if p.side != s and p.slot > 7 else -2.0) * fwd(p.side), 0, 34 + q.y * fwd(p.side)); p.pace = 0.0; p.turn_to(Vector3(fwd(p.side), 0, 0), 1.0)
		elif kind != "": p.position = post(p); p.pace = 0.0; p.turn_to(sim.pos - p.position, 1.0)
	if kind == "corner":
		var goal := goal_of(s); var far := signf(34.0 - at.z); taker = squad[s * 11 + (8 if (at.z < 34.0) == (f > 0) else 10)]
		var spots := [Vector2(6, -3), Vector2(7, 1.5), Vector2(9, 4.5), Vector2(11, -1), Vector2(12, 6), Vector2(16, 1)]; var n := 0
		for i in [9, 3, 2, 5, 7, 8, 10]:
			var a := squad[s * 11 + i]
			if a == taker or n > 5: continue
			a.position = Vector3(goal.x - spots[n].x * f, 0, 34 + spots[n].y * far); var d := squad[(1 - s) * 11 + [3, 2, 6, 5, 1, 4][n]]; d.position = a.position + (flat(goal) - a.position).normalized() * 1.1 + Vector3(0, 0, -0.5 * far); n += 1
	if kind == "throw": # two men come short, each with a marker
		var m := 0
		for i in range(1, 11):
			var a := squad[s * 11 + i]
			if a == taker or flat(a.position - sim.pos).length() > 26.0 or m > 2: continue
			a.position = sim.pos * Vector3(1, 0, 1) + Vector3([7.0, -5.0, 2.0][m] * f, 0, signf(34.0 - at.z) * [5.0, 7.0, 12.0][m]); m += 1
	if kind == "penalty":
		for p in squad: if p.slot > 0 and p != taker: p.position = Vector3((52.5 - 19.0 - fmod(p.slot, 3) * 1.5) * f, 0, 14 + p.slot * 4 + p.side * 2)
		squad[(1 - s) * 11].position = Vector3(52.2 * f, 0, 34)
	for p in squad:
		var gap := flat(p.position - sim.pos); var far_ := 9.2 if kind in ["corner", "free", "penalty", "goalkick"] else 2.2 if kind == "throw" else 6.0
		if p.slot > 0 and p != taker and p.side != s and gap.length() < far_: p.position = flat(sim.pos) + (gap.normalized() if gap.length() > 0.1 else Vector3(-f, 0, 0)) * far_
	var way := Vector3(0, 0, signf(34.0 - at.z)) if kind == "throw" else (flat(goal_of(s)) + Vector3(-9 * f, 0, 0) - flat(sim.pos)).normalized() if kind == "corner" else Vector3(f, 0, 0)
	taker.position = flat(sim.pos) - way * (0.55 if kind != "throw" else 0.1); taker.pace = 0.0; taker.turn_to(way, 1.0)
	for p in squad: p.move(Vector3.ZERO, 0.0)
	owner_of_ball = taker; me = taker if s == 0 else _best_defender()
	if kind == "throw": taker.act("throwin"); taker.frozen = true
	if centre or kind != "": _look_at = flat(sim.pos)

# ---- controls
func wish() -> Vector3:
	var s := hud.stick
	if s == Vector2.ZERO: return Vector3.ZERO
	var f := -cam.global_basis.z; f.y = 0; f = f.normalized(); return (Vector3(-f.z, 0, f.x) * s.x - f * s.y).limit_length(1.0)

func crossing(p: Player) -> bool: return owner_of_ball == p and set_piece in ["", "corner"] and (set_piece == "corner" or absf(p.position.z - 34.0) > 13.0 and 52.5 - p.position.x * fwd(p.side) < 26.0)

## Kicks are made when the button is let go: how long it was held is the weight, a flick makes it a lofted or curled one.
## With the ball still on its way they are remembered and struck first time.
func _press(slot: String) -> void:
	if _reset > 0.0 or hud.attacking and (owner_of_ball == me or owner_of_ball == null): return
	if slot == "north": _switch_to(next_up if next_up and next_up != me else _best_defender(me))
	elif slot == "west":
		var d := flat(sim.pos - me.position).length(); tackle(me, d > 1.9 and me.pace > 3.5 and d < 5.0)

func _release(slot: String, power: float, flick := Vector2.ZERO) -> void:
	if _reset > 0.0 or slot == "east": return
	if owner_of_ball == me: _kick(slot, power, flick)
	elif hud.attacking and owner_of_ball == null and slot != "east" and _strike.is_empty() and flat(sim.pos - me.position).length() < 25.0: _ready_kick = {slot = slot, power = power, flick = flick, t = 1.4}
	elif slot == "south" and flick.y < -0.5: _swarm = 3.5 # everyone near hunts the ball, at a price in stamina

func _kick(slot: String, power: float, flick: Vector2) -> void:
	var p := me; var aim := wish() if hud.stick else p.facing; var lofted := absf(flick.y) > 0.5; var run_after: bool = hud.held("east")
	if set_piece == "throw" or p.holding: hand_throw(p, aim) if set_piece == "throw" or slot == "south" else long_ball(p, aim)
	elif slot == "south":
		if lofted: cross(p) if crossing(p) else lofted_pass(p, aim, power)
		else: give_pass(p, aim, false, power)
	elif slot == "north":
		if set_piece == "corner": cross(p)
		elif set_piece == "goalkick": long_ball(p, aim)
		elif lofted: lofted_pass(p, aim, power, true)
		else: give_pass(p, aim, true, power)
	elif slot == "west":
		if set_piece == "corner": cross(p)
		elif set_piece == "goalkick" or clearing(p): long_ball(p, aim)
		else: shoot(p, maxf(power, 0.05), wish().z if hud.stick else 0.0, "chip" if lofted else "curl" if absf(flick.x) > 0.5 else "")
	if slot != "west" and run_after: p.run_on = 2.4 # keep going after the pass

func clearing(p: Player) -> bool: return set_piece == "" and flat(goal_of(1 - p.side) - p.position).length() < 32.0
func dash_twice() -> void: ## double tap: a sudden burst, with a longer touch that can be stolen
	if me.stamina > 0.15 and me.burst <= 0.0: me.burst = 0.75; me.stamina -= 0.05

func _crowded(p: Player) -> float: var o := nearest(1 - p.side, p.position); return smoothstep(2.4, 0.8, flat(o.position - p.position).length())
func _err(p: Player, dir: Vector3, skill: String) -> float: return Talent.spread(p.can[skill], p.facing.angle_to(dir), _crowded(p) if set_piece == "" else 0.0, smoothstep(5.6, 7.6, p.pace), 1.0 - smoothstep(0.0, 0.45, p.stamina))

# ---- who you control
func _worth(p: Player) -> float: ## seconds until he could stand between the ball and our goal; lower is better
	var to := flat(sim.pos); var home := flat(goal_of(1 - p.side)); var o := owner_of_ball
	if o and o.side != p.side: to += o.facing * o.pace * 0.45 + (home - to).normalized() * 1.2
	elif o == null: to = _meet(p)
	var late := 0.45 if (p.position - to).dot(home - to) < 0.0 else 0.0
	return (to - p.position).length() / 7.0 + late + (0.8 if not p.idle_() else 0.0)
func _best_defender(but: Player = null) -> Player:
	var best: Player = null; var low := INF
	for p in squad:
		if p.side == 0 and p.slot > 0 and p != but and _worth(p) < low: low = _worth(p); best = p
	return best
func _switch_to(p: Player) -> void: me = p; _wait_switch = 0.8; next_up = _best_defender(me)
## Without the ball you are always given the man best placed to defend. `now` after a pass, a turnover or a restart.
func _auto_switch(dt: float, now := false) -> void:
	_wait_switch = maxf(_wait_switch - dt, 0.0)
	if owner_of_ball and owner_of_ball.side == 0 or _target and _target.side == 0 or not _strike.is_empty() and _strike.by.side == 0: next_up = null; return
	var best := _best_defender()
	if me == null or me.slot == 0 or me != best and (now or _wait_switch <= 0.0) and me.idle_() and _worth(best) < _worth(me) - (0.05 if now else 0.30): me = best; _wait_switch = 0.9
	next_up = _best_defender(me)

# ---- striking the ball
func _choose(p: Player, aim: Vector3, reach := 60.0, power := 0.0) -> Player: ## the mate he means; a longer press looks further
	var best: Player = null; var top := -INF
	for q in squad:
		if q == p or q.side != p.side or q.slot == 0: continue
		var d := flat(q.position - p.position); var v := d.normalized().dot(aim.normalized()) * 22.0 - (d.length() * 0.3 if power < 0.18 else absf(d.length() - lerpf(8.0, 48.0, power)) * 0.6) - maxf(0.0, d.length() - reach) * 3.0
		for k in [0.4, 0.7, 1.0]: var foe := nearest(1 - p.side, p.position + d * k); v -= maxf(0.0, 3.0 - flat(foe.position - p.position - d * k).length()) * (2.0 if p.side == 1 else 0.7)
		if d.length() < 3.0: v -= 8.0
		if v > top: top = v; best = q
	return best

func hand_throw(p: Player, aim: Vector3) -> void: ## throw-in, or a keeper rolling it out
	if not _throw.is_empty(): return
	var to := _choose(p, aim, 16.0 if set_piece == "throw" else 24.0); var d := flat(to.position - p.position); p.turn_to(d, 1.0)
	if set_piece == "throw": p.frozen = false; _throw = {by = p, to = to, t = 0.40}
	else: p.act("roll"); p.holding = true; _throw = {by = p, to = to, t = 0.46}

func _let_go(dt: float) -> void:
	_throw.t -= dt
	if _throw.t > 0.0: return
	var p: Player = _throw.by; var to: Player = _throw.to; var over := set_piece == "throw"; p.holding = false; p.grab = Vector3.INF; sim.pos = p.hands() if over else Vector3(p.hands().x, 0.3, p.hands().z); var way := flat(to.position + to.facing * to.pace * 0.5 - sim.pos)
	if over: sim.pos.z = clampf(sim.pos.z, 0.05, 67.95); sim.strike(_lob(way, 0.5, 0.32, sim.pos.y), Vector3.ZERO)
	else: sim.strike(way.normalized() * clampf(5.0 + way.length() * 0.42, 7.0, 14.0), Vector3.ZERO)
	_gone(p, to); _throw = {}

func _gone(p: Player, to: Player) -> void:
	owner_of_ball = null; _free = 0.30; _target = to; _last = p.side; _shot_by = -1; set_piece = ""; _path_age = 9.0
	if to and to.side == 0: me = to
	_auto_switch(0.0, true)

## Launch velocity that carries the ball `way` metres and arrives `high` above the grass, drag included.
func _lob(way: Vector3, high: float, tilt: float, from := 0.12) -> Vector3:
	var dir := way.normalized(); var lo := 3.0; var hi := 38.0; var up := (dir + Vector3.UP * tan(tilt)).normalized()
	for i in 10:
		var mid := (lo + hi) * 0.5; var b := BallSim.new(); b.pos.y = from; b.strike(up * mid, _spin(up * mid, 0.0, null) * 0.6); var fell := false
		while flat(b.pos).length() < way.length() and not fell: for k in 6: b.step(); fell = b.vel.y < 0.0 and b.pos.y < high
		if flat(b.pos).length() < way.length(): lo = mid
		else: hi = mid
	return up * (lo + hi) * 0.5

func cross(p: Player) -> void:
	if owner_of_ball != p or p.busy: return
	var goal := flat(goal_of(p.side)); var f := fwd(p.side); var spot := goal + Vector3(-dice.randf_range(6.5, 10.0) * f, 0, clampf((34.0 - p.position.z) * 0.12, -3.5, 3.5) + dice.randf_range(-2.0, 2.0)); var to: Player = null; var near := 9.0
	for q in squad: if q.side == p.side and q != p and q.slot > 0 and flat(q.position - spot).length() < near: near = flat(q.position - spot).length(); to = q
	_begin(p, (spot - p.position).normalized(), 20.0, 0.0, 0.0, null); spot += (spot - p.position) * dice.randfn(0.0, 1.0) * _err(p, spot - p.position, "passing") * 1.2; _strike.v = _lob(flat(spot - _strike.at), 1.9, 0.52); _strike.to = to; _strike.lob = true

func long_ball(p: Player, aim: Vector3) -> void:
	if owner_of_ball != p or p.busy: return
	var f := fwd(p.side); var spot := flat(p.position) + (Vector3(f, 0, 0) + aim * 0.6).normalized() * dice.randf_range(38.0, 46.0); spot.z = clampf(spot.z, 8, 60); p.holding = false; p.grab = Vector3.INF; p.doing = ""
	_begin(p, (spot - p.position).normalized(), 24.0, 0.0, 0.0, null); _strike.v = _lob(flat(spot - _strike.at), 1.6, 0.62); _strike.to = nearest(p.side, spot); _strike.lob = true

func give_pass(p: Player, aim: Vector3, through := false, power := 0.0) -> void:
	if owner_of_ball != p or p.busy: return
	var best := _choose(p, aim, 60.0, power); var ahead := best.facing * best.pace * 0.6 + (Vector3((7.0 + power * 6.0) * fwd(p.side), 0, 0) if through else Vector3.ZERO)
	var to := flat(best.position + ahead - p.position); var e := _err(p, to, "passing"); to = to.rotated(Vector3.UP, dice.randfn(0.0, 1.0) * e)
	_begin(p, to.normalized(), clampf(sqrt(30.0 + 2.0 * 1.35 * to.length()) + to.length() * 0.22, 8.0, 21.0) * (1.0 + dice.randfn(0.0, 1.0) * e * 1.4) * (1.0 + 0.14 * maxf(power - 0.4, 0.0)), 0.02, 0.0, best)
	if p.side == 1 and dice.randf() < 0.4: p.run_on = 2.4

func lofted_pass(p: Player, aim: Vector3, power: float, through := false) -> void: ## over the top
	if owner_of_ball != p or p.busy: return
	var best := _choose(p, aim, 60.0, maxf(power, 0.35)); var spot := flat(best.position + best.facing * best.pace * 1.3) + (Vector3(8.0 * fwd(p.side), 0, 0) if through else Vector3.ZERO); spot = spot.clamp(Vector3(-51, 0, 1), Vector3(51, 0, 67))
	var to := spot - flat(p.position); var e := _err(p, to, "passing") * 1.3; to = to.rotated(Vector3.UP, dice.randfn(0.0, 1.0) * e) * (1.0 + dice.randfn(0.0, 1.0) * e)
	_begin(p, to.normalized(), 20.0, 0.0, 0.0, null); _strike.v = _lob(flat(flat(p.position) + to - _strike.at), 0.6, 0.60 if through else 0.50); _strike.to = best; _strike.lob = true

func shoot(p: Player, power: float, aside: float, how := "") -> void:
	if owner_of_ball != p or p.busy: return
	var to := flat(p_goal(p.side, aside) - p.position); var e: float = (_err(p, to, "shooting") + deg_to_rad(1.2 + 3.2 * power * power) * (1.5 - p.can.shooting / 100.0)) * (0.65 if how == "curl" else 1.0); var v: float = minf(lerpf(17.0, 30.0, power) + maxf(to.length() - 16.0, 0.0) * 0.32, 32.0) * (0.80 if how == "curl" else 1.0) * (0.86 + p.can.shooting * 0.0016)
	_begin(p, to.normalized(), v, 0.0, (clampf(aside * 9.0, -9.0, 9.0) if how != "curl" else signf(aside if aside != 0.0 else p.position.z - 34.0) * 15.0) * fwd(p.side), null)
	var way := flat(p_goal(p.side, aside) - _strike.at).rotated(Vector3.UP, dice.randfn(0.0, 1.0) * e)
	if how == "chip": _strike.v = _lob(way, 1.3, 0.80); _strike.chip = true; return
	_strike.v = _aimed(way, v, maxf(lerpf(0.3, 2.1, minf(power / 0.85, 1.0)) + maxf(power - 0.85, 0.0) * 9.0 + dice.randfn(0.0, 1.0) * e * way.length() * 0.8, 0.12), _strike.curl)

func p_goal(s: int, aside: float) -> Vector3: return goal_of(s) + Vector3(0, 0, clampf(aside * 3.7, -3.4, 3.4))

## Finds the launch angle whose real flight, drag and backspin included, crosses the goal line at `high`.
func _aimed(way: Vector3, v: float, high: float, curl: float) -> Vector3:
	var dir := way.normalized(); var lo := 0.0; var hi := 0.6; var goal := dir
	for i in 12:
		var mid := (lo + hi) * 0.5; var b := BallSim.new(); var out := (dir + Vector3.UP * mid).normalized() * v; b.strike(out, _spin(out, curl, null))
		while b.pos.length() < way.length() and b.pos.y > 0.05 and not b.rolling and b.vel.length() > 3.0: for k in 4: b.step()
		if i in [3, 6]: dir = (dir * way.length() - (flat(b.pos) - goal * flat(b.pos).dot(goal)) * way.length() / maxf(flat(b.pos).length(), 1.0)).normalized(); lo = maxf(lo - 0.03, 0.0); hi += 0.03 # allow for the bend
		elif b.pos.length() < way.length() - 0.5 or b.pos.y < high: lo = mid
		else: hi = mid
	return (dir + Vector3.UP * (lo + hi) * 0.5).normalized() * v

func _spin(v: Vector3, curl: float, to: Player) -> Vector3: return v.normalized().cross(Vector3.UP) * (22.0 if to == null else -v.length() / BallSim.R) + Vector3.UP * curl * 4.0

func _begin(p: Player, dir: Vector3, speed: float, loft: float, curl: float, to: Player) -> void:
	var lead := 0.30 if to == null else 0.22; p.face = Vector3.ZERO
	_strike = {t = 0.0, lead = lead, from = sim.pos, at = p.strike(dir, lead, 1.0 if to == null else 1.35, "kick" if to == null else "side"), v = (dir + Vector3.UP * loft).normalized() * speed, curl = curl, to = to, by = p}

# ---- winning the ball
## A standing tackle reaches with one foot; a slide covers ground but leaves him on the floor. Neither can go through a man's back.
func tackle(p: Player, slide := false) -> void:
	if not p.idle_() or p.cool > 0.0 or owner_of_ball == p: return
	var o := owner_of_ball; var at := flat(sim.pos) + (o.facing * o.pace * (0.30 if slide else 0.18) if o else flat(sim.vel) * 0.2); var d := at - p.position; p.cool = 1.0 if not slide else 2.0; p.face = Vector3.ZERO
	if slide: p.turn_to(d, 1.0); p.act("slide", d.normalized() * clampf(d.length() / 0.38, 5.0, 8.0)); _duels.append({by = p, t = 0.22, left = 0.42, slide = true})
	else: p.turn_to(d, 0.7); p.pace = clampf(d.length() * 3.0, 1.0, 5.5); p.strike(d.normalized(), 0.2, 1.0, "tap"); _duels.append({by = p, t = 0.2, left = 0.10, slide = false})

func _duel(dt: float) -> void:
	for d: Dictionary in _duels.duplicate():
		d.t -= dt
		if d.t > 0.0: continue
		d.left -= dt; var p: Player = d.by; var o := owner_of_ball; var foot := flat(p.bone("toe_R")); var gap := (flat(sim.pos) - foot).length()
		if o == p or o and o.side == p.side or not _strike.is_empty() or o and o.holding: _duels.erase(d); continue
		if o:
			var from := (p.position - o.position).normalized(); var behind := from.dot(o.facing) < -0.35; var body_ := (flat(o.position) - foot).length()
			if d.slide and body_ < 0.42 and (behind or gap > 0.55): _foul(p, o); _duels.erase(d); continue
			if gap < (0.60 if d.slide else 0.66) + clampf((p.can.tackling - o.can.dribbling) * 0.0022, -0.10, 0.10) and not behind and _hold <= 0.0: _win(p, o, d.slide); _duels.erase(d); continue
			if behind and body_ < 0.45:
				o.pace *= 0.75; _duels.erase(d)
				if dice.randf() < 0.35: _foul(p, o)
				continue
		elif gap < 0.8 and sim.pos.y < 0.6: _win(p, null, d.slide); _duels.erase(d); continue
		if d.left <= 0.0: _duels.erase(d)

func _win(p: Player, o: Player, slide: bool) -> void:
	owner_of_ball = null; _strike = {}; _free = 0.0; _last = p.side; _shot_by = -1; _target = p; _path_age = 9.0; play("pass", 2.0); set_piece = ""
	if o: o.act("fall" if slide and dice.randf() < 0.6 else "stumble", o.facing * o.pace * 0.7); o.cool = 1.2
	var side := p.facing.cross(Vector3.UP) * dice.randf_range(-1.5, 1.5); sim.strike(p.facing * (6.0 if slide else 2.8) + side, Vector3.ZERO); sim.rolling = true; sim.vel.y = 0.0
	if p.side == 0: me = p; play("clap")
	else: _auto_switch(0.0, true)

func _foul(p: Player, o: Player) -> void:
	play("whistle"); o.act("fall", o.facing * o.pace * 0.7); owner_of_ball = null; sim.vel = flat(sim.vel) * 0.3; _reset = 1.8; var goal := flat(goal_of(o.side)); var d := goal - flat(o.position)
	var pen := absf(d.x) < 16.5 and absf(o.position.z - 34.0) < 20.15; _say("PENALTY" if pen else "FOUL", "%d  %s" % [p.number, p.pname], p.side)
	_next = {side = o.side, at = goal - Vector3(11.0 * fwd(o.side), 0, 0) if pen else flat(o.position), kind = "penalty" if pen else "free"}

func take(p: Player) -> void:
	owner_of_ball = p; _hold = 0.45 if _last != p.side else 0.15; _last = p.side; _target = null; _shot_by = -1; p.think = 0.5; p.plan = {}
	if p.side == 0: me = p
	else: _auto_switch(0.0, true)

# ---- the frame
func _physics_process(dt: float) -> void:
	_free = maxf(_free - dt, 0.0); _hold = maxf(_hold - dt, 0.0); _swarm = maxf(_swarm - dt, 0.0); _mood_of_crowd(dt)
	if _reset > 0.0:
		_reset -= dt
		if _hero and _reset < 4.2 and not _hero_on: _close_up(true)
		if _reset <= 0.0:
			if _next.is_empty(): kick_off(0)
			else: restart(_next.side, _next.at, _next.get("centre", false), _next.get("kind", ""))
	elif set_piece == "" or set_piece == "kickoff":
		clock += dt * 5400.0 / MATCH
		if clock > 3600.0: set_mind(1, clampi(score[0] - score[1], -1, 1))
		if clock >= 5400.0: _say("FULL TIME", "%s %d  %d %s" % [CLUBS[0], score[0], score[1], CLUBS[1]], 0); clock = 0.0; _reset = 6.0; _next = {}; score = [0, 0]; set_mind(1, 0)
	hud.attacking = owner_of_ball != null and owner_of_ball.side == 0 or owner_of_ball == null and _last == 0
	_auto_switch(dt); _foresee(dt); _wait_for_set(dt); var chase := [_first(0), _first(1)]
	for p in squad:
		p.cool = maxf(p.cool - dt, 0.0); p.run_on = maxf(p.run_on - dt, 0.0); p.burst = maxf(p.burst - dt, 0.0); p.press = maxf(p.press - dt, 0.0); p.face = Vector3.ZERO; var go := _mine(p, dt) if p == me and not (p.slot == 0 and not p.holding and set_piece == "") else _think(p, dt, chase)
		if go.length() > 6.0: p.stamina = maxf(p.stamina - dt * 0.035 * (1.55 - p.can.stamina * 0.007) * (1.5 if _swarm > 0.0 and p.side == 0 else 1.0), 0.0)
		else: p.stamina = minf(p.stamina + dt * 0.012, 1.0)
		if p.face != Vector3.ZERO and go.length() < 5.4: p.guard(go, p.face, dt, 1.0 if p.slot == 0 else 0.8)
		else: p.move(go, dt)
	_poses(); _part(); _duel(dt)
	if not _ready_kick.is_empty():
		_ready_kick.t -= dt
		if owner_of_ball == me and me.idle_() and _strike.is_empty(): var k := _ready_kick; _ready_kick = {}; _kick(k.slot, k.power, k.flick)
		elif _ready_kick.t <= 0.0 or owner_of_ball and owner_of_ball.side == 1: _ready_kick = {}
	if not _throw.is_empty():
		sim.pos = _throw.by.hands(); _let_go(dt)
	elif not _strike.is_empty(): _swing(dt)
	elif owner_of_ball: _dribble(dt)
	else:
		for i in 8:
			sim.advance(dt / 8.0); _frame()
			if owner_of_ball == null: _save()
		_heads(dt); _pick_up()
	for p in squad: p.position = p.position.clamp(Vector3(-56, 0, -2.2), Vector3(56, 0, 70.2))
	_bounds(); _sync()

func _first(s: int) -> Player: ## the one man of each side who goes to the ball
	var best: Player = null; var low := INF
	for p in squad:
		if p.side != s or p.slot == 0 or not p.idle_(): continue
		var w := _worth(p) - (0.25 if p.leading else 0.0); p.leading = false
		if w < low: low = w; best = p
	if best: best.leading = true
	return best if best else nearest(s, sim.pos)

## A quick forecast of a free ball, shared by everyone who runs to it.
func _foresee(dt: float) -> void:
	_path_age += dt
	if owner_of_ball or _path_age < 0.08: return
	_path_age = 0.0; _path.clear(); var q := sim.pos; var v := sim.vel; var roll := sim.rolling
	for i in 26:
		_path.append(q)
		for k in 2:
			if roll: v = v.move_toward(Vector3.ZERO, 0.75 * 0.05)
			else:
				v += (Vector3(0, -9.81, 0) - v * v.length() * 0.0095) * 0.05
				if q.y < 0.13 and v.y < 0.0: v.y *= -0.58; v.x *= 0.82; v.z *= 0.82; roll = v.y < 0.9
				if roll: v.y = 0.0
			q += v * 0.05; q.y = maxf(q.y, 0.11)

func _meet(p: Player) -> Vector3: ## first point on its path that he can reach in time and at a playable height
	for i in _path.size():
		var q := _path[i]
		if q.y < 2.0 and flat(q - p.position).length() / 6.8 <= i * 0.1 + 0.05: return flat(q).clamp(Vector3(-52, 0, 0.5), Vector3(52, 0, 67.5))
	return flat(_path[-1] if _path.size() else sim.pos).clamp(Vector3(-52, 0, 0.5), Vector3(52, 0, 67.5))

func _wait_for_set(dt: float) -> void: ## a dead ball: the other side, or a sleepy thumb, takes it by itself
	if set_piece == "" or owner_of_ball == null or not _throw.is_empty() or not _strike.is_empty() or _reset > 0.0: return
	_waited += dt; var p := owner_of_ball
	if _waited < (9.0 if p.side == 0 else 1.5 if set_piece != "kickoff" else 0.6): return
	match set_piece:
		"throw": hand_throw(p, Vector3(fwd(p.side) * 0.5, 0, signf(34.0 - p.position.z)))
		"corner": cross(p)
		"goalkick": long_ball(p, Vector3(fwd(p.side), 0, 0))
		"penalty": shoot(p, dice.randf_range(0.25, 0.6), [-0.85, 0.85, 0.3][dice.randi() % 3])
		"free": shoot(p, dice.randf_range(0.35, 0.7), dice.randf_range(-0.9, 0.9)) if flat(goal_of(p.side) - p.position).length() < 26.0 else give_pass(p, Vector3(fwd(p.side), 0, 0))
		_: give_pass(p, Vector3(-fwd(p.side) * 0.4, 0, dice.randf_range(-1, 1)))

func _loose(p: Player) -> Vector3: ## run onto a free ball
	var d := _meet(p) - p.position; return d.normalized() * minf(7.3 * p.swift(), d.length() * 5.0) if d.length() > 0.15 else Vector3.ZERO

func _mine(p: Player, dt: float) -> Vector3:
	if set_piece == "kickoff" and hud.stick and owner_of_ball == p: set_piece = ""
	if owner_of_ball == p and (set_piece != "" or p.holding):
		if hud.stick and set_piece != "throw" and p.idle_(): p.turn_to(wish(), 1.0 - exp(-8.0 * dt))
		if p.holding:
			p.think -= dt
			if p.think < -6.0 and _throw.is_empty(): hand_throw(p, p.facing)
		return Vector3.ZERO
	var foe := owner_of_ball if owner_of_ball and owner_of_ball.side == 1 else null; var top := SPRINT * p.swift() if hud.held("east") or p.burst > 0.0 else RUN
	if hud.held("south") and foe and not hud.stick: return _contain(p, foe, true)
	if hud.stick:
		if owner_of_ball == p: return wish() * top * WITH_BALL
		if foe and hud.held("south"): p.face = sim.pos - p.position; return wish() * 4.6 # hold him up, side on
		return wish() * top
	if owner_of_ball == null and _reset <= 0.0: return _loose(p)
	if foe and flat(foe.position - p.position).length() < 12.0: p.face = sim.pos - p.position
	return Vector3.ZERO

## Gets goal side of the man on the ball, shows him away from goal, and tackles only when he can see the ball.
func _contain(p: Player, o: Player, mine := false) -> Vector3:
	var b := flat(sim.pos); var home := (flat(goal_of(1 - p.side)) - b).normalized(); var rel := p.position - b; var near := rel.length(); var across := home.cross(Vector3.UP); var ahead := rel.dot(home)
	p.press = p.press + 2.0 / 60.0 if near < 3.5 and ahead > 0.3 else p.press; var close := lerpf(1.8, 0.95, smoothstep(0.35, 1.3 if o.pace > 3.0 else 0.8, p.press)); var spot := b + o.facing * o.pace * 0.40 + home * (close if ahead > 0.3 else 2.6)
	if ahead < 0.3: # beaten: run round him, never through him
		var s := signf(rel.dot(across)); s = s if s != 0.0 else 1.0; spot = spot + across * s * 1.3 if near > 2.4 or o.pace > 2.0 else flat(o.position) + across * s * 1.5 + home * 1.2; return (spot - p.position).limit_length(1.0) * (7.4 if mine or p.side == 0 else 7.0) * p.swift()
	if near < 1.45 and p.cool <= 0.0 and _hold <= 0.0 and set_piece == "" and p.idle_():
		var shown := (p.position - o.position).normalized().dot((b - flat(o.position)).normalized()) > 0.1; if shown and dice.randf() < (0.7 if mine else 0.55): p.press = 0.0; tackle(p); return Vector3.ZERO
		p.cool = dice.randf_range(0.35, 0.8)
	if near < 3.0 and o.pace < 2.0 and p.press > 1.2 and (p.position - o.position).normalized().dot((b - flat(o.position)).normalized()) < 0.15: # he is shielding it: step round his shoulder
		var way := (b - flat(o.position)).normalized(); var side_ := way.cross(Vector3.UP); var s := signf(rel.dot(side_)); p.face = b - p.position; return (b + way * 0.35 + side_ * (s if s != 0.0 else 1.0) * 1.05 - p.position).limit_length(1.0) * 4.6
	var go := (spot - p.position) * 3.0 + o.facing * o.pace * (0.8 if near < 4.0 else 0.0)
	if near < 4.5: p.face = b - p.position; return go.limit_length(5.2)
	return (spot - p.position).limit_length(1.0) * 6.9 * p.swift()

func _mark(p: Player) -> Vector3: ## hold the shape, but pick up a runner who comes into his zone
	var at := post(p); var o: Player = null; var near := 9.0
	for q in squad: if q.side != p.side and q.slot > 0 and q != owner_of_ball and flat(q.position - at).length() < near: near = flat(q.position - at).length(); o = q
	if o and p.slot < 8: var home := (flat(goal_of(1 - p.side)) - o.position).normalized(); at = at.lerp(o.position + home * 2.2 + (flat(sim.pos) - o.position).normalized() * 0.6, 0.65)
	return at

func _think(p: Player, dt: float, chase: Array) -> Vector3:
	p.think -= dt
	if p.slot == 0: return _keep(p, dt)
	if owner_of_ball == p and set_piece != "": return Vector3.ZERO
	var ours := owner_of_ball != null and owner_of_ball.side == p.side; var foes := owner_of_ball != null and not ours; var home := flat((_mark(p) if foes else _support(p)) - p.position); var stroll := home.normalized() * clampf(home.length() * 0.9, 2.6, 7.0 if home.length() > 9.0 else 5.6) if home.length() > (0.9 if p.pace > 0.5 else 2.5) else Vector3.ZERO
	if _reset > 0.0: return stroll * 0.5
	if set_piece != "": # wait for it on his toes
		if flat(sim.pos - p.position).length() < 30.0: p.face = sim.pos - p.position
		return Vector3.ZERO
	if ours and owner_of_ball == p: return _carry(p)
	if owner_of_ball == null and _strike.is_empty() and (p == _target or p == chase[p.side] and not (p.side == 0 and _target == me)): return _loose(p)
	if foes:
		var helper: bool = p.side == 0 and p != me and (hud.held("south") and p == next_up or _swarm > 0.0 and flat(p.position - sim.pos).length() < 14.0 and p.slot > 3)
		var danger: bool = p.side == 0 and p != me and p == next_up and flat(goal_of(1) - sim.pos).length() < 30.0
		if p == chase[p.side] and p.side == 1 or helper or danger: return _contain(p, owner_of_ball)
	if stroll.length() < 0.1 and flat(sim.pos - p.position).length() < 22.0: p.face = sim.pos - p.position
	return stroll

func _support(p: Player) -> Vector3: ## offer an angle, and stretch the last line without straying behind it
	var at := post(p)
	if _last != p.side or _reset > 0.0: return at
	var f := fwd(p.side); var line := -99.0; var beat := sin(Time.get_ticks_msec() * 0.0 + clock * 0.09 + p.slot * 2.1)
	for q in squad: if q.side != p.side and q.slot > 0: line = maxf(line, q.position.x * f)
	if p.run_on > 0.0: return Vector3(f * minf((p.position.x + f * 12.0) * f, maxf(line - 0.3, sim.pos.x * f)), 0, clampf(p.position.z, 3, 65)) # give and go
	var flank := signf(p.position.z - 34.0) if absf(SHAPE[p.slot].y) > 0.0 else 0.0; var go := Talent.roam(p.style, beat, flank * (sim.pos.z - 34.0) > -4.0, (52.5 - sim.pos.x * f)); at += Vector3(go.x * f, 0, go.y * flank); at.z = clampf(at.z, 2.5, 65.5)
	if p.slot >= 8: at.x += f * (4.0 + 4.0 * beat)
	if p.slot >= 5 or p.style == "overlap": at.x = f * minf(at.x * f, maxf(line - 0.4 + (maxf(beat - 0.8, 0.0) * 14.0 if p.slot >= 8 else 0.0), sim.pos.x * f))
	var foe := nearest(1 - p.side, at); var off := flat(at - foe.position)
	if off.length() < 3.0 and off.length() > 0.05: at += off.normalized() * (3.0 - off.length()) # out of the marker's shadow
	return at

# ---- the goalkeeper
## Sets himself on the line between ball and goal, side-steps with his eyes on the ball, reads a shot after a human reaction time,
## then gathers, claims or dives to the point the ball will really pass. How far he gets depends on the time he has.
func _keep(p: Player, dt: float) -> Vector3:
	var own := flat(goal_of(1 - p.side)); var f := fwd(p.side); var b := flat(sim.pos); p.face = b - p.position if (b - p.position).length() > 0.3 else Vector3(f, 0, 0)
	if owner_of_ball == p:
		p.face = Vector3.ZERO
		if set_piece == "" and p.think <= 0.0 and p.idle_() and _throw.is_empty(): hand_throw(p, Vector3(f, 0, dice.randf_range(-1, 1))) if dice.randf() < 0.6 else long_ball(p, Vector3(f, 0, 0))
		return Vector3.ZERO
	if _reset > 0.0 or not p.idle_(): return Vector3.ZERO
	if owner_of_ball == null and _strike.is_empty():
		if sim.vel.x * f < -5.0 or sim.pos.y > 1.6:
			p.seen += dt
			if p.seen > 0.22:
				if p.plan.is_empty(): var slack := sim.vel.length() * 0.0078; p.plan = {off = Vector3(0, dice.randfn(0.0, slack), dice.randfn(0.0, slack))} # nobody reads a shot perfectly, least of all a hard one
				var c := _read(p, own, f)
				if not c.is_empty(): c.at += p.plan.off; c.at.y = maxf(c.at.y, 0.11); return _stop(p, c, f)
		else: p.seen = 0.0; p.plan = {}
		var mate := nearest(p.side, b); var foe := nearest(1 - p.side, b); var meet := _meet(p)
		if (own - meet).length() < 15.0 and sim.vel.length() < 11.0 and (foe.position - meet).length() > (p.position - meet).length() + 0.6 and (mate.position - meet).length() > 0.8: p.face = Vector3.ZERO; return _loose(p)
	else: p.seen = 0.0; p.plan = {}
	var out := clampf((b - own).length() * 0.10, 0.9, 4.0); var o := owner_of_ball
	if o and o.side != p.side: # a man through on goal: come out and make it small, then go down at his feet
		var d := (b - own).length(); var cover := nearest(p.side, b.lerp(own, 0.35))
		var alone := (cover.position - b).length() > 3.0 or (cover.position - own).length() > d
		p.press = 0.9 if alone and d < 19.0 and absf(b.z - 34.0) < 15.0 else p.press # once he comes he keeps coming
		if p.press > 0.0: out = clampf(d * 0.46, 1.2, 7.5)
		if (b - p.position).length() < 1.9 and p.cool <= 0.0 and (b - flat(o.position)).length() > 0.62: p.cool = 2.0; p.dive(sim.pos + o.facing * o.pace * 0.25, 0.27); return Vector3.ZERO
	var spot := own + (b - own).normalized() * out; spot.x = own.x + maxf((spot.x - own.x) * f, 0.7) * f; var go := spot - p.position
	if go.length() > 5.0: p.face = Vector3.ZERO; return go.normalized() * 5.5
	return (go * 3.2).limit_length(3.4) if go.length() > 0.08 else Vector3.ZERO

func _read(p: Player, own: Vector3, f: float) -> Dictionary: ## where and when the ball reaches him
	var q := BallSim.new(); q.pos = sim.pos; q.vel = sim.vel; q.spin = sim.spin; q.rolling = sim.rolling; var plane := p.position.x + 0.30 * f; var t := 0.0
	while t < 1.7:
		var was := q.pos; for k in 5: q.step()
		t += 5.0 / 240.0
		if (q.pos.x - plane) * f <= 0.0 and (was.x - plane) * f > 0.0:
			var line := q.pos.z + q.vel.z / maxf(absf(q.vel.x), 1.0) * absf(plane - own.x)
			return {at = q.pos, t = t} if absf(line - 34.0) < 4.3 and q.pos.y < 3.1 else {}
		if _shot_by < 0 and q.vel.y < 0.0 and q.pos.y < 2.45 and q.pos.y > 2.2 and (flat(q.pos) - own).length() < 7.5 and (flat(q.pos) - p.position).length() < t * 4.6 + 0.4 and sim.pos.y > 1.6: return {at = q.pos, t = t, high = true}
	return {}

func _stop(p: Player, c: Dictionary, f: float) -> Vector3:
	var to: Vector3 = c.at; var t: float = c.t; var off := to.z - p.position.z; var d := flat(to - p.position)
	if c.has("high"): # a cross: go and take it at its highest point
		if t < 0.32 and d.length() < 1.0: p.grab = to; p.act("claim", d / 0.32); return Vector3.ZERO
		if d.length() > 1.2: p.face = Vector3.ZERO
		return d.normalized() * minf(d.length() / maxf(t - 0.25, 0.1), 5.5)
	if absf(off) < 0.55:
		if t < 0.32: p.grab = to; p.act("scoop" if to.y < 0.55 else "gather" if to.y < 1.65 else "claim", Vector3(0, 0, off / 0.32)); return Vector3.ZERO
		return Vector3(0, 0, clampf(off / t, -3.2, 3.2))
	if t > 0.50 + maxf(absf(off) - 2.0, 0.0) * 0.12: return Vector3(0, 0, signf(off) * 2.4) # quick feet first
	if absf(off) < 3.7: p.turn_to(Vector3(f, 0, 0), 0.8); p.dive(to, t)
	return Vector3.ZERO

## A save: the ball meets the real position of the gloves or the body.
func _save() -> void:
	if _reset > 0.0 or _shot_by < 0 and sim.vel.length() < 6.0 and sim.pos.y < 1.6: return
	for p: Player in [squad[0], squad[11]]:
		if flat(sim.pos - p.position).length() > 3.2 or p.holding or p.side == _last and _free > 0.0: continue
		var l: Vector3 = p.bone("hand_L"); var r: Vector3 = p.bone("hand_R"); var up := p.diving > 0.0 or p.doing in ["scoop", "gather", "claim"]; var gap := minf((sim.pos - l).length(), (sim.pos - r).length()) if up else 9.0; var hit := gap < 0.24; var v := sim.vel.length()
		if not hit: # chest, thighs, or a trailing leg
			for s in [["hips", "head"], ["hips", "foot_L"], ["hips", "foot_R"]]:
				var a: Vector3 = p.bone(s[0]); var e: Vector3 = p.bone(s[1]) - a; var k := clampf((sim.pos - a).dot(e) / e.length_squared(), 0.0, 1.0)
				if (sim.pos - a - e * k).length() < 0.26: hit = true
			if not hit: continue
			if sim.vel.dot(p.position - sim.pos) < 0.0: continue
		var clean := 0.94 if p.doing != "" and gap < 0.24 else 0.80 if v < 15.0 else 0.35 if v < 20.0 else 0.08
		play("touch", 10.0); _shot_by = -1; _path_age = 9.0; p.seen = 0.0
		if gap < 0.24 and v < 26.0 and dice.randf() < clean: p.grab = sim.pos; p.holding = true; sim.vel = Vector3.ZERO; take(p); p.think = 2.6 if p.diving > 0.0 else 1.6; play("clap"); return
		var f := fwd(p.side); var away := signf(sim.pos.z - 34.0) if absf(sim.pos.z - 34.0) > 0.6 else signf(dice.randf() - 0.5) # push it wide, never back into the middle
		sim.vel = Vector3(f * dice.randf_range(-1.5, 3.0) if v > 14.0 else f * dice.randf_range(2.0, 4.5), dice.randf_range(0.8, 3.2), away * dice.randf_range(4.5, 8.0)); sim.rolling = false; _last = p.side; _free = 0.12; play("ooh"); return

# ---- balls in the air
func _heads(dt: float) -> void:
	for a: Dictionary in _air.duplicate():
		a.t -= dt; var p: Player = a.by
		if a.t > 0.05: continue
		if (sim.pos - p.bone("head") - Vector3(0, 0.12, 0)).length() < 0.50: _air.clear(); _nod(p); return
		if a.t < -0.12: _air.erase(a)
	if sim.rolling or sim.pos.y < 0.9 or _reset > 0.0 or _free > 0.0: return
	var q := sim.pos + sim.vel * 0.3 + Vector3(0, -4.9 * 0.09, 0)
	if q.y < 1.55 or q.y > 2.55: return
	for s in 2:
		var p := nearest(s, q)
		if p.idle_() and p.cool <= 0.0 and flat(q - p.position).length() < 1.5: p.cool = 1.1; p.turn_to(flat(sim.pos - p.position), 0.8); p.act("header", (flat(q - p.position) - p.facing * 0.12) / 0.3); _air.append({by = p, t = 0.31})

func _nod(p: Player) -> void:
	var goal := goal_of(p.side); var f := fwd(p.side); var d := flat(goal - p.position); _last = p.side; _free = 0.15; _scorer = p; _target = null; _path_age = 9.0; play("pass", 2.0); sim.rolling = false
	if d.length() < 17.0: var to := goal + Vector3(0, dice.randf_range(0.2, 2.2), dice.randf_range(-3.9, 3.9)) - sim.pos; var t := to.length() / dice.randf_range(12.0, 16.0); sim.vel = to / t + Vector3(0, 4.9 * t, 0); _shot_by = p.side
	elif (p.position.x * f) < -18.0: sim.vel = Vector3(f * dice.randf_range(9, 13), 6.0, signf(p.position.z - 34.0) * dice.randf_range(1.0, 5.0))
	else: var m := _choose(p, Vector3(f, 0, 0), 14.0); var to := flat(m.position - p.position); sim.vel = to.normalized() * clampf(to.length() * 0.9, 4.0, 11.0) + Vector3(0, 1.5, 0); _target = m; if m.side == 0: me = m
	sim.spin = Vector3.ZERO

func _carry(p: Player) -> Vector3: ## the other side on the ball
	var goal := flat(goal_of(p.side) - p.position); var f := fwd(p.side); var d := goal.normalized(); var wide := absf(p.position.z - 34.0) > 13.0; var foe := nearest(1 - p.side, p.position + d * 1.5); var off := flat(foe.position - p.position)
	if wide and goal.length() > 14.0: d = Vector3(f, 0, 0).lerp(d, smoothstep(26.0, 14.0, goal.length())).normalized()
	if p.think <= 0.0:
		p.think = 0.32; var block := off.length() < 2.2 and off.normalized().dot(goal.normalized()) > 0.8
		var kp := squad[0 if p.side == 1 else 11]; var ahead := false
		for q in squad: if q.side != p.side and q != kp and (q.position - p.position).dot(d) > -0.5 and (q.position - p.position).length() < 7.0: ahead = true
		if not ahead and goal.length() > 11.0 and goal.length() < 26.0 and not wide and flat(kp.position - p.position).length() > 6.5: return d * RUN # through on goal: take it closer
		if goal.length() < 21.0 and absf(goal.x) > 3.0 and absf(p.position.z - 34.0) < 14.0 and not block: shoot(p, dice.randf_range(0.2, 0.62), dice.randf_range(-1.1, 1.1)); return Vector3.ZERO
		if crossing(p) and absf(goal.x) < 15.0: cross(p); return Vector3.ZERO
		if off.length() < 3.4 and off.normalized().dot(d) > -0.2 and dice.randf() < 0.5 or dice.randf() < 0.07: give_pass(p, Vector3(f, 0, dice.randf_range(-0.9, 0.9)), dice.randf() < 0.2); return Vector3.ZERO
	var space := off.length()
	if space < 5.0 and off.normalized().dot(d) > 0.1: var s := signf(off.cross(d).y); d = (d + d.cross(Vector3.UP) * (s if s != 0.0 else 1.0) * 1.0).normalized()
	return d * (6.7 if space > 6.0 else 5.5) * p.swift()

func _poses() -> void: ## who is up on his toes and who can breathe
	for p in squad: p.resting = set_piece != "" or _reset > 0.0; p.alert = clampf(1.15 - (p.position - flat(sim.pos)).length() / 26.0, 0.0, 1.0) * (0.45 if p.resting else 1.0)

func _part() -> void: # keep bodies apart; a man cannot be shoved off the ball from behind
	for i in squad.size(): for j in i:
		var a := squad[i]; var b := squad[j]; var d := flat(a.position - b.position); var l := d.length()
		if l > 0.72 or l < 0.01: continue
		d *= (0.72 - l) / l; var ka := 0.5; var o := owner_of_ball
		if a == o or b == o:
			var other := b if a == o else a; var behind := (other.position - o.position).dot(o.facing) < 0.1; ka = (0.0 if a == o else 1.0) if behind else clampf(0.5 + (b.can.strength - a.can.strength) * 0.008, 0.2, 0.8)
			if other.side != o.side and behind: other.pace = minf(other.pace, o.pace)
			elif other.side != o.side: o.pace = minf(o.pace, 3.5)
		a.position += d * ka; b.position -= d * (1.0 - ka)

## The ball is pushed ahead once per stride with the right foot, then the player catches it up.
func _dribble(dt: float) -> void:
	var p := owner_of_ball
	if p.holding or set_piece == "throw": sim.pos = p.hands(); sim.vel = Vector3.ZERO; return
	if set_piece != "": return
	var k := clampf(p.pace / SPRINT, 0.0, 1.0); var f := fposmod(p.phase - 0.10, 1.0)
	var ahead: float = 0.42 + lerpf(0.05, 0.62, k) * (1.45 - p.can.dribbling * 0.0055) * (1.35 if p.burst > 0.0 else 1.0) * sin(PI * pow(f, 0.8)); var side := p.facing.cross(Vector3.UP)
	if not p.idle_(): ahead = 0.6
	var want := p.position + p.facing * ahead + side * 0.13; want.y = BallSim.REST_Y
	if f < _touch and p.pace > 1.0: play("touch", 4.0 * k)
	_touch = f
	var was := sim.pos; sim.pos = was.lerp(want, 1.0 - exp(-18.0 * dt)); sim.pos.y = BallSim.REST_Y; var d := sim.pos - was
	sim.vel = d / dt if dt > 0.0 else Vector3.ZERO; sim.rolling = true; sim.spin = Vector3.UP.cross(sim.vel) / BallSim.R
	if d.length() > 0.0001: sim.rot = (Quaternion(Vector3.UP.cross(d).normalized(), d.length() / BallSim.R) * sim.rot).normalized()

func to_far() -> bool: return _strike.to == null or _strike.has("lob")

func _swing(dt: float) -> void:
	_strike.t += dt; var k := clampf(_strike.t / _strike.lead, 0.0, 1.0); sim.pos = (_strike.from as Vector3).lerp(_strike.at, k * k * (3.0 - 2.0 * k)); sim.pos.y = lerpf(_strike.from.y, BallSim.REST_Y, k)
	if k < 1.0: return
	_scorer = _strike.by; play("kick" if to_far() else "pass"); var v: Vector3 = _strike.v; var to: Player = _strike.to; var lob: bool = _strike.has("lob")
	sim.strike(v, _spin(v, _strike.curl, null if lob else to) * (0.6 if lob or _strike.has("chip") else 1.0))
	var by: Player = _strike.by; _strike = {}; _gone(by, to); _shot_by = by.side if to == null and not lob else -1
	if to and not lob: sim.rolling = true; sim.vel.y = 0.0

func _pick_up() -> void:
	if _free > 0.0 or _reset > 0.0 or sim.pos.y > 1.25 or owner_of_ball: return
	var v := sim.vel.length()
	if v < 4.0: _shot_by = -1
	var best: Player = null; var near := REACH
	for p in squad:
		var d := flat(sim.pos - p.position).length()
		if d > near or not (p.idle_() or p == _target and p.diving <= 0.0): continue
		if p.side == _shot_by or v > (20.0 if p == _target else 13.0):
			if v > 13.0 and p.side != _last and d < 0.36: # struck by the ball
				sim.vel = Vector3(-sim.vel.x * 0.25, absf(sim.vel.y) * 0.4 + 1.5, sim.vel.z * 0.3 + dice.randf_range(-4, 4)); sim.rolling = false; _last = p.side; _shot_by = -1; _free = 0.15; _path_age = 9.0; play("pass"); return
			continue
		if sim.pos.y > 0.5 and d > 0.6: continue
		near = d; best = p
	if best == null: return
	if v > 8.5 and best.slot > 0 and dice.randf() < (v - 8.5) / 14.0 * (1.12 - best.can.dribbling * 0.009) * (1.0 + _crowded(best)): # a heavy first touch gets away from him
		sim.vel = (best.facing * 0.7 + flat(sim.vel).normalized()).normalized() * dice.randf_range(2.6, 4.2); sim.spin = Vector3.UP.cross(sim.vel) / BallSim.R; sim.rolling = true; sim.pos.y = BallSim.REST_Y; _free = 0.22; _target = best; _last = best.side; _shot_by = -1; _path_age = 9.0; play("touch", 8.0); return
	if best.slot == 0 and absf(best.position.x) > 36.0 and signf(best.position.x) == -fwd(best.side): best.grab = sim.pos; best.act("scoop"); best._at = 0.2; best.holding = true; take(best); best.think = 2.0
	else: take(best)

## Posts, bar and net.
func _frame() -> void:
	var e := signf(sim.pos.x); var x := sim.pos.x * e - 52.5; var z := sim.pos.z - 34.0
	if absf(x) < 0.4:
		if sim.pos.y < 2.5: _post(Vector3(x * e, 0, z - 3.72)); _post(Vector3(x * e, 0, z + 3.72))
		if absf(z) < 3.72: _post(Vector3(x * e, sim.pos.y - 2.5, 0))
	if x > BallSim.R and x < 2.4 and absf(z) < 3.66 and sim.pos.y < 2.44:
		if _reset <= 0.0:
			var s := 0 if e > 0 else 1; score[s] += 1; play("roar", 0.0 if s == 0 else -8.0); _reset = 5.2; set_piece = ""; _hero = _scorer if _scorer and _scorer.side == s else nearest(s, sim.pos); _next = {side = 1 - s, at = Vector3(0, 0, 34), centre = true}; _say("GOAL", "%s  %d'" % [CLUBS[s], int(clock / 60) + 1], s)
		var back := lerpf(2.0, 0.95, clampf(sim.pos.y / 2.4, 0, 1)) - BallSim.R
		if x > back:
			var net: ShaderMaterial = stage.nets[0 if e < 0 else 1].material_override; var punch := clampf(absf(sim.vel.x) / 22.0, 0, 1)
			if punch > 0.1: net.set_shader_parameter("hit", Vector4(0, sim.pos.y, z, punch)); create_tween().tween_property(net, "shader_parameter/hit", Vector4(0, sim.pos.y, z, 0), 0.7)
			sim.pos.x = (52.5 + back) * e; sim.vel = Vector3(-sim.vel.x * 0.04, minf(sim.vel.y, 0.0) * 0.3, sim.vel.z * 0.15); sim.spin *= 0.2
		if absf(z) > 3.5: sim.vel.z *= -0.1

func _post(n: Vector3) -> void:
	var l := n.length()
	if l < BallSim.R + 0.06 and l > 0.001 and sim.vel.dot(n) < 0.0: sim.pos += n / l * (BallSim.R + 0.06 - l); sim._bounce(n / l, 0.55, 0.25); sim.rolling = false

func _say(t: String, note: String, s: int) -> void: banner = t; banner_note = note; banner_side = s

## Out of play: the other side restarts from where it left the pitch.
func _bounds() -> void:
	if _reset > 0.0 or set_piece == "throw": return # in the hands it may lean over the line
	var p := sim.pos
	if absf(p.z - 34.0) < 3.66 and p.y < 2.44 and absf(p.x) < 55.0: return # through the goal mouth
	if absf(p.x) < 52.6 and p.z > -0.15 and p.z < 68.15: return
	owner_of_ball = null; _strike = {}; _throw = {}; set_piece = ""; var e := signf(p.x); var foe := 1 - _last
	if absf(p.x) >= 52.6: # over the end: whose goal is it?
		var attack := 0 if e > 0 else 1; var near := absf(p.z - 34.0) < 9.0
		if _last == attack:
			_next = {side = 1 - attack, at = Vector3(47.0 * e, 0, 34 + 5.0 * signf(p.z - 34.0)), kind = "goalkick"}; _reset = 1.6 if near else 1.0
			if _shot_by == attack and near: play("ooh", 3.0)
		else: _next = {side = attack, at = Vector3(52.1 * e, 0, 0.4 if p.z < 34.0 else 67.6), kind = "corner"}; _reset = 1.5; _say("CORNER", CLUBS[attack], attack)
	else: _next = {side = foe, at = Vector3(clampf(p.x, -51, 51), 0, 0.0 if p.z < 34.0 else 68.0), kind = "throw"}; _reset = 1.0

func _sync() -> void:
	ball.position = sim.pos; ball.quaternion = sim.rot; stage.track_ball(sim.pos)
	for m in ball_shade: m.position = sim.pos
	stage.body_shade(cam.position.distance_to(_look_at))

func _process(dt: float) -> void:
	_camera(1.0 - exp(-4.5 * dt)); _pace_check(dt)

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
			var to := flat(p.position - _hero.position); var ahead := to.dot(_hero.facing); p.visible = p == _hero or ahead < 0.6 or ahead > 7.0 or absf(to.dot(_hero.facing.cross(Vector3.UP))) > 2.6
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

# ---- pictures for checking: undrawn while playing, drawn only for each capture. Needs --fixed-fps 60.
func _grab(path: String) -> void:
	_sync(); _camera(1.0); RenderingServer.render_loop_enabled = true
	for i in 4: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path); print(path.get_file(), " tris ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)); RenderingServer.render_loop_enabled = false

func _go(n: int) -> void: for i in n: _physics_process(1.0 / 60.0); _camera(0.08)

func _shots(dir: String) -> void:
	RenderingServer.render_loop_enabled = false; set_physics_process(false); set_process(false); demo = true; dice.seed = 3; var t := "d_" if "--day" in OS.get_cmdline_user_args() else "g_"
	if t == "d_": _swap_light()
	hud._finger = {0: "stick"}; hud._origin = Vector2(200, 540); hud.stick = Vector2(0.9, -0.25); _go(100)
	for v in VIEWS: show_view(v); _look_at = flat(me.position if v != "Broadcast" else sim.pos) + (Vector3(0, 1, 0) if v == "Close" else Vector3.ZERO); await _grab(dir + "/" + t + v + ".png")
	restart(0, Vector3(33, 0, 38)); show_view("Broadcast"); _look_at = sim.pos; hud.stick = Vector2(0.9, 0.1); _go(20); hud.power = 0.6; _press("west"); shoot(me, 0.6, 0.4); _go(17)
	show_view("Close"); _look_at = me.position + Vector3(0, 1, 0); await _grab(dir + "/" + t + "Strike.png")
	hud.power = 0.0; show_view("Broadcast"); _go(62); await _grab(dir + "/" + t + "Goal.png"); _go(130); await _grab(dir + "/" + t + "Scorer.png")
	kick_off(1); hud.stick = Vector2(0.5, 0.2); _go(150); await _grab(dir + "/" + t + "Defend.png"); get_tree().quit()
