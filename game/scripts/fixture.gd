extends RefCounted
## One match to be played, handed from the menus to the pitch: both elevens and benches, what they wear, the ground, and afterwards what happened.
const Badge := preload("res://scripts/badge.gd")
## Posts for each line-up: [towards goal -1..0, across -0.25 left .. 0.25 right, the engine's role, post]. The engine moves them with play.
const FORMS := {
	"4-3-3": [[-1.0, 0.0, 0, "GK"], [-0.42, 0.196, 3, "RB"], [-0.50, 0.064, 1, "CB"], [-0.50, -0.064, 1, "CB"], [-0.42, -0.196, 2, "LB"], [-0.27, 0.0, 4, "DM"], [-0.18, 0.106, 5, "CM"], [-0.18, -0.106, 5, "CM"], [-0.01, 0.216, 7, "RW"], [-0.01, -0.216, 6, "LW"], [-0.01, 0.0, 9, "CF"]],
	"4-2-3-1": [[-1.0, 0.0, 0, "GK"], [-0.42, 0.196, 3, "RB"], [-0.50, 0.064, 1, "CB"], [-0.50, -0.064, 1, "CB"], [-0.42, -0.196, 2, "LB"], [-0.28, 0.062, 4, "DM"], [-0.28, -0.062, 4, "DM"], [-0.12, 0.210, 7, "RW"], [-0.13, 0.0, 8, "AM"], [-0.12, -0.210, 6, "LW"], [-0.01, 0.0, 9, "CF"]],
	"4-4-2": [[-1.0, 0.0, 0, "GK"], [-0.42, 0.196, 3, "RB"], [-0.50, 0.064, 1, "CB"], [-0.50, -0.064, 1, "CB"], [-0.42, -0.196, 2, "LB"], [-0.20, 0.205, 7, "RM"], [-0.26, 0.062, 5, "CM"], [-0.26, -0.062, 5, "CM"], [-0.20, -0.205, 6, "LM"], [-0.01, 0.056, 9, "CF"], [-0.04, -0.056, 9, "CF"]],
	"4-1-4-1": [[-1.0, 0.0, 0, "GK"], [-0.42, 0.196, 3, "RB"], [-0.50, 0.064, 1, "CB"], [-0.50, -0.064, 1, "CB"], [-0.42, -0.196, 2, "LB"], [-0.32, 0.0, 4, "DM"], [-0.17, 0.210, 7, "RW"], [-0.19, 0.074, 5, "CM"], [-0.19, -0.074, 5, "CM"], [-0.17, -0.210, 6, "LW"], [-0.01, 0.0, 9, "CF"]],
	"3-5-2": [[-1.0, 0.0, 0, "GK"], [-0.49, 0.112, 1, "CB"], [-0.52, 0.0, 1, "CB"], [-0.49, -0.112, 1, "CB"], [-0.27, 0.222, 7, "RB"], [-0.30, 0.0, 4, "DM"], [-0.21, 0.092, 5, "CM"], [-0.21, -0.092, 5, "CM"], [-0.27, -0.222, 6, "LB"], [-0.01, 0.056, 9, "CF"], [-0.04, -0.056, 9, "CF"]],
	"3-4-2-1": [[-1.0, 0.0, 0, "GK"], [-0.49, 0.112, 1, "CB"], [-0.52, 0.0, 1, "CB"], [-0.49, -0.112, 1, "CB"], [-0.27, 0.222, 7, "RB"], [-0.28, 0.060, 5, "CM"], [-0.28, -0.060, 5, "CM"], [-0.27, -0.222, 6, "LB"], [-0.12, 0.104, 8, "RW"], [-0.12, -0.104, 8, "LW"], [-0.01, 0.0, 9, "CF"]]}
const LINE := {"GK": 0, "RB": 1, "CB": 1, "LB": 1, "DM": 2, "CM": 2, "AM": 2, "RM": 2, "LM": 2, "RW": 3, "LW": 3, "CF": 3}
const NEAR := {"RB": ["RM", "RW"], "LB": ["LM", "LW"], "DM": ["CM"], "CM": ["DM", "AM"], "AM": ["CM", "RW", "LW"], "RM": ["RW", "RB"], "LM": ["LW", "LB"], "RW": ["RM", "LW", "AM"], "LW": ["LM", "RW", "AM"], "CF": ["AM", "RW", "LW"], "CB": ["DM"]}
const SPONSORS := [["NORTHLINE", "RAIL"], ["OKAVO", "ENERGY"], ["KESTREL", "AIR"], ["MERIDIO", "BANK"], ["TALLOW", "COFFEE"], ["ZAMBESI", "MOBILE"], ["HALVOR", "TOOLS"], ["LUMEA", "GLASS"], ["ORRERY", "WATCHES"], ["SAVANE", "TYRES"], ["PELLUX", "PAINT"], ["AMBARO", "FOODS"], ["VANTREE", "HOMES"], ["COBALTO", "MOTORS"], ["IRISEA", "FERRIES"], ["TUNDRA", "OUTDOOR"]]
const KEEPERS := ["#d9a210", "#57b0d2", "#4fae3f", "#e6581a", "#8d4fb0", "#8c9196", "#d85a86"]

static var clubs: Array = []
static var sides: Array = []      ## [home, away]: {club, men (eleven, then bench), form, kit, keeper}
static var night := true
static var human := 0             ## the side under the thumbs; -1 to watch
static var kind := "exhibition"
static var minutes := 5.0         ## real minutes for the ninety
static var home := ""             ## scene to return to
static var result := {}           ## filled in at the final whistle
static var must_win := false      ## a cup tie: level after ninety means extra time, then penalties

static func all() -> Array:
	if clubs.is_empty(): clubs = (load("res://data/clubs.json") as JSON).data.clubs
	return clubs

static func suits(m: Dictionary, post: String) -> float: ## what he is worth at a post
	var v := float(m.all)
	if m.pos == post: return v
	if (m.pos == "GK") != (post == "GK"): return v - 60.0
	if m.pos in NEAR.get(post, []): return v - 3.0
	return v - (8.0 if LINE[m.pos] == LINE[post] else 20.0)

## The strongest eleven for a line-up, then the bench, best first with a keeper kept back. Men who are hurt or banned are left out.
static func pick(men: Array, form: String) -> Array:
	var used := {}; var a: Array = []; var fit := men.filter(func(m: Dictionary) -> bool: return not m.get("out", 0))
	if fit.size() < 11: fit = men
	for s: Array in FORMS[form]:
		var best: Variant = null; var top := -999.0
		for m: Dictionary in fit:
			if used.has(m.name): continue
			var v := suits(m, s[3]) + float(m.get("trusted", 0.0)) + (float(m.get("fresh", 100.0)) - 100.0) * 0.18
			if v > top: top = v; best = m
		used[best.name] = true; a.append(best)
	var rest := fit.filter(func(m: Dictionary) -> bool: return not used.has(m.name)); rest.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x.all > y.all)
	var gk := rest.filter(func(m: Dictionary) -> bool: return m.pos == "GK").slice(0, 1); return a + gk + rest.filter(func(m: Dictionary) -> bool: return m.pos != "GK").slice(0, 11)

static func far(a: Color, b: Color) -> float: return Vector3(a.r - b.r, (a.g - b.g) * 1.3, a.b - b.b).length()
static func dark(c: Color) -> bool: return c.get_luminance() < 0.42

static func kit(main: Color, second: Color, pattern: int, seed_: int) -> Dictionary:
	var light := main.get_luminance() > 0.7; var shorts := main if seed_ % 3 == 0 else second if not light or dark(second) else main; var sock := main if seed_ % 2 == 0 else shorts
	if far(shorts, Color.WHITE) < 0.15 and light: sock = main
	return {main = main, second = second, trim = second, sleeve = main if pattern != 0 or seed_ % 2 else second if seed_ % 5 == 0 else main, shorts = shorts, side = second if far(shorts, second) > 0.3 else main, pattern = pattern, weave = seed_ % 4, sock = sock, sock_trim = second if far(sock, second) > 0.3 else main, rings = float(seed_ % 3 == 1), mark = Color("#f4f4f0") if main.get_luminance() < 0.62 else Color("#121418")}

## Home wears its own colours. Away changes when the referee could not tell the two apart.
static func set_up(a: Dictionary, b: Dictionary, form_a := "", form_b := "", men_a: Array = [], men_b: Array = []) -> void:
	sides = []; result = {}; host = 0; only = -1; from = {}; agg = [0, 0]
	for s in 2:
		var c: Dictionary = [a, b][s]; var form: String = [form_a, form_b][s] if [form_a, form_b][s] != "" else c.get("plays", "4-3-3"); var men: Array = [men_a, men_b][s]
		if men.size() < 11: men = pick(c.men, form)
		var k := kit(Color(c.a as String), Color(c.b as String), int(c.pattern), absi(hash(c.name)))
		if s == 1:
			var h: Color = sides[0].kit.main
			if far(k.main, h) < 0.55:
				var best := Color.WHITE; var top := -1.0
				for o: Color in [Color(c.b as String), Color("#f4f5f3"), Color("#15171d"), Color("#e9c51d"), Color("#57a9d6")]:
					var d := minf(far(o, h), 0.9) + (0.25 if o == Color(c.b as String) else 0.0)
					if d > top: top = d; best = o
				k = kit(best, Color(c.a as String) if far(Color(c.a as String), best) > 0.3 else Color("#15171d") if best.get_luminance() > 0.4 else Color.WHITE, 5, absi(hash(c.name)) + 1)
		sides.append({club = c, men = men, form = form, kit = k})
	for s in 2:
		var best := KEEPERS[0] as String; var top := -1.0
		for i in KEEPERS.size():
			var o := Color(KEEPERS[(i + s * 3) % KEEPERS.size()]); var d := minf(far(o, sides[0].kit.main), far(o, sides[1].kit.main)); if s == 1: d = minf(d, far(o, sides[0].keeper.main) + 0.1)
			if d > top + 0.05: top = d; best = KEEPERS[(i + s * 3) % KEEPERS.size()]
		var gk := kit(Color(best), Color("#15171d"), 5, 3); gk.shorts = Color("#15171d"); gk.sock = Color(best); sides[s].keeper = gk

static func turn() -> void: sides.reverse(); host = 1 - host ## you are the visitors: your men are the engine's first side, the ground stays theirs

static func ready() -> void: ## started without a menu (tests): two clubs all the same
	if sides.is_empty(): all(); set_up(clubs[21], clubs[1])

static func surname(n: String) -> String: return n.substr(n.find(" ") + 1)
static var host := 0              ## whose ground it is: the side under the thumbs always plays as side 0 of the engine
static var agg := [0, 0]          ## goals of the first leg
static var from := {}             ## the match is joined on the way: {minute, score, goals, out, on}
static var only := -1             ## a career as a player: the one man under the thumbs
static func host_side() -> Dictionary: return sides[host]
static var venue := {}            ## another ground than the home club's, when it is chosen
static func ground() -> Dictionary: return venue if not venue.is_empty() else sides[host].club.get("ground", {name = "Bola27 Park", seats = 40000, seed = 1})
static func posts(side: int) -> PackedFloat32Array:
	var a := PackedFloat32Array()
	for p: Array in FORMS[sides[side].form]: a.append_array([p[0], p[1], float(p[2])])
	return a

## What the engine wants to know of a man: height in metres, then 22 abilities from 0 to 1.
static func sheet(m: Dictionary, post: String) -> PackedFloat32Array:
	var c: Dictionary = m.can; var gk: bool = m.pos == "GK"; var up := 0.5 + 0.5 * float(LINE[post] == 3); var tired := 0.80 + 0.20 * float(m.get("fresh", 100.0)) / 100.0
	var tackling: float = c.get("Tackling", 25.0); var marking: float = c.get("Marking", 25.0); var finish: float = c.get("Finishing", 25.0); var long: float = c.get("Long shots", 25.0); var a := PackedFloat32Array([float(m.cm) / 100.0])
	var out := 1.0 if (gk == (post == "GK")) else 0.55 # a man far from his own post is a lesser man
	for v: float in [c["Strength"], c.get("Reflexes", (tackling + c["Agility"]) * 0.5), c["Acceleration"], c["Top speed"], c["Stamina"], c["Agility"], c["Shot power"], tackling, tackling, c["Ball control"], c["Dribbling"], c["Short pass"], c["Long pass"], c["Heading"], finish, long,
		float(m.all), (c["Stamina"] + m.all) * 0.5, float(m.all), c.get("Positioning", marking), 60.0 + 30.0 * up, (c["Short pass"] + m.all) * 0.5]: a.append(clampf(v * tired * out / 100.0, 0.05, 1.0))
	return a

# ---- printing: names, numbers, badges and sponsors are drawn once a match
class Sheet extends Control:
	var bold: Font
	var f: GDScript
	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color.BLACK)
		for s in 2:
			for i in mini(23, f.sides[s].men.size()):
				var m: Dictionary = f.sides[s].men[i]; var o := Vector2(i % 8 * 256, (s * 3 + i / 8) * 184); var n: String = f.surname(m.name).to_upper(); var fs := 46
				while bold.get_string_size(n, 0, -1, fs).x > 226.0: fs -= 2
				draw_string(bold, o + Vector2(0, 40), n, HORIZONTAL_ALIGNMENT_CENTER, 256, fs); draw_string(bold, o + Vector2(0, 162), str(int(m.num)), HORIZONTAL_ALIGNMENT_CENTER, 256, 142)
class Fronts extends Control:
	var bold: Font
	var f: GDScript
	func _draw() -> void:
		for i in 4:
			var side: Dictionary = f.sides[i / 2]; var k: Dictionary = side.kit if i % 2 == 0 else side.keeper; var o := Vector2(i * 512, 0); var ad: Array = f.SPONSORS[absi(hash(side.club.name)) % f.SPONSORS.size()]; var ink: Color = k.mark
			if k.pattern == 0: ink = k.main if k.second.get_luminance() > 0.5 or f.far(k.main, k.second) > 0.5 else k.mark
			Badge.paint(self, side.club, o + Vector2(380, 122), 36, bold); var fs := 104
			while bold.get_string_size(ad[0], 0, -1, fs).x > 330.0: fs -= 4
			draw_string(bold, o + Vector2(0, 308), ad[0], HORIZONTAL_ALIGNMENT_CENTER, 512, fs, ink); draw_string(bold, o + Vector2(0, 350), ad[1], HORIZONTAL_ALIGNMENT_CENTER, 512, 38, ink)

static var marks: Array = [[], []]   ## ImageTextures, empty until printed
static var fronts: Array = []
static func print_kits(host: Node) -> void:
	marks = [[], []]; fronts = []
	for s in 2:
		for i in 23: var im := Image.create_empty(256, 184, false, Image.FORMAT_RGBA8); marks[s].append(ImageTexture.create_from_image(im))
	for i in 4: fronts.append(ImageTexture.create_from_image(Image.create_empty(512, 512, false, Image.FORMAT_RGBA8)))
	if DisplayServer.get_name() == "headless": return
	var bold: Font = load("res://assets/ui/BarlowCondensed-Bold.ttf"); var views: Array[SubViewport] = []
	for k in 2:
		var v := SubViewport.new(); v.size = Vector2i(2048, 1104) if k == 0 else Vector2i(2048, 512); v.transparent_bg = k == 1; v.disable_3d = true; v.render_target_update_mode = SubViewport.UPDATE_ONCE; host.add_child(v); views.append(v)
		var c: Control = Sheet.new() if k == 0 else Fronts.new(); c.set("bold", bold); c.set("f", load("res://scripts/fixture.gd")); c.size = Vector2(v.size); v.add_child(c)
	await RenderingServer.frame_post_draw
	var a := views[0].get_texture().get_image(); var b := views[1].get_texture().get_image()
	if a == null or b == null: return
	a.convert(Image.FORMAT_RGBA8); b.convert(Image.FORMAT_RGBA8)
	for s in 2:
		for i in 23: var im := a.get_region(Rect2i(i % 8 * 256, (s * 3 + i / 8) * 184, 256, 184)); im.generate_mipmaps(); (marks[s][i] as ImageTexture).set_image(im)
	for i in 4: var im := b.get_region(Rect2i(i * 512, 0, 512, 512)); im.generate_mipmaps(); (fronts[i] as ImageTexture).set_image(im)
	for v in views: v.queue_free()
