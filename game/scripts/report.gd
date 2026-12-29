extends Control
## The sheets shown over the match: the report at half-time and full time, and the team sheet where men are changed.
const Fixture := preload("res://scripts/fixture.gd")
const Badge := preload("res://scripts/badge.gd")
const NAVY := Color("#081733")
const BLUE := Color("#1272f0")
const HEAD := Color("#154a8c")
const DEEP := Color("#2a1d6e")
const CYAN := Color("#2ed3f7")
const SHEET := Color("#eceff2")
const ROW := Color("#dfe3e8")
const INK := Color("#10192b")
var g: Node
var page := ""                 ## "", "report" or "team"
var chosen := -1               ## the man coming off
var asked: Array = []          ## changes waiting for the ball to go out: [slot, bench]
var _zones: Array = []
var _was_paused := false

func _ready() -> void: set_anchors_and_offsets_preset(PRESET_FULL_RECT); process_mode = Node.PROCESS_MODE_ALWAYS; hide()
func open(p: String) -> void: page = p; chosen = -1; visible = p != ""; mouse_filter = Control.MOUSE_FILTER_STOP if visible else Control.MOUSE_FILTER_IGNORE; g.hud.visible = not visible; queue_redraw()
func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		for z: Array in _zones:
			if (z[0] as Rect2).has_point(e.position): (z[1] as Callable).call(); queue_redraw(); return

func box(r: Rect2, c: Color) -> void: draw_rect(r, c)
func text(f: Font, p: Vector2, w: float, t: String, s: int, c := INK, al := HORIZONTAL_ALIGNMENT_LEFT) -> void: draw_string(f, p, t, al, w, s, c)
func pill(r: Rect2, c: Color, t: String, f: Callable) -> void:
	var s := StyleBoxFlat.new(); s.bg_color = c; s.set_corner_radius_all(int(r.size.y * 0.5)); draw_style_box(s, r); text(g.hud.bold, r.position + Vector2(0, r.size.y * 0.5 + 11), r.size.x, t, 32, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER); _zones.append([r.grow(8), f])
func _draw() -> void:
	_zones.clear()
	if page == "report": _report()
	elif page == "team": _team()

func _report() -> void:
	var l: RefCounted = g.log; var w := 1240.0; var x := (size.x - w) * 0.5; var bold: Font = g.hud.bold; var body: Font = g.hud.body
	box(Rect2(Vector2.ZERO, size), Color(NAVY, 0.72)); box(Rect2(x, 60, w, 700), SHEET); box(Rect2(x, 60, w, 190), HEAD); box(Rect2(x, 60, w, 8), CYAN); text(bold, Vector2(x, 108), w, l.pause, 32, CYAN, HORIZONTAL_ALIGNMENT_CENTER)
	for s in 2:
		var c: Dictionary = Fixture.sides[s].club; var left := x + 30 if s == 0 else x + w - 30 - 420; Badge.paint(self, c, Vector2(left + (50 if s == 0 else 370), 160), 44, bold); text(bold, Vector2(left + (120 if s == 0 else 0), 175), 300, c.name, 40, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT if s == 0 else HORIZONTAL_ALIGNMENT_RIGHT)
		var y := 300.0; var al := HORIZONTAL_ALIGNMENT_LEFT if s == 0 else HORIZONTAL_ALIGNMENT_RIGHT; var cx := x + 30 if s == 0 else x + w - 30 - 330
		for q: Array in l.goals:
			if q[0] == s: text(body, Vector2(cx, y), 330, "%s  %s%s" % [Fixture.surname(q[1]), q[2], " (o.g.)" if q[3] else ""], 28, INK, al); y += 34
		for q: Array in l.cards:
			if q[0] == s: box(Rect2(cx if s == 0 else cx + 314, y - 22, 16, 22), Color("#f7c81e") if q[3] == "yellow" else Color("#d8232f")); text(body, Vector2(cx + (26 if s == 0 else -26), y), 330, "%s  %s" % [Fixture.surname(q[1]), q[2]], 26, INK, al); y += 32
		for q: Array in l.changes[s]: text(body, Vector2(cx, y), 330, "%s for %s  %s" % [Fixture.surname(q[1]), Fixture.surname(q[0]), q[2]], 24, Color("#4d5a72"), al); y += 30
	text(bold, Vector2(x, 190), w, "%d - %d" % [g.score[0], g.score[1]], 92, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	if not l.kicks.is_empty(): text(bold, Vector2(x, 232), w, "%d - %d on penalties" % [l.tally(0), l.tally(1)], 28, CYAN, HORIZONTAL_ALIGNMENT_CENTER)
	else: text(body, Vector2(x, 232), w, Fixture.ground().name, 26, Color(SHEET, 0.8), HORIZONTAL_ALIGNMENT_CENTER)
	var rows := [["Possession", l.share(0), l.share(1), "%"], ["Shots", l.n.shots[0], l.n.shots[1], ""], ["On target", l.n.target[0], l.n.target[1], ""], ["Passes", l.n.passes[0], l.n.passes[1], ""], ["Passes completed", roundi(100.0 * l.n.reached[0] / maxf(l.n.passes[0], 1)), roundi(100.0 * l.n.reached[1] / maxf(l.n.passes[1], 1)), "%"], ["Corners", l.n.corners[0], l.n.corners[1], ""], ["Fouls", l.n.fouls[0], l.n.fouls[1], ""], ["Offsides", l.n.offsides[0], l.n.offsides[1], ""]]
	for i in rows.size():
		var y := 262.0 + i * 60; var cw := 480.0; var cx := x + (w - cw) * 0.5; if i % 2 == 0: box(Rect2(cx, y, cw, 60), ROW)
		text(body, Vector2(cx, y + 36), cw, rows[i][0], 27, Color("#4d5a72"), HORIZONTAL_ALIGNMENT_CENTER); text(bold, Vector2(cx + 16, y + 40), 100, str(rows[i][1]) + rows[i][3], 36, INK); text(bold, Vector2(cx + cw - 116, y + 40), 100, str(rows[i][2]) + rows[i][3], 36, INK, HORIZONTAL_ALIGNMENT_RIGHT)
		var sum := maxf(float(rows[i][1]) + float(rows[i][2]), 0.01); var k := float(rows[i][1]) / sum if sum > 0.1 else 0.5; box(Rect2(cx, y + 54, cw * k - 2, 4), g.COLOURS[0]); box(Rect2(cx + cw * k + 2, y + 54, cw * (1.0 - k) - 2, 4), g.COLOURS[1])
	if not l.over and Fixture.human >= 0: pill(Rect2(x, 784, 300, 64), Color("#4b5378"), "Team changes", open.bind("team"))
	pill(Rect2(x + w - 300, 784, 300, 64), BLUE, "Continue", func() -> void: open(""); l.go_on())

func _pick(i: int) -> void:
	if i < 11: chosen = -1 if chosen == i else i; return
	if chosen < 0: return
	if g.log.pause != "" or g.set_piece != "": g.log.change(Fixture.human, chosen, i)
	else: asked = asked.filter(func(q: Array) -> bool: return q[0] != chosen and q[1] != i); asked.append([chosen, i])
	chosen = -1
func _back() -> void:
	if g.log.pause != "": open("report")
	else: open(""); g._pause()

func _team() -> void:
	var l: RefCounted = g.log; var bold: Font = g.hud.bold; var body: Font = g.hud.body; var s := maxi(Fixture.human, 0); var side: Dictionary = Fixture.sides[s]; var men: Array = side.men; var w := 1360.0; var x := (size.x - w) * 0.5; var h := 54.0
	box(Rect2(Vector2.ZERO, size), Color(NAVY, 0.80)); box(Rect2(x, 40, w, 740), SHEET); box(Rect2(x, 40, w, 84), HEAD); Badge.paint(self, side.club, Vector2(x + 52, 80), 28, bold); text(bold, Vector2(x + 96, 94), 600, side.club.name, 38, Color.WHITE)
	text(bold, Vector2(x + w - 620, 94), 600, "%d of %d changes made" % [l.changes[s].size(), l.allowed()], 30, CYAN, HORIZONTAL_ALIGNMENT_RIGHT); box(Rect2(x, 124, w, 38), DEEP); text(body, Vector2(x + 20, 151), 500, "On the pitch: tap the man to come off", 24, CYAN); text(body, Vector2(x + w * 0.5 + 20, 151), 600, "Bench: then the man to come on", 24, CYAN)
	for i in mini(men.size(), 23):
		var bench := i >= 11; var r := Rect2(x + (w * 0.5 if bench else 0.0), 166 + (i - 11 if bench else i) * (h if not bench else 50.0), w * 0.5 - 4, h - 2 if not bench else 48.0); var m: Dictionary = men[i]; var gone: bool = l.off.has(m.name); var wait := asked.any(func(q: Array) -> bool: return q[0 if not bench else 1] == i)
		box(r, BLUE if i == chosen else Color("#bfe3c9") if wait else ROW if i % 2 else SHEET); var ink := Color.WHITE if i == chosen else Color(INK, 0.35) if gone else INK; var y := r.position.y + 37
		text(bold, Vector2(r.position.x + 18, y), 50, Fixture.FORMS[side.form][i][3] if not bench else m.pos, 26, ink); text(bold, Vector2(r.position.x + 74, y), 50, str(int(m.num)), 28, ink, HORIZONTAL_ALIGNMENT_CENTER); text(body, Vector2(r.position.x + 136, y), 330, m.name, 28, ink); text(bold, Vector2(r.end.x - 74, y), 56, str(int(m.all)), 32, ink, HORIZONTAL_ALIGNMENT_RIGHT)
		if not bench: var k: float = g.squad[s * 11 + i].stamina; box(Rect2(r.end.x - 196, y - 14, 110, 8), Color(INK, 0.15)); box(Rect2(r.end.x - 196, y - 14, 110 * k, 8), Color("#2fae57") if k > 0.75 else Color("#e2a21c") if k > 0.55 else Color("#d8432f"))
		elif gone: text(body, Vector2(r.end.x - 190, y), 100, "Off", 24, ink, HORIZONTAL_ALIGNMENT_RIGHT)
		if not gone: _zones.append([r, _pick.bind(i)])
	if not asked.is_empty(): text(body, Vector2(x, 832), 900, "They will come on when the ball is next out of play.", 28, Color.WHITE)
	pill(Rect2(x + w - 260, 796, 260, 64), BLUE, "Done", _back)
