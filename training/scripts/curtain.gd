class_name Curtain extends Control
## Between KICK OFF and the first picture of a match. Everything is made ready behind it, a piece in every frame so that the phone never seems dead, and then every picture of the show is drawn once where nobody sees it: what a phone has to prepare for a thing it draws for the first time takes it longest. Only when the pictures come evenly does the clock of the broadcast begin, and its sound with it.
const EVEN := 50 ## milliseconds: a picture that takes no longer is a good one
const WAIT := 4000 ## so long at most for good ones to come, a slow phone never has any
const ALWAYS := ["town/surfaces.jpg", "men/more_color.jpg", "men/more_normal.jpg", "folk/folk.png", "folk/folk_heads.jpg", "venue/ads.png", "rooms/studio_desk.png", "rooms/studio_wide.jpg", "cast/p0_body.jpg", "cast/p0_head.jpg", "cast/p0_hair.png", "cast/p1_body.jpg", "cast/p1_head.jpg", "cast/p2_body.jpg", "cast/p2_head.jpg", "cast/p2_hair.png"]
const BIG := ["venue/crowd.png", "places/concrete.jpg"]
const SMALL := ["men/wear0_color.png", "men/wear0_normal.png", "men/wear1_color.png", "men/wear1_normal.png", "men/wear2_color.png", "men/wear2_normal.png", "town/leaves.png", "town/%s.png", "town/%s_court.png", "town/%s_sky.jpg"]
var main
var on := false
var always := false ## a check wants it
var todo := [] ## what is still to be done, one in each frame
var _all := 1
var _then := Callable()
var _shown := 0 ## frames since it came down
var _good := 0
var _was := 0
var _from := 0
var _bar: Control
var _line: Label
var _off := -1.0

func build(m) -> void: main = m; set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE; visible = false
func wanted() -> bool: return always or not OS.get_cmdline_args().has("-s") # the checks start a match in one go
## What this place will need is unpacked while he still looks at the page before the match.
static func ahead(where: String) -> void:
	var l := ALWAYS + (BIG if Place.VENUES.has(where) else SMALL); Pic.ahead(l.map(func(k: String): return "res://assets/" + (k % where if "%s" in k else k)))
func run(us: Dictionary, them: Dictionary, line: String, steps: Array, then: Callable) -> void:
	on = true; visible = true; modulate.a = 1.0; _off = -1.0; todo = steps; _all = steps.size(); _then = then; _shown = 0; _good = 0; _from = 0; main._hush(); main._let_go(); _wipe(); var s := size
	Ui.shade(self, Rect2(0, 0, 3000, 1400), Color(0.03, 0.06, 0.14), Color(0.01, 0.02, 0.05)); var m := s.x / 2.0; var y := s.y * 0.36
	for q in [[us, m - 250.0, m - 560.0, Color(Club.bright(us.shirt), 0.9)], [them, m + 250.0, m + 60.0, Color(Club.bright(them.shirt), 0.9)]]:
		Menu._mark(self, q[0], Rect2(q[1] - 75, y - 70, 150, 106)); Ui.text(self, q[0].name, Rect2(q[2], y + 62, 500, 60), 44, Color.WHITE, "Bold", HORIZONTAL_ALIGNMENT_CENTER); Ui.box(self, Rect2(q[1] - 60, y + 124, 120, 6), q[3], 0)
	Ui.text(self, "V", Rect2(m - 50, y - 50, 100, 70), 52, Ui.GOLD, "Bold", HORIZONTAL_ALIGNMENT_CENTER); _line = Ui.text(self, line, Rect2(0, y + 170, s.x, 40), 27, Ui.DIM, "SemiBold", HORIZONTAL_ALIGNMENT_CENTER)
	Ui.box(self, Rect2(m - 260, s.y - 110, 520, 8), Color(1, 1, 1, 0.14), 0); _bar = Ui.box(self, Rect2(m - 260, s.y - 110, 4, 8), Ui.GOLD, 0)
## What a goal brings, drawn once under the curtain: fire, a shell, smoke, and the picture of a man in his shirt. Otherwise the first goal stands still while the phone builds it.
func party(kit: Dictionary) -> void:
	var b: Blaze = main.place.blaze; if b: b.jets(1.0, true); b.flares(0, 1, 1.0); b.shell(Vector3(0, 30, -30), 0, Color.WHITE, 12.0, 1.3)
	var t := Ui.portrait(self, main.fives.sides[0].men[-1].face, Vector2(20, 20), 8.0, kit); move_child(t, 0)
## And the court without the sun's shadow, which a phone that is too slow goes over to in the middle of a match.
var _sun: Light3D
func bare(on_: bool) -> void:
	if on_: _sun = null; for c in main.get_children(): if c is DirectionalLight3D and c.shadow_enabled: _sun = c
	if _sun: _sun.shadow_enabled = not on_
func _wipe() -> void: for c in get_children(): remove_child(c); c.queue_free()
func stop() -> void: bare(false); on = false; visible = false; todo = []; _then = Callable(); _off = -1.0; _wipe(); Pic.forget(); main._hush()
func _process(dt: float) -> void:
	if not visible: return
	if not on: # the match has the picture already
		_off += minf(dt, 0.05); modulate.a = 1.0 - clampf(_off / 0.3, 0.0, 1.0); if _off > 0.3: visible = false; _wipe()
		return
	var now := Time.get_ticks_msec(); var took := now - _was; _was = now; _shown += 1; if _shown < 3: return # it has to be seen before anything takes long
	if todo:
		(todo.pop_front() as Callable).call(); if not on: return
		if _bar: _bar.size.x = 4.0 + 516.0 * (1.0 - float(todo.size()) / _all)
		_from = Time.get_ticks_msec(); return
	_good = _good + 1 if took <= EVEN else 0
	if _good < 4 and now - _from < WAIT: return
	on = false; _off = 0.0; main._hush(); var t := _then; _then = Callable(); Pic.forget(); t.call()
