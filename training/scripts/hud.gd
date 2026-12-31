class_name Hud extends Control
## What is on the glass during play, and nothing more: the stick, the keys, the score, a small map, PAUSE.
var main
var keys := {} ## name -> Key
var stick := Stick.new()
var score := Score.new()
var chart := Chart.new()
var pause: Panel
var sums := Panel.new() ## at half and full time
var rate := Label.new()

## The stick stands where it stands. Only the knob moves, and not far.
class Stick extends Control:
	const R := 96.0
	const GO := 50.0 ## how far the knob goes
	var push := Vector2.ZERO:
		set(v):
			if v != push: push = v; queue_redraw()
	var held := false:
		set(v):
			if v != held: held = v; queue_redraw()
	func _draw() -> void:
		draw_texture_rect(Key.art("base"), Rect2(-R, -R, R * 2, R * 2), false, Color(1, 1, 1, 0.62)); var k := push * GO; draw_texture_rect(Key.art("cap"), Rect2(k.x - 54, k.y - 54, 108, 108), false, Color(1.25, 1.25, 1.25, 1.0) if held else Color(1, 1, 1, 0.88))

## One round key: its sign, its word, and how long it has been held.
class Key extends Control:
	const WHICH := ["PASS", "LOB", "SHOOT", "THROUGH"]
	var kind := ""
	var word := "":
		set(v):
			if v != word: word = v; visible = v != "" or kind not in WHICH; queue_redraw()
	var down := false:
		set(v):
			if v != down: down = v; queue_redraw()
	var charge := 0.0:
		set(v):
			if v != charge: charge = v; queue_redraw()
	static var _art := {} ## rendered by art/keys.py
	static func art(n: String) -> Texture2D:
		if not _art.has(n): _art[n] = load("res://assets/ui/%s.png" % n)
		return _art[n]
	func _draw() -> void:
		var c := size / 2.0; var r := size.x / 2.0 * (0.95 if down else 1.0); var f := Ui.font("Bold"); var signed := kind in WHICH
		draw_texture_rect(art(kind if signed else "key"), Rect2(c.x - r, c.y - r, r * 2, r * 2), false, Color(1.35, 1.35, 1.35, 1.0) if down else Color(1, 1, 1, 0.84))
		if charge > 0.0: draw_arc(c, r + 7.0, -PI / 2, -PI / 2 + TAU * charge, 56, Color(1.0, 0.80, 0.18) if charge < 0.85 else Color(1.0, 0.36, 0.25), 7.0, true)
		var h := 20 if signed else 23; var w := f.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, h).x; draw_string(f, Vector2(c.x - w / 2.0, c.y + (r * 0.56 if signed else 8.0)), word, HORIZONTAL_ALIGNMENT_LEFT, -1, h, Color(0.94, 0.96, 1.0))

## The strip in the corner, as on television: clock, colours, names, goals.
class Score extends Control:
	var what := []: ## clock, half, name, name, goals, goals, colour, colour
		set(v):
			if v != what: what = v; queue_redraw()
	static func short(n: String) -> String: return n.replace(" ", "").left(3)
	func _draw() -> void:
		if what.is_empty(): return
		var x := 0.0; for q in [[what[0], 82, Ui.NIGHT, Color.WHITE, 27], ["", 8, what[6], Color.WHITE, 1], [short(what[2]), 66, Ui.TILE, Ui.INK, 28], ["%d - %d" % [what[4], what[5]], 84, Ui.NIGHT, Color.WHITE, 30], [short(what[3]), 66, Ui.TILE, Ui.INK, 28], ["", 8, what[7], Color.WHITE, 1], [what[1], 48, Color(Ui.NIGHT, 0.75), Color(0.85, 0.88, 0.92), 22]]:
			var f := Ui.font("Bold"); draw_rect(Rect2(x, 0, q[1], 42), q[2]); if q[0] != "": draw_string(f, Vector2(x + (q[1] - f.get_string_size(q[0], HORIZONTAL_ALIGNMENT_LEFT, -1, q[4]).x) / 2.0, 31), q[0], HORIZONTAL_ALIGNMENT_LEFT, -1, q[4], q[3])
			x += q[1]

## Where everybody is.
class Chart extends Control:
	const S := 4.4 ## to a metre
	var fives: Fives
	func _draw() -> void:
		var h := Vector2(Fives.L, Fives.B) * S; draw_rect(Rect2(-h, h * 2.0), Color(0.02, 0.03, 0.05, 0.34)); draw_rect(Rect2(-h, h * 2.0), Color(1, 1, 1, 0.38), false, 1.5); draw_line(Vector2(0, -h.y), Vector2(0, h.y), Color(1, 1, 1, 0.3), 1.5)
		if fives.men.is_empty(): return
		for r in fives.men: var p := Vector2(r.position.x, r.position.z) * S; var me: bool = r == fives.who(); draw_circle(p, 5.5, Color(0.25, 0.52, 1.0) if fives.team[r] == 0 else fives.dot, true, -1.0, true); if me: draw_arc(p, 8.0, 0.0, TAU, 20, Color(1, 0.88, 0.25), 2.0, true)
		draw_circle(Vector2(fives.ball.spot.x, fives.ball.spot.z) * S, 3.4, Color.WHITE, true, -1.0, true)

func build(m) -> void:
	main = m; set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE; add_child(stick); add_child(score); add_child(chart); chart.fives = m.fives
	for d: Array in [["SHOOT", Vector2(-462, -276), 128], ["PASS", Vector2(-319, -152), 128], ["LOB", Vector2(-176, -276), 128], ["THROUGH", Vector2(-319, -400), 128], ["SPRINT", Vector2(-160, -136), 112], ["TRICK", Vector2(-462, -136), 112]]:
		var k := Key.new(); k.kind = d[0]; k.word = d[0]; k.size = Vector2(d[2], d[2]); k.set_meta("at", d[1]); k.mouse_filter = MOUSE_FILTER_IGNORE; add_child(k); keys[d[0]] = k; k.set_meta("by", -1)
	pause = Ui.box(self, Rect2(0, 0, 64, 52), Color(0.02, 0.03, 0.05, 0.42), 8); for i in 2: Ui.box(pause, Rect2(22 + 13 * i, 14, 7, 24), Color.WHITE, 2)
	add_child(rate); rate.add_theme_font_override("font", Ui.font()); rate.add_theme_font_size_override("font_size", 20); rate.modulate.a = 0.8; add_child(sums); sums.visible = false; sums.add_theme_stylebox_override("panel", Ui.style(Color(Ui.NIGHT, 0.86), 8)); place_()

func place_() -> void:
	var s := get_viewport().get_visible_rect().size; stick.position = Vector2(206, s.y - 178); score.position = Vector2(44, 26); chart.position = Vector2(s.x / 2.0 - 40.0, s.y - 62); pause.position = Vector2(s.x - 108, 22); rate.position = Vector2(44, 76)
	for k: String in keys: keys[k].position = s + (keys[k].get_meta("at") as Vector2) + Vector2(-20, -12)

func show_() -> void:
	var f: Fives = main.fives; var play: bool = not main.menu.visible; visible = play; if not play: return
	stick.held = main._stick >= 0; stick.push = main._thumb if main._stick >= 0 else Vector2.ZERO; score.visible = f.on; chart.visible = f.on; if f.on: var w := get_viewport().get_visible_rect().size; chart.position = Vector2(w.x / 2.0 - 40.0, w.y - 62) if main.view == 2 else Vector2(w.x - 236, 72); chart.queue_redraw() # from close behind he stands where the map would be
	for k: String in keys: keys[k].down = int(keys[k].get_meta("by")) >= 0; keys[k].charge = main._charge if main._hold == k else 0.0
	if f.on and f.sides: score.what = ["%d:%02d" % [int(f.clock) / 60, int(f.clock) % 60], ["1ST", "2ND"][f.half - 1], f.name_, f.rival.name, f.sides[0].score, f.sides[1].score, Color(0.10, 0.28, 0.85), f.dot]
	var over: bool = f.on and f.phase in ["half", "over", "done"]; if over != sums.visible: sums.visible = over; if over: _sums(f)

func _sums(f: Fives) -> void:
	for c in sums.get_children(): c.queue_free()
	var s := get_viewport().get_visible_rect().size; sums.size = Vector2(560, 250); sums.position = Vector2(s.x / 2.0 - 280.0, 236); Ui.text(sums, f.name_, Rect2(24, 14, 200, 44), 30, Color.WHITE, "Bold"); Ui.text(sums, f.rival.name, Rect2(336, 14, 200, 44), 30, Color.WHITE, "Bold", HORIZONTAL_ALIGNMENT_RIGHT); Ui.text(sums, "%d - %d" % [f.sides[0].score, f.sides[1].score], Rect2(200, 14, 160, 44), 40, Color.WHITE, "Bold", HORIZONTAL_ALIGNMENT_CENTER)
	var y := 78; for q in [["SHOTS", "shots"], ["PASSES", "good"], ["WON BACK", "won"]]: var v: Array = f.stats[q[1]]; Ui.box(sums, Rect2(24, y - 6, 512, 2), Color(1, 1, 1, 0.14), 0); Ui.text(sums, str(v[0]), Rect2(24, y, 80, 44), 28, Color.WHITE); Ui.text(sums, q[0], Rect2(180, y, 200, 44), 24, Color(0.75, 0.8, 0.88), "Medium", HORIZONTAL_ALIGNMENT_CENTER); Ui.text(sums, str(v[1]), Rect2(456, y, 80, 44), 28, Color.WHITE, "SemiBold", HORIZONTAL_ALIGNMENT_RIGHT); y += 54
