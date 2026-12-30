extends "res://scripts/front.gd"
## The career behind the same menus: choosing who you are, the week's desk, squad, market, tables, calendar, staff, news, jobs and money; and the words over the 3D scenes of media.gd.
const W := preload("res://scripts/world.gd")
const C := preload("res://scripts/career.gd")
const Media := preload("res://scripts/media.gd")
const PATHS := [["Coach", "Take a job at any club. The board can also dismiss you.", "coach"], ["Owner", "Buy a club. Hire, fire, trade and pick the team.", "owner"], ["Founder", "Your own name, badge and colours, from the bottom of the second league.", "founder"]]
const TILES := [["Squad", 4], ["Team", 1], ["Market", 0], ["Tables", 2], ["Calendar", 1], ["Staff", 5], ["News", 3], ["Office", 2]]
var form := {path = 0, land = 0, face = 0, pos = 10, foot = 0, cm = 180, a = 0, b = 9, pat = 5, badge = 0}
var name_box := LineEdit.new()
var club_box := LineEdit.new()
var running := 0               ## days still to go by
var note := ""
var sel := ""                  ## the man tapped in a list
var tab := 0
var filt := 0
var comp_at := 0
var deal := {}                 ## talks in progress: {man, fee, wage, years, swap, step, say}
var set3d: Node3D
var ev := {}
var asked: Array = []
var ask_at := 0
var month := -1
static var loaded := false
static var trial := false      ## the world was only made for an international

func arrive() -> void:
	W.story = C
	for b: LineEdit in [name_box, club_box]: b.add_theme_font_override("font", bold); b.add_theme_font_size_override("font_size", 32); b.max_length = 22; b.hide(); add_child(b); b.text_changed.connect(func(_t: String) -> void: queue_redraw())
	var r := RandomNumberGenerator.new(); r.randomize(); name_box.text = ["Kasonde Phiri", "Ada Mwila", "Leo Hartmann", "Rui Valverde", "Sami Okoro"][r.randi() % 5]; club_box.text = "Copper Star FC"
	if Fixture.kind == "career":
		if not Fixture.result.is_empty(): C.finish_match()
		go("last" if W.w.has("last") and not W.w.last.is_empty() else "hub")
	elif Fixture.kind == "practice": C.finish_practice(); go("hub")
	elif Fixture.kind in ["training", "international"] and not Fixture.result.is_empty(): go("after")
func go(p: String) -> void: super(p); sel = "" if p != page else sel; note = ""; choosing = -1; month = -1
func _process(_d: float) -> void:
	name_box.visible = page in ["born", "who"]; club_box.visible = page == "who" and form.path == 2
	if name_box.visible: name_box.position = Vector2(size.x * 0.52, 190); name_box.size = Vector2(520, 56); club_box.position = Vector2(size.x * 0.52, 290); club_box.size = Vector2(520, 56)
	if running > 0 and page == "hub": _one_day()

func shirt_of(m: Dictionary) -> Color:
	if m.has("col"): return Color(m.col as String)
	if W.w.is_empty() or page in ["pick", "club", "plan", "born"]: return super(m)
	var f := W.find(m.get("name", "")); return Color("#d9dde3") if f.is_empty() else Color("#e8c12c") if m.get("pos", "") == "GK" else Color(W.w.clubs[f[0]].a as String)
# ---- day after day
func _one_day() -> void:
	running -= 1; var heads: int = W.w.news.size(); var top: String = W.w.news[0].h if heads else ""
	if not W.w.media.is_empty(): _open_media(); return
	if not W.advance(): running = 0; W.save(); queue_redraw(); return
	var new_: Dictionary = W.w.news[0] if not W.w.news.is_empty() else {}
	if not new_.is_empty() and new_.h != top and new_.k in ["offer", "job", "contract", "nation"] or not today().is_empty() or not W.w.media.is_empty(): running = 0
	if running == 0: W.save()
	queue_redraw()
func today() -> Array: var q := W.your_tie(); return q if not q.is_empty() else C.nation_tie()
func _carry_on() -> void:
	if W.you_club() < 0 and W.w.you.kind == "player" and not (W.w.you.get("offers", []) as Array).is_empty(): go("offers"); return
	running = 0 if running > 0 else 7
func _practise() -> void: C.ready_practice(); Fixture.minutes = LENGTHS[length]; W.save(); page = "loading"; queue_redraw(); await get_tree().process_frame; await get_tree().process_frame; get_tree().change_scene_to_file("res://main.tscn")
func _play() -> void:
	var r := C.ready_match(); Fixture.minutes = LENGTHS[length]
	if not r.ok: note = r.why; return
	W.save(); page = "loading"; queue_redraw(); await get_tree().process_frame; await get_tree().process_frame; get_tree().change_scene_to_file("res://main.tscn")
func _paper() -> void: ## let the assistant take this one
	var q := today(); if q.is_empty(): return
	if W.your_tie().is_empty(): C.nation_match(q[0], q[1])
	else: W.simulate(q[0], q[1])
	W.w.last = {c = q[0].name, r = q[1].r, a = C.team_name(int(q[1].a)), b = C.team_name(int(q[1].b)), res = {score = q[1].s, goals = [], pens = q[1].get("p", [])}}; W.save(); go("last")

# ---- who you are
func _enter() -> void: ## back to the career that was saved
	if not loaded or trial: loaded = W.restore(); trial = false
	if loaded: go("hub")
func _start() -> void:
	_dark(); text(Vector2(64, 92), "Dynasty", 56, Color.WHITE); text(Vector2(64, 132), "The rules are football's own: windows, contracts, promotion, licences. Players grow by playing and training.", 25, Color(SHEET, 0.85), body); var w := (size.x - 128 - 56) / 3.0
	for i in 3:
		var r := Rect2(64 + i * (w + 28), 176, w, size.y - 300); var on: bool = form.path == i; pill(r, BLUE if on else SHEET, 22); var t := pic(["hero_dynasty.webp", "hero_clubs.webp", "hero_cups.webp"][i]); var h := r.size.y * 0.56; var tw := h * t.get_width() / t.get_height(); draw_texture_rect(t, Rect2(r.position.x + (w - tw) * 0.5, r.position.y + 14, tw, h), false)
		mid(r.position + Vector2(0, h + 74), w, PATHS[i][0], 46, Color.WHITE if on else INK); draw_multiline_string(body, r.position + Vector2(36, h + 122), PATHS[i][1], HORIZONTAL_ALIGNMENT_CENTER, w - 72, 27, 3, Color(SHEET, 0.95) if on else DIM); zone(r, _path.bind(i))
	_foot("home"); _go_on("Choose", _chosen)
	if W.has_save(): _choice(Vector2(size.x - 64 - 300 - 336, size.y - 76), 320, "Continue saved career", _enter)
func _path(i: int) -> void:
	if form.path == i: _chosen()
	form.path = i
func _chosen() -> void: side = 0; go("who")
func _cycle(k: String, n: int, d := 1) -> void:
	form[k] = posmod(int(form[k]) + d, n)
	if k == "pos" and SPOTS[form.pos] == "GK" and form.cm < 186: form.cm = 190
func _field(y: float, label: String, value: String, k: String, n: int) -> void:
	var x := size.x * 0.52; text(Vector2(x, y - 8), label, 22, Color(SHEET, 0.75), body); pill(Rect2(x, y, 520, 56), Color(0.33, 0.36, 0.60, 0.8), 8); mid(Vector2(x + 60, y + 39), 400, value, 30, Color.WHITE)
	for s: int in [-1, 1]: var c := Vector2(x + (30 if s < 0 else 490), y + 28); draw_polyline(PackedVector2Array([c + Vector2(-6 * s, -10), c + Vector2(6 * s, 0), c + Vector2(-6 * s, 10)]), CYAN, 4, true); zone(Rect2(x if s < 0 else x + 260, y - 4, 260, 64), _cycle.bind(k, n, s))
func lands() -> Array: return W.LANDS.keys() + W.AFRICA.keys()
func _who() -> void: ## coach, owner or founder
	_dark(); text(Vector2(64, 74), PATHS[form.path][0], 46, Color.WHITE); var x := size.x * 0.52; text(Vector2(x, 182), "Your name", 22, Color(SHEET, 0.75), body)
	if form.path == 2:
		text(Vector2(x, 282), "Club name", 22, Color(SHEET, 0.75), body); _field(400, "Country", lands()[form.land], "land", lands().size()); _field(500, "First colour", "", "a", W.INKS.size()); _field(600, "Second colour", "", "b", W.INKS.size()); _field(700, "Shirt", ["Stripes", "Sash", "Halves", "Chevron", "Band", "Plain", "Tonal"][form.pat], "pat", 7)
		box(Rect2(x + 160, 510, 200, 36), Color(W.INKS[form.a])); box(Rect2(x + 160, 610, 200, 36), Color(W.INKS[form.b])); var c := {name = club_box.text, short = club_box.text.replace(" ", "").left(3).to_upper(), a = W.INKS[form.a], b = W.INKS[form.b], pattern = form.pat, shape = form.badge}; Badge.paint(self, c, Vector2(size.x * 0.26, 366), 158, tall); mid(Vector2(0, 670), size.x * 0.52, club_box.text, 46, Color.WHITE); zone(Rect2(size.x * 0.12, 200, size.x * 0.28, 420), _cycle.bind("badge", 4)); mid(Vector2(0, 708), size.x * 0.52, "Tap the badge to change its shape", 23, Color(SHEET, 0.7), body)
	else:
		var c: Dictionary = clubs[pick[0]]; Badge.paint(self, c, Vector2(x + 90, 380), 74, tall); text(Vector2(x + 190, 370), c.name, 40, Color.WHITE, bold, 420); text(Vector2(x + 190, 408), "%s   %s seats" % [c.ground.name, _thousands(int(c.ground.seats))], 24, Color(SHEET, 0.75), body); text(Vector2(x, 500), "Change the club on the left. Bigger clubs ask for more, sooner.", 24, Color(SHEET, 0.75), body)
		var lg: String = c.league; var n := 0; var lgs := ["English League", "Spanish League", "Italian League", "German League", "French League", "African Clubs"]
		for i in 6: var r := Rect2(64 + (i % 3) * 232, 108 + (i / 3) * 56, 222, 48); pill(r, BLUE if lgs[i] == lg else Color(0.33, 0.36, 0.60, 0.5)); mid(Vector2(r.position.x, r.position.y + 33), 222, lgs[i], 23, Color.WHITE); zone(r, _league.bind(lgs[i]))
		for j in clubs.size():
			if clubs[j].league != lg: continue
			var q := Vector2(64 + 69 + (n % 5) * 138, 300 + (n / 5) * 138); n += 1; if pick[0] == j: pill(Rect2(q - Vector2(64, 60), Vector2(128, 132)), BLUE, 10)
			Badge.paint(self, clubs[j], q - Vector2(0, 14), 34, tall); mid(q + Vector2(-66, 56), 132, clubs[j].name, 17, Color.WHITE, body); zone(Rect2(q - Vector2(66, 62), Vector2(132, 134)), func() -> void: pick[0] = j)
	_foot("start"); _go_on("Begin", _begin)
func _begin() -> void:
	var p: String = PATHS[form.path][2]; var id: int = pick[0]; note = "Building the world"; C.start(p, name_box.text.strip_edges() if name_box.text.strip_edges() != "" else "The Coach", id, {nation = lands()[form.land] if form.path == 2 else clubs[id].land, club = club_box.text, a = W.INKS[form.a], b = W.INKS[form.b], pattern = form.pat, shape = form.badge}); loaded = true; trial = false; Fixture.clubs = []; clubs = Fixture.all(); go("hub")
const SPOTS := ["GK", "RB", "CB", "LB", "DM", "CM", "AM", "RM", "LM", "RW", "CF", "LW"]
func homes() -> Array: return ["England", "Spain", "France", "Germany", "Italy", "Zambia", "Nigeria", "Morocco", "Egypt", "South Africa", "Ghana", "Senegal", "Ivory Coast", "Cameroon", "DR Congo", "Tanzania", "Mali", "Algeria", "Tunisia", "Brazil", "Argentina", "Portugal", "Netherlands", "Belgium", "Japan", "United States"]
const FACES := [[0, 1.0], [2, 1.0], [3, 1.0], [6, 1.0], [7, 1.0], [8, 1.0], [9, 1.0], [10, 1.0], [11, 1.0], [4, 1.0], [16, 1.0], [12, 0.44], [14, 0.44], [15, 0.44], [18, 0.44], [22, 0.44], [1, 1.0], [5, 1.0], [12, 1.0], [14, 1.0], [15, 1.0], [18, 1.0], [19, 1.0], [20, 1.0], [21, 1.0], [22, 1.0]]
func _born() -> void: ## your own player
	_dark(); text(Vector2(64, 74), "Player Career", 46, Color.WHITE); text(Vector2(64, 112), "Seventeen, raw, and three clubs were watching on Sunday. Any post on the pitch, in goal too.", 24, Color(SHEET, 0.8), body); var x := size.x * 0.52; text(Vector2(x, 182), "Your name", 22, Color(SHEET, 0.75), body)
	_field(300, "Country", homes()[form.land % homes().size()], "land", homes().size()); _field(400, "Position", SPOTS[form.pos % SPOTS.size()], "pos", SPOTS.size()); _field(500, "Strong foot", ["Right", "Left"][form.foot % 2], "foot", 2); _field(600, "Height", "%d cm" % form.cm, "cm", 400); form.cm = clampi(form.cm, 164, 199); _field(700, "Face", "%d of %d" % [int(form.face) % FACES.size() + 1, FACES.size()], "face", FACES.size())
	var f: Array = FACES[int(form.face) % FACES.size()]; draw_circle(Vector2(size.x * 0.27, 440), 236, Color(0.33, 0.36, 0.60, 0.45), true, -1, true); face({look = f}, Rect2(size.x * 0.27 - 220, 210, 440, 440))
	_foot("home"); _go_on("Begin", _begin_player)
	if W.has_save(): _choice(Vector2(size.x - 64 - 300 - 336, size.y - 76), 320, "Continue saved career", _enter)
func _begin_player() -> void:
	var f: Array = FACES[int(form.face) % FACES.size()]; C.start("player", name_box.text.strip_edges() if name_box.text.strip_edges().contains(" ") else "Junior " + name_box.text.strip_edges(), -1, {nation = homes()[form.land % homes().size()], pos = SPOTS[form.pos % SPOTS.size()], foot = ["Right", "Left"][form.foot % 2], cm = form.cm, look = f[0], tone = f[1]}); loaded = true; trial = false; Fixture.clubs = []; clubs = Fixture.all(); go("offers")

# ---- the desk
func head(t: String, on := -1) -> void: ## name and money on top, the tiles below it
	_light(); var c: Dictionary = W.mine() if W.you_club() >= 0 else {}; shade(Rect2(0, 0, size.x, 84), HEAD, Color("#1b5da8"), true)
	if not c.is_empty(): Badge.paint(self, c, Vector2(96, 42), 32, tall)
	text(Vector2(146, 44), c.get("name", "No club"), 34, Color.WHITE); text(Vector2(146, 72), "%s   %s" % [W.w.you.name, t], 21, Color(SHEET, 0.85), body); right(Vector2(size.x - 64, 44), W.date_text(-1, true), 32, Color.WHITE); right(Vector2(size.x - 64, 72), ("Transfer window open" if W.window() != "" else "Transfer window closed") + ("   Funds %s" % W.money(c.cash) if not c.is_empty() and W.w.you.kind == "coach" else ""), 21, CYAN if W.window() != "" else Color(SHEET, 0.8), body)
	var tiles := names_of_tiles(); var w := (size.x - 128 - 10 * (tiles.size() - 1)) / tiles.size()
	for i in tiles.size(): var r := Rect2(64 + i * (w + 10), 100, w, 52); pill(r, DEEP if i == on else Color(0.33, 0.36, 0.60, 0.72)); mid(Vector2(r.position.x, 135), w, tiles[i], 25, CYAN if i == on else Color.WHITE); zone(r.grow(5), go.bind(["hub", "cclub", "cteam", "market", "tables", "calendar", "staff", "inbox", "board"][i] if W.w.you.kind == "coach" else ["hub", "cclub", "life", "offers", "tables", "calendar", "inbox"][i]))
func names_of_tiles() -> Array: return ["Desk", "Squad", "Team", "Market", "Tables", "Calendar", "Staff", "News", "Office"] if W.w.you.kind == "coach" else ["Desk", "Squad", "Training", "Offers", "Tables", "Calendar", "News"]
func badge_of(i: int, at: Vector2, r: float) -> void: var c: Dictionary = W.w.clubs[i] if i < C.N0 else {name = C.team_name(i), short = C.team_name(i).left(3).to_upper(), a = C.FLAGS.get(C.land_of(i), ["#1e4fa8", "#ffffff"])[0], b = C.FLAGS.get(C.land_of(i), ["#1e4fa8", "#ffffff"])[1], pattern = [5, 4, 1, 2][i % 4], shape = 1 + i % 3}; Badge.paint(self, c, at, r, tall)
func _hub() -> void:
	head("Desk", 0); var y: Dictionary = W.w.you; var bottom := size.y - 92.0; var lw := size.x * 0.56 - 64; var a := Rect2(64, 172, lw, 300); box(a, Color(0.03, 0.07, 0.16, 0.96)); var q := today(); var on := not q.is_empty(); if q.is_empty(): q = W.next_tie()
	if W.you_club() < 0: mid(Vector2(64, 300), lw, "You are without a club", 40, Color.WHITE); mid(Vector2(64, 344), lw, "Clubs call when they want you. Look at your offers." if y.kind == "player" else "Clubs call when they want you. Look at the jobs.", 25, Color(SHEET, 0.8), body); zone(a, go.bind("offers" if y.kind == "player" else "board"))
	elif q.is_empty(): mid(Vector2(64, 320), lw, "The season is over", 40, Color.WHITE)
	else:
		var t: Dictionary = q[1]; mid(Vector2(64, 212), lw, "%s, %s" % [q[0].name, t.r], 27, CYAN); mid(Vector2(64, 244), lw, "Today" if on else W.date_text(int(t.d)), 24, Color(SHEET, 0.8), body)
		for s in 2: var i: int = [t.a, t.b][s]; var x := 64 + lw * (0.22 if s == 0 else 0.78); badge_of(i, Vector2(x, 322), 58); mid(Vector2(x - 200, 424), 400, C.team_name(i), 32, Color.WHITE); mid(Vector2(x - 200, 456), 400, W.w.clubs[i].get("form", "") if i < C.N0 else "", 22, Color(SHEET, 0.7), body)
		mid(Vector2(64, 340), lw, "v", 44, Color(SHEET, 0.7))
	# news below, the table on the right
	var ny := 488.0; var nh := (bottom - ny - 24) / 3.0
	for i in mini(3, W.w.news.size()):
		var n: Dictionary = W.w.news[i]; var r := Rect2(64, ny + i * (nh + 12), lw, nh); box(r, SHEET if i else Color.WHITE); _snap(n, Rect2(r.position, Vector2(nh * 1.35, nh))); text(r.position + Vector2(nh * 1.35 + 18, 36), n.h, 27, INK, bold, lw - nh * 1.35 - 30); text(r.position + Vector2(nh * 1.35 + 18, 66), n.b, 21, DIM, body, lw - nh * 1.35 - 30); zone(r, go.bind("inbox"))
	var c := _my_league(); var rx := 64 + lw + 24; var rw := size.x - rx - 64; box(Rect2(rx, 172, rw, bottom - 172), SHEET); shade(Rect2(rx, 172, rw, 48), HEAD, Color("#1b5da8"), true)
	if not c.is_empty():
		text(Vector2(rx + 16, 206), c.name, 27, Color.WHITE); right(Vector2(rx + rw - 16, 205), "Points", 21, CYAN, body); var rk := W.ranking(c); var me_ := rk.find(W.you_club()); var rows := int((bottom - 226) / 41.0); var from := clampi(me_ - rows / 2, 0, maxi(0, rk.size() - rows))
		for k in mini(rows, rk.size()): var i: int = rk[from + k]; var ry := 222 + k * 41.0; var mine_ := i == W.you_club(); box(Rect2(rx, ry, rw, 41), BLUE if mine_ else SHEET if k % 2 else ROW); var ink := Color.WHITE if mine_ else INK; right(Vector2(rx + 44, ry + 29), str(from + k + 1), 23, ink); Badge.paint(self, W.w.clubs[i], Vector2(rx + 72, ry + 20), 15, tall); text(Vector2(rx + 100, ry + 29), W.w.clubs[i].name, 23, ink, bold, rw - 210); right(Vector2(rx + rw - 90, ry + 29), str(c.table[i][0]), 22, ink, body); right(Vector2(rx + rw - 20, ry + 29), str(c.table[i][6]), 25, ink)
	zone(Rect2(rx, 172, rw, bottom - 172), go.bind("tables")); _foot("home", note)
	if on: _choice(Vector2(size.x - 64 - 300 - 250, size.y - 76), 236, "Simulate", _paper); _choice(Vector2(size.x - 64 - 300 - 500, size.y - 76), 236, "%d minutes" % LENGTHS[length], func() -> void: length = (length + 1) % LENGTHS.size()); _go_on("Play match", _play)
	else:
		if running == 0 and C.may_practise(): _choice(Vector2(size.x - 64 - 300 - 336, size.y - 76), 320, "Practice match", _practise)
		_go_on("Stop" if running > 0 else "Continue", _carry_on)
func _my_league() -> Dictionary:
	for c: Dictionary in W.w.comps: if c.kind == "league" and W.you_club() in c.clubs: return c
	return W.w.comps[0]
func _snap(n: Dictionary, r: Rect2) -> void: ## a picture for the story: the man himself, or the badge
	var c: Dictionary = W.w.clubs[n.c] if int(n.c) >= 0 else {}; shade(r, Color(c.get("a", "#154a8c") as String).darkened(0.2), Color(NAVY), true)
	if not (n.look as Array).is_empty(): var s := r.size.y * 0.98; face({look = n.look, col = c.get("a", "#d9dde3")}, Rect2(r.get_center().x - s * 0.5, r.end.y - s, s, s))
	elif not c.is_empty(): Badge.paint(self, c, r.get_center(), r.size.y * 0.33, tall)
	else: icon(2 if n.k == "trophy" else 3, r.get_center(), r.size.y * 0.26, GOLD)
func _last() -> void: ## the result, before the day goes on
	_dark(); var l: Dictionary = W.w.last; var r: Dictionary = l.res; mid(Vector2(0, 130), size.x, "%s, %s" % [l.c, l.r], 36, CYAN); mid(Vector2(40, 380), size.x * 0.36, l.a, 52, Color.WHITE); mid(Vector2(size.x * 0.64 - 40, 380), size.x * 0.36, l.b, 52, Color.WHITE); mid(Vector2(0, 400), size.x, "%d - %d" % [r.score[0], r.score[1]], 130, Color.WHITE)
	if not r.pens.is_empty(): mid(Vector2(0, 456), size.x, "%d - %d on penalties" % [r.pens[0], r.pens[1]], 32, CYAN)
	for s in 2: var y := 500.0; for q: Array in r.goals: if int(q[0]) == s: mid(Vector2(40 if s == 0 else size.x * 0.64 - 40, y), size.x * 0.36, "%s  %s" % [Fixture.surname(q[1]), q[2]], 28, SHEET, body); y += 36
	var m := C.me(); if not m.is_empty() and m.has("last"): mid(Vector2(0, size.y - 140), size.x, "Your mark: %.1f" % m.last, 40, GOLD)
	_foot("hub"); _go_on("Continue", func() -> void: W.w.last = {}; go("hub"); running = 1)

# ---- lists of men
func men_list(a: Array, x: float, w: float, top: float, cols: Array) -> void: ## cols: [title, width from the right, Callable]
	var rh := 50.0; var bottom := size.y - 92.0; box(Rect2(x, top, w, bottom - top), SHEET); scroll = minf(scroll, maxf(0.0, a.size() * rh - (bottom - top - 44)))
	for i in a.size():
		var y := top + 44 + i * rh - scroll; if y < top - 6 or y > bottom - 20: continue
		var m: Dictionary = a[i]; var on: bool = m.name == sel; var k := Color.WHITE if on else INK; box(Rect2(x, y, w, minf(rh, bottom - y)), BLUE if on else SHEET if i % 2 else ROW); if y > bottom - rh: continue
		face(m, Rect2(x + 10, y + 3, 44, 44)); pill(Rect2(x + 64, y + 11, 52, 28), TINT[LINES[m.pos]], 5); mid(Vector2(x + 64, y + 33), 52, m.pos, 21, Color.WHITE); text(Vector2(x + 128, y + 34), m.name, 25, k, bold, w - 128 - float(cols[0][1]) - 60)
		for c: Array in cols: right(Vector2(x + w - float(c[1]), y + 34), str((c[2] as Callable).call(m)), 23, k, body)
		zone(Rect2(x, y, w, rh), _tap_man.bind(m.name))
	box(Rect2(x, top, w, 44), DEEP); text(Vector2(x + 128, top + 31), "Player", 21, CYAN, body)
	for c: Array in cols: right(Vector2(x + w - float(c[1]), top + 31), c[0], 21, CYAN, body)
func _tap_man(n: String) -> void: sel = n; note = ""
func card_of(m: Dictionary, x: float, y: float, w: float, h: float) -> void: ## one man in full
	box(Rect2(x, y, w, h), Color(0.03, 0.07, 0.16, 0.96)); face(m, Rect2(x + 12, y + 10, 130, 130)); text(Vector2(x + 156, y + 44), m.name, 31, Color.WHITE, bold, w - 240); right(Vector2(x + w - 18, y + 58), str(int(m.all)), 58, Color.WHITE); text(Vector2(x + 156, y + 76), "%s   %d   %s   %d cm" % [m.pos, m.age, m.nation, m.cm], 21, Color(SHEET, 0.85), body); text(Vector2(x + 156, y + 104), "Value %s   Wage %s a week" % [W.money(float(m.value) * 1e6), W.money(float(m.get("wage", W.wage_for(m))))], 21, Color(SHEET, 0.85), body); text(Vector2(x + 156, y + 132), "Contract to June %d" % int(m.until), 21, Color(SHEET, 0.85), body)
	var six := ["pace", "shooting", "passing", "dribbling", "defending", "physical"]; var lab := ["Reach", "Reflexes", "Kicking", "Handling", "Positioning", "Physical"] if m.pos == "GK" else ["Pace", "Shooting", "Passing", "Dribbling", "Defending", "Physical"]
	for i in 6: var v := int(m.six[six[i]]); var c := Vector2(x + 18 + (i % 3) * (w - 24) / 3.0, y + 184 + (i / 3) * 58); text(c, lab[i], 20, Color(SHEET, 0.7), body); text(c + Vector2(0, 30), str(v), 29, Color.WHITE); box(Rect2(c + Vector2(42, 16), Vector2((w - 24) / 3.0 - 64, 7)), Color(SHEET, 0.18)); box(Rect2(c + Vector2(42, 16), Vector2(((w - 24) / 3.0 - 64) * v / 99.0, 7)), Color("#36c86a") if v >= 80 else GOLD if v >= 65 else Color("#ef6a4a"))
	var st := "Fit" if int(m.get("hurt", -1)) <= int(W.w.day) else "Out with %s until %s" % [m.get("ail", "a knock"), W.date_text(mini(int(m.hurt), 363))]; if int(m.get("ban", 0)) > 0: st = "Banned for %d" % int(m.ban)
	text(Vector2(x + 18, y + 318), "%s   Energy %d   Mood %d" % [st, int(m.get("fresh", 100)), int(m.get("mood", 60))], 21, SHEET, body, w - 30); text(Vector2(x + 18, y + 348), ("This season: %d games, %d without a goal against%s, mark %.2f" % [int(m.get("app", 0)), int(m.get("cs", 0)), ", %d saves" % int(m.sv) if m.has("sv") else "", W.rate(m)] if m.pos == "GK" else "This season: %d games, %d goals, %d assists, mark %.2f" % [int(m.get("app", 0)), int(m.get("g", 0)), int(m.get("as", 0)), W.rate(m)]), 21, SHEET, body, w - 30)
func button(r: Rect2, t: String, f: Callable, main := true) -> void: pill(r, BLUE if main else Color("#4b5378")); mid(Vector2(r.position.x, r.position.y + r.size.y * 0.5 + 10), r.size.x, t, 27, Color.WHITE); zone(r.grow(4), f)
func _cclub() -> void:
	if W.you_club() < 0: go("hub"); return
	head("Squad", 1); var c := W.mine(); var a: Array = c.men.duplicate(); a.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return [LINES[x.pos], -x.all] < [LINES[y.pos], -y.all]); if sel == "": sel = a[0].name
	var w := size.x * 0.58 - 64; men_list(a, 64, w, 172, [["Age", 380, func(m: Dictionary) -> int: return m.age], ["Energy", 290, func(m: Dictionary) -> int: return int(m.get("fresh", 100))], ["Games", 200, func(m: Dictionary) -> int: return int(m.get("app", 0))], ["Goals", 115, func(m: Dictionary) -> int: return int(m.get("g", 0))], ["Rating", 20, func(m: Dictionary) -> int: return m.all]])
	var f := W.find(sel); if f.is_empty(): _foot("hub"); return
	var m: Dictionary = f[1]; var x := 64 + w + 20; var pw := size.x - x - 64; card_of(m, x, 172, pw, 370)
	if W.w.you.kind == "coach" and int(f[0]) == W.you_club():
		var y := 556.0; var bw := (pw - 12) / 2.0; text(Vector2(x, y + 26), "Works on", 22, Color.WHITE, body); button(Rect2(x + 110, y - 6, pw - 110, 50), m.get("drill", "Balanced"), _drill.bind(m), false)
		button(Rect2(x, y + 60, bw, 56), "Take off the list" if m.get("listed", false) else "Put up for sale", _list_him.bind(m), false); button(Rect2(x + bw + 12, y + 60, bw, 56), "New contract", _talk.bind(m, true)); button(Rect2(x, y + 128, bw, 56), "Release", _release.bind(m), false); button(Rect2(x + bw + 12, y + 128, bw, 56), "Send on loan", _lend.bind(m), false)
	_foot("hub", note)
func _drill(m: Dictionary) -> void: var k: Array = W.DRILLS.keys(); m.drill = k[(k.find(m.get("drill", "Balanced")) + 1) % k.size()]
func _list_him(m: Dictionary) -> void: m.listed = not m.get("listed", false)
func _lend(m: Dictionary) -> void:
	if W.window() == "": note = "The window is closed."; return
	var to := W.loan_to(m); note = "%s goes to %s until June." % [m.name, W.w.clubs[to].name] if to >= 0 and W.loan(m.name, to) else "Nobody can take him now."; sel = ""; W.save()
func _borrow(m: Dictionary) -> void:
	var no := W.may_borrow(m); if no == "" and not W.loan(m.name, W.you_club()): no = "It cannot be done today."
	note = no if no != "" else "%s is ours until June." % m.name; if no == "": sel = ""; found_key = ""; W.save()
func _release(m: Dictionary) -> void: ## he is paid what his contract still holds, as the law asks
	if m.has("loan"): note = "He belongs to %s." % W.w.clubs[m.loan].name; return
	var c := W.mine(); var due := float(m.get("wage", 0)) * 52.0 * maxf(0.5, int(m.until) - int(W.w.season) - 0.5) * 0.6
	if note != "Tap Release again: it costs %s." % W.money(due): note = "Tap Release again: it costs %s." % W.money(due); return
	if c.men.size() <= 18: note = "You need at least eighteen players."; return
	c.cash -= due; c.men.erase(m); W.w.free.append(m); sel = ""; note = "%s has left." % m.name

# ---- picking the team
func _cteam() -> void:
	if W.you_club() < 0: go("hub"); return
	head("Team", 2); var c := W.mine(); W.fit(W.you_club()); var men := C.eleven(W.you_club()); var posts: Array = Fixture.FORMS[c.plays]; var bottom := size.y - 92.0; var p := Rect2(64, 172, size.x * 0.62 - 64, bottom - 172)
	for i in 10: box(Rect2(p.position.x + i * p.size.x / 10.0, p.position.y, p.size.x / 10.0, p.size.y), Color("#2f6b2c") if i % 2 else Color("#3a7a34"))
	var k := Color(1, 1, 1, 0.5); var b := p.grow(-8); draw_rect(b, k, false, 2); draw_line(Vector2(b.get_center().x, b.position.y), Vector2(b.get_center().x, b.end.y), k, 2); draw_arc(b.get_center(), 64, 0, TAU, 48, k, 2, true); for e in 2: draw_rect(Rect2(b.position.x if e == 0 else b.end.x - 90, b.get_center().y - 130, 90, 260), k, false, 2)
	for i in 11:
		var m: Dictionary = men[i]; var q := Vector2(p.position.x + 70 + (clampf(1.0 + posts[i][0] / 0.62, 0.0, 1.0) if i else -0.02) * (p.size.x - 170) + (60 if i else 0) * 0.5, p.get_center().y - 18 + posts[i][1] * p.size.y * 1.72); if choosing == i: draw_circle(q, 44, Color(CYAN, 0.6), true, -1, true)
		face(m, Rect2(q - Vector2(33, 42), Vector2(66, 66))); var tag := Rect2(q.x - 45, q.y + 22, 90, 25); box(tag, Color(0.04, 0.06, 0.1, 0.94)); text(tag.position + Vector2(5, 20), posts[i][3], 20, TINT[LINES[posts[i][3]]].lightened(0.25)); right(tag.position + Vector2(85, 21), str(roundi(Fixture.suits(m, posts[i][3]))), 23, Color.WHITE); draw_string_outline(bold, Vector2(q.x - 75, tag.end.y + 19), Fixture.surname(m.name), HORIZONTAL_ALIGNMENT_CENTER, 150, 20, 6, Color(0, 0.1, 0, 0.75)); mid(Vector2(q.x - 75, tag.end.y + 19), 150, Fixture.surname(m.name), 20, Color.WHITE); zone(Rect2(q - Vector2(48, 44), Vector2(96, 112)), _pick_man.bind(men, i))
	var x := p.end.x + 20; var w := size.x - x - 64; box(Rect2(x, 172, w, bottom - 172), SHEET); var rh := (bottom - 172) / maxf(12.0, men.size() - 11)
	for i in range(11, men.size()): var m: Dictionary = men[i]; var y := 172 + (i - 11) * rh; box(Rect2(x, y, w, rh), Color(CYAN, 0.5) if choosing == i else SHEET if i % 2 else ROW); face(m, Rect2(x + 8, y + 3, rh - 6, rh - 6)); text(Vector2(x + 62, y + rh * 0.68), m.pos, 22, TINT[LINES[m.pos]].darkened(0.1)); text(Vector2(x + 110, y + rh * 0.68), m.name, 23, INK, body, w - 250); right(Vector2(x + w - 74, y + rh * 0.68), "%d%%" % int(m.get("fresh", 100)), 20, DIM, body); right(Vector2(x + w - 14, y + rh * 0.68), str(int(m.all)), 25, INK); zone(Rect2(x, y, w, rh), _pick_man.bind(men, i))
	_foot("hub", "Tap two players to change places"); _choice(Vector2(size.x - 64 - 300 - 250, size.y - 76), 236, c.plays, func() -> void: var f: Array = Fixture.FORMS.keys(); c.plays = f[(f.find(c.plays) + 1) % f.size()]; c.erase("eleven")); _go_on("Best eleven", func() -> void: c.erase("eleven"); choosing = -1)
	if not c.has("eleven"): c.eleven = Fixture.pick(c.men, c.plays).slice(0, 11).map(func(m: Dictionary) -> String: return m.name)
func _pick_man(men: Array, i: int) -> void:
	if choosing < 0: choosing = i; return
	if (men[i].pos == "GK") == (men[choosing].pos == "GK") or mini(i, choosing) >= 11: var z: Dictionary = men[i]; men[i] = men[choosing]; men[choosing] = z; W.mine().eleven = men.slice(0, 11).map(func(m: Dictionary) -> String: return m.name)
	choosing = -1

# ---- the market
const SEARCH := ["All", "GK", "RB", "CB", "LB", "DM", "CM", "AM", "RW", "LW", "CF"]
var found: Array = []
var found_key := ""
func _look_for() -> void:
	var key := "%d %d %d %d" % [tab, filt, W.w.season, W.w.day]; if key == found_key: return
	found_key = key; found = []; scroll = 0.0; var c := W.mine()
	if tab == 1: found = W.w.free.filter(func(m: Dictionary) -> bool: return filt == 0 or m.pos == SEARCH[filt])
	elif tab == 2:
		for o: Dictionary in W.w.offers:
			var f := W.find(o.man)
			if not f.is_empty(): found.append(f[1])
	else:
		for i in W.w.clubs.size(): # your scouts know who is within reach
			if i == W.you_club(): continue
			for m: Dictionary in W.w.clubs[i].men: if (filt == 0 or m.pos == SEARCH[filt]) and m.all >= float(c.power) - 7.0 and m.all <= float(c.power) + 9.0 and W.ask(m, i) <= maxf(float(c.cash) * 1.4, 3e5): found.append(m)
	found.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x.all > y.all); found = found.slice(0, 80)
func _market() -> void:
	if W.you_club() < 0: go("hub"); return
	head("Market", 3); _look_for(); var w := size.x * 0.58 - 64
	for i in 3: var r := Rect2(64 + i * (w / 3.0), 168, w / 3.0 - 8, 44); pill(r, BLUE if tab == i else Color(0.33, 0.36, 0.60, 0.72)); mid(Vector2(r.position.x, 199), r.size.x, ["Buy", "Free players", "Bids for yours (%d)" % W.w.offers.size()][i], 23, Color.WHITE); zone(r, func() -> void: tab = i; sel = ""; deal = {})
	if tab < 2: for i in 11: var r := Rect2(64 + i * w / 11.0, 218, w / 11.0 - 6, 40); pill(r, CYAN if filt == i else Color(0.2, 0.24, 0.40, 0.8)); mid(Vector2(r.position.x, 246), r.size.x, SEARCH[i], 21, INK if filt == i else Color.WHITE); zone(r, func() -> void: filt = i; sel = "")
	var offer_for := func(m: Dictionary) -> String: return W.money(float(W.w.offers.filter(func(o: Dictionary) -> bool: return o.man == m.name)[0].fee)) if tab == 2 and W.w.offers.any(func(o: Dictionary) -> bool: return o.man == m.name) else "Free" if tab == 1 else W.money(W.ask(m, int(W.find(m.name)[0])))
	men_list(found, 64, w, 264 if tab < 2 else 218, [["Age", 250, func(m: Dictionary) -> int: return m.age], ["Price", 110, offer_for], ["Rating", 20, func(m: Dictionary) -> int: return m.all]]); var x := 64 + w + 20; var pw := size.x - x - 64; var m := {}
	for q: Dictionary in found: if q.name == sel: m = q
	if m.is_empty(): box(Rect2(x, 172, pw, 370), Color(0.03, 0.07, 0.16, 0.96)); mid(Vector2(x, 350), pw, "Choose a player" if not found.is_empty() else "No bids today" if tab == 2 else "Nobody here now", 30, SHEET); if found.is_empty(): mid(Vector2(64, 420), w, ["Nobody in this position is within your reach. Try another one.", "No free player in this position today. Contracts end on 30 June.", "Nobody has made a bid for your players."][tab], 25, Color(INK, 0.75), body)
	if m.is_empty(): _foot("hub", note); return
	card_of(m, x, 172, pw, 370); var y := 556.0; var bw := (pw - 12) / 2.0; var f := W.find(m.name)
	if tab == 2:
		var o: Dictionary = W.w.offers.filter(func(z: Dictionary) -> bool: return z.man == m.name)[0]; text(Vector2(x, y + 24), "%s offer %s" % [W.w.clubs[o.club].name, W.money(o.fee)], 27, Color.WHITE, bold, pw); button(Rect2(x, y + 48, bw, 56), "Sell", func() -> void: W.answer(o, true); found_key = ""; sel = ""); button(Rect2(x + bw + 12, y + 48, bw, 56), "Refuse", func() -> void: W.answer(o, false); found_key = ""; sel = "", false); button(Rect2(x, y + 116, pw, 56), "Ask for more", _raise.bind(o), false)
	elif deal.get("man", "") == m.name: _talks(m, x, y, pw)
	else: text(Vector2(x, y + 22), W.w.clubs[f[0]].name if not f.is_empty() else "Without a club", 25, Color.WHITE); button(Rect2(x, y + 44, pw, 58), "Open talks", _talk.bind(m, false)); if not f.is_empty(): button(Rect2(x, y + 114, pw, 56), "Ask for him on loan", _borrow.bind(m), false)
	_foot("hub", note)
func _raise(o: Dictionary) -> void:
	if W.rng.randf() < 0.5: o.fee = snappedf(float(o.fee) * 1.12, 5e4); note = "They go up to %s." % W.money(o.fee)
	else: W.w.offers.erase(o); note = "They walk away."; found_key = ""; sel = ""
func _talk(m: Dictionary, renew: bool) -> void:
	var f := W.find(m.name); var free := f.is_empty(); deal = {man = m.name, fee = 0.0 if free or renew else snappedf(W.ask(m, int(f[0])) * 0.85, 5e4), wage = snappedf(float(W.wage_for(m)) * 1.05, 100.0), years = 3 if m.age < 31 else 1, swap = "", step = 1 if free or renew else 0, say = "", renew = renew, end = 0}
	if renew: go("renew")
func _renew() -> void:
	head("New contract", 1); var f := W.find(deal.man); if f.is_empty(): go("cclub"); return
	var x := size.x * 0.28; var w := size.x * 0.44; card_of(f[1], x, 172, w, 370); _talks(f[1], x, 556, w); _foot("cclub", note)
func step_box(r: Rect2, label: String, value: String, k: String, by: float) -> void:
	pill(r, Color(0.03, 0.07, 0.16, 0.96), 8); text(r.position + Vector2(66, 24), label, 18, Color(SHEET, 0.7), body); text(r.position + Vector2(66, 50), value, 26, Color.WHITE, bold, r.size.x - 130)
	for s: float in [-1.0, 1.0]: var c := Vector2(r.position.x + 32 if s < 0 else r.end.x - 32, r.get_center().y); draw_circle(c, 22, BLUE, true, -1, true); mid(c + Vector2(-20, 11), 40, "+" if s > 0 else "-", 34, Color.WHITE); zone(Rect2(c - Vector2(34, 32), Vector2(68, 64)), func() -> void: deal[k] = maxf(1.0 if k == "years" else -1e9 if k == "fee" and deal.swap != "" else 0.0, float(deal[k]) + s * by); deal.say = "")
func _talks(m: Dictionary, x: float, y: float, w: float) -> void: ## first the clubs, then the man
	var bw := (w - 12) / 2.0
	if deal.step == 0:
		var worth := float(m.value) * 1e6; step_box(Rect2(x, y, bw, 60), "Fee" if float(deal.fee) >= 0.0 else "They pay you", W.money(absf(deal.fee)), "fee", snappedf(maxf(5e4, worth * 0.05), 5e4)); pill(Rect2(x + bw + 12, y, bw, 60), Color(0.03, 0.07, 0.16, 0.96), 8); text(Vector2(x + bw + 28, y + 24), "Player in exchange (tap)", 18, Color(SHEET, 0.7), body); text(Vector2(x + bw + 28, y + 50), deal.swap if deal.swap != "" else "None", 24, Color.WHITE, bold, bw - 30); zone(Rect2(x + bw + 12, y, bw, 60), _next_swap); button(Rect2(x, y + 70, w, 54), "Make the bid", _bid)
	else: step_box(Rect2(x, y, bw, 60), "Wage a week", W.money(deal.wage), "wage", snappedf(maxf(100.0, float(W.wage_for(m)) * 0.05), 100.0)); step_box(Rect2(x + bw + 12, y, bw, 60), "Years", str(int(deal.years)), "years", 1.0); button(Rect2(x, y + 70, w, 54), "Offer the contract", _sign)
	if deal.say != "": text(Vector2(x, y + 154), deal.say, 25, GOLD, bold, w)
func _next_swap() -> void: var a: Array = [""] + W.mine().men.map(func(m: Dictionary) -> String: return m.name); deal.swap = a[(a.find(deal.swap) + 1) % a.size()]; deal.say = ""; if deal.swap == "": deal.fee = maxf(0.0, float(deal.fee))
func _bid() -> void:
	var r := W.bid(deal.man, float(deal.fee), deal.swap); deal.say = r.say; deal.end += 1
	if r.ok: deal.step = 1; deal.say = r.say + " Now his own terms."
	elif deal.end > 4: note = "%s break off the talks." % W.w.clubs[W.find(deal.man)[0]].name; deal = {}
func _sign() -> void:
	var f := W.find(deal.man); var m := {}
	if f.is_empty(): for q: Dictionary in W.w.free: if q.name == deal.man: m = q
	if not f.is_empty(): m = f[1]
	var r := W.terms(m, float(deal.wage), int(deal.years)); deal.say = r.say; deal.end += 1
	if not r.ok:
		if deal.end > 7: note = "His agent ends the talks."; deal = {}
	elif deal.renew: m.wage = deal.wage; m.until = int(W.w.season) + int(deal.years); m.renewed = true; m.mood = minf(100.0, float(m.get("mood", 60)) + 8.0); note = "%s signs until June %d." % [m.name, m.until]; go("cclub")
	else: W.move(deal.man, W.you_club(), float(deal.fee), float(deal.wage), int(deal.years), deal.swap); note = "%s is yours." % deal.man; deal = {}; found_key = ""; sel = ""; W.save()

# ---- tables and calendar
func _shown_comps() -> Array: var mine_: Array = W.w.comps.filter(func(c: Dictionary) -> bool: return W.you_club() in c.clubs or W.w.you.get("team", -1) in c.clubs); return mine_ + W.w.comps.filter(func(c: Dictionary) -> bool: return not c in mine_ and c.get("tier", 0) == 0)
func _tables() -> void:
	var a := _shown_comps(); comp_at = posmod(comp_at, a.size()); var c: Dictionary = a[comp_at]; head(c.name, 4 if W.w.you.kind == "coach" else 4); var lw := size.x * 0.60 - 64; var bottom := size.y - 92.0; box(Rect2(64, 172, lw, bottom - 172), SHEET); shade(Rect2(64, 172, lw, 50), HEAD, Color("#1b5da8"), true); text(Vector2(80, 207), c.name, 28, Color.WHITE)
	if c.table.is_empty(): right(Vector2(64 + lw - 24, 206), c.stage, 24, CYAN, body)
	else: for h: Array in [["P", 330], ["W", 280], ["D", 230], ["L", 180], ["GD", 110], ["Pts", 30]]: right(Vector2(64 + lw - h[1], 206), h[0], 21, CYAN, body)
	var y := 222.0 - scroll; var lists: Array = (c.groups as Array).map(func(g: Array) -> Array: return W.ranking(c, g)) if not (c.get("groups", []) as Array).is_empty() else [W.ranking(c)] if not c.table.is_empty() else []; var total := 0
	for g in lists.size():
		if lists.size() > 1:
			if y > 200 and y < bottom - 34: box(Rect2(64, y, lw, 34), DEEP); text(Vector2(80, y + 25), "Group %s" % "ABCDEFGHIJKL"[g], 21, CYAN)
			y += 34; total += 34
		for k in lists[g].size():
			var i: int = lists[g][k]; if y > 200 and y < bottom - 38:
				var on: bool = i == W.you_club() or i == W.w.you.get("team", -2); var q: Array = c.table[i]; box(Rect2(64, y, lw, 38), BLUE if on else SHEET if k % 2 else ROW); var ink := Color.WHITE if on else INK; var z := _zone(c, k, lists[g].size()); if z.a > 0: box(Rect2(64, y, 6, 38), z)
				right(Vector2(110, y + 27), str(k + 1), 22, ink); badge_of(i, Vector2(136, y + 19), 14); text(Vector2(162, y + 27), C.team_name(i), 22, ink, bold, lw - 460); for h: Array in [[q[0], 330], [q[1], 280], [q[2], 230], [q[3], 180], ["%+d" % (q[4] - q[5]), 110], [q[6], 30]]: right(Vector2(64 + lw - h[1], y + 27), str(h[0]), 22, ink, body)
			y += 38; total += 38
	if lists.is_empty(): _bracket(c, Rect2(64, 222, lw, bottom - 222))
	scroll = minf(scroll, maxf(0.0, total - (bottom - 222))); var x := 64 + lw + 20; var w := size.x - x - 64; box(Rect2(x, 172, w, bottom - 172), Color(0.03, 0.07, 0.16, 0.96)); var ry := 206.0
	if c.kind == "league" and W.scorers(c).size() > 0 and int(W.scorers(c)[0][0].get("lg", 0)) > 0:
		text(Vector2(x + 18, ry), "Top scorers", 27, CYAN); for q: Array in W.scorers(c, "lg", 7): ry += 38; text(Vector2(x + 18, ry), q[0].name, 23, SHEET, body, w * 0.5); text(Vector2(x + w * 0.56, ry), W.w.clubs[q[1]].short, 21, Color(SHEET, 0.6), body); right(Vector2(x + w - 18, ry), str(int(q[0].lg)), 25, Color.WHITE)
		ry += 56
	text(Vector2(x + 18, ry), "Latest and next", 27, CYAN); var ties: Array = c.ties.duplicate(); ties.sort_custom(func(p: Dictionary, q: Dictionary) -> bool: return p.d < q.d); var n: int = ties.filter(func(t: Dictionary) -> bool: return not t.s.is_empty()).size()
	for t: Dictionary in ties.slice(maxi(0, n - 6), n + 14):
		ry += 34; if ry > bottom - 10: break
		mid(Vector2(x + w * 0.5 - 50, ry), 100, _sc(t), 22, Color.WHITE); draw_string(body, Vector2(x + 14, ry), C.team_name(int(t.a)), HORIZONTAL_ALIGNMENT_RIGHT, w * 0.5 - 68, 21, SHEET); text(Vector2(x + w * 0.5 + 54, ry), C.team_name(int(t.b)), 21, SHEET, body, w * 0.5 - 68)
	_foot("hub", W.w.you.get("want_", "")); _choice(Vector2(size.x - 64 - 300 - 320, size.y - 76), 300, "Previous", func() -> void: comp_at -= 1; scroll = 0.0); _go_on("Next competition", func() -> void: comp_at += 1; scroll = 0.0)
## A cup as it stands: the ties of an early round in columns, and from the last sixteen on a bracket, each winner led to the match that waits for him.
func _bracket(c: Dictionary, r: Rect2) -> void:
	var rounds: Array = []; var names: Array = []
	for t: Dictionary in c.ties:
		if t.get("leg", 0) == 2: continue
		if names.is_empty() or names[-1] != t.r: names.append(t.r); rounds.append([])
		rounds[-1].append(t)
	if rounds.is_empty(): mid(Vector2(r.position.x, r.position.y + 180), r.size.x, c.stage, 34, INK); return
	if rounds[-1].size() > 8:
		var n: int = rounds[-1].size(); var cols := 2; var rows := ceili(n / float(cols)); var ch := minf(66.0, (r.size.y - 20) / rows); var cw := (r.size.x - 36) / cols
		for i in n: _slot(rounds[-1][i], c, Rect2(r.position.x + 12 + (i / rows) * (cw + 12), r.position.y + 10 + (i % rows) * ch, cw, ch - 6))
		return
	while rounds[0].size() > 8: rounds.pop_front(); names.pop_front()
	for k in range(rounds.size() - 2, -1, -1): # those who feed a match stand beside it
		var next: Array = rounds[k + 1]; var order: Array = []
		for t: Dictionary in next: for side: int in [int(t.a), int(t.b)]: for u: Dictionary in rounds[k]: if side in [int(u.a), int(u.b)] and not u in order: order.append(u)
		for u: Dictionary in rounds[k]: if not u in order: order.append(u)
		rounds[k] = order
	var first: int = rounds[0].size(); var all := 1; while (1 << (all - 1)) < first: all += 1
	var w := (r.size.x - 24) / all; var top := r.position.y + 40.0; var h := r.size.y - 50.0
	for k in all:
		var n := maxi(1, first >> k); var bh := minf(62.0, h / n - 6.0); var at := func(i: int, m: int) -> float: return top + h * (i + 0.5) / m
		var title: String = names[k] if k < names.size() else {1: "Final", 2: "Semi-final", 4: "Quarter-final"}.get(n, ""); mid(Vector2(r.position.x + 12 + k * w, r.position.y + 28), w - 22, title, 20, DIM, body)
		for i in n:
			var y: float = at.call(i, n); var b := Rect2(r.position.x + 12 + k * w, y - bh * 0.5, w - 22, bh)
			if k > 0: var y0: float = at.call(i * 2, n * 2); var y1: float = at.call(i * 2 + 1, n * 2); var x := b.position.x; draw_polyline(PackedVector2Array([Vector2(x - 22, y0), Vector2(x - 11, y0), Vector2(x - 11, y1), Vector2(x - 22, y1)]), Color(DIM, 0.6), 2); draw_line(Vector2(x - 11, y), Vector2(x, y), Color(DIM, 0.6), 2)
			if k < rounds.size() and i < rounds[k].size(): _slot(rounds[k][i], c, b)
			else: pill(b, ROW, 6); mid(Vector2(b.position.x, y + 7), b.size.x, "To be drawn", 18, DIM, body)
func _slot(t: Dictionary, c: Dictionary, b: Rect2) -> void:
	var back := {}; if t.get("leg", 0) == 1: for u: Dictionary in c.ties: if u.get("leg", 0) == 2 and u.r == t.r and u.a == t.b and u.b == t.a: back = u
	var over: bool = not t.s.is_empty() and (t.get("leg", 0) != 1 or not back.is_empty() and not back.s.is_empty()); var win := W.winner(c, back if not back.is_empty() else t) if over else -1; var mine_: bool = W.you_club() in [int(t.a), int(t.b)]
	pill(b, BLUE if mine_ else ROW, 6); var s := mini(20, int(b.size.y * 0.36))
	for e in 2:
		var i: int = [t.a, t.b][e]; var y := b.position.y + b.size.y * (0.42 if e == 0 else 0.86); var ink := Color.WHITE if mine_ else INK; if over and win != i: ink.a = 0.5
		badge_of(i, Vector2(b.position.x + 16, y - s * 0.34), minf(11.0, b.size.y * 0.2)); var goals := "" if t.s.is_empty() else str(int(t.s[e])); if not back.is_empty() and not back.s.is_empty(): goals += "  %d" % int(back.s[1 - e])
		var p: Array = (back if not back.is_empty() else t).get("p", []); if not p.is_empty(): goals += "  (%d)" % int(p[e if back.is_empty() else 1 - e])
		if goals == "" and e == 0: goals = W.date_text(int(t.d)).substr(4)
		var gw := body.get_string_size(goals, 0, -1, s).x; fit(Vector2(b.position.x + 32, y), C.team_name(i), s, b.size.x - 46 - gw, ink); right(Vector2(b.end.x - 8, y), goals, s, ink, body)
func _sc(t: Dictionary) -> String: return W.date_text(int(t.d)).substr(4) if t.s.is_empty() else "%d-%d%s" % [t.s[0], t.s[1], "p" if t.has("p") else ""]
func _zone(c: Dictionary, k: int, n: int) -> Color: ## Europe, promotion, play-offs and the drop at the edge of the table
	if c.kind == "league" and W.LANDS.has(c.land):
		var l: Dictionary = W.LANDS[c.land]
		if c.tier == 0: return Color("#1272f0") if k < int(l.europe) else Color("#f5a816") if k < int(l.europe) + 2 else Color("#d8232f") if k >= n - int(l.down) else Color("#ef8a3a") if l.playoff == "both" and k == n - int(l.down) - 1 else Color(0, 0, 0, 0)
		return Color("#3fb53f") if k < 2 else Color("#f5a816") if k < (6 if l.playoff == "up" else 3) else Color(0, 0, 0, 0)
	if c.kind == "europe": return Color("#1272f0") if k < 8 else Color("#f5a816") if k < 24 else Color(0, 0, 0, 0)
	return Color("#1272f0") if k < 2 and c.kind != "league" else Color(0, 0, 0, 0)
func _calendar() -> void:
	head("Calendar", 5); var t := W.date(); if month < 0: month = 0
	var first := Time.get_unix_time_from_datetime_dict({year = t.year + (int(t.month) - 1 + month) / 12, month = (int(t.month) - 1 + month) % 12 + 1, day = 1, hour = 0, minute = 0, second = 0}) / 86400; var d0 := Time.get_date_dict_from_unix_time(first * 86400); var bottom := size.y - 92.0; var cw := (size.x - 128) / 7.0; var ch := (bottom - 216) / 6.0; mid(Vector2(0, 200), size.x, "%s %d" % [W.MONTHS[d0.month], d0.year], 32, Color.WHITE); var lead := (int(d0.weekday) + 6) % 7
	for i in 42:
		var u: int = first - lead + i; var d := u - int(W.w.start); var q := Time.get_date_dict_from_unix_time(u * 86400); var r := Rect2(64 + i % 7 * cw, 216 + i / 7 * ch, cw - 4, ch - 4); var in_: bool = q.month == d0.month; box(r, Color(BLUE, 0.9) if d == int(W.w.day) else Color(SHEET, 0.95 if in_ else 0.4)); var ink := Color.WHITE if d == int(W.w.day) else INK; text(r.position + Vector2(8, 24), str(q.day), 21, ink, body)
		for z: Array in W.cal.get(d, []):
			var g: Dictionary = z[1]; if not W.yours(g) and int(g.a) != W.w.you.get("team", -1) and int(g.b) != W.w.you.get("team", -1): continue
			var home: bool = int(g.a) == W.you_club() or int(g.a) == W.w.you.get("team", -1); var o: int = g.b if home else g.a; badge_of(o, r.position + Vector2(r.size.x - 26, 22), 16); text(r.position + Vector2(40, 24), "Home" if home else "Away", 20, ink, bold); if not g.s.is_empty(): right(r.position + Vector2(r.size.x - 50, 24), _sc(g), 21, ink)
			fit(r.position + Vector2(8, 50), C.team_name(o), 20, r.size.x - 16, ink); fit(r.position + Vector2(8, 72), z[0].name as String, 18, r.size.x - 16, Color(ink, 0.75), body)
	_foot("hub", "Windows: until 1 September, and 1 January to 2 February"); _choice(Vector2(size.x - 64 - 300 - 320, size.y - 76), 300, "Earlier", func() -> void: month = maxi(0, month - 1)); _go_on("Later", func() -> void: month += 1)

# ---- staff, news, office
var role := 0
func _staff() -> void:
	if W.you_club() < 0: go("hub"); return
	head("Staff", 6); var c := W.mine(); var rs: Array = W.ROLES.keys(); var bottom := size.y - 92.0; var w := size.x * 0.5 - 74; var rh := (bottom - 172) / 8.0
	for i in 8:
		var h: Dictionary = c.staff.get(rs[i], {}); var r := Rect2(64, 172 + i * rh, w, rh - 5); var on := role == i; box(r, BLUE if on else SHEET); var ink := Color.WHITE if on else INK; text(r.position + Vector2(18, 32), rs[i], 26, ink); text(r.position + Vector2(18, 60), h.get("name", "Nobody"), 22, Color(ink, 0.8), body); if not h.is_empty(): right(Vector2(r.end.x - 18, r.position.y + 34), str(h.skill), 32, ink); right(Vector2(r.end.x - 18, r.position.y + 60), "%s a week" % W.money(h.wage), 20, Color(ink, 0.8), body)
		zone(r, func() -> void: role = i; note = "")
	var x := size.x * 0.5 + 10; var name_: String = rs[role]; box(Rect2(x, 172, w, bottom - 172), Color(0.03, 0.07, 0.16, 0.96)); text(Vector2(x + 24, 216), name_, 34, CYAN); draw_multiline_string(body, Vector2(x + 24, 252), {"team": "Helps every player learn faster.", "fit": "Keeps legs fresh between matches.", "keep": "Brings keepers on.", "attack": "Brings forwards on.", "defend": "Brings defenders on.", "care": "Fewer injuries, and quicker returns.", "eyes": "Knows more players, and what they would cost.", "youth": "Better boys from the academy every summer."}[W.ROLES[name_]], HORIZONTAL_ALIGNMENT_LEFT, w - 48, 24, 2, Color(SHEET, 0.85)); text(Vector2(x + 24, 322), "Looking for this job", 24, Color(SHEET, 0.7), body); var m := W.staff_market(name_)
	for i in 3: var h: Dictionary = m[i]; var y := 340 + i * 88.0; box(Rect2(x + 20, y, w - 40, 78), SHEET); text(Vector2(x + 38, y + 34), h.name, 26, INK); text(Vector2(x + 38, y + 62), "Skill %d   %s a week" % [h.skill, W.money(h.wage)], 22, DIM, body); button(Rect2(x + w - 190, y + 12, 154, 54), "Hire", func() -> void: W.hire(name_, h); note = "%s starts tomorrow." % h.name)
	if c.staff.has(name_): button(Rect2(x + 20, bottom - 76, w - 40, 58), "Dismiss %s (three months' pay)" % c.staff[name_].name, func() -> void: W.fire(name_), false)
	_foot("hub", note)
func _inbox() -> void:
	head("News", 7 if W.w.you.kind == "coach" else 6); var bottom := size.y - 92.0; var a: Array = W.w.news; var rh := 108.0; scroll = minf(scroll, maxf(0.0, a.size() * rh - (bottom - 172)))
	for i in a.size():
		var y := 172 + i * rh - scroll; if y < 160 or y > bottom - rh + 6: continue
		var n: Dictionary = a[i]; box(Rect2(64, y, size.x - 128, rh - 8), SHEET); _snap(n, Rect2(64, y, 140, rh - 8)); text(Vector2(224, y + 42), n.h, 31, INK, bold, size.x - 540); text(Vector2(224, y + 76), n.b, 23, DIM, body, size.x - 420); right(Vector2(size.x - 84, y + 40), n.d, 21, DIM, body)
	_foot("hub", "Swipe for older stories")
func _board() -> void: ## the board, your licence, your name, the money, and jobs
	head("Office", 8); var y: Dictionary = W.w.you; var bottom := size.y - 92.0; var w := (size.x - 128 - 40) / 3.0; for i in 3: box(Rect2(64 + i * (w + 20), 172, w, bottom - 172), Color(0.03, 0.07, 0.16, 0.96) if i else SHEET)
	text(Vector2(84, 214), "The board", 32, INK); var rows := [["Trust in you", float(y.get("trust", 0))], ["Your name in the game", float(y.get("fame", 0))]]
	for i in 2: var ry := 262 + i * 74.0; text(Vector2(84, ry), rows[i][0], 23, DIM, body); box(Rect2(84, ry + 14, w - 40, 16), ROW.darkened(0.12)); box(Rect2(84, ry + 14, (w - 40) * rows[i][1] / 100.0, 16), Color("#36a85a") if rows[i][1] > 55 else GOLD if rows[i][1] > 28 else Color("#d8232f"))
	if W.you_club() >= 0: text(Vector2(84, 424), "They want: place %d or better" % int(y.get("want", 10)), 24, INK, bold, w - 40)
	if y.get("owner", false): text(Vector2(84, 456), "You own the club. Nobody can dismiss you.", 21, DIM, body, w - 40)
	text(Vector2(84, 510), "Licence: %s" % W.LICENCES[int(y.get("licence", 1))], 25, INK, bold, w - 40); button(Rect2(84, 530, w - 40, 54), "Take the next course", func() -> void: note = W.study()); text(Vector2(84, 640), "Matches %d   Won %d" % [int(y.get("played", 0)), int(y.get("wins", 0))], 23, DIM, body)
	var x := 64 + w + 20
	if W.you_club() >= 0:
		var c := W.mine(); text(Vector2(x + 20, 214), "Money", 32, CYAN); var g := W.gate(c, {kind = "league"}); var ln := [["Funds", W.money(c.cash)], ["Since July", W.money(float(c.cash) - float(c.get("season_cash", c.cash)))], ["Wages a week", W.money(W.wages(W.you_club()))], ["Staff a week", W.money(float(c.get("staff_cost", 0)))], ["Running the club a week", W.money(W.running(W.you_club()))], ["A home gate", W.money(g)], ["Seats", _thousands(int(c.ground.seats))]]
		for i in ln.size(): var ry := 256 + i * 40.0; text(Vector2(x + 20, ry), ln[i][0], 24, SHEET, body); right(Vector2(x + w - 20, ry), ln[i][1], 26, Color.WHITE)
		if y.get("owner", false): var cost := float(c.ground.seats) * 0.1 * 2600.0; button(Rect2(x + 20, 540, w - 40, 54), "Add a tenth more seats: %s" % W.money(cost), _build.bind(cost), false)
	x += w + 20; text(Vector2(x + 20, 214), "Jobs", 32, CYAN); var jobs: Array = W.w.get("jobs", [])
	if jobs.is_empty(): draw_multiline_string(body, Vector2(x + 20, 256), "Nobody has called. Good results, a good name and a higher licence bring offers.", HORIZONTAL_ALIGNMENT_LEFT, w - 40, 24, 4, Color(SHEET, 0.8))
	for i in mini(4, jobs.size()): var c: Dictionary = W.w.clubs[jobs[i]]; var ry := 240 + i * 118.0; box(Rect2(x + 16, ry, w - 32, 106), SHEET); Badge.paint(self, c, Vector2(x + 62, ry + 52), 32, tall); text(Vector2(x + 108, ry + 38), c.name, 25, INK, bold, w - 140); text(Vector2(x + 108, ry + 66), c.league, 20, DIM, body); button(Rect2(x + w - 152, ry + 56, 126, 42), "Accept", _take.bind(jobs[i]))
	_foot("hub", note)

# ---- your own player
func _life() -> void:
	head("Training", 2); var m := C.me(); if m.is_empty(): go("hub"); return
	var w := size.x * 0.5 - 74; card_of(m, 64, 172, w, 370); var y := 560.0; var u: Dictionary = W.w.you; text(Vector2(84, y + 24), "The coach's trust", 23, Color.WHITE, body); box(Rect2(300, y + 8, w - 260, 16), Color(0, 0, 0, 0.4)); box(Rect2(300, y + 8, (w - 260) * float(u.trust) / 100.0, 16), Color("#36c86a")); text(Vector2(84, y + 66), "Could reach %d. Caps %d, Under-21 %d, %d goals for your country." % [int(m.cap), int(m.get("caps", 0)), int(m.get("caps21", 0)), int(m.get("cg", 0))], 23, Color.WHITE, body, w)
	var x := size.x * 0.5 + 10; box(Rect2(x, 172, w, size.y - 264), SHEET); text(Vector2(x + 24, 216), "What you work on this week", 28, INK); var k: Array = W.DRILLS.keys().filter(func(n: String) -> bool: return n != "Keeping")
	for i in k.size(): button(Rect2(x + 24 + (i % 2) * (w - 36) / 2.0, 236 + (i / 2) * 68, (w - 60) / 2.0, 56), k[i], func() -> void: m.drill = k[i], m.get("drill", "Balanced") == k[i])
	text(Vector2(x + 24, 548), "How hard", 28, INK); var p: Array = C.PLANS.keys(); for i in 3: button(Rect2(x + 24 + i * (w - 32) / 3.0, 566, (w - 72) / 3.0, 56), p[i], func() -> void: u.plan = p[i], u.get("plan", "Normal") == p[i])
	draw_multiline_string(body, Vector2(x + 24, 664), "Hard weeks teach more and leave you tired on Saturday; tired legs get hurt. Minutes on the pitch teach most.", HORIZONTAL_ALIGNMENT_LEFT, w - 48, 23, 3, DIM); _foot("hub", note)
func _offers() -> void:
	head("Offers", 3); var o: Array = W.w.you.get("offers", []); var w := (size.x - 128 - 40) / 3.0
	if o.is_empty(): mid(Vector2(0, 420), size.x, "No offers now. Clubs come in the transfer window when they have seen you play.", 30, Color.WHITE, body)
	for i in mini(3, o.size()):
		var c: Dictionary = W.w.clubs[o[i].club]; var x := 64 + i * (w + 20); box(Rect2(x, 182, w, size.y - 290), SHEET); shade(Rect2(x, 182, w, 210), Color(c.a as String), Color(c.a as String).darkened(0.4), true); Badge.paint(self, c, Vector2(x + w * 0.5, 286), 76, tall); mid(Vector2(x, 442), w, c.name, 34, INK); mid(Vector2(x, 474), w, c.league, 23, DIM, body); var ln := [["Wage a week", W.money(o[i].wage)], ["Years", str(o[i].years)], ["Team rating", str(roundi(W.power(o[i].club)))], ["Fee", W.money(o[i].fee) if float(o[i].fee) > 0 else "None"]]
		for q in ln.size(): text(Vector2(x + 28, 520 + q * 38), ln[q][0], 23, DIM, body); right(Vector2(x + w - 28, 520 + q * 38), ln[q][1], 25, INK)
		button(Rect2(x + 28, size.y - 176, w - 56, 56), "Stay and sign" if o[i].get("renew", false) else "Sign", _say_yes.bind(o[i]))
	_foot("hub", note)
func _say_yes(o: Dictionary) -> void:
	if o.get("renew", false): var m := C.me(); m.wage = o.wage; m.until = int(W.w.season) + int(o.years); W.w.you.offers = []
	elif int(W.w.you.club) >= 0 and W.window() == "": note = "The window is closed."; return
	else: C.sign_for(o)
	W.save(); go("hub"); if not W.w.media.is_empty(): _open_media()

# ---- the scenes with cameras
func _open_media() -> void:
	running = 0; ev = W.w.media.pop_front(); var c: Dictionary = W.mine() if W.you_club() >= 0 else {name = "Bola27", short = "B27", a = "#1e4fa8", b = "#ffffff", pattern = 5, shape = 0}; var m := C.me()
	if ev.kind == "sacked": asked = []; ev.kind = "press"; ev.topic = "sacked"
	if ev.has("man"): var f := W.find(ev.man); if not f.is_empty(): m = f[1]
	if ev.has("nation"): var f: Array = C.FLAGS.get(ev.nation, ["#1e4fa8", "#ffffff"]); c = {name = ev.nation, short = (ev.nation as String).left(3).to_upper(), a = f[0], b = f[1], pattern = 5, shape = 1, ground = c.get("ground", {name = "National Stadium", seats = 60000, seed = 7})}
	var o: Array = []
	if ev.kind == "awards": for q: Array in W.w.get("awards", {}).get("world", []).slice(0, 3): var f := W.find(q[0]); if not f.is_empty(): o.append([f[1], W.w.clubs[f[0]]])
	if ev.kind == "trophy" and W.you_club() >= 0: for q: Dictionary in Fixture.pick(W.mine().men, W.mine().plays).slice(0, 8): o.append([q, c])
	set3d = Media.new(); add_child(set3d); ev.coach = W.w.you.name if W.w.you.kind != "player" else W.mine().name; set3d.build(ev, c, m, o); asked = C.questions(ev) if ev.kind in ["press", "paparazzi"] and ev.get("topic", "") != "sacked" else []; ask_at = 0; page = "media"; _angle = 0; queue_redraw()
var _angle := 0
func _lines() -> Array: ## who speaks, and what is said, when there is nothing to answer
	match ev.kind:
		"unveil": return [["The club", "%s puts on the shirt%s." % [ev.man, " of %s" % ev.nation if ev.has("nation") else " of %s for the first time" % W.mine().name if W.you_club() >= 0 else ""]]]
		"trophy": return [["Tonight", "%s: the %s is theirs." % [ev.get("nation", W.mine().name if W.you_club() >= 0 else ""), ev.title]]]
		"awards":
			var a: Dictionary = W.w.get("awards", {}); var l: Array = []
			for q: Array in a.get("world", []).slice(0, 1): l.append(["World Player of the Year", "%s of %s. %d goals, average mark %.2f." % [q[0], q[1], q[3], q[4]]])
			for q: Array in a.get("list", []): l.append([q[0], "%s (%s)" % [q[1], q[2]]])
			return l
		"pundits": return [["Presenter", "%s %s %s. Let us start with the result." % [ev.a, ev.score, ev.b]], ["Former defender", "They earned that. Look at the distance between the lines, it was short all night." if ev.won else "Nobody picked up the runner. At this level that is a goal every time." if ev.lost else "Both back lines did their job. I would be happy with a point."], ["Former striker", ("%s takes that chance early, before the keeper is set. That is the difference." % ev.goals[0][0]) if not ev.goals.is_empty() else "Somebody has to gamble at the far post. Nobody did."]]
		"press": return [["Press officer", "The club thanks %s and wishes them well. There will be no questions today." % W.w.you.name]]
	return [["", ""]]
func _media() -> void:
	var y := size.y - 214.0; shade(Rect2(0, y - 60, size.x, 274), Color(0.01, 0.03, 0.08, 0.0), Color(0.01, 0.03, 0.08, 0.92), true); var who := ""; var words := ""; var last := true
	if not asked.is_empty(): who = "Reporter"; words = asked[ask_at][0]
	else: var l := _lines(); var q: Array = l[mini(ask_at, l.size() - 1)]; who = q[0]; words = q[1]; last = ask_at >= l.size() - 1
	var top := y - (96 if not asked.is_empty() else 0); var tw := bold.get_string_size(who, 0, -1, 26).x + 44; box(Rect2(96, top, tw, 40), CYAN); text(Vector2(118, top + 29), who, 26, INK); box(Rect2(96, top + 40, size.x - 192, 66), Color(0.02, 0.05, 0.12, 0.94)); text(Vector2(118, top + 84), words, 32, Color.WHITE, bold, size.x - 236)
	if not asked.is_empty():
		var w := (size.x - 192 - 24) / 3.0
		for i in 3: var a: Array = asked[ask_at][1][i]; var r := Rect2(96 + i * (w + 12), y + 28, w, 96); pill(r, Color(0.10, 0.24, 0.52, 0.96), 12); draw_multiline_string(bold, r.position + Vector2(20, 40), a[0], HORIZONTAL_ALIGNMENT_CENTER, w - 40, 27, 2, Color.WHITE); zone(r, _reply.bind(a))
	else: button(Rect2(size.x - 96 - 260, y + 126, 260, 60), "Leave" if last else "Next", _next_line)
	button(Rect2(96, y + 142, 200, 52), "Skip", _close_media, false)
func _reply(a: Array) -> void: C.said(a); ask_at += 1; _turn_camera(); if ask_at >= asked.size(): _close_media()
func _next_line() -> void: ask_at += 1; _turn_camera(); if ask_at >= _lines().size(): _close_media()
func _turn_camera() -> void: _angle += 1; if set3d: set3d.cut(set3d.shots.keys()[_angle % set3d.shots.size()])
func _close_media() -> void:
	if set3d: set3d.queue_free(); set3d = null
	Fixture.sides = []; go("hub"); W.save()

# ---- country against country, and training
var nat := [0, 1]
func _nations() -> void:
	if not W.w.has("nations") or W.w.nations.is_empty(): W.story = C; W.begin({kind = "coach", name = "", club = 0}, 27); C._nations_start(); trial = true; loaded = false; Fixture.clubs = []; clubs = Fixture.all()
	_dark(); text(Vector2(64, 74), "Internationals", 46, Color.WHITE); var ids: Array = C._rank_n(range(C.N0, C.N0 + C.names().size())).slice(0, 40)
	for s in 2: var i: int = ids[nat[s]]; var x := 64.0 if s == 0 else size.x * 0.5 + 12.0; var w := size.x * 0.5 - 76.0; box(Rect2(x, 104, w, 190), Color(HEAD, 0.92) if s == side else Color(0.03, 0.06, 0.14, 0.82)); box(Rect2(x, 104, w, 6), CYAN if s == side else Color(SHEET, 0.2)); badge_of(i, Vector2(x + 110, 200), 66); text(Vector2(x + 210, 196), C.team_name(i), 44, Color.WHITE); text(Vector2(x + 210, 236), "Rating %d" % roundi(W.w.nations[i].power), 26, Color(SHEET, 0.8), body); zone(Rect2(x, 104, w, 190), func() -> void: side = s)
	var gw := (size.x - 128) / 10.0
	for k in 40:
		var c := Vector2(64 + gw * (k % 10 + 0.5), 358 + (k / 10) * 116)
		if nat[side] == k: pill(Rect2(c - Vector2(gw * 0.5 - 4, 48), Vector2(gw - 8, 110)), BLUE, 10)
		badge_of(ids[k], c - Vector2(0, 8), 30); mid(c + Vector2(-gw * 0.5 + 4, 50), gw - 8, C.team_name(ids[k]), 19, Color.WHITE, body); zone(Rect2(c - Vector2(gw * 0.5, 50), Vector2(gw, 114)), func() -> void: nat[side] = k)
	_foot("home"); _go_on("Kick off", func() -> void: _off("international", C.nation(ids[nat[0]]), C.nation(ids[nat[1]])))
func _off(kind_: String, a: Dictionary, b: Dictionary) -> void: Fixture.kind = kind_; Fixture.home = "res://front.tscn"; Fixture.minutes = LENGTHS[length]; Fixture.human = 0; Fixture.must_win = false; Fixture.venue = {}; Fixture.set_up(a, b); page = "loading"; queue_redraw(); await get_tree().process_frame; await get_tree().process_frame; get_tree().change_scene_to_file("res://main.tscn")
func _train() -> void:
	_what = "training"; _dark(); var c: Dictionary = clubs[pick[0]]; text(Vector2(64, 74), "Training", 46, Color.WHITE); Badge.paint(self, c, Vector2(size.x * 0.5, 330), 130, tall); mid(Vector2(0, 540), size.x, c.name, 50, Color.WHITE); mid(Vector2(0, 584), size.x, "The first eleven against the reserves, %d minutes. Nothing here counts." % LENGTHS[length], 27, Color(SHEET, 0.85), body); button(Rect2(size.x * 0.5 - 170, 620, 340, 58), "Another club", func() -> void: pick[0] = (pick[0] + 1) % clubs.size(), false); _foot("home")
	_go_on("Start", func() -> void: var first := Fixture.pick(c.men, c.plays).slice(0, 11); var rest := c.duplicate(); rest.name = c.name + " Reserves"; rest.short = "RES"; rest.a = c.b; rest.b = c.a; rest.men = c.men.filter(func(m: Dictionary) -> bool: return not m in first); if rest.men.size() < 11: rest.men = c.men; _off("training", c, rest))
func _build(cost: float) -> void:
	var c := W.mine()
	if float(c.cash) < cost: note = "We cannot pay for that yet."; return
	c.cash -= cost; c.ground.seats = int(c.ground.seats * 1.1); note = "The builders start today."
func _take(i: int) -> void:
	if W.w.you.get("owner", false): note = "You own a club, so you cannot coach another."; return
	W.take_job(i); W.save(); go("hub")
