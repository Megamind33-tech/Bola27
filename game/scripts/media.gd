extends Node3D
## The rooms around the game, built and lit as sets: press room, pundits' studio, a night outside a restaurant, the signing of a player, the awards night, the lap with the cup.
## People are the same ones as on the pitch and on the benches; what is said comes from career.gd, the words are drawn by office.gd.
const Reel := preload("res://scripts/reel.gd")
const Player := preload("res://scripts/player.gd")
const Badge := preload("res://scripts/badge.gd")
const Fixture := preload("res://scripts/fixture.gd")
const DIR := "res://assets/athlete/"
var e := {}
var cam := Camera3D.new()
var shots := {}                ## name -> [from, to, field of view]
var shot := ""
var folk: Array = []
var _flash: Array = []
var _t := 0.0
var _next := 0.4
var flashing := 0.0            ## flashes a second
var _mats := {}

## `club` paints the room; `man` is the one it is about (a player), or empty for a coach.
func build(event: Dictionary, club: Dictionary, man: Dictionary, others: Array) -> void:
	Player._mats.clear(); e = event; _deal(); add_child(cam); cam.current = true; cam.near = 0.05; cam.far = 260.0
	match e.kind:
		"press": _press(club, man)
		"pundits": _studio()
		"paparazzi": _street(man)
		"unveil": _signing(club, man)
		"awards": _awards(others)
		"trophy": _cup(club, others)
		_: _press(club, man)
	cut(shots.keys()[0]); _process(0.0)

func cut(n: String) -> void:
	if not shots.has(n): return
	shot = n; var s: Array = shots[n]; cam.fov = s[2]; cam.look_at_from_position(s[0], s[1])

# ---- lights and pieces
func _air(sky: Color, energy: float, key: Vector3, key_energy: float, tint := Color.WHITE) -> void:
	var v := Environment.new(); v.background_mode = Environment.BG_COLOR; v.background_color = Color(0.01, 0.012, 0.02); v.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; v.ambient_light_color = sky; v.ambient_light_energy = energy; v.tonemap_mode = Environment.TONE_MAPPER_AGX; v.tonemap_exposure = 1.5; v.adjustment_enabled = true; v.adjustment_contrast = 1.18; v.adjustment_saturation = 1.08; v.glow_enabled = true; v.glow_intensity = 0.3; v.glow_hdr_threshold = 1.2; cam.environment = v
	RenderingServer.global_shader_parameter_set("sun_dir", Vector4(key.x, key.y, key.z, 0.0))
	for k: Array in [[key, key_energy], [Vector3(-key.x, key.y * 0.6, -key.z), key_energy * 0.35]]:
		var l := DirectionalLight3D.new(); l.light_energy = k[1]; l.light_color = tint; add_child(l); l.look_at_from_position(k[0] as Vector3, Vector3.ZERO); l.shadow_enabled = k == [key, key_energy]; l.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL; l.directional_shadow_max_distance = 16.0; l.shadow_blur = 1.6; l.shadow_bias = 0.04
func _paint(c: Color, rough := 0.7, metal := 0.0, glow := 0.0) -> StandardMaterial3D:
	var key := str(c) + str(rough) + str(metal) + str(glow)
	if not _mats.has(key):
		var m := StandardMaterial3D.new(); m.albedo_color = c; m.roughness = rough; m.metallic = metal; if glow > 0.0: m.emission_enabled = true; m.emission = c; m.emission_energy_multiplier = glow
		_mats[key] = m
	return _mats[key]
func _put(m: Mesh, at: Vector3, mat: Material, turn := Vector3.ZERO, parent: Node3D = self) -> MeshInstance3D: var x := MeshInstance3D.new(); x.mesh = m; x.position = at; x.rotation = turn; x.material_override = mat; x.layers = 3; parent.add_child(x); return x
func _box(s: Vector3, at: Vector3, mat: Material, turn := Vector3.ZERO) -> MeshInstance3D: var b := BoxMesh.new(); b.size = s; return _put(b, at, mat, turn)
func _rod(r: float, h: float, at: Vector3, mat: Material, turn := Vector3.ZERO, top := -1.0) -> MeshInstance3D: var b := CylinderMesh.new(); b.bottom_radius = r; b.top_radius = r if top < 0.0 else top; b.height = h; b.radial_segments = 20; b.rings = 1; return _put(b, at, mat, turn)
func _floor(c: Color, w := 14.0, d := 12.0, rough := 0.85) -> void: _box(Vector3(w, 0.1, d), Vector3(0, -0.05, d * 0.5 - 2.6), _paint(c, rough))

## The sponsors' wall behind everybody who speaks: badge and names in a chequer.
class Wall extends Control:
	var club := {}; var bold: Font; var words: Array = []; var ground := Color("#f2f3f5"); var ink := Color("#18202e")
	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), ground); var cw := size.x / 8.0; var ch := size.y / 5.0
		for y in 5:
			for x in 8:
				var c := Vector2((x + 0.5) * cw, (y + 0.5) * ch)
				if (x + y) % 2 == 0 and not club.is_empty(): Badge.paint(self, club, c, ch * 0.30, bold)
				else:
					var w: Array = words[(x + y * 3) / 2 % words.size()]; var fs := 46
					while bold.get_string_size(w[0], 0, -1, fs).x > cw * 0.86: fs -= 2
					draw_string(bold, c + Vector2(-cw * 0.5, 8), w[0], HORIZONTAL_ALIGNMENT_CENTER, cw, fs, ink); draw_string(bold, c + Vector2(-cw * 0.5, 34), w[1], HORIZONTAL_ALIGNMENT_CENTER, cw, 22, ink)
func _canvas(c: Control, px: Vector2i) -> ViewportTexture: var v := SubViewport.new(); v.size = px; v.disable_3d = true; v.render_target_update_mode = SubViewport.UPDATE_ONCE; add_child(v); c.size = Vector2(px); v.add_child(c); return v.get_texture()
func _wall(club: Dictionary, w: float, h: float, at: Vector3, ground := Color("#eef0f3"), ink := Color("#18202e")) -> void:
	var c := Wall.new(); c.club = club; c.bold = load("res://assets/ui/BarlowCondensed-Bold.ttf"); c.ground = ground; c.ink = ink; var k := absi(hash(club.get("name", "Bola27"))); for i in 3: c.words.append(Fixture.SPONSORS[(k + i * 5) % Fixture.SPONSORS.size()])
	var m := StandardMaterial3D.new(); m.albedo_texture = _canvas(c, Vector2i(1536, int(1536.0 * h / w))); m.roughness = 0.8; m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS; var q := QuadMesh.new(); q.size = Vector2(w, h); _put(q, at, m)

## Four suits and tracksuits, a dozen scanned heads: in one room nobody has the face of another. A coach keeps his own from room to room.
static var _heads := {}
static var _tones: Array = []
var _deck: Array = []; var coach_face := 0
func _deal() -> void:
	coach_face = [0, 2, 3, 4, 8, 9, 10][absi(hash(String(e.get("coach", "")))) % 7]; _deck = [0, 2, 3, 4, 8, 9, 10, -1, 19, 23, 18, 12]; _deck.erase(coach_face); var g := RandomNumberGenerator.new(); g.seed = hash("%s %s" % [e.get("day", 0), e.kind])
	for i in range(_deck.size() - 1, 0, -1): var j := g.randi_range(0, i); var x: int = _deck[i]; _deck[i] = _deck[j]; _deck[j] = x
static func _head_of(f: int) -> Array: ## [mesh, skin]: the scan without the shoulders, which are inside the shirt
	if _heads.has(f): return _heads[f]
	var src: Node = (load(DIR + "athlete.glb") as PackedScene).instantiate(); var h: MeshInstance3D = src.find_children("Head%d" % f, "MeshInstance3D", true, false)[0]; var a: ArrayMesh = h.mesh; var out := ArrayMesh.new()
	for i in a.get_blend_shape_count(): out.add_blend_shape(a.get_blend_shape_name(i))
	out.blend_shape_mode = a.blend_shape_mode
	for i in a.get_surface_count():
		var q := a.surface_get_arrays(i); var v: PackedVector3Array = q[Mesh.ARRAY_VERTEX]; var ix: PackedInt32Array = q[Mesh.ARRAY_INDEX]; var keep := PackedInt32Array()
		for t in range(0, ix.size(), 3): if maxf(v[ix[t]].y, maxf(v[ix[t + 1]].y, v[ix[t + 2]].y)) > 1.572: keep.append_array([ix[t], ix[t + 1], ix[t + 2]])
		q[Mesh.ARRAY_INDEX] = keep; out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, q, a.surface_get_blend_shape_arrays(i))
	var sk := Skin.new(); for i in h.skin.get_bind_count(): if i < 21: sk.add_named_bind(h.skin.get_bind_name(i), h.skin.get_bind_pose(i)) # the staff have no finger joints
	_heads[f] = [out, sk]; src.free(); return _heads[f]

func _person(who: String, clip: String, at: Vector3, yaw: float, sits := false, tint := Color("#20242c"), start := 0.0, face := -2) -> Dictionary: ## staff of the benches in another job
	if face == -2: face = _deck.pop_front() if not _deck.is_empty() else -1
	var r: Node3D = (load(DIR + "staff.glb") as PackedScene).instantiate(); add_child(r); var sk: Skeleton3D = r.find_children("*", "Skeleton3D", true, false)[0]; Reel.ready(sk)
	for m: MeshInstance3D in r.find_children("*", "MeshInstance3D", true, false):
		var part := String(m.name).trim_prefix(who)
		if part not in (["Body", "Head", "Opacity"] if face < 0 else ["Body"]): m.get_parent().remove_child(m); m.free(); continue
		var n := String(m.name); var s := ShaderMaterial.new(); s.shader = load("res://shaders/staff.gdshader"); s.set_shader_parameter("albedo_tex", load(DIR + "staff_" + n.to_lower() + (".png" if part == "Opacity" else ".jpg"))); var l := tint.srgb_to_linear(); s.set_shader_parameter("club", Vector3(l.r, l.g, l.b)); s.set_shader_parameter("dye", 1.0 if who == "Track" and part == "Body" else 0.0); s.set_shader_parameter("cut", 0.4 if part == "Opacity" else 0.0)
		m.material_override = s; m.layers = 3; m.extra_cull_margin = 1.0
		if face >= 0: var t: Array = (JSON.parse_string(FileAccess.get_file_as_string(DIR + "athlete.json")) if _tones.is_empty() else {tones = _tones}).tones; _tones = t; s.set_shader_parameter("tone", Vector3(t[face % 12][0] / 1.05, t[face % 12][1] / 1.08, t[face % 12][2] / 1.15))
	if face >= 0:
		var f := face % 12; var hm := MeshInstance3D.new(); hm.mesh = _head_of(f)[0]; hm.skin = _head_of(f)[1]; sk.add_child(hm); hm.skeleton = NodePath(".."); hm.layers = 3; hm.extra_cull_margin = 1.0; var fs := ShaderMaterial.new(); fs.shader = load("res://shaders/face.gdshader")
		for q: Array in [["albedo_tex", "head_%d.jpg"], ["normal_tex", "head_%d_nor.jpg"], ["hair_tex", "fade_%d.png" if face > 11 else "hair_%d.png"], ["bare_tex", "bare_%d.png"]]: fs.set_shader_parameter(q[0], load(DIR + q[1] % f))
		fs.set_shader_parameter("skin_tex", load(DIR + "skin.png")); fs.set_shader_parameter("cropped", 1.0 if face > 11 else 0.0); fs.set_shader_parameter("sweat", 0.0); fs.set_shader_parameter("dye", Vector3(.05, .032, .018)); hm.material_override = fs
	r.position = at; r.rotation.y = yaw; var d := {sk = sk, root = r, clip = clip, t = start + folk.size() * 2.7, sits = sits, k = 1.0, look = 0.0}; folk.append(d); return d
func _athlete(m: Dictionary, club: Dictionary, clip: String, at: Vector3, yaw: float, sits := false) -> Dictionary:
	var p := Player.new(); add_child(p); var k := Fixture.kit(Color(club.get("a", "#1e4fa8") as String), Color(club.get("b", "#ffffff") as String), int(club.get("pattern", 5)), absi(hash(club.get("name", ""))))
	if m.pos == "GK": # the keeper colour furthest from his own team's shirts
		var best := Color(Fixture.KEEPERS[0] as String); var top := -1.0
		for h: String in Fixture.KEEPERS:
			var d := minf(Fixture.far(Color(h), k.main), Fixture.far(Color(h), k.second) + 0.15)
			if d > top + 0.05: top = d; best = Color(h)
		k = Fixture.kit(best, Color("#15171d"), 5, 3); k.shorts = Color("#15171d"); k.sock = best
	var blank := ImageTexture.create_from_image(Image.create_empty(8, 8, false, Image.FORMAT_RGBA8)); p.dress_man(0, folk.size(), m, k, blank, blank); p.shade.visible = false; Reel.ready(p.body); p.position = at; p.turn_to(Vector3(sin(yaw), 0, cos(yaw)), 1.0)
	for x: MeshInstance3D in p.find_children("*", "MeshInstance3D", true, false): x.layers = 3
	var d := {sk = p.body, root = p, clip = clip, t = folk.size() * 3.1, sits = sits, k = 1.0, look = 0.0, p = p}; folk.append(d); return d
## Whoever this is about: your player in his club's shirt, or a coach in a suit.
func _me(man: Dictionary, club: Dictionary, clip: String, at: Vector3, yaw: float, sits := false) -> Dictionary: return _person("Suit", clip, at, yaw, sits, Color("#20242c"), 0.0, coach_face) if man.is_empty() else _athlete(man, club, clip, at, yaw, sits)

func _camera(at: Vector3, to: Vector3) -> void: ## a stills camera held to the eye, with its flash
	var n := Node3D.new(); add_child(n); n.look_at_from_position(at, to); var black := _paint(Color("#111215"), 0.45); var b := BoxMesh.new(); b.size = Vector3(0.14, 0.10, 0.07); _put(b, Vector3.ZERO, black, Vector3.ZERO, n); var c := CylinderMesh.new(); c.top_radius = 0.036; c.bottom_radius = 0.032; c.height = 0.13; _put(c, Vector3(0, -0.005, -0.09), black, Vector3(PI / 2, 0, 0), n); var f := BoxMesh.new(); f.size = Vector3(0.07, 0.05, 0.05); _put(f, Vector3(0, 0.08, 0), black, Vector3.ZERO, n)
	var q := QuadMesh.new(); q.size = Vector2(0.55, 0.55); var g := StandardMaterial3D.new(); g.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; g.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; g.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; var gt := GradientTexture2D.new(); gt.fill = GradientTexture2D.FILL_RADIAL; gt.fill_from = Vector2(0.5, 0.5); gt.fill_to = Vector2(1.0, 0.5); var gr := Gradient.new(); gr.colors = PackedColorArray([Color(1, 1, 1, 1), Color(0.6, 0.75, 1, 0.25), Color(0, 0, 0, 0)]); gr.offsets = PackedFloat32Array([0.0, 0.18, 1.0]); gt.gradient = gr; g.albedo_texture = gt
	var x := _put(q, Vector3(0, 0.08, -0.05), g, Vector3.ZERO, n); x.visible = false; var o := OmniLight3D.new(); o.light_energy = 0.0; o.omni_range = 9.0; o.light_color = Color(0.92, 0.96, 1.0); n.add_child(o); _flash.append({x = x, o = o, t = 0.0})
func _mic(at: Vector3, to: Vector3, c: Color) -> void: ## a reporter's microphone on the desk with its coloured cube
	var d := (to - at).normalized(); var turn := Basis(Quaternion(Vector3.UP, d)).get_euler(); _rod(0.012, 0.20, at + d * 0.10, _paint(Color("#15161a"), 0.5), turn); _box(Vector3(0.055, 0.055, 0.055), at + d * 0.17, _paint(c, 0.6), turn); var s := SphereMesh.new(); s.radius = 0.026; s.height = 0.06; _put(s, at + d * 0.23, _paint(Color("#222327"), 1.0), turn)
func _table(w: float, at: Vector3, c: Color) -> void: _box(Vector3(w, 0.05, 0.72), at + Vector3(0, 0.74, 0), _paint(Color("#1a1d24"), 0.35)); _box(Vector3(w, 0.72, 0.04), at + Vector3(0, 0.36, 0.34), _paint(c, 0.75))
func _chair(at: Vector3, yaw: float, c := Color("#1a1c22")) -> void: var b := Basis(Vector3.UP, yaw); _box(Vector3(0.48, 0.07, 0.46), at + Vector3(0, 0.43, 0), _paint(c, 0.9), Vector3(0, yaw, 0)); _box(Vector3(0.48, 0.55, 0.06), at + b * Vector3(0, 0.76, -0.24), _paint(c, 0.9), Vector3(-0.1, yaw, 0)); for x: float in [-0.2, 0.2]: for z: float in [-0.2, 0.2]: _rod(0.012, 0.42, at + b * Vector3(x, 0.21, z), _paint(Color("#8a8d94"), 0.3, 0.8))

# ---- the sets
func _press(club: Dictionary, man: Dictionary) -> void:
	var a := Color(club.get("a", "#1e4fa8") as String); _air(Color(0.80, 0.86, 1.0), 0.34, Vector3(0.45, 1.0, 1.1).normalized(), 0.72, Color(1.0, 0.96, 0.90)); _floor(Color("#39404c")); _box(Vector3(14, 3.6, 0.1), Vector3(0, 1.8, -1.75), _paint(Color("#2a303b"), 0.9)); _wall(club, 5.4, 2.7, Vector3(0, 1.55, -1.68)); _table(3.4, Vector3(0, 0, 0.42), a); _box(Vector3(14, 3.6, 0.1), Vector3(0, 1.8, 6.6), _paint(Color("#4a5160"), 0.9)); _box(Vector3(1.1, 2.1, 0.05), Vector3(-2.6, 1.05, 6.52), _paint(Color("#2b3038"), 0.6))
	for x: float in [-0.9, 0.1, 1.0]: _rod(0.032, 0.17, Vector3(x + 0.35, 0.86, 0.30), _paint(Color(0.75, 0.88, 0.95), 0.15), Vector3.ZERO, 0.028); _rod(0.014, 0.04, Vector3(x + 0.35, 0.96, 0.30), _paint(a, 0.5))
	_chair(Vector3(0, 0, -0.10), 0.0); _me(man, club, "sit1" if man.is_empty() else "sit0", Vector3(0, -0.17, -0.08), 0.0, true); _chair(Vector3(-1.05, 0, -0.10), 0.15); _person("Suit2", "sit2", Vector3(-1.05, -0.17, -0.08), 0.15, true)
	var ink := [Color("#d8232f"), Color("#1272f0"), Color("#f7b81e"), Color("#18a058"), Color("#7a3fb0")]
	for i in 5: _mic(Vector3(-0.34 + i * 0.17, 0.765, 0.60 + 0.05 * (i % 2)), Vector3(0, 1.22, -0.25), ink[i])
	for i in 7:
		var at := Vector3(-2.1 + (i % 4) * 1.35 + (0.65 if i > 3 else 0.0), 0, 2.9 + (i / 4) * 1.15); _chair(at, PI); _person(["Track", "Suit2", "Track", "Track", "Suit", "Track", "Track"][i], "sit%d" % (i % 6), at, PI, true, [Color("#2b3a55"), Color("#4a2d2d"), Color("#2e4a3a"), Color("#3c3c44")][i % 4])
	for x: float in [-2.7, 2.75]: var d := _person("Track", "calm0" if x < 0 else "calm2", Vector3(x, 0, 2.2), atan2(-x, -2.5), false, Color("#23262d")); d.lens = true; _camera(Vector3(x, 1.60, 2.2) + Vector3(-x, 0, -2.5).normalized() * 0.22, Vector3(0, 1.2, -0.3))
	flashing = 0.5; shots = {"wide": [Vector3(1.9, 2.35, 5.2), Vector3(-0.1, 0.98, 0.0), 36.0], "close": [Vector3(0.55, 1.24, 2.35), Vector3(0.0, 1.14, 0.0), 27.0], "room": [Vector3(1.25, 1.75, -1.25), Vector3(-0.5, 0.95, 3.2), 50.0]}

class Screen extends Control: ## the studio's screen: the score and who got the goals
	var d := {}; var bold: Font; var body: Font
	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color("#0a1c40")); for i in 12: draw_colored_polygon(PackedVector2Array([Vector2(i * 130 - 60, 0), Vector2(i * 130 + 10, 0), Vector2(i * 130 - 190, size.y), Vector2(i * 130 - 260, size.y)]), Color(0.1, 0.45, 0.95, 0.10))
		draw_string(bold, Vector2(0, 74), "FULL TIME", HORIZONTAL_ALIGNMENT_CENTER, size.x, 44, Color("#2ed3f7")); draw_string(bold, Vector2(30, 190), d.a, HORIZONTAL_ALIGNMENT_RIGHT, size.x * 0.36 - 30, 52); draw_string(bold, Vector2(size.x * 0.64, 190), d.b, HORIZONTAL_ALIGNMENT_LEFT, size.x * 0.36 - 30, 52); draw_string(bold, Vector2(0, 214), d.score, HORIZONTAL_ALIGNMENT_CENTER, size.x, 120, Color.WHITE)
		for i in d.goals.size(): draw_string(body, Vector2(0, 290 + i * 44), "%s  %s" % d.goals[i], HORIZONTAL_ALIGNMENT_CENTER, size.x, 32, Color(1, 1, 1, 0.85))
func _studio() -> void:
	_air(Color(0.62, 0.74, 1.0), 0.34, Vector3(-0.5, 1.0, 1.0).normalized(), 0.85, Color(1.0, 0.97, 0.93)); _floor(Color("#141c2e"), 14, 12, 0.25); _box(Vector3(14, 4.4, 0.1), Vector3(0, 2.2, -2.1), _paint(Color("#101a30"), 0.8)); var c := Screen.new(); c.d = e; c.bold = load("res://assets/ui/BarlowCondensed-Bold.ttf"); c.body = load("res://assets/ui/Barlow-Medium.woff2")
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_texture = _canvas(c, Vector2i(1024, 512)); m.albedo_color = Color(0.85, 0.85, 0.85); var q := QuadMesh.new(); q.size = Vector2(4.4, 2.2); _put(q, Vector3(0, 1.95, -2.02), m)
	for x: float in [-3.1, -2.55, 2.55, 3.1]: _box(Vector3(0.08, 3.6, 0.08), Vector3(x, 1.8, -1.95), _paint(Color("#1d8bf0"), 0.4, 0.0, 1.3))
	for i in 7: var a := lerpf(-0.62, 0.62, i / 6.0); _box(Vector3(0.52, 0.05, 0.62), Vector3(sin(a) * 2.35, 0.76, cos(a) * 2.35 - 1.35), _paint(Color("#9fb0c4"), 0.25), Vector3(0, a, 0)); _box(Vector3(0.50, 0.72, 0.05), Vector3(sin(a) * 2.55, 0.37, cos(a) * 2.55 - 1.35), _paint(Color("#1a4fa0"), 0.35), Vector3(0, a, 0))
	for i in 3: var x := [-1.05, 0.0, 1.05][i] as float; _chair(Vector3(x, 0, 0.30 - absf(x) * 0.18), -x * 0.35, Color("#2a3550")); _person(["Suit2", "Suit", "Suit2"][i], ["sit1", "sit0", "sit3"][i], Vector3(x, -0.17, 0.32 - absf(x) * 0.18), -x * 0.35, true)
	shots = {"wide": [Vector3(0.0, 1.75, 5.4), Vector3(0, 1.30, 0), 36.0], "left": [Vector3(0.35, 1.26, 2.9), Vector3(-1.0, 1.16, -0.1), 26.0], "right": [Vector3(-0.35, 1.26, 2.9), Vector3(1.0, 1.16, -0.1), 26.0]}

func _street(man: Dictionary) -> void: ## outside at night: a doorway, a car, a rope and the photographers
	_air(Color(0.50, 0.55, 0.75), 0.42, Vector3(0.45, 0.42, 1.0).normalized(), 0.85, Color(1.0, 0.88, 0.72)); _floor(Color("#26282e"), 18, 12, 0.5); _box(Vector3(18, 5.0, 0.3), Vector3(0, 2.5, -1.9), _paint(Color("#4a3a33"), 0.95)); _box(Vector3(1.5, 2.5, 0.1), Vector3(-0.2, 1.25, -1.72), _paint(Color("#f2c98a"), 0.6, 0.0, 0.8)); _box(Vector3(2.6, 0.08, 1.3), Vector3(-0.2, 2.75, -1.1), _paint(Color("#7a1430"), 0.8)); _box(Vector3(1.4, 0.012, 3.4), Vector3(-0.2, 0.006, 0.0), _paint(Color("#7a1026"), 1.0))
	for x: float in [-4.2, -2.6, 2.4, 4.0]: _box(Vector3(1.0, 1.5, 0.05), Vector3(x, 1.7, -1.73), _paint(Color("#e8b56e"), 0.6, 0.0, 0.45))
	var l := Label3D.new(); l.text = {"restaurant": "TRATTORIA ORSO", "airport": "ARRIVALS", "car": "HOTEL MIRADOR"}.get(e.get("place", "car"), "HOTEL MIRADOR"); l.font = load("res://assets/ui/BarlowCondensed-Bold.ttf"); l.font_size = 96; l.pixel_size = 0.003; l.outline_size = 0; l.modulate = Color(1.3, 1.1, 0.8); l.position = Vector3(-0.2, 3.1, -1.7); add_child(l)
	if man.is_empty(): _me(man, {}, "calm1", Vector3(-0.15, 0, 0.1), 0.25)
	else: _athlete(man, {a = "#20242c", b = "#20242c", pattern = 5, name = "night"}, "calm1", Vector3(-0.15, 0, 0.1), 0.25)
	_person("Suit2", "cross", Vector3(-1.05, 0, -0.35), 0.35)
	for i in 6: # three to a side, elbowing each other
		var s := -1.0 if i % 2 else 1.0; var at := Vector3(s * (1.75 + (i / 2) * 0.62), 0, 1.35 + (i / 2) * 0.55 - (0.0 if s > 0 else 0.25)); var to := Vector3(-0.15, 1.5, 0.1); var y := atan2(to.x - at.x, to.z - at.z); var d := _person(["Track", "Suit2", "Track", "Track", "Track", "Track"][i], "calm%d" % (i % 4), at, y, false, [Color("#23262d"), Color("#3a3f2e"), Color("#4b3328"), Color("#1d3040")][i % 4]); d.lens = true; _camera(at + Vector3(0, 1.62, 0) + (to - at).normalized() * Vector3(1, 0, 1) * 0.24, to)
	flashing = 5.0; shots = {"wide": [Vector3(0.8, 1.7, 5.6), Vector3(-0.1, 1.15, 0.0), 36.0], "close": [Vector3(0.75, 1.62, 2.4), Vector3(-0.12, 1.42, 0.1), 26.0]}

func _signing(club: Dictionary, man: Dictionary) -> void:
	_air(Color(0.85, 0.90, 1.0), 0.36, Vector3(0.5, 1.0, 1.0).normalized(), 0.75); _floor(Color("#8d929b"), 14, 12, 0.35); _box(Vector3(14, 3.8, 0.1), Vector3(0, 1.9, -1.55), _paint(Color(club.get("a", "#1e4fa8") as String).darkened(0.35), 0.85)); _wall(club, 5.0, 2.8, Vector3(0, 1.5, -1.48), Color(club.get("a", "#1e4fa8") as String).darkened(0.15), Color("#f4f4f0") if Color(club.get("a", "#1e4fa8") as String).get_luminance() < 0.6 else Color("#121418"))
	if not man.is_empty(): _athlete(man, club, "calm1", Vector3(0.25, 0, 0), 0.05)
	_person("Suit", "calm0", Vector3(-0.62, 0, -0.10), 0.2, false, Color("#20242c"), 0.0, coach_face)
	for i in 5: var at := Vector3(-2.2 + i * 1.1, 0, 3.1 + absf(i - 2) * -0.25); var y := atan2(-at.x * 0.8, -at.z); var d := _person(["Track", "Track", "Suit2", "Track", "Track"][i], "calm%d" % (i % 4), at, y, false, [Color("#23262d"), Color("#4b3328")][i % 2]); d.lens = true; _camera(at + Vector3(0, 1.62, 0) + Vector3(-at.x * 0.8, 0, -at.z).normalized() * 0.24, Vector3(0, 1.4, 0))
	flashing = 4.0; shots = {"wide": [Vector3(0.55, 2.55, 5.2), Vector3(-0.1, 1.0, 0), 34.0], "close": [Vector3(0.75, 1.55, 2.3), Vector3(0.02, 1.38, 0), 30.0]}

func _on(r: float, h: float, t: float) -> Vector3: return Vector3(cos(t) * r, h, sin(t) * r)
func _lathe(line: Array, at: Vector3, mat: Material, parent: Node3D = self) -> MeshInstance3D: ## a turned shape: [radius, height] from the foot up
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.set_smooth_group(0); var n := 32
	for i in line.size() - 1: for k in n:
		var a := TAU * k / n; var b := TAU * (k + 1) / n; var u: Array = line[i]; var v: Array = line[i + 1]
		for q: Vector3 in [_on(u[0], u[1], a), _on(v[0], v[1], a), _on(v[0], v[1], b), _on(u[0], u[1], a), _on(v[0], v[1], b), _on(u[0], u[1], b)]: st.add_vertex(q)
	st.index(); st.generate_normals(); return _put(st.commit(), at, mat, Vector3.ZERO, parent)
func _metal(c: Color) -> StandardMaterial3D: var m := _paint(c, 0.24, 0.45); m.emission_enabled = true; m.emission = c; m.emission_energy_multiplier = 0.16; m.rim_enabled = true; m.rim = 0.8; return m
func _trophy(at: Vector3, k: float, c: Color) -> Node3D: ## our own cup: a tall flared bowl with two loops on a dark foot
	var n := Node3D.new(); n.position = at; n.scale = Vector3.ONE * k; add_child(n); _lathe([[0.0, 0.0], [0.13, 0.0], [0.13, 0.07], [0.0, 0.07]], Vector3.ZERO, _paint(Color("#1a1512"), 0.4), n); _lathe([[0.09, 0.07], [0.075, 0.10], [0.03, 0.14], [0.026, 0.22], [0.05, 0.25], [0.11, 0.33], [0.135, 0.44], [0.15, 0.56], [0.17, 0.60], [0.155, 0.60], [0.12, 0.44], [0.0, 0.34]], Vector3.ZERO, _metal(c), n)
	for s: float in [-1.0, 1.0]: var t := TorusMesh.new(); t.inner_radius = 0.075; t.outer_radius = 0.095; _put(t, Vector3(s * 0.17, 0.46, 0), _metal(c), Vector3(PI / 2, 0, 0), n)
	return n
func _paper(colours: Array, at: Vector3, wide: Vector3) -> void:
	for c: Color in colours: var p := CPUParticles3D.new(); p.amount = 90; p.lifetime = 6.0; p.preprocess = 5.0; p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; p.emission_box_extents = wide; p.gravity = Vector3(0, -0.8, 0); p.initial_velocity_max = 0.6; p.angular_velocity_min = -300; p.angular_velocity_max = 300; p.angle_max = 360; p.damping_min = 0.3; p.damping_max = 0.6; p.particle_flag_rotate_y = true; var q := QuadMesh.new(); q.size = Vector2(0.035, 0.05); q.material = _paint(c, 0.6, 0.0, 0.25); (q.material as StandardMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED; p.mesh = q; p.position = at; add_child(p)

func _awards(others: Array) -> void: ## `others`: [man, club] of the first three
	_air(Color(0.55, 0.50, 0.75), 0.34, Vector3(0.3, 1.0, 0.9).normalized(), 1.2, Color(1.0, 0.93, 0.80)); _floor(Color("#15121c"), 16, 12, 0.18); _box(Vector3(16, 5.0, 0.1), Vector3(0, 2.5, -2.4), _paint(Color("#1b1228"), 0.7)); for i in 9: var a := lerpf(-1.15, 1.15, i / 8.0); _box(Vector3(0.10, 4.6, 0.10), Vector3(sin(a) * 3.8, 2.3, -2.25), _paint(Color("#f0b84a"), 0.5, 0.0, 0.9 if i % 2 else 0.35), Vector3(0, 0, sin(a) * 0.35))
	_box(Vector3(6.0, 0.24, 2.6), Vector3(0, 0.12, -0.5), _paint(Color("#2a2036"), 0.25)); var l := Label3D.new(); l.text = "WORLD PLAYER OF THE YEAR"; l.font = load("res://assets/ui/BarlowCondensed-Bold.ttf"); l.font_size = 128; l.pixel_size = 0.0030; l.outline_size = 0; l.modulate = Color(1.2, 0.98, 0.6); l.position = Vector3(0, 3.0, -2.2); add_child(l)
	for i in mini(3, others.size()): var x: float = [0.0, -1.35, 1.35][i]; _athlete(others[i][0], others[i][1], "calm%d" % (i + 1) if i else "calm0", Vector3(x, 0.24, -0.55 - (0.35 if i else 0.0)), -x * 0.18)
	if not others.is_empty(): _lifts(folk[0], _trophy(Vector3.ZERO, 0.62, Color("#f0b53a")), 0.62, false)
	_person("Suit", "clap", Vector3(-0.72, 0.24, -0.15), 0.5); _paper([Color("#f0c050"), Color("#fff2cc")], Vector3(0, 4.2, -0.4), Vector3(3.4, 0.4, 1.2))
	flashing = 2.0; for i in 3: _camera(Vector3(-2.4 + i * 2.4, 1.1, 4.0), Vector3(0, 1.5, 0))
	shots = {"wide": [Vector3(0.9, 1.7, 5.8), Vector3(0.0, 1.45, -0.5), 38.0], "close": [Vector3(0.35, 1.75, 2.0), Vector3(0.16, 1.55, -0.5), 30.0]}

func _cup(club: Dictionary, others: Array) -> void: ## on the pitch, at night, with your own men round the cup
	var st: Node3D = load("res://scripts/stage.gd").new(); st.night = true; st.club = club; st.ground = club.get("ground", {name = "Bola27 Park", seats = 40000, seed = 1}); add_child(st); cam.environment = null; var o := Vector3(0, 0, 34); _box(Vector3(7.2, 0.35, 2.6), o + Vector3(0, 0.175, 0), _paint(Color(club.get("a", "#1e4fa8") as String).darkened(0.72), 0.8));
	for i in mini(8, others.size()):
		var x := (i - 3.5) * 0.78; var cap := i == 4; var d := _athlete(others[i][0], others[i][1], "calm0" if cap else "", o + Vector3(x if not cap else 0.12, 0.35, 0.55 if cap else -0.15 - 0.35 * (i % 2)), -x * 0.12); if cap: _lifts(d, _trophy(o, 0.68, Color("#dfe5ec") if absi(hash(e.get("title", ""))) % 2 else Color("#f0b53a")), 0.68, true); (d.p as Player).light_from(st.shadow_dirs()); (d.p as Player).shade.visible = false; continue
		(d.p as Player).light_from(st.shadow_dirs()); (d.p as Player).shade.visible = false; (d.p as Player).cheer(true, "cheer" if i % 2 else "cheer_arms"); d.lift = 0.35
	_paper([Color(club.get("a", "#1e4fa8") as String), Color(club.get("b", "#ffffff") as String), Color("#f0c050")], o + Vector3(0, 6.0, 0.6), Vector3(5.0, 0.6, 2.5)); shots = {"wide": [o + Vector3(1.6, 1.9, 8.6), o + Vector3(0, 1.35, 0), 36.0], "close": [o + Vector3(-0.7, 1.75, 4.6), o + Vector3(0.12, 1.85, 0.3), 32.0]}

func _process(dt: float) -> void:
	_t += dt
	for d: Dictionary in folk:
		if d.clip == "":
			if dt > 0.0: (d.p as Player).move(Vector3.ZERO, dt); (d.p as Player).position.y = d.lift
			continue
		d.t += dt; var sk: Skeleton3D = d.sk; Reel.lay(sk, d.clip, d.t, 1.0)
		if d.sits: var h := sk.get_bone_pose_position(0); sk.set_bone_pose_position(0, Vector3(0, 0.80 if d.has("p") else 0.845, 0) / (d.root as Node3D).scale.y * (1.0 if not d.has("p") else 1.0) + Vector3(h.x * 0.3, 0, 0))
		if d.get("lens", false): _hands_up(sk)
		if d.has("cup"): _hold_cup(d)
	if shot != "": var s: Array = shots[shot]; var o: Vector3 = s[0]; var to: Vector3 = s[1]; cam.look_at_from_position(o + (to - o) * 0.012 * minf(_t, 9.0) + Vector3(sin(_t * 0.7) * 0.006, sin(_t * 0.9) * 0.004, 0), to) # the operator breathes and leans in
	_next -= dt
	if flashing > 0.0 and _next <= 0.0 and not _flash.is_empty(): _next = randf_range(0.3, 1.7) / flashing; (_flash[randi() % _flash.size()] as Dictionary).t = 0.09
	for f: Dictionary in _flash: f.t = maxf(0.0, f.t - dt); (f.x as Node3D).visible = f.t > 0.0; (f.o as OmniLight3D).light_energy = 2.6 * f.t / 0.09
func _lifts(d: Dictionary, cup: Node3D, k: float, high: bool) -> void: d.cup = cup; d.size = k; d.high = high
## Both hands on the loops: before the chest, or up over the head for everybody to see, and down again.
func _hold_cup(d: Dictionary) -> void:
	var sk: Skeleton3D = d.sk; var up := smoothstep(0.5, 1.3, fmod(_t + 0.9, 7.0)) * (1.0 - smoothstep(5.6, 6.6, fmod(_t + 0.9, 7.0))) if d.high else 0.0; var mid := Vector3(0, sk.get_bone_global_pose(sk.find_bone("chest")).origin.y, 0) + Vector3(0, -0.02, 0.36).lerp(Vector3(0, 0.67 + 0.02 * sin(_t * 7.0), 0.28), up) + Vector3(0, 0, sin(up * PI) * 0.12)
	mid.x = sk.get_bone_global_pose(sk.find_bone("chest")).origin.x; mid.z += sk.get_bone_global_pose(sk.find_bone("chest")).origin.z; var w: float = 0.235 * d.size; for x: float in [1.0, -1.0]: _reach(sk, x, mid + Vector3(x * (w + 0.02), 0, 0), Vector3(x * (0.40 + 0.4 * up), -1.0 + up * 0.9, -0.1 + up * 0.5))
	var n: Node3D = d.cup; n.global_transform = sk.global_transform.orthonormalized() * Transform3D(Basis(Vector3.RIGHT, -0.12 * up).scaled(Vector3.ONE * d.size), Vector3.ZERO); n.global_position = sk.global_transform * mid - n.global_basis.y.normalized() * 0.46 * d.size
func _hands_up(sk: Skeleton3D) -> void: ## both hands on a camera before the eyes
	var head := sk.get_bone_global_pose(sk.find_bone("head")).origin; for x: float in [1.0, -1.0]: _reach(sk, x, head + Vector3(x * 0.07, 0.03, 0.17), Vector3(x * 0.55, -1.0, 0.1))
func _reach(sk: Skeleton3D, x: float, to: Vector3, bend: Vector3) -> void: ## one hand to a point, the elbow towards `bend`
	var s := "_L" if x > 0.0 else "_R"; var u := sk.find_bone("uparm" + s); var f := sk.find_bone("loarm" + s); var h := sk.find_bone("hand" + s); var a := sk.get_bone_global_pose(u).origin; var l1 := sk.get_bone_rest(f).origin.length(); var l2 := sk.get_bone_rest(h).origin.length(); var d := minf(a.distance_to(to), l1 + l2 - 0.01)
	var n := (to - a).normalized(); var c := clampf((l1 * l1 + d * d - l2 * l2) / (2.0 * l1 * d), -1.0, 1.0); var elbow := a + (n * c + (bend - n * bend.dot(n)).normalized() * sqrt(1.0 - c * c)) * l1
	var par := sk.get_bone_global_pose(sk.get_bone_parent(u)).basis.get_rotation_quaternion(); var q1 := Quaternion(sk.get_bone_rest(f).origin.normalized(), (par.inverse() * (elbow - a)).normalized()); sk.set_bone_pose_rotation(u, q1); var g := par * q1; var q2 := Quaternion(sk.get_bone_rest(h).origin.normalized(), (g.inverse() * (to - elbow)).normalized()); sk.set_bone_pose_rotation(f, q2); sk.set_bone_pose_rotation(h, Quaternion.IDENTITY)
