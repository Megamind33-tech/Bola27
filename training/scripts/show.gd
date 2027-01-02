class_name Show extends Control
## The television round a match: the studio before and after it, the best of it again, the press, and what it means for the life of the one player: scenes with people who sit, stand and speak. One touch goes on to the next sentence, SKIP ends it all. While it runs the court is not drawn.
const ROLE := {"H": ["NALA MORROW", "HOST"], "A": ["DEX OKORO", "ANALYST"], "B": ["VIKTOR HALE", "ANALYST"], "R": ["JUNE ARDEN", "REPORTER"], "C": ["THE COACH", ""], "S": ["A SCOUT", ""], "D": ["THE DIRECTOR", ""], "G": ["YOUR AGENT", ""], "M": ["TEAM PHYSIO", ""], "P": ["THE SPONSOR", ""]}
const WHO := {"H": 2, "A": 1, "B": 0, "R": 6, "C": 7, "S": 4, "D": 3, "G": 5, "M": 9, "P": 8}
## Where a scene plays; the light there: where from, its colour, how strong, and the colour and strength of the rest.
const ROOM := {"scout": "club", "offer": "office", "agent": "cafe", "coach": "locker", "hurt": "clinic", "healed": "clinic", "ban": "locker", "firm": "lounge", "pay": "office", "form": "gym", "slump": "gym", "fans1": "cafe", "fans2": "home", "goals10": "locker", "first": "locker", "champ": "office", "hello": "office", "night": "gym", "call": "office", "call_again": "locker", "call_cup": "locker", "dropped": "office", "cap10": "locker", "world_home": "home", "final_talk": "locker", "chat_coach": "gym", "chat_agent": "cafe", "chat_doctor": "clinic", "chat_boss": "office", "chat_scout": "club", "win5": "locker", "derby_lost": "home", "own_raise": "cafe", "own_bar": "lounge", "own_tired": "clinic", "own_losing": "locker", "own_winning": "locker", "own_scout": "club", "own_bench": "gym"}
const LIGHT := {"studio": [Vector3(-34, -24, 0), Color(1.0, 0.95, 0.90), 1.25, Color(0.72, 0.80, 1.0), 0.50], "office": [Vector3(-22, 48, 0), Color(1.0, 0.96, 0.90), 1.15, Color(0.92, 0.94, 1.0), 0.50], "club": [Vector3(-38, -30, 0), Color(1.0, 0.84, 0.62), 1.05, Color(0.95, 0.80, 0.62), 0.45], "cafe": [Vector3(-25, -50, 0), Color(1.0, 0.95, 0.88), 1.2, Color(1.0, 0.92, 0.82), 0.48], "garage": [Vector3(-40, 30, 0), Color(0.95, 0.98, 1.0), 1.05, Color(0.85, 0.90, 1.0), 0.45], "gym": [Vector3(-45, 20, 0), Color(0.97, 0.98, 1.0), 1.15, Color(0.90, 0.92, 1.0), 0.52], "locker": [Vector3(-48, -22, 0), Color(0.97, 0.99, 1.0), 1.05, Color(0.86, 0.91, 1.0), 0.50], "clinic": [Vector3(-30, 40, 0), Color(0.97, 0.99, 1.0), 1.15, Color(0.94, 0.97, 1.0), 0.60], "dinner": [Vector3(-32, 30, 0), Color(1.0, 0.86, 0.66), 1.0, Color(1.0, 0.86, 0.70), 0.42], "lounge": [Vector3(-30, -42, 0), Color(1.0, 0.92, 0.80), 1.1, Color(0.96, 0.90, 0.84), 0.48], "home": [Vector3(-20, 52, 0), Color(1.0, 0.97, 0.92), 1.25, Color(0.94, 0.96, 1.0), 0.55], "press": [Vector3(-30, 24, 0), Color(1.0, 0.97, 0.93), 1.25, Color(0.88, 0.92, 1.0), 0.48]}
var main
var on := false
var wants := 2 ## 0 nothing, 1 only the highlights, 2 everything
static var say_ := {}
var list := [] ## what is still to come: [do]
var _then := Callable()
var beats := [] ## of the scene that is running: {who, text, cam, pic}
var at := -1
var _t := 0.0
var _long := 0.0
var _room := ""
var view: SubViewport
var world: Node3D
var cam: Camera3D
var sun: DirectionalLight3D
var fill: DirectionalLight3D
var air: Environment
var frame := Control.new() ## picture, people, desk: all that the camera sees
var back := TextureRect.new()
var wall := Control.new() ## what hangs on the wall or the stand behind him
var people := TextureRect.new()
var desk := TextureRect.new()
var over := Control.new() ## words and keys
var card := Control.new() ## a board beside the speaker
var board: Board
var voice := AudioStreamPlayer.new()
var cast_ := {} ## letter -> Cast
var _whom := {} ## letter -> [name, role] for this scene
var _push := 0.0
var _zoom := 1.0
var hits := [] ## [rect, do]
var _reel := 0
var _style := 0
var mic: Node3D

func build(m) -> void:
	main = m; set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE; visible = false; clip_contents = true; Ui.shade(self, Rect2(0, 0, 3000, 900), Color(0.01, 0.015, 0.03), Color(0.01, 0.015, 0.03)); add_child(frame)
	for c: Control in [back, wall, people, desk]: c.mouse_filter = MOUSE_FILTER_IGNORE; frame.add_child(c)
	for c: TextureRect in [back, people, desk]: c.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	frame.mouse_filter = MOUSE_FILTER_IGNORE; over.mouse_filter = MOUSE_FILTER_IGNORE; card.mouse_filter = MOUSE_FILTER_IGNORE; add_child(card); add_child(over); add_child(voice); set_process(false); Told.open_(main.league.file)
static func lines() -> Dictionary:
	if say_.is_empty(): say_ = JSON.parse_string(FileAccess.get_file_as_string("res://assets/say/say.json"))
	return say_
func _stage() -> void: # the small world they stand in, made when it is first needed
	if view: return
	view = SubViewport.new(); view.own_world_3d = true; view.transparent_bg = true; view.msaa_3d = Viewport.MSAA_4X; view.render_target_update_mode = SubViewport.UPDATE_DISABLED; main.add_child(view); world = Node3D.new(); view.add_child(world); air = Environment.new(); air.background_mode = Environment.BG_COLOR; air.background_color = Color(0, 0, 0, 0); air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; air.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new(); we.environment = air; view.add_child(we); sun = DirectionalLight3D.new(); fill = DirectionalLight3D.new(); view.add_child(sun); view.add_child(fill); cam = Camera3D.new(); view.add_child(cam); cam.current = true; people.texture = view.get_texture()

## Behind the curtain: the studio and its people are drawn once.
func warm() -> void:
	_stage(); _empty(); var x := -1.34; for k in ["A", "H", "B"]: var c := _call(k); c.position = Vector3(x, 0.0, 0.1); c.act("sit0", 0.0); x += 1.34
	_hang("studio_wide"); _look(Vector3(0, 1.42, 6.4), Vector3(0, 1.16, 0), 22.0); desk.texture = Pic.of("res://assets/rooms/studio_desk.png"); desk.visible = true; desk.size = back.size; desk.position = back.position
func cool() -> void:
	if on or not view: return
	visible = false; main.get_viewport().disable_3d = false; view.render_target_update_mode = SubViewport.UPDATE_DISABLED

# --- what comes, and when
## Before a match: only when there is something to talk about.
func before() -> void:
	var f: Fives = main.fives; f.tale.begins(); if wants < 2 or not f.led(): return
	var all := Tale.before(f); if all.is_empty(): return
	if all[0][1] < 60.0 and Told.ago("studio_pre") < 3: return
	Told.when_.studio_pre = Told.n; var b := [_line("pre", "wide", {"kind": "versus"})]; for i in mini(all.size(), 2): b.append(_line(all[i][0], "", all[i][2]))
	var first := [_studio.bind(b)]; if f.contest is Duty and Lift.last(f.contest): first.append(_life.bind("final_talk", {"land": f.contest.me}, main.career)) # the last words before a final
	_begin(first, _to_the_court)
func _to_the_court() -> void:
	if main.entrance.on: main.fives._t = main.entrance._from(0); main.sounds.drums(true) # the intro's clock begins as much before its end as it is long, not at nought
	main.tv.cut(Club.bright(main.fives.shirt()))
## After it. The result has been booked already: whoever goes away now loses nothing.
func after(then: Callable) -> void:
	var f: Fives = main.fives; var c = f.contest; var t: Tale = f.tale; Told.result(t.was.get("title", ""), f.sides[0].score, f.sides[1].score); if wants == 0 or not f.led(): Told.store(); then.call(); return
	var todo := []; if main.replay.reel: todo.append(_highlights)
	if wants == 2:
		var s := t.stories(); var big: bool = Told.streak(t.was.get("title", ""), "WDL") % 2 == 0 or c == null or s[0][1] > 70.0; var b := [_line(t.end_(), "wide", {"kind": "score"}), _line(s[0][0], "", s[0][2])]; if s.size() > 1 and big: b.append(_line(s[1][0], "", s[1][2], b[1].who))
		if c is Career and c.mark >= 7.6: b.append(_line("you_great", "", _me(c)))
		elif c is Career and c.mark < 5.4 and c.mark > 0.0: b.append(_line("you_poor", "", _me(c)))
		b.append(_line("close", "wide", {"kind": "table"} if c is Season else {"kind": "score"})); todo.append(_studio.bind(b))
		var life := Tale.life(c, t.was, t) if c is Career and t.was.has("offers") else []
		if c is Duty: life = Tale.land(c)
		var ask := ""; if c is Manager: Told.form["desk"] = (str(Told.form.get("desk", "")) + ("W" if f.sides[0].score > f.sides[1].score else "D" if f.sides[0].score == f.sides[1].score else "L")).right(8); ask = Desk.due(c)
		if ask: todo.append(_desk.bind(ask, c))
		elif c and not (c is Career and c.stands() == "INJURED"): todo.append(_press)
		if life: todo.append(_life.bind(life[0][0], life[0][2], c if c is Career else main.career))
	_begin(todo, then)
## Something happened in the life of the one player without a match.
func scene(c: Career, w: Dictionary, then: Callable) -> void:
	var life := Tale.life(c, w, null) if wants == 2 and w.has("offers") else []; if life.is_empty(): then.call(); return
	_begin([_life.bind(life[0][0], life[0][2], c)], then)
func _me(c: Career) -> Dictionary: return {"kind": "man", "g": {"name": c.name_, "face": c.face, "side": 0}, "big": "%.1f" % c.mark, "what": "HIS MARK"}
func _begin(todo: Array, then: Callable) -> void:
	if todo.is_empty(): then.call(); return
	list = todo; _then = then; on = true; main._let_go(); main.hud.visible = false; AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Air"), -60.0); _next()
func _next() -> void:
	_clear(); if list.is_empty(): _stop(); return
	(list.pop_front() as Callable).call()
func _stop() -> void:
	on = false; visible = false; list = []; beats = []; _reel = 99; _room_(true); voice.stop(); _then_say = null; main.replay.stop(); main.replay.reel = []; _clear(); _empty(); if view: view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	main.get_viewport().disable_3d = false; main.hud.visible = true; AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Air"), 0.0); Told.store(); var t := _then; _then = Callable(); if t.is_valid(): t.call()
func _clear() -> void:
	for c in over.get_children(): over.remove_child(c); c.queue_free()
	for c in card.get_children(): card.remove_child(c); c.queue_free()
	for c in wall.get_children(): wall.remove_child(c); c.queue_free()
	hits = []; board = null
func _empty() -> void:
	for k in cast_: cast_[k].queue_free()
	cast_ = {}; if mic: mic.queue_free(); mic = null
## One of the ways to say it, never the one that was heard last.
func _line(k: String, cam_ := "", pic := {}, not_ := "") -> Dictionary:
	var all: Array = lines().lines[k]; var i := Told.pick(k, all.size()); if not_ and all.size() > 1 and all[i][0][0] == not_: i = Told.pick(k, all.size())
	var q := {"who": all[i][0][0], "text": all[i][0][1], "cam": cam_, "pic": pic}; var g: Dictionary = pic.get("g", {}); if not g.get("own", false) and Spoken.at(q.who, str(g.get("name", ""))): q.name = g.name # of whom they speak
	return q

# --- what is seen
func _hang(room: String, flip := false, zoom := 1.0, shift := 0.0) -> void: # the picture behind them, and its light
	_room = room; var s := size; var k := s.y / 720.0 * zoom; back.texture = Pic.of("res://assets/rooms/%s.jpg" % room) if room != "press" else null; var h := 760.0 if not room.begins_with("studio") else 756.0; var w := 1680.0; if w * k < s.x: k = s.x / w
	back.size = Vector2(w, h) * k; back.position = (s - back.size) / 2.0 + Vector2(shift * s.x, 0); back.position.x = clampf(back.position.x, s.x - back.size.x, 0.0); back.flip_h = flip; frame.size = s; frame.pivot_offset = s / 2.0; people.size = s; people.position = Vector2.ZERO; view.size = Vector2i((s * minf(float(DisplayServer.window_get_size().y) / s.y, 1.25)).max(Vector2(64, 64))); view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var l: Array = LIGHT["studio" if room.begins_with("studio") else room]; sun.rotation_degrees = l[0] * Vector3(1, -1.0 if flip else 1.0, 1); sun.light_color = l[1]; sun.light_energy = l[2]; air.ambient_light_color = l[3]; air.ambient_light_energy = l[4]; fill.rotation_degrees = Vector3(-18, 180.0 + l[0].y, 0); fill.light_color = l[3]; fill.light_energy = l[2] * 0.55; desk.visible = false; visible = true; _room_(true); main.get_viewport().disable_3d = true; _push = 0.0
func _call(letter: String, k := -1) -> Cast:
	if cast_.has(letter): return cast_[letter]
	var c := Cast.new(); world.add_child(c); cast_[letter] = c; return c.cast(WHO[letter] if k < 0 else k)
func _look(from: Vector3, to: Vector3, fov: float) -> void: cam.look_at_from_position(from, to); cam.fov = fov

func _studio(b: Array) -> void:
	_stage(); _empty(); var x := -1.34; for k in ["A", "H", "B"]: var c := _call(k); c.position = Vector3(x, 0.0, 0.18 if k != "H" else 0.02); c.rotation.y = -x * 0.2; c.act("sit0" if k != "B" else "sit1", 0.0); x += 1.34
	_whom = {}; _run(b, _in_studio)
func _in_studio(q: Dictionary) -> void:
	var s := size; var k: float = s.y / 720.0; var who: String = q.who
	for l in cast_: cast_[l].at_ = Vector3(0, 1.3, 7.0) if l == who else cast_[who].position + Vector3(0, 1.25, 0.1); cast_[l].visible = q.cam == "wide" or l == who; cast_[l].act(["says0", "says1", "says2", "says3"][(at + l.unicode_at(0)) % 4] if l == who else ["sit0", "sit1", "sit2"][(at + l.unicode_at(0)) % 3], 0.5)
	if q.cam == "wide":
		_hang("studio_wide"); _look(Vector3(0, 1.42, 6.4), Vector3(0, 1.16, 0), 22.0); desk.texture = Pic.of("res://assets/rooms/studio_desk.png"); desk.visible = true; desk.size = back.size; desk.position = back.position; board = Board.new(); wall.add_child(board); wall.position = back.position; var z := back.size.x / 1680.0; board.show_(main.fives, q.pic); board.scale = Vector2.ONE * (740.0 / Board.W * z); board.position = Vector2(470, 59) * z; wall.size = s
	else:
		var c: Cast = cast_[who]; _hang("studio_close", who == "B"); var wide: float = tan(deg_to_rad(7.5)) * s.x / s.y * 3.3; var head := c.position + Vector3(0, 1.20, 0); _look(head + Vector3(wide * 0.50, 0.03, 3.3), head + Vector3(wide * 0.50, -0.02, 0), 15.0)
		if q.pic: board = Board.new(); card.add_child(board); board.show_(main.fives, q.pic); var z := minf(s.x * 0.50 / Board.W, 1.0) * k; board.scale = Vector2.ONE * z; board.position = Vector2(s.x - Board.W * z - 40.0, 96.0)

## Him, as he stands there: in the kit or in his own clothes.
func _him(r_face: int, kit_: bool) -> Cast:
	if cast_.has("Y"): return cast_.Y
	var f: Fives = main.fives; for q in Ground.KITS: if not Looks.KITS.has(q): Looks.KITS[q] = Ground.KITS[q]
	var r := Runner.new(); r.face = r_face; r.looks = "home"; var who: Runner = null; for m in f.sides[0].men: if m.face == r_face: who = m
	r.number = who.number if who else 7; var c := Cast.new(); world.add_child(c); c.own(r); cast_["Y"] = c; var look_: Dictionary = f.kit() if f.on else f.contest.kit() if f.contest is Season else main.club.look(); main.club.wear(r, 2, r_face, who.get_meta("figures") if who and who.get_meta("seat") else [70, 70, 70, 70, 70], look_); if not kit_: r.clothe([1, 2, 0][Told.n % 3]); r.paint({"shirt": Kit.ink([16, 2, 19, 5][Told.n % 4]), "second": Kit.ink(16)})
	return c
## After a match that counts they want to hear the man of the evening.
func _press() -> void:
	_stage(); _empty(); var f: Fives = main.fives; var t := f.tale; var him := t._who(main.man) if f.contest is Career else t.most(0) if t.most(0) else t._who(f.sides[0].men[2]); var q := t.asked(him); var ask := _line(q[0][0], "ask"); _whom = {"Y": [him.name, f.name_]}; var kind: String = q[0][2]
	_him(him.face, true); _call("R"); var ans := range(3).map(func(i): return _line("a_%s%d" % [kind, i], "him")); _run([ask, {"pick": ans, "who": "Y", "text": "", "cam": "him", "pic": {}}], _in_press)
func _in_press(q: Dictionary) -> void:
	var him: Cast = cast_.Y; var her: Cast = cast_.R
	if q.cam == "ask":
		him.visible = false; her.visible = true; her.position = Vector3.ZERO; her.rotation.y = 0.35; her.at_ = Vector3(1.0, 1.66, 3.0); her.act("talk%d" % (Told.n % 3), 0.3); _hang("lounge", false, 1.25); _look(Vector3(0.10, 1.48, 2.5), Vector3(0.10, 1.38, 0), 24.0); if mic: mic.visible = false
		return
	her.visible = false; him.visible = true; him.position = Vector3.ZERO; him.rotation.y = -0.16; him.at_ = Vector3(-0.9, 1.6, 2.2); him.glad = 1.0 if main.fives.sides[0].score > main.fives.sides[1].score else 0.0; him.act("talk1" if q.has("said") else "stand0", 0.3); _hang("press"); _sponsors(); _look(Vector3(0.0, 1.62, 2.3), Vector3(0.0, 1.50, 0), 23.0); _mics()
func _sponsors() -> void: # the wall with the firms' names behind him
	if wall.get_child_count(): return
	var s := size; wall.position = Vector2.ZERO; wall.size = s; Ui.shade(wall, Rect2(Vector2.ZERO, s), Color(0.90, 0.92, 0.95), Color(0.66, 0.70, 0.77)); var k: Array = Brand.ALL.keys(); var w := 330.0; var i := 0
	for y in 6:
		for x in ceili(s.x / w) + 1:
			var at_ := Rect2(x * w - (w / 2.0 if y % 2 else 0.0), 18 + y * 122.0, w - 46, 74)
			if (x + y) % 3 == 0: Emblem.put(wall, main.fives.kit().emblem if main.fives.land() == "" else Emblem.of(main.fives.name_, main.fives.shirt()), at_.position + Vector2(w / 2.0 - 70, -12), 98.0)
			else: var b: Array = Brand.ALL[k[(i * 3 + Told.n) % k.size()]]; i += 1; var p := Ui.box(wall, at_, b[2], 4); Ui.text(p, k[(i * 3 - 3 + Told.n) % k.size()], Rect2(0, 0, w - 46, 74), 40, b[3], "Bold", HORIZONTAL_ALIGNMENT_CENTER)
func _mics() -> void:
	if mic: mic.visible = true; return
	mic = Node3D.new(); world.add_child(mic); var i := 0
	for q in [[Vector3(-0.15, 1.27, 0.50), Color(0.75, 0.06, 0.08), -0.5], [Vector3(0.05, 1.25, 0.55), Color(0.05, 0.2, 0.62), 0.15], [Vector3(0.22, 1.28, 0.48), Color(0.03, 0.42, 0.30), 0.55]]:
		var n := Node3D.new(); mic.add_child(n); n.position = q[0]; n.rotation = Vector3(-0.55, 0, q[2] * 0.6); i += 1
		for p in [["ball", 0.032, 0.062, Color(0.05, 0.05, 0.055), 0.055], ["box", 0.058, 0.058, q[1], -0.01], ["rod", 0.016, 0.24, Color(0.03, 0.03, 0.035), -0.15]]:
			var g := MeshInstance3D.new(); var m: PrimitiveMesh
			if p[0] == "ball": m = SphereMesh.new(); m.radius = p[1]; m.height = p[2] * 1.15
			elif p[0] == "box": m = BoxMesh.new(); m.size = Vector3(p[1], p[2], p[1])
			else: m = CylinderMesh.new(); m.top_radius = p[1]; m.bottom_radius = p[1] * 0.8; m.height = p[2]
			var k := StandardMaterial3D.new(); k.albedo_color = p[3]; k.roughness = 0.5 if p[0] != "ball" else 0.85; m.material = k; g.mesh = m; g.position.y = p[4]; n.add_child(g)

## A scene: he and somebody who wants something of him.
func _life(k: String, words: Dictionary, c: Career) -> void:
	_stage(); _empty(); var all: Array = lines().lines[k]; var talk: Array = all[Told.pick(k, all.size())]; var n: int = words.get("n", 1); var b := []; var other := ""
	for q in talk:
		var t := str(q[1]).replace("{club}", c.own().capitalize()).replace("{tier}", str(words.get("tier", "")).capitalize()).replace("{n}", ["", "one", "two", "three", "four"][n]); var j := t.find(". one"); if n == 1: t = t.replace("ne matches", "ne match")
		for w in ["one", "two", "three", "four"]: t = t.replace(". %s match" % w, ". %s match" % w.capitalize())
		if q[0] != "Y": other = q[0]
		b.append({"who": q[0], "text": t, "cam": "two" if b.is_empty() else "one", "pic": {}})
	var role: Array = ROLE[other].duplicate(); if words.has("from"): role[1] = Season.called_(words.from)
	elif words.has("firm"): role[1] = words.firm
	elif words.has("land") and other == "C": role = ["NATIONAL COACH", Nations.name_of(words.land)]
	elif other in ["C", "D"]: role[1] = c.own()
	_whom = {"Y": [c.name_, c.own()], other: role}; _room = ROOM.get(k, ROOM.get(k.split("_")[0], "office")); var place := _room; var him := _him(c.face, k in ["first", "goals10", "coach_task", "final_talk", "cap10", "win5"]); var he := _call(other, WHO.P if words.has("land") and other == "C" else -1); him.position = Vector3(0.52, 0, 0); him.rotation.y = -1.05; he.position = Vector3(-0.52, 0, 0.05); he.rotation.y = 1.0; him.glad = 1.0 if k in ["champ", "pay", "first", "offer_up", "healed", "goals10", "call", "call_cup", "world_home", "win5", "cap10"] else 0.0; _run(b, _in_scene.bind(place))
## The owner of a club, and somebody who wants to know what is to be done.
func _desk(k: String, c: Manager) -> void:
	_stage(); _empty(); Desk.heard(k); var who: String = Desk.WHO[k]; var ask := _line("own_" + k, "two"); var a := range(3).map(func(i): var q := _line("own_%s%d" % [k, i], "one"); var n := Desk.cost(c, k, i); q.desk = k; q.head = Desk.ANSWERS[k][i][0] + ("" if n == 0 else "  -%d" % n if n > 0 else "  +%d" % -n); q.dear = n > c.money; return q)
	var role: Array = ROLE[who].duplicate(); if who in ["C", "D"]: role[1] = c.own()
	_whom = {"Y": ["YOU", "THE OWNER"], who: role}; var place: String = ROOM.get("own_" + k, "office"); var him := _him(c.face_(), false); var he := _call(who); him.position = Vector3(0.52, 0, 0); him.rotation.y = -1.05; he.position = Vector3(-0.52, 0, 0.05); he.rotation.y = 1.0; him.glad = 0.0; _run([ask, {"pick": a, "who": "Y", "text": "", "cam": "one", "pic": {}}], _in_scene.bind(place))
func _in_scene(q: Dictionary, place: String) -> void:
	for l in cast_:
		var c: Cast = cast_[l]; var o: Cast = cast_[cast_.keys().filter(func(z): return z != l)[0]]; c.at_ = o.position + Vector3(0, 1.66, 0); c.act("talk%d" % ((at * 2 + Told.n + l.unicode_at(0)) % 5) if l == q.who else ["stand0", "stand1", "nod"][(at + Told.n) % 3], 0.5)
	if q.cam == "two": _hang(place); _look(Vector3(0.0, 1.50, 3.5), Vector3(0.0, 1.30, 0), 25.0); return
	var s := 1.0 if q.who == "Y" else -1.0; var c: Cast = cast_[q.who]; var head := c.position + Vector3(0, 1.58, 0); _hang(place, s < 0.0, 1.35, 0.10 * s); _look(Vector3(-1.05 * s, 1.60, 1.35), head + Vector3(-0.16 * s, -0.05, 0), 27.0)

# --- sentence after sentence
var _shot_ := Callable()
func _run(b: Array, shot: Callable) -> void: beats = b; at = -1; _shot_ = shot; _go_on()
var _then_say: AudioStream; var _say_at := 0.0 ## first the name, then what there is to say of him
func _go_on() -> void:
	voice.stop(); _then_say = null; for l in cast_: cast_[l].hush()
	at += 1; if at >= beats.size(): beats = []; main.tv.cut(Ui.GOLD) if visible else null; _next(); return
	var q: Dictionary = beats[at]; var b := board; _clear(); _shot_.call(q); _t = 0.0; var s := size; _skip()
	if q.has("pick"): _pick(q); _long = INF; return
	var key := str(q.who).to_lower() + str(q.text).md5_text().left(9); var how: String = lines().mouth.get(key, ""); var path := "res://assets/say/%s.ogg" % key; if how and ResourceLoader.exists(path):
		var n: Array = Spoken.at(q.who, q.name) if q.has("name") else []
		if n: voice.stream = Spoken.sound(q.who); voice.play(n[0]); _then_say = load(path); _say_at = n[1] + 0.16; how = "57640".left(int(n[1] * Cast.FPS)).rpad(int(_say_at * Cast.FPS), "0") + how
		else: voice.stream = load(path); voice.play()
	else: how = ""; for i in int(str(q.text).length() * 0.95): how += str([1, 5, 8, 4, 7, 2, 6, 3][(i * 5 + i / 3) % 8]) if str(q.text)[mini(int(i / 0.95), str(q.text).length() - 1)] != " " else "1"
	cast_[q.who].say(how); _long = how.length() / Cast.FPS + 0.45; _words(q)
func _skip() -> void:
	var s := size; var p := Ui.bar(over, Rect2(s.x - 218, 28, 178, 48), Ui.NAVY, Ui.NAVY, 12.0, 0.0); Ui.text(p, "SKIP  »", Rect2(12, 0, 166, 48), 28, Color.WHITE, "Bold", HORIZONTAL_ALIGNMENT_CENTER); hits.append([Rect2(s.x - 240, 0, 240, 100), _stop])
func _words(q: Dictionary) -> void:
	var s := size; var who: Array = _whom.get(q.who, ROLE.get(q.who, ["", ""])); var w := minf(s.x - 320.0, 1060.0); var x := (s.x - w) / 2.0; var y := s.y - 128.0; var f := Ui.font("SemiBold"); var high := 31; var l := Ui.text(over, (Spoken.nice(q.name) + ". " if q.has("name") else "") + q.text, Rect2(x + 28, y + 2, w - 56, 92), high, Color.WHITE); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.size = Vector2(w - 56, 92); l.clip_text = false
	var p := Ui.box(over, Rect2(x, y, w, 96), Color(Ui.NAVY, 0.90), 0); over.move_child(p, l.get_index()); Ui.box(p, Rect2(0, 0, 8, 96), Ui.GOLD, 0); var n := f.get_string_size(who[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x + 48.0; var b := Ui.bar(over, Rect2(x, y - 46, n, 46), Ui.GOLD, Color(1.0, 0.70, 0.05), 0.0, 14.0); Ui.text(b, who[0], Rect2(20, 0, n, 46), 30, Ui.NAVY, "Bold")
	if who[1]: var m := f.get_string_size(who[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x + 44.0; var r := Ui.bar(over, Rect2(x + n - 12, y - 46, m, 46), Color(Ui.NAVY, 0.92), Color(Ui.NAVY, 0.92), 14.0, 14.0); Ui.text(r, who[1], Rect2(24, 0, m, 46), 24, Color.WHITE, "SemiBold")
const TONE := ["MODEST", "PROUD", "SHARP"]
func _pick(q: Dictionary) -> void:
	var s := size; var w := minf(s.x - 200.0, 1180.0); var g := 14.0; var each := (w - g * 2) / 3.0; var x := (s.x - w) / 2.0; var y := s.y - 196.0
	for i in 3:
		var a: Dictionary = q.pick[i]; var r := Rect2(x + (each + g) * i, y, each, 166); var p := Ui.box(over, r, Color(Ui.NAVY, 0.94), 0); Ui.box(p, Rect2(0, 0, each, 40), [Ui.GREEN, Ui.GOLD, Ui.RED][i], 0); Ui.text(p, a.get("head", TONE[i]), Rect2(18, 0, each, 40), 28, Ui.NAVY if i == 1 else Color.WHITE, "Bold"); var l := Ui.text(p, a.text, Rect2(18, 46, each - 32, 114), 25, Color.WHITE); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.size = Vector2(each - 32, 114); p.modulate.a = 0.45 if a.get("dear", false) else 1.0; if not a.get("dear", false): hits.append([r, _answer.bind(i, a)]) # what the club cannot pay, he cannot say
## What he says is heard: in the stands, by the coach, by the others.
func _answer(i: int, a: Dictionary) -> void:
	var c = main.fives.contest; a.said = true; beats.append(a); var fine := i < 2; if a.has("desk"): var o: Array = Desk.answer(main.manager, a.desk, i); a.note = o[0]; fine = o[1]
	else: Told.bold = i
	if a.has("desk"): pass
	elif c is Career: c.team = clampf(c.team + [0.10, -0.04, -0.16][i], 4.0, 9.5); c.fans += roundi(c.fans * [0.004, 0.015, 0.035][i]) + [1, 4, 9][i]; c.mood = clampf(c.mood + [0.0, 2.0, 3.0][i], 0.0, 100.0); main.league.store(); a.note = ["The others liked that", "More people follow you now", "The fans love it. The others do not"][i]
	elif c is Manager: c.trust = clampf(c.trust + [0.6, 1.0, -0.4][i], 0.0, 100.0); main.league.store(); a.note = ["The quarter liked that", "The quarter is proud", "Not everybody liked that"][i]
	_go_on(); if a.has("note"): var s := size; var n := Ui.font("Bold").get_string_size(a.note, HORIZONTAL_ALIGNMENT_LEFT, -1, 27).x + 60.0; var p := Ui.bar(over, Rect2(40, 96, n, 50), Ui.GREEN if fine else Ui.RED, Ui.GREEN if fine else Ui.RED, 0.0, 14.0); Ui.text(p, a.note, Rect2(22, 0, n, 50), 27, Color.WHITE, "Bold")

# --- the best of it again
## The room is there, or the court behind it is seen. Whoever presses SKIP during the highlights must find the room again the next time: it stayed away, and the next studio was only an empty court.
func _room_(yes: bool) -> void: get_child(0).visible = yes; frame.visible = yes
func _highlights() -> void: _reel = 0; _style = Told.n; beats = []; main.get_viewport().disable_3d = false; visible = true; _room_(false); _play()
func _play() -> void:
	_clear(); var r: Replay = main.replay
	while _reel < r.reel.size():
		var q: Dictionary = r.reel[_reel]; _reel += 1; if q.what == "CLOSE" and r.reel.size() > 6: continue
		_style += 1; if r.again(q, [1, 2, 3, 4, 0][_style % 5]): _tag(q); return
	_room_(true); main.tv.cut(Ui.GOLD); _next()
func _tag(q: Dictionary) -> void:
	var s := size; var g: Dictionary = q.of; _skip(); var p := Ui.bar(over, Rect2(40, 28, 258, 48), Ui.RED, Ui.RED, 0.0, 14.0); Ui.text(p, "HIGHLIGHTS", Rect2(20, 0, 230, 48), 31, Color.WHITE, "Bold"); var n: String = Tale.title(g) if q.what == "GOAL" else "SAVED!" if q.what == "SAVED" else "SO CLOSE"; var f := Ui.font("Bold"); var x := 40.0; var y := s.y - 118.0
	var line := "%s   %s" % [Tale.at_(g.clock), g.name]; var w := f.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 40).x + 60.0; var a := Ui.bar(over, Rect2(x, y, w, 62), Color(Ui.NAVY, 0.94), Color(Ui.NAVY, 0.94), 0.0, 18.0); Ui.text(a, line, Rect2(24, 0, w, 62), 40, Color.WHITE, "Bold"); var v := f.get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, 34).x + 56.0; var b := Ui.bar(over, Rect2(x + w - 12, y, v, 62), Ui.GOLD, Color(1.0, 0.70, 0.05), 18.0, 18.0); Ui.text(b, n, Rect2(28, 0, v, 62), 34, Ui.NAVY, "Bold")
	if q.what == "GOAL": Ui.bar(over, Rect2(x + w + v - 24, y, 130, 62), Color.WHITE, Color.WHITE, 18.0, 0.0); Ui.text(over, "%d - %d" % [g.a, g.b], Rect2(x + w + v - 10, y, 116, 62), 38, Ui.NAVY, "Bold", HORIZONTAL_ALIGNMENT_CENTER)

func tick(dt: float) -> void:
	if beats.is_empty() and not frame.visible: # a replay runs
		if main.replay.on: main.replay.tick(minf(dt, 0.1))
		if not main.replay.on: _play()
		return
	_t += dt; if _then_say and _t >= _say_at: voice.stream = _then_say; voice.play(); _then_say = null
	_push = minf(_push + dt, 14.0); var z := 1.0 + 0.0035 * _push; frame.scale = Vector2.ONE * z; for l in cast_: if cast_[l].visible: cast_[l].tick(minf(dt, 0.05))
	card.modulate.a = Tv.ease_((_t - 0.15) / 0.35); card.position.x = (1.0 - Tv.ease_((_t - 0.15) / 0.5)) * 90.0; if _t > _long: _go_on()
func touch(p: Vector2) -> void:
	for q in hits: if (q[0] as Rect2).has_point(p): main.sounds.tap(); (q[1] as Callable).call(); return
	if not frame.visible: main.replay.stop(); return
	if _long < INF and _t > 0.3: _go_on()
