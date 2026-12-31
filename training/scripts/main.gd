extends Node3D
## Stage 5: passing between two men. PASS finds the team mate if the stick is let go or points his way; he plays it back. WARM UP starts the exercises, and goes on to the next one; the stick ends them. Left thumb runs him and aims; hold PASS or SHOOT for power and let go; FOOT chooses the foot; he picks up any ball he runs to. CAMERA, SLOW and BALL are for judging.
var man: Runner
var ball: Ball
var cam := Camera3D.new()
var view := 6
var warm := Warmup.new()
var balls: Array[Ball] = []
var homes := PackedVector3Array()
var goal := Goal.new()
var sounds := Sounds.new()
var mate: Runner
var pals: Array[Pal] = []
var cross := Cross.new(self)
var duel := Duel.new(self)
var duelling := false ## one against one: his team mate runs with the ball and he takes it off him
var keeper := Keeper.new(self)
var fives := Fives.new(self)
var league := League.new(self)
var pitch: Pitch
var ground := Ground.new() ## the stadium round it
var driven := false ## a check leads him instead of the thumb
var keeping := false ## shots at a goalkeeper: his team mate is in goal
var high := false ## high balls instead of passes along the ground
var _line := 0.0 ## the way from him to his team mate, for the camera
var _free := 0.0 ## seconds the ball has been nobody's
var _warmed := -1
var drill := "pass" ## what he does by himself: "pass" with his team mate, "warm" = warms up, "shoot", or "run"
var bare := false ## the ball was taken away on purpose
var _hold := ""
var _charge := 0.0
var _sheet := Panel.new() ## the list of his moves
var _rows := {}
const OWNER := "user://player.cfg" ## what the owner of this player chose for him
var _rush := false ## he was sprinting when PASS was pressed
var _ran := 9.0 ## seconds since SPRINT was let go: one thumb does both
const STYLES := ["SAFE", "MIXED", "FLAIR"]
var _turns := 0
var _gone := {}
var bar := Panel.new()
var slow := 1.0
var _stick := -1
var _from := Vector2.ZERO
var _thumb := Vector2.ZERO ## the stick on the screen; what it means on the pitch follows the camera
var _idle := 80.0 ## seconds since anyone touched it; he trains by himself until then
var _demo := 0.0
var _swing := 0.0
var _look := Vector3(0, 1, 0)
var _worst := 0.0
var _since := 0.0
var _cost := 0.0
var info := Label.new()
var ring: Panel
var knob: Panel
var _buttons := {}
var word := Label.new() ## says how the last turn was timed
var _said := 0
const GIFTS := [60, 75, 90]
var _gift := 1
const VIEWS := ["Shot", "Side", "Match", "Behind", "Front", "Warm-up", "Pass", "Close"]
const FEET := ["ANY FOOT", "LEFT", "RIGHT"]
## a training run: seconds, direction in degrees (0 = right, 90 = up the pitch), push, sprint
const PLAN := [[2.0, 0, 0.0, false], [2.5, 0, 0.35, false], [2.5, 0, 0.75, false], [3.0, 0, 1.0, false], [3.5, 0, 1.0, true], [2.5, 0, 0.0, false], [2.5, 180, 1.0, false], [1.5, 215, 1.0, false], [1.5, 150, 1.0, false], [2.5, 180, 1.0, true], [2.2, 0, 1.0, false], [1.8, 90, 1.0, false], [1.8, 180, 0.9, false], [1.8, 270, 0.9, false], [2.5, 0, 0.0, false]]

func _ready() -> void:
	if OS.has_feature("mobile") and FileAccess.file_exists(NOTE): _cut = FileAccess.get_file_as_string(NOTE)
	var e := Environment.new(); var sky := Sky.new(); var pm := PanoramaSkyMaterial.new(); pm.panorama = load("res://assets/sky.jpg"); sky.sky_material = pm; e.background_mode = Environment.BG_SKY; e.sky = sky; e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.68, 0.76, 0.9); e.ambient_light_energy = 0.42; e.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED; e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new(); we.environment = e; add_child(we)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-48, 38, 0); sun.light_color = Color(1, 0.95, 0.86); sun.light_energy = 0.78; sun.shadow_enabled = true; sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL; sun.directional_shadow_max_distance = 12.0; sun.shadow_blur = 1.4; add_child(sun) # this one is only for the folds of his own body; the ground has its own shadow
	pitch = Pitch.new(-sun.basis.z); add_child(pitch); add_child(ground)
	add_child(goal); goal.position = Vector3(52.5, 0, 0); man = Runner.new(); add_child(man); man.fence = goal; man.position = Vector3(20, 0, 4) if drill != "run" else Vector3(-24, 0, 4); man.facing = PI / 2
	if drill == "pass": mate = Runner.new(); mate.looks = "mate"; add_child(mate); mate.position = Vector3(34, 0, -1); mate.facing = -PI / 2; man.position = Vector3(23, 0, 3); pals = [Pal.new(man, mate), Pal.new(mate, man)]; mate.touch.style = Touch.FLAIR; _line = atan2(11.0, -4.0); mate.mind.t = 1.0
	for i in 6: # balls laid out for shooting
		var b := Ball.new(); b.goal = goal; add_child(b); balls.append(b); homes.append(Vector3((41.0 if mate else 25.0) - 1.2 * (i % 2), 0, -10.0 + 4.0 * i)); b.put(homes[i])
	add_child(warm); if drill == "warm": man.position = Vector3(10, 0, 5.5)
	ball = balls[3]; give(drill != "warm"); if drill == "warm": ball.visible = true; ball.put(homes[3])
	elif drill != "pass": view = 0
	pass # the men throw their own shadows
	Pitch.cast(goal); for b in balls: Pitch.cast(b)
	if OS.has_feature("mobile"): add_child(Quality.new(sun))
	add_child(sounds); sounds.hear(man); if mate: sounds.hear(mate)
	cam.fov = 34; add_child(cam); _load(); _panel(); _look = man.position + Vector3.UP; if mate and not OS.get_cmdline_args().has("-s"): _start(4) # the game opens with the small match; the checks begin with the drills

## A word in the middle of the picture.
func say(what: String) -> void: word.text = what; word.modulate = Color(1, 1, 1, 2.5)

func give(on: bool) -> void:
	bare = not on; man.touch.reset(); if mate and mate.ball: mate.touch.reset(); mate.ball = null
	_hold = ""; ball.visible = on; man.ball = ball if on else null
	if on: ball.put(man.position + Vector3(sin(man.facing), 0, cos(man.facing)) * (0.45 + man.pace * 0.3) + Vector3(0, Ball.R, 0))

## The kicked balls roll on by themselves; he takes the next one he comes to, and they are laid out again when nobody is looking.
func _tend(dt: float) -> void:
	sounds.watch(balls)
	for i in balls.size():
		var b := balls[i]
		if b.held: b.show_at(1.0); _gone[b] = 0.0; continue
		if b == man.ball or mate and b == mate.ball: continue
		for q in beats: b.tick()
		b.show_at(part if part > 0.001 else 1.0); if b.position.distance_to(homes[i] + Vector3(0, Ball.R, 0)) < 0.5 or mate and b == ball: continue
		_gone[b] = _gone.get(b, 0.0) + dt
		if _gone[b] > 14.0 or _gone[b] > 4.0 and not cam.is_position_in_frustum(homes[i]) and man.position.distance_to(homes[i]) > 3.0: b.put(homes[i]); b.visible = true; _gone[b] = 0.0
	if mate and ball.visible: # the two of them and the ball between them
		for r: Runner in [man, mate]:
			if r.touch.passed and r.touch.away > 0.08: var to: Runner = r.touch.passed; r.touch.reset(); r.ball = null; to.ball = ball; to.touch.expect(); _free = 0.0
		for r: Runner in [man, mate]: # it got away from him: it is nobody's
			if r.ball == ball and not duelling and (r == man or not keeping) and r.touch.mine() and r.position.distance_to(ball.spot) > 4.5: r.touch.reset(); r.ball = null; _free = 0.3
		var held := man.ball != null and man.touch.away < 0.0 or mate.ball != null and mate.touch.away < 0.0 or man.touch.passed != null or mate.touch.passed != null; _free = 0.0 if held else _free + dt
		if _free > 0.45 and not duelling and not keeping and mate.state != "kick" and mate.state != "warm" and not bare and mate.position.distance_to(ball.spot) < 1.7 and ball.vel.length() < 6.0 and ball.spot.y < 0.5:
			if man.ball == ball: man.ball = null; man.touch.reset()
			mate.ball = ball; mate.touch.reset(); _free = 0.0
	if not bare and not duelling and not warm.on: _look_up(dt)
	if bare or (man.ball and (man.touch.coming or man.touch.mine() or man.touch.away < 0.45)) or man.state in ["kick", "bike", "rise", "thigh", "chest", "head", "nod", "volley", "slide", "poke", "block", "hook"] or duelling and _idle > 6.0: return
	for b in balls:
		var d := b.spot - man.position; d.y = 0.0
		if mate and b == mate.ball or b.held or keeping and b == ball and (keeper._task != "" or b.vel.x > 3.0): continue
		if b.visible and d.length() < 1.7 and b.vel.length() < 5.0 and b.spot.y < 0.5:
			man.ball = b; ball = b; _gone[b] = 0.0; _free = 0.0; man.touch.reset(); if mate and mate.ball: mate.ball = null; mate.touch.reset()
			return

## A ball in the air that is nobody's: the man who can get to it goes and takes it down.
var _looked := 0.0
func _look_up(dt: float) -> void:
	_looked -= dt; if _looked > 0.0: return
	_looked = 0.08
	for r: Runner in [man, mate]:
		if r == null or r == mate and keeping or r.state not in ["idle", "rest", "move", "turn", "run_stop", "run_start", "cut"] or r.ball and (r.touch.coming or r.touch.mine() or r.touch.away < 0.6 or r.touch.passed): continue
		var other: Runner = mate if r == man else man; var thumb: bool = r == man and _idle < 6.0 and r.want.length() > 0.3
		for b in balls:
			if b.held or b.spot.y < 0.45 and b._hop < 2.2 or other and b == other.ball and (other.touch.coming or other.touch.mine() or other.touch.passed or other.touch.away < 0.6): continue
			if keeping and keeper._task != "": continue
			var d := Vector2(b.spot.x - r.position.x, b.spot.z - r.position.z); if d.length() > 16.0 or other and not keeping and Vector2(b.spot.x - other.position.x, b.spot.z - other.position.z).length() < d.length(): continue
			var road := b.flight(100); var can := false
			for i in range(18, 100, 3):
				var g := Vector2(road[i].x - r.position.x, road[i].z - r.position.z).length()
				if road[i].y > 0.6 and road[i].y < 2.0 and road[i].x < 51.5 and g < (0.7 + i * Mover.TICK * (1.6 if thumb else 3.2)): can = true; break
			if not can: continue
			if other and other.ball == b: other.ball = null; other.touch.reset()
			if r.ball and r.ball != b: r.touch.reset()
			r.ball = b; _gone[b] = 0.0; _free = 0.0; if r == man or mate and mate.ball == b: ball = b
			r.touch.expect(); break

func _round(c: Color, r: int) -> StyleBoxFlat: var s := StyleBoxFlat.new(); s.bg_color = c; s.set_corner_radius_all(r); s.set_border_width_all(2); s.border_color = Color(1, 1, 1, 0.35); return s

## The four signs of an old console pad, one to a key.
class Sign extends Control:
	const WHICH := {"PASS": Color(0.55, 0.7, 1.0), "LOB": Color(1.0, 0.5, 0.45), "SHOOT": Color(1.0, 0.62, 0.85), "THROUGH": Color(0.4, 0.9, 0.7)}
	var kind := ""
	func _draw() -> void:
		var c := Vector2(size.x / 2.0, size.y * 0.4); var r := 25.0; var k: Color = WHICH[kind]
		match kind:
			"PASS": draw_line(c - Vector2(r, r) * 0.85, c + Vector2(r, r) * 0.85, k, 6.0, true); draw_line(c + Vector2(-r, r) * 0.85, c + Vector2(r, -r) * 0.85, k, 6.0, true)
			"LOB": draw_arc(c, r, 0.0, TAU, 40, k, 6.0, true)
			"SHOOT": draw_rect(Rect2(c - Vector2(r, r) * 0.88, Vector2(r, r) * 1.76), k, false, 6.0)
			"THROUGH":
				var o := PackedVector2Array()
				for i in 5: o.append(c + Vector2(0, 4) + Vector2.from_angle(-PI / 2 + TAU * (i % 3) / 3.0) * r * 1.12)
				draw_polyline(o, k, 6.0, true)

## What each key does depends on who has the ball.
func _names() -> void:
	var own: bool = fives.mine() if fives.on else man.ball != null or not duelling; var n := {"PASS": "PASS", "SHOOT": "SHOOT", "LOB": "CROSS", "THROUGH": "THROUGH"}
	if fives.on and not own and fives.one: n = {"PASS": "CALL", "SHOOT": "", "LOB": "", "THROUGH": ""} if fives.ours() else {"PASS": "PRESS", "SHOOT": "KEEPER", "LOB": "SLIDE", "THROUGH": ""}
	elif fives.on and not own: n = {"PASS": "PRESS", "SHOOT": "KEEPER", "LOB": "SLIDE", "THROUGH": "SWITCH"}
	elif fives.on and fives.hands(): n = {"PASS": "THROW", "SHOOT": "KICK", "LOB": "KICK", "THROUGH": "THROW"}
	elif not own: n = {"PASS": "TACKLE", "SHOOT": "", "LOB": "SLIDE", "THROUGH": ""}
	for k: String in n: var l: Label = _buttons[k].get_meta("label"); if l.text != n[k]: l.text = n[k]
	_buttons["THROUGH"].visible = fives.on
func _panel() -> void:
	var ui := CanvasLayer.new(); add_child(ui); var full := Control.new(); full.set_anchors_preset(Control.PRESET_FULL_RECT); full.mouse_filter = Control.MOUSE_FILTER_IGNORE; ui.add_child(full)
	info.position = Vector2(24, 16); info.add_theme_font_size_override("font_size", 24); info.add_theme_constant_override("outline_size", 6); info.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6)); full.add_child(info)
	ring = Panel.new(); ring.size = Vector2(190, 190); ring.add_theme_stylebox_override("panel", _round(Color(0, 0, 0, 0.2), 95)); knob = Panel.new(); knob.size = Vector2(80, 80); knob.add_theme_stylebox_override("panel", _round(Color(1, 1, 1, 0.4), 40)); full.add_child(ring); full.add_child(knob)
	for d: Array in [["SHOOT", Vector2(-470, -290), 140], ["PASS", Vector2(-325, -160), 140], ["LOB", Vector2(-180, -290), 140], ["THROUGH", Vector2(-325, -420), 140], ["SPRINT", Vector2(-165, -140), 120], ["TRICK", Vector2(-480, -140), 120], ["FOOT", Vector2(-730, 24), 76], ["CAMERA", Vector2(-190, 24), 76], ["SLOW", Vector2(-370, 24), 76], ["BALL", Vector2(-550, 24), 76], ["WARM UP", Vector2(-190, 116), 76], ["SKILL", Vector2(-370, 116), 76], ["STYLE", Vector2(-550, 116), 76], ["MOVES", Vector2(-730, 116), 76], ["DRILL", Vector2(-910, 24), 76]]:
		var wide: float = d[2] if d[1].y < 0 else 150.0; var p := Panel.new(); p.size = Vector2(wide, d[2]); p.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT if d[1].y < 0 else Control.PRESET_TOP_RIGHT); p.position = d[1]; p.add_theme_stylebox_override("panel", _round(Color(0, 0, 0, 0.3), int(d[2] / 2.0))); full.add_child(p)
		p.offset_left = d[1].x; p.offset_top = d[1].y; p.offset_right = d[1].x + wide; p.offset_bottom = d[1].y + d[2]
		var l := Label.new(); l.text = d[0]; l.set_anchors_preset(Control.PRESET_FULL_RECT); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; l.add_theme_font_size_override("font_size", 24); p.add_child(l); _buttons[d[0]] = p; p.set_meta("label", l); if d[0] == "FOOT": l.text = FEET[0]
		if d[0] in Sign.WHICH: var g := Sign.new(); g.kind = d[0]; g.set_anchors_preset(Control.PRESET_FULL_RECT); g.mouse_filter = Control.MOUSE_FILTER_IGNORE; p.add_child(g); l.offset_top = 78; l.add_theme_font_size_override("font_size", 20)
		if d[0] == "DRILL": l.text = "DRILL\n" + DRILLS[0]; l.add_theme_font_size_override("font_size", 20)
	word.set_anchors_preset(Control.PRESET_CENTER_TOP); word.grow_horizontal = Control.GROW_DIRECTION_BOTH; word.offset_top = 190; word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; word.add_theme_font_size_override("font_size", 44); word.add_theme_constant_override("outline_size", 10); word.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6)); word.modulate.a = 0.0; full.add_child(word); _rate()
	_sheet.set_anchors_preset(Control.PRESET_CENTER_TOP); _sheet.offset_left = -530; _sheet.offset_right = 530; _sheet.offset_top = 110; _sheet.offset_bottom = 194 + 74 * ceili(Touch.MOVES.size() / 2.0); _sheet.add_theme_stylebox_override("panel", _round(Color(0.05, 0.08, 0.06, 0.88), 24)); _sheet.visible = false; full.add_child(_sheet)
	var head := Label.new(); head.text = "HIS MOVES"; head.position = Vector2(30, 18); head.add_theme_font_size_override("font_size", 28); _sheet.add_child(head)
	for k: String in Touch.MOVES:
		var p := Panel.new(); p.position = Vector2(20 + 520 * (_rows.size() % 2), 66 + 74 * (_rows.size() / 2)); p.size = Vector2(500, 66); _sheet.add_child(p); var l := Label.new(); l.set_anchors_preset(Control.PRESET_FULL_RECT); l.offset_left = 24; l.offset_right = -24; l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; l.add_theme_font_size_override("font_size", 26); l.text = Touch.MOVES[k]; p.add_child(l)
		var on := l.duplicate() as Label; on.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; p.add_child(on); p.set_meta("on", on); _rows[k] = p
	_drills.set_anchors_preset(Control.PRESET_CENTER_TOP); _drills.offset_left = -330; _drills.offset_right = 330; _drills.offset_top = 90; _drills.offset_bottom = 84 + 86 * DRILLS.size(); _drills.add_theme_stylebox_override("panel", _round(Color(0.05, 0.08, 0.06, 0.92), 24)); _drills.visible = false; full.add_child(_drills)
	var top := Label.new(); top.text = "CHOOSE A DRILL"; top.position = Vector2(30, 18); top.add_theme_font_size_override("font_size", 28); _drills.add_child(top)
	for i in DRILLS.size():
		var p := Panel.new(); p.position = Vector2(20, 66 + 82 * i); p.size = Vector2(620, 76); _drills.add_child(p); var l := Label.new(); l.set_anchors_preset(Control.PRESET_FULL_RECT); l.offset_left = 28; l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; l.add_theme_font_size_override("font_size", 24); l.text = DRILLS[i] + "\n" + ABOUT[i]; p.add_child(l); _picks.append(p)
	var back := Panel.new(); back.position = Vector2(400, 14); back.size = Vector2(240, 46); back.add_theme_stylebox_override("panel", _round(Color(0.16, 0.5, 0.25, 0.9), 20)); _drills.add_child(back); var bl := Label.new(); bl.set_anchors_preset(Control.PRESET_FULL_RECT); bl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; bl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; bl.add_theme_font_size_override("font_size", 22); bl.text = "CLOSE"; back.add_child(bl)
	var bd: Label = fives.board; bd.set_anchors_preset(Control.PRESET_CENTER_TOP); bd.grow_horizontal = Control.GROW_DIRECTION_BOTH; bd.offset_top = 104; bd.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; bd.add_theme_font_size_override("font_size", 32); bd.add_theme_constant_override("outline_size", 8); bd.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6)); bd.visible = false; full.add_child(bd)
	bar.add_theme_stylebox_override("panel", _round(Color(1, 0.8, 0.2, 0.85), 6)); bar.visible = false; full.add_child(bar); full.add_child(league); league.build()

func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		_idle = 0.0
		if e.pressed:
			if league.visible: league.touch(e.position); return
			if _sheet.visible: # his moves: a touch on one switches it, a touch anywhere else closes the list
				for k in _rows:
					if (_rows[k] as Panel).get_global_rect().has_point(e.position): man.touch.has[k] = not man.touch.has[k]; _show_moves(); _save(); return
				_sheet.visible = false; return
			if _drills.visible:
				_drills.visible = false
				for i in _picks.size(): if (_picks[i] as Panel).get_global_rect().has_point(e.position): _start(i)
				return
			for b in _buttons:
				if (_buttons[b] as Panel).visible and (_buttons[b] as Panel).get_global_rect().grow(14).has_point(e.position):
					if b == "SPRINT": man.sprint = true; _buttons[b].set_meta("by", e.index)
					elif fives.on and fives.hands() and b in Sign.WHICH: fives.order(b)
					elif fives.on and not fives.mine() and b in Sign.WHICH: # without the ball the same keys win it back
						match b:
							"THROUGH": fives.change()
							"LOB" when not (fives.one and fives.ours()): fives.tackle(true)
							"SHOOT" when not (fives.one and fives.ours()): fives.calling = true; _buttons[b].set_meta("by", e.index)
							"PASS" when fives.one and fives.ours(): fives.wants = 2.5
							"PASS": fives.press(); _buttons[b].set_meta("by", e.index)
					elif fives.on and b == "BALL": fives.choose()
					elif fives.on and b == "WARM UP": pass
					elif b == "LOB" and duelling and man.ball == null: duel.slide()
					elif b == "SHOOT" and duelling and man.ball == null: pass
					elif b == "PASS" and duelling and man.ball == null: duel.stand()
					elif b == "SHOOT" and _in_air(): _kick("hard", 0.25); _hold = b; _charge = 0.0; _late = true; _buttons[b].set_meta("by", e.index) # told now, struck when it comes down; how long he holds it still counts
					elif b == "PASS" and man.ball and man.touch.high: _kick("side", 0.4) # and headed on
					elif b in Sign.WHICH:
						if man.ball and (man.touch.mine() or man.touch.coming) and _hold == "" and man.state != "kick": _hold = b; _charge = 0.0; _rush = man.sprint or _ran < 0.5; _buttons[b].set_meta("by", e.index)
					elif b == "TRICK":
						if man.ball: man.touch.trick()
					elif b == "FOOT": var f: int = (man.touch.prefer + 2) % 3; man.touch.prefer = f - 1; (_buttons[b].get_meta("label") as Label).text = FEET[f]
					elif b == "WARM UP": _warm_up()
					elif b == "DRILL": _show_drills()
					elif b == "SKILL": _gift = (_gift + 1) % GIFTS.size(); _rate(); _save()
					elif b == "STYLE": man.touch.style = (man.touch.style + 2) % 3 - 1; _rate(); _save()
					elif b == "MOVES": _sheet.visible = true; _show_moves()
					elif b == "CAMERA": view = (7 if view == 2 else 2) if fives.on else (view + 1) % 7
					elif b == "BALL": give(man.ball == null)
					else: slow = 0.25 if slow == 1.0 else 1.0
					return
			if _stick < 0 and e.position.x < get_viewport().get_visible_rect().size.x * 0.55: _stick = e.index; _from = e.position; _thumb = Vector2.ZERO; _leave(); man.want = Vector2.ZERO
		else:
			if e.index == _stick: _stick = -1; man.want = Vector2.ZERO
			if _buttons["SPRINT"].get_meta("by", -1) == e.index: man.sprint = false; _ran = 0.0; _buttons["SPRINT"].set_meta("by", -1)
			if _buttons["PASS"].get_meta("by", -1) == e.index: fives.pressing = false
			if _buttons["SHOOT"].get_meta("by", -1) == e.index: fives.calling = false
			if _hold != "" and _buttons[_hold].get_meta("by", -1) == e.index: _buttons[_hold].set_meta("by", -1); _hold = _release()
	elif e is InputEventScreenDrag and e.index == _stick:
		var d: Vector2 = (e.position - _from) / 85.0; if d.length() > 1.0: _from = e.position - d.normalized() * 85.0; d = d.normalized()
		_thumb = d; man.want = d.rotated(_view_turn()); _idle = 0.0

const DRILLS := ["PASSING", "HIGH BALLS", "TACKLES", "GOALKEEPER", "3 A SIDE", "LEAGUE"]
const ABOUT := ["pass, dribble, tricks with a team mate", "chest, head, thigh, volley, header, bicycle", "win the ball from the other man", "shoot and try to beat him", "a friendly on a hard court, walls and all", "alone against the game: win matches, go up"]
var _drills := Panel.new()
var _picks := []
func _which() -> int: return (5 if fives.league else 4) if fives.on else 1 if high else 2 if duelling else 3 if keeping else 0
func _show_drills() -> void:
	_drills.visible = true
	for i in _picks.size(): (_picks[i] as Panel).add_theme_stylebox_override("panel", _round(Color(0.16, 0.5, 0.25, 0.9) if i == _which() else Color(1, 1, 1, 0.08), 20))
func _start(i: int) -> void:
	if i == 5: league.open(); return # the match itself starts from its page
	_leave(); if i != _which(): fives.stop(); _balls(false); _duel(false); _keep(false)
	if i == 1: _balls(true)
	elif i == 2: _duel(true)
	elif i == 3: _keep(true)
	elif i == 4: fives.start()
	(_buttons["DRILL"].get_meta("label") as Label).text = "DRILL\n" + DRILLS[i]
	_said = man.touch.grades; word.text = DRILLS[i]; word.modulate = Color(1, 1, 1, 2.0)

## The next match of the league.
func play_league() -> void:
	_leave(); fives.stop(); _balls(false); _duel(false); _keep(false); var i: int = league.rival(); var c: Array = League.SHIRTS[i - 1]
	fives.league = true; fives.name_ = League.YOU; fives.rival = {"name": league.name_of(i), "shirt": c[0], "shorts": c[1], "level": league.level(i)}; fives.one = league.one; fives.start(); (_buttons["DRILL"].get_meta("label") as Label).text = "DRILL\nLEAGUE"

func _show_moves() -> void:
	for k: String in _rows: var on: bool = man.touch.has[k]; (_rows[k] as Panel).add_theme_stylebox_override("panel", _round(Color(0.16, 0.5, 0.25, 0.9) if on else Color(1, 1, 1, 0.08), 20)); (_rows[k].get_meta("on") as Label).text = "ON" if on else "OFF"

func _save() -> void:
	if not OS.has_feature("mobile"): return
	var c := ConfigFile.new(); c.set_value("player", "gift", _gift); c.set_value("player", "style", man.touch.style); c.set_value("player", "moves", man.touch.has); c.save(OWNER)

func _load() -> void:
	var c := ConfigFile.new(); if not OS.has_feature("mobile") or c.load(OWNER) != OK: return
	_gift = clampi(int(c.get_value("player", "gift", _gift)), 0, GIFTS.size() - 1); man.touch.style = clampi(int(c.get_value("player", "style", 0)), -1, 1); var had: Dictionary = c.get_value("player", "moves", {})
	for k: String in man.touch.has: man.touch.has[k] = bool(had.get(k, true))

## How good he is on the ball, out of 100. It decides how quickly he gets round, how close he keeps it, and how much good timing is worth.
func _rate() -> void: man.mind.skill = clampf((GIFTS[_gift] - 55) / 40.0, 0.0, 1.0); (_buttons["SKILL"].get_meta("label") as Label).text = "SKILL %d" % GIFTS[_gift]; var st: Label = _buttons["STYLE"].get_meta("label"); st.text = "STYLE\n" + STYLES[man.touch.style + 1]

## High balls: he waits in front of goal with his back to it, and his team mate has the balls beside him.
func _balls(on: bool) -> void:
	if mate == null or on == high: return
	_leave(); high = on; (_buttons["DRILL"].get_meta("label") as Label).text = "DRILL\n" + DRILLS[_which()]; _hold = ""; bare = false; view = 0 if on else 6
	for r: Runner in [man, mate]: r.touch.reset(); r.touch.early = []; r.ball = null; r.pace = 0.0; r.mind._go("idle", 0.2)
	for i in 6: homes[i] = Vector3(24.6 - 0.75 * (i % 2), 0, -4.6 - 0.65 * i) if on else Vector3(41.0 - 1.2 * (i % 2), 0, -10.0 + 4.0 * i); balls[i].put(homes[i]); balls[i].visible = true; _gone[balls[i]] = 0.0
	man.position = Cross.HERE if on else Vector3(23, 0, 3); mate.position = Cross.THERE if on else Vector3(34, 0, -1); var d := mate.position - man.position; man.facing = atan2(d.x, d.z); mate.facing = atan2(-d.x, -d.z); _look = man.position + Vector3.UP; _line = man.facing
	ball = balls[0]
	if on: ball.put(mate.position + Vector3(sin(mate.facing), 0, cos(mate.facing)) * 0.5); mate.ball = ball; cross._wait = 1.2
	else: give(true)

## Tackling: the other man runs with the ball.
func _duel(on: bool) -> void:
	if mate == null or on == duelling: return
	_leave(); duelling = on; (_buttons["DRILL"].get_meta("label") as Label).text = "DRILL\n" + DRILLS[_which()]; _hold = ""; bare = false; view = 2 if on else 6
	for r: Runner in [man, mate]: r.touch.reset(); r.touch.early = []; r.ball = null; r.pace = 0.0; r.mind._go("idle", 0.2)
	man.position = Vector3(4, 0, 8) if on else Vector3(23, 0, 3); mate.position = Vector3(-14, 0, 0) if on else Vector3(34, 0, -1); mate.facing = PI / 2 if on else -PI / 2; man.facing = -PI / 2 if on else PI / 2; _look = man.position + Vector3.UP; _line = man.facing; ball = balls[0] if on else balls[3]
	if on: ball.put(mate.position + Vector3(0.6, 0, 0)); mate.ball = ball; duel._goes = 1.0; duel._lane = 0.0; duel._rest = 0.0
	else: give(true)

## Shots at a goalkeeper.
func _keep(on: bool) -> void:
	if mate == null or on == keeping: return
	_leave(); keeping = on; (_buttons["DRILL"].get_meta("label") as Label).text = "DRILL\n" + DRILLS[_which()]; _hold = ""; bare = false; view = 0 if on else 6
	for i in 4: (mate._parts[i] as MeshInstance3D).mesh = Men.body(0, [0, 1, 2, 2][i], on) # gloves and long sleeves on, or off again
	if not on: keeper.stop()
	for r: Runner in [man, mate]: r.touch.reset(); r.touch.early = []; r.ball = null; r.pace = 0.0; r.mind._go("idle", 0.2)
	for i in 6: homes[i] = Vector3((30.0 if on else 41.0) - 1.2 * (i % 2), 0, -10.0 + 4.0 * i); balls[i].put(homes[i]); balls[i].visible = true; _gone[balls[i]] = 0.0
	man.position = Vector3(27.5, 0, 2) if on else Vector3(23, 0, 3); mate.position = Vector3(51.2, 0, 0) if on else Vector3(34, 0, -1); mate.facing = -PI / 2; man.facing = PI / 2; _look = man.position + Vector3.UP; _line = man.facing; ball = balls[3]; give(true); _demo = 0.0
	if on: keeper.start(mate)

func _warm_up() -> void:
	if keeping: _keep(false)
	if duelling: _duel(false)
	if high: _balls(false)
	if warm.on: warm.skip()
	elif man.state != "kick": give(false); ball.put(homes[balls.find(ball)]); ball.visible = true; warm.start(man); view = 5

## The player takes over: the exercises end and the balls are his again.
func _leave() -> void:
	if warm.on: warm.stop(); bare = false; man.want = Vector2.ZERO; if view == 5: view = 6 if mate else 0

## the stick means "that way on the screen", whichever camera is on
func _view_turn() -> float: var f := -cam.global_basis.z; return atan2(f.x, -f.z)

var _near := Vector3.ZERO
var _told_him := false
var _late := false ## SHOOT was pressed with the ball still in the air
func _in_air() -> bool: return man.touch.high if man.ball else high or not ball.held and (ball.spot.y > 0.6 or ball._hop > 2.0) and ball.position.distance_to(man.position) < 30.0 and (mate == null or mate.ball != ball or mate.touch.passed == man)
func _release() -> String:
	if not _late: _kick({"SHOOT": "hard", "LOB": "lob", "THROUGH": "through"}.get(_hold, "side"), _charge)
	elif not man.touch._then.is_empty(): man.touch._then[1] = maxf(_charge, 0.25)
	elif not man.touch.early.is_empty(): man.touch.early[1] = maxf(_charge, 0.25)
	_late = false; return ""

## Kicks where the stick points. A shot that would only just miss is brought inside the post.
func _kick(kind: String, p: float) -> void:
	if fives.on: fives.kick(kind, p, _rush); return
	if kind != "hard" and mate and not keeping:
		var d := mate.position - man.position; if man.want.length() < 0.12 or absf(wrapf(atan2(man.want.x, man.want.y) - atan2(d.x, d.z), -PI, PI)) < 0.8: man.touch.ask(kind, p, mate, _rush); return # PASS is always along the ground, LOB is high
	if kind == "hard" and _in_air():
		var e := goal.position - man.position; var w := atan2(man.want.x, man.want.y) if man.want.length() > 0.12 else atan2(e.x, e.z + randf_range(-2.4, 2.4))
		if man.ball == null: man.touch.early = [kind, p, null, false, w]
		else: man.touch.ask(kind, p, null, false, w)
		return
	man.touch.ask(kind, p, null, _rush); if kind != "hard" or man.touch.asked == "": return
	var d := Vector2(goal.position.x - man.position.x, 0); if d.x < 3.0: return
	var low := atan2(d.x, -Goal.W + 0.5 - man.position.z); var high := atan2(d.x, Goal.W - 0.5 - man.position.z); var w: float = man.touch.way; var c := clampf(w, minf(low, high), maxf(low, high)); if absf(w - c) < 0.3: man.touch.way = c

func _rehearse(dt: float) -> void:
	_demo += dt; if drill == "shoot": _shooting(); return
	var t := _demo; var total := 0.0
	for p in PLAN: total += p[0]
	t = fmod(t, total)
	for p in PLAN:
		if t < p[0]: man.want = Vector2.from_angle(deg_to_rad(-p[1])) * p[2]; man.sprint = p[3]; return
		t -= p[0]

## Shooting by himself: run at goal with the ball, kick, go to the next one. Kinds and feet take turns.
func _shoot_or_wait(dt: float) -> void:
	if not man.touch.coming: _told_him = false
	elif man.touch.high and not _told_him and keeper._task == "": _told_him = true; if randf() < 0.5 and man.position.x > 28.0: _kick("hard", randf_range(0.2, 0.9)) # straight back at him
	if keeper._task != "" or man.touch.coming: pals[0].tick(dt, null); return
	_shooting()
	if man.ball and man.touch.mine() and man.touch.asked == "" and man.state != "kick" and man.position.x > 30.0 and not mate.state.begins_with("gk"): man.want *= 0.3; man.sprint = false # not while he is out of his goal
func _shooting() -> void:
	man.sprint = false; var tc: Touch = man.touch; var p := man.position
	if man.state == "kick" or tc.asked != "": man.want = Vector2(1, 0) * (0.55 if tc.asked != "" else 0.0); return
	if man.ball and tc.mine():
		var to := Vector2(goal.position.x - 2.0 - p.x, -p.z * 0.35).normalized(); if _demo > 1.2: man.want = man.want.lerp(to * 0.9, 0.12) if man.want.length() > 0.1 else to * 0.6
		if p.x > (33.5 if keeping else 29.5) and man.pace > 2.2:
			var side := _turns % 4 > 1; tc.prefer = 1 - _turns % 2; var z: float = [2.4, -2.6, -1.6, 2.9][_turns % 4];
			if keeping: side = _turns % 5 == 3; z = randf_range(-3.3, 3.3)
			tc.ask("side" if side else "hard", randf_range(0.15, 1.0) if keeping else [0.3, 0.7, 0.55, 0.9][_turns % 4]); tc.way = atan2(goal.position.x - p.x, z - p.z); _turns += 1
		return
	if tc.away < 1.1 and man.ball: man.want = Vector2.ZERO; return
	var best := 99.0; var at := Vector3.ZERO
	for i in balls.size():
		if balls[i].spot.distance_to(homes[i]) < 0.6 and p.distance_to(homes[i]) < best: best = p.distance_to(homes[i]); at = homes[i]
	if best > 90.0: man.want = Vector2.ZERO; return
	if p.x > at.x - 1.0: at += Vector3(-2.6, 0, clampf(p.z - at.z, -1.0, 1.0) * 1.3) # round behind the ball first
	var go := Vector2(at.x - p.x, at.z - p.z); man.want = go.normalized() * clampf(go.length() * 0.4, 0.5, 0.9)

## The ball, if it is nobody's and this man is the nearer one.
func _loose(r: Runner) -> Ball:
	if _free < 0.45 or bare or not ball.visible or ball.spot.x > 50.0: return null
	if r == mate and _free > 2.5: return ball # nobody fetches it: he does
	return ball if r.position.distance_to(ball.spot) <= (mate if r == man else man).position.distance_to(ball.spot) else null

func _bodies() -> void: # nor does the ball go through them; whoever plays it has his own way with it
	if keeping: keeper.solid(ball)
	for r: Runner in ([man, mate] if mate else [man]):
		if r.ball != ball and not (keeping and r == mate) and ball.vel.length() > 5.0 and man.touch.away > 0.12: Flesh.stop(r, ball, true)

func _apart() -> void: # they do not walk through each other
	if duelling and man.state == "slide": return # he goes over him
	var d := mate.position - man.position; d.y = 0.0; var l := d.length(); if l > 1.7: return
	var room := 0.56 if duel.beside > 0.0 else 0.62
	if duelling and l > 0.01: # whose chest leans over his feet needs that room too
		var c := mate.chest() - man.chest(); c.y = 0.0; if c.length() < 0.42 and c.length() > 0.01: d = c * (l / c.length()) if d.dot(c) > 0.0 else d; room = maxf(room, l + 0.42 - c.length())
	if l >= room or l < 0.01: return
	var n := d / l; for r: Runner in [man, mate]: # what he runs into stops him that way; he slides off it to the side
		var into := r.mind.glide.dot(n) * (1.0 if r == man else -1.0); if into > 0.0 and duelling: var side := n.cross(Vector3.UP); r.mind.glide -= n * into * (0.35 if r == man else -0.35); r.mind.glide += side * (0.12 * into * (1.0 if r.mind.glide.dot(side) >= 0.0 else -1.0))
	d = n * (room - l) * (0.5 if duelling else 0.3); var firm := 0.75 if duelling and man.state in ["poke", "block", "hook"] else 0.5; mate.position += d * 2.0 * firm; man.position -= d * 2.0 * (1.0 - firm)

## The ball and the goalkeeper live in steps of a sixtieth of a second, however many pictures the phone draws: so many steps are due in this picture, and so much of the next one is already gone.
var beats := 1
var part := 0.0
var part_was := 0.0
func tick(dt: float) -> void:
	part_was = part; var due := part * Mover.TICK + dt; beats = int((due + 0.00001) / Mover.TICK); part = clampf(due / Mover.TICK - beats, 0.0, 1.0)
	_idle += dt if _idle < 90.0 or not warm.on else 0.0
	if _stick >= 0: man.want = _thumb.rotated(_view_turn()); _idle = 0.0
	elif fives.on: pass
	elif drill == "warm" and _idle > 20.0 and not warm.on and _idle < 90.0: _idle = 100.0; _warm_up()
	elif duelling: pass
	elif high and _idle > 6.0: cross.meet(dt)
	elif keeping:
		if _idle > 6.0: _demo += dt; _shoot_or_wait(dt)
	elif drill == "pass" and _idle > 6.0 and not warm.on: pals[0].tick(dt, _loose(man))
	elif drill in ["shoot", "run"] and _idle > 6.0: _rehearse(dt)
	if mate:
		if duelling: duel.tick(dt, _idle <= 6.0)
		elif high: cross.feed(dt)
		elif keeping: for q in beats: keeper.tick(Mover.TICK)
		else: pals[1].tick(dt, _loose(mate))
		man.watch = ball if ball.visible and not warm.on else null; mate.watch = man.watch; mate.fence = goal
		if warm._doing and _warmed != warm.next and mate.state in ["idle", "rest"] and mate.pace < 0.1: _warmed = warm.next; mate.mind.warm(warm.LIST[warm.next][0], warm.LIST[warm.next][2]) # his team mate does the same
		elif not warm.on: _warmed = -1; if mate.state == "warm": mate.mind._go("idle", 0.7)
	warm.tick(dt)
	var t0 := Time.get_ticks_usec()
	if fives.on: fives.tick(dt)
	else: _drill(dt)
	_cost = lerpf(_cost, (Time.get_ticks_usec() - t0) / 1000.0, 0.05)
	for r: Runner in ([man, mate] if mate else [man]): var p := r.position; if absf(p.x) > 60 or absf(p.z) > 42: r.position = Vector3(clampf(p.x, -60, 60), 0, clampf(p.z, -42, 42))
	_ran += dt
	if _hold != "": _charge = minf(_charge + dt / 0.9, 1.0)
	var see := Vector3.ZERO; if man.ball and not man.touch.mine() and view != 1: see = (ball.position - man.position).limit_length(12.0) * 0.18 * clampf(man.touch.away * 3.0, 0.0, 1.0)
	# the view stays put under a held stick, or he would run in circles
	_names()
	if fives.on: var him: Runner = fives.who(); var o := (ball.position - him.position) * Vector3(0.5, 0, 0.5); _look = _look.lerp(him.position + o.limit_length(5.0) + Vector3(0, 0.95, 0), 1.0 - exp(-4.0 * dt))
	else: _look = _look.lerp(man.position + see + Vector3(0, 0.95, 0), 1.0 - exp(-10.0 * dt))
	_swing = lerp_angle(_swing, man.facing, 1.0 - exp(-2.2 * dt)) if _stick < 0 else _swing; var f := Vector3(sin(_swing), 0, cos(_swing))
	if mate and _stick < 0: var d := mate.position - man.position; _line = lerp_angle(_line, atan2(d.x, d.z), 1.0 - exp(-1.3 * dt))
	var aim := _look
	match view:
		6: # over his shoulder, with his team mate in the picture
			var g := Vector3(sin(_line), 0, cos(_line)); var far := clampf(man.position.distance_to(mate.position), 4.0, 16.0) if mate else 9.0; cam.position = _look - g * 4.7 - g.cross(Vector3.UP) * 2.6 + Vector3(0, 0.75, 0); aim = _look + g * far * 0.34 + Vector3(0, -0.3, 0)
		0: # behind him, a little to one side, always toward the goal
			var g := Vector3(goal.position.x + 12.0 - _look.x, 0, -_look.z).normalized(); cam.position = _look - g * 6.6 + g.cross(Vector3.UP) * 1.9 + Vector3(0, 1.35, 0); if keeping: aim = _look + Vector3(0, 1.0, 0) + g.cross(Vector3.UP) * 1.1 # the goal is to be seen beside the buttons
		1: cam.position = _look + Vector3(0, 0.35, 7.0)
		2: cam.position = _look + (Vector3(0, 8.2, 16.5) if fives.on else Vector3(0, 9.0, 20.0))
		7: # close behind his man: toward the goal with the ball, toward the ball without it
			var him: Runner = fives.who(); var to := (goal.position if fives.mine() else ball.position) - him.position; to.y = 0.0
			if to.length() > 1.5: _line = lerp_angle(_line, atan2(to.x, to.z), 1.0 - exp(-2.4 * dt))
			var g := Vector3(sin(_line), 0, cos(_line)); var from := him.position + Vector3(0, 1.0, 0); _near = _near.lerp(from, 1.0 - exp(-9.0 * dt)) if _near.distance_to(from) < 4.0 else _near.lerp(from, 1.0 - exp(-5.0 * dt)); cam.position = _near - g * 5.4 + Vector3(0, 1.75, 0); aim = _near + g * 5.0 + Vector3(0, -0.35, 0)
		3: cam.position = _look - f * 6.0 + Vector3(0, 1.3, 0)
		5: cam.position = _look + f.rotated(Vector3.UP, 0.5) * 6.4 + Vector3(0, 0.4, 0)
		4: cam.position = _look + f * 6.0 + Vector3(0, 0.3, 0)
	cam.look_at(aim)
	man.seen_from(cam); if mate: mate.seen_from(cam)

func _drill(dt: float) -> void:
	man.step(dt); if mate: mate.step(dt); _apart()
	if duelling: duel.meet()
	_tend(dt); _bodies()

## Where he was, written down every two seconds: when the app has been cut off in the middle, the next start shows where.
const VERSION := "0.36.0" ## the same as in export_presets.cfg (tools/apk.sh looks)
const NOTE := "user://last.txt"
var _noted := 0.0
var _cut := ""
func _note(what: String) -> void: if OS.has_feature("mobile"): var f := FileAccess.open(NOTE, FileAccess.WRITE); if f: f.store_string(what)
func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_WM_GO_BACK_REQUEST]: _note("")
func _process(dt: float) -> void:
	_noted += dt; if _noted > 2.0: _noted = 0.0; _note("%s %s %s, %s, %d fps, slowest %d ms" % [DRILLS[_which()], fives.board.text if fives.on else "", fives.phase, man.state, Engine.get_frames_per_second(), int(_worst * 1000)])
	tick(minf(dt, 0.125) * slow); _worst = maxf(_worst, dt); _since += dt
	if _since > 0.5:
		info.text = "%s%d frames a second\nslowest frame %d ms   player %.2f ms\n%.1f m/s   %s   %s camera   drawn at %d%%%s" % ["VERSION " + VERSION + "\n", Engine.get_frames_per_second(), int(_worst * 1000), _cost, man.pace, man.state.replace("_", " "), VIEWS[view], int(get_viewport().scaling_3d_scale * 100), ("   quarter speed" if slow < 1 else "") + ("\n%s   goals %d" % [man.touch.told if not keeping else keeper.told, goal.hit] if man.touch.told != "" else "") + ("\nWarm-up: " + warm.title() if warm.on else "")] + ("\nlast time it was cut off at: " + _cut if _cut != "" and Time.get_ticks_msec() < 60000 else ""); _since = 0.0; _worst = 0.0
	var h := get_viewport().get_visible_rect().size; var c := _from if _stick >= 0 else Vector2(170, h.y - 170); ring.position = c - ring.size / 2; knob.position = c + (man.want.rotated(-_view_turn()) * 85.0 if _idle < 6.0 else Vector2.ZERO) - knob.size / 2
	if man.touch.grades != _said: # only for the thumb, not while he trains by himself
		_said = man.touch.grades; if _idle < 6.0: word.text = man.touch.graded; word.modulate = Color(1.0, 0.45, 0.35) if man.touch.heavy > 0.45 else (Color(0.5, 1.0, 0.5) if man.mind.timing > 0.3 else Color(1.0, 0.9, 0.5))
	word.modulate.a = maxf(word.modulate.a - dt * 0.8, 0.0)
	bar.visible = _hold != ""; if _hold != "": var r: Rect2 = _buttons[_hold].get_global_rect(); bar.position = r.position + Vector2(0, -22); bar.size = Vector2(maxf(_charge * r.size.x, 12.0), 12)
