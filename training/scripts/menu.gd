class_name Menu extends Control
## The pages: home, a match, the league, training, his player, settings, pause. Each is put together afresh when it opens; what can be touched on it stands in hits.
var main
var page := ""
var hits := {} ## name -> [Control, what it does]
var _from := "home"
const LEVELS := [["EASY", 0.12], ["FAIR", 0.5], ["STRONG", 0.75], ["TOP", 0.97]]
var strong := 1

func build(m) -> void: main = m; set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE; visible = false; get_viewport().size_changed.connect(func(): main.hud.place_(); if visible: open(page))
func at(k: String) -> Vector2: return (hits[k][0] as Control).get_global_rect().get_center()
func touch(p: Vector2) -> void:
	for k in hits:
		if (hits[k][0] as Control).get_global_rect().has_point(p): var do: Callable = hits[k][1]; main.sounds.tap(); do.call(); return
func close() -> void: visible = false; page = ""; hits = {}; _clear()
func _clear() -> void: for c in get_children(): remove_child(c); c.queue_free()

func open(what: String) -> void:
	if what in ["home", "pause"]: _from = what
	page = what; visible = true; hits = {}; _clear(); var s := get_viewport().get_visible_rect().size
	var veil := ColorRect.new(); veil.color = Color(Ui.NIGHT, 0.62 if what == "pause" else 0.80); veil.size = s; veil.mouse_filter = MOUSE_FILTER_IGNORE; add_child(veil)
	call("_" + what, s)

func _hit(k: String, c: Control, do: Callable) -> void: hits[k] = [c, do]
func _key(k: String, r: Rect2, do: Callable, main_one := false, word := "") -> void:
	var p := Ui.box(self, r, Ui.GREEN if main_one else Color(1, 1, 1, 0.14)); Ui.text(p, word if word else k, Rect2(Vector2.ZERO, r.size), 32 if main_one else 26, Color.WHITE, "Bold", HORIZONTAL_ALIGNMENT_CENTER); _hit(k, p, do)
func _head(what: String, s: Vector2) -> void:
	Ui.box(self, Rect2(60, 42, 8, 44), Ui.GREEN, 0); Ui.text(self, what, Rect2(84, 34, s.x - 400, 60), 50, Color.WHITE, "Bold")
func _back_key(s: Vector2) -> void: _key("BACK", Rect2(60, s.y - 96, 180, 60), func(): open(_from))

## A white tile: a picture if there is one, its name and a line under it.
func _tile(k: String, r: Rect2, line: String, pic: String, do: Callable, on := false) -> void:
	var foot := 92.0; var p := Ui.box(self, r, Ui.TILE, 4); p.clip_contents = true
	if pic: Ui.picture(p, pic, Rect2(0, 0, r.size.x, r.size.y - foot))
	Ui.box(p, Rect2(0, r.size.y - foot, 6, foot), Ui.GREEN, 0); Ui.text(p, k, Rect2(22, r.size.y - foot + 8, r.size.x - 30, 44), 36, Ui.INK, "Bold"); Ui.text(p, line, Rect2(22, r.size.y - foot + 48, r.size.x - 30, 32), 22, Ui.SOFT, "Medium"); _hit(k, p, do)
	if on: var b := Panel.new(); var st := Ui.style(Color(0, 0, 0, 0), 4); st.set_border_width_all(6); st.border_color = Ui.GREEN; b.add_theme_stylebox_override("panel", st); b.size = r.size; b.mouse_filter = MOUSE_FILTER_IGNORE; p.add_child(b)

## A row of choices, one of them taken.
func _pick(name_: String, words: Array, taken: int, r: Rect2, do: Callable) -> void:
	Ui.text(self, name_, Rect2(r.position, Vector2(r.size.x, 32)), 22, Color(0.72, 0.78, 0.86), "SemiBold"); var w := r.size.x / words.size()
	for i in words.size():
		var p := Ui.box(self, Rect2(r.position.x + w * i, r.position.y + 36, w - 4, r.size.y - 36), Ui.TILE if i == taken else Color(1, 1, 1, 0.13), 4); Ui.text(p, words[i], Rect2(Vector2.ZERO, p.size), 24, Ui.INK if i == taken else Color.WHITE, "Bold", HORIZONTAL_ALIGNMENT_CENTER); _hit(words[i], p, do.bind(i))

# --- the pages
func _home(s: Vector2) -> void:
	Ui.text(self, "BOLA 27", Rect2(60, 28, 400, 70), 62, Color.WHITE, "Bold"); Ui.text(self, "STREET FOOTBALL", Rect2(268, 45, 400, 44), 28, Color(0.72, 0.78, 0.86), "Medium"); Ui.text(self, "VERSION " + main.VERSION, Rect2(s.x - 360, 45, 300, 44), 20, Color(0.6, 0.66, 0.75), "Medium", HORIZONTAL_ALIGNMENT_RIGHT)
	var x := 60.0; var y := 122.0; var w := s.x - 120.0; var h := s.y - y - 48.0; var g := 14.0; var a := w * 0.44; var b := (w - a - g * 2) / 2.0; var h2 := (h - g) / 2.0; var l: League = main.league
	_tile("KICK OFF", Rect2(x, y, a, h), "Three against three. Next: " + str(Place.LIST[main.where].name).to_lower(), main.where, open.bind("match")); x += a + g
	_tile("LEAGUE", Rect2(x, y, b, h2), "%s, %d stars" % [str(League.DIVISIONS[l.division]).capitalize(), l.stars], "estate" if main.where != "estate" else "roof", func(): l.open())
	_tile("TRAINING", Rect2(x + b + g, y, b, h2), "Passing, high balls, tackles, goalkeeper", "field", open.bind("training"))
	_tile("MY PLAYER", Rect2(x, y + h2 + g, b, h2), "His foot, style and moves", "beach" if main.where != "beach" else "school", open.bind("player"))
	_tile("SETTINGS", Rect2(x + b + g, y + h2 + g, b, h2), "Camera, sound, frame rate", "school" if main.where != "school" else "roof", open.bind("settings"))

func _match(s: Vector2) -> void:
	_head("KICK OFF", s); var w := s.x - 120.0; var n := Place.COURTS.size(); var g := 14.0; var each := (w - g * (n - 1)) / n
	for i in n: var k: String = Place.COURTS[i]; _tile(Place.LIST[k].name, Rect2(60 + (each + g) * i, 112, each, 300), Place.LIST[k].town, k, func(): main.choose_place(k); open("match"), k == main.where)
	var third := (w - 40.0) / 3.0
	_pick("YOU PLAY AS", ["WHOLE TEAM", "ONE PLAYER"], int(main.fives.one), Rect2(60, 436, third, 100), func(i): main.fives.one = i == 1; main._save(); open("match"))
	_pick("THE OTHERS", LEVELS.map(func(q): return q[0]), strong, Rect2(80 + third, 436, third, 100), func(i): strong = i; main._save(); open("match"))
	_pick("CAMERA", ["SIDE", "CLOSE"], int(main.eye == 7), Rect2(100 + third * 2, 436, third, 100), func(i): main.look_from(7 if i else 2); open("match"))
	_back_key(s); _key("PLAY", Rect2(s.x - 400, s.y - 106, 340, 74), func(): main.play_friendly(LEVELS[strong][1]), true, "PLAY")

func _training(s: Vector2) -> void:
	_head("TRAINING", s); var w := s.x - 120.0; var g := 14.0; var each := (w - g * 3) / 4.0
	for i in 4: _tile(main.DRILLS[i], Rect2(60 + (each + g) * i, 150, each, 380), ["With a team mate", "Chest, head, volley", "Win the ball", "Shoot past him"][i], ["field", "beach", "estate", "school"][i], func(): close(); main._start(i))
	_back_key(s)

func _player(s: Vector2) -> void:
	_head("MY PLAYER", s); var w := (s.x - 120.0 - 40.0) / 3.0; var t: Touch = main.owner_().touch
	_pick("SKILL ON THE BALL", main.GIFTS.map(func(v): return str(v)), main._gift, Rect2(60, 108, w, 100), func(i): main._gift = i; main._rate(); main._save(); open("player"))
	_pick("STYLE", main.STYLES, t.style + 1, Rect2(80 + w, 108, w, 100), func(i): t.style = i - 1; main._save(); open("player"))
	_pick("FOOT", main.FEET, posmod(t.prefer + 1, 3), Rect2(100 + w * 2, 108, w, 100), func(i): t.prefer = [-1, 0, 1][i]; main._save(); open("player"))
	Ui.text(self, "HIS MOVES", Rect2(60, 224, 400, 32), 22, Color(0.72, 0.78, 0.86)); var n := Touch.MOVES.size(); var cols := 3; var tall := ceili(float(n) / cols); var high := minf((s.y - 376.0) / tall, 62.0); var i := 0
	for k: String in Touch.MOVES:
		var on: bool = t.has[k]; var p := Ui.box(self, Rect2(60 + (w + 20) * (i % cols), 262 + high * (i / cols), w, high - 6), Ui.TILE if on else Color(1, 1, 1, 0.10), 4); Ui.text(p, Touch.MOVES[k], Rect2(18, 0, w - 90, high - 6), 23, Ui.INK if on else Color(0.8, 0.84, 0.9)); Ui.text(p, "ON" if on else "OFF", Rect2(w - 78, 0, 60, high - 6), 22, Ui.GREEN if on else Color(0.65, 0.7, 0.78), "Bold", HORIZONTAL_ALIGNMENT_RIGHT); _hit("move " + k, p, func(): t.has[k] = not t.has[k]; main._save(); open("player")); i += 1
	_back_key(s)

func _settings(s: Vector2) -> void:
	_head("SETTINGS", s); var w := minf(s.x - 120.0, 900.0)
	_pick("CAMERA IN A MATCH", ["SIDE", "CLOSE"], int(main.eye == 7), Rect2(60, 130, w, 108), func(i): main.look_from(7 if i else 2); open("settings"))
	_pick("SOUND", ["SOUND ON", "SOUND OFF"], int(main.quiet), Rect2(60, 262, w, 108), func(i): main.quiet = i == 1; main._hush(); main._save(); open("settings"))
	_pick("FRAME RATE ON THE SCREEN", ["HIDE", "SHOW"], int(main.shows_rate), Rect2(60, 394, w, 108), func(i): main.shows_rate = i == 1; main._save(); open("settings"))
	_back_key(s)

func _pause(s: Vector2) -> void:
	var f: Fives = main.fives; var x := s.x / 2.0 - 230.0; var list := [["RESUME", func(): close()]]
	if f.on:
		list += [["CAMERA: " + ("CLOSE" if main.eye == 7 else "SIDE"), func(): main.look_from(2 if main.eye == 7 else 7); open("pause")]]
		if not f.league: list += [["YOU PLAY AS: " + ("ONE PLAYER" if f.one else "WHOLE TEAM"), func(): f.choose(); main._save(); open("pause")], ["START AGAIN", func(): main.play_friendly(f.rival.level)]]
	else: list += [["WARM UP", func(): close(); main._warm_up()], ["BALL: " + ("WITHOUT" if main.bare else "WITH"), func(): main.give(main.man.ball == null); close()], ["CAMERA: " + str(main.VIEWS[main.view]).to_upper(), func(): main.view = (main.view + 1) % 7; open("pause")], ["SPEED: " + ("QUARTER" if main.slow < 1.0 else "REAL"), func(): main.slow = 0.25 if main.slow == 1.0 else 1.0; open("pause")]]
	list += [["MY PLAYER", open.bind("player")], ["QUIT", func(): main.go_home()]]; var h := 62.0 * list.size(); var y := (s.y - h) / 2.0 + 24.0; Ui.text(self, "PAUSED", Rect2(x, y - 82, 460, 60), 52, Color.WHITE, "Bold")
	for i in list.size():
		var q: Array = list[i]; var p := Ui.box(self, Rect2(x, y + 62 * i, 460, 56), Ui.TILE, 4); if i == 0: Ui.box(p, Rect2(0, 0, 6, 56), Ui.GREEN, 0)
		Ui.text(p, q[0], Rect2(24, 0, 420, 56), 28, Ui.INK, "Bold"); _hit(str(q[0]).get_slice(":", 0), p, q[1])
	if f.league: Ui.text(self, "QUIT now and this match is not counted.", Rect2(x, y + h + 4, 460, 34), 22, Color(0.8, 0.84, 0.9), "Medium")

func _league(s: Vector2) -> void:
	var l: League = main.league; _head(League.DIVISIONS[l.division], s); Ui.text(self, "SEASON %d      %d STARS%s" % [l.season, l.stars, "      %d TITLES" % l.titles if l.titles > 1 else "      1 TITLE" if l.titles else ""], Rect2(s.x - 660, 42, 600, 44), 26, Color(0.8, 0.85, 0.92), "SemiBold", HORIZONTAL_ALIGNMENT_RIGHT)
	var w := (s.x - 134.0) * 0.60; var p := Ui.box(self, Rect2(60, 112, w, 466), Ui.TILE, 4); var cols := [w * 0.50, w * 0.58, w * 0.66, w * 0.74, w * 0.84, w * 0.95]; var row := func(y: float, c: Array, ink: Color, f: String) -> void:
		Ui.text(p, c[0], Rect2(20, y, 40, 58), 26, ink, f); Ui.text(p, c[1], Rect2(64, y, w * 0.4, 58), 27, ink, f); for i in 6: Ui.text(p, c[i + 2], Rect2(cols[i] - 70, y, 74, 58), 26, ink, f, HORIZONTAL_ALIGNMENT_RIGHT)
	row.call(4.0, ["", "TEAM", "P", "W", "D", "L", "+/-", "PTS"], Ui.SOFT, "SemiBold"); var n := 0
	for i in l.order():
		var y := 62.0 + 66.0 * n; n += 1; var r: Array = l.rows[i]; Ui.box(p, Rect2(0, y, w, 62), Ui.GREEN if i == 0 else Color(0, 0, 0, 0.035), 0); row.call(y + 2.0, [str(n), l.name_of(i), str(r[0] + r[1] + r[2]), str(r[0]), str(r[1]), str(r[2]), "%+d" % (r[3] - r[4]), str(l.points(i))], Color.WHITE if i == 0 else Ui.INK, "Bold" if i == 0 else "SemiBold")
	var x := 74.0 + w; var v := s.x - 60.0 - x; var c := Ui.box(self, Rect2(x, 112, v, 340), Ui.TILE, 4); c.clip_contents = true; Ui.box(c, Rect2(0, 0, 6, 340), Ui.GREEN, 0); var y := 14.0
	for q in l.words(): var t := Ui.text(c, q[0], Rect2(24, y, v - 40, q[1] + 12), q[1], Ui.INK if q[2] else Ui.SOFT, "Bold" if q[2] else "Medium"); t.name = "line%d" % int(y); y += q[1] + 12.0
	_pick("YOU PLAY AS", ["WHOLE TEAM", "ONE PLAYER"], int(l.one), Rect2(x, 470, v, 104), func(i): l.one = i == 1; l.store(); open("league"))
	_key("BACK", Rect2(60, s.y - 96, 180, 60), func(): main.go_home()); _key("PLAY", Rect2(x, s.y - 106, v, 74), func(): l.go(), true, "PLAY" if l.ended == "" else "NEXT SEASON")
