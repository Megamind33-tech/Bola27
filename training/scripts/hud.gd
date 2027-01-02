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
var bench := Control.new() ## the manager's orders
var quick := 1.0 ## he may let the match run faster
var _bench := {} ## what -> [box, label]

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
	var hot := false: ## SHOOT with the thumb slid up: a power shot
		set(v):
			if v != hot: hot = v; queue_redraw()
	var part := -1.0: ## how near he is to his special shot, 1 = it is his; -1 = nobody counts
		set(v):
			if v != part: part = v; queue_redraw()
	var beat := 0.0 ## and then it glows
	static var _art := {} ## rendered by art/keys.py
	static func art(n: String) -> Texture2D:
		if not _art.has(n): _art[n] = Pic.of("res://assets/ui/%s.png" % n)
		return _art[n]
	func _draw() -> void:
		var c := size / 2.0; var r := size.x / 2.0 * (0.95 if down else 1.0); var f := Ui.font("Bold"); var signed := kind in WHICH
		draw_texture_rect(art(kind if signed else "key"), Rect2(c.x - r, c.y - r, r * 2, r * 2), false, Color(1.9, 0.75, 0.55, 1.0) if hot else Color(1.35, 1.35, 1.35, 1.0) if down else Color(1, 1, 1, 0.84))
		if part >= 0.0 and charge <= 0.0: # six pieces round the key, one for a pass that arrives, two for a man beaten
			var gold := Color(1.0, 0.80, 0.18); var full := part >= 0.999
			if full: draw_arc(c, r + 8.0, 0.0, TAU, 56, Color(gold, 0.55 + 0.45 * sin(beat * 7.0)), 8.0, true); draw_circle(c, r + 15.0, Color(gold, 0.10 + 0.07 * sin(beat * 7.0)))
			else: for i in 6: var from := -PI / 2 + TAU * i / 6.0 + 0.05; var long := TAU / 6.0 - 0.10; draw_arc(c, r + 7.0, from, from + long, 10, Color(0.02, 0.03, 0.05, 0.45), 6.0, true); var in_ := clampf(part * 6.0 - i, 0.0, 1.0); if in_ > 0.02: draw_arc(c, r + 7.0, from, from + long * in_, 10, gold, 6.0, true)
		if charge > 0.0: draw_arc(c, r + 7.0, -PI / 2, -PI / 2 + TAU * charge, 56, Color(1.0, 0.36, 0.25) if hot or charge >= 0.85 else Color(1.0, 0.80, 0.18), 7.0, true)
		if kind == "SHOOT" and word == "SHOOT" and not hot: for q in [-1.0, 1.0]: draw_line(Vector2(c.x + 9.0 * q, c.y - r * 0.63), Vector2(c.x, c.y - r * 0.63 - 8.0), Color(1, 1, 1, 0.9 if down else 0.45), 3.0, true) # slide up for more
		var say := "POWER" if hot else word; var h := 20 if signed else 23; var w := f.get_string_size(say, HORIZONTAL_ALIGNMENT_LEFT, -1, h).x; draw_string(f, Vector2(c.x - w / 2.0, c.y + (r * 0.56 if signed else 8.0)), say, HORIZONTAL_ALIGNMENT_LEFT, -1, h, Color(0.94, 0.96, 1.0))

## The strip in the corner, as on television: clock, colours, names, goals.
class Score extends Control:
	var what := []: ## clock, half, name, name, goals, goals, colour, colour
		set(v):
			if v != what: what = v; queue_redraw()
	static func short(n: String) -> String:
		for k in Nations.ALL: if Nations.ALL[k][0] == n: return Nations.ALL[k][1]
		return n.replace(" ", "").left(3)
	var flags := ["", ""] ## of countries
	var crests := [{}, {}] ## of clubs
	var _crest := []
	func wear() -> void:
		for e in _crest: remove_child(e); e.queue_free()
		_crest = []; var x := 90.0
		for i in 2: if flags[i] == "" and crests[i]: _crest.append(Emblem.put(self, crests[i], Vector2(x + (6 if i == 0 else 66 + 42 + 84 + 66), 3), 36.0))
	var fouls := [] ## by the laws of futsal: how many each has
	var lit := 9.0 ## seconds since the last goal
	var by := 0 ## and whose it was
	var _had := [0, 0]
	func _process(dt: float) -> void:
		if what.is_empty(): return
		if what[4] + what[5] > _had[0] + _had[1]: lit = 0.0; by = 0 if what[4] > _had[0] else 1
		if [what[4], what[5]] != _had: _had = [what[4], what[5]]; queue_redraw()
		if lit < 2.6: lit += dt; queue_redraw()
	func _draw() -> void:
		if what.is_empty(): return
		var x := 0.0; var f := Ui.font("Bold")
		for q in [[what[0], 82, Ui.NIGHT, Color.WHITE, 27], ["", 8, what[6], Color.WHITE, 1], [short(what[2]), 66, Ui.TILE, Ui.INK, 28, 0], ["%d - %d" % [what[4], what[5]], 84, Ui.NIGHT, Color.WHITE, 30], [short(what[3]), 66, Ui.TILE, Ui.INK, 28, 1], ["", 8, what[7], Color.WHITE, 1], [what[1], 48, Color(Ui.NIGHT, 0.75), Color(0.85, 0.88, 0.92), 22]]:
			var side: int = q[5] if q.size() > 5 else -1; var pic: String = flags[side] if side >= 0 else ""; var sign: bool = side >= 0 and (pic != "" or crests[side]); var w: float = q[1] + (42.0 if sign else 0.0); draw_rect(Rect2(x, 0, w, 42), q[2]); var from := x
			if pic: draw_texture_rect(Nations.flag(pic), Rect2(x + 9 if side == 0 else x + w - 45, 8, 36, 26), false)
			if sign and side == 0: from = x + 42.0
			if q[0] != "": draw_string(f, Vector2(from + (q[1] - f.get_string_size(q[0], HORIZONTAL_ALIGNMENT_LEFT, -1, q[4]).x) / 2.0, 31), q[0], HORIZONTAL_ALIGNMENT_LEFT, -1, q[4], q[3])
			if q[1] == 84 and lit < 2.6: # the score lights up in the colour of who has scored, and the new number rolls in
				var u := Tv.ease_(lit / 0.35) * Tv.ease_((2.6 - lit) / 0.4); draw_rect(Rect2(x, 42 * (1.0 - u), w, 42 * u), what[6 + by]); var n := "%d - %d" % [what[4], what[5]]; draw_string(f, Vector2(x + (w - f.get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x) / 2.0, 31), n, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color.WHITE)
			if side >= 0 and fouls: for i in Futsal.FREE: draw_rect(Rect2(x + w / 2.0 - 31.0 + 21.0 * i, 47, 19, 6), Color(1.0, 0.36, 0.25) if fouls[side] >= Futsal.FREE else Ui.GOLD if i < fouls[side] else Color(0.02, 0.03, 0.05, 0.55)) # full: the next one is a kick at goal
			x += w

## Where everybody is.
class Chart extends Control:
	const S := 3.55 ## to a metre
	var fives: Fives
	var ours := Color(0.25, 0.52, 1.0)
	func _draw() -> void:
		var h := Vector2(Fives.L, Fives.B) * S; draw_rect(Rect2(-h, h * 2.0), Color(0.02, 0.03, 0.05, 0.34)); draw_rect(Rect2(-h, h * 2.0), Color(1, 1, 1, 0.38), false, 1.5); draw_line(Vector2(0, -h.y), Vector2(0, h.y), Color(1, 1, 1, 0.3), 1.5)
		if fives.men.is_empty(): return
		for r in fives.men: var p := Vector2(r.position.x, r.position.z) * S; var me: bool = r == fives.who(); draw_circle(p, 5.5, Club.bright(fives.shirt()) if fives.team[r] == 0 and Club._off(fives.shirt(), Kit.INKS[0]) > 0.15 else ours if fives.team[r] == 0 else fives.dot, true, -1.0, true); if me: draw_arc(p, 8.0, 0.0, TAU, 20, Color(1, 0.88, 0.25), 2.0, true)
		draw_circle(Vector2(fives.ball.spot.x, fives.ball.spot.z) * S, 3.4, Color.WHITE, true, -1.0, true)
		var d: float = fives.sides[0].dir; var run := fmod(Time.get_ticks_msec() / 260.0, 4.0) # which way we play
		for i in 3: var x := d * (h.x + 9.0 + 9.0 * i); draw_polyline([Vector2(x - d * 3.5, -7), Vector2(x + d * 3.5, 0), Vector2(x - d * 3.5, 7)], Color(Ui.GOLD, 1.0 if int(run) == i else 0.45), 3.0, true)

## Who is under the thumb, and how much breath he has left.
class Plate extends Control:
	var what := []: ## number, name, breath 0..1, what is wrong with him
		set(v):
			if v != what: what = v; queue_redraw()
	var ink := Color(0.25, 0.52, 1.0)
	func _draw() -> void:
		if what.is_empty(): return
		var f := Ui.font("Bold"); var w := 232.0; draw_rect(Rect2(0, 0, w, 38), Color(Ui.NIGHT, 0.80)); draw_rect(Rect2(0, 0, 44, 38), ink.darkened(0.25)); var n := str(what[0]); draw_string(f, Vector2(22 - f.get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, 25).x / 2.0, 28), n, HORIZONTAL_ALIGNMENT_LEFT, -1, 25, Color.WHITE)
		draw_string(f, Vector2(54, 23), what[1], HORIZONTAL_ALIGNMENT_LEFT, 120, 23, Color.WHITE); if what[3]: draw_string(f, Vector2(w - 62, 22), what[3], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1.0, 0.45, 0.35))
		draw_rect(Rect2(54, 29, w - 64, 4), Color(1, 1, 1, 0.20)); var v: float = what[2]; draw_rect(Rect2(54, 29, (w - 64) * v, 4), Color(0.16, 0.80, 0.45) if v > 0.6 else Ui.GOLD if v > 0.35 else Color(1.0, 0.36, 0.25))

func build(m) -> void:
	main = m; set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE; add_child(stick); add_child(score); add_child(chart); add_child(plate); plate.mouse_filter = MOUSE_FILTER_IGNORE; add_child(special); special.mouse_filter = MOUSE_FILTER_IGNORE; chart.fives = m.fives
	for d: Array in [["SHOOT", Vector2(-420, -262), 124], ["PASS", Vector2(-288, -142), 124], ["LOB", Vector2(-156, -262), 124], ["THROUGH", Vector2(-288, -376), 124], ["SPRINT", Vector2(-142, -126), 108], ["TRICK", Vector2(-424, -126), 108]]:
		var k := Key.new(); k.kind = d[0]; k.word = d[0]; k.size = Vector2(d[2], d[2]); k.set_meta("at", d[1]); k.mouse_filter = MOUSE_FILTER_IGNORE; add_child(k); keys[d[0]] = k; k.set_meta("by", -1)
	pause = Ui.box(self, Rect2(0, 0, 64, 52), Color(0.02, 0.03, 0.05, 0.42), 8); for i in 2: Ui.box(pause, Rect2(22 + 13 * i, 14, 7, 24), Color.WHITE, 2)
	add_child(rate); rate.add_theme_font_override("font", Ui.font()); rate.add_theme_font_size_override("font_size", 20); rate.modulate.a = 0.8; add_child(sums); sums.visible = false; add_child(strip); strip.visible = false; add_child(toast); toast.visible = false; for q: Control in [sums, strip, toast]: q.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(booked); booked.visible = false; booked.mouse_filter = MOUSE_FILTER_IGNORE; add_child(bench); bench.visible = false; bench.mouse_filter = MOUSE_FILTER_IGNORE
	special.size = Vector2(268, 34); special.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; special.add_theme_font_override("font", Ui.font("Bold")); special.add_theme_font_size_override("font_size", 24); special.add_theme_color_override("font_color", Ui.GOLD); special.add_theme_color_override("font_outline_color", Color(0.02, 0.03, 0.05, 0.85)); special.add_theme_constant_override("outline_size", 8)
	place_()

func place_() -> void:
	var s := get_viewport().get_visible_rect().size; stick.position = Vector2(206, s.y - 178); score.position = Vector2(44, 26); chart.position = Vector2(s.x / 2.0 - 40.0, s.y - 62); pause.position = Vector2(s.x - 108, 22); rate.position = Vector2(44, 76); plate.position = Vector2(44, s.y - 50); special.position = s + Vector2(-420 - 20 - 148, -262 - 12 - 44)
	for k: String in keys: keys[k].position = s + (keys[k].get_meta("at") as Vector2) + Vector2(-20, -12)

func show_() -> void:
	var f: Fives = main.fives; var play: bool = (not main.menu.visible or main.menu.page == "ended") and not main.show_.on and not main.lift.on; visible = play; if not play: return # the television has its own letters
	if bench.visible and Engine.get_process_frames() % 30 == 0: _tired()
	stick.held = main._stick >= 0; stick.push = main._thumb if main._stick >= 0 else Vector2.ZERO; score.visible = f.on; chart.visible = f.on; if f.on: var w := get_viewport().get_visible_rect().size; chart.position = Vector2(w.x / 2.0 - 40.0, w.y - 62) if main.view == 2 else Vector2(w.x - 236, 72); chart.queue_redraw() # from close behind he stands where the map would be
	for k: String in keys: keys[k].down = int(keys[k].get_meta("by")) >= 0; keys[k].charge = main._charge if main._hold == k else 0.0; keys[k].hot = k == "SHOOT" and main._hold == k and main.blast
	if f.on and f.sides: score.what = ["%d:%02d" % [int(f.clock) / 60, int(f.clock) % 60], "GOLD" if f.golden else ["1ST", "2ND"][f.half - 1], Names.said(f.name_), Names.said(f.rival.name), f.sides[0].score, f.sides[1].score, Club.bright(f.shirt()), f.dot]; var fl := [f.land(), str(f.rival.get("nation", ""))]; var cr := [{} if fl[0] else f.kit().emblem, {} if fl[1] else Kit.side(f.rival).emblem]; var fo: Array = f.laws.fouls.duplicate() if f.laws and not f.laws.street else []; if fl != score.flags or fo != score.fouls or cr != score.crests: score.flags = fl; score.fouls = fo; score.crests = cr; score.wear(); score.queue_redraw()
	var over: bool = f.on and f.phase in ["half", "over", "done"]
	_toast = maxf(_toast - get_process_delta_time(), 0.0); if _toast <= 0.0 and main.daily.fresh and not again_(): var d: Array = main.daily.fresh.pop_front(); _toast = 3.6; _done(d)
	toast.visible = _toast > 0.0; toast.position.x = 420.0 * (smoothstep(3.3, 3.6, _toast) + smoothstep(0.3, 0.0, _toast)) # in from the side, and out again
	toast.position.y = -90.0 if over else 0.0 # above the card
	if over != sums.visible:
		sums.visible = over; if over: _bars = []; _sums(f); _came = 0.0
	if over: _came += minf(get_process_delta_time(), 0.05); if _came < 2.5: _grow()
	var goal: bool = f.on and f.phase == "goal" and f.hero != null and (f._t > 0.9 or main.replay.on); var again: bool = main.replay.on
	if goal and _shows == null: _shows = f.hero; _goal(f)
	elif not goal: _shows = null
	if strip.visible != goal: strip.visible = goal; _came = 0.0
	if goal: _came += minf(get_process_delta_time(), 0.05); _slide(); strip.get_node("again").visible = again
	_aids(f)
	var bare: bool = over or again or f.on and (f.phase in ["goal", "intro"] or f.laws and f.laws.taker and f.cut_ < Fives.CUT) # the glass is cleared for the pictures
	score.visible = f.on and f.phase != "intro"; stick.visible = not bare; pause.visible = not again and not over and not (f.on and f.phase == "intro"); chart.visible = f.on and not bare; plate.visible = plate.visible and not bare; special.visible = special.visible and not bare; for k: String in keys: keys[k].visible = not bare and (keys[k].word != "" or k in ["SPRINT", "TRICK"])
	if f.on and not bare: _clears(f)
	if f.on and f.watched:
		stick.visible = false; for k: String in keys: keys[k].visible = false
		chart.position = Vector2(get_viewport().get_visible_rect().size.x - 150.0, 150.0)
	if bench.visible != (f.on and f.watched and f.contest is Manager and not bare): bench.visible = f.on and f.watched and f.contest is Manager and not bare; if bench.visible: _orders()
	var bk: Array = (f.laws.shown if f.laws and not f.laws.street else f.fit.shown) if f.on else []; var see: bool = not bk.is_empty() and bk[2] < 3.4 and not over and not goal and not again
	if see and _booked != bk[0]: _booked = bk[0]; _card(f, bk)
	elif not see: _booked = null
	booked.visible = see; if see: booked.position.x = -760.0 * (1.0 - Tv.ease_((bk[2] - 0.35) / 0.4)) - 760.0 * Tv.ease_((bk[2] - 3.0) / 0.4)
	if over or goal or again: main.word.modulate.a = 0.0 # the picture says it

## A man or the ball behind a key: it goes thin, so that he is seen through it.
func _clears(f: Fives) -> void:
	var at := PackedVector2Array(); var cam: Camera3D = main.cam; var dt := minf(get_process_delta_time(), 0.05)
	for s in f.sides: for r in s.men:
		if not cam.is_position_behind(r.position): for h: float in [0.2, 0.9, 1.6]: at.append(cam.unproject_position(r.position + Vector3(0, h, 0)))
	if not cam.is_position_behind(f.ball.position): at.append(cam.unproject_position(f.ball.position))
	for k: String in keys:
		var c: Control = keys[k]; if not c.visible: continue
		var mid := c.position + c.size / 2.0; var near := 999.0
		for p in at: near = minf(near, p.distance_to(mid))
		c.modulate.a = move_toward(c.modulate.a, 0.32 if near < c.size.x * 0.5 + 8.0 and not keys[k].down else 1.0, dt * 5.0)

## His name and his breath, and how near his special shot is.
var plate := Plate.new()
var special := Label.new()
func _aids(f: Fives) -> void:
	var k = keys["SHOOT"]; var r: Runner = main.man if f.on and f.led() and not f.watched and main.man in f.team and f.team[main.man] == 0 else null; plate.visible = r != null; special.visible = false; k.part = -1.0; if r == null: return
	plate.ink = Club.bright(f.shirt()); plate.what = [r.number, Names.said(f.named(r)), snappedf(r.able.wind, 0.02), "HURT" if r.able.hurt > 0.0 else ""]
	k.part = snappedf(f.flair.has[0] / Flair.NEED, 0.02); var ready: bool = f.flair.ready(0) and r.able.shot != "" and k.word == "SHOOT"
	if f.flair.full(0): k.beat += get_process_delta_time(); k.queue_redraw()
	if ready: special.visible = true; special.text = Trait.SHOTS[r.able.shot][0]
## What the man at the line can say, all in one row: a touch on one of them changes it at once.
func _orders() -> void:
	_wipe(bench); _bench = {}; var s := get_viewport().get_visible_rect().size; var u: Manager = main.manager; var w := (s.x - 88.0 - 5 * 8.0) / 6.0; var i := 0
	for q in [["style", "HOW WE PLAY"], ["press", "WITHOUT THE BALL"], ["ball", "PASSING"], ["men", "SUBSTITUTION"], ["eye", "CAMERA"], ["quick", "SPEED"]]:
		var p := Ui.box(bench, Rect2(44 + (w + 8.0) * i, s.y - 96, w, 76), Color(Ui.NIGHT, 0.86), 3); Ui.box(p, Rect2(0, 0, 5, 76), Ui.GOLD if i < 3 else Color(1, 1, 1, 0.35), 0); Ui.text(p, q[1], Rect2(20, 6, w - 24, 26), 18, Ui.DIM, "SemiBold")
		var t: String = Manager.ORDERS[q[0]][u.plan[q[0]]] if i < 3 else {"men": "CHANGE A MAN", "eye": "CLOSE" if main.eye == 7 else "SIDE", "quick": "X %d" % int(quick)}[q[0]]; Ui.text(p, t, Rect2(20, 30, w - 24, 40), 29, Color.WHITE, "Bold"); _bench[q[0]] = p; i += 1
	for n in 4: # how fresh they are
		var q := u.of(u.plays[n]); var p := Ui.box(bench, Rect2(44, 92 + 34 * n, 196, 30), Color(Ui.NIGHT, 0.72), 2); Ui.text(p, q.name, Rect2(10, 0, 120, 30), 19, Color.WHITE, "SemiBold"); Ui.box(p, Rect2(126, 12, 60, 6), Color(1, 1, 1, 0.16), 0); p.set_meta("bar", Ui.box(p, Rect2(126, 12, 60 * q.fresh, 6), Ui.GREEN, 0)); _bench["man%d" % n] = p
	_tired()
func _tired() -> void:
	for n in 4: var v: float = main.manager.of(main.manager.plays[n]).fresh; var b: Panel = _bench["man%d" % n].get_meta("bar"); b.size.x = 60 * v; b.self_modulate = Color(1, 1, 1) if v > 0.6 else Color(2.2, 1.3, 0.4) if v > 0.35 else Color(2.6, 0.55, 0.5)
func bench_touch(p: Vector2) -> bool:
	if not bench.visible: return false
	for k: String in _bench:
		if k.begins_with("man") or not (_bench[k] as Control).get_global_rect().grow(4).has_point(p): continue
		var u: Manager = main.manager
		if k in Manager.ORDERS: u.plan[k] = (int(u.plan[k]) + 1) % 3; main.say("%s" % Manager.ORDERS[k][u.plan[k]])
		elif k == "quick": quick = {1.0: 2.0, 2.0: 4.0, 4.0: 1.0}[quick]
		elif k == "eye": main.look_from(2 if main.eye == 7 else 7)
		_orders(); if k == "men": main.menu.open("bench")
		return true
	return false

var _came := 0.0 ## how long the strip or the card has been there
func _slide() -> void: # its pieces run in from the left, one behind the other
	var i := 0
	for c: Control in strip.get_children():
		if c.name == "again": continue
		if not c.has_meta("x"): c.set_meta("x", c.position.x)
		var u := Tv.ease_((_came - 0.05 * i) / 0.42); c.position.x = float(c.get_meta("x")) - (1.0 - u) * 1000.0; c.modulate.a = u; i += 1
var _bars := [] ## of the card: [bar, how long, does it grow to the left, where it ends, when]
func _grow() -> void:
	sums.modulate.a = Tv.ease_(_came / 0.3); sums.position.y = -60.0 * (1.0 - Tv.ease_(_came / 0.45))
	for q in _bars: var w: float = q[1] * Tv.ease_((_came - float(q[4])) / 0.7); (q[0] as Control).size.x = maxf(w, 0.0); if q[2]: (q[0] as Control).position.x = q[3] - w
func again_() -> bool: return main.replay.on
func _done(d: Array) -> void:
	_wipe(toast); var w := get_viewport().get_visible_rect().size.x; var x := w - 400.0; Ui.bar(toast, Rect2(x, 92, 400, 38), Ui.RED, Ui.RED, 14.0); Ui.text(toast, "CHALLENGE DONE", Rect2(x + 30, 92, 260, 38), 24, Color.WHITE, "Bold"); Ui.text(toast, "+%d STAR%s" % [d[1], "" if d[1] == 1 else "S"], Rect2(x + 220, 92, 160, 38), 24, Color.WHITE, "Bold", HORIZONTAL_ALIGNMENT_RIGHT)
	Ui.bar(toast, Rect2(x - 14, 130, 414, 50), Ui.NAVY, Ui.NAVY); Ui.text(toast, d[0], Rect2(x + 10, 130, 380, 50), 24, Color.WHITE)
func _wipe(c: Control) -> void:
	for q in c.get_children(): c.remove_child(q); q.queue_free()

## A card: who gets it, for how long his side is a man short.
var booked := Control.new()
var _booked = null
func _card(f: Fives, q: Array) -> void:
	_wipe(booked); var r: Runner = q[0]; var t: int = f.team[r]; var red: bool = q[1] == "RED"; var ink := Color(0.90, 0.10, 0.12) if red else Color(1.0, 0.83, 0.05); var y := 150.0; var paint := Club.bright(f.shirt() if t == 0 else f.rival.shirt)
	var pic := Ui.bar(booked, Rect2(44, y, 120, 128), paint.darkened(0.1), paint.darkened(0.55)); pic.clip_contents = true; Ui.portrait(pic, r.face, Vector2(-4, 4), 142, f.kit() if t == 0 else Kit.side(f.rival))
	Ui.bar(booked, Rect2(164, y, 440, 72), Ui.NAVY, Color(Ui.NAVY, 0.94), 0.0, 20.0); Ui.text(booked, "%d  %s" % [r.number, f.named(r)], Rect2(256, y, 330, 72), 38, Color.WHITE, "Bold"); var c := Ui.box(booked, Rect2(190, y + 9, 38, 54), ink, 5); c.rotation = 0.12
	Ui.bar(booked, Rect2(164, y + 72, 420, 56), ink, ink, 0.0, 16.0); Ui.text(booked, ("SENT OFF  ·  A MAN SHORT" if f.laws else "SENT OFF") if red else "YELLOW CARD", Rect2(190, y + 72, 380, 56), 27, Color.WHITE if red else Ui.NAVY, "Bold")

## The strip at the bottom: his picture, his number, how hard he hit it.
func _goal(f: Fives) -> void:
	_wipe(strip); var s := get_viewport().get_visible_rect().size; var x := s.x / 2.0 - 370.0; var y := s.y - 200.0; var h: Dictionary = f.tale.last(); var t: int = 1 - h.side if h.own else h.side; var shirt: Color = f.shirt() if t == 0 else f.rival.shirt; var paint := Club.bright(shirt)
	var tag := Control.new(); tag.name = "again"; tag.mouse_filter = MOUSE_FILTER_IGNORE; strip.add_child(tag); Ui.bar(tag, Rect2(44, 84, 118, 38), Ui.RED, Ui.RED); Ui.text(tag, "REPLAY", Rect2(44, 84, 118, 38), 25, Color.WHITE, "Bold", HORIZONTAL_ALIGNMENT_CENTER); Ui.text(tag, "TOUCH TO GO ON", Rect2(s.x - 344, 40, 300, 34), 22, Color(1, 1, 1, 0.8), "SemiBold", HORIZONTAL_ALIGNMENT_RIGHT)
	var pic := Ui.bar(strip, Rect2(x, y - 34, 170, 184), paint.darkened(0.1), paint.darkened(0.55)); pic.clip_contents = true; Ui.portrait(pic, h.face, Vector2(-8, 4), 206, f.kit() if t == 0 else Kit.side(f.rival))
	var g: Dictionary = f.tale.last(); var word := Tale.title(g); var who: String = "%d  %s" % [g.number, g.name]; var wide := _wide(word, 62) + 44.0; var long := maxf(570.0, 24 + wide + _wide(who, 38) + 60); var by: Dictionary = g.by
	Ui.bar(strip, Rect2(x + 170, y, long, 86), Ui.GOLD, Color(1.0, 0.68, 0.0), 0.0, 26.0); Ui.text(strip, word, Rect2(x + 194, y, wide, 86), 62, Ui.NAVY, "Bold"); Ui.text(strip, who, Rect2(x + 194 + wide, y + 6, long, 80), 38, Ui.NAVY, "Bold")
	var had := _had(f, g); var line := "     ".join([Tale.at_(g.clock), "%d - %d" % [g.a, g.b]] + ([] if g.own else ["%d KM/H" % g.kmh, "%d M" % roundi(g.far)]) + ([had] if had else [])); Ui.bar(strip, Rect2(x + 170, y + 86, maxf(long - 30, _wide(line, 29) + 60), 64), Color(Ui.NAVY, 0.95), Color(Ui.NAVY, 0.95), 0.0, 20.0); Ui.text(strip, line, Rect2(x + 194, y + 86, 900, 64), 29, Color.WHITE)
	if by: # who set it up, in a strip of its own above
		Ui.bar(strip, Rect2(x + 170, y - 50, _wide("%d  %s" % [by.number, by.name], 30) + 150.0, 50), Color.WHITE, Color(0.90, 0.92, 0.95), 0.0, 16.0); Ui.text(strip, "ASSIST", Rect2(x + 194, y - 50, 100, 50), 27, Ui.RED, "Bold"); Ui.text(strip, "%d  %s" % [by.number, by.name], Rect2(x + 288, y - 50, 400, 50), 30, Ui.NAVY, "Bold")
static func _wide(t: String, high: int) -> float: return Ui.font("Bold").get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, high).x
## How many he has in the whole season, if anybody counts them.
func _had(f: Fives, g: Dictionary) -> String:
	if g.own or g.side != 0: return ""
	var n := 0
	if f.solo() and g.face == f.contest.face: n = f.contest.now.goals + g.nth
	elif f.contest is Manager: var q: Dictionary = f.contest.of(g.face); n = q.goals + g.nth if q else 0
	return "%d THIS SEASON" % n if n > g.nth else ""

func _sums(f: Fives) -> void:
	_wipe(sums); var s := get_viewport().get_visible_rect().size; Ui.shade(sums, Rect2(Vector2.ZERO, s), Color(Ui.NAVY, 0.55), Color(Ui.NAVY, 0.65)); var x := s.x / 2.0 - 500.0; var y := 110.0; var a: Color = f.shirt(); var b: Color = f.rival.shirt; var pa := Club.bright(a); var pb := Club.bright(b)
	Ui.bar(sums, Rect2(x, y, 1000, 500), Color(Ui.NAVY, 0.96), Color(Ui.NAVY, 0.96)); Ui.bar(sums, Rect2(x, y, 380, 150), pa.darkened(0.25), Ui.NAVY); Ui.bar(sums, Rect2(x + 620, y, 380, 150), Ui.NAVY, pb.darkened(0.25))
	for q in [[f.sides[0], a, x + 4.0], [f.sides[1], b, x + 818.0]]: var hold := Control.new(); hold.clip_contents = true; hold.position = Vector2(q[2], y - 44); hold.size = Vector2(178, 194); hold.mouse_filter = MOUSE_FILTER_IGNORE; sums.add_child(hold); Ui.portrait(hold, q[0].men[-1].face, Vector2.ZERO, 200, f.kit() if q[0] == f.sides[0] else Kit.side(f.rival))
	Ui.text(sums, "HALF TIME" if f.phase == "half" else "FULL TIME", Rect2(x + 350, y + 14, 300, 34), 27, Ui.GOLD, "Bold", HORIZONTAL_ALIGNMENT_CENTER); Ui.text(sums, "%d - %d" % [f.sides[0].score, f.sides[1].score], Rect2(x + 350, y + 44, 300, 96), 84, Color.WHITE, "Bold", HORIZONTAL_ALIGNMENT_CENTER)
	for q in [[f.kit(), f.land(), x + 306.0], [Kit.side(f.rival), str(f.rival.get("nation", "")), x + 614.0]]:
		if q[1]: Menu._flag(sums, q[1], Rect2(q[2] + 14, y + 22, 56, 42))
		else: Emblem.put(sums, q[0].emblem, Vector2(q[2], y + 4), 74.0)
	Ui.text(sums, f.name_, Rect2(x + 186, y + 76, 220, 60), 38, Color.WHITE, "Bold"); Ui.text(sums, f.rival.name, Rect2(x + 594, y + 76, 220, 60), 38 if str(f.rival.name).length() < 12 else 30, Color.WHITE, "Bold", HORIZONTAL_ALIGNMENT_RIGHT)
	var had: Array = f.stats.had; var all := maxf(had[0] + had[1], 1.0); var mine := roundi(had[0] / all * 100.0); var rows := [["POSSESSION", mine, 100 - mine, "%"], ["SHOTS", f.stats.shots[0], f.stats.shots[1], ""], ["PASSES", f.stats.good[0], f.stats.good[1], ""], ["WON BACK", f.stats.won[0], f.stats.won[1], ""], ["SAVES", f.stats.saves[0], f.stats.saves[1], ""]]
	y += 172; var goals: Array = [f.tale.scorers(0), f.tale.scorers(1)]; var step_ := 62.0
	if goals[0] or goals[1]: # who scored, and when
		for k in 2: var t_: String = "   ".join(goals[k]); Ui.text(sums, t_, Rect2(x + (26 if k == 0 else 510), y - 20, 464, 34), clampi(int(23.0 * 455.0 / maxf(_wide(t_, 23), 455.0)), 11, 23), Color.WHITE, "SemiBold", HORIZONTAL_ALIGNMENT_LEFT if k == 0 else HORIZONTAL_ALIGNMENT_RIGHT)
		y += 24; step_ = 57.0
	for q in rows:
		var sum := maxf(q[1] + q[2], 1.0); Ui.text(sums, str(q[1]) + q[3], Rect2(x + 34, y, 90, 56), 34, Color.WHITE, "Bold", HORIZONTAL_ALIGNMENT_CENTER); Ui.text(sums, str(q[2]) + q[3], Rect2(x + 876, y, 90, 56), 34, Color.WHITE, "Bold", HORIZONTAL_ALIGNMENT_CENTER); Ui.text(sums, q[0], Rect2(x + 400, y, 200, 56), 26, Color(0.77, 0.82, 0.92), "SemiBold", HORIZONTAL_ALIGNMENT_CENTER)
		for k in 2: var w: float = 260.0 * q[1 + k] / sum; Ui.box(sums, Rect2(x + (136 if k == 0 else 604), y + 22, 260, 12), Color(1, 1, 1, 0.11), 0); if w > 1.0: _bars.append([Ui.box(sums, Rect2(x + 396 - w if k == 0 else x + 604, y + 22, w, 12), (pa if k == 0 else pb).lightened(0.2), 0), w, k == 0, x + 396, 0.35 + 0.09 * (y - 282.0) / 62.0])
		y += step_
	if f.phase != "half" and f.better(): # who has got better
		Ui.bar(sums, Rect2(x, 610, 1000, 42), Ui.GOLD, Color(1.0, 0.68, 0.0)); Ui.text(sums, "      ".join(f.better()), Rect2(x + 20, 610, 960, 42), 28, Ui.NAVY, "Bold", HORIZONTAL_ALIGNMENT_CENTER)
