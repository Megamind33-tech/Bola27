class_name Ui extends RefCounted
## One look for every page: white tiles, dark ink, one green, one narrow typeface.
const INK := Color(0.055, 0.075, 0.12)
const SOFT := Color(0.40, 0.44, 0.52)
const TILE := Color(0.965, 0.972, 0.98)
const GREEN := Color(0.0, 0.62, 0.42)
const NIGHT := Color(0.035, 0.05, 0.085)
static var _fonts := {}
static func font(w := "SemiBold") -> Font:
	if not _fonts.has(w): _fonts[w] = load("res://assets/ui/%s.ttf" % w)
	return _fonts[w]
static func style(c: Color, r := 6) -> StyleBoxFlat: var s := StyleBoxFlat.new(); s.bg_color = c; s.set_corner_radius_all(r); s.anti_aliasing_size = 0.8; return s
static func box(on: Control, at: Rect2, c: Color, r := 6) -> Panel: var p := Panel.new(); p.position = at.position; p.size = at.size; p.mouse_filter = Control.MOUSE_FILTER_IGNORE; p.add_theme_stylebox_override("panel", style(c, r)); on.add_child(p); return p
static func text(on: Control, what: String, at: Rect2, high: int, c: Color, w := "SemiBold", side := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new(); l.position = at.position; l.add_theme_font_override("font", font(w)); l.add_theme_font_size_override("font_size", high); l.add_theme_color_override("font_color", c); l.horizontal_alignment = side; l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; l.text = what; l.clip_text = true; on.add_child(l); l.size = at.size; return l
static func picture(on: Control, what: String, at: Rect2) -> TextureRect:
	var t := TextureRect.new(); t.texture = load("res://assets/ui/%s.jpg" % what); t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED; t.position = at.position; t.size = at.size; t.mouse_filter = Control.MOUSE_FILTER_IGNORE; on.add_child(t); return t
