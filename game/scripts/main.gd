extends Node3D
## The match: two small sides, one ball, a broadcast camera and touch controls.
const BallSim := preload("res://scripts/ball_sim.gd")
const Stage := preload("res://scripts/stage.gd")
const Player := preload("res://scripts/player.gd")
const Hud := preload("res://scripts/hud.gd")
const VIEWS := ["Broadcast", "Close", "Player"]
const CLUBS := ["VDN", "KST"]
const COLOURS := [Color(0.05, 0.55, 0.36), Color(0.84, 0.72, 0.42)]
const NAMES := [["ADDAE", "OSEI", "MBEKI", "LINDQVIST", "RUANO", "TAVARES", "KEITA", "BRANDT", "NAKO", "SOLEKO", "MARSH"], ["STROM", "HALDEN", "VARGA", "ILIC", "PERRIN", "OKORO", "SANTIN", "WOLFE", "DEMBA", "DUARTE", "REYES"]]
const NUMBERS := [[1, 2, 4, 5, 3, 8, 6, 14, 7, 10, 11], [1, 2, 5, 4, 3, 8, 6, 16, 7, 9, 11]]
const SHAPE := [Vector2(-50, 0), Vector2(-28, -21), Vector2(-32, -7), Vector2(-32, 7), Vector2(-28, 21), Vector2(-12, -13), Vector2(-18, 0), Vector2(-12, 13), Vector2(7, -21), Vector2(12, 0), Vector2(7, 21)] ## 4-3-3, attacking +x
const RUN := 5.2
const SPRINT := 7.3
const REACH := 0.95
const MATCH := 360.0           ## real seconds for 90 minutes
var sim := BallSim.new()
var stage: Node3D
var ball: MeshInstance3D
var ball_shade: Array[MeshInstance3D] = []
var cam := Camera3D.new()
var hud := Hud.new()
var view := "Broadcast"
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
	for n in ["crowd", "goal", "kick", "touch"]:
		var a := AudioStreamPlayer.new(); a.stream = load("res://assets/sound/%s.wav" % n); a.volume_db = {crowd = -13.0, goal = -4.0, kick = -5.0, touch = -14.0}[n]; add_child(a); sounds[n] = a
	var bed: AudioStreamWAV = sounds.crowd.stream; bed.loop_mode = AudioStreamWAV.LOOP_FORWARD; bed.loop_end = int(bed.get_length() * bed.mix_rate); sounds.crowd.play()
	_shadows(); cam.near = 0.05; cam.far = 400.0; add_child(cam); cam.make_current()
	_ui(); kick_off(0); show_view("Broadcast")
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
	layer.add_child(hud); hud.pressed.connect(_press); hud.released.connect(_release)
	var pause := _button("II", 60); layer.add_child(pause); pause.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 28); pause.offset_left -= hud.safe; pause.offset_right -= hud.safe; pause.pressed.connect(_pause)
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

func _button(t: String, w: float) -> Button:
	var b := Button.new(); b.text = t; b.custom_minimum_size = Vector2(w, 60); b.focus_mode = Control.FOCUS_NONE; b.add_theme_font_override("font", hud.bold); b.add_theme_font_size_override("font_size", 28)
	for s in ["normal", "hover", "pressed"]:
		var box := StyleBoxFlat.new(); box.bg_color = Color(1, 1, 1, 0.09 if s != "pressed" else 0.3); box.content_margin_left = 18; b.add_theme_stylebox_override(s, box)
	return b

func _label() -> void:
	var c := menu.get_child(0); (c.get_node("Camera") as Button).text = "Camera:  " + view; (c.get_node("Light") as Button).text = "Kick-off:  " + ("Night" if stage.night else "Day")

func _pause() -> void:
	var on := not get_tree().paused; get_tree().paused = on; hud.let_go(); menu.visible = on; _specs(); menu.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)

func _swap_light() -> void:
	var was: bool = stage.night
	remove_child(stage); stage.queue_free(); stage = Stage.new(); stage.night = not was; add_child(stage); _shadows(); show_view(view)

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
	var s: Vector2 = SHAPE[p.slot]; var f := fwd(p.side); var lift := 7.0 if _last == p.side else -4.0
	return Vector3(clampf(sim.pos.x * 0.55 + (s.x + lift) * f, -46, 46), 0, clampf(34 + (sim.pos.z - 34) * 0.38 + s.y * f * (1.1 if _last == p.side else 0.8), 3, 65))

func _close_up(on: bool) -> void: ## long-lens shot of the scorer, background out of focus
	_hero_on = on; hud.visible = not on
	if _lens == null: _lens = stage.lens(cam, 4.2)
	_lens.visible = on
	_combed = null
	if _hero: _hero.groom(on); _hero.busy = false; _hero.cheer(on)
	if not on:
		for p in squad: p.visible = true
	if on: _look_at = _hero.eyes()
	else: _hero = null; _look_at = flat(sim.pos)

func kick_off(s: int) -> void: restart(s, Vector3(0, 0, 34), true)

func restart(s: int, at: Vector3, centre := false) -> void:
	if _hero_on: _close_up(false)
	_hero = null
	sim = BallSim.new(); sim.pos = Vector3(at.x, BallSim.REST_Y, at.z); _strike = {}; _free = 0.0; _reset = 0.0; _next = {}; banner = ""; _target = null; _last = s; _shot_by = -1; _hold = 1.2
	var taker := squad[s * 11 + 9] if centre else nearest(s, at)
	for p in squad:
		p.busy = false
		if p.diving > 0.0: p.diving = 1.75; p.move(Vector3.ZERO, 0.01)
		if centre:
			var q: Vector2 = SHAPE[p.slot]; p.position = Vector3(minf(q.x - 6.0, -10.0 if p.side != s and p.slot > 7 else -2.0) * fwd(p.side), 0, 34 + q.y * fwd(p.side)); p.pace = 0.0; p.turn_to(Vector3(fwd(p.side), 0, 0), 1.0)
		if p == taker: p.position = flat(sim.pos) - Vector3(0.6 * fwd(s), 0, 0); p.pace = 0.0; p.turn_to(Vector3(fwd(s), 0, 0), 1.0)
		elif p.side != s and flat(p.position - sim.pos).length() < 6.0: p.position += flat(p.position - sim.pos).normalized() * 6.0
		p.move(Vector3.ZERO, 0.0)
	owner_of_ball = taker; me = taker if s == 0 else nearest(0, sim.pos)
	if centre: _look_at = sim.pos

# ---- controls
func wish() -> Vector3:
	var s := hud.stick
	if s == Vector2.ZERO: return Vector3.ZERO
	var f := -cam.global_basis.z; f.y = 0; f = f.normalized(); return (Vector3(-f.z, 0, f.x) * s.x - f * s.y).limit_length(1.0)

func _press(slot: String) -> void:
	if owner_of_ball == me:
		if slot == "south": give_pass(me, wish() if hud.stick else me.facing)
		if slot == "north": give_pass(me, wish() if hud.stick else me.facing, true)
	elif slot == "north": me = nearest(0, sim.pos, me)
	elif slot == "west": tackle(me, 0.8)

func _release(slot: String, power: float) -> void:
	if slot == "west" and power > 0.0 and owner_of_ball == me: shoot(me, power, wish().z if hud.stick else 0.0)

func give_pass(p: Player, aim: Vector3, through := false) -> void:
	if owner_of_ball != p or p.busy: return
	var best: Player = null; var top := -INF
	for q in squad:
		if q == p or q.side != p.side or q.slot == 0: continue
		var d := flat(q.position - p.position); var v := d.normalized().dot(aim.normalized()) * 22.0 - d.length() * 0.3
		var foe := nearest(1 - p.side, p.position + d * 0.6); v -= maxf(0.0, 4.0 - flat(foe.position - p.position - d * 0.6).length()) * (3.0 if p.side == 1 else 0.6)
		if v > top: top = v; best = q
	var to := flat(best.position + best.facing * best.pace * 0.6 + (Vector3(7.0 * fwd(p.side), 0, 0) if through else Vector3.ZERO) - p.position)
	_begin(p, to.normalized(), clampf(sqrt(30.0 + 2.0 * 1.35 * to.length()) + to.length() * 0.22, 8.0, 21.0), 0.02, 0.0, best)

func shoot(p: Player, power: float, aside: float) -> void:
	if owner_of_ball != p or p.busy: return
	var to := flat(p_goal(p.side, aside) - p.position)
	_begin(p, to.normalized(), lerpf(17.0, 30.0, power), 0.0, clampf(aside * 14.0, -14.0, 14.0) * fwd(p.side), null)
	var way := flat(p_goal(p.side, aside) - _strike.at); _strike.v = _aimed(way, lerpf(17.0, 30.0, power), lerpf(0.3, 2.1, minf(power / 0.85, 1.0)) + maxf(power - 0.85, 0.0) * 9.0, _strike.curl)

func p_goal(s: int, aside: float) -> Vector3: return goal_of(s) + Vector3(0, 0, clampf(aside * 3.4, -3.1, 3.1))

## Finds the launch angle whose real flight, drag and backspin included, crosses the goal line at `high`.
func _aimed(way: Vector3, v: float, high: float, curl: float) -> Vector3:
	var dir := way.normalized(); var lo := 0.0; var hi := 0.6
	for i in 9:
		var mid := (lo + hi) * 0.5; var b := BallSim.new(); var out := (dir + Vector3.UP * mid).normalized() * v; b.strike(out, _spin(out, curl, null))
		while b.pos.length() < way.length() and b.pos.y > 0.05 and not b.rolling and b.vel.length() > 3.0: for k in 4: b.step()
		if b.pos.length() < way.length() - 0.5 or b.pos.y < high: lo = mid
		else: hi = mid
	return (dir + Vector3.UP * (lo + hi) * 0.5).normalized() * v

func _spin(v: Vector3, curl: float, to: Player) -> Vector3: return v.normalized().cross(Vector3.UP) * (22.0 if to == null else -v.length() / BallSim.R) + Vector3.UP * curl * 4.0

func _begin(p: Player, dir: Vector3, speed: float, loft: float, curl: float, to: Player) -> void:
	var lead := 0.30 if to == null else 0.22
	_strike = {t = 0.0, lead = lead, from = sim.pos, at = p.strike(dir, lead, 1.0 if to == null else 1.2), v = (dir + Vector3.UP * loft).normalized() * speed, curl = curl, to = to, by = p}

func tackle(p: Player, chance: float) -> void:
	if _tackle > 0.0 and p == me: return
	if p == me: _tackle = 0.7
	var d := flat(sim.pos - p.position); p.pace = maxf(p.pace, 6.4); p.turn_to(d, 0.6)
	if owner_of_ball == null or owner_of_ball.side == p.side or _hold > 0.0 or d.length() > 1.5 or not _strike.is_empty(): return
	if dice.randf() < chance: take(p); sounds.kick.play()

func take(p: Player) -> void:
	owner_of_ball = p; _last = p.side; _hold = 0.9; _target = null; _shot_by = -1; p.think = 0.6
	me = p if p.side == 0 and p.slot > 0 else nearest(0, sim.pos)

# ---- the frame
func _physics_process(dt: float) -> void:
	_free = maxf(_free - dt, 0.0); _tackle = maxf(_tackle - dt, 0.0); _hold = maxf(_hold - dt, 0.0)
	if _reset > 0.0:
		_reset -= dt
		if _hero and _reset < 4.2 and not _hero_on: _close_up(true)
		if _reset <= 0.0:
			if _next.is_empty(): kick_off(0)
			else: restart(_next.side, _next.at, _next.get("centre", false))
	else:
		clock += dt * 5400.0 / MATCH
		if clock >= 5400.0: _say("FULL TIME", "%s %d  %d %s" % [CLUBS[0], score[0], score[1], CLUBS[1]], 0); clock = 0.0; _reset = 6.0; _next = {}; score = [0, 0]
	hud.attacking = owner_of_ball != null and owner_of_ball.side == 0 or owner_of_ball == null and _last == 0
	var chase := [nearest(0, sim.pos), nearest(1, sim.pos)]
	for p in squad:
		var go := _mine(p) if p == me else _think(p, dt, chase)
		if go.length() > 6.0: p.stamina = maxf(p.stamina - dt * 0.035, 0.0)
		else: p.stamina = minf(p.stamina + dt * 0.012, 1.0)
		p.move(go, dt)
	_part()
	if not _strike.is_empty(): _swing(dt)
	elif owner_of_ball: _dribble(dt)
	else:
		for i in 8: sim.advance(dt / 8.0); _frame(); _save() # small steps so posts are never skipped
		_pick_up()
	for p in squad: p.position = p.position.clamp(Vector3(-56, 0, -2.2), Vector3(56, 0, 70.2))
	_bounds(); _sync()

func _loose(p: Player) -> Vector3: ## run onto a free ball
	var d := flat(sim.pos + sim.vel * 0.35 - p.position); return d.normalized() * minf(6.4, d.length() * 4.0) if d.length() > 0.3 else Vector3.ZERO

func _mine(p: Player) -> Vector3:
	if hud.stick: return wish() * (lerpf(6.2, SPRINT, p.stamina) if hud.held("east") else RUN)
	if owner_of_ball == null and _reset <= 0.0: return _loose(p)
	if hud.held("south") and owner_of_ball and owner_of_ball.side == 1: return _press_ball(p)
	return Vector3.ZERO

func _press_ball(p: Player) -> Vector3:
	var o := owner_of_ball; var at := flat(sim.pos) + o.facing * minf(o.pace * 0.35, 1.8); return (at - p.position).limit_length(1.0) * 6.6

func _think(p: Player, dt: float, chase: Array) -> Vector3:
	p.think -= dt
	if p.slot == 0: return _keep(p, dt)
	var home := flat(post(p) - p.position); var stroll := home.normalized() * clampf(home.length() * 0.9, 3.4, 6.2) if home.length() > (1.2 if p.pace > 0.5 else 3.5) else Vector3.ZERO
	if _reset > 0.0: return stroll * 0.5
	if owner_of_ball == p: return _carry(p)
	if owner_of_ball == null and _strike.is_empty() and (p == _target or p == chase[p.side] and not (p.side == 0 and me == _target)): return _loose(p)
	if owner_of_ball and owner_of_ball.side != p.side:
		var helper: bool = hud.held("south") and p == nearest(0, sim.pos, me)
		var danger := p.side == 0 and p != me and p == nearest(0, sim.pos, me) and flat(goal_of(1) - sim.pos).length() < 34.0
		if p == chase[p.side] and p.side == 1 or helper or danger:
			if flat(sim.pos - p.position).length() < 1.15 and p.think <= 0.0: p.think = 0.75; tackle(p, 0.35)
			return _press_ball(p) * 0.88
	if stroll == Vector3.ZERO and p.pace < 0.5: p.turn_to(sim.pos - p.position, 1.0 - exp(-4.0 * dt))
	return stroll

## Goalkeeper: narrows the angle, dives at shots he can see coming, then plays out to a defender.
func _keep(p: Player, dt: float) -> Vector3:
	var own := goal_of(1 - p.side); var f := fwd(p.side); var ball_at := flat(sim.pos)
	if owner_of_ball == p:
		if p.think <= 0.0: give_pass(p, Vector3(f, 0, dice.randf_range(-1, 1)))
		return Vector3.ZERO
	var spot := own + (ball_at - own).normalized() * clampf((ball_at - own).length() * 0.10, 0.7, 4.0); spot.x = own.x + maxf((spot.x - own.x) * f, 0.6) * f
	if owner_of_ball == null and _strike.is_empty():
		var vx := -sim.vel.x * f; var gap := (sim.pos.x - p.position.x) * f
		if vx > 8.0 and gap > 0.0 and gap / vx < 0.50 and p.think <= 0.0:
			var t := gap / vx; var z := sim.pos.z + sim.vel.z * t; var y := maxf(sim.pos.y + sim.vel.y * t - 4.9 * t * t, 0.1); var off := z - p.position.z
			if absf(off) < 3.2 and y < 2.9: p.turn_to(Vector3(f, 0, 0), 1.0); p.think = 2.2; p.dive(signf(off) * -f, absf(off) * dice.randf_range(0.45, 1.05), y * dice.randf_range(0.75, 1.1)); return Vector3.ZERO
		if sim.vel.length() < 9.0 and flat(sim.pos - own).length() < 13.0 and flat(sim.pos - nearest(1 - p.side, sim.pos).position).length() > flat(sim.pos - p.position).length(): return _loose(p)
	var d := flat(spot - p.position)
	if d.length() < 0.25: p.turn_to(sim.pos - p.position, 1.0 - exp(-8.0 * dt)); return Vector3.ZERO
	return d.normalized() * clampf(d.length() * 3.0, 0.7, 5.0)

## A save: the ball meets the gloves or body of a keeper.
func _save() -> void:
	if _reset > 0.0: return
	for p in [squad[0], squad[11]]:
		if absf(sim.pos.x - p.position.x) > 1.2 or sim.vel.x * fwd(p.side) > 0.0: continue
		var h: Vector3 = p.hands() if p.diving > 0.0 else p.position + Vector3(0, clampf(sim.pos.y, 0.2, 2.1), 0); var root: Vector3 = p.position + Vector3(0, 0.9 if p.diving < 0.1 else 0.5, 0)
		var k := clampf((sim.pos - root).dot(h - root) / maxf((h - root).length_squared(), 0.01), 0.0, 1.0); var near: Vector3 = root + (h - root) * k
		if (sim.pos - near).length() > 0.34: continue
		sounds.touch.play(); _shot_by = -1
		if sim.vel.length() < 17.0 and dice.randf() < 0.7: take(p); p.think = 1.8; return
		sim.vel = Vector3(-sim.vel.x * dice.randf_range(0.10, 0.30), dice.randf_range(0.5, 3.0), sim.vel.z * 0.3 + signf(sim.pos.z - 34.0) * dice.randf_range(2.0, 6.0)); sim.rolling = false; _last = p.side; return

func _carry(p: Player) -> Vector3: ## the other side on the ball
	var goal := flat(goal_of(p.side) - p.position); var foe := nearest(1 - p.side, p.position); var off := flat(foe.position - p.position)
	if p.think <= 0.0:
		p.think = 0.5
		if goal.length() < 19.0 and absf(goal.x) > 3.0: shoot(p, dice.randf_range(0.15, 0.6), dice.randf_range(-1.5, 1.5)); return Vector3.ZERO
		if off.length() < 2.6 and dice.randf() < 0.55: give_pass(p, Vector3(fwd(p.side), 0, dice.randf_range(-0.8, 0.8))); return Vector3.ZERO
	var d := goal.normalized()
	if off.length() < 5.0 and off.normalized().dot(d) > 0.2: d = (d + Vector3(0, 0, -signf(off.z + 0.01)) * 0.9).normalized()
	return d * 5.0

func _part() -> void: # keep bodies apart
	for i in squad.size(): for j in i:
		var d := flat(squad[i].position - squad[j].position); var l := d.length()
		if l < 0.7 and l > 0.01: d *= (0.7 - l) * 0.5 / l; squad[i].position += d; squad[j].position -= d

## The ball is pushed ahead once per stride with the right foot, then the player catches it up.
func _dribble(dt: float) -> void:
	var p := owner_of_ball
	if p.diving > 0.0: sim.pos = sim.pos.lerp(p.hands() * Vector3(1, 0.4, 1) + Vector3(0, 0.1, 0), 0.4); sim.vel = Vector3.ZERO; return
	var k := clampf(p.pace / SPRINT, 0.0, 1.0); var f := fposmod(p.phase - 0.10, 1.0)
	var ahead := 0.42 + lerpf(0.05, 0.62, k) * sin(PI * pow(f, 0.8)); var side := p.facing.cross(Vector3.UP)
	var want := p.position + p.facing * ahead + side * 0.13; want.y = BallSim.REST_Y
	if f < _touch and p.pace > 1.0: sounds.touch.play()
	_touch = f
	var was := sim.pos; sim.pos = was.lerp(want, 1.0 - exp(-18.0 * dt)); sim.pos.y = BallSim.REST_Y; var d := sim.pos - was
	sim.vel = d / dt if dt > 0.0 else Vector3.ZERO; sim.rolling = true; sim.spin = Vector3.UP.cross(sim.vel) / BallSim.R
	if d.length() > 0.0001: sim.rot = (Quaternion(Vector3.UP.cross(d).normalized(), d.length() / BallSim.R) * sim.rot).normalized()

func _swing(dt: float) -> void:
	_strike.t += dt; var k := clampf(_strike.t / _strike.lead, 0.0, 1.0); sim.pos = (_strike.from as Vector3).lerp(_strike.at, k * k * (3.0 - 2.0 * k)); sim.pos.y = BallSim.REST_Y
	if k < 1.0: return
	_scorer = _strike.by; sounds.kick.play(); var v: Vector3 = _strike.v; var to: Player = _strike.to
	sim.strike(v, _spin(v, _strike.curl, to))
	owner_of_ball = null; _free = 0.30; _target = to; _last = _strike.by.side; _shot_by = _last if to == null else -1
	if to: sim.rolling = true; sim.vel.y = 0.0
	if to and to.side == 0: me = to
	_strike = {}

func _pick_up() -> void:
	if _free > 0.0 or _reset > 0.0 or sim.pos.y > 0.7: return
	if sim.vel.length() < 4.0: _shot_by = -1
	var best: Player = null; var near := REACH
	for p in squad:
		var d := flat(sim.pos - p.position).length()
		if d < near and not p.busy and p.diving <= 0.0 and p.side != _shot_by and (sim.vel.length() < 16.0 or p == _target): near = d; best = p
	if best: take(best)

## Posts, bar and net.
func _frame() -> void:
	var e := signf(sim.pos.x); var x := sim.pos.x * e - 52.5; var z := sim.pos.z - 34.0
	if absf(x) < 0.4:
		if sim.pos.y < 2.5: _post(Vector3(x * e, 0, z - 3.72)); _post(Vector3(x * e, 0, z + 3.72))
		if absf(z) < 3.72: _post(Vector3(x * e, sim.pos.y - 2.5, 0))
	if x > BallSim.R and x < 2.4 and absf(z) < 3.66 and sim.pos.y < 2.44:
		if _reset <= 0.0:
			var s := 0 if e > 0 else 1; score[s] += 1; sounds.goal.play(); _reset = 5.2; _hero = _scorer if _scorer and _scorer.side == s else nearest(s, sim.pos); _next = {side = 1 - s, at = Vector3(0, 0, 34), centre = true}; _say("GOAL", "%s  %d'" % [CLUBS[s], int(clock / 60) + 1], s)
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
	if _reset > 0.0: return
	var p := sim.pos
	if absf(p.z - 34.0) < 3.66 and p.y < 2.44 and absf(p.x) < 55.0: return # through the goal mouth
	if absf(p.x) < 52.6 and p.z > -0.15 and p.z < 68.15: return
	owner_of_ball = null; _strike = {}; _reset = 0.9; var ends := absf(p.x) >= 52.6
	_next = {side = 1 - _last, at = Vector3(signf(p.x) * (46.0 if (1 - _last == 1) == (p.x > 0) else 50.0) if ends else p.x, 0, clampf(p.z, 1.0, 67.0) if not ends else (28.0 if p.z < 34 else 40.0))}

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
		_look_at = _look_at.lerp(e, clampf(k * 2.0, 0, 1)); var f := _hero.facing; cam.position = _hero.position + Vector3(0, 1.55, 0) + f * 4.0 + f.cross(Vector3.UP) * 1.2; cam.look_at(_look_at + Vector3(0, -0.10, 0)); cam.fov = lerpf(10.0, 14.0, clampf(_reset / 4.2, 0, 1)); stage.grow_blades(cam.position, 0.0); return
	match view:
		"Broadcast": # high side-on camera on the halfway side, following play
			var f := flat(sim.pos); f.x = clampf(f.x + (owner_of_ball.facing.x * 3.0 if owner_of_ball else 0.0), -41, 41); f.z = clampf(f.z, 12, 54); _look_at = _look_at.lerp(f, k)
			cam.position = _look_at + Vector3(0, 12.5, 27); cam.look_at(_look_at + Vector3(0, 0.4, -4.0)); cam.fov = 31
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
