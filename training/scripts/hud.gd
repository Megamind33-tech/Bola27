class_name Hud extends Control
## What is on the glass during play, and nothing more: the stick, the keys, the score, a small map, PAUSE.
var main
var keys := {} ## name -> Key
var stick := Stick.new()
var score := Score.new()
var chart := Chart.new()
var pause: Panel
var sums := Control.new() ## at half and full time
var strip := Control.new() ## who has scored
var toast := Control.new() ## a challenge done
var _toast := 0.0
var _shows = null ## the goal that strip is about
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
	var ours := Color(0.25, 0.52, 1.0)
	func _draw() -> void:
		var h := Vector2(Fives.L, Fives.B) * S; draw_rect(Rect2(-h, h * 2.0), Color(0.02, 0.03, 0.05, 0.34)); draw_rect(Rect2(-h, h * 2.0), Color(1, 1, 1, 0.38), false, 1.5); draw_line(Vector2(0, -h.y), Vector2(0, h.y), Color(1, 1, 1, 0.3), 1.5)
		if fives.men.is_empty(): return
		for r in fives.men: var p := Vector2(r.position.x, r.position.z) * S; var me: bool = r == fives.who(); draw_circle(p, 5.5, ours if fives.team[r] == 0 else fives.dot, true, -1.0, true); if me: draw_arc(p, 8.0, 0.0, TAU, 20, Color(1, 0.88, 0.25), 2.0, true)
		draw_circle(Vector2(fives.ball.spot.x, fives.ball.spot.z) * S, 3.4, Color.WHITE, true, -1.0, true)

func build(m) -> void:
	main = m; set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE; add_child(stick); add_child(score); add_child(chart); chart.fives = m.fives
	for d: Array in [["SHOOT", Vector2(-462, -276), 128], ["PASS", Vector2(-319, -152), 128], ["LOB", Vector2(-176, -276), 128], ["THROUGH", Vector2(-319, -400), 128], ["SPRINT", Vector2(-160, -136), 112], ["TRICK", Vector2(-462, -136), 112]]:
		var k := Key.new(); k.kind = d[0]; k.word = d[0]; k.size = Vector2(d[2], d[2]); k.set_meta("at", d[1]); k.mouse_filter = MOUSE_FILTER_IGNORE; add_child(k); keys[d[0]] = k; k.set_meta("by", -1)
	pause = Ui.box(self, Rect2(0, 0, 64, 52), Color(0.02, 0.03, 0.05, 0.42), 8); for i in 2: Ui.box(pause, Rect2(22 + 13 * i, 14, 7, 24), Color.WHITE, 2)
	add_child(rate); rate.add_theme_font_override("font", Ui.font()); rate.add_theme_font_size_override("font_size", 20); rate.modulate.a = 0.8; add_child(sums); sums.visible = false; add_child(strip); strip.visible = false; add_child(toast); toast.visible = false; for q: Control in [sums, strip, toast]: q.mouse_filter = MOUSE_FILTER_IGNORE
	place_()

func place_() -> void:
	var s := get_viewport().get_visible_rect().size; stick.position = Vector2(206, s.y - 178); score.position = Vector2(44, 26); chart.position = Vector2(s.x / 2.0 - 40.0, s.y - 62); pause.position = Vector2(s.x - 108, 22); rate.position = Vector2(44, 76)
	for k: String in keys: keys[k].position = s + (keys[k].get_meta("at") as Vector2) + Vector2(-20, -12)

func show_() -> void:
	var f: Fives = main.fives; var play: bool = not main.menu.visible; visible = play; if not play: return
	stick.held = main._stick >= 0; stick.push = main._thumb if main._stick >= 0 else Vector2.ZERO; score.visible = f.on; chart.visible = f.on; if f.on: var w := get_viewport().get_visible_rect().size; chart.position = Vector2(w.x / 2.0 - 40.0, w.y - 62) if main.view == 2 else Vector2(w.x - 236, 72); chart.queue_redraw() # from close behind he stands where the map would be
	for k: String in keys: keys[k].down = int(keys[k].get_meta("by")) >= 0; keys[k].charge = main._charge if main._hold == k else 0.0
	if f.on and f.sides: score.what = ["%d:%02d" % [int(f.clock) / 60, int(f.clock) % 60], "GOLD" if f.golden else ["1ST", "2ND"][f.half - 1], f.name_, f.rival.name, f.sides[0].score, f.sides[1].score, Club.bright(main.club.shirt()), f.dot]
	var over: bool = f.on and f.phase in ["half", "over", "done"]
	_toast = maxf(_toast - get_process_delta_time(), 0.0); if _toast <= 0.0 and main.daily.fresh and not again_(): var d: Array = main.daily.fresh.pop_front(); _toast = 3.6; _done(d)
	toast.visible = _toast > 0.0; toast.position.x = 420.0 * (smoothstep(3.3, 3.6, _toast) + smoothstep(0.3, 0.0, _toast)) # in from the side, and out again
	if over != sums.visible:
		sums.visible = over; if over: _sums(f)
	var goal: bool = f.on and f.phase == "goal" and f.hero != null and (f._t > 0.9 or main.replay.on); var again: bool = main.replay.on
	if goal and _shows == null: _shows = f.hero; _goal(f)
	elif not goal: _shows = null
	if strip.visible != goal: strip.visible = goal; strip.modulate.a = 0.0
	if goal: strip.modulate.a = minf(strip.modulate.a + get_process_delta_time() * 5.0, 1.0); strip.get_node("again").visible = again
	var bare: bool = over or again or f.on and f.phase == "goal" # the glass is cleared for the pictures
	stick.visible = not bare; pause.visible = not again and not over; chart.visible = f.on and not bare; for k: String in keys: keys[k].visible = not bare and (keys[k].word != "" or k in ["SPRINT", "TRICK"])
	if over or goal or again: main.word.modulate.a = 0.0 # the picture says it

func again_() -> bool: return main.replay.on
func _done(d: Array) -> void:
	_wipe(toast); var w := get_viewport().get_visible_rect().size.x; var x := w - 400.0; Ui.bar(toast, Rect2(x, 92, 400, 38), Ui.RED, Ui.RED, 14.0); Ui.text(toast, "CHALLENGE DONE", Rect2(x + 30, 92, 260, 38), 24, Color.WHITE, "Bold"); Ui.text(toast, "+%d STAR%s" % [d[1], "" if d[1] == 1 else "S"], Rect2(x + 220, 92, 160, 38), 24, Color.WHITE, "Bold", HORIZONTAL_ALIGNMENT_RIGHT)
	Ui.bar(toast, Rect2(x - 14, 130, 414, 50), Ui.NAVY, Ui.NAVY); Ui.text(toast, d[0], Rect2(x + 10, 130, 380, 50), 24, Color.WHITE)
func _wipe(c: Control) -> void:
	for q in c.get_children(): c.remove_child(q); q.queue_free()

## The strip at the bottom: his picture, his number, how hard he hit it.
func _goal(f: Fives) -> void:
	_wipe(strip); var s := get_viewport().get_visible_rect().size; var x := s.x / 2.0 - 370.0; var y := s.y - 200.0; var h: Runner = f.hero; var t: int = f.team[h]; var shirt: Color = main.club.shirt() if t == 0 else f.rival.shirt; var paint := Club.bright(shirt)
	var tag := Control.new(); tag.name = "again"; tag.mouse_filter = MOUSE_FILTER_IGNORE; strip.add_child(tag); Ui.bar(tag, Rect2(44, 84, 118, 38), Ui.RED, Ui.RED); Ui.text(tag, "REPLAY", Rect2(44, 84, 118, 38), 25, Color.WHITE, "Bold", HORIZONTAL_ALIGNMENT_CENTER); Ui.text(tag, "TOUCH TO GO ON", Rect2(s.x - 344, 40, 300, 34), 22, Color(1, 1, 1, 0.8), "SemiBold", HORIZONTAL_ALIGNMENT_RIGHT)
	var pic := Ui.bar(strip, Rect2(x, y - 34, 170, 184), paint.darkened(0.1), paint.darkened(0.55)); pic.clip_contents = true; Ui.portrait(pic, h.face, Vector2(-8, 4), 206, shirt)
	Ui.bar(strip, Rect2(x + 170, y, 570, 86), Ui.GOLD, Color(1.0, 0.68, 0.0), 0.0, 26.0); Ui.text(strip, "GOAL!", Rect2(x + 194, y, 190, 86), 62, Ui.NAVY, "Bold")
	Ui.text(strip, "%d  %s" % [h.number, Club.called(h.face) if t == 0 else str(f.rival.name)], Rect2(x + 372, y + 6, 330, 80), 36, Ui.NAVY, "Bold"); Ui.bar(strip, Rect2(x + 170, y + 86, 540, 64), Color(Ui.NAVY, 0.95), Color(Ui.NAVY, 0.95), 0.0, 20.0)
	Ui.text(strip, "%d:%02d     %d - %d     SHOT %d KM/H" % [int(f.clock) / 60, int(f.clock) % 60, f.sides[0].score, f.sides[1].score, roundi(f.fast * 3.6)], Rect2(x + 194, y + 86, 500, 64), 29, Color.WHITE)

func _sums(f: Fives) -> void:
	_wipe(sums); var s := get_viewport().get_visible_rect().size; Ui.shade(sums, Rect2(Vector2.ZERO, s), Color(Ui.NAVY, 0.55), Color(Ui.NAVY, 0.65)); var x := s.x / 2.0 - 500.0; var y := 110.0; var a: Color = main.club.shirt(); var b: Color = f.rival.shirt; var pa := Club.bright(a); var pb := Club.bright(b)
	Ui.bar(sums, Rect2(x, y, 1000, 500), Color(Ui.NAVY, 0.96), Color(Ui.NAVY, 0.96)); Ui.bar(sums, Rect2(x, y, 380, 150), pa.darkened(0.25), Ui.NAVY); Ui.bar(sums, Rect2(x + 620, y, 380, 150), Ui.NAVY, pb.darkened(0.25))
	for q in [[f.sides[0], a, x + 4.0], [f.sides[1], b, x + 818.0]]: var hold := Control.new(); hold.clip_contents = true; hold.position = Vector2(q[2], y - 44); hold.size = Vector2(178, 194); hold.mouse_filter = MOUSE_FILTER_IGNORE; sums.add_child(hold); Ui.portrait(hold, q[0].men[3].face, Vector2.ZERO, 200, q[1])
	Ui.text(sums, "HALF TIME" if f.phase == "half" else "FULL TIME", Rect2(x + 350, y + 14, 300, 34), 27, Ui.GOLD, "Bold", HORIZONTAL_ALIGNMENT_CENTER); Ui.text(sums, "%d - %d" % [f.sides[0].score, f.sides[1].score], Rect2(x + 350, y + 44, 300, 96), 84, Color.WHITE, "Bold", HORIZONTAL_ALIGNMENT_CENTER)
	Ui.text(sums, f.name_, Rect2(x + 186, y + 66, 220, 60), 38, Color.WHITE, "Bold"); Ui.text(sums, f.rival.name, Rect2(x + 594, y + 66, 220, 60), 38 if str(f.rival.name).length() < 12 else 30, Color.WHITE, "Bold", HORIZONTAL_ALIGNMENT_RIGHT)
	var had: Array = f.stats.had; var all := maxf(had[0] + had[1], 1.0); var mine := roundi(had[0] / all * 100.0); var rows := [["POSSESSION", mine, 100 - mine, "%"], ["SHOTS", f.stats.shots[0], f.stats.shots[1], ""], ["PASSES", f.stats.good[0], f.stats.good[1], ""], ["WON BACK", f.stats.won[0], f.stats.won[1], ""], ["SAVES", f.stats.saves[0], f.stats.saves[1], ""]]
	y += 172
	for q in rows:
		var sum := maxf(q[1] + q[2], 1.0); Ui.text(sums, str(q[1]) + q[3], Rect2(x + 34, y, 90, 56), 34, Color.WHITE, "Bold", HORIZONTAL_ALIGNMENT_CENTER); Ui.text(sums, str(q[2]) + q[3], Rect2(x + 876, y, 90, 56), 34, Color.WHITE, "Bold", HORIZONTAL_ALIGNMENT_CENTER); Ui.text(sums, q[0], Rect2(x + 400, y, 200, 56), 26, Color(0.77, 0.82, 0.92), "SemiBold", HORIZONTAL_ALIGNMENT_CENTER)
		for k in 2: var w: float = 260.0 * q[1 + k] / sum; Ui.box(sums, Rect2(x + (136 if k == 0 else 604), y + 22, 260, 12), Color(1, 1, 1, 0.11), 0); if w > 1.0: Ui.box(sums, Rect2(x + 396 - w if k == 0 else x + 604, y + 22, w, 12), (pa if k == 0 else pb).lightened(0.2), 0)
		y += 62
	if f.phase != "half" and main.club.learnt: # who has got better
		Ui.bar(sums, Rect2(x, 610, 1000, 58), Ui.GOLD, Color(1.0, 0.68, 0.0)); Ui.text(sums, "      ".join(main.club.learnt.slice(0, 3).map(func(q): return "%s  %s +%d" % [Club.called(q[0]), Club.thing(q[0], q[1]), q[2]])), Rect2(x + 20, 610, 960, 58), 28, Ui.NAVY, "Bold", HORIZONTAL_ALIGNMENT_CENTER)
