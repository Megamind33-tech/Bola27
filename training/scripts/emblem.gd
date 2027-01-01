class_name Emblem extends Control
## A club's emblem, drawn from how it was designed: {shape, field, sign, a, b, c, r} are numbers, the last four of them colours of Kit.INKS.
const SHAPES := ["SHIELD", "CREST", "ROUND", "BLOCK", "ROYAL", "DIAMOND", "OVAL", "SQUARE", "PENNANT", "HERALD", "SEAL", "NO BADGE"]
const FIELDS := ["PLAIN", "HALVES", "QUARTERS", "STRIPES", "HOOPS", "SASH", "CHEVRON", "CROSS", "RAYS", "CHECKS", "TOP"]
const SIGNS := ["LION", "TIGER", "WOLF", "HOWLING WOLF", "BEAR", "EAGLE", "EAGLE HEAD", "HAWK", "CHARGING BULL", "BUFFALO", "SHARK", "SHARK BITE", "SNAKE", "ELEPHANT", "RHINO", "GORILLA", "FOX", "HORSE", "STAG", "RAM", "GOAT", "CROCODILE", "DRAGON", "SEA DRAGON", "BOAR", "OWL", "BARN OWL", "SCORPION", "SPIDER", "RAVEN", "HYENA", "GRIFFIN", "UNICORN", "ROOSTER", "MONKEY", "SABRE CAT", "FALCON", "LYNX", "KANGAROO", "BEE", "PANTHER", "PARROT", "PIRANHA", "OCTOPUS", "CROWN", "ROYAL CROWN", "ANCHOR", "LIGHTNING", "FLAME", "STAR", "HAMMER", "SWORDS", "CASTLE", "FOOTBALL", "PALM", "OAK"] ## drawings from game-icons.net
const MOST := {"shape": 12, "field": 11, "sign": 56, "a": 20, "b": 20, "c": 20, "r": 20}
const OWN := {"shape": 1, "field": 0, "sign": 0, "a": 0, "b": 1, "c": 16, "r": 7}
## [sign, shape, field, second colour, rim] of the clubs he meets
const CLUBS := {"DUST ROAD": [19, 0, 5, 15, 16], "TIN ROOF": [33, 2, 0, 9, 17], "BUS STOP BOYS": [16, 7, 1, 16, 16], "CORNER SHOP": [40, 5, 0, 9, 7], "RED CLAY": [8, 1, 0, 8, 7], "MARKET LANE": [13, 2, 8, 7, 7], "RAILSIDE": [17, 7, 3, 17, 0], "NIGHT SHIFT": [25, 6, 0, 0, 16], "BRIDGE END": [52, 3, 0, 9, 17], "WATER TOWER": [10, 1, 4, 3, 16], "ROOFTOP KINGS": [44, 4, 1, 10, 7], "COPPER LANE": [27, 3, 0, 14, 8], "FLOODLIGHT": [47, 8, 0, 0, 7], "SIXTH STREET": [12, 0, 6, 5, 5], "THE FOUNDRY": [50, 10, 0, 8, 17], "CAGE MASTERS": [15, 7, 2, 10, 17], "IRON CURB": [14, 1, 0, 18, 17], "BLACK TARMAC": [35, 9, 0, 19, 8], "GOLDEN HOUR": [5, 4, 8, 7, 7], "LAST BUS HOME": [3, 2, 0, 12, 13]}
static var _sheet: Texture2D
var _paper := ColorRect.new()
var _band: Band
var design := {}

## The ribbon with the name.
class Band extends Control:
	var word := ""
	var paint := Color.WHITE
	func _draw() -> void:
		var s := size.x; var y := s * 0.685; var h := s * 0.155; var ink := Color(0.03, 0.04, 0.08) if paint.get_luminance() > 0.45 else Color(0.97, 0.97, 0.95); var dark := paint.darkened(0.45)
		for k in [0.0, 1.0]:
			var o := PackedVector2Array(); for v: Vector2 in [Vector2(0.015, 0.35), Vector2(0.17, 0.35), Vector2(0.17, 1.3), Vector2(0.015, 1.3), Vector2(0.06, 0.82)]: o.append(Vector2(absf(s * k - s * v.x), y + h * v.y))
			draw_colored_polygon(o, dark)
		draw_rect(Rect2(s * 0.085, y - s * 0.012, s * 0.83, h + s * 0.024), dark.darkened(0.45)); draw_rect(Rect2(s * 0.085, y, s * 0.83, h), paint); draw_rect(Rect2(s * 0.085, y, s * 0.83, h * 0.42), Color(1, 1, 1, 0.14))
		if s < 60.0: return # too small to read
		var f := Ui.font("Bold"); var g := maxi(int(h * 0.98), 6); var w := f.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, g).x; if w > s * 0.78: g = maxi(int(g * s * 0.78 / w), 5); w = f.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, g).x
		draw_string(f, Vector2((s - w) / 2.0, y + h / 2.0 + f.get_ascent(g) * 0.5 - f.get_descent(g) * 0.5), word, HORIZONTAL_ALIGNMENT_LEFT, -1, g, ink)

static func put(on: Control, d: Dictionary, at: Vector2, big: float, name_ := "") -> Emblem:
	var e := Emblem.new(); e.position = at; e.size = Vector2.ONE * big; e.mouse_filter = MOUSE_FILTER_IGNORE; on.add_child(e); e.show_(d, name_); return e
func show_(d: Dictionary, name_ := "") -> void:
	design = d
	if _sheet == null: _sheet = Pic.of("res://assets/ui/emblems.png")
	if _paper.get_parent() == null: add_child(_paper); _paper.set_anchors_and_offsets_preset(PRESET_FULL_RECT); _paper.mouse_filter = MOUSE_FILTER_IGNORE; var n := ShaderMaterial.new(); n.shader = load("res://emblem.gdshader"); n.set_shader_parameter("signs", _sheet); _paper.material = n
	var m := _paper.material as ShaderMaterial; for q in [["shape", "shape"], ["field", "field"], ["sign", "sign_"]]: m.set_shader_parameter(q[1], int(d[q[0]]))
	for q in [["a", "a"], ["b", "b"], ["c", "c"], ["r", "rim"]]: var c := Kit.ink(d[q[0]]); m.set_shader_parameter(q[1], Vector3(c.r, c.g, c.b))
	var named := name_ != ""; var free: bool = d.shape == 11; m.set_shader_parameter("at", Vector3(0.5, 0.40 if named else 0.47, (0.72 if named else 0.92) if free else (0.60 if named else 0.68)))
	if named and _band == null: _band = Band.new(); add_child(_band); _band.set_anchors_and_offsets_preset(PRESET_FULL_RECT); _band.mouse_filter = MOUSE_FILTER_IGNORE
	if _band: _band.visible = named; _band.word = name_; _band.paint = Kit.ink(d.r); _band.queue_redraw()
## The emblem of a club he meets: chosen for the ones we know, and always the same for any other name.
static func of(name_: String, shirt: Color) -> Dictionary:
	var a := Kit.near(shirt); var q: Array = CLUBS.get(name_, []); if q.is_empty(): var h := absi(name_.hash()); q = [h % 44, h / 44 % 11, h / 500 % 11, h / 6000 % 20, [7, 16, 17][h / 130000 % 3]]
	var pale := Kit.ink(a).get_luminance() > 0.55; return {"shape": q[1], "field": q[2], "sign": q[0], "a": a, "b": q[3] if q[3] != a else 19, "c": 19 if pale else 16, "r": q[4] if q[4] != a else 19}
static func sound(d) -> bool: return d is Dictionary and MOST.keys().all(func(k): return d.has(k) and d[k] is int and d[k] >= 0 and d[k] < MOST[k])

## The same as a picture for a shirt: above, what is written on the chest; below at the left, the emblem or a flag. Made once and kept.
static var _made := {}
static func cloth(on: Node, d: Dictionary, chest: String, flag := "") -> Texture2D:
	var key := "%s|%s|%s" % [d, chest, flag]; if _made.has(key): return _made[key]
	if DisplayServer.get_name() == "headless": return null
	var v := SubViewport.new(); v.size = Vector2i(512, 384); v.transparent_bg = true; v.disable_3d = true; v.render_target_update_mode = SubViewport.UPDATE_ONCE; on.add_child(v); var root := Control.new(); v.add_child(root)
	if chest:
		var f := Ui.font("Bold"); var g := 128; var w := f.get_string_size(chest, HORIZONTAL_ALIGNMENT_LEFT, -1, g).x; if w > 430.0: g = int(g * 430.0 / w)
		Ui.text(root, chest, Rect2(0, 0, 512, 124), g, Color.WHITE, "Bold", HORIZONTAL_ALIGNMENT_CENTER).clip_text = false
	if flag: Ui.box(root, Rect2(18, 158, 220, 164), Color.WHITE, 8); var t := TextureRect.new(); t.texture = Nations.flag(flag); t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; t.position = Vector2(24, 164); t.size = Vector2(208, 152); root.add_child(t)
	elif d: put(root, d, Vector2(4, 132), 248.0)
	var tex := ImageTexture.create_from_image(Image.create_empty(4, 4, false, Image.FORMAT_RGBA8)); _made[key] = tex; if _made.size() > 24: _made.erase(_made.keys()[0])
	_take(v, tex); return tex
static func _take(v: SubViewport, tex: ImageTexture) -> void:
	await RenderingServer.frame_post_draw; await RenderingServer.frame_post_draw
	if not is_instance_valid(v): return
	var i := v.get_texture().get_image(); v.queue_free(); if i == null or i.is_empty(): return
	i.convert(Image.FORMAT_RGBA8); i.fix_alpha_edges(); i.generate_mipmaps(); tex.set_image(i)
