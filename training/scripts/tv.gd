class_name Tv extends Control
## The moving graphics of a broadcast, over everything else: the wipe with the badge that takes one picture away and brings the next, and the title of a match while the camera flies in.
const LONG := 0.85 ## seconds of a wipe
const HID := 0.40 ## of it: from here to
const BACK := 0.52 ## here nothing of the picture is seen
static var badge: Texture2D
var main
var _t := 9.0
var _paint := Ui.GOLD
var _old := TextureRect.new() ## what was on the screen before
var title := Control.new()
var _title := -1.0
var _whose: Control ## the emblem or the flag of who has scored, in place of our own badge

func build(m) -> void:
	main = m; badge = load("res://icon_front.png"); set_anchors_and_offsets_preset(PRESET_FULL_RECT); for q: Control in [self, _old, title]: q.mouse_filter = MOUSE_FILTER_IGNORE
	_old.show_behind_parent = true; _old.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; _old.set_anchors_and_offsets_preset(PRESET_FULL_RECT); _old.visible = false; add_child(_old); title.show_behind_parent = true; add_child(title); title.visible = false
## The picture changes on its own when the wipe covers it: LONG * HID seconds from now.
func wipe(paint := Ui.GOLD, side := {}) -> void:
	if _whose: _whose.queue_free(); _whose = null
	if side: _whose = Control.new(); _whose.mouse_filter = MOUSE_FILTER_IGNORE; _whose.size = Vector2(330, 236); _whose.pivot_offset = Vector2(165, 118); add_child(_whose); _whose.visible = false; Menu._mark(_whose, side, Rect2(0, 0, 330, 236))
	_t = 0.0; _paint = paint; _old.visible = false; queue_redraw()
## The picture has changed already: the old one is kept until the wipe has covered it.
func cut(paint := Ui.GOLD) -> void:
	wipe(paint); var img: Image = null if DisplayServer.get_name() == "headless" else get_viewport().get_texture().get_image()
	if img and not img.is_empty(): _old.texture = ImageTexture.create_from_image(img); _old.visible = true
	else: _t = LONG * HID
func busy() -> bool: return _t < LONG
static func ease_(u: float) -> float: u = clampf(u, 0.0, 1.0); return 1.0 - pow(1.0 - u, 3.0)
func _process(dt: float) -> void:
	dt = minf(dt, 0.125) # the same as the game's own clock: with another one the graphics stayed while the match had begun
	if _t < LONG:
		_t += dt; queue_redraw(); if _t > LONG * HID and _old.visible: _old.visible = false; _old.texture = null
	if _title >= 0.0:
		var f: Fives = main.fives
		if f._t >= Entrance.CINEMA: _title = f._t - Entrance.CINEMA
		var on: bool = f.on and f.phase == "intro" and not main.menu.visible; var u := minf(ease_((_title - 0.55) / 0.5), ease_((Fives.INTRO - f._t) / 0.35)); title.visible = on and not main.entrance.on; title.modulate.a = u; var i := 0
		for c: Control in title.get_children(): c.position.x = float(c.get_meta("x")) - (1.0 - minf(ease_((_title - 0.55 - 0.1 * i) / 0.5), 1.0)) * 900.0; i += 1
		if not on: _title = -1.0
func _draw() -> void:
	if _t >= LONG: return
	var s := size; var u := _t / LONG; var lean := s.y * 0.35; var w := s.x + lean # each band runs from left to right; the dark one covers everything between HID and BACK
	var go := func(from: float, to: float) -> float: var k := clampf((u - from) / (to - from), 0.0, 1.0); return k * k * (3.0 - 2.0 * k)
	var band := func(a: float, b: float, c: Color, d: Color) -> void: if b - a > 1.0: draw_polygon([Vector2(a + lean, 0), Vector2(b + lean, 0), Vector2(b, s.y), Vector2(a, s.y)], [c, d, d.darkened(0.25), c.darkened(0.25)])
	var head: float = -lean + w * go.call(0.0, HID); var tail: float = -lean + w * go.call(BACK, 1.0); var over := 150.0
	band.call(tail - over * 0.9, head + over, _paint, _paint.lightened(0.15)); band.call(tail - over * 0.35, head + over * 0.45, Color.WHITE, Color.WHITE); band.call(tail, head, Ui.NAVY.lightened(0.05), Ui.NAVY); band.call(tail + 60.0, minf(head - 60.0, tail + 60.0 + s.x * 0.10), Color(1, 1, 1, 0.05), Color(1, 1, 1, 0.0))
	var k := minf(smoothstep(HID * 0.72, HID, u), smoothstep(BACK + 0.16, BACK, u)); if _whose: _whose.visible = false
	if k > 0.01:
		var r := s.y * (0.34 + 0.05 * u); if _whose: _whose.visible = true; _whose.position = s / 2.0 - Vector2(165, 118); _whose.scale = Vector2(k, 1.0) * (0.95 + 0.15 * u); return
		draw_set_transform(s / 2.0, 0.0, Vector2(k, 1.0)); draw_texture_rect(badge, Rect2(-r, -r, r * 2, r * 2), false, Color(1, 1, 1, k)); draw_set_transform(Vector2.ZERO)

## Before a match: who plays whom, where.
func call_(us: Dictionary, them: Dictionary, line: String) -> void:
	for c in title.get_children(): title.remove_child(c); c.queue_free()
	var s := size; var y := s.y - 250.0; var x := 48.0; var a := Club.bright(us.shirt); var b := Club.bright(them.shirt)
	var top := Ui.bar(title, Rect2(x, y - 46, 330, 46), Ui.RED, Ui.RED, 0.0, 16.0); Ui.text(top, "NEXT  ·  LIVE", Rect2(20, 0, 300, 46), 28, Color.WHITE, "Bold"); var i := 0
	for q in [[us, a], [them, b]]:
		var p := Ui.bar(title, Rect2(x, y + 74 * i, 640 - 30 * i, 70), Ui.NAVY, Color(Ui.NAVY, 0.85), 0.0, 24.0); Ui.box(p, Rect2(0, 0, 12, 70), q[1], 0); Menu._mark(p, q[0], Rect2(32, 14, 56, 42))
		Ui.text(p, q[0].name, Rect2(108, 0, 400, 70), 50, Color.WHITE, "Bold"); i += 1
	var low := Ui.bar(title, Rect2(x, y + 148, 580, 44), Ui.GOLD, Color(1.0, 0.68, 0.0), 0.0, 15.0); Ui.text(low, line, Rect2(20, 0, 540, 44), 25, Ui.NAVY, "Bold")
	for c in title.get_children(): c.set_meta("x", c.position.x)
	_title = 0.0; title.visible = false
