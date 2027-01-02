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
var place: Place ## where they are
var where := "roof" ## and where the matches are played
var big := "arena" ## and those of countries
func international() -> bool: return land != "" or guest != ""
func ground() -> String: return fives.contest.ground_() if fives.contest else big if international() else where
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
var _from := Vector2.ZERO ## where the thumb came down on SHOOT
var blast := false ## and it has slid up from there: a power shot
const OWNER := "user://player.cfg" ## what the owner of this player chose for him
var _rush := false ## he was sprinting when PASS was pressed
var _ran := 9.0 ## seconds since SPRINT was let go: one thumb does both
const STYLES := ["SAFE", "MIXED", "FLAIR"]
var _turns := 0
var _gone := {}
var slow := 1.0
var _at_him := Vector3.ZERO
var _close := 1.0 ## the side camera goes nearer after a goal
var _stick := -1
var _thumb := Vector2.ZERO ## the stick on the screen; what it means on the pitch follows the camera
var _idle := 80.0 ## seconds since anyone touched it; he trains by himself until then
var _demo := 0.0
var _swing := 0.0
var _look := Vector3(0, 1, 0)
var _worst := 0.0
var _since := 0.0
var _cost := 0.0
var club := Club.new(league)
var daily: Daily = Daily.new(self)
var cup: Cup = Cup.new(self)
var career: Career = Career.new(self)
var manager: Manager = Manager.new(self)
var world: WorldCup = WorldCup.new(self)
var globe: Globe = Globe.new(self) ## the one football world
var land := "" ## a friendly as this country; "" = with his own club
var guest := "" ## and against this one
var replay := Replay.new(self)
var hud := Hud.new()
var menu := Menu.new()
var contact: Contact
var tv := Tv.new()
var entrance := Entrance.new()
var curtain := Curtain.new()
var lift := Lift.new()
var kits := false ## the kit on the street courts too, not what they came in
var short := false ## only the camera flying in before a match, not the whole entrance
## The sky over the next match: its own for every opponent, day and match.
func weather() -> String:
	if sky != "": return sky
	var n := 0; for k in daily.been: n += int(daily.been[k])
	return Weather.pick(ground(), "%s %s %d" % [Daily.date(), fives.rival.name, n])
var sky := "" ## a check wants a certain one
func law() -> String: return fives.contest.rules_() if fives.contest is Season else rules ## in a career and with a club the place decides it
var rules := "street" ## "street": boards, no stops; "futsal": the laws of futsal
var eye := 2 ## the camera of a match: 2 = from the side, 7 = close behind him
var quiet := false
var show_ := Show.new() ## the studio, the highlights, the press, the scenes
var shows_rate := false
var show_off := false ## the first pages are open: nothing is played and nothing of the court is drawn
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
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.5, 0.55, 0.6); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED; e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new(); we.environment = e; add_child(we)
	var sun := DirectionalLight3D.new(); sun.shadow_enabled = true; sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL; sun.directional_shadow_max_distance = 9.0; sun.shadow_blur = 2.4; sun.shadow_opacity = 0.68; add_child(sun) # this one is only for the folds of his own body; the ground has its own shadow
	pitch = Pitch.new(Vector3.DOWN); add_child(pitch); place = Place.new(e, sun); place.say = _heard; add_child(place); place.go("field"); contact = Contact.new(self); add_child(contact)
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
	add_child(sounds); 
	cam.fov = 34; add_child(cam); _load(); _panel(); _look = man.position + Vector3.UP; get_tree().quit_on_go_back = false; if mate and not OS.get_cmdline_args().has("-s"): go_home() # the checks begin with the drills

## A word in the middle of the picture.
func say(what: String) -> void: word.text = Names.said(what); word.modulate = Color(1, 1, 1, 2.5)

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

## What each key does depends on who has the ball.
func _names() -> void:
	var own: bool = fives.mine() if fives.on else man.ball != null or not duelling; var n := {"PASS": "PASS", "SHOOT": "SHOOT", "LOB": "CROSS", "THROUGH": "THROUGH"}
	if fives.on and not own and fives.gloved(): n = {"PASS": "CALL", "SHOOT": "", "LOB": "", "THROUGH": ""} if fives.ours() else {"PASS": "", "SHOOT": "DIVE", "LOB": "", "THROUGH": "COME OUT"}
	elif fives.on and not own and fives.one: n = {"PASS": "CALL", "SHOOT": "", "LOB": "", "THROUGH": ""} if fives.ours() else {"PASS": "PRESS", "SHOOT": "CLEAR", "LOB": "SLIDE", "THROUGH": "KEEPER"}
	elif fives.on and not own: n = {"PASS": "PRESS", "SHOOT": "CLEAR", "LOB": "SLIDE", "THROUGH": "KEEPER"}
	elif fives.on and fives.hands(): n = {"PASS": "THROW", "SHOOT": "LONG", "LOB": "KICK", "THROUGH": "THROUGH"}
	elif not own: n = {"PASS": "TACKLE", "SHOOT": "", "LOB": "SLIDE", "THROUGH": ""}
	elif fives.on and fives.deep(man): n["SHOOT"] = "CLEAR"
	if not fives.on: n["THROUGH"] = ""
	hud.keys["TRICK"].word = "SWITCH" if fives.on and not own and not fives.one else "TRICK"
	for k: String in n: hud.keys[k].word = n[k]
func _panel() -> void:
	var ui := CanvasLayer.new(); add_child(ui); var full := Control.new(); ui.add_child(full); full.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); full.mouse_filter = Control.MOUSE_FILTER_IGNORE; _shade(full); full.add_child(hud); hud.build(self)
	full.add_child(word); word.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP); word.grow_horizontal = Control.GROW_DIRECTION_BOTH; word.offset_top = 92; word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; word.add_theme_font_override("font", Ui.font("Bold")); word.add_theme_font_size_override("font_size", 64); word.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.45)); word.add_theme_constant_override("shadow_offset_y", 3); word.modulate.a = 0.0
	full.add_child(menu); menu.build(self); full.add_child(entrance); entrance.build(self); add_child(entrance.ar); entrance.ar.clear(); full.add_child(lift); lift.build(self); full.add_child(show_); show_.build(self); full.add_child(tv); tv.build(self); full.add_child(curtain); curtain.build(self); _rate(); _hush()

# --- in and out of the pages
func go_home() -> void: curtain.stop(); _leave(); fives.stop(); _balls(false); _duel(false); _keep(false); fives.rival = Fives.RIVAL; fives.by_itself = false; show_off = true; get_viewport().disable_3d = true; slow = 1.0; _hush(); _let_go(); menu.open("home")
func _hush() -> void: AudioServer.set_bus_mute(0, quiet or show_off or curtain.on)
func _on_with_it() -> void: menu.close(); fives.stop(); fives.by_itself = false; show_off = false; get_viewport().disable_3d = false; _hush(); _let_go()
func _let_go() -> void: # no finger counts any more
	_stick = -1; _thumb = Vector2.ZERO; _hold = ""; _charge = 0.0; blast = false; man.want = Vector2.ZERO; man.sprint = false; fives.pressing = false; fives.calling = false; for k in hud.keys: hud.keys[k].set_meta("by", -1)
func play_friendly(good: float) -> void: _on_with_it(); _balls(false); _duel(false); _keep(false); _leave(); fives.rival = visitors(good); fives.name_ = Nations.name_of(land) if land else League.YOU; fives.start()
## The others in a friendly. A strong country is stronger than a weak one at the same level.
func visitors(good: float) -> Dictionary:
	if guest == "": var r := Clubs.fill(Fives.RIVAL.duplicate(), club.plays); r.level = good; return r
	var r := Nations.side(guest, Nations.ALL[land][3] if land else club.shirt(), Nations.faces(land) if land else club.plays); r.level = clampf(good + (Nations.ALL[guest][2] - 1.6) * 0.4, 0.0, 2.0); r.set("asked", good); return r
## The goalkeeper sees the game from behind his own back unless he chooses otherwise; the others keep what they chose for themselves.
var eye_gk := 7
func eye_for(c) -> int: return eye_gk if (c.place == 0 if c is Career or c is Duty else c == null and fives.one and fives.goalie) else eye
func look_from(v: int, c = null, all := false) -> void:
	if not all and eye_for(c) == eye_gk and ((c is Career or c is Duty) and c.place == 0 or c == null and fives.one and fives.goalie): eye_gk = v
	else: eye = v
	_save(); if fives.on and not show_off: view = v
func play_by(k: String) -> void: rules = k; _save()
func choose_place(k: String) -> void:
	if k in Place.VENUES: big = k
	else: where = k
	_save()
## The man his owner made: in a match he is one of the drills' two, put aside.
func owner_() -> Runner: return fives._was[0] if fives.on else man
func _paused() -> bool: return menu.visible and not show_off
func pause() -> void: if not menu.visible: _let_go(); menu.open("pause")

func _input(e: InputEvent) -> void:
	if curtain.on: return
	if e is InputEventScreenTouch:
		_idle = 0.0
		if e.pressed:
			if menu.visible: menu.touch(e.position); return
			if show_.on: show_.touch(e.position); return
			if replay.on: replay.stop(); tv.wipe(); tv._t = Tv.LONG * Tv.HID; return
			if lift.on: lift.leave(); return
			if fives.on and fives.phase == "intro": fives._t = maxf(fives._t, Fives.INTRO); if e.position.x > get_viewport().get_visible_rect().size.x * 0.4: return # the thumb on the stick counts at once
			if fives.on and fives.phase == "goal" and fives._t > 1.0 and fives._t < Fives.SHOW and fives.led(): fives._t = Fives.SHOW; return # on to the replay
			if fives.on and fives.watched and hud.bench_touch(e.position): return
			if hud.pause.get_global_rect().grow(16).has_point(e.position): pause(); return
			if fives.on and fives.watched: return # there is nobody under the thumb
			for b: String in hud.keys:
				var key: Hud.Key = hud.keys[b]
				if key.visible and e.position.distance_to(key.get_global_rect().get_center()) < key.size.x / 2.0 + 14.0:
					if b == "SPRINT": man.sprint = true; hud.keys[b].set_meta("by", e.index)
					elif fives.on and fives.hands() and b in Hud.Key.WHICH: fives.order(b)
					elif fives.on and not fives.mine() and b in Hud.Key.WHICH: # without the ball the same keys win it back
						if fives.gloved():
							match b:
								"SHOOT": fives.dive_()
								"THROUGH" when not fives.ours(): fives.calling = true; hud.keys[b].set_meta("by", e.index)
								"PASS" when fives.ours(): fives.wants = 2.5; sounds.calls.ask(fives, man)
							return
						match b:
							"LOB" when not (fives.one and fives.ours()): fives.tackle(true)
							"SHOOT" when not (fives.one and fives.ours()): fives.clear_()
							"THROUGH" when not (fives.one and fives.ours()): fives.calling = true; hud.keys[b].set_meta("by", e.index)
							"PASS" when fives.one and fives.ours(): fives.wants = 2.5; sounds.calls.ask(fives, man)
							"PASS": fives.press(); hud.keys[b].set_meta("by", e.index)
					elif b == "LOB" and duelling and man.ball == null: duel.slide()
					elif b == "SHOOT" and duelling and man.ball == null: pass
					elif b == "PASS" and duelling and man.ball == null: duel.stand()
					elif b == "SHOOT" and _in_air(): _kick("hard", 0.25); _hold = b; _charge = 0.0; _late = true; hud.keys[b].set_meta("by", e.index) # told now, struck when it comes down; how long he holds it still counts
					elif b == "PASS" and man.ball and man.touch.high: _kick("side", 0.4) # and headed on
					elif b in Hud.Key.WHICH:
						if man.ball and (man.touch.mine() or man.touch.coming) and _hold == "" and man.state != "kick": _hold = b; _charge = 0.0; _from = e.position; blast = false; _rush = man.sprint or _ran < 0.5; hud.keys[b].set_meta("by", e.index)
					elif b == "TRICK":
						if fives.on and not fives.mine(): fives.change()
						elif man.ball: man.touch.trick()
					return
			var s := get_viewport().get_visible_rect().size; if _stick < 0 and e.position.x < s.x * 0.45 and e.position.y > s.y * 0.3: _stick = e.index; _leave(); _steer(e.position)
		else:
			if e.index == _stick: _stick = -1; man.want = Vector2.ZERO
			if hud.keys["SPRINT"].get_meta("by", -1) == e.index: man.sprint = false; _ran = 0.0; hud.keys["SPRINT"].set_meta("by", -1)
			if hud.keys["PASS"].get_meta("by", -1) == e.index: fives.pressing = false
			if hud.keys["THROUGH"].get_meta("by", -1) == e.index: fives.calling = false
			if _hold != "" and hud.keys[_hold].get_meta("by", -1) == e.index: hud.keys[_hold].set_meta("by", -1); _hold = _release()
	elif e is InputEventScreenDrag and _hold == "SHOOT" and not _late and e.index == int(hud.keys["SHOOT"].get_meta("by", -1)):
		blast = _from.y - e.position.y > (26.0 if blast else 42.0) # back down takes it back
	elif e is InputEventScreenDrag and e.index == _stick:
		_steer(e.position)

## The stick does not travel with the thumb: what counts is where the thumb is, seen from the middle of the ring.
func _steer(p: Vector2) -> void:
	var d := (p - hud.stick.position) / 88.0; var l := d.length(); _thumb = Vector2.ZERO if l < 0.16 else d / l * clampf((l - 0.16) / 0.72, 0.0, 1.0); man.want = _thumb.rotated(_view_turn()); _idle = 0.0

const DRILLS := ["PASSING", "HIGH BALLS", "TACKLES", "GOALKEEPER", "3 A SIDE", "LEAGUE", "CUP", "CAREER", "WORLD CUP", "MANAGER"]
func _which() -> int: return (4 if fives.contest == null else 6 if fives.contest is Cup else 7 if fives.contest is Career else 8 if fives.contest is WorldCup else 9 if fives.contest is Manager else 5) if fives.on else 1 if high else 2 if duelling else 3 if keeping else 0
func _start(i: int) -> void:
	if i == 9: manager.open(); return
	if i == 8: world.open(); return
	if i == 7: career.open(); return
	if i == 6: cup.open(); return
	if i == 5: league.open(); return # the match itself starts from its page
	if show_off: _on_with_it()
	if fives.early: fives.early = false; place.go("field")
	_leave(); if i != _which(): fives.stop(); _balls(false); _duel(false); _keep(false)
	if i == 1: _balls(true)
	elif i == 2: _duel(true)
	elif i == 3: _keep(true)
	elif i == 4: fives.start()
	_said = man.touch.grades; word.text = DRILLS[i]; word.modulate = Color(1, 1, 1, 2.0)

## The next match of the league or of a cup.
func play_contest(c) -> void: _on_with_it(); _balls(false); _duel(false); _keep(false); _leave(); fives.contest = c; fives.name_ = c.name_of(0); fives.rival = c.foe(); fives.was_one = fives.one; fives.one = c.one; fives.start()

func _save() -> void:
	if not OS.has_feature("mobile"): return
	var c := ConfigFile.new(); c.set_value("player", "gift", _gift); c.set_value("player", "style", owner_().touch.style); c.set_value("player", "moves", owner_().touch.has); c.set_value("player", "foot", owner_().touch.prefer); c.set_value("game", "kits", kits); c.set_value("game", "show", show_.wants); c.set_value("game", "goalie", fives.goalie); c.set_value("game", "eye_gk", eye_gk); c.set_value("game", "where", where); c.set_value("game", "big", big); c.set_value("game", "short", short); c.set_value("game", "rules", rules); c.set_value("game", "land", land); c.set_value("game", "guest", guest); c.set_value("game", "eye", eye); c.set_value("game", "one", fives.one if not fives.contest else false); c.set_value("game", "strong", menu.strong); c.set_value("game", "quiet", quiet); c.set_value("game", "rate", shows_rate); c.save(OWNER)

func _load() -> void:
	var c := ConfigFile.new(); if not OS.has_feature("mobile") or c.load(OWNER) != OK: return
	_gift = clampi(int(c.get_value("player", "gift", _gift)), 0, GIFTS.size() - 1); man.touch.style = clampi(int(c.get_value("player", "style", 0)), -1, 1); var had: Dictionary = c.get_value("player", "moves", {})
	for k: String in man.touch.has: man.touch.has[k] = bool(had.get(k, true))
	man.touch.prefer = clampi(int(c.get_value("player", "foot", -1)), -1, 1); var w := str(c.get_value("game", "where", where)); if w in Place.COURTS: where = w
	kits = bool(c.get_value("game", "kits", false)); short = bool(c.get_value("game", "short", false)); w = str(c.get_value("game", "big", big)); if w in Place.VENUES: big = w
	land = str(c.get_value("game", "land", "")); guest = str(c.get_value("game", "guest", "")); if not Nations.ALL.has(land): land = ""
	if not Nations.ALL.has(guest) or guest == land: guest = ""
	rules = "futsal" if str(c.get_value("game", "rules", rules)) == "futsal" else "street"
	show_.wants = clampi(int(c.get_value("game", "show", 2)), 0, 2); eye = 7 if int(c.get_value("game", "eye", 2)) == 7 else 2; fives.one = bool(c.get_value("game", "one", false)); fives.goalie = bool(c.get_value("game", "goalie", false)); eye_gk = 2 if int(c.get_value("game", "eye_gk", 7)) == 2 else 7; menu.strong = clampi(int(c.get_value("game", "strong", 1)), 0, Menu.LEVELS.size() - 1); quiet = bool(c.get_value("game", "quiet", false)); shows_rate = bool(c.get_value("game", "rate", false))

## How good he is on the ball, out of 100. It decides how quickly he gets round, how close he keeps it, and how much good timing is worth.
func _rate() -> void: owner_().mind.skill = clampf((GIFTS[_gift] - 55) / 40.0, 0.0, 1.0)

## High balls: he waits in front of goal with his back to it, and his team mate has the balls beside him.
func _balls(on: bool) -> void:
	if mate == null or on == high: return
	_leave(); high = on; _hold = ""; bare = false; view = 0 if on else 6
	for r: Runner in [man, mate]: r.touch.reset(); r.touch.early = []; r.ball = null; r.pace = 0.0; r.mind._go("idle", 0.2)
	for i in 6: homes[i] = Vector3(24.6 - 0.75 * (i % 2), 0, -4.6 - 0.65 * i) if on else Vector3(41.0 - 1.2 * (i % 2), 0, -10.0 + 4.0 * i); balls[i].put(homes[i]); balls[i].visible = true; _gone[balls[i]] = 0.0
	man.position = Cross.HERE if on else Vector3(23, 0, 3); mate.position = Cross.THERE if on else Vector3(34, 0, -1); var d := mate.position - man.position; man.facing = atan2(d.x, d.z); mate.facing = atan2(-d.x, -d.z); _look = man.position + Vector3.UP; _line = man.facing
	ball = balls[0]
	if on: ball.put(mate.position + Vector3(sin(mate.facing), 0, cos(mate.facing)) * 0.5); mate.ball = ball; cross._wait = 1.2
	else: give(true)

## Tackling: the other man runs with the ball.
func _duel(on: bool) -> void:
	if mate == null or on == duelling: return
	_leave(); duelling = on; _hold = ""; bare = false; view = 2 if on else 6
	for r: Runner in [man, mate]: r.touch.reset(); r.touch.early = []; r.ball = null; r.pace = 0.0; r.mind._go("idle", 0.2)
	man.position = Vector3(4, 0, 8) if on else Vector3(23, 0, 3); mate.position = Vector3(-14, 0, 0) if on else Vector3(34, 0, -1); mate.facing = PI / 2 if on else -PI / 2; man.facing = -PI / 2 if on else PI / 2; _look = man.position + Vector3.UP; _line = man.facing; ball = balls[0] if on else balls[3]
	if on: ball.put(mate.position + Vector3(0.6, 0, 0)); mate.ball = ball; duel._goes = 1.0; duel._lane = 0.0; duel._rest = 0.0
	else: give(true)

## Shots at a goalkeeper.
func _keep(on: bool) -> void:
	if mate == null or on == keeping: return
	_leave(); keeping = on; _hold = ""; bare = false; view = 0 if on else 6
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
## The edges of a match are a little darker than its middle: the eye goes to the court, as under floodlights.
var shade := TextureRect.new()
func _shade(on: Control) -> void:
	var g := Gradient.new(); g.offsets = PackedFloat32Array([0.0, 0.52, 1.0]); g.colors = PackedColorArray([Color(0.02, 0.02, 0.05, 0.0), Color(0.02, 0.02, 0.05, 0.0), Color(0.02, 0.02, 0.05, 0.55)])
	var t := GradientTexture2D.new(); t.gradient = g; t.width = 128; t.height = 64; t.fill = GradientTexture2D.FILL_RADIAL; t.fill_from = Vector2(0.5, 0.56); t.fill_to = Vector2(1.06, 1.06)
	shade.texture = t; shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; shade.stretch_mode = TextureRect.STRETCH_SCALE; shade.mouse_filter = Control.MOUSE_FILTER_IGNORE; on.add_child(shade); shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); shade.visible = false
func _view_turn() -> float: var f := -cam.global_basis.z; return atan2(f.x, -f.z)

var _near := Vector3.ZERO
var _told_him := false
var _blasts := false
var _late := false ## SHOOT was pressed with the ball still in the air
func _in_air() -> bool: return man.touch.high if man.ball else high or not ball.held and (ball.spot.y > 0.6 or ball._hop > 2.0) and ball.position.distance_to(man.position) < 30.0 and (mate == null or mate.ball != ball or mate.touch.passed == man)
func _release() -> String:
	if not _late: _blasts = blast and _hold == "SHOOT"; _kick({"SHOOT": "hard", "LOB": "lob", "THROUGH": "through"}.get(_hold, "side"), _charge)
	elif not man.touch._then.is_empty(): man.touch._then[1] = maxf(_charge, 0.25)
	elif not man.touch.early.is_empty(): man.touch.early[1] = maxf(_charge, 0.25)
	_late = false; blast = false; _blasts = false; return ""

## Kicks where the stick points. A shot that would only just miss is brought inside the post.
func _kick(kind: String, p: float) -> void:
	if fives.on: fives.kick(kind, p, _rush, _blasts); return
	if kind != "hard" and mate and not keeping:
		var d := mate.position - man.position; if man.want.length() < 0.12 or absf(wrapf(atan2(man.want.x, man.want.y) - atan2(d.x, d.z), -PI, PI)) < 0.8: man.touch.ask(kind, p, mate, _rush); return # PASS is always along the ground, LOB is high
	if kind == "hard" and _in_air():
		var e := goal.position - man.position; var w := atan2(man.want.x, man.want.y) if man.want.length() > 0.12 else atan2(e.x, e.z + randf_range(-2.4, 2.4))
		if man.ball == null: man.touch.early = [kind, p, null, false, w]
		else: man.touch.ask(kind, p, null, false, w)
		return
	man.touch.ask(kind, p, null, _rush); if _blasts: man.touch.drive()
	if kind != "hard" or man.touch.asked == "": return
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
func _heard(n: String, loud: float, high: float) -> void: sounds.air.once(n, loud, high)
func tick(dt: float) -> void:
	part_was = part; var due := part * Mover.TICK + dt; beats = int((due + 0.00001) / Mover.TICK); part = clampf(due / Mover.TICK - beats, 0.0, 1.0)
	_idle += dt if _idle < 90.0 or not warm.on else 0.0
	if _stick >= 0:
		_idle = 0.0; if not (fives.on and fives.blind): man.want = _thumb.rotated(_view_turn())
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
	if fives.on:
		var him: Runner = fives.who(); var o := (ball.position - him.position) * Vector3(0.5, 0, 0.5); if fives.phase == "goal" and fives._t > 0.45: o = Vector3.ZERO
		o = o.limit_length(5.0); if fives.gloved() and him == man and fives.phase != "goal": var far_ := (ball.position - him.position) * Vector3(1, 0, 0.7); var l_ := far_.length(); o = far_ / maxf(l_, 0.01) * maxf(l_ * 0.5, l_ - 7.0) # the goalkeeper watches the game: the picture goes with the ball and comes back to him with it
		var see_ := him.position + o + Vector3(0, 0.95, 0); if view == 2: see_.z = minf(see_.z, Fives.B - 3.5) # never down past the edge of the place
		_look = _look.lerp(see_, 1.0 - exp(-4.0 * dt))
	else: _look = _look.lerp(man.position + see + Vector3(0, 0.95, 0), 1.0 - exp(-10.0 * dt))
	_swing = lerp_angle(_swing, man.facing, 1.0 - exp(-2.2 * dt)) if _stick < 0 else _swing; var f := Vector3(sin(_swing), 0, cos(_swing))
	if mate and _stick < 0: var d := mate.position - man.position; _line = lerp_angle(_line, atan2(d.x, d.z), 1.0 - exp(-1.3 * dt))
	var aim := _look; var wide_ := 34.0
	match view:
		6: # over his shoulder, with his team mate in the picture
			var g := Vector3(sin(_line), 0, cos(_line)); var far := clampf(man.position.distance_to(mate.position), 4.0, 16.0) if mate else 9.0; cam.position = _look - g * 4.7 - g.cross(Vector3.UP) * 2.6 + Vector3(0, 0.75, 0); aim = _look + g * far * 0.34 + Vector3(0, -0.3, 0)
		0: # behind him, a little to one side, always toward the goal
			var g := Vector3(goal.position.x + 12.0 - _look.x, 0, -_look.z).normalized(); cam.position = _look - g * 6.6 + g.cross(Vector3.UP) * 1.9 + Vector3(0, 1.35, 0); if keeping: aim = _look + Vector3(0, 1.0, 0) + g.cross(Vector3.UP) * 1.1 # the goal is to be seen beside the buttons
		1: cam.position = _look + Vector3(0, 0.35, 7.0)
		2: # from the side, low enough to see where they are
			_close = lerpf(_close, 0.62 if fives.on and fives.phase == "goal" and fives._t > 0.45 else 1.0, 1.0 - exp(-2.2 * dt)); if not fives.on: cam.position = _look + Vector3(0, 9.0, 20.0)
			else: # the television's place: on a rail beside the court. It goes along with the game, comes only half the way when the ball crosses the court, and turns a little: the boards and the people behind them stay in the picture
				var x_ := clampf(_look.x, -Fives.L + 4.0, Fives.L - 4.0); var rail := Vector3(x_ * 0.88, 7.1, _look.z * 0.5 + 16.9); var near_ := (rail - _look).length()
				cam.position = _look + (rail - _look) * _close; aim = Vector3(lerpf(_look.x, clampf(_look.x, -Fives.L + 2.0, Fives.L - 2.0), _close), 1.45, lerpf(_look.z, _look.z * 0.7 - 0.7, _close)); wide_ = clampf(34.0 * 18.0 / near_, 29.0, 38.0)
		7: # close behind his man: toward the goal with the ball, toward the ball without it
			var him: Runner = fives.who(); var to := (goal.position if fives.mine() else ball.position) - him.position; to.y = 0.0
			if fives.gloved() and him == man: to = (to.normalized() + Vector3(0.9 * fives.sides[0].dir, 0, 0)).normalized() * to.length() # never with the goal between him and the camera
			if to.length() > 1.5: _line = lerp_angle(_line, atan2(to.x, to.z), 1.0 - exp(-2.4 * dt))
			var g := Vector3(sin(_line), 0, cos(_line)); var from := him.position + Vector3(0, 1.0, 0); _near = _near.lerp(from, 1.0 - exp(-9.0 * dt)) if _near.distance_to(from) < 4.0 else _near.lerp(from, 1.0 - exp(-5.0 * dt)); var gk_ := fives.gloved() and him == man
			cam.position = _near - g * (3.6 if gk_ else 5.4) + Vector3(0, 1.75, 0); aim = _near + g * 5.0 + Vector3(0, -0.35, 0); wide_ = 52.0 if gk_ else 34.0
			if gk_: # from inside his goal, between the posts
				var w_: float = fives.sides[0].dir; cam.position.x = maxf(cam.position.x * w_, -Fives.L - 1.05) * w_
				if cam.position.x * w_ < -Fives.L + 0.3: cam.position.z = clampf(cam.position.z, -Goal.W + 0.3, Goal.W - 0.3)
				cam.position.y = 2.35; aim = _near + g * 7.0 + Vector3(0, -0.45, 0)
		3: cam.position = _look - f * 6.0 + Vector3(0, 1.3, 0)
		5: cam.position = _look + f.rotated(Vector3.UP, 0.5) * 6.4 + Vector3(0, 0.4, 0)
		4: cam.position = _look + f * 6.0 + Vector3(0, 0.3, 0)
	if fives.on and fives.phase == "goal" and fives._t > 1.15 and fives.led(): # the television goes to the scorer: from in front of him, near the ground
		var h := fives.hero.position; _at_him = h if fives._t < 1.3 else _at_him.lerp(h, 1.0 - exp(-6.0 * dt)); cam.position = _at_him + Vector3(-1.3, 1.25, 5.6); aim = _at_him + Vector3(0.25, 0.72, 0)
	if fives.on and lift.on: aim = lift.film(cam)
	elif fives.on and fives.phase == "intro" and entrance.on: aim = entrance.film(cam)
	elif fives.on and fives.phase == "intro": # the camera flies in: low along the line, then up to where it stays
		var u := smoothstep(0.0, 1.0, clampf((fives._t - Entrance.CINEMA) / (Fives.INTRO - Entrance.CINEMA), 0.0, 1.0)); var from := Vector3(-11.0, 1.25, 7.6); cam.position = from.lerp(cam.position, u) + Vector3(0, 1.1 * sin(u * PI), 0); aim = Vector3(-1.0, 1.0, 0).lerp(aim, u)
	if fives.on and fives.cut_ < Fives.CUT + Fives.BACK and fives.laws and fives.laws.taker and fives.led(): # a kick is to be taken: first a look at him, then back to the game
		var l: Futsal = fives.laws; var h := l.taker.position; var g := Fives.up(l._look()); var side := g.cross(Vector3.UP); var u := smoothstep(0.0, 1.0, (fives.cut_ - Fives.CUT) / Fives.BACK); var from := h + g * 4.6 + side * 1.5 + Vector3(0, 1.25, 0); var at := h + Vector3(0, 0.95, 0)
		if l.kind in ["free", "ten", "penalty"]: from = l.spot - g * 5.6 + side * 1.6 + Vector3(0, 1.9, 0); at = l.spot + g * 4.0 + Vector3(0, 0.8, 0)
		if u <= 0.0: _look = l.spot + Vector3(0, 0.95, 0)
		cam.position = from.lerp(cam.position, u); aim = at.lerp(aim, u)
	if not entrance.on and not lift.on: cam.fov = wide_ if fives.phase != "goal" else 34.0
	if fives.on and fives.back_goal: for q: Goal in [fives.back_goal, fives.front_goal]: q.open_(q == fives.sides[0].own and view == 7 and fives.gloved() and fives.phase == "play" and absf(cam.position.x) > Fives.L - 0.4 and cam.position.x * q.position.x > 0.0) # he looks out through the net
	shade.visible = fives.on and not menu.visible and not show_.on
	cam.look_at(aim); if entrance.on and entrance.tilt: cam.rotate_object_local(Vector3.BACK, entrance.tilt)
	if place.folk: place.folk.look(ball.position)
	if place.fans: place.fans.look(ball.position)
	man.seen_from(cam); if mate: mate.seen_from(cam)

func _drill(dt: float) -> void:
	man.step(dt); if mate: mate.step(dt); _apart()
	if duelling: duel.meet()
	_tend(dt); _bodies()

## Where he was, written down every two seconds: when the app has been cut off in the middle, the next start shows where.
const VERSION := "0.76.0" ## the same as in export_presets.cfg (tools/apk.sh looks)
const NOTE := "user://last.txt"
var _noted := 0.0
var _cut := ""
func _note(what: String) -> void: if OS.has_feature("mobile"): var f := FileAccess.open(NOTE, FileAccess.WRITE); if f: f.store_string(what)
func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_CLOSE_REQUEST]: _note("")
	if what in [NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_EXIT_TREE] and globe: globe.stop()
	if what == NOTIFICATION_APPLICATION_PAUSED and is_node_ready(): pause()
	if what == NOTIFICATION_WM_GO_BACK_REQUEST: # the phone's own key: one page back, and out of the first one
		if curtain.on: pass
		elif not menu.visible: pause()
		elif menu.page == "home": _note(""); get_tree().quit()
		elif menu.page == "ended": go_home()
		elif menu.hits.has("BACK"): (menu.hits["BACK"][1] as Callable).call()
		elif menu.page == "pause": menu.close()
func _process(dt: float) -> void:
	_noted += dt; if _noted > 2.0: _noted = 0.0; _note("%s %s %s, %s, %d fps, slowest %d ms" % [DRILLS[_which()], fives.board.text if fives.on else "", fives.phase, man.state, Engine.get_frames_per_second(), int(_worst * 1000)])
	if not globe.on and league.file != "" and not curtain.on and Engine.get_process_frames() > 40: globe.start() # the pictures come first
	if curtain.on: return # nothing moves and nothing is heard until all of it is there
	if show_off: pass
	elif _paused(): pass
	elif show_.on: show_.tick(minf(dt, 0.125))
	elif replay.on: replay.tick(minf(dt, 0.125))
	else:
		var p: float = slow * (fives.pace_() if fives.on else 1.0) * (hud.quick if fives.on and fives.watched and fives.phase == "play" else 1.0); tick(minf(dt, 0.125) * p); if fives.on and fives.led() and not replay.on: replay.keep(minf(dt, 0.125) * p)
	_worst = maxf(_worst, dt); _since += dt
	if _since > 0.5: hud.rate.text = "%d FPS   slowest %d ms   %d%%" % [Engine.get_frames_per_second(), int(_worst * 1000), int(get_viewport().scaling_3d_scale * 100)] + ("   last cut off at: " + _cut if _cut != "" and Time.get_ticks_msec() < 60000 else ""); hud.rate.visible = shows_rate; _since = 0.0; _worst = 0.0
	hud.show_()
	if man.touch.grades != _said: # only for the thumb, not while he trains by himself
		_said = man.touch.grades; if _idle < 6.0 and not fives.on: word.text = man.touch.graded; word.modulate = Color(1.0, 0.45, 0.35) if man.touch.heavy > 0.45 else (Color(0.5, 1.0, 0.5) if man.mind.timing > 0.3 else Color(1.0, 0.9, 0.5))
	contact.work(fives.men if fives.on else [man], ball.position)
	word.modulate.a = maxf(word.modulate.a - dt * 0.8, 0.0); word.visible = not menu.visible
