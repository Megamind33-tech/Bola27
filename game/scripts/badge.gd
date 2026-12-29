extends RefCounted
## Club badges, drawn from a few numbers so that every club, also one the player founds, has its own: outline, pattern, two colours and a short name.
const SHIELD := [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 0.25), Vector2(0.86, 0.62), Vector2(0.5, 0.96), Vector2(0, 1.24), Vector2(-0.5, 0.96), Vector2(-0.86, 0.62), Vector2(-1, 0.25)]
const CREST := [Vector2(-1, -0.82), Vector2(-0.45, -0.94), Vector2(0, -1.16), Vector2(0.45, -0.94), Vector2(1, -0.82), Vector2(0.94, 0.3), Vector2(0.6, 0.86), Vector2(0, 1.2), Vector2(-0.6, 0.86), Vector2(-0.94, 0.3)]

static func outline(shape: int) -> PackedVector2Array:
	if shape == 0: return PackedVector2Array(SHIELD)
	if shape == 1: return PackedVector2Array(CREST)
	var a := PackedVector2Array()
	var n := 48 if shape == 2 else 6
	for i in n: a.append(Vector2.from_angle(TAU * i / n - PI / 2) * 1.08)
	return a

static func _fit(p: PackedVector2Array, at: Vector2, r: float) -> PackedVector2Array: return Transform2D(0.0, Vector2(r, r), 0.0, at) * p

static func _part(c: Control, edge: PackedVector2Array, piece: Array, at: Vector2, r: float, col: Color) -> void:
	for q in Geometry2D.intersect_polygons(edge, PackedVector2Array(piece)):
		c.draw_colored_polygon(_fit(q, at, r), col)

static func paint(c: Control, club: Dictionary, at: Vector2, r: float, font: Font) -> void:
	var a := Color(club.a as String); var b := Color(club.b as String); var b_ := outline(int(club.shape))
	c.draw_colored_polygon(_fit(b_, at, r * 1.09), Color(0.96, 0.97, 0.95)); c.draw_colored_polygon(_fit(b_, at, r * 1.03), b.darkened(0.25) if b.get_luminance() > 0.7 else b); c.draw_colored_polygon(_fit(b_, at, r * 0.95), a)
	var e := outline(int(club.shape))
	for i in e.size(): e[i] *= 0.95
	match int(club.pattern):
		0: for i in 3: _part(c, e, [Vector2(-0.68 + i * 0.56, -2), Vector2(-0.42 + i * 0.56, -2), Vector2(-0.42 + i * 0.56, 2), Vector2(-0.68 + i * 0.56, 2)], at, r, b)
		1: _part(c, e, [Vector2(-2, -2.5), Vector2(-1.2, -2.5), Vector2(2, 1.7), Vector2(2, 2.6)], at, r, b)
		2: _part(c, e, [Vector2(0, -2), Vector2(2, -2), Vector2(2, 2), Vector2(0, 2)], at, r, b)
		3: _part(c, e, [Vector2(-2, 0.32), Vector2(0, -0.34), Vector2(2, 0.32), Vector2(2, 0.72), Vector2(0, 0.06), Vector2(-2, 0.72)], at, r, b)
		4: _part(c, e, [Vector2(-2, -2), Vector2(2, -2), Vector2(2, -0.42), Vector2(-2, -0.42)], at, r, b)
	# a plate behind the letters keeps them readable on any pattern
	_part(c, e, [Vector2(-2, -0.30), Vector2(2, -0.30), Vector2(2, 0.34), Vector2(-2, 0.34)], at, r, a.darkened(0.28) if a.get_luminance() < 0.6 else a)
	var ink := Color(0.98, 0.98, 0.96) if a.get_luminance() < 0.6 else Color(0.05, 0.07, 0.09)
	var s := int(r * 0.66); c.draw_string(font, at + Vector2(-r, r * 0.25), club.short, HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, s, ink)
