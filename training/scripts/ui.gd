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
	var l := Label.new(); l.position = at.position; l.add_theme_font_override("font", font(w)); l.add_theme_font_size_override("font_size", high); l.add_theme_color_override("font_color", c); l.horizontal_alignment = side; l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; l.text = Names.said(what); l.clip_text = true; on.add_child(l); l.size = at.size; return l
static func flag(k: String) -> Texture2D: return Pic.of("res://assets/ui/flags/%s.png" % k)
static func picture(on: Control, what: String, at: Rect2) -> TextureRect:
	var t := TextureRect.new(); t.texture = Pic.of("res://assets/ui/%s.jpg" % what); t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED; t.position = at.position; t.size = at.size; t.mouse_filter = Control.MOUSE_FILTER_IGNORE; on.add_child(t); return t
const NAVY := Color(0.043, 0.078, 0.188)
const GOLD := Color(1.0, 0.80, 0.17)
const RED := Color(0.90, 0.125, 0.17)
const DIM := Color(0.66, 0.72, 0.85)

## A slanted television bar, its colour running from one side to the other.
class Slant extends Control:
	var a := NAVY
	var b := NAVY
	var left := 0.0 ## how far its left end leans, and its right
	var right := 0.0
	func _draw() -> void: draw_polygon([Vector2(maxf(left, 0), 0), Vector2(size.x, 0), Vector2(size.x - right, size.y), Vector2(maxf(-left, 0), size.y)], [a, b, b, a])
static func bar(on: Control, at: Rect2, a: Color, b: Color, left := 0.0, right := 0.0) -> Slant:
	var s := Slant.new(); s.a = a; s.b = b; s.left = left; s.right = right; s.position = at.position; s.size = at.size; s.mouse_filter = Control.MOUSE_FILTER_IGNORE; on.add_child(s); return s
## Darkness that comes in from above to below.
class Shade extends Control:
	var a := Color.TRANSPARENT
	var b := Color.BLACK
	var across := false
	func _draw() -> void: draw_polygon([Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)], [a, b, b, a] if across else [a, a, b, b])
static func shade(on: Control, at: Rect2, a: Color, b: Color, across := false) -> Shade:
	var s := Shade.new(); s.a = a; s.b = b; s.across = across; s.position = at.position; s.size = at.size; s.mouse_filter = Control.MOUSE_FILTER_IGNORE; on.add_child(s); return s
## A figure cut out of its ground, as high as said.
static func figure(on: Control, what: String, at: Vector2, high: float, light := 1.0) -> TextureRect:
	var t := TextureRect.new(); t.texture = Pic.of("res://assets/ui/%s.webp" % what); t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; t.position = at; t.size = Vector2(high * t.texture.get_width() / t.texture.get_height(), high); t.modulate = Color(light, light, light); t.mouse_filter = Control.MOUSE_FILTER_IGNORE; on.add_child(t); return t
static var _dyes := {}
## The head and shoulders of one of the men, in the shirt of his team.
static func portrait(on: Control, k: int, at: Vector2, high: float, shirt, light := 1.0) -> TextureRect: # shirt: a colour, or a whole kit
	var t := figure(on, "men/%d" % k, at, high, light); if shirt is Dictionary: t.material = dyed(on, shirt)
	if shirt is Dictionary: return t
	if shirt != Club.KITS.BLUE[0]:
		if not _dyes.has(shirt): var m := ShaderMaterial.new(); m.shader = load("res://portrait.gdshader"); var c := Club.bright(shirt); m.set_shader_parameter("shirt", Vector3(c.r, c.g, c.b)); m.set_shader_parameter("dyed", true); _dyes[shirt] = m
		t.material = _dyes[shirt]
	return t
static var _kits := {}
static func dyed(on: Node, k: Dictionary, whole := false) -> ShaderMaterial:
	var key := "%s%s" % [k, whole]; if _kits.has(key): return _kits[key]
	var m := ShaderMaterial.new(); m.shader = load("res://portrait.gdshader"); for q: String in ["shirt", "second", "trim", "shorts", "socks"]: var c := Club.bright(k[q]); m.set_shader_parameter(q, Vector3(c.r, c.g, c.b))
	m.set_shader_parameter("design", k.design); m.set_shader_parameter("whole", whole); var t := Emblem.cloth(on.get_tree().root if on.is_inside_tree() else Engine.get_main_loop().root, k.emblem, k.chest, k.get("flag", "")) if k.emblem or k.get("flag", "") else null; m.set_shader_parameter("crest", t); m.set_shader_parameter("has", t != null)
	if _kits.size() > 40: _kits.clear()
	_kits[key] = m; return m
