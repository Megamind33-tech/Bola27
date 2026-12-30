extends Control
## Everything before the whistle, laid out the way PES players know it: a hero with a row of icons, picture cards, white squad tables under blue headers, and heads on the pitch.
## Each page is drawn by the method with its name; `go` changes page. Taps land in the zones a page lays down while it draws.
const Badge := preload("res://scripts/badge.gd")
const Fixture := preload("res://scripts/fixture.gd")
const NAVY := Color("#081733")
const BLUE := Color("#1272f0")
const HEAD := Color("#154a8c")
const DEEP := Color("#2a1d6e")
const CYAN := Color("#2ed3f7")
const SHEET := Color("#eceff2")
const ROW := Color("#dfe3e8")
const INK := Color("#10192b")
const DIM := Color("#66718a")
const GOLD := Color("#f7b81e")
const TINT := [Color("#f5a816"), Color("#1d8bf0"), Color("#3fb53f"), Color("#ef3a5d")]
const LINES := {"GK": 0, "RB": 1, "CB": 1, "LB": 1, "DM": 2, "CM": 2, "AM": 2, "RM": 2, "LM": 2, "RW": 3, "LW": 3, "CF": 3}
const MAIN := [["Kick Off", "Pick two clubs and a ground, and play.", "kick", "kick"], ["Dynasty", "Coach a club, own one, or found your own, and climb.", "dynasty", "start"], ["Player Career", "Sign for a club, earn your place, play for your country.", "cups", "born"], ["Internationals", "Country against country, with the men they would call today.", "nations", "nations"], ["Clubs", "Every squad, with every player's abilities.", "clubs", "pick"], ["Training", "First team against the reserves, on your own ground.", "train", "train"]]
const CARDS := [["Exhibition Match", "Play a single game between any two clubs.", "exhibition"], ["Random Match", "Both clubs are drawn for you.", "random"], ["Training", "Your first team against the reserves.", "training"], ["Penalty Shootout", "Five kicks each, then sudden death.", "penalty"]]
var bold: Font = _font("SemiBold")
var body: Font = _font("Medium")
var tall: Font = load("res://assets/ui/BarlowCondensed-Bold.ttf")
var clubs: Array = []
var page := "home"
var at := 0                     ## icon on the first page
var card := 0
var pick := [0, 21]             ## clubs at home and away
var side := 0                   ## the one being chosen
var club := 0
var man := 0
var scroll := 0.0
var _zones: Array = []
var _pics := {}
var _down := Vector2.INF
var _moved := false
var _from := "home"
var choosing := -1             ## slot tapped on the game plan

func _font(w: String) -> Font: var f: FontFile = load("res://assets/ui/Barlow-%s.woff2" % w).duplicate(); f.fallbacks = [load("res://assets/ui/Barlow-%s-ext.woff2" % w)]; return f
func pic(n: String) -> Texture2D:
	if not _pics.has(n): _pics[n] = load("res://assets/menu/" + n)
	return _pics[n]

func _ready() -> void:
	clubs = Fixture.all(); set_anchors_and_offsets_preset(PRESET_FULL_RECT); pick = last_pick; go("home"); arrive()
	if not Fixture.result.is_empty() and Fixture.kind in ["exhibition", "penalty"]: go("after")
func arrive() -> void: pass
func _start() -> void: pass
func _born() -> void: pass
static var last_pick := [0, 21]
var forms := ["", ""]          ## line-ups chosen on the game plan, "" for the club's own
var teams := [[], []]          ## and the men, when somebody was moved
var length := 1
var ground_at := 0             ## whose ground: 0 the home club's
const LENGTHS := [3.0, 5.0, 8.0, 12.0]
func play_match(kind: String) -> void: ## from here to the pitch
	last_pick = pick; Fixture.kind = kind; Fixture.home = "res://front.tscn"; Fixture.minutes = LENGTHS[length]; Fixture.human = 0; Fixture.must_win = kind == "penalty"; Fixture.set_up(clubs[pick[0]], clubs[pick[1]], forms[0], forms[1], teams[0], teams[1]); page = "loading"; queue_redraw(); await get_tree().process_frame; await get_tree().process_frame; get_tree().change_scene_to_file("res://main.tscn")
func _loading() -> void:
	_dark()
	for s in 2:
		if Fixture.sides.is_empty(): return
		var c: Dictionary = Fixture.sides[s].club; var x := size.x * (0.27 if s == 0 else 0.73); Badge.paint(self, c, Vector2(x, 350), 130, tall); mid(Vector2(x - 300, 580), 600, c.name, 54, Color.WHITE); mid(Vector2(x - 300, 622), 600, Fixture.sides[s].form, 30, CYAN, body)
	var g := Fixture.ground(); mid(Vector2(0, 372), size.x, "v", 60, Color(SHEET, 0.7)); mid(Vector2(0, size.y - 110), size.x, g.name, 36, Color.WHITE); mid(Vector2(0, size.y - 74), size.x, "%s seats   %s" % [_thousands(int(g.seats)), "Evening kick-off" if Fixture.night else "Afternoon kick-off"], 26, Color(SHEET, 0.75), body)
func _thousands(n: int) -> String: return "%d,%03d" % [n / 1000, n % 1000] if n >= 1000 else str(n)
func _after() -> void:
	_dark(); var r: Dictionary = Fixture.result; mid(Vector2(0, 120), size.x, "Full time", 40, CYAN)
	for s in 2: var c: Dictionary = Fixture.sides[s].club; var x := size.x * (0.27 if s == 0 else 0.73); Badge.paint(self, c, Vector2(x, 300), 110, tall); mid(Vector2(x - 300, 490), 600, c.name, 48, Color.WHITE)
	mid(Vector2(0, 340), size.x, "%d - %d" % [r.score[0], r.score[1]], 120, Color.WHITE)
	if not r.pens.is_empty(): mid(Vector2(0, 392), size.x, "%d - %d on penalties" % [r.pens[0], r.pens[1]], 32, CYAN)
	for s in 2:
		var y := 550.0
		for q: Array in r.goals: if q[0] == s: mid(Vector2(size.x * (0.27 if s == 0 else 0.73) - 300, y), 600, "%s  %s" % [Fixture.surname(q[1]), q[2]], 28, SHEET, body); y += 36
	_foot("kick"); _go_on("Play again", _again)
func go(p: String) -> void: page = p; scroll = 0.0; queue_redraw()

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed: _down = e.position; _moved = false
		elif not _moved:
			for i in range(_zones.size() - 1, -1, -1):
				if (_zones[i][0] as Rect2).has_point(e.position): (_zones[i][1] as Callable).call(); queue_redraw(); return
	elif e is InputEventMouseMotion and e.button_mask & 1:
		if e.position.distance_to(_down) > 16.0: _moved = true
		if _moved: scroll = maxf(0.0, scroll - (e.relative.x if page == "kick" else e.relative.y)); queue_redraw()

# ---- pieces
func text(p: Vector2, t: String, s: int, c := SHEET, f := bold, w := -1.0, al := HORIZONTAL_ALIGNMENT_LEFT) -> void: draw_string(f, p, t, al, w, s, c)
## As large as it can be and still fit: a name is never cut off.
func fit(p: Vector2, t: String, s: int, w: float, c := SHEET, f := bold, al := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	while s > 12 and f.get_string_size(t, 0, -1, s).x > w: s -= 1
	draw_string(f, p, t, al, w, s, c)
func mid(p: Vector2, w: float, t: String, s: int, c := SHEET, f := bold) -> void: draw_string(f, p, t, HORIZONTAL_ALIGNMENT_CENTER, w, s, c)
func right(p: Vector2, t: String, s: int, c := SHEET, f := bold) -> void: draw_string(f, p - Vector2(400, 0), t, HORIZONTAL_ALIGNMENT_RIGHT, 400, s, c)
func box(r: Rect2, c: Color) -> void: draw_rect(r, c)
func zone(r: Rect2, f: Callable) -> void: _zones.append([r, f])
func pill(r: Rect2, c: Color, radius := -1.0) -> void: var s := StyleBoxFlat.new(); s.bg_color = c; s.set_corner_radius_all(int(r.size.y * 0.5 if radius < 0 else radius)); s.corner_detail = 12; draw_style_box(s, r)
func shade(r: Rect2, a: Color, b: Color, down := false) -> void: draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), PackedColorArray([a, a, b, b] if down else [a, b, b, a]))
func cover(t: Texture2D, r: Rect2) -> void: var k := maxf(r.size.x / t.get_width(), r.size.y / t.get_height()); var s := r.size / k; draw_texture_rect_region(t, r, Rect2((t.get_size() - s) * 0.5, s))
func strength(c: Dictionary, line: int) -> int:
	var a: Array = c.men.filter(func(m: Dictionary) -> bool: return LINES[m.pos] == line or (line == 1 and m.pos == "GK")).map(func(m: Dictionary) -> int: return int(m.all)); a.sort(); a.reverse(); a = a.slice(0, [1, 5, 3, 3][line]); return roundi(a.reduce(func(x: float, y: float) -> float: return x + y, 0.0) / maxf(1.0, a.size()))

func face(m: Dictionary, r: Rect2) -> void: ## head and shoulders, in his own club's shirt
	var n := pic_name(m); draw_texture_rect(pic("shirt_%s.webp" % n), r, false, shirt_of(m)); draw_texture_rect(pic("man_%s.webp" % n), r, false)
func pic_name(m: Dictionary) -> String: return "%d%s" % [preload("res://scripts/player.gd").wears(m), "d" if float(m.look[1]) < 0.62 and not preload("res://scripts/player.gd").wears(m) in [4, 16, 17] else ""]
var _shirts := {}
func shirt_of(m: Dictionary) -> Color:
	if m.get("pos", "") == "GK": return Color("#e8c12c")
	if _shirts.is_empty():
		for c: Dictionary in clubs:
			for q: Dictionary in c.get("men", []): _shirts[q.name] = Color(c.a as String)
	return _shirts.get(m.get("name", ""), Color("#d9dde3"))

func _draw() -> void: _zones.clear(); call("_" + page)

func _dark() -> void: cover(pic("back.jpg"), Rect2(Vector2.ZERO, size)); box(Rect2(Vector2.ZERO, size), Color(NAVY, 0.45))
func _light() -> void: ## the brushed steel behind tables
	shade(Rect2(Vector2.ZERO, size), Color("#8ea3b4"), Color("#4c5f71"), true); cover(pic("back.jpg"), Rect2(0, 0, 0.1, 0.1))
	draw_colored_polygon(PackedVector2Array([Vector2(size.x * 0.55, 0), Vector2(size.x * 0.8, 0), Vector2(size.x * 0.45, size.y), Vector2(size.x * 0.1, size.y)]), Color(1, 1, 1, 0.07))
func _foot(back: String, note := "") -> void:
	pill(Rect2(64, size.y - 68, size.x - 128, 48), Color(0.02, 0.03, 0.06, 0.88)); var c := Vector2(98, size.y - 44); draw_circle(c, 15, CYAN); draw_polyline(PackedVector2Array([c + Vector2(4, -7), c + Vector2(-4, 0), c + Vector2(4, 7)]), INK, 3.5, true); text(Vector2(124, size.y - 35), "Back", 25, CYAN); text(Vector2(214, size.y - 35), note, 24, Color(SHEET, 0.8), body); zone(Rect2(40, size.y - 90, 170, 90), func() -> void: go(back))
func _go_on(t: String, f: Callable) -> void: ## the one button that moves you forward
	var r := Rect2(size.x - 64 - 300, size.y - 76, 300, 64); pill(r, BLUE); mid(Vector2(r.position.x, r.position.y + 43), 300, t, 30, Color.WHITE); zone(r.grow(8), f)

func icon(n: int, c: Vector2, r: float, k: Color) -> void:
	var w := r * 0.13
	match n:
		0: # ball
			draw_circle(c, r, k); var q := PackedVector2Array()
			for i in 5: q.append(c + Vector2.from_angle(TAU * i / 5 - PI / 2) * r * 0.40)
			draw_colored_polygon(q, NAVY)
			for i in 5: var d := Vector2.from_angle(TAU * i / 5 - PI / 2); draw_line(c + d * r * 0.4, c + d * r * 0.72, NAVY, w * 0.8, true); var e := Vector2.from_angle(TAU * i / 5 - PI / 2); draw_colored_polygon(PackedVector2Array([c + e.rotated(-0.32) * r * 0.97, c + e.rotated(0.32) * r * 0.97, c + e * r * 0.68]), NAVY)
		1: # manager's board
			pill(Rect2(c - Vector2(r * 0.78, r * 0.85), Vector2(r * 1.56, r * 1.85)), k, r * 0.18); box(Rect2(c.x - r * 0.35, c.y - r * 1.05, r * 0.7, r * 0.36), k); draw_polyline(PackedVector2Array([c + Vector2(-r * 0.5, r * 0.45), c + Vector2(-r * 0.12, 0), c + Vector2(r * 0.12, r * 0.2), c + Vector2(r * 0.5, -r * 0.35)]), NAVY, w * 1.2, true)
		2: # cup
			draw_colored_polygon(PackedVector2Array([c + Vector2(-0.58, -0.9) * r, c + Vector2(0.58, -0.9) * r, c + Vector2(0.46, 0.0) * r, c + Vector2(0.12, 0.36) * r, c + Vector2(0.12, 0.62) * r, c + Vector2(0.46, 0.92) * r, c + Vector2(-0.46, 0.92) * r, c + Vector2(-0.12, 0.62) * r, c + Vector2(-0.12, 0.36) * r, c + Vector2(-0.46, 0.0) * r]), k); draw_arc(c + Vector2(-0.6, -0.42) * r, r * 0.3, PI * 0.5, PI * 1.5, 16, k, w, true); draw_arc(c + Vector2(0.6, -0.42) * r, r * 0.3, -PI * 0.5, PI * 0.5, 16, k, w, true)
		3: # globe
			draw_arc(c, r * 0.92, 0, TAU, 48, k, w, true); draw_line(c + Vector2(-r, 0) * 0.92, c + Vector2(r, 0) * 0.92, k, w, true); draw_line(c + Vector2(0, -r) * 0.92, c + Vector2(0, r) * 0.92, k, w, true); draw_set_transform(c, 0, Vector2(0.48, 1)); draw_arc(Vector2.ZERO, r * 0.92, 0, TAU, 48, k, w * 1.5, true); draw_set_transform(Vector2.ZERO)
		4: # shirt
			draw_colored_polygon(PackedVector2Array([c + Vector2(-0.36, -0.85) * r, c + Vector2(0.0, -0.62) * r, c + Vector2(0.36, -0.85) * r, c + Vector2(1.0, -0.45) * r, c + Vector2(0.78, 0.05) * r, c + Vector2(0.52, -0.08) * r, c + Vector2(0.52, 0.9) * r, c + Vector2(-0.52, 0.9) * r, c + Vector2(-0.52, -0.08) * r, c + Vector2(-0.78, 0.05) * r, c + Vector2(-1.0, -0.45) * r]), k)
		5: # cone
			draw_colored_polygon(PackedVector2Array([c + Vector2(-0.16, -0.9) * r, c + Vector2(0.16, -0.9) * r, c + Vector2(0.62, 0.6) * r, c + Vector2(-0.62, 0.6) * r]), k); box(Rect2(c.x - r * 0.92, c.y + r * 0.62, r * 1.84, r * 0.26), k); draw_line(c + Vector2(-0.4, -0.02) * r, c + Vector2(0.4, -0.02) * r, NAVY, w * 1.5)

# ---- pages
func _home() -> void:
	_dark(); var m: Array = MAIN[at]; var hero := pic("hero_%s.webp" % m[2]); var h := size.y * 0.98; var w := h * hero.get_width() / hero.get_height(); var from := 950.0; w = minf(w, size.x - from + 40.0); h = w * hero.get_height() / hero.get_width()
	draw_colored_polygon(PackedVector2Array([Vector2(size.x * 0.62, 0), Vector2(size.x * 0.86, 0), Vector2(size.x * 0.62, size.y), Vector2(size.x * 0.38, size.y)]), Color(BLUE, 0.20)); draw_colored_polygon(PackedVector2Array([Vector2(size.x * 0.90, 0), Vector2(size.x * 0.94, 0), Vector2(size.x * 0.70, size.y), Vector2(size.x * 0.66, size.y)]), Color(CYAN, 0.28))
	draw_texture_rect(hero, Rect2(clampf(size.x * 0.73 - w * 0.5, from - w * 0.05, size.x - w + 40.0), size.y * 0.5 - h * 0.5 + 10, w, h), false); shade(Rect2(0, 0, size.x * 0.56, size.y), Color(NAVY, 0.96), Color(NAVY, 0.0))
	text(Vector2(96, 112), "BOLA", 46, Color.WHITE, tall); text(Vector2(96 + tall.get_string_size("BOLA", 0, -1, 46).x, 112), "27", 46, CYAN, tall)
	text(Vector2(92, 470), m[0], 104, Color.WHITE); text(Vector2(98, 526), m[1], 30, Color(SHEET, 0.88), body)
	var r := Rect2(96, 566, 236, 66); pill(r, BLUE if m[3] != "" else Color(SHEET, 0.16)); mid(Vector2(96, 610), 236, "Open" if m[3] != "" else "Coming soon", 29, Color.WHITE)
	if m[3] != "": zone(r.grow(10), func() -> void: _from = "home"; go(m[3]))
	var x := 96.0
	for i in MAIN.size():
		var on := i == at; var q := 58.0 if on else 46.0; var c := Vector2(x + 58, 742); draw_circle(c, q, BLUE if on else Color(0.01, 0.03, 0.08, 0.82), true, -1, true); icon(i, c, q * 0.52, Color.WHITE if on else GOLD); mid(Vector2(x - 12, 838), 140, MAIN[i][0], 21, Color.WHITE if on else Color(SHEET, 0.7), body); zone(Rect2(x - 6, 680, 128, 170), func() -> void: at = i); x += 132

func _tabs(on: int) -> void:
	text(Vector2(70, 78), "BOLA", 42, Color.WHITE, tall); text(Vector2(70 + tall.get_string_size("BOLA", 0, -1, 42).x, 78), "27", 42, CYAN, tall); var w := (size.x - 128 - 4 * 12) / 5.0
	for i in 5: var r := Rect2(64 + i * (w + 12), 116, w, 58); pill(r, DEEP if i == on else Color(0.33, 0.36, 0.60, 0.62)); mid(Vector2(r.position.x, 156), w, ["Home", "Kick Off", "Dynasty", "Player Career", "Clubs"][i], 27, CYAN if i == on else Color(SHEET, 0.72)); zone(r.grow(6), _tab.bind(i))

func _kick() -> void:
	_light(); _tabs(1); var w := 400.0; var top := 204.0; var h := size.y - top - 92.0; scroll = minf(scroll, maxf(0.0, CARDS.size() * (w + 28) - 28 + 128 - size.x))
	for i in CARDS.size():
		var r := Rect2(64 + i * (w + 28) - scroll, top, w, h); var on := i == card; var ph := h * 0.52; pill(r, BLUE if on else SHEET, 22); var t := pic("card_%s.jpg" % CARDS[i][2]); var k := minf(t.get_width() / w, t.get_height() / ph); var s := Vector2(w, ph) * k; draw_texture_rect_region(t, Rect2(r.position + Vector2(6, 6), Vector2(w - 12, ph - 6)), Rect2((t.get_size() - s) * 0.5, s))
		if on: for a in 7: for b in 5: draw_circle(r.position + Vector2(22 + a * 17, h - 20 - b * 17), 5.0 - b * 0.7 - a * 0.25, Color(1, 1, 1, 0.16))
		var c := r.position + Vector2(w * 0.5, ph); draw_circle(c, 44, BLUE if on else SHEET, true, -1, true); draw_circle(c, 37, Color.WHITE, true, -1, true); icon([0, 3, 5, 2, 4][i], c, 20, BLUE if on else INK)
		mid(r.position + Vector2(0, ph + 92), w, CARDS[i][0], 37, Color.WHITE if on else INK); draw_line(r.position + Vector2(40, ph + 112), r.position + Vector2(w - 40, ph + 112), Color(Color.WHITE if on else INK, 0.25), 2); draw_multiline_string(body, r.position + Vector2(36, ph + 150), CARDS[i][1], HORIZONTAL_ALIGNMENT_CENTER, w - 72, 26, 3, Color(SHEET, 0.95) if on else DIM)
		zone(r, _tap_card.bind(i))
	_foot("home", "Tap a card twice to open it")

func _tab(i: int) -> void:
	_from = "kick"
	go(["home", "kick", "start", "born", "pick"][i])

func _tap_card(i: int) -> void: ## the first tap chooses a card, the next opens it
	if card != i: card = i; return
	if i == 1: pick = [randi() % clubs.size(), randi() % clubs.size()]
	_from = "kick"
	if i == 2: go("train"); return
	_what = "penalty" if i == 3 else "exhibition"; go("pick")
var _what := "exhibition"

func _league(n: String) -> void:
	for j in clubs.size():
		if clubs[j].league == n: pick[side] = j; return

func _pick() -> void:
	_dark(); var lg: String = clubs[pick[side]].league; text(Vector2(64, 74), "Penalty Shootout" if _what == "penalty" else "Exhibition Match", 42, Color.WHITE)
	for s in 2:
		var c: Dictionary = clubs[pick[s]]; var w := size.x * 0.5 - 76.0; var x := 64.0 if s == 0 else size.x * 0.5 + 12.0; var r := Rect2(x, 104, w, 298); var on := s == side; box(r, Color(HEAD, 0.92) if on else Color(0.03, 0.06, 0.14, 0.82)); box(Rect2(x, 104, w, 6), CYAN if on else Color(SHEET, 0.2)); zone(r, func() -> void: side = s)
		Badge.paint(self, c, Vector2(x + 128, 246), 82, tall); text(Vector2(x + 248, 164), "Home" if s == 0 else "Away", 24, CYAN if on else Color(SHEET, 0.6), body); text(Vector2(x + 248, 214), c.name, 42, Color.WHITE, bold, w - 260); text(Vector2(x + 248, 248), "%s   %s" % [c.ground.name, _thousands(int(c.ground.seats))], 24, Color(SHEET, 0.75), body)
		for i in 3:
			var v := strength(c, 3 - i); var bx := x + 248 + i * (w - 268) / 3.0; text(Vector2(bx, 336), str(v), 56, Color.WHITE); text(Vector2(bx, 366), ["Attack", "Midfield", "Defence"][i], 23, Color(SHEET, 0.75), body); box(Rect2(bx, 378, (w - 268) / 3.0 - 24, 6), Color(SHEET, 0.18)); box(Rect2(bx, 378, ((w - 268) / 3.0 - 24) * clampf((v - 55) / 38.0, 0.04, 1.0), 6), TINT[3 - i])
	var lgs := ["English League", "Spanish League", "Italian League", "German League", "French League", "African Clubs"]; var tw := (size.x - 128 - 60) / 6.0
	for i in 6: var r := Rect2(64 + i * (tw + 12), 422, tw, 50); pill(r, BLUE if lgs[i] == lg else Color(0.33, 0.36, 0.60, 0.45)); mid(Vector2(r.position.x, 456), tw, lgs[i], 24, Color.WHITE); zone(r, _league.bind(lgs[i]))
	var n := 0; var gw := (size.x - 128) / 10.0
	for j in clubs.size():
		if clubs[j].league != lg: continue
		var c := Vector2(64 + gw * (n % 10 + 0.5), 540 + (n / 10) * 142); n += 1; var on: bool = pick[side] == j
		if on: pill(Rect2(c - Vector2(gw * 0.5 - 4, 64), Vector2(gw - 8, 136)), BLUE, 10)
		Badge.paint(self, clubs[j], c - Vector2(0, 14), 36, tall); mid(c + Vector2(-gw * 0.5 + 4, 58), gw - 8, clubs[j].name, 18, Color.WHITE if on else Color(SHEET, 0.85), body); zone(Rect2(c - Vector2(gw * 0.5, 66), Vector2(gw, 140)), func() -> void: pick[side] = j; forms[side] = ""; teams[side] = [])
	_foot(_from if _from == "home" else "kick"); var r := Rect2(size.x - 64 - 300 - 262, size.y - 76, 246, 64); pill(r, Color(0.33, 0.36, 0.60, 0.95)); mid(Vector2(r.position.x, r.position.y + 43), 246, "View squad", 28, Color.WHITE); zone(r, func() -> void: club = pick[side]; man = _best(club); go("club")); _go_on("Game plan", func() -> void: go("plan"))

func _best(c: int) -> int:
	var b := 0
	for i in clubs[c].men.size(): if clubs[c].men[i].all > clubs[c].men[b].all: b = i
	return b

func _club() -> void:
	_light(); var c: Dictionary = clubs[club]; var lw := size.x * 0.555; var x := 48.0; var y0 := 186.0; var rh := 56.0; var bottom := y0 + floorf((size.y - 84.0 - y0) / rh) * rh; box(Rect2(x, 30, lw - 48, bottom - 30), SHEET); scroll = minf(scroll, maxf(0.0, c.men.size() * rh - (bottom - y0)))
	var cols := [["Pos", 84.0], ["Player", 158.0], ["Age", lw - 470], ["Height", lw - 400], ["Foot", lw - 306], ["Goals", lw - 226]]
	for i in c.men.size():
		var y: float = y0 + i * rh - roundf(scroll / rh) * rh; if y < y0 - 1.0 or y > bottom - rh + 1.0: continue
		var m: Dictionary = c.men[i]; var on: bool = i == man; var k := Color.WHITE if on else INK; var r := Rect2(x, y, lw - 48, rh); box(r, BLUE if on else SHEET if i % 2 else ROW); box(Rect2(x + 14, y + 3, 50, 50), Color(c.a as String).lerp(Color.WHITE, 0.25)); face(m, Rect2(x + 14, y + 3, 50, 50))
		pill(Rect2(x + 78, y + 13, 56, 30), TINT[LINES[m.pos]], 5); mid(Vector2(x + 78, y + 36), 56, m.pos, 22, Color.WHITE); mid(Vector2(x + 140, y + 37), 44, str(int(m.num)), 24, k, body); fit(Vector2(x + 194, y + 38), m.name, 27, lw - 690, k); text(Vector2(cols[2][1] + 36, y + 37), str(int(m.age)), 25, k, body); text(Vector2(cols[3][1] + 36, y + 37), "%d cm" % m.cm, 25, k, body); text(Vector2(cols[4][1] + 36, y + 37), m.foot, 25, k, body); text(Vector2(cols[5][1] + 36, y + 37), "%d in %d" % [m.goals, m.games], 25, k, body); right(Vector2(x + lw - 66, y + 40), str(int(m.all)), 34, k)
		if y > y0 - 20: zone(r, func() -> void: man = i)
	shade(Rect2(x, 30, lw - 48, 108), HEAD, Color("#1b5da8"), true); Badge.paint(self, c, Vector2(x + 58, 82), 36, tall); text(Vector2(x + 116, 80), c.name, 40, Color.WHITE); text(Vector2(x + 116, 116), "%s   %d players" % [c.league, c.men.size()], 24, Color(SHEET, 0.85), body); box(Rect2(x, 138, lw - 48, 48), DEEP)
	for h: Array in cols: text(Vector2(h[1] + (36 if h[1] > 200 else 42), 171), h[0], 23, CYAN, body)
	right(Vector2(x + lw - 62, 171), "Rating", 23, CYAN, body)
	var m: Dictionary = c.men[man]; var px := lw + 20.0; var pw := size.x - px - 48.0; box(Rect2(px, 30, pw, bottom - 30), Color(0.03, 0.07, 0.16, 0.96)); shade(Rect2(px, 30, pw, 196), Color(c.a as String).darkened(0.35), Color(0.03, 0.07, 0.16, 1), true)
	face(c.men[man], Rect2(px + 18, 46, 180, 180)); text(Vector2(px + 212, 92), m.name, 38, Color.WHITE, bold, pw - 330); right(Vector2(px + pw - 24, 118), str(int(m.all)), 84, Color.WHITE); right(Vector2(px + pw - 24, 146), "Could reach %d" % m.cap, 22, CYAN, body); pill(Rect2(px + 212, 110, 62, 32), TINT[LINES[m.pos]], 5); mid(Vector2(px + 212, 134), 62, m.pos, 24, Color.WHITE); text(Vector2(px + 286, 135), m.nation, 25, SHEET, body)
	text(Vector2(px + 212, 178), "Age %d   %d cm   %s foot" % [m.age, m.cm, m.foot], 23, Color(SHEET, 0.85), body); text(Vector2(px + 212, 210), "Value  %s" % ("%.1f M" % m.value if m.value >= 1 else "%d K" % (m.value * 1000)), 23, Color(SHEET, 0.85), body)
	var labels := ["Reach", "Reflexes", "Kicking", "Handling", "Positioning", "Physical"] if m.pos == "GK" else ["Pace", "Shooting", "Passing", "Dribbling", "Defending", "Physical"]; var keys := ["pace", "shooting", "passing", "dribbling", "defending", "physical"]; var o := Vector2(px + pw * 0.5, 392); var pts := PackedVector2Array(); var R := 116.0
	for ring in [1.0, 0.75, 0.5, 0.25]:
		var q := PackedVector2Array()
		for i in 7: q.append(o + Vector2.from_angle(TAU * i / 6 - PI / 2) * R * ring)
		if ring == 1.0: draw_colored_polygon(q.slice(0, 6), Color(0.12, 0.2, 0.36))
		draw_polyline(q, Color(SHEET, 0.22), 1.5, true)
	for i in 6:
		var v := float(m.six[keys[i]]); var d := Vector2.from_angle(TAU * i / 6 - PI / 2); pts.append(o + d * R * clampf((v - 20) / 78.0, 0.06, 1.0)); var t: Vector2 = o + d * R + [Vector2(-60, -14), Vector2(22, 0), Vector2(22, 16), Vector2(-60, 32), Vector2(-142, 16), Vector2(-142, 0)][i]; var al := [HORIZONTAL_ALIGNMENT_CENTER, HORIZONTAL_ALIGNMENT_LEFT, HORIZONTAL_ALIGNMENT_LEFT, HORIZONTAL_ALIGNMENT_CENTER, HORIZONTAL_ALIGNMENT_RIGHT, HORIZONTAL_ALIGNMENT_RIGHT][i] as HorizontalAlignment
		if i in [0, 3]: text(t + Vector2(-40, 0), "%s %d" % [labels[i], v], 25, Color.WHITE, bold, 200, al)
		else: text(t, str(int(v)), 32, Color.WHITE, bold, 120, al); text(t + Vector2(0, 26), labels[i], 21, Color(SHEET, 0.75), body, 120, al)
	draw_colored_polygon(pts, Color(CYAN, 0.45)); pts.append(pts[0]); draw_polyline(pts, CYAN, 3, true)
	var ns: Array = m.can.keys(); var gap := (bottom - 588.0) / 8.0
	for i in 16:
		var v := int(m.can[ns[i]]); var q := Vector2(px + 24 + (i % 2) * (pw * 0.5), 588 + (i / 2) * gap); var cw := pw * 0.5 - 48.0; text(q, ns[i], 22, SHEET, body); var tint := Color("#36c86a") if v >= 80 else GOLD if v >= 65 else Color("#ef6a4a"); pill(Rect2(q.x + cw - 46, q.y - 21, 48, 27), tint, 5); mid(Vector2(q.x + cw - 46, q.y), 48, str(v), 21, INK)
	_foot("pick", "Swipe the list for more players")

func form_of(s: int) -> String: return forms[s] if forms[s] != "" else clubs[pick[s]].plays
func men_of(s: int) -> Array: ## the eleven, then the bench
	if teams[s].size() < 11: teams[s] = Fixture.pick(clubs[pick[s]].men, form_of(s))
	return teams[s]
func _reshape(s: int) -> void: var k: Array = Fixture.FORMS.keys(); forms[s] = k[(k.find(form_of(s)) + 1) % k.size()]; teams[s] = []; choosing = -1
func _swap(i: int) -> void: ## tap one man, then the one to change places with
	if choosing < 0: choosing = i
	elif choosing == i: choosing = -1
	else:
		var a: Array = men_of(0)
		if (a[i].pos == "GK") == (a[choosing].pos == "GK") or mini(i, choosing) >= 11: var x: Dictionary = a[i]; a[i] = a[choosing]; a[choosing] = x
		choosing = -1

func _plan() -> void:
	_light(); var w := size.x * 0.5 - 56.0; var bottom := size.y - 84.0
	for s in 2:
		var ci: int = pick[s]; var c: Dictionary = clubs[ci]; var x := 48.0 if s == 0 else size.x * 0.5 + 8.0; box(Rect2(x, 24, w, bottom - 24), SHEET); shade(Rect2(x, 24, w, 74), HEAD, Color("#1b5da8"), true); Badge.paint(self, c, Vector2(x + 46, 59), 25, tall); text(Vector2(x + 86, 74), c.name, 35, Color.WHITE); right(Vector2(x + w - 18, 74), "%d" % ((strength(c, 1) + strength(c, 2) + strength(c, 3)) / 3), 40, Color.WHITE); box(Rect2(x, 98, w, 34), DEEP); text(Vector2(x + 18, 123), "Starting eleven", 22, CYAN, body); right(Vector2(x + w - 18, 123), "Substitutes", 22, CYAN, body)
		var ph := (bottom - 142.0) - (96.0 if s == 0 else 0.0); var pw := w * 0.63; var p := Rect2(x + 10, 140, pw, ph)
		for i in 10: box(Rect2(p.position + Vector2(0, i * ph / 10.0), Vector2(pw, ph / 10.0)), Color("#2f6b2c") if i % 2 else Color("#3a7a34"))
		var k := Color(1, 1, 1, 0.55); var b := p.grow(-8); draw_rect(b, k, false, 2); var hy := b.get_center().y; draw_line(Vector2(b.position.x, hy), Vector2(b.end.x, hy), k, 2); draw_arc(b.get_center(), ph * 0.09, 0, TAU, 48, k, 2, true)
		for e in [0, 1]: draw_rect(Rect2(b.get_center().x - pw * 0.26, b.position.y if e == 0 else b.end.y - ph * 0.13, pw * 0.52, ph * 0.13), k, false, 2)
		var men := men_of(s); var fs := minf(ph * 0.112, 74.0); var posts: Array = Fixture.FORMS[form_of(s)]
		for i in 11:
			var m: Dictionary = men[i]; var post: String = posts[i][3]; var q := p.position + Vector2((0.5 + posts[i][1] * 1.75) * pw, 14 + (0.15 - posts[i][0] * 0.0 + lerpf(0.0, 0.79, clampf(-posts[i][0] / 0.62, 0.0, 1.0) if i > 0 else 1.0)) * (ph - 62)); if s == 0 and choosing == i: draw_circle(q, fs * 0.62, Color(CYAN, 0.55), true, -1, true)
			if s == 0: zone(Rect2(q - Vector2(48, fs * 0.62), Vector2(96, fs * 1.35)), _swap.bind(i))
			face(m, Rect2(q - Vector2(fs * 0.5, fs * 0.62), Vector2(fs, fs))); var tag := Rect2(q.x - 45, q.y + fs * 0.32, 90, 25); box(tag, Color(0.04, 0.06, 0.1, 0.94)); text(tag.position + Vector2(5, 20), post, 20, TINT[LINES[post]].lightened(0.25)); right(tag.position + Vector2(85, 21), str(roundi(Fixture.suits(m, post))), 23, Color.WHITE)
			var nm: String = (m.name as String).substr((m.name as String).find(" ") + 1); draw_string_outline(bold, Vector2(q.x - 75, tag.end.y + 20), nm, HORIZONTAL_ALIGNMENT_CENTER, 150, 20, 6, Color(0, 0.1, 0, 0.75)); mid(Vector2(q.x - 75, tag.end.y + 20), 150, nm, 20, Color.WHITE)
		text(p.position + Vector2(16, ph - 18), form_of(s), 30, Color.WHITE); var lx := x + pw + 22; var room := w - pw - 34
		for i in mini(12, men.size() - 11):
			var m: Dictionary = men[11 + i]; var y := 146.0 + i * (bottom - 156.0) / 12.0; if i % 2 == 0: box(Rect2(lx - 4, y - 2, room + 6, (bottom - 156.0) / 12.0), ROW)
			if s == 0: zone(Rect2(lx - 4, y - 2, room + 6, (bottom - 156.0) / 12.0), _swap.bind(11 + i))
			if s == 0 and choosing == 11 + i: box(Rect2(lx - 4, y - 2, room + 6, (bottom - 156.0) / 12.0), Color(CYAN, 0.5))
			text(Vector2(lx + 2, y + 34), m.pos, 21, TINT[LINES[m.pos]].darkened(0.12)); text(Vector2(lx + 42, y + 34), (m.name as String).left(1) + ". " + (m.name as String).substr((m.name as String).find(" ") + 1), 21, INK, body, room - 82); right(Vector2(lx + room - 4, y + 35), str(int(m.all)), 25, INK)
		if s == 0:
			var bw := (pw - 8) / 2.0
			for i in 2: var r := Rect2(x + 10 + i * (bw + 8), bottom - 88, bw, 78); pill(r, BLUE if i == 0 else Color.WHITE, 8); icon([1, 4][i], r.position + Vector2(40, 39), 20, Color.WHITE if i == 0 else INK); text(r.position + Vector2(76, 48), [form_of(0), "Best eleven"][i], 25, Color.WHITE if i == 0 else INK); zone(r, _reshape.bind(0) if i == 0 else func() -> void: teams[0] = []; choosing = -1)
	_foot("pick"); var gr: Array = [clubs[pick[0]].ground, clubs[pick[1]].ground, clubs[0].ground, clubs[20].ground, clubs[40].ground, clubs[96].ground]; Fixture.venue = {} if ground_at == 0 else gr[ground_at]; _choice(Vector2(size.x - 64 - 300 - 872, size.y - 76), 336, (gr[ground_at].name as String).left(24), func() -> void: ground_at = (ground_at + 1) % 6); _choice(Vector2(size.x - 64 - 300 - 520, size.y - 76), 240, "Evening" if Fixture.night else "Afternoon", func() -> void: Fixture.night = not Fixture.night); _choice(Vector2(size.x - 64 - 300 - 264, size.y - 76), 248, "%d minutes" % LENGTHS[length], func() -> void: length = (length + 1) % LENGTHS.size()); _go_on("Kick off", play_match.bind(_what))
func _choice(p: Vector2, w: float, t: String, f: Callable) -> void: var r := Rect2(p, Vector2(w, 64)); pill(r, Color(0.33, 0.36, 0.60, 0.98)); mid(Vector2(p.x, p.y + 43), w, t, 28, Color.WHITE); zone(r, f)
func _again() -> void:
	if Fixture.kind == "practice": go("hub"); return
	if Fixture.kind in ["exhibition", "penalty"]: play_match(Fixture.kind)
	else: go("train" if Fixture.kind == "training" else "nations")
