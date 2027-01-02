class_name Place extends Node3D
## Where they play: a real place, photographed all round and thrown on walls far enough away, with a court of its own ground in the middle of it, and people who have come to watch.
## mid = the part of the photograph behind the far line; eye = where it was taken (its height sets how large everything in it looks); room = half its size and how high its walls go; low = how far they go down.
const LIST := {
	"roof": {"name": "ROOFTOP", "town": "City centre, sunset", "lift": 0.80, "mid": 0.43, "eye": Vector3(0, -0.6, 0), "room": Vector3(70, 45, 52), "low": -45.0, "floor": Vector2(30.5, 18.0), "photo": Vector2(-1, 0), "tex": "concrete", "tile": 4.0, "tint": Color(0.62, 0.63, 0.70), "inside": Color(0.17, 0.33, 0.40, 0.85), "marked": Color(0.62, 0.32, 0.20, 0.85), "round": Color(0, 0, 0, 0), "ink": Vector3(0.62, 0.62, 0.64), "sun": Vector2(0.60, 34), "sunlight": Color(1.0, 0.80, 0.66), "power": 0.5, "sky": Color(0.70, 0.74, 0.92), "fill": 0.66, "dark": 0.24, "wall": "concrete", "paint": Color(1.05, 1.0, 1.0), "cap": Color(1.2, 1.14, 1.12), "wire": Color(0.2, 0.2, 0.22), "mural": "mural_sun", "border": Color(0.50, 0.22, 0.15, 0.85), "slab": 4.2, "mark": 0.5},
	"beach": {"name": "BEACH", "town": "By the sea, afternoon", "lift": 0.95, "mid": 0.17, "eye": Vector3(0, 1.7, 0), "room": Vector3(90, 45, 60), "low": -0.2, "floor": Vector2(90, 60), "photo": Vector2(6.0, 26.0), "tex": "sand", "tile": 3.2, "tint": Color(1.22, 1.11, 0.93), "warm": Color(1.15, 1.06, 0.91), "sand": true, "inside": Color(0, 0, 0, 0), "marked": Color(0, 0, 0, 0), "round": Color(0, 0, 0, 0), "ink": Vector3(0.03, 0.12, 0.34), "sun": Vector2(0.60, 40), "sunlight": Color(1.0, 0.95, 0.85), "power": 0.74, "sky": Color(0.80, 0.84, 0.95), "fill": 0.46, "dark": 0.42, "wall": "planks", "paint": Color(1.7, 1.62, 1.5), "cap": Color(1.9, 1.8, 1.6), "wire": Color(0.93, 0.93, 0.90)},
	"estate": {"name": "ESTATE", "town": "Between the blocks", "lift": 0.74, "mid": 0.36, "eye": Vector3(0, 3.45, 0), "room": Vector3(28.2, 45, 17), "low": -0.2, "floor": Vector2(28.2, 17), "photo": Vector2(1.4, 3.6), "tex": "tar", "tile": 3.6, "tint": Color(1.35, 1.36, 1.38), "inside": Color(0.27, 0.41, 0.36, 0.86), "marked": Color(0.23, 0.36, 0.32, 0.86), "round": Color(0, 0, 0, 0), "ink": Vector3(0.72, 0.72, 0.68), "sun": Vector2(0.70, 62), "sunlight": Color(1.0, 0.98, 0.95), "power": 0.45, "sky": Color(0.86, 0.88, 0.92), "fill": 0.62, "dark": 0.26, "wall": "concrete", "paint": Color(0.95, 1.0, 0.96), "cap": Color(1.15, 1.15, 1.1), "wire": Color(0.24, 0.26, 0.25), "mural": "mural_sky", "border": Color(0.22, 0.30, 0.42, 0.86), "slab": 5.0, "mark": 0.6, "leaves": 0.34},
	"school": {"name": "SCHOOL HALL", "town": "Under the roof", "lift": 0.95, "mid": 0.27, "eye": Vector3(0, 2.45, 0), "room": Vector3(29.6, 45, 18.8), "low": -0.2, "floor": Vector2(29.6, 18.8), "photo": Vector2(1.0, 4.0), "tex": "concrete", "tile": 3.0, "tint": Color(0.86, 0.80, 0.70), "inside": Color(0.10, 0.36, 0.26, 0.9), "marked": Color(0.72, 0.50, 0.16, 0.9), "round": Color(0, 0, 0, 0), "ink": Vector3(0.75, 0.74, 0.70), "sun": Vector2(0.10, 70), "sunlight": Color(1.0, 0.94, 0.82), "power": 0.45, "sky": Color(0.95, 0.90, 0.80), "fill": 0.62, "dark": 0.22, "wall": "planks", "paint": Color(1.8, 1.55, 1.2), "cap": Color(1.9, 1.6, 1.25), "wire": Color(0.16, 0.24, 0.20), "border": Color(0.66, 0.46, 0.15, 0.9), "slab": 5.0, "mark": 0.5},
	"stadium": {"name": "GRAND STADIUM", "town": "Full house, evening", "hall": "open", "dusk": 1.0, "fans": {"rows": 15, "light": 1.0, "seat": Color(0.62, 0.40, 0.02)}, "lift": 0.95, "mid": 0.12, "eye": Vector3(0, 1.7, 0), "room": Vector3(95, 60, 75), "low": -0.2, "floor": Vector2(33, 21), "photo": Vector2(-1, 0), "tex": "concrete", "tile": 3.0, "tint": Color(0.66, 0.67, 0.70), "inside": Color(0.12, 0.42, 0.20, 0.97), "marked": Color(0.08, 0.32, 0.15, 0.97), "round": Color(0.09, 0.20, 0.45, 0.97), "ink": Vector3(0.80, 0.80, 0.78), "sun": Vector2(0.62, 46), "sunlight": Color(1.0, 0.96, 0.88), "power": 0.66, "sky": Color(0.82, 0.87, 0.97), "fill": 0.56, "dark": 0.34, "wall": "concrete", "paint": Color(1, 1, 1), "cap": Color(1, 1, 1), "wire": Color(0.8, 0.8, 0.8)},
	"arena": {"name": "NATIONAL ARENA", "town": "Under the lights, sold out", "hall": "closed", "fans": {"rows": 17, "light": 0.72, "seat": Color(0.16, 0.02, 0.02)}, "lift": 1.1, "mid": 0.52, "eye": Vector3(0, 4.0, 0), "room": Vector3(60, 45, 48), "low": -0.2, "floor": Vector2(33, 21), "photo": Vector2(-1, 0), "tex": "planks", "tile": 3.4, "tint": Color(1.5, 1.25, 0.95), "inside": Color(0.07, 0.30, 0.55, 0.97), "marked": Color(0.04, 0.20, 0.42, 0.97), "round": Color(0.58, 0.10, 0.12, 0.97), "ink": Vector3(0.85, 0.85, 0.85), "sun": Vector2(0.60, 72), "sunlight": Color(1.0, 0.96, 0.92), "power": 0.66, "sky": Color(0.90, 0.88, 0.95), "fill": 0.60, "dark": 0.24, "wall": "concrete", "paint": Color(1, 1, 1), "cap": Color(1, 1, 1), "wire": Color(0.8, 0.8, 0.8)},
	"field": {"name": "TRAINING FIELD", "town": "Grass", "lift": 0.72, "mid": 0.27, "eye": Vector3(30, 1.7, 0), "room": Vector3(110, 45, 90), "low": -0.2, "sun": Vector2(0.55, 48), "sunlight": Color(1, 0.96, 0.90), "power": 0.62, "sky": Color(0.80, 0.84, 0.92), "fill": 0.55, "dark": 0.30},
}
## Where people only pass by: from, to, how many. And who watches from the roof next door.
const ROADS := { ## the people who walk past: from, to, how many, half the way between those who go and those who come back (what stands there is between them or beside them), is there room for two abreast
	"estate": [[Vector3(-85, 0, -33.3), Vector3(85, 0, -33.3), 17, 0.67, false], [Vector3(-44, 0, -19.9), Vector3(60, 0, -19.9), 7, 0.8, true], [Vector3(-60, 0, 36.7), Vector3(60, 0, 36.7), 8, 2.35, true]],
	"beach": [[Vector3(-70, 0, -33.2), Vector3(70, 0, -33.2), 10, 0.9, true], [Vector3(-60, 0, -23.3), Vector3(36, 0, -23.3), 4, 0.8, true], [Vector3(-80, 1.1, 50.35), Vector3(80, 1.1, 50.35), 12, 1.25, true]],
	"school": [[Vector3(-30, 0, -19.0), Vector3(30, 0, -19.0), 4, 0.72, true]]}
const BALCONY := {"roof": [[Vector3(-3.5, -1.2, -22.6), 0.2, 3, 0], [Vector3(-2.7, -1.2, -22.7), 0.0, 14, 3], [Vector3(6.0, -1.2, -22.5), -0.2, 5, 2], [Vector3(11.5, -1.2, -22.6), -0.3, 18, 0], [Vector3(12.2, -1.2, -22.7), -0.4, 8, 3]]}
const COURTS := ["roof", "beach", "estate", "school"]
const VENUES := ["stadium", "arena"] ## where countries meet: these have stands full of people
var fans: Fans ## only there
var tunnel: Tunnel ## only there, too
var blaze: Blaze ## what burns when it is a big moment
var say := Callable() ## plays a sound of the place
var folk: Folk ## close round every court
var town: Town ## the houses, trees, streets or hall round a street court
var here := ""
var walls := MeshInstance3D.new()
var ground := MeshInstance3D.new()
var rim: Node3D
var lines: ShaderMaterial
var env: Environment
var sun: DirectionalLight3D
var toward := Vector3.UP ## where the light comes from
var _around := ShaderMaterial.new()
var _floor := ShaderMaterial.new()

var _sunny: Image ## how much of the sun falls on each spot of the court
func sunlit(at: Vector3) -> float: # 1 in the sun, 0 in the shade of a house or a tree
	if tunnel and at.z < tunnel.mouth + 0.6: return 0.55 if absf(at.x) < 3.0 else 1.0
	if _sunny == null or _mood in ["grey", "rain", "night"]: return 1.0
	var r: Vector2 = Town.LIST[here].floor; var w := _sunny.get_width(); var h := _sunny.get_height(); var c := _sunny.get_pixel(clampi(int((at.x / r.x * 0.5 + 0.5) * w), 0, w - 1), clampi(int((at.z / r.y * 0.5 + 0.5) * h), 0, h - 1))
	return smoothstep(0.2, 0.6, c.g)
func _init(e: Environment, s: DirectionalLight3D) -> void: env = e; sun = s
var led := Led.new()
static func _black() -> StandardMaterial3D: var m := StandardMaterial3D.new(); m.albedo_color = Color(0.03, 0.03, 0.035); m.roughness = 0.6; return m
func _ready() -> void:
	add_child(led)
	_around.shader = load("res://around.gdshader"); _floor.shader = load("res://court.gdshader"); _floor.set_shader_parameter("wear", Pic.of("res://assets/places/wear.jpg")); lines = ShaderMaterial.new(); lines.shader = load("res://line.gdshader"); lines.set_shader_parameter("wear", Pic.of("res://assets/places/wear.jpg"))
	for m in [walls, ground]: m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(m)
	walls.material_override = _around; ground.material_override = _floor

var mood := "clear" ## what the next place to go to is like (see Weather)
var _mood := "clear"
var out := 0.0 ## from the lines to the fence; 0 = the boards stand on them
func go(where: String, wide := 0.0) -> void:
	if where == here and wide == out and mood == _mood: return
	here = where; out = wide; _mood = mood if Weather.CHANCE.has(where) else "clear"; Weather.tell(_mood); Runner.sky = Weather.DAY[_mood]; Runner.mast = Vector3(Fives.L + out + 1.0, Weather.HIGH, Fives.B + out + 1.0) if Weather.CHANCE.has(where) or VENUES.has(where) else Vector3.ZERO; Pitch.masts.set_shader_parameter("mast", Runner.mast); Pitch.lamps(_mood == "night" and Runner.mast != Vector3.ZERO and not Runner.plain); var p: Dictionary = Weather.on(LIST[where], _mood); var built := Town.LIST.has(where); var photo: Texture2D = null if built or p.has("hall") else Pic.of("res://assets/places/%s.jpg" % where)
	for m: ShaderMaterial in [_around, _floor]: m.set_shader_parameter("pano", photo); m.set_shader_parameter("eye", p.eye); m.set_shader_parameter("mid", p.mid); m.set_shader_parameter("lift", p.lift); m.set_shader_parameter("warm", p.get("warm", Color.WHITE))
	var turn: float = (p.sun.x - p.mid) * TAU; var up := deg_to_rad(p.sun.y); if built: turn = Town.LIST[where].sun.x; up = deg_to_rad(Town.LIST[where].sun.y)
	if _mood == "night": turn = 2.7; up = deg_to_rad(56.0) # from the lamps
	toward = Vector3(sin(turn) * cos(up), sin(up), -cos(turn) * cos(up)); sun.basis = Basis.looking_at(-toward); sun.light_color = p.sunlight; sun.light_energy = p.power; env.ambient_light_color = p.sky; env.ambient_light_energy = p.fill
	Pitch.shade.set_shader_parameter("sun", -toward); Pitch.shade.set_shader_parameter("dark", p.dark)
	_sunny = null
	if town: town.queue_free(); town = null
	walls.visible = not built and not p.has("hall"); if built: town = Town.new(where); add_child(town); town.sun(Town.LIST[where].sun.x)
	if not built: walls.mesh = _shell(p)
	ground.visible = p.has("floor"); _dust.clear(); fans = null; folk = null; tunnel = null; blaze = null; led.screens = []; if rim: rim.queue_free(); rim = null
	if not p.has("floor"): return
	var pl := PlaneMesh.new(); pl.size = (Town.LIST[where].floor if built else p.floor) * 2.0; if not built and p.room.z < 30.0: pl.size.y += 40.0 - p.floor.y; pl.center_offset = Vector3(0, 0, (40.0 - p.floor.y) / 2.0)
	ground.mesh = pl
	for k in ["tile", "tint", "inside", "marked", "photo"]: _floor.set_shader_parameter(k, p[k])
	_floor.set_shader_parameter("lit", 1.0 if built else 0.0); _sunny = (Pic.of("res://assets/town/%s_court.png" % where) as Texture2D).get_image() if built else null
	if built: _floor.set_shader_parameter("photo", Vector2(-1, 0)); _floor.set_shader_parameter("sunmap", Pic.of("res://assets/town/%s_court.png" % where)); _floor.set_shader_parameter("sunroom", Town.LIST[where].floor)
	_floor.set_shader_parameter("half", Vector2(Fives.L, Fives.B)); _floor.set_shader_parameter("round_", p.round); _floor.set_shader_parameter("old", 0.05 if p.has("fans") else 1.0); _floor.set_shader_parameter("tex", Pic.of("res://assets/places/%s.jpg" % p.tex)); lines.set_shader_parameter("ink", p.ink)
	_floor.set_shader_parameter("border", p.get("border", Color(0, 0, 0, 0))); _floor.set_shader_parameter("slab", p.get("slab", 0.0)); _floor.set_shader_parameter("mark_", p.get("mark", 0.0)); _floor.set_shader_parameter("leaves", p.get("leaves", 0.0)); _floor.set_shader_parameter("mark", Pic.of("res://assets/places/mark.png")); _rim(p); _people(p); if rim: _fire(p); if _mood != "clear": rim.add_child(Weather.new(_mood, self, Vector2(Fives.L + out + 1.0, Fives.B + out + 1.0)))

## A room with round corners, open at the top but for a lid far above.
func _shell(p: Dictionary) -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var r: Vector3 = p.room; var n := 72; var rings := [[1.0, p.low], [1.0, 3.0], [1.0, r.y], [0.0, r.y * 1.4]]
	var at := func(i: int, k: int) -> Vector3: var a := TAU * i / n; var c := cos(a); var s := sin(a); return Vector3(signf(c) * pow(absf(c), 0.45) * r.x * rings[k][0] + p.eye.x, rings[k][1], signf(s) * pow(absf(s), 0.45) * (r.z if s < 0.0 or r.z > 30.0 else 40.0) * rings[k][0]) # a small place goes on to behind the camera, or one would see past the end of its walls
	for k in rings.size() - 1:
		for i in n: for q in [[0, 0], [1, 0], [0, 1], [1, 0], [1, 1], [0, 1]]: st.add_vertex(at.call(i + q[0], k + q[1]))
	st.index(); return st.commit()

## The boards round the court and the wire over them; on a roof also the wall at its edge.
func _rim(p: Dictionary) -> void:
	if p.has("sand"): _beach(p); return
	if p.has("fans"): _venue(p); return
	rim = Node3D.new(); add_child(rim); var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var L := Fives.L + out; var B := Fives.B + out; var e := 0.14; var end := B - (Goal.W + 0.2 if out == 0.0 else 0.0); var cap: Color = p.cap / p.paint
	var white := _new(); var back := _new(); var lanes := [[Vector2(-L, -B), Vector2(L, -B), 1.0], [Vector2(L, -B), Vector2(L, -B + end), 1.0], [Vector2(L, B - end), Vector2(L, B), 1.0], [Vector2(L, B), Vector2(-L, B), 0.35], [Vector2(-L, B), Vector2(-L, B - end), 1.0], [Vector2(-L, -B + end), Vector2(-L, -B), 1.0]]
	for q in lanes: _board(white, q[0], q[1], q[2], 0.08); _board(back, q[1], q[0], q[2], -0.20)
	var panel := StandardMaterial3D.new(); panel.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; panel.vertex_color_use_as_albedo = true; panel.albedo_texture = Pic.of("res://assets/places/panel.jpg"); panel.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC; panel.cull_mode = BaseMaterial3D.CULL_DISABLED; _paint(rim, white, panel); _paint(rim, back, panel)
	if p.has("mural"):
		var high := 3.6; var x := -L - 1.95; var z := B + 0.6; var wall := _new(); var lit := _light(p, Vector3.RIGHT)
		for q in [[z, 0.0, 0.0], [-z, 0.0, 1.0], [z, high, 0.0], [-z, 0.0, 1.0], [-z, high, 1.0], [z, high, 0.0]]: wall.set_color(lit); wall.set_uv(Vector2(q[2], 1.0 - q[1] / high)); wall.add_vertex(Vector3(x, q[1], q[0]))
		var art := panel.duplicate(); art.albedo_texture = Pic.of("res://assets/places/%s.jpg" % p.mural); _paint(rim, wall, art); _box(st, Vector3(x - 0.12, 0, 0), Vector3(0.2, high + 0.08, z * 2), Color(0.62, 0.60, 0.58), Color(0.75, 0.74, 0.72))
	if p.photo.x < 0.0:
		var f: Vector2 = p.floor
		for q in [[Vector3(0, 0, -f.y), Vector3(f.x * 2, 0.95, 0.3)], [Vector3(0, 0, f.y), Vector3(f.x * 2, 0.5, 0.3)], [Vector3(f.x, 0, 0), Vector3(0.3, 0.95, f.y * 2)], [Vector3(-f.x, 0, 0), Vector3(0.3, 0.95, f.y * 2)]]: _box(st, q[0], q[1], Color(0.92, 0.90, 0.90), Color(1.1, 1.08, 1.06))
	var m := MeshInstance3D.new(); m.mesh = st.commit(); var mt := StandardMaterial3D.new(); mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mt.vertex_color_use_as_albedo = true; mt.albedo_texture = Pic.of("res://assets/places/%s.jpg" % p.wall); mt.albedo_color = p.paint; mt.cull_mode = BaseMaterial3D.CULL_DISABLED; m.material_override = mt; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; rim.add_child(m); _cage(p)

## How much light a wall takes that looks that way.
func _light(p: Dictionary, n: Vector3) -> Color: var g: float = p.sky.get_luminance(); var k: Color = p.sky.lerp(Color(g, g, g), 0.7) * (p.fill * 1.05) + p.sunlight * (p.power * maxf(n.dot(toward), 0.0)); k.a = 1.0; return k
## How the air colours what is far off.
func _air() -> Dictionary:
	var a: Dictionary = Town.LIST.get(here, {}).duplicate(); if a.has("haze"): a.haze = Weather.far(a.haze, _mood)
	return a
func _board(st: SurfaceTool, a: Vector2, b: Vector2, high: float, off: float) -> void:
	var l := a.distance_to(b); var t := (b - a) / l; var n := Vector2(-t.y, t.x); var lit := _light(LIST[here], Vector3(n.x, 0, n.y)); a -= n * off; b -= n * off
	for e in [[a, 0.0, 0.0], [b, 0.0, 1.0], [a, high, 0.0], [b, 0.0, 1.0], [b, high, 1.0], [a, high, 0.0]]: st.set_color(lit); st.set_uv(Vector2((a.x + a.y) * 0.13 + e[2] * l / 5.0, (high - e[1]) / 1.0)); st.add_vertex(Vector3(e[0].x, e[1], e[0].y))

## Those who watch: in twos, threes and fours right behind the boards, some on a few rows of planks; a big match has a close line of them.
func _people(p: Dictionary) -> void:
	var L := Fives.L + out; var B := Fives.B + out; var who := []; var d := RandomNumberGenerator.new(); d.seed = hash(here); var big := p.has("fans"); var last := [-1, -1, -1, -1, -1]; var pool := [3, 5, 4, 1, 10, 11, 12, 13, 14, 19, 23, 21, 9] if p.has("sand") else [0, 1, 2, 3, 4, 5, 6, 8, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 9, 10, 11, 3, 5, 6, 0, 4] ## the lightly dressed on the beach
	var add := func(at: Vector3, way: float, sits: bool) -> void:
		var k: int = pool[d.randi() % pool.size()]; while k in last: k = pool[d.randi() % pool.size()]
		var luck := d.randf(); var does: int = Folk.SITS if sits else Folk.FILMS if luck < 0.13 else Folk.TALKS if luck < 0.24 and not big else Folk.STANDS
		last.pop_front(); last.append(k); var whose := 0.0
		if big: whose = (0.5 if at.x + d.randfn(0.0, 3.0) < 0.0 else 1.0) if d.randf() < 0.72 else 0.0
		elif d.randf() < 0.22: whose = 0.5 if d.randf() < 0.6 else 1.0
		who.append([at, way, k, whose, does])
	var seats := [] if big or p.has("sand") else [[-17.0, -8.0], [3.0, 12.0]]
	if not seats.is_empty():
		var st := _new(); var wood := Color(0.56, 0.44, 0.31); var steel := Color(0.40, 0.42, 0.45)
		for q in seats:
			var mid: float = (q[0] + q[1]) / 2.0; var wide: float = q[1] - q[0]
			for k in 3:
				var z := -B - 1.75 - 0.68 * k; var y := 0.28 + 0.36 * k; _box(st, Vector3(mid, y + 0.40, z), Vector3(wide, 0.05, 0.30), wood, wood * 1.25); _box(st, Vector3(mid, y - 0.05, z + 0.36), Vector3(wide, 0.05, 0.30), wood * 0.8, wood)
				for i in 4: _box(st, Vector3(q[0] + 0.3 + (wide - 0.6) * i / 3.0, 0, z), Vector3(0.05, y + 0.40, 0.05), steel, steel)
				var x: float = q[0] + 0.4; 
				while x < q[1] - 0.3:
					if d.randf() < 0.55: add.call(Vector3(x, y, z), d.randf_range(-0.15, 0.15), true)
					x += 0.62
		var flat_ := StandardMaterial3D.new(); flat_.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; flat_.vertex_color_use_as_albedo = true; flat_.cull_mode = BaseMaterial3D.CULL_DISABLED; _paint(rim, st, flat_)
	if not big: who.append_array(Trade.new(self).build(rim, p))
	for side in 4: # far, right, near, left
		if side == 3 and p.has("mural"): continue
		var dir := Vector2(0, -1).rotated(PI / 2 * side); var t := Vector2(-dir.y, dir.x); var far := B if side % 2 == 0 else L; var half_ := L if side % 2 == 0 else B; var way := atan2(-dir.x, -dir.y); var s := -half_ + 0.8
		while s < half_ - 0.6:
			var n := d.randi_range(2, 4) if not big else d.randi_range(3, 7)
			for i in n:
				var on := s + i * (0.66 if not big else 0.60) + d.randf_range(-0.08, 0.08); var back := 0.62 + (0.55 if i % 3 == 1 and not big else 0.0) + d.randf_range(0.0, 0.18 if not big else 0.06); var at := dir * (far + back) + t * on
				if on > half_ - 0.4 or side % 2 == 1 and out == 0.0 and absf(on) < Goal.W + 0.9 or side == 0 and (seats.any(func(q): return at.x > q[0] - 0.3 and at.x < q[1] + 0.3) or (absf(at.x) < 3.4 if big else Trade.taken(here, at.x))): continue
				add.call(Vector3(at.x, 0, at.y), way + d.randf_range(-0.35, 0.35), false)
			s += n * 0.63 + (d.randf_range(0.5, 1.4) if big else d.randf_range(1.3, 4.0) * (2.0 if side == 2 else 1.0))
	for q in BALCONY.get(here, []): who.append([q[0], q[1], q[2], 0.0, q[3]])
	var roads := []; for q in ROADS.get(here, []): roads.append([q[0], q[1], range(q[2]).map(func(i): return (i * 7 + int(q[0].z) + 48) % 24), q[3], q[4]]) # everybody once, as long as they last
	folk = Folk.new(who, Vector2(L, B), p, toward, roads, _air()); rim.add_child(folk)

## Lit boards on the lines, or beside them; over them, when the ball stays in, clear panes; behind them the stands.
func _venue(p: Dictionary) -> void:
	rim = Node3D.new(); add_child(rim); var st := _new(); var L := Fives.L + out; var B := Fives.B + out; var mouth := Goal.W + 0.2 if out == 0.0 else 0.0; var far := 0.0; var glass := _new(); var posts := _new()
	# the low one before the camera shows the middle of each picture, smaller, so that no word is cut
	var g := Tunnel.W + 0.25; var wings := [_new(), _new()] # a gate before the tunnel
	for q in [[Vector2(-L, -B), Vector2(-g, -B), 0.95], [Vector2(-g, -B), Vector2(0, -B), 0.95], [Vector2(0, -B), Vector2(g, -B), 0.95], [Vector2(g, -B), Vector2(L, -B), 0.95], [Vector2(L, -B), Vector2(L, -mouth), 0.95], [Vector2(L, mouth), Vector2(L, B), 0.95], [Vector2(L, B), Vector2(-L, B), 0.35], [Vector2(-L, B), Vector2(-L, mouth), 0.95], [Vector2(-L, -mouth), Vector2(-L, -B), 0.95]]:
		var a: Vector2 = q[0]; var b: Vector2 = q[1]; var l := a.distance_to(b); var t := (b - a) / l; var n := Vector2(t.y, -t.x) * 0.14; a += n - t * (0.14 if not is_equal_approx(absf(a.x), g) and a.x != 0.0 else 0.0); b += n + t * (0.14 if not is_equal_approx(absf(b.x), g) and b.x != 0.0 else 0.0); var high: float = q[2]; var on_: SurfaceTool = st; var hinge := Vector2.ZERO
		if is_equal_approx(q[0].x, -g) and q[1].x == 0.0: on_ = wings[0]; hinge = Vector2(-g, -B)
		elif q[0].x == 0.0 and is_equal_approx(q[1].x, g): on_ = wings[1]; hinge = Vector2(g, -B)
		for e in [[a, 0.0, 0.0], [b, 0.0, 1.0], [a, high, 0.0], [b, 0.0, 1.0], [b, high, 1.0], [a, high, 0.0]]: on_.set_uv(Vector2((far + e[2] * l) / 6.3, 1.0 - e[1] / 0.95) if high > 0.5 else Vector2(e[2] * l / 3.9, 0.8 - e[1] / high * 0.6)); on_.add_vertex(Vector3(e[0].x - hinge.x, e[1], e[0].y - hinge.y))
		far += l; if on_ != st: wings[0 if hinge.x < 0.0 else 1].set_meta("at", hinge); continue
		if out > 0.0 or high < 0.5: continue
		for e in [[a, high], [b, high], [a, 3.2], [b, high], [b, 3.2], [a, 3.2]]: glass.add_vertex(Vector3(e[0].x, e[1], e[0].y))
		var many := maxi(roundi(l / 3.5), 1); for i in many + 1: var at := a.lerp(b, float(i) / many); _pole(posts, Vector3(at.x, 0, at.y), Vector3(0, 3.2, 0), 0.02)
	_paint(rim, st, Led.board())
	if out == 0.0:
		var clear := StandardMaterial3D.new(); clear.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; clear.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; clear.albedo_color = Color(0.85, 0.92, 1.0, 0.045); clear.cull_mode = BaseMaterial3D.CULL_DISABLED; _paint(rim, glass, clear); var steel := StandardMaterial3D.new(); steel.albedo_color = Color(0.20, 0.21, 0.24); steel.roughness = 0.5; posts.generate_normals(); _paint(rim, posts, steel)
	var f: Dictionary = p.fans; fans = Fans.new(maxf(L, Fives.L + 2.2), maxf(B, Fives.B + 2.2), f.rows, f.light, f.seat, p, toward); rim.add_child(fans); tunnel = Tunnel.new(maxf(B, Fives.B + 2.2) + 1.5, 1.0 if p.hall == "open" else 0.8, led.poster); rim.add_child(tunnel); for i in 2: var at: Vector2 = wings[i].get_meta("at"); tunnel.wing(i, Vector3(at.x, 0, at.y), wings[i])
	if p.hall == "open": # the real sky over it
		var ball_ := SphereMesh.new(); ball_.radius = 1500.0; ball_.height = 3000.0; ball_.radial_segments = 32; ball_.rings = 16; ball_.flip_faces = true; var air := ShaderMaterial.new(); air.shader = load("res://sky.gdshader"); air.set_shader_parameter("photo", Pic.of("res://assets/town/beach_sky.jpg")); air.set_shader_parameter("haze", Color(0.75, 0.82, 0.90)); air.set_shader_parameter("sun", atan2(toward.x, -toward.z)); air.set_shader_parameter("dusk", p.get("dusk", 0.0)); var sky := MeshInstance3D.new(); sky.mesh = ball_; sky.material_override = air; sky.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; rim.add_child(sky)
		for i in 2: led.screen(rim, Vector3((Fives.L + 9.0) * (1.0 if i else -1.0), 20.6, 0), -PI / 2 if i else PI / 2, Vector2(10.5, 5.9), _black())
	else:
		for i in 4: led.screen(rim, Hall.CUBE + Vector3(sin(i * PI / 2), 0, cos(i * PI / 2)) * 2.73, i * PI / 2, Vector2(5.3, 2.98), null)
		var hall := Hall.new("closed"); var far_: float = (f.rows + Hall.TIER.closed) * Fans.DEEP + 1.0; hall.ceiling(maxf(L, Fives.L + 2.2) + 1.5 + far_, maxf(B, Fives.B + 2.2) + 1.5 + far_); _paint(rim, hall._st, Hall.stone()); _paint(rim, hall._shine, Hall.light())

## Where fountains stand, and where a flare may burn in a hand: among the supporters of each side, behind the far boards and at its own end.
func _fire(p: Dictionary) -> void:
	var big: bool = p.has("fans"); var dusk: float = p.get("dusk", 0.55 if big else 0.0); blaze = Blaze.new(self, not big or p.hall == "open", dusk, lerpf(1.0, 0.42, dusk)); blaze.say = say; rim.add_child(blaze)
	if not big:
		if here == "school": return # not under the roof of a school
		for s in 2: for i in 5: blaze.spots[s].append(Vector3((5.0 + 2.9 * i) * (1.0 if s else -1.0), 1.75, -(Fives.B + out + 1.7)))
		return
	var fx := maxf(Fives.L + out, Fives.L + 2.2) + 1.5; var fz := maxf(Fives.B + out, Fives.B + 2.2) + 1.5
	for x: float in [-3.3, 3.3, -10.0, 10.0, -18.0, 18.0]: blaze.jets_at.append(Vector3(x, 0.05, tunnel.mouth + 0.55))
	for s in 2:
		var side := 1.0 if s else -1.0
		for r in [1, 3, 5, 7, 9]:
			for i in 4: blaze.spots[s].append(Vector3(side * (5.5 + 4.6 * i + 0.9 * (r % 2)), 2.45 + r * Fans.RISE, -(fz + r * Fans.DEEP)))
			for z in [-8.0, 0.5, 8.0]: blaze.spots[s].append(Vector3(side * (fx + r * Fans.DEEP), 2.45 + r * Fans.RISE, z + r * 0.4))

func tell(a: String, b: String, x: int, y: int, clock: int) -> void: led.tell(a, b, x, y, clock)

## How high the ball has to be to get out: over what stands on the far side, before the camera, and at the ends.
func tops() -> Vector3:
	var p: Dictionary = LIST[here]; if p.has("sand"): return Vector3(HIGH, 0.5, HIGH)
	return Vector3(3.2, 0.4, 3.2) if out == 0.0 or not p.has("fans") else Vector3(0.95, 0.4, 0.95)
func gap() -> bool: return LIST[here].has("sand") or LIST[here].has("fans") ## nothing over the goals
## How high the ground is where the ball comes down outside.
func land_at(at: Vector3) -> float:
	if fans: return fans.ground(at)
	if here == "roof" and (absf(at.x) > 30.5 or absf(at.z) > 18.0): return -40.0 # down into the street
	return 0.0

## A long box, darker at its foot, each side in its own light.
func _box(st: SurfaceTool, at: Vector3, big: Vector3, c: Color, cap: Color) -> void:
	var h := big / 2.0; var o := at + Vector3(0, h.y, 0)
	for n: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK, Vector3.UP]:
		var u := Vector3(0, 0, 1) if absf(n.x) > 0.5 else Vector3(1, 0, 0); var v := n.cross(u); if absf(v.y) > 0.5: v = Vector3.UP
		var lit := 0.62 + 0.55 * maxf(n.dot(toward), 0.0); var long := (big * u).length(); var high := (big * v).length(); var bits := maxi(int(long / 4.0), 1)
		for i in bits: for q in [[0, 0], [1, 0], [0, 1], [1, 0], [1, 1], [0, 1]]:
			var s: float = (float(i + q[0]) / bits - 0.5) * long; var t: float = (q[1] - 0.5) * high; var k: Color = (cap if n.y > 0.5 else c) * lit * (1.0 if n.y > 0.5 or q[1] == 1 else 0.62); k.a = 1.0
			st.set_color(k); st.set_uv(Vector2(s, -t) / 1.6); st.add_vertex(o + n * (h * n.abs()).length() + u * s + v * t)

func _cage(p: Dictionary) -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var x := Fives.L + 0.2 + out; var z := Fives.B + 0.2 + out; var top := 3.2; var steel := StandardMaterial3D.new(); steel.albedo_color = p.wire; steel.metallic = 0.3; steel.roughness = 0.5; steel.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER; steel.distance_fade_min_distance = 1.8; steel.distance_fade_max_distance = 3.6; var posts := SurfaceTool.new(); posts.begin(Mesh.PRIMITIVE_TRIANGLES)
	for w in [[Vector3(-x, 0, -z), Vector3(x, 0, -z)], [Vector3(x, 0, -z), Vector3(x, 0, z)], [Vector3(-x, 0, z), Vector3(-x, 0, -z)]]:
		var l: float = w[0].distance_to(w[1]); var low := 1.0
		for q in [[0, low], [1, low], [0, top], [1, low], [1, top], [0, top]]: st.set_uv(Vector2(q[0] * l, q[1])); st.add_vertex((w[0] as Vector3).lerp(w[1], q[0]) + Vector3(0, q[1], 0))
		var many := roundi(l / 4.0); for i in many + 1: _pole(posts, (w[0] as Vector3).lerp(w[1], float(i) / many), Vector3(0, top, 0), 0.035)
		_pole(posts, w[0] + Vector3(0, top, 0), w[1] - w[0], 0.03)
	var m := MeshInstance3D.new(); m.mesh = st.commit(); var wire := ShaderMaterial.new(); wire.shader = load("res://wire.gdshader"); wire.set_shader_parameter("ink", p.wire); m.material_override = wire; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; rim.add_child(m)
	posts.generate_normals(); var b := MeshInstance3D.new(); b.mesh = posts.commit(); b.material_override = steel; b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; rim.add_child(b)
func _pole(st: SurfaceTool, at: Vector3, long: Vector3, r: float) -> void:
	var a := long.normalized(); var u := a.cross(Vector3.UP if absf(a.y) < 0.9 else Vector3.RIGHT).normalized() * r; var v := a.cross(u)
	for i in 6: for q in [[0, 0], [0, 1], [1, 0], [1, 0], [0, 1], [1, 1]]: var t: float = TAU * (i + q[0]) / 6.0; st.add_vertex(at + u * cos(t) + v * sin(t) + long * q[1])


# --- the beach: nets on wooden poles instead of boards, flags at the corners, parasols and towels behind, and sand that flies up under the boots
const HIGH := 1.15
func _paint(on: Node3D, st: SurfaceTool, m: Material) -> void:
	var q := MeshInstance3D.new(); q.mesh = st.commit(); q.material_override = m; q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; on.add_child(q)
static func _new() -> SurfaceTool: var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); return st
## A round stick or an open cone, lit as the sun stands. n stripes in two colours.
func _round(st: SurfaceTool, a: Vector3, b: Vector3, ra: float, rb: float, n: int, c1: Color, c2: Color) -> void:
	var d := (b - a).normalized(); var u := d.cross(Vector3.RIGHT if absf(d.x) < 0.9 else Vector3.FORWARD).normalized(); var v := d.cross(u)
	for i in n:
		var c := c1 if i % 2 == 0 else c2; var m := TAU * (i + 0.5) / n; var out_ := (u * cos(m) + v * sin(m) + d * (ra - rb) / maxf(a.distance_to(b), 0.01)).normalized(); var lit := 0.55 + 0.5 * maxf(out_.dot(toward), 0.0); c = Color(c.r * lit, c.g * lit, c.b * lit)
		for q in [[0, 0], [0, 1], [1, 0], [1, 0], [0, 1], [1, 1]]: var w: float = TAU * (i + q[0]) / n; st.set_color(c * (1.0 if q[1] else 0.88)); st.add_vertex((b if q[1] else a) + (u * cos(w) + v * sin(w)) * (rb if q[1] else ra))
func _beach(p: Dictionary) -> void:
	rim = Node3D.new(); add_child(rim); var plain := StandardMaterial3D.new(); plain.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; plain.vertex_color_use_as_albedo = true; plain.cull_mode = BaseMaterial3D.CULL_DISABLED
	var x := Fives.L + 0.12 + out; var z := Fives.B + 0.12 + out; var mouth := Goal.W + 0.15 if out == 0.0 else 0.0; var net := _new(); var wood := _new(); var log_ := Color(0.62, 0.46, 0.30); var dark := Color(0.50, 0.36, 0.23)
	for w in [[Vector3(-x, 0, -z), Vector3(x, 0, -z), 9, HIGH], [Vector3(-x, 0, z), Vector3(x, 0, z), 9, 0.5], [Vector3(x, 0, -z), Vector3(x, 0, -mouth), 2, HIGH], [Vector3(x, 0, mouth), Vector3(x, 0, z), 2, HIGH], [Vector3(-x, 0, -z), Vector3(-x, 0, -mouth), 2, HIGH], [Vector3(-x, 0, mouth), Vector3(-x, 0, z), 2, HIGH]]:
		var a: Vector3 = w[0]; var b: Vector3 = w[1]; var l := a.distance_to(b); var top: float = w[3]
		for i in w[2]: # it hangs a little between the poles
			for k in 6:
				var s0: float = (i + k / 6.0) / w[2]; var s1: float = (i + (k + 1) / 6.0) / w[2]; var sag := func(s: float) -> float: var f := fposmod(s * w[2], 1.0); return top - 0.22 * f * (1.0 - f) * top
				var h0: float = sag.call(s0); var h1: float = sag.call(s1) if k < 5 else top
				for q in [[s0, 0.0], [s1, 0.0], [s0, h0], [s1, 0.0], [s1, h1], [s0, h0]]: net.set_uv(Vector2(q[0] * l, q[1])); net.add_vertex(a.lerp(b, q[0]) + Vector3(0, q[1], 0))
				_round(wood, a.lerp(b, s0) + Vector3(0, h0, 0), a.lerp(b, s1) + Vector3(0, h1, 0), 0.017, 0.017, 4, Color(0.95, 0.94, 0.90), Color(0.95, 0.94, 0.90))
		for i in w[2] + 1: var at := a.lerp(b, float(i) / w[2]); _round(wood, at + Vector3(0, -0.1, 0), at + Vector3(0, top + 0.12, 0), 0.045, 0.04, 7, log_, log_); _round(wood, at + Vector3(0, top + 0.12, 0), at + Vector3(0, top + 0.13, 0), 0.04, 0.0, 7, dark, dark)
	var cord := ShaderMaterial.new(); cord.shader = load("res://wire.gdshader"); cord.set_shader_parameter("ink", p.wire); cord.set_shader_parameter("mesh_", 0.13); cord.set_shader_parameter("veil", 0.30); _paint(rim, net, cord)
	for sx in [-1, 1]: for sz in [-1, 1]:
		var at := Vector3(sx * x, 0, sz * z); _round(wood, at, at + Vector3(0, 1.75, 0), 0.02, 0.018, 6, Color.WHITE, Color.WHITE)
		for q in [Vector3(0, 1.75, 0), Vector3(0, 1.42, 0), Vector3(0.46, 1.60, 0.06)]: wood.set_color(Color(0.90, 0.16, 0.10)); wood.add_vertex(at + q)
	var shade := _new(); var dice := RandomNumberGenerator.new(); dice.seed = 11; var pairs := [[Color(0.95, 0.94, 0.90), Color(0.80, 0.14, 0.12)], [Color(0.95, 0.94, 0.90), Color(0.10, 0.34, 0.66)], [Color(0.97, 0.80, 0.22), Color(0.95, 0.94, 0.90)], [Color(0.95, 0.94, 0.90), Color(0.10, 0.52, 0.46)]]
	var spots := [Vector3(-17, 0, -15.5), Vector3(-10.5, 0, -18.5), Vector3(-3.5, 0, -15), Vector3(5, 0, -19), Vector3(11, 0, -15.5), Vector3(18, 0, -18), Vector3(27, 0, -9), Vector3(26, 0, 3), Vector3(-27, 0, -8), Vector3(-26, 0, 4), Vector3(31, 0, -16), Vector3(-31, 0, -17), Vector3(24.5, 0, 9.5), Vector3(-25, 0, 10)]
	for i in spots.size():
		var at: Vector3 = spots[i]; var c: Array = pairs[(i * 3 + 1) % 4]; var lean := Vector3(dice.randf_range(-0.12, 0.12), 1.0, dice.randf_range(-0.05, 0.14)).normalized(); var top := at + lean * 2.35
		_round(wood, at, top, 0.025, 0.025, 6, Color(0.92, 0.92, 0.90), Color(0.92, 0.92, 0.90)); _round(wood, top - lean * 0.24, top, 1.3, 0.62, 12, c[0], c[1]); _round(wood, top, top + lean * 0.16, 0.62, 0.0, 12, c[0], c[1]); _round(wood, top - lean * 0.40, top - lean * 0.24, 1.3, 1.3, 12, c[0], c[1])
		_blot(shade, at - Vector3(toward.x, 0, toward.z) / maxf(toward.y, 0.2) * 2.1, 1.45, 0.42)
		for k in 1 + i % 2: # a towel in its shadow
			var t := at + Vector3(0.95 - 1.9 * k, 0.03, 0.5); var r := Vector3(1, 0, dice.randf_range(-0.3, 0.3)).normalized() * 0.42; var f := Vector3(-r.z, 0, r.x).normalized() * 0.95; var tint: Color = pairs[(i + k) % 4][1]; tint = tint.lerp(Color.WHITE, 0.15)
			for n in 5: for q in [[-1, n], [1, n], [-1, n + 1], [1, n], [1, n + 1], [-1, n + 1]]: wood.set_color(tint if n % 2 == 0 else Color(0.93, 0.92, 0.88)); wood.add_vertex(t + r * q[0] + f * (q[1] / 2.5 - 1.0))
	var soft := StandardMaterial3D.new(); soft.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; soft.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; soft.vertex_color_use_as_albedo = true; soft.albedo_texture = _puff(); soft.cull_mode = BaseMaterial3D.CULL_DISABLED; soft.render_priority = -1
	_paint(rim, shade, soft); _paint(rim, wood, plain)
	for i in 8: var d := CPUParticles3D.new(); rim.add_child(d); _dust.append(d); _grains(d, p)
func _blot(st: SurfaceTool, at: Vector3, r: float, dark: float) -> void:
	for q in [[-1, -1], [1, -1], [-1, 1], [1, -1], [1, 1], [-1, 1]]: st.set_color(Color(0.16, 0.11, 0.07, dark)); st.set_uv(Vector2(q[0] + 1, q[1] + 1) / 2.0); st.add_vertex(Vector3(at.x + q[0] * r * 1.25, 0.02, at.z + q[1] * r * 1.1))
static func _puff() -> GradientTexture2D:
	var g := Gradient.new(); g.offsets = [0.0, 0.62, 1.0]; g.colors = [Color.WHITE, Color(1, 1, 1, 0.85), Color(1, 1, 1, 0)]; var t := GradientTexture2D.new(); t.gradient = g; t.fill = GradientTexture2D.FILL_RADIAL; t.fill_from = Vector2(0.5, 0.5); t.fill_to = Vector2(0.98, 0.5); t.width = 64; t.height = 64; return t
var _dust: Array[CPUParticles3D] = []
var _turn := 0
func _grains(d: CPUParticles3D, p: Dictionary) -> void:
	d.emitting = false; d.one_shot = true; d.amount = 12; d.lifetime = 0.45; d.explosiveness = 1.0; d.direction = Vector3.UP; d.spread = 38.0; d.initial_velocity_min = 0.7; d.initial_velocity_max = 2.0; d.gravity = Vector3(0, -7.5, 0); d.scale_amount_min = 0.4; d.scale_amount_max = 1.1; d.local_coords = false
	var fade := Gradient.new(); fade.colors = [Color(1, 1, 1, 0.75), Color(1, 1, 1, 0.0)]; d.color_ramp = fade
	var q := QuadMesh.new(); q.size = Vector2(0.075, 0.075); var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; m.vertex_color_use_as_albedo = true; m.albedo_texture = _puff(); m.albedo_color = Color(0.80, 0.66, 0.47); q.material = m; d.mesh = q; d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
func soft() -> bool: return LIST.has(here) and LIST[here].has("sand")
func closed() -> bool: return LIST.has(here) and (LIST[here].get("hall", "") == "closed" or here == "school") ## under a roof: what is heard there rings
## A boot has come down in it, or a man has slid.
func kick_up(at: Vector3, on: Vector3, hard: float) -> void:
	if _dust.is_empty() or hard < 0.25: return
	var d := _dust[_turn]; _turn = (_turn + 1) % _dust.size(); d.position = Vector3(at.x, 0.03, at.z); d.direction = (Vector3.UP + on * 0.12).normalized(); d.initial_velocity_max = lerpf(0.9, 2.4, hard); d.restart(); d.emitting = true
